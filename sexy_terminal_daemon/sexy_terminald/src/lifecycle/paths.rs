use std::{
    env, io,
    path::{Path, PathBuf},
};

#[cfg(unix)]
use crate::platform::unix::paths as host;
#[cfg(windows)]
use crate::platform::windows::paths as host;

pub(crate) use host::{config_dir, make_executable};

pub(super) fn data_dir() -> io::Result<PathBuf> {
    Ok(host::data_root()?.join("sexy_terminald"))
}

pub(super) fn managed_executable(root: &Path, version: &str) -> PathBuf {
    root.join("bin")
        .join(version)
        .join(format!("sexy_terminald{}", env::consts::EXE_SUFFIX))
}

pub(crate) fn workspace_config() -> io::Result<PathBuf> {
    Ok(config_dir()?.join("sexy_terminald").join("workspaces.json"))
}

pub(super) fn log_path() -> io::Result<PathBuf> {
    Ok(host::log_dir()?.join("daemon.log"))
}

pub(crate) fn prepare_log() -> io::Result<PathBuf> {
    let path = log_path()?;
    host::create_log(&path)?;
    Ok(path)
}
