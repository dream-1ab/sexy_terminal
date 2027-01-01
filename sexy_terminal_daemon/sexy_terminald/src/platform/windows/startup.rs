use std::path::Path;

use crate::platform::windows::task_scheduler::{TASK_ACCESS, literal, run_scheduler};

use crate::{Result, lifecycle::Startup};

// GetSystemInfo describes the emulated x64 process on Windows on ARM.
pub(crate) fn native_architecture() -> Option<&'static str> {
    use windows_sys::Win32::System::{
        SystemInformation::{IMAGE_FILE_MACHINE_AMD64, IMAGE_FILE_MACHINE_ARM64},
        Threading::{GetCurrentProcess, IsWow64Process2},
    };

    let (mut process, mut native) = (0, 0);
    // SAFETY: the process pseudo-handle is valid and both outputs are writable.
    if unsafe { IsWow64Process2(GetCurrentProcess(), &mut process, &mut native) } == 0 {
        return None;
    }
    match native {
        IMAGE_FILE_MACHINE_ARM64 => Some("arm64"),
        IMAGE_FILE_MACHINE_AMD64 => Some("x86_64"),
        _ => None,
    }
}

// The temporary SSH task has a different name and no trigger. Starting or
// restarting a daemon over SSH must never replace the user's login task.
const LOGIN_TASK: &str = r#"
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$name = 'SexyTerminalDaemon-' + $identity.User.Value
function Get-DaemonTask([string] $taskName) {
    try {
        Get-ScheduledTask -TaskPath '\' -TaskName $taskName -ErrorAction Stop
    } catch {
        if ($_.CategoryInfo.Category -ne 'ObjectNotFound') { throw }
    }
}
"#;

pub(crate) struct ScheduledTask;

impl Startup for ScheduledTask {
    const MECHANISM: &'static str = "task-scheduler";

    async fn registered() -> Result<bool> {
        let result = run_scheduler(&format!(
            r#"{LOGIN_TASK}
$task = Get-DaemonTask $name
$logon = $task.Triggers | Where-Object {{
    $_.CimClass.CimClassName -eq 'MSFT_TaskLogonTrigger' -and $_.Enabled -and
        $_.UserId -in @($identity.Name, $identity.User.Value)
}}
if ($task -and $task.Settings.Enabled -and $logon) {{ 'enabled' }} else {{ 'disabled' }}
"#
        ))
        .await?;
        Ok(result == "enabled")
    }

    async fn register(
        executable: &Path,
        config: Option<&Path>,
        log: &Path,
        start: bool,
    ) -> Result<()> {
        // Task Scheduler does not inherit shell-only overrides. Initialize a
        // missing default workspace before passing its path to --config.
        let config = match config {
            Some(path) => Some(path.to_owned()),
            None if crate::platform::absolute_env("XDG_CONFIG_HOME").is_some() => {
                Some(crate::profiles::load_standard_config()?.0)
            }
            None => None,
        };
        let arguments = match config.as_deref() {
            Some(path) => format!("daemon start --config \"{}\"", path.display()),
            None => "daemon start".into(),
        };
        // The scheduled action has no SSH parent. It runs the ordinary local
        // launcher, which opens daemon.log and starts serve without a window.
        let script = format!(
            r#"{LOGIN_TASK}
$action = New-ScheduledTaskAction -Execute {} -Argument {} -WorkingDirectory $env:USERPROFILE
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $identity.Name
$principal = New-ScheduledTaskPrincipal -UserId $identity.Name -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
{TASK_ACCESS}
Set-DaemonTaskAccess 'FRFWFXSD'
"#,
            literal(&executable.to_string_lossy()),
            literal(&arguments),
        );
        run_scheduler(&script).await?;
        if start {
            // SSH installation can precede an interactive login. Start now
            // through the same launcher used by the CLI in this session.
            crate::client::start_executable(executable, config.as_deref(), log).await?;
        }
        Ok(())
    }

    async fn unregister() -> Result<()> {
        run_scheduler(&format!(
            r#"{LOGIN_TASK}
foreach ($taskName in @($name, ('SexyTerminalDaemon-SSH-' + $identity.User.Value))) {{
    $task = Get-DaemonTask $taskName
    if ($task) {{ Unregister-ScheduledTask -InputObject $task -Confirm:$false }}
}}
exit 0
"#
        ))
        .await?;
        Ok(())
    }
}
