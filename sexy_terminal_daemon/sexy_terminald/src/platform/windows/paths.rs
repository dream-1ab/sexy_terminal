use crate::platform::{absolute_env, required};
use std::{
    fs, io,
    path::{Path, PathBuf},
};

pub(crate) fn data_root() -> io::Result<PathBuf> {
    required("LOCALAPPDATA")
}

pub(crate) fn config_dir() -> io::Result<PathBuf> {
    absolute_env("XDG_CONFIG_HOME").map_or_else(|| required("APPDATA"), Ok)
}

pub(crate) fn log_dir() -> io::Result<PathBuf> {
    Ok(data_root()?.join("sexy_terminald"))
}

pub(crate) fn create_log(path: &Path) -> io::Result<()> {
    fs::create_dir_all(path.parent().expect("log directory"))?;
    if let Err(error) = fs::OpenOptions::new()
        .append(true)
        .create_new(true)
        .open(path)
        && error.kind() != io::ErrorKind::AlreadyExists
    {
        return Err(error);
    }
    Ok(())
}

pub(crate) fn make_executable(_: &Path) -> io::Result<()> {
    Ok(())
}
