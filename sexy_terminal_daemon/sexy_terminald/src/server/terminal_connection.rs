use std::{
    io,
    num::NonZeroU16,
    sync::{Arc, Mutex},
    thread::JoinHandle,
};

use portable_pty::{CommandBuilder, PtySize};
use tokio::sync::{broadcast, mpsc, oneshot, watch};

pub struct TerminalConnection<STATE> {
    id: String,
    name: String,
    internal_state: STATE,
}

#[derive(Debug, Clone, Copy)]
pub struct TerminalSize {
    ncols: u16,
    nrows: u16,
}

impl Default for TerminalSize {
    fn default() -> Self {
        Self {
            ncols: 80,
            nrows: 24,
        }
    }
}
use super::screen_updates::{ScreenSnapshot, ScreenState, ScreenUpdate, TerminalReplies};

const SCROLLBACK_LINES: usize = 6_000;

use super::terminal_input::TerminalCommand;

#[derive(Clone)]
pub struct TerminalHandle {
    screen: Arc<Mutex<ScreenState>>,
    screen_rx: Arc<broadcast::Receiver<ScreenUpdate>>,
    writer_tx: mpsc::Sender<TerminalCommand>,
    control_tx: mpsc::Sender<ControlCommand>,
}

pub struct NotStarted {
    size: Arc<Mutex<TerminalSize>>,
}
pub struct Running {
    writer_tx: mpsc::Sender<TerminalCommand>,
    screen: Arc<Mutex<ScreenState>>,
    screen_rx: Arc<broadcast::Receiver<ScreenUpdate>>,
    control_tx: mpsc::Sender<ControlCommand>,
    writer_stop: watch::Sender<()>,
    reader_stop: watch::Sender<()>,
    exit_rx: oneshot::Receiver<io::Result<portable_pty::ExitStatus>>,
    reader_thread: JoinHandle<()>,
    writer_thread: JoinHandle<()>,
    daemon_thread: JoinHandle<()>,
}

enum ControlCommand {
    Resize {
        cols: NonZeroU16,
        rows: NonZeroU16,
        reply: oneshot::Sender<io::Result<()>>,
    },
    Kill,
}
pub struct Killed;
const PTY_READ_BUFFER_SIZE: usize = 32 * 1024;
const INPUT_QUEUE_CAPACITY: usize = 8 * 1024;
impl TerminalConnection<NotStarted> {
    #[cfg(test)]
    pub fn new(id: String, name: String, ncols: u16, nrows: u16) -> Self {
        Self::with_size(
            id,
            name,
            Arc::new(Mutex::new(TerminalSize { ncols, nrows })),
        )
    }

    pub fn with_size(id: String, name: String, size: Arc<Mutex<TerminalSize>>) -> Self {
        Self {
            internal_state: NotStarted { size },
            name,
            id,
        }
    }

    #[cfg(test)]
    pub fn start(self, command: CommandBuilder) -> TerminalConnection<Running> {
        self.try_start(command).expect("Cannot start terminal")
    }

    pub fn try_start(self, command: CommandBuilder) -> io::Result<TerminalConnection<Running>> {
        let size = self.internal_state.size;
        let terminal_size = *size.lock().unwrap();
        let rows = NonZeroU16::new(terminal_size.nrows).ok_or_else(|| {
            io::Error::new(
                io::ErrorKind::InvalidInput,
                "Terminal rows must be positive",
            )
        })?;
        let cols = NonZeroU16::new(terminal_size.ncols).ok_or_else(|| {
            io::Error::new(
                io::ErrorKind::InvalidInput,
                "Terminal columns must be positive",
            )
        })?;
        let parser = vt100::Parser::new_with_callbacks(
            rows,
            cols,
            SCROLLBACK_LINES,
            TerminalReplies::default(),
        );
        let (screen_tx, screen_rx) = broadcast::channel(64);
        let parser = Arc::new(Mutex::new(ScreenState::new(parser)));
        let pty = portable_pty::native_pty_system();
        let pair = pty
            .openpty(portable_pty::PtySize {
                rows: terminal_size.nrows,
                cols: terminal_size.ncols,
                pixel_width: 0,
                pixel_height: 0,
            })
            .map_err(io::Error::other)?;
        let (writer_tx, writer_rx) = mpsc::channel::<TerminalCommand>(INPUT_QUEUE_CAPACITY);
        let (control_tx, mut control_rx) = mpsc::channel::<ControlCommand>(16);
        let master = pair.master;
        let writer = master.take_writer().map_err(io::Error::other)?;
        let reader = master.try_clone_reader().map_err(io::Error::other)?;
        #[cfg(unix)]
        let reader_poll_fd = {
            use std::os::fd::BorrowedFd;
            let fd = master
                .as_raw_fd()
                .ok_or_else(|| io::Error::other("PTY master has no file descriptor"))?;
            // The master is still owned here. Give the reader its own polling descriptor.
            unsafe { BorrowedFd::borrow_raw(fd) }.try_clone_to_owned()?
        };
        let (writer_stop, writer_stop_rx) = watch::channel(());
        let (reader_stop, reader_stop_rx) = watch::channel(());
        let (exit_tx, exit_rx) = oneshot::channel();
        let child = pair
            .slave
            .spawn_command(command)
            .map_err(io::Error::other)?;
        drop(pair.slave);
        let terminal_name = self.name.clone();
        let reader_thread = std::thread::spawn({
            let terminal_name = self.name.clone();
            let parser = Arc::clone(&parser);
            let screen_tx = screen_tx.clone();
            let replies = writer_tx.clone();
            move || {
                let mut reader = reader;
                let mut buffer = [0u8; PTY_READ_BUFFER_SIZE];
                while !reader_stop_rx.has_changed().unwrap_or(true) {
                    #[cfg(unix)]
                    {
                        use std::os::fd::AsRawFd;
                        let mut fd = libc::pollfd {
                            fd: reader_poll_fd.as_raw_fd(),
                            events: libc::POLLIN,
                            revents: 0,
                        };
                        // Wake periodically even if a descendant keeps the slave open.
                        let ready = unsafe { libc::poll(&mut fd, 1, 50) };
                        if ready == 0 {
                            continue;
                        }
                        if ready < 0 {
                            let error = io::Error::last_os_error();
                            if error.kind() == io::ErrorKind::Interrupted {
                                continue;
                            }
                            eprintln!("PTY poll for '{terminal_name}' failed: {error}");
                            break;
                        }
                    }
                    let size = match reader.read(&mut buffer) {
                        Ok(0) => break,
                        Ok(size) => size,
                        Err(error) if error.kind() == std::io::ErrorKind::Interrupted => continue,
                        Err(error) => {
                            eprintln!("PTY reader for '{terminal_name}' closed: {error}");
                            break;
                        }
                    };
                    let mut parser = parser.lock().unwrap();
                    parser.parser.process(&buffer[..size]);
                    let response = std::mem::take(&mut parser.parser.callbacks_mut().0);
                    if !response.is_empty()
                        && replies
                            .try_send(TerminalCommand::ProtocolBytes(response))
                            .is_err()
                    {
                        eprintln!("Could not queue terminal response for '{terminal_name}'");
                    }
                    if let Some(update) = parser.update() {
                        let _ = screen_tx.send(update);
                    }
                }
            }
        });

        let input_parser = Arc::clone(&parser);
        let writer_thread = std::thread::spawn(move || {
            let mut writer = writer;
            let mut writer_rx = writer_rx;
            loop {
                if writer_stop_rx.has_changed().unwrap_or(true) {
                    break;
                }
                match writer_rx.try_recv() {
                    Ok(input) => {
                        let application_cursor = input_parser
                            .lock()
                            .unwrap()
                            .parser
                            .screen()
                            .application_cursor();
                        if let Err(error) = writer.write_all(&input.into_bytes(application_cursor))
                        {
                            eprintln!("PTY writer for '{terminal_name}' closed: {error}");
                            break;
                        }
                    }
                    Err(mpsc::error::TryRecvError::Disconnected) => break,
                    Err(mpsc::error::TryRecvError::Empty) => {
                        std::thread::sleep(std::time::Duration::from_millis(5));
                    }
                };
            }
            println!("Terminal writer loop of '{terminal_name}' is terminated.");
        });

        let screen = Arc::clone(&parser);
        let service_name = self.name.clone();
        let service_thread = std::thread::spawn(move || {
            let mut child = child;
            let exit = loop {
                match child.try_wait() {
                    Ok(Some(status)) => break Ok(status),
                    Err(error) => break Err(error),
                    Ok(None) => {}
                }
                match control_rx.try_recv() {
                    Ok(ControlCommand::Resize { cols, rows, reply }) => {
                        let mut parser = parser.lock().unwrap();
                        let result = master
                            .resize(PtySize {
                                rows: rows.get(),
                                cols: cols.get(),
                                pixel_width: 0,
                                pixel_height: 0,
                            })
                            .map_err(io::Error::other);
                        if result.is_ok() {
                            *size.lock().unwrap() = TerminalSize {
                                ncols: cols.get(),
                                nrows: rows.get(),
                            };
                            parser.parser.set_size(rows, cols);
                            if let Some(update) = parser.update() {
                                let _ = screen_tx.send(update);
                            }
                        }
                        let _ = reply.send(result);
                    }
                    Ok(ControlCommand::Kill) | Err(mpsc::error::TryRecvError::Disconnected) => {
                        eprintln!(
                            "Terminating PTY child for {service_name:?} (PID {:?})",
                            child.process_id()
                        );
                        if let Err(error) = child.kill() {
                            eprintln!("Could not signal PTY child for {service_name:?}: {error}");
                        }
                        break child.wait();
                    }
                    Err(mpsc::error::TryRecvError::Empty) => {
                        std::thread::sleep(std::time::Duration::from_millis(25));
                    }
                }
            };
            drop(master);
            eprintln!("PTY worker for {service_name:?} exited: {exit:?}");
            let _ = exit_tx.send(exit);
        });

        Ok(TerminalConnection {
            id: self.id,
            name: self.name,
            internal_state: Running {
                reader_thread,
                writer_thread,
                daemon_thread: service_thread,
                screen,
                screen_rx: Arc::new(screen_rx),
                writer_tx,
                control_tx,
                exit_rx,
                writer_stop,
                reader_stop,
            },
        })
    }

    // pub async fn start_shell(&self) -> Result<(), String> {
    //     let command = CommandBuilder::new(get_default_shell());
    //     self.start(command).await?;
    //     Ok(())
    // }
}

impl TerminalConnection<Running> {
    pub async fn kill(self) -> TerminalConnection<Killed> {
        let Running {
            control_tx,
            exit_rx: _,
            writer_stop,
            reader_stop,
            screen_rx,
            screen: _,
            writer_tx,
            daemon_thread,
            reader_thread,
            writer_thread,
        } = self.internal_state;
        eprintln!("Closing PTY channels for {:?}", self.name);
        drop(screen_rx);
        writer_stop.send_replace(());
        drop(writer_tx);
        let _ = control_tx.send(ControlCommand::Kill).await;
        tokio::task::spawn_blocking(move || {
            daemon_thread.join().unwrap();
            reader_stop.send_replace(());
            reader_thread.join().unwrap();
            writer_thread.join().unwrap();
        })
        .await
        .unwrap();

        eprintln!("PTY threads joined for {:?}", self.name);
        TerminalConnection {
            internal_state: Killed,
            name: self.name,
            id: self.id,
        }
    }

    pub async fn wait_for_exit(&mut self) -> io::Result<portable_pty::ExitStatus> {
        (&mut self.internal_state.exit_rx)
            .await
            .map_err(|_| io::Error::new(io::ErrorKind::BrokenPipe, "Terminal worker stopped"))?
    }

    pub fn handle(&self) -> TerminalHandle {
        let state = &self.internal_state;
        TerminalHandle {
            screen: Arc::clone(&state.screen),
            screen_rx: Arc::clone(&state.screen_rx),
            writer_tx: state.writer_tx.clone(),
            control_tx: state.control_tx.clone(),
        }
    }

    #[cfg(test)]
    pub fn snapshot(&self) -> ScreenSnapshot {
        self.handle().snapshot()
    }
    #[cfg(test)]
    pub fn subscribe(&self) -> (ScreenSnapshot, broadcast::Receiver<ScreenUpdate>) {
        self.handle().subscribe()
    }
    #[cfg(test)]
    pub async fn resize(&self, cols: u16, rows: u16) -> io::Result<()> {
        self.handle().resize(cols, rows).await
    }
    pub async fn send(
        &self,
        input: TerminalCommand,
    ) -> Result<(), mpsc::error::SendError<TerminalCommand>> {
        self.internal_state.writer_tx.send(input).await
    }
}

impl TerminalHandle {
    /// Set the PTY dimensions and wait for the operating system to apply them.
    pub async fn resize(&self, cols: u16, rows: u16) -> io::Result<()> {
        let (Some(cols), Some(rows)) = (NonZeroU16::new(cols), NonZeroU16::new(rows)) else {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "Terminal rows and columns must be positive",
            ));
        };
        let (reply, result) = oneshot::channel();
        self.control_tx
            .send(ControlCommand::Resize { rows, cols, reply })
            .await
            .map_err(|_| io::Error::new(io::ErrorKind::BrokenPipe, "Terminal worker stopped"))?;
        result
            .await
            .map_err(|_| io::Error::new(io::ErrorKind::BrokenPipe, "Terminal worker stopped"))?
    }

    pub fn snapshot(&self) -> ScreenSnapshot {
        self.screen.lock().unwrap().snapshot()
    }

    /// Get a starting snapshot and a receiver positioned at its revision.
    /// Subscribe again after a lag error to get a fresh snapshot and receiver.
    pub fn subscribe(&self) -> (ScreenSnapshot, broadcast::Receiver<ScreenUpdate>) {
        let state = self.screen.lock().unwrap();
        (state.snapshot(), self.screen_rx.resubscribe())
    }

    /// Queue input for the PTY writer.
    pub async fn send(
        &self,
        input: TerminalCommand,
    ) -> Result<(), mpsc::error::SendError<TerminalCommand>> {
        self.writer_tx.send(input).await
    }
}

pub fn get_default_shell() -> String {
    #[cfg(windows)]
    {
        "powershell.exe".to_owned()
    }

    #[cfg(unix)]
    {
        // Typically resolves to "/bin/zsh" (macOS) or "/bin/bash" (Linux)
        std::env::var("SHELL").unwrap_or_else(|_| "/bin/bash".to_string())
    }
}

#[cfg(all(test, unix))]
mod tests {
    use super::*;
    use std::time::Duration;

    #[tokio::test]
    async fn shutdown_does_not_wait_for_a_descendant_holding_the_pty() {
        let mut command = CommandBuilder::new("/bin/sh");
        command.args(["-c", "trap '' HUP; sleep 3 & wait"]);
        let connection =
            TerminalConnection::new("test".into(), "held-pty".into(), 80, 24).start(command);
        tokio::time::sleep(Duration::from_millis(150)).await;
        tokio::time::timeout(Duration::from_secs(2), connection.kill())
            .await
            .expect("PTY workers should stop even while the slave is open");
    }

    #[tokio::test]
    async fn answers_primary_device_attributes_without_an_attachment() {
        let mut command = CommandBuilder::new("/bin/sh");
        command.args(["-c", r#"stty raw -echo; printf '[c'; reply=$(dd bs=1 count=7 2>/dev/null); if [ "$reply" = "$(printf '[?1;0c')" ]; then printf 'received DA1'; fi"#]);
        let mut connection =
            TerminalConnection::new("test".into(), "da1".into(), 80, 24).start(command);
        let exited = tokio::time::timeout(Duration::from_secs(5), connection.wait_for_exit()).await;
        let output = tokio::time::timeout(Duration::from_secs(1), async {
            let (snapshot, mut updates) = connection.subscribe();
            if !snapshot.screen.contents().contains("received DA1") {
                while updates.recv().await.is_ok() {
                    if connection
                        .snapshot()
                        .screen
                        .contents()
                        .contains("received DA1")
                    {
                        break;
                    }
                }
            }
            connection.snapshot().screen.contents()
        })
        .await;
        connection.kill().await;
        assert!(exited.unwrap().unwrap().success());
        assert!(output.unwrap().contains("received DA1"));
    }

    #[tokio::test]
    async fn independent_subscribers_see_the_current_screen() {
        let mut command = CommandBuilder::new("/bin/sh");
        command.args(["-c", "printf 'ready\\n'; read -r input"]);
        let connection =
            TerminalConnection::new("test".into(), "subscribe".into(), 80, 24).start(command);
        let (_, mut first) = connection.subscribe();
        let result = tokio::time::timeout(Duration::from_secs(5), async {
            while !connection.snapshot().screen.contents().contains("ready") {
                first.recv().await.unwrap();
            }
        })
        .await;
        let (second, _) = connection.subscribe();
        let second_screen = second.screen.contents();
        connection.kill().await;
        result.expect("Timed out waiting for shell output");
        assert!(second_screen.contains("ready"), "{second_screen:?}");
    }

    #[tokio::test]
    async fn resizes_the_running_pty() {
        let mut command = CommandBuilder::new("/bin/sh");
        command.args(["-c", "read -r first; stty size; read -r second; stty size"]);
        let connection =
            TerminalConnection::new("test".into(), "resize".into(), 80, 24).start(command);

        let result = tokio::time::timeout(Duration::from_secs(5), async {
            let invalid = connection.resize(0, 24).await.unwrap_err().kind();
            let (_, mut updates) = connection.subscribe();
            let mut output = String::new();
            for (cols, rows, expected) in [(132, 43, "43 132"), (100, 30, "30 100")] {
                connection.resize(cols, rows).await.unwrap();
                let (snapshot_rows, snapshot_cols) = connection.snapshot().screen.size();
                assert_eq!((snapshot_rows.get(), snapshot_cols.get()), (rows, cols));
                connection
                    .send(TerminalCommand::Text("check\n".into()))
                    .await
                    .unwrap();
                loop {
                    output = connection.snapshot().screen.contents();
                    if output.contains(expected) {
                        break;
                    }
                    updates.recv().await.unwrap();
                }
            }
            (invalid, output)
        })
        .await;

        connection.kill().await;
        let (invalid, output) = result.expect("Timed out waiting for stty");
        assert_eq!(invalid, io::ErrorKind::InvalidInput);
        assert!(output.contains("43 132"), "{output:?}");
        assert!(output.contains("30 100"), "{output:?}");
    }
}

#[cfg(all(test, windows))]
#[tokio::test]
async fn powershell_conpty_displays_a_prompt_without_a_client() {
    use std::time::Duration;

    let mut command = CommandBuilder::new(get_default_shell());
    command.args(["-NoLogo", "-NoProfile"]);
    let connection =
        TerminalConnection::new("test".into(), "powershell".into(), 80, 24).start(command);
    let (_, mut updates) = connection.subscribe();
    let prompt = tokio::time::timeout(Duration::from_secs(10), async {
        while !connection.snapshot().screen.contents().contains("PS ") {
            updates.recv().await.unwrap();
        }
        connection
            .send(TerminalCommand::Text(
                "Write-Output ('PTY-' + 'OK')\r".into(),
            ))
            .await
            .unwrap();
        while !connection.snapshot().screen.contents().contains("PTY-OK") {
            updates.recv().await.unwrap();
        }
    })
    .await;

    connection.kill().await;
    prompt.expect("PowerShell should display its prompt and command output through ConPTY");
}
