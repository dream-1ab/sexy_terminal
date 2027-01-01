use std::{fs, io, os::unix::fs::PermissionsExt, path::Path};

pub(crate) fn unix_mode(metadata: &fs::Metadata) -> Option<u32> {
    Some(metadata.permissions().mode() & 0o7777)
}

pub(crate) async fn remove_non_directory(path: &Path, _: fs::FileType) -> io::Result<()> {
    tokio::fs::remove_file(path).await
}
