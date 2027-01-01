use std::path::{Path, PathBuf};

use tokio::process::Command;

use crate::{
    Result,
    lifecycle::{Startup, write_file},
    platform::unix::startup::{checked, remove_file, run},
};

const LABEL: &str = "com.sexyterminal.daemon";

pub(crate) struct LaunchAgent;

fn plist_path() -> Result<PathBuf> {
    Ok(crate::platform::unix::paths::home()?
        .join("Library/LaunchAgents")
        .join(format!("{LABEL}.plist")))
}

fn domain() -> String {
    // SAFETY: geteuid has no preconditions.
    format!("gui/{}", unsafe { libc::geteuid() })
}

fn launchctl() -> Command {
    Command::new("/bin/launchctl")
}

async fn loaded(job: &str) -> Result<bool> {
    let output = run(launchctl().args(["print", job])).await?;
    match output.status.code() {
        Some(0) => Ok(true),
        Some(113 | 125) => Ok(false), // No job or no GUI login yet.
        _ => Err(String::from_utf8_lossy(&output.stderr).into_owned().into()),
    }
}

impl Startup for LaunchAgent {
    const MECHANISM: &'static str = "launch-agent";

    async fn registered() -> Result<bool> {
        let path = plist_path()?;
        if !path.try_exists()? {
            return Ok(false);
        }
        let output = run(launchctl().args(["print-disabled", &domain()])).await?;
        if !output.status.success() && output.status.code() != Some(125) {
            return Err(String::from_utf8_lossy(&output.stderr).into_owned().into());
        }
        let disabled = format!("\"{LABEL}\" => disabled");
        Ok(!String::from_utf8_lossy(&output.stdout)
            .lines()
            .any(|s| s.trim() == disabled))
    }

    async fn register(
        executable: &Path,
        config: Option<&Path>,
        log: &Path,
        start: bool,
    ) -> Result<()> {
        let path = plist_path()?;
        let domain = domain();
        let job = format!("{domain}/{LABEL}");
        write_file(&path, plist(executable, config, log)?.as_bytes())?;
        if loaded(&domain).await? {
            checked(launchctl().args(["enable", &job])).await?;
            if start {
                if loaded(&job).await? {
                    checked(launchctl().args(["bootout", &job])).await?;
                }
                checked(launchctl().args(["bootstrap", &domain]).arg(&path)).await?;
            }
        } else if start {
            // An SSH login can precede the first graphical login. launchd
            // will load the plist when the GUI domain becomes available.
            crate::client::start_executable(executable, config, log).await?;
        }
        Ok(())
    }

    async fn unregister() -> Result<()> {
        let job = format!("{}/{LABEL}", domain());
        if loaded(&job).await? {
            checked(launchctl().args(["bootout", &job])).await?;
        }
        remove_file(&plist_path()?)?;
        Ok(())
    }
}

fn plist(executable: &Path, config: Option<&Path>, log: &Path) -> Result<String> {
    fn escape(path: &Path) -> Result<String> {
        let text = path.to_str().ok_or("LaunchAgents require UTF-8 paths")?;
        Ok(text
            .replace('&', "&amp;")
            .replace('<', "&lt;")
            .replace('>', "&gt;"))
    }

    let executable = escape(executable)?;
    let log = escape(log)?;
    let mut environment = String::new();
    for (key, dir) in crate::platform::unix::paths::xdg_overrides() {
        environment.push_str(&format!(
            "<key>{key}</key><string>{}</string>",
            escape(&dir)?
        ));
    }
    let config = match config {
        Some(config) => format!(
            "<string>--config</string><string>{}</string>",
            escape(config)?
        ),
        None => String::new(),
    };
    // One login invocation. "daemon stop" must stay stopped, and a daemon
    // already serving an SSH session must not cause a launchd restart loop.
    Ok(format!(
        r#"<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>{LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>{executable}</string>
        <string>daemon</string>
        <string>start</string>
        {config}
    </array>
    <key>RunAtLoad</key><true/>
    <key>EnvironmentVariables</key><dict>{environment}</dict>
    <key>StandardOutPath</key><string>{log}</string>
    <key>StandardErrorPath</key><string>{log}</string>
</dict>
</plist>
"#
    ))
}

#[test]
fn launch_agent_starts_once_and_escapes_user_paths() {
    let xml = plist(
        Path::new("/user & guest/daemon"),
        Some(Path::new("/work/<shell>.json")),
        Path::new("/logs/A&B"),
    )
    .unwrap();
    assert!(xml.contains("<string>/user &amp; guest/daemon</string>"));
    assert!(xml.contains("<string>--config</string><string>/work/&lt;shell&gt;.json</string>"));
    assert!(xml.contains("<string>/logs/A&amp;B</string>"));
    assert!(xml.contains("<key>RunAtLoad</key><true/>"));
    assert!(!xml.contains("<key>KeepAlive</key>"));
}
