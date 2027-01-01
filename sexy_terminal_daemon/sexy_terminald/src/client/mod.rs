pub(crate) mod background;
mod monitoring;
pub(crate) mod relay;
pub(crate) mod tui;

pub(crate) use background::start;
#[cfg(any(windows, target_os = "macos"))]
pub(crate) use background::start_executable;

use std::{
    io::{self, Write},
    time::Duration,
};

use crossterm::{
    cursor::{Hide, MoveTo, Show},
    event::{Event, EventStream, KeyCode, KeyEventKind, KeyModifiers},
    execute, queue,
    style::{self, Attribute, Color, Print, SetAttribute, SetBackgroundColor, SetForegroundColor},
    terminal::{self, Clear, ClearType, EnterAlternateScreen, LeaveAlternateScreen},
};
use tokio::sync::mpsc;
use tokio_stream::{StreamExt, wrappers::ReceiverStream};
use tonic::transport::{Channel, Endpoint};

use crate::{
    ADDRESS, Result,
    rpc::{self, attach_request::Request as Input, terminal_daemon_client::TerminalDaemonClient},
};

pub(crate) type Client = TerminalDaemonClient<Channel>;

async fn channel() -> Result<Channel> {
    Ok(Endpoint::from_shared(format!("http://{ADDRESS}"))?
        .connect_timeout(Duration::from_millis(350))
        .connect()
        .await?)
}

pub(crate) async fn connect() -> Result<Client> {
    Ok(TerminalDaemonClient::new(channel().await?))
}

pub async fn stop() -> Result<Option<String>> {
    eprintln!("Requesting daemon shutdown on {ADDRESS}");
    let mut client = connect().await?;
    let profiles = tokio::time::timeout(Duration::from_secs(5), async {
        let profiles = client.status(rpc::Empty {}).await?.into_inner().profiles;
        client.stop(rpc::Empty {}).await?;
        Ok::<_, tonic::Status>(profiles)
    })
    .await
    .map_err(|_| "Daemon did not answer the shutdown RPC within 5 seconds")??;
    eprintln!("Shutdown accepted. Waiting for the listener to close");
    drop(client);
    for _ in 0..100 {
        match std::net::TcpListener::bind(ADDRESS) {
            Ok(_) => {
                eprintln!("Daemon listener closed");
                return Ok(profiles);
            }
            Err(error) if error.kind() == io::ErrorKind::AddrInUse => {}
            Err(error) => return Err(error.into()),
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    Err("Timed out waiting for the daemon listener to stop".into())
}

pub async fn sessions(args: &[String]) -> Result<()> {
    let (action, args) = args.split_first().ok_or("Expected a sessions command")?;
    let mut client = connect().await?;
    if action == "list" && args.is_empty() {
        for entry in client.list(rpc::Empty {}).await?.into_inner().sessions {
            if let Some(session) = entry.session {
                println!(
                    "{}/{}\t{}",
                    session.workspace,
                    session.name,
                    if entry.running { "running" } else { "stopped" }
                );
            }
        }
        return Ok(());
    }

    let mut id = rpc::SessionRef {
        workspace: String::new(),
        name: String::new(),
    };
    let mut program = None;
    let mut command_args = Vec::new();
    let mut args = args.iter();
    while let Some(argument) = args.next() {
        match argument.as_str() {
            "--workspace" => id.workspace = args.next().ok_or("Expected a workspace name")?.clone(),
            "--name" => id.name = args.next().ok_or("Expected a session name")?.clone(),
            "--program" if action == "create" => {
                program = Some(args.next().ok_or("Expected a program")?.clone())
            }
            "--" if action == "create" => {
                command_args.extend(args.cloned());
                break;
            }
            positional if !positional.starts_with('-') && id.name.is_empty() => {
                id.name = positional.to_owned()
            }
            _ => return Err(format!("Unexpected argument: {argument}").into()),
        }
    }
    if id.workspace.is_empty() {
        id = qualified_name(&id.name)?;
    }
    if id.workspace.trim().is_empty() {
        return Err("A workspace name is required".into());
    }
    if id.name.trim().is_empty() {
        return Err("A session name is required".into());
    }
    match action.as_str() {
        "create" => {
            client
                .create(rpc::CreateSession {
                    session: Some(id),
                    program,
                    args: command_args,
                })
                .await?;
        }
        "stop" => {
            client.stop_session(id).await?;
        }
        "restart" => {
            client.restart_session(id).await?;
        }
        "rm" => {
            client.remove(id).await?;
        }
        "attach" => attach(client, id).await?,
        _ => return Err("Unknown sessions command".into()),
    }
    Ok(())
}

pub(crate) fn qualified_name(value: &str) -> Result<rpc::SessionRef> {
    let (workspace, name) = value
        .split_once('/')
        .ok_or("Use WORKSPACE/SESSION or pass --workspace NAME separately")?;
    if workspace.trim().is_empty() || name.trim().is_empty() {
        return Err("Both workspace and session names are required".into());
    }
    Ok(rpc::SessionRef {
        workspace: workspace.into(),
        name: name.into(),
    })
}

pub(crate) struct TerminalGuard;
impl Drop for TerminalGuard {
    fn drop(&mut self) {
        let _ = terminal::disable_raw_mode();
        let _ = execute!(
            io::stdout(),
            style::ResetColor,
            SetAttribute(Attribute::Reset),
            Show,
            LeaveAlternateScreen
        );
    }
}

pub(crate) async fn attach(mut client: Client, id: rpc::SessionRef) -> Result<()> {
    let (tx, rx) = mpsc::channel(32);
    tx.send(message(Input::Session(id))).await?;
    let mut screen = client.attach(ReceiverStream::new(rx)).await?.into_inner();
    terminal::enable_raw_mode()?;
    let _guard = TerminalGuard;
    execute!(io::stdout(), EnterAlternateScreen, Clear(ClearType::All))?;
    let (cols, rows) = terminal::size()?;
    tx.send(message(resize(cols, rows))).await?;
    let mut events = EventStream::new();
    loop {
        tokio::select! {
            update = screen.message() => {
                let Some(update) = update? else { break };
                render(update)?;
            }
            event = events.next() => {
                let Some(event) = event else { break };
                let input = match event? {
                    Event::Key(key) if key.kind != KeyEventKind::Release => {
                        if is_detach_key(key) {
                            break;
                        }
                        encode_key(key)
                    }
                    Event::Resize(cols, rows) => Some(resize(cols, rows)),
                    Event::Paste(text) => Some(Input::Text(text)),
                    _ => None,
                };
                if let Some(input) = input { tx.send(message(input)).await?; }
            }
        }
    }
    Ok(())
}

fn message(request: Input) -> rpc::AttachRequest {
    rpc::AttachRequest {
        request: Some(request),
        full_buffers: false,
    }
}

fn resize(cols: u16, rows: u16) -> Input {
    Input::Resize(rpc::Size {
        cols: cols.into(),
        rows: rows.into(),
    })
}

fn is_detach_key(event: crossterm::event::KeyEvent) -> bool {
    (matches!(event.code, KeyCode::Char('d' | 'D'))
        && event.modifiers.contains(KeyModifiers::ALT)
        && (event.modifiers - KeyModifiers::SHIFT) == KeyModifiers::ALT)
        || (event.code == KeyCode::F(12) && event.modifiers.is_empty())
        // macOS terminals can send this character for Option+D.
        || (cfg!(target_os = "macos")
            && event.code == KeyCode::Char('∂')
            && event.modifiers.is_empty())
}

#[cfg(test)]
#[test]
fn recognizes_detach_key_encodings() {
    use crossterm::event::KeyEvent;

    assert!(is_detach_key(KeyEvent::new(
        KeyCode::Char('d'),
        KeyModifiers::ALT
    )));
    assert!(!is_detach_key(KeyEvent::new(
        KeyCode::Char('d'),
        KeyModifiers::NONE
    )));
    assert_eq!(
        is_detach_key(KeyEvent::new(KeyCode::Char('∂'), KeyModifiers::NONE)),
        cfg!(target_os = "macos"),
    );
}

fn encode_key(event: crossterm::event::KeyEvent) -> Option<Input> {
    use rpc::key::Kind;
    let mut character = String::new();
    let kind = match event.code {
        KeyCode::Char(ch) => {
            character.push(ch);
            Kind::Character
        }
        KeyCode::Up => Kind::Up,
        KeyCode::Down => Kind::Down,
        KeyCode::Left => Kind::Left,
        KeyCode::Right => Kind::Right,
        KeyCode::Enter => Kind::Enter,
        KeyCode::Backspace => Kind::Backspace,
        KeyCode::Tab | KeyCode::BackTab => Kind::Tab,
        KeyCode::Esc => Kind::Escape,
        KeyCode::Home => return Some(Input::ProtocolBytes(b"\x1b[H".to_vec())),
        KeyCode::End => return Some(Input::ProtocolBytes(b"\x1b[F".to_vec())),
        KeyCode::Delete => return Some(Input::ProtocolBytes(b"\x1b[3~".to_vec())),
        KeyCode::Insert => return Some(Input::ProtocolBytes(b"\x1b[2~".to_vec())),
        KeyCode::PageUp => return Some(Input::ProtocolBytes(b"\x1b[5~".to_vec())),
        KeyCode::PageDown => return Some(Input::ProtocolBytes(b"\x1b[6~".to_vec())),
        _ => return None,
    };
    Some(Input::Key(rpc::Key {
        kind: kind.into(),
        character,
        shift: event.code == KeyCode::BackTab || event.modifiers.contains(KeyModifiers::SHIFT),
        alt: event.modifiers.contains(KeyModifiers::ALT),
        ctrl: event.modifiers.contains(KeyModifiers::CONTROL),
    }))
}

fn render(update: rpc::ScreenUpdate) -> io::Result<()> {
    let mut out = io::stdout().lock();
    let (cols, rows) = terminal::size()?;
    if update.base_revision.is_none() {
        queue!(out, SetAttribute(Attribute::Reset), Clear(ClearType::All))?;
    }
    for row in update
        .rows
        .into_iter()
        .filter(|row| row.index < u32::from(rows))
    {
        queue!(
            out,
            MoveTo(0, row.index as u16),
            SetAttribute(Attribute::Reset),
            Clear(ClearType::UntilNewLine)
        )?;
        for (index, cell) in row.cells.into_iter().take(usize::from(cols)).enumerate() {
            if cell.continuation || (cell.wide && index + 1 >= usize::from(cols)) {
                continue;
            }
            queue!(
                out,
                SetAttribute(Attribute::Reset),
                SetForegroundColor(color(cell.foreground)),
                SetBackgroundColor(color(cell.background))
            )?;
            for (enabled, attribute) in [
                (cell.bold, Attribute::Bold),
                (cell.italic, Attribute::Italic),
                (cell.underline, Attribute::Underlined),
                (cell.inverse, Attribute::Reverse),
            ] {
                if enabled {
                    queue!(out, SetAttribute(attribute))?;
                }
            }
            queue!(
                out,
                Print(if cell.text.is_empty() {
                    " "
                } else {
                    &cell.text
                })
            )?;
        }
    }
    if let Some(cursor) = update.cursor {
        if cursor.hidden || cursor.row >= u32::from(rows) || cursor.col >= u32::from(cols) {
            queue!(out, Hide)?;
        } else {
            queue!(out, MoveTo(cursor.col as u16, cursor.row as u16), Show)?;
        }
    }
    out.flush()
}

fn color(color: Option<rpc::Color>) -> Color {
    match color.and_then(|color| color.value) {
        Some(rpc::color::Value::Indexed(index)) => Color::AnsiValue(index as u8),
        Some(rpc::color::Value::Rgb(rgb)) => {
            let [_, r, g, b] = rgb.to_be_bytes();
            Color::Rgb { r, g, b }
        }
        None => Color::Reset,
    }
}
