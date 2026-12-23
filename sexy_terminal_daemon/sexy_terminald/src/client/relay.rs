use std::{
    io::{self, Read, Write},
    net::{Shutdown, SocketAddr, TcpStream},
    time::Duration,
};

use crate::{ADDRESS, Result};

/// Relay one HTTP/2 connection. Stdout is reserved for protocol bytes.
pub(crate) fn run() -> Result<()> {
    let address: SocketAddr = ADDRESS.parse()?;
    eprintln!("Relay connecting to {address}");
    let mut daemon = TcpStream::connect_timeout(&address, Duration::from_secs(3))?;
    daemon.set_nodelay(true)?;
    let mut input_socket = daemon.try_clone()?;
    std::thread::Builder::new()
        .name("relay-stdin".into())
        .spawn(move || {
            if let Err(error) = io::copy(&mut io::stdin().lock(), &mut input_socket) {
                eprintln!("Relay input ended: {error}");
                let _ = input_socket.shutdown(Shutdown::Both);
            } else {
                let _ = input_socket.shutdown(Shutdown::Write);
            }
        })?;

    // The input thread may still be waiting on stdin when the daemon closes.
    // Returning from this command exits the process and releases that thread.
    let mut stdout = io::stdout().lock();
    let mut buffer = [0; 64 * 1024];
    loop {
        let size = daemon.read(&mut buffer)?;
        if size == 0 {
            break;
        }
        stdout.write_all(&buffer[..size])?;
        stdout.flush()?;
    }
    eprintln!("Relay connection closed");
    Ok(())
}
