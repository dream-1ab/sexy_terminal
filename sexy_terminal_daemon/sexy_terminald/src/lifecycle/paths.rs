use std::{
    env,
    fs::{self, OpenOptions},
    io,
    path::{Path, PathBuf},
};

pub(super) fn absolute_env(key: &str) -> Option<PathBuf> {
    env::var_os(key)
        .map(PathBuf::from)
        .filter(|p| p.is_absolute())
}

fn required(key: &str) -> io::Result<PathBuf> {
    absolute_env(key).ok_or_else(|| {
        io::Error::new(
            io::ErrorKind::NotFound,
            format!("Cannot determine directory from {key}"),
        )
    })
}

#[cfg(unix)]
pub(super) fn home() -> io::Result<PathBuf> {
    required("HOME")
}

#[cfg(unix)]
fn xdg(key: &str, fallback: &str) -> io::Result<PathBuf> {
    absolute_env(key).map_or_else(|| Ok(home()?.join(fallback)), Ok)
}

// Login managers don't source the shell that ran install. Pass only the
// absolute directory overrides the daemon itself uses.
#[cfg(unix)]
pub(super) fn xdg_overrides() -> impl Iterator<Item = (&'static str, PathBuf)> {
    ["XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_STATE_HOME"]
        .into_iter()
        .filter_map(|key| absolute_env(key).map(|dir| (key, dir)))
}

pub(super) fn data_dir() -> io::Result<PathBuf> {
    #[cfg(windows)]
    let root = required("LOCALAPPDATA")?;
    #[cfg(unix)]
    let root = xdg("XDG_DATA_HOME", ".local/share")?;
    Ok(root.join("sexy_terminald"))
}

pub(super) fn managed_executable(root: &Path, version: &str) -> PathBuf {
    root.join("bin")
        .join(version)
        .join(format!("sexy_terminald{}", env::consts::EXE_SUFFIX))
}

pub(super) fn config_dir() -> io::Result<PathBuf> {
    #[cfg(unix)]
    let root = xdg("XDG_CONFIG_HOME", ".config")?;
    #[cfg(windows)]
    let root = absolute_env("XDG_CONFIG_HOME").map_or_else(|| required("APPDATA"), Ok)?;
    Ok(root)
}

pub(crate) fn workspace_config() -> io::Result<PathBuf> {
    Ok(config_dir()?.join("sexy_terminald").join("workspaces.json"))
}

pub(super) fn log_path() -> io::Result<PathBuf> {
    #[cfg(windows)]
    let directory = data_dir()?;
    #[cfg(unix)]
    let directory = xdg("XDG_STATE_HOME", ".local/state")?.join("sexy_terminald");
    Ok(directory.join("daemon.log"))
}

pub(crate) fn prepare_log() -> io::Result<PathBuf> {
    let path = log_path()?;
    let mut builder = fs::DirBuilder::new();
    builder.recursive(true);
    let mut options = OpenOptions::new();
    options.create(true).append(true);
    #[cfg(unix)]
    {
        use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt};
        builder.mode(0o700);
        options.mode(0o600);
    }
    builder.create(path.parent().expect("log directory"))?;
    #[cfg(unix)]
    options.open(&path)?;
    #[cfg(windows)]
    if let Err(error) = options.create_new(true).open(&path)
        && error.kind() != io::ErrorKind::AlreadyExists
    {
        return Err(error);
    }
    Ok(path)
}

#[cfg(unix)]
pub(super) fn make_executable(path: &Path) -> io::Result<()> {
    use std::os::unix::fs::PermissionsExt;
    if path.metadata()?.permissions().mode() & 0o777 != 0o700 {
        fs::set_permissions(path, fs::Permissions::from_mode(0o700))?;
    }
    Ok(())
}

#[cfg(windows)]
pub(super) fn make_executable(_: &Path) -> io::Result<()> {
    Ok(())
}
