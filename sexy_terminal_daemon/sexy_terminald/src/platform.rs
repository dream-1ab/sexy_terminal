use std::{env, io, path::PathBuf};

#[cfg(target_os = "linux")]
pub(crate) mod linux;
#[cfg(target_os = "macos")]
pub(crate) mod macos;
#[cfg(unix)]
pub(crate) mod unix;
#[cfg(windows)]
pub(crate) mod windows;

pub(crate) fn absolute_env(key: &str) -> Option<PathBuf> {
    env::var_os(key)
        .map(PathBuf::from)
        .filter(|p| p.is_absolute())
}

pub(crate) fn required(key: &str) -> io::Result<PathBuf> {
    absolute_env(key).ok_or_else(|| {
        io::Error::new(
            io::ErrorKind::NotFound,
            format!("Cannot determine directory from {key}"),
        )
    })
}

#[cfg(target_os = "linux")]
pub(crate) use linux::filesystem::move_exclusive;
#[cfg(target_os = "macos")]
pub(crate) use macos::filesystem::move_exclusive;
#[cfg(unix)]
pub(crate) use unix::filesystem::{remove_non_directory, unix_mode};
#[cfg(unix)]
pub(crate) use unix::terminal::get_default_shell;
#[cfg(windows)]
pub(crate) use windows::filesystem::move_exclusive;
#[cfg(windows)]
pub(crate) use windows::filesystem::{remove_non_directory, unix_mode};
#[cfg(windows)]
pub(crate) use windows::terminal::get_default_shell;
