use std::{fs, io, path::Path};

pub(super) fn copy(source: &Path, destination: &Path) -> io::Result<()> {
    let kind = fs::symlink_metadata(source)?.file_type();
    if kind.is_dir()
        && destination
            .parent()
            .unwrap()
            .canonicalize()?
            .starts_with(source.canonicalize()?)
    {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "Cannot copy a folder into itself",
        ));
    }
    copy_entry(source, destination)
}

fn copy_entry(source: &Path, destination: &Path) -> io::Result<()> {
    let metadata = fs::symlink_metadata(source)?;
    if metadata.is_dir() {
        fs::create_dir(destination)?;
        let result = (|| {
            for entry in fs::read_dir(source)? {
                let entry = entry?;
                copy_entry(&entry.path(), &destination.join(entry.file_name()))?;
            }
            fs::set_permissions(destination, metadata.permissions())
        })();
        if result.is_err() {
            let _ = fs::remove_dir_all(destination);
        }
        result
    } else if metadata.is_file() {
        let mut source = fs::File::open(source)?;
        let mut output = tempfile::Builder::new()
            .prefix(".reminal-copy-")
            .suffix(".part")
            .tempfile_in(destination.parent().unwrap())?;
        io::copy(&mut source, &mut output)?;
        output.as_file().set_permissions(metadata.permissions())?;
        output
            .persist_noclobber(destination)
            .map_err(|error| error.error)?;
        Ok(())
    } else {
        Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "Copy supports regular files and directories",
        ))
    }
}
