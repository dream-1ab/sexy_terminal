use std::{
    os::windows::process::CommandExt,
    process::{Command, Stdio},
    time::Duration,
};

use crate::Result;
use base64::{Engine as _, engine::general_purpose::STANDARD};

pub(crate) const CREATE_NO_WINDOW: u32 = 0x08000000;

// An elevated SSH session registers tasks owned by Administrators. Let the
// same account manage its limited login task (read/write/execute/delete) and
// remove the separate SSH task (read/delete) from its ordinary desktop.
// Only used immediately after registering our own SID-qualified task.
pub(crate) const TASK_ACCESS: &str = r#"
function Set-DaemonTaskAccess([string] $rights) {
    $caller = [Security.Principal.WindowsPrincipal]::new($identity)
    if (!$caller.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { return }
    $scheduler = New-Object -ComObject 'Schedule.Service'
    $scheduler.Connect()
    $task = $scheduler.GetFolder('\').GetTask($name)
    $task.SetSecurityDescriptor("D:(A;;$rights;;;$($identity.User.Value))(A;;FA;;;SY)(A;;FA;;;BA)", 0)
}
"#;

pub(crate) fn literal(value: &str) -> String {
    format!("'{}'", value.replace('\'', "''"))
}

pub(crate) fn encode(script: &str) -> String {
    STANDARD.encode(
        script
            .encode_utf16()
            .flat_map(u16::to_le_bytes)
            .collect::<Vec<_>>(),
    )
}

pub(crate) async fn run_scheduler(script: &str) -> Result<String> {
    let mut command = Command::new("powershell.exe");
    command
        .args([
            "-NoProfile",
            "-NonInteractive",
            "-OutputFormat",
            "Text",
            "-EncodedCommand",
            &encode(script),
        ])
        .stdin(Stdio::null())
        .creation_flags(CREATE_NO_WINDOW);
    let output = tokio::time::timeout(
        Duration::from_secs(12),
        tokio::process::Command::from(command)
            .kill_on_drop(true)
            .output(),
    )
    .await
    .map_err(|_| "Windows Task Scheduler command timed out")??;
    if !output.status.success() {
        return Err(format!(
            "Windows Task Scheduler failed ({}): {}",
            output.status,
            String::from_utf8_lossy(&output.stderr).trim()
        )
        .into());
    }
    Ok(String::from_utf8_lossy(&output.stdout).trim().to_owned())
}

#[test]
fn powershell_uses_quoted_literals_and_utf16le() {
    let script = literal(r"C:\users\O'Brien\仕事\$test");
    assert_eq!(script, r"'C:\users\O''Brien\仕事\$test'");
    let bytes = STANDARD.decode(encode(&script)).unwrap();
    let units: Vec<_> = bytes
        .chunks_exact(2)
        .map(|pair| u16::from_le_bytes([pair[0], pair[1]]))
        .collect();
    assert_eq!(String::from_utf16(&units).unwrap(), script);
}
