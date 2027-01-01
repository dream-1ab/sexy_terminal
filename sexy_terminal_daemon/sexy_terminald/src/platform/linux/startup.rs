use std::path::{Path, PathBuf};

use tokio::process::Command;

use crate::{
    Result,
    lifecycle::{Startup, paths, write_file},
    platform::unix::startup::{checked, remove_file, run},
};

const UNIT: &str = "sexy-terminald.service";

pub(crate) struct SystemdUser;

fn unit_path() -> Result<PathBuf> {
    Ok(paths::config_dir()?.join("systemd/user").join(UNIT))
}

fn systemctl() -> Command {
    let mut command = Command::new("systemctl");
    command.arg("--user");
    command
}

impl Startup for SystemdUser {
    const MECHANISM: &'static str = "systemd-user";

    async fn registered() -> Result<bool> {
        if !unit_path()?.try_exists()? {
            return Ok(false);
        }
        let result = run(systemctl().args(["is-enabled", UNIT])).await?;
        match String::from_utf8_lossy(&result.stdout).trim() {
            "enabled" => Ok(true),
            "" if !result.status.success() => Err(format!(
                "Could not query the systemd user service: {}",
                String::from_utf8_lossy(&result.stderr).trim()
            )
            .into()),
            _ => Ok(false),
        }
    }

    async fn register(
        executable: &Path,
        config: Option<&Path>,
        log: &Path,
        start: bool,
    ) -> Result<()> {
        let unit = unit_path()?;
        // Check the user manager before modifying the unit on headless hosts.
        checked(systemctl().arg("daemon-reload")).await?;
        write_file(&unit, unit_contents(executable, config, log)?.as_bytes())?;
        // enable reloads the manager, including an updated ExecStart on upgrade.
        let mut command = systemctl();
        command.arg("enable");
        if start {
            command.arg("--now");
        }
        // An SSH session may have a different XDG_CONFIG_HOME from the
        // user manager. An absolute path lets systemd link the unit.
        checked(command.arg(unit)).await
    }

    async fn unregister() -> Result<()> {
        let unit = unit_path()?;
        if unit.try_exists()? {
            // --now would kill an in-flight UninstallDaemon RPC. A successful
            // stop request lets the main process drain its clients and sessions.
            checked(systemctl().args(["disable", UNIT])).await?;
            remove_file(&unit)?;
            checked(systemctl().arg("daemon-reload")).await?;
        }
        Ok(())
    }
}

fn unit_contents(executable: &Path, config: Option<&Path>, log: &Path) -> Result<String> {
    fn path(path: &Path) -> Result<String> {
        let value = path.to_str().ok_or("systemd requires UTF-8 paths")?;
        if value.contains(['\r', '\n']) {
            return Err("systemd paths cannot contain line breaks".into());
        }
        Ok(value.replace('%', "%%"))
    }
    fn quoted_value(value: &Path) -> Result<String> {
        Ok(path(value)?.replace('\\', "\\\\").replace('"', "\\\""))
    }
    fn argument(value: &Path) -> Result<String> {
        // ExecStart expands dollar signs. Environment does not.
        Ok(format!("\"{}\"", quoted_value(value)?.replace('$', "$$")))
    }

    // systemd rejects e.g. apostrophes in the executable name, even quoted.
    // env execs the absolute path as an ordinary argument, without a shell.
    let mut exec = format!("/usr/bin/env {} daemon serve", argument(executable)?);
    if let Some(config) = config {
        exec.push_str(&format!(" --config {}", argument(config)?));
    }
    let mut environment = String::new();
    for (key, dir) in crate::platform::unix::paths::xdg_overrides() {
        environment.push_str(&format!("Environment=\"{key}={}\"\n", quoted_value(&dir)?));
    }
    let log = path(log)?;
    Ok(format!(
        "[Unit]
Description=Sexy Terminal daemon

[Service]
{environment}ExecStart={exec}
StandardOutput=append:{log}
StandardError=inherit

[Install]
WantedBy=default.target
"
    ))
}

#[test]
fn systemd_unit_quotes_each_argument_and_rejects_line_breaks() {
    let unit = unit_contents(
        Path::new("/user's dir/daemon"),
        Some(Path::new("/work/50% of $HOME/\"shell\".json")),
        Path::new("/logs/100% complete"),
    )
    .unwrap();
    assert!(unit.contains(r#"ExecStart=/usr/bin/env "/user's dir/daemon" daemon serve --config "/work/50%% of $$HOME/\"shell\".json""#));
    assert!(unit.contains("StandardOutput=append:/logs/100%% complete"));
    assert!(unit_contents(Path::new("/bad\npath"), None, Path::new("/log")).is_err());
}
