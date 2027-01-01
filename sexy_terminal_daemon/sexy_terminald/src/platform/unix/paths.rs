use crate::platform::{absolute_env, required};
use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt};
use std::{
    fs, io,
    path::{Path, PathBuf},
};

pub(crate) fn home() -> io::Result<PathBuf> {
    required("HOME")
}

fn xdg(key: &str, fallback: &str) -> io::Result<PathBuf> {
    absolute_env(key).map_or_else(|| Ok(home()?.join(fallback)), Ok)
}

// Login managers don't source the shell that ran install. Pass only the
// absolute directory overrides the daemon itself uses.
pub(crate) fn xdg_overrides() -> impl Iterator<Item = (&'static str, PathBuf)> {
    ["XDG_CONFIG_HOME", "XDG_DATA_HOME", "XDG_STATE_HOME"]
        .into_iter()
        .filter_map(|key| absolute_env(key).map(|dir| (key, dir)))
}

pub(crate) fn make_executable(path: &Path) -> io::Result<()> {
    use std::os::unix::fs::PermissionsExt;
    if path.metadata()?.permissions().mode() & 0o777 != 0o700 {
        fs::set_permissions(path, fs::Permissions::from_mode(0o700))?;
    }
    Ok(())
}

pub(crate) fn data_root() -> io::Result<PathBuf> {
    xdg("XDG_DATA_HOME", ".local/share")
}

pub(crate) fn config_dir() -> io::Result<PathBuf> {
    xdg("XDG_CONFIG_HOME", ".config")
}

pub(crate) fn log_dir() -> io::Result<PathBuf> {
    Ok(xdg("XDG_STATE_HOME", ".local/state")?.join("sexy_terminald"))
}

pub(crate) fn create_log(path: &Path) -> io::Result<()> {
    fs::DirBuilder::new()
        .recursive(true)
        .mode(0o700)
        .create(path.parent().expect("log directory"))?;
    fs::OpenOptions::new()
        .create(true)
        .append(true)
        .mode(0o600)
        .open(path)?;
    Ok(())
}
