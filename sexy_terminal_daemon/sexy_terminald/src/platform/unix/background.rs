use std::{
    fs::OpenOptions,
    io,
    os::unix::process::CommandExt,
    path::Path,
    process::{Command, ExitStatus, Stdio},
    time::Duration,
};

use crate::Result;

use crate::client::background::BackgroundLaunch;

pub(crate) struct PosixLaunch(tokio::process::Child);

impl BackgroundLaunch for PosixLaunch {
    async fn start(executable: &Path, profile: Option<&Path>, log: &Path) -> Result<Self> {
        let log = OpenOptions::new().append(true).open(log)?;
        let mut command = Command::new(executable);
        command
            .args(["daemon", "serve"])
            .stdin(Stdio::null())
            .stdout(Stdio::from(log.try_clone()?))
            .stderr(Stdio::from(log));
        if let Some(profile) = profile {
            command.arg("--config").arg(profile);
        }

        // setsid also drops the inherited controlling terminal on Linux.
        // The callback only makes an async-signal-safe syscall before exec.
        unsafe {
            command.pre_exec(|| {
                if libc::setsid() == -1 {
                    Err(io::Error::last_os_error())
                } else {
                    Ok(())
                }
            });
        }

        let child = tokio::process::Command::from(command).spawn()?;
        eprintln!("Daemon PID {:?}", child.id());
        Ok(Self(child))
    }

    fn try_wait(&mut self) -> io::Result<Option<ExitStatus>> {
        self.0.try_wait()
    }

    async fn cancel(&mut self) -> Result<()> {
        self.0.start_kill()?;
        tokio::time::timeout(Duration::from_millis(500), self.0.wait()).await??;
        Ok(())
    }
}
