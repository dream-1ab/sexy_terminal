use std::{env, ffi::OsString, io, path::Path, process::Stdio, time::Duration};

use tokio::process::Command;

use super::AgentEnvironment;

pub(crate) async fn capture() -> AgentEnvironment {
    capture_shell().await.unwrap_or_else(|_| {
        env::vars_os()
            .map(|(key, value)| (environment_key(key), value))
            .collect()
    })
}

async fn capture_shell() -> io::Result<AgentEnvironment> {
    let output = tempfile::NamedTempFile::new()?;
    let mut command = shell_command(output.path());
    let status = tokio::time::timeout(
        Duration::from_secs(3),
        command
            .stdin(Stdio::null())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .kill_on_drop(true)
            .status(),
    )
    .await??;
    if !status.success() {
        return Err(io::Error::other("shell environment capture failed"));
    }
    parse(&tokio::fs::read(output.path()).await?)
}

#[cfg(unix)]
fn shell_command(output: &Path) -> Command {
    let mut command = Command::new("/bin/bash");
    // macOS installations commonly configure PATH in a login profile.
    let shell_flags = if cfg!(target_os = "macos") {
        "-ilc"
    } else {
        "-ic"
    };
    // Bash command -p can replace the child PATH on macOS.
    command
        .args([shell_flags, "/usr/bin/env -0 > \"$1\"", "bash"])
        .arg(output);
    command
}

#[cfg(windows)]
fn shell_command(output: &Path) -> Command {
    let mut command = Command::new("powershell.exe");
    command
        .args([
            "-NoLogo",
            "-NonInteractive",
            "-Command",
            "$path = $env:SEXY_TERMINAL_ENV_SNAPSHOT; Remove-Item Env:SEXY_TERMINAL_ENV_SNAPSHOT; $vars = @{}; foreach ($entry in [Environment]::GetEnvironmentVariables().GetEnumerator()) { $vars[$entry.Key] = $entry.Value }; [IO.File]::WriteAllText($path, (ConvertTo-Json -InputObject $vars -Compress))",
        ])
        .env("SEXY_TERMINAL_ENV_SNAPSHOT", output);
    command
}

#[cfg(unix)]
fn parse(bytes: &[u8]) -> io::Result<AgentEnvironment> {
    use std::os::unix::ffi::OsStringExt;

    let environment: AgentEnvironment = bytes
        .split(|&byte| byte == 0)
        .filter_map(|entry| {
            let separator = entry.iter().position(|&byte| byte == b'=')?;
            Some((
                OsString::from_vec(entry[..separator].to_vec()),
                OsString::from_vec(entry[separator + 1..].to_vec()),
            ))
        })
        .collect();
    if environment.is_empty() {
        return Err(io::Error::other("empty shell environment"));
    }
    Ok(environment)
}

#[cfg(windows)]
fn parse(bytes: &[u8]) -> io::Result<AgentEnvironment> {
    let variables: std::collections::BTreeMap<String, String> = serde_json::from_slice(bytes)?;
    Ok(variables
        .into_iter()
        .map(|(key, value)| (environment_key(key.into()), value.into()))
        .collect())
}

fn environment_key(key: OsString) -> OsString {
    #[cfg(windows)]
    return key.to_string_lossy().to_ascii_uppercase().into();
    #[cfg(unix)]
    key
}

#[cfg(all(test, unix))]
mod tests {
    use super::*;

    #[test]
    fn captures_multiline_and_non_utf8_values() {
        let vars = parse(b"PATH=/bin\0TOKEN=one=two\nthree\xff\0").unwrap();
        assert_eq!(vars[std::ffi::OsStr::new("PATH")], "/bin");
        assert_eq!(
            vars[std::ffi::OsStr::new("TOKEN")].as_encoded_bytes(),
            b"one=two\nthree\xff"
        );
    }
}
