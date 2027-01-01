use std::{
    io,
    os::fd::{AsRawFd, BorrowedFd, OwnedFd},
};

pub(crate) fn get_default_shell() -> String {
    std::env::var("SHELL").unwrap_or_else(|_| "/bin/bash".to_string())
}

pub(crate) fn reader_poll_fd(master: &dyn portable_pty::MasterPty) -> io::Result<OwnedFd> {
    let fd = master
        .as_raw_fd()
        .ok_or_else(|| io::Error::other("PTY master has no file descriptor"))?;
    // The caller still owns the master. Give the reader its own descriptor.
    unsafe { BorrowedFd::borrow_raw(fd) }.try_clone_to_owned()
}

pub(crate) fn read_ready(reader: &OwnedFd) -> io::Result<bool> {
    let mut fd = libc::pollfd {
        fd: reader.as_raw_fd(),
        events: libc::POLLIN,
        revents: 0,
    };
    // Wake periodically even if a descendant keeps the slave open.
    let ready = unsafe { libc::poll(&mut fd, 1, 50) };
    if ready < 0 {
        let error = io::Error::last_os_error();
        if error.kind() != io::ErrorKind::Interrupted {
            return Err(error);
        }
    }
    Ok(ready > 0)
}
