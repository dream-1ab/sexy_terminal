use std::{
    io,
    path::{Path, PathBuf},
    process::ExitStatus,
    time::Duration,
};

use crate::{ADDRESS, Result, rpc};

use super::connect;

#[cfg(unix)]
use crate::platform::unix::background::PosixLaunch as PlatformLaunch;
#[cfg(windows)]
use crate::platform::windows::background::WindowsLaunch as PlatformLaunch;

pub(crate) trait BackgroundLaunch: Sized {
    async fn start(executable: &Path, profile: Option<&Path>, log: &Path) -> Result<Self>;

    fn try_wait(&mut self) -> io::Result<Option<ExitStatus>> {
        Ok(None)
    }

    async fn cancel(&mut self) -> Result<()>;
}

pub async fn start(profiles: Option<PathBuf>) -> Result<()> {
    start_executable(
        &std::env::current_exe()?,
        profiles.as_deref(),
        &crate::lifecycle::prepare_log()?,
    )
    .await
}

pub(crate) async fn start_executable(
    executable: &Path,
    profile: Option<&Path>,
    log_path: &Path,
) -> Result<()> {
    eprintln!("Checking daemon address {ADDRESS}");
    // A connect can stall when the host drops packets to an unused port.
    drop(std::net::TcpListener::bind(ADDRESS).map_err(|error| {
        io::Error::new(error.kind(), format!("Cannot bind {ADDRESS}: {error}"))
    })?);
    eprintln!("Launching background daemon. Log: {}", log_path.display());
    let mut launch = PlatformLaunch::start(executable, profile, log_path).await?;
    eprintln!("Waiting for gRPC readiness (5 s)");
    let mut last_probe = String::from("no readiness probe completed");
    let deadline = tokio::time::Instant::now() + Duration::from_secs(5);
    while tokio::time::Instant::now() < deadline {
        if let Some(status) = launch.try_wait()? {
            return Err(format!(
                "Daemon failed to start ({status}). See {} for details.",
                log_path.display()
            )
            .into());
        }
        let probe_deadline = deadline.min(tokio::time::Instant::now() + Duration::from_millis(500));
        let ready = tokio::time::timeout_at(probe_deadline, async {
            let mut client = connect().await?;
            client.status(rpc::Empty {}).await?;
            Ok::<(), Box<dyn std::error::Error + Send + Sync>>(())
        })
        .await;
        match ready {
            Ok(Ok(())) => {
                println!("Daemon listening on {ADDRESS}. Log: {}", log_path.display());
                return Ok(());
            }
            Ok(Err(error)) => last_probe = error.to_string(),
            Err(_) => last_probe = "gRPC readiness probe timed out".into(),
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    eprintln!("Readiness deadline elapsed; last probe: {last_probe}. Stopping the launched daemon");
    if let Err(error) = launch.cancel().await {
        eprintln!("Could not stop the launched daemon: {error}");
    }
    Err(format!(
        "Timed out waiting for daemon startup on {ADDRESS}. See {} for details.",
        log_path.display()
    )
    .into())
}
