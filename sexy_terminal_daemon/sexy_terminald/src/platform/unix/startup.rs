use crate::Result;
use std::{fs, io, path::Path, time::Duration};
use tokio::time::timeout;

pub(crate) fn remove_file(path: &Path) -> io::Result<()> {
    match fs::remove_file(path) {
        Err(err) if err.kind() == io::ErrorKind::NotFound => Ok(()),
        result => result,
    }
}

pub(crate) async fn run(command: &mut tokio::process::Command) -> Result<std::process::Output> {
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

pub(crate) async fn checked(command: &mut tokio::process::Command) -> Result<()> {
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
