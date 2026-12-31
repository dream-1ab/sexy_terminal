//! Per-user installation. The CLI works with a stopped or older daemon. RPC
//! handlers already know their own identity and must never call back into Stop.
use std::{
    fs::{self, File, OpenOptions},
    io::{self, Write},
    net::TcpListener,
    path::{Path, PathBuf},
    time::Duration,
};

use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use tempfile::NamedTempFile;
use tokio::{
    sync::watch,
    time::{Instant, sleep, timeout},
};

use crate::{ADDRESS, Result, VERSION, client, rpc};

mod paths;
pub(crate) use paths::{prepare_log, workspace_config};
#[cfg(test)]
mod tests;

#[cfg(target_os = "linux")]
mod linux;
#[cfg(target_os = "linux")]
use linux::SystemdUser as Platform;
#[cfg(target_os = "macos")]
mod macos;
#[cfg(target_os = "macos")]
use macos::LaunchAgent as Platform;
#[cfg(windows)]
mod windows;
#[cfg(windows)]
use windows::ScheduledTask as Platform;

pub(crate) fn host_architecture() -> String {
    #[cfg(windows)]
    if let Some(architecture) = windows::native_architecture() {
        return architecture.into();
    }
    sysinfo::System::cpu_arch()
}

trait Startup {
    const MECHANISM: &'static str;
    async fn registered() -> Result<bool>;
    async fn register(
        executable: &Path,
        config: Option<&Path>,
        log: &Path,
        start: bool,
    ) -> Result<()>;
    // Removing the login trigger must not kill the server returning the RPC.
    async fn unregister() -> Result<()>;
}

pub(crate) enum Lifecycle<'a> {
    Local,
    Serving {
        profile: &'a Path,
        stop: &'a watch::Sender<bool>,
    },
}

// A newer CLI can install alongside a live, older daemon. Remember which
// version was selected instead of guessing from the caller or sorting bin/.
#[derive(Serialize, Deserialize)]
struct Installation {
    version: String,
    workspace_config: PathBuf,
}

impl Installation {
    fn load(root: &Path) -> Result<Self> {
        match fs::read(root.join("installed.json")) {
            Ok(bytes) => {
                let record: Self = serde_json::from_slice(&bytes)?;
                if !valid_version(&record.version) {
                    return Err("Invalid version in installed.json".into());
                }
                if !record.workspace_config.is_absolute() {
                    return Err("Expected an absolute workspace path in installed.json".into());
                }
                Ok(record)
            }
            Err(err) if err.kind() == io::ErrorKind::NotFound => Ok(Self {
                version: VERSION.into(),
                workspace_config: workspace_config()?,
            }),
            Err(err) => Err(err.into()),
        }
    }

    fn select(
        root: &Path,
        running: Option<&rpc::DaemonStatus>,
        registered: bool,
        default_config: &Path,
    ) -> Result<Self> {
        // Stopping a registered daemon must not forget its --config on upgrade.
        let workspace_config = match running.and_then(|status| status.profiles.as_deref()) {
            Some(profile) => PathBuf::from(profile),
            None if registered => Self::load(root)?.workspace_config,
            None => default_config.to_owned(),
        };
        if workspace_config != default_config && !workspace_config.is_file() {
            return Err(format!(
                "Workspace config {} is missing. Start the daemon with a valid config before installing.",
                workspace_config.display()
            ).into());
        }
        Ok(Self {
            version: VERSION.into(),
            workspace_config,
        })
    }
}

fn valid_version(value: &str) -> bool {
    value.starts_with(|c: char| c.is_ascii_digit())
        && value
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b".-+".contains(&b))
}

impl Lifecycle<'_> {
    async fn running(&self) -> Result<Option<rpc::DaemonStatus>> {
        match self {
            Self::Serving { profile, .. } => Ok(Some(rpc::DaemonStatus {
                profiles: Some(profile.to_string_lossy().into_owned()),
                version: VERSION.into(),
                executable: Some(std::env::current_exe()?.to_string_lossy().into_owned()),
                ..Default::default()
            })),
            Self::Local => {
                match TcpListener::bind(ADDRESS) {
                    Ok(_) => return Ok(None),
                    Err(error) if error.kind() == io::ErrorKind::AddrInUse => {}
                    Err(error) => return Err(error.into()),
                }
                // Status predates lifecycle RPCs, so this also reports old daemons.
                timeout(Duration::from_secs(2), probe())
                    .await
                    .map_err(|_| format!("Timed out checking the daemon on {ADDRESS}"))?
                    .map(Some)
            }
        }
    }

    pub(crate) async fn status(&self) -> Result<rpc::DaemonLifecycleStatus> {
        let running = self.running().await?;
        snapshot(running.as_ref()).await
    }

    pub(crate) async fn install(
        &self,
        source: Option<&Path>,
    ) -> Result<rpc::DaemonLifecycleStatus> {
        let root = paths::data_dir()?;
        let _guard = lock(&root)?;
        let mut running = self.running().await?;
        let default_config = workspace_config()?;
        let registered = running.is_none()
            && root.join("installed.json").try_exists()?
            && Platform::registered().await?;
        let record = Installation::select(&root, running.as_ref(), registered, &default_config)?;
        let executable = paths::managed_executable(&root, VERSION);
        let target = executable.clone();
        let source = source.map(Path::to_owned);
        tokio::task::spawn_blocking(move || {
            stage_binary(&std::env::current_exe()?, source.as_deref(), &target)
        })
        .await??;
        let log = prepare_log()?;
        let custom = (record.workspace_config != default_config)
            .then_some(record.workspace_config.as_path());
        Platform::register(&executable, custom, &log, running.is_none()).await?;
        write_file(&root.join("installed.json"), &serde_json::to_vec(&record)?)?;
        if running.is_none() {
            running = Some(wait_for_daemon(&log).await?);
        }
        let status = snapshot(running.as_ref()).await?;
        if !status.startup_registered {
            return Err("The per-user login entry was not enabled".into());
        }
        Ok(status)
    }

    pub(crate) async fn uninstall(&self) -> Result<rpc::DaemonLifecycleStatus> {
        let _guard = lock(&paths::data_dir()?)?;
        let running = self.running().await?;
        Platform::unregister().await?;
        let mut status = snapshot(None).await?;
        if status.startup_registered {
            return Err("The per-user login entry is still enabled".into());
        }
        if let Some(profile) = running.as_ref().and_then(|s| s.profiles.as_ref()) {
            status.workspace_config = profile.clone();
        }
        match self {
            Self::Serving { stop, .. } => {
                // Tonic drains the in-flight response before shutting down.
                stop.send_replace(true);
            }
            Self::Local if running.is_some() => {
                client::stop().await?;
            }
            Self::Local => {}
        }
        Ok(status)
    }
}

async fn snapshot(running: Option<&rpc::DaemonStatus>) -> Result<rpc::DaemonLifecycleStatus> {
    snapshot_at(&paths::data_dir()?, Platform::registered().await?, running)
}

fn snapshot_at(
    root: &Path,
    startup_registered: bool,
    running: Option<&rpc::DaemonStatus>,
) -> Result<rpc::DaemonLifecycleStatus> {
    let record = Installation::load(root)?;
    let executable = paths::managed_executable(root, &record.version);
    let installed = executable.is_file();
    let config = running
        .and_then(|s| s.profiles.clone())
        .unwrap_or_else(|| record.workspace_config.to_string_lossy().into_owned());
    Ok(rpc::DaemonLifecycleStatus {
        installed,
        installed_executable: executable.to_string_lossy().into_owned(),
        installed_version: if installed {
            record.version
        } else {
            String::new()
        },
        startup_registered,
        startup_mechanism: Platform::MECHANISM.into(),
        running: running.is_some(),
        running_executable: running
            .and_then(|s| s.executable.clone())
            .unwrap_or_default(),
        running_version: running.map(|s| s.version.clone()).unwrap_or_default(),
        workspace_config: config,
        log_path: paths::log_path()?.to_string_lossy().into_owned(),
        host_operating_system: std::env::consts::OS.into(),
        host_architecture: host_architecture(),
    })
}

async fn probe() -> Result<rpc::DaemonStatus> {
    Ok(client::connect()
        .await?
        .status(rpc::Empty {})
        .await?
        .into_inner())
}

async fn wait_for_daemon(log: &Path) -> Result<rpc::DaemonStatus> {
    let deadline = Instant::now() + Duration::from_secs(10);
    while Instant::now() < deadline {
        if let Ok(Ok(status)) = timeout(Duration::from_millis(500), probe()).await {
            return Ok(status);
        }
        sleep(Duration::from_millis(100)).await;
    }
    Err(format!(
        "Daemon did not answer on {ADDRESS} after installation. See {}",
        log.display()
    )
    .into())
}

fn lock(root: &Path) -> Result<File> {
    fs::create_dir_all(root)?;
    let lock = OpenOptions::new()
        .create(true)
        .truncate(false)
        .write(true)
        .open(root.join("install.lock"))?;
    lock.try_lock().map_err(io::Error::from)?;
    Ok(lock)
}

fn same_binary(left: &Path, right: &Path) -> io::Result<bool> {
    fn digest(path: &Path) -> io::Result<impl AsRef<[u8]>> {
        let mut hash = Sha256::new();
        io::copy(&mut File::open(path)?, &mut hash)?;
        Ok(hash.finalize())
    }
    Ok(left.is_file()
        && right.is_file()
        && fs::metadata(left)?.len() == fs::metadata(right)?.len()
        && digest(left)?.as_ref() == digest(right)?.as_ref())
}

fn stage_binary(current: &Path, source: Option<&Path>, target: &Path) -> Result<()> {
    // Never turn a client-provided filename into an arbitrary login command.
    if let Some(source) = source.filter(|source| !source.as_os_str().is_empty())
        && (!source.is_absolute() || !same_binary(source, current)?)
    {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "executable must identify this daemon or a byte-identical copy",
        )
        .into());
    }

    let directory = target.parent().expect("managed executable has a directory");
    fs::create_dir_all(directory)?;
    // In particular, Windows denies writes to a running image. Reinstalling
    // identical bytes never requires stopping a daemon or its live sessions.
    if !target.is_symlink() && same_binary(current, target)? {
        paths::make_executable(target)?;
        return Ok(());
    }
    let mut file = NamedTempFile::new_in(directory)?;
    io::copy(&mut File::open(current)?, &mut file)?;
    paths::make_executable(file.path())?;
    file.as_file().sync_all()?;
    file.persist(target).map_err(|err| err.error)?;
    Ok(())
}

fn write_file(path: &Path, data: &[u8]) -> io::Result<()> {
    let parent = path.parent().expect("managed files have a directory");
    fs::create_dir_all(parent)?;
    let mut file = NamedTempFile::new_in(parent)?;
    file.write_all(data)?;
    file.as_file().sync_all()?;
    file.persist(path).map_err(|err| err.error)?;
    Ok(())
}

#[cfg(unix)]
fn remove_file(path: &Path) -> io::Result<()> {
    match fs::remove_file(path) {
        Err(err) if err.kind() == io::ErrorKind::NotFound => Ok(()),
        result => result,
    }
}

#[cfg(unix)]
async fn run(command: &mut tokio::process::Command) -> Result<std::process::Output> {
    let name = command
        .as_std()
        .get_program()
        .to_string_lossy()
        .into_owned();
    let output = timeout(Duration::from_secs(12), command.kill_on_drop(true).output())
        .await
        .map_err(|_| format!("{name} timed out"))??;
    Ok(output)
}

#[cfg(unix)]
async fn checked(command: &mut tokio::process::Command) -> Result<()> {
    let output = run(command).await?;
    if !output.status.success() {
        return Err(format!(
            "{} failed ({}): {}",
            command.as_std().get_program().to_string_lossy(),
            output.status,
            String::from_utf8_lossy(&output.stderr).trim()
        )
        .into());
    }
    Ok(())
}
