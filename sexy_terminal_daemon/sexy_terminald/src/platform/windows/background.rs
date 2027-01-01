use std::{
    fs::{File, OpenOptions},
    io,
    os::windows::{io::AsRawHandle, process::CommandExt},
    path::Path,
    process::{Command, ExitStatus, Stdio},
    time::Duration,
};

use tokio::process::Child;
use windows_sys::Win32::{
    Foundation::{HANDLE_FLAG_INHERIT, SetHandleInformation},
    Storage::FileSystem::{FILE_TYPE_PIPE, GetFileType},
};

use crate::{
    Result,
    platform::windows::task_scheduler::{
        CREATE_NO_WINDOW, TASK_ACCESS, encode, literal, run_scheduler,
    },
};

use crate::client::background::BackgroundLaunch;

pub(crate) enum WindowsLaunch {
    Local(Child),
    Scheduled { _lock: File },
}

// Redirecting the child's stdio alone leaves other inheritable handles open.
// Flutter waits for EOF on the launcher's pipes after "daemon start" exits.
fn exclude_launcher_pipe(stream: &impl AsRawHandle) -> io::Result<()> {
    let handle = stream.as_raw_handle();
    // SAFETY: stream owns the handle for this call. Detached processes may
    // have no standard handles. Only the pipe's inheritance flag is changed.
    unsafe {
        if !handle.is_null()
            && GetFileType(handle) == FILE_TYPE_PIPE
            && SetHandleInformation(handle, HANDLE_FLAG_INHERIT, 0) == 0
        {
            return Err(io::Error::last_os_error());
        }
    }
    Ok(())
}

impl BackgroundLaunch for WindowsLaunch {
    async fn start(executable: &Path, profile: Option<&Path>, log: &Path) -> Result<Self> {
        if std::env::var_os("SSH_CONNECTION").is_none() {
            exclude_launcher_pipe(&io::stdin())?;
            exclude_launcher_pipe(&io::stdout())?;
            exclude_launcher_pipe(&io::stderr())?;
            let log = OpenOptions::new().append(true).open(log)?;
            let mut command = Command::new(executable);
            command
                .args(["daemon", "serve"])
                .stdin(Stdio::null())
                .stdout(Stdio::from(log.try_clone()?))
                .stderr(Stdio::from(log))
                .creation_flags(CREATE_NO_WINDOW);
            if let Some(profile) = profile {
                command.arg("--config").arg(profile);
            }
            return Ok(Self::Local(tokio::process::Command::from(command).spawn()?));
        }

        // A Windows SSH session can terminate its child processes on disconnect.
        // Start the server through Task Scheduler under the same Windows account.
        let lock = OpenOptions::new()
            .write(true)
            .create(true)
            .truncate(false)
            .open(log.with_file_name("launch.lock"))?;
        lock.try_lock()?;

        let mut serve = String::from("$ProgressPreference = 'SilentlyContinue'\n");
        for name in ["HOME", "XDG_CONFIG_HOME", "PATH"] {
            if let Some(value) = std::env::var_os(name) {
                serve.push_str(&format!(
                    "$env:{name} = {}\n",
                    literal(&value.to_string_lossy())
                ));
            }
        }
        serve.push_str(&format!(
            "& {} daemon serve",
            literal(&executable.to_string_lossy())
        ));
        if let Some(profile) = profile {
            serve.push_str(&format!(
                " --config {}",
                literal(&profile.to_string_lossy())
            ));
        }
        serve.push_str(&format!(
            " 2>&1 | Out-File -LiteralPath {} -Append -Encoding utf8\nexit $LASTEXITCODE\n",
            literal(&log.to_string_lossy())
        ));
        let arguments = format!(
            "-NoProfile -NonInteractive -EncodedCommand {}",
            encode(&serve)
        );
        let cwd = std::env::current_dir()?;
        let script = format!(
            r#"{TASK_NAME}
for ($attempt = 0; $attempt -lt 10; $attempt++) {{
    $task = Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
    if (!$task -or $task.State -ne 'Running') {{ break }}
    Start-Sleep -Milliseconds 100
}}
if ($task.State -eq 'Running') {{ throw 'The daemon task is already running.' }}
$action = New-ScheduledTaskAction -Execute (Join-Path $PSHOME 'powershell.exe') -Argument {} -WorkingDirectory {}
$principal = New-ScheduledTaskPrincipal -UserId $identity.Name -LogonType S4U
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName $name -Action $action -Principal $principal -Settings $settings -Force | Out-Null
{TASK_ACCESS}
Set-DaemonTaskAccess 'FRSD'
Start-ScheduledTask -TaskName $name
"#,
            literal(&arguments),
            literal(&cwd.to_string_lossy())
        );
        run_scheduler(&script).await?;
        Ok(Self::Scheduled { _lock: lock })
    }

    fn try_wait(&mut self) -> io::Result<Option<ExitStatus>> {
        match self {
            Self::Local(child) => child.try_wait(),
            Self::Scheduled { .. } => Ok(None),
        }
    }

    async fn cancel(&mut self) -> Result<()> {
        match self {
            Self::Local(child) => {
                child.start_kill()?;
                tokio::time::timeout(Duration::from_millis(500), child.wait()).await??;
                Ok(())
            }
            Self::Scheduled { .. } => {
                run_scheduler(&format!("{TASK_NAME}\nStop-ScheduledTask -TaskName $name")).await?;
                Ok(())
            }
        }
    }
}

const TASK_NAME: &str = r#"
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$name = 'SexyTerminalDaemon-SSH-' + $identity.User.Value
"#;

#[test]
fn background_process_cannot_keep_the_launchers_pipe_open() -> io::Result<()> {
    use windows_sys::Win32::Foundation::GetHandleInformation;
    let (_reader, writer) = io::pipe()?;
    let handle = writer.as_raw_handle();
    // SAFETY: writer keeps this test pipe handle valid throughout the test.
    unsafe {
        assert_ne!(
            SetHandleInformation(handle, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT),
            0
        );
        exclude_launcher_pipe(&writer)?;
        let mut flags = 0;
        assert_ne!(GetHandleInformation(handle, &mut flags), 0);
        assert_eq!(flags & HANDLE_FLAG_INHERIT, 0);
    }
    Ok(())
}
