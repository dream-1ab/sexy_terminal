use super::super::terminal::{
    connection::TerminalHandle,
    input::{Direction, Key, Modifiers, TerminalCommand},
    screen::{MouseEncoding, MouseMode, ScreenSnapshot, ScreenUpdate},
};
use crate::rpc::{self, attach_request::Request as Input};
use alacritty_terminal::{
    term::cell::{Cell, Flags},
    vte::ansi::{Color, NamedColor},
};
use tokio::sync::{broadcast, mpsc, watch};
use tonic::Status;

const BUFFER_CHUNK_ROWS: usize = 256;

pub(super) async fn attachment(
    mut active: watch::Receiver<Option<(u64, TerminalHandle)>>,
    mut incoming: tonic::Streaming<rpc::AttachRequest>,
    tx: &mpsc::Sender<Result<rpc::ScreenUpdate, Status>>,
    full_buffers: bool,
) -> Result<(), Status> {
    loop {
        let current = active
            .wait_for(Option::is_some)
            .await
            .map_err(|_| Status::unavailable("Session exited before entering a running state"))?
            .clone();
        let (generation, handle) = current.unwrap();
        let (initial, mut updates) = handle.subscribe();
        let mut revision = initial.revision;
        if !send_snapshot(tx, generation, initial, full_buffers).await {
            return Ok(());
        }
        loop {
            tokio::select! {
                changed = active.changed() => {
                    if changed.is_err() { return Ok(()); }
                    break;
                },
                request = incoming.message() => {
                    let Some(request) = request? else { return Ok(()); };
                    apply_input(&handle, request).await?;
                },
                result = updates.recv() => {
                    let update = match result {
                        Ok(ScreenUpdate::Patch(patch)) if patch.base_revision == revision => {
                            if full_buffers {
                                for rows in patch.history_rows.chunks(BUFFER_CHUNK_ROWS) {
                                    let rows = rows.iter().map(|cells| rpc::Row {
                                        index: 0, cells: cells.iter().map(cell).collect(),
                                    }).collect();
                                    if !send_buffer_chunk(tx, generation, patch.revision, false, rows).await {
                                        return Ok(());
                                    }
                                }
                            }
                            rpc::ScreenUpdate {
                                generation, revision: patch.revision, base_revision: Some(patch.base_revision),
                                rows: patch.changed_rows.iter().map(|row| rpc::Row {
                                    index: u32::from(row.index), cells: row.cells.iter().map(cell).collect(),
                                }).collect(),
                                cursor: Some(cursor(patch.cursor.position, patch.cursor.hidden)),
                                mouse_mode: mouse_mode(patch.mouse.0),
                                mouse_encoding: mouse_encoding(patch.mouse.1),
                                history_drop: if full_buffers { patch.history_drop as u32 } else { 0 },
                                ..Default::default()
                            }
                        },
                        Ok(ScreenUpdate::Snapshot(value)) => {
                            revision = value.revision;
                            if !send_snapshot(tx, generation, value, full_buffers).await { return Ok(()); }
                            continue;
                        },
                        Ok(_) | Err(broadcast::error::RecvError::Lagged(_)) => {
                            let (value, receiver) = handle.subscribe();
                            updates = receiver;
                            revision = value.revision;
                            if !send_snapshot(tx, generation, value, full_buffers).await { return Ok(()); }
                            continue;
                        }
                        Err(broadcast::error::RecvError::Closed) => break,
                    };
                    revision = update.revision;
                    if tx.send(Ok(update)).await.is_err() { return Ok(()); }
                }
            }
        }
        // A closed output channel may precede publication of the process exit.
        if active
            .borrow()
            .as_ref()
            .is_some_and(|(current, _)| *current == generation)
            && active.changed().await.is_err()
        {
            return Ok(());
        }
    }
}

async fn apply_input(handle: &TerminalHandle, request: rpc::AttachRequest) -> Result<(), Status> {
    let command = match request.request {
        Some(Input::Text(text)) => TerminalCommand::Text(text),
        Some(Input::ProtocolBytes(bytes)) => TerminalCommand::ProtocolBytes(bytes),
        Some(Input::Key(key)) => {
            use rpc::key::Kind;
            let kind =
                Kind::try_from(key.kind).map_err(|_| Status::invalid_argument("Unknown key"))?;
            let mapped = match kind {
                Kind::Character => {
                    let mut chars = key.character.chars();
                    match (chars.next(), chars.next()) {
                        (Some(ch), None) => Key::Char(ch),
                        _ => return Err(Status::invalid_argument("Expected one character")),
                    }
                }
                Kind::Up => Key::Arrow(Direction::Up),
                Kind::Down => Key::Arrow(Direction::Down),
                Kind::Left => Key::Arrow(Direction::Left),
                Kind::Right => Key::Arrow(Direction::Right),
                Kind::Enter => Key::Enter,
                Kind::Backspace => Key::Backspace,
                Kind::Tab => Key::Tab,
                Kind::Escape => Key::Escape,
            };
            TerminalCommand::Key {
                key: mapped,
                modifiers: Modifiers {
                    shift: key.shift,
                    alt: key.alt,
                    ctrl: key.ctrl,
                },
            }
        }
        Some(Input::Resize(size)) => {
            let cols = u16::try_from(size.cols)
                .map_err(|_| Status::invalid_argument("Invalid columns"))?;
            let rows =
                u16::try_from(size.rows).map_err(|_| Status::invalid_argument("Invalid rows"))?;
            return handle.resize(cols, rows).await.map_err(|error| {
                if error.kind() == std::io::ErrorKind::InvalidInput {
                    Status::invalid_argument(error.to_string())
                } else {
                    Status::unavailable(error.to_string())
                }
            });
        }
        _ => return Err(Status::invalid_argument("Expected input or resize")),
    };
    handle
        .send(command)
        .await
        .map_err(|_| Status::unavailable("Session writer stopped"))
}

fn cursor(position: (u16, u16), hidden: bool) -> rpc::Cursor {
    rpc::Cursor {
        row: position.0.into(),
        col: position.1.into(),
        hidden,
    }
}

async fn send_buffer_chunk(
    tx: &mpsc::Sender<Result<rpc::ScreenUpdate, Status>>,
    generation: u64,
    revision: u64,
    alternate: bool,
    rows: Vec<rpc::Row>,
) -> bool {
    tx.send(Ok(rpc::ScreenUpdate {
        generation,
        revision,
        buffer_chunk: Some(rpc::BufferChunk { alternate, rows }),
        ..Default::default()
    }))
    .await
    .is_ok()
}

pub(super) async fn send_snapshot(
    tx: &mpsc::Sender<Result<rpc::ScreenUpdate, Status>>,
    generation: u64,
    value: ScreenSnapshot,
    full_buffers: bool,
) -> bool {
    let mut update = snapshot(generation, value.clone());
    if full_buffers {
        let screen = &value.screen;
        for alternate in [false, true] {
            let mut chunk = Vec::new();
            for (index, row) in screen.buffer_rows(alternate).enumerate() {
                let cells = row.iter().map(cell).collect();
                chunk.push(rpc::Row {
                    index: index as u32,
                    cells,
                });
                if chunk.len() == BUFFER_CHUNK_ROWS
                    && !send_buffer_chunk(
                        tx,
                        generation,
                        value.revision,
                        alternate,
                        std::mem::take(&mut chunk),
                    )
                    .await
                {
                    return false;
                }
            }
            if !chunk.is_empty()
                && !send_buffer_chunk(tx, generation, value.revision, alternate, chunk).await
            {
                return false;
            }
        }
        update.rows.clear();
        update.retained_history_rows = Some(screen.primary_history_len() as u32);
        let primary = screen.cursor(false);
        let alternate = screen.cursor(true);
        update.primary_cursor = Some(cursor(primary.position, primary.hidden));
        update.alternate_cursor = Some(cursor(alternate.position, alternate.hidden));
    }
    tx.send(Ok(update)).await.is_ok()
}

fn mouse_mode(mode: MouseMode) -> i32 {
    use MouseMode::*;
    match mode {
        None => rpc::MouseMode::MouseOff,
        Press => rpc::MouseMode::MousePress,
        PressRelease => rpc::MouseMode::MousePressRelease,
        ButtonMotion => rpc::MouseMode::MouseDrag,
        AnyMotion => rpc::MouseMode::MouseAnyMotion,
    }
    .into()
}

fn mouse_encoding(encoding: MouseEncoding) -> i32 {
    use MouseEncoding::*;
    match encoding {
        Default => rpc::MouseEncoding::MouseLegacy,
        Utf8 => rpc::MouseEncoding::MouseUtf8,
        Sgr => rpc::MouseEncoding::MouseSgr,
    }
    .into()
}

fn snapshot(generation: u64, value: ScreenSnapshot) -> rpc::ScreenUpdate {
    let screen = value.screen;
    let (rows, cols) = screen.size();
    let position = screen.cursor(screen.alternate_screen());
    let mouse = screen.mouse();
    rpc::ScreenUpdate {
        generation,
        revision: value.revision,
        base_revision: None,
        size: Some(rpc::Size {
            rows: rows.get().into(),
            cols: cols.get().into(),
        }),
        rows: screen
            .active_rows()
            .enumerate()
            .map(|(index, row)| rpc::Row {
                index: index as u32,
                cells: row.iter().map(cell).collect(),
            })
            .collect(),
        cursor: Some(cursor(position.position, position.hidden)),
        alternate_screen: screen.alternate_screen(),
        mouse_mode: mouse_mode(mouse.0),
        mouse_encoding: mouse_encoding(mouse.1),
        ..Default::default()
    }
}

pub(super) fn cell(value: &Cell) -> rpc::Cell {
    let continuation = value.flags.contains(Flags::WIDE_CHAR_SPACER);
    let mut text = String::new();
    if !continuation && !value.flags.contains(Flags::HIDDEN) {
        if value.c != ' ' || value.zerowidth().is_some() {
            text.push(value.c);
        }
        if let Some(combining) = value.zerowidth() {
            text.extend(combining);
        }
    }
    rpc::Cell {
        text,
        foreground: color(value.fg),
        background: color(value.bg),
        bold: value.flags.contains(Flags::BOLD),
        italic: value.flags.contains(Flags::ITALIC),
        underline: value.flags.intersects(Flags::ALL_UNDERLINES),
        inverse: value.flags.contains(Flags::INVERSE),
        wide: value.flags.contains(Flags::WIDE_CHAR),
        continuation,
    }
}

fn color(value: Color) -> Option<rpc::Color> {
    use rpc::color::Value;
    let value = match value {
        Color::Named(name) if name <= NamedColor::BrightWhite => Value::Indexed(name as u32),
        Color::Named(_) => return None,
        Color::Indexed(index) => Value::Indexed(index.into()),
        Color::Spec(rgb) => Value::Rgb(u32::from_be_bytes([0, rgb.r, rgb.g, rgb.b])),
    };
    Some(rpc::Color { value: Some(value) })
}
