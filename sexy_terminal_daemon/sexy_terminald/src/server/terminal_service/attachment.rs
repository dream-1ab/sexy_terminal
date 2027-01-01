use super::super::terminal::{
    connection::TerminalHandle,
    input::{Direction, Key, Modifiers, TerminalCommand},
    screen::{ScreenSnapshot, ScreenUpdate},
};
use crate::rpc::{self, attach_request::Request as Input};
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
                                        index: 0, cells: cells.iter().map(|value| value.as_ref().map_or_else(rpc::Cell::default, cell)).collect(),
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
            let (height, width) = screen.size();
            let count = usize::from(height.get())
                + if alternate {
                    0
                } else {
                    screen.primary_history_position().2
                };
            let mut buffer = screen.buffer_rows(alternate);
            for index in 0..count {
                let cells = buffer.next().map_or_else(
                    || vec![rpc::Cell::default(); usize::from(width.get())],
                    |cells| {
                        cells
                            .map(|value| value.map_or_else(rpc::Cell::default, cell))
                            .collect()
                    },
                );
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
        update.retained_history_rows = Some(screen.primary_history_position().2 as u32);
        update.primary_cursor = Some(cursor(
            screen.buffer_cursor(false),
            screen.hide_cursor() && !screen.alternate_screen(),
        ));
        update.alternate_cursor = Some(cursor(
            screen.buffer_cursor(true),
            screen.hide_cursor() && screen.alternate_screen(),
        ));
    }
    tx.send(Ok(update)).await.is_ok()
}

fn mouse_mode(mode: vt100::MouseProtocolMode) -> i32 {
    use vt100::MouseProtocolMode::*;
    match mode {
        None => rpc::MouseMode::MouseOff,
        Press => rpc::MouseMode::MousePress,
        PressRelease => rpc::MouseMode::MousePressRelease,
        ButtonMotion => rpc::MouseMode::MouseDrag,
        AnyMotion => rpc::MouseMode::MouseAnyMotion,
    }
    .into()
}

fn mouse_encoding(encoding: vt100::MouseProtocolEncoding) -> i32 {
    use vt100::MouseProtocolEncoding::*;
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
    rpc::ScreenUpdate {
        generation,
        revision: value.revision,
        base_revision: None,
        size: Some(rpc::Size {
            rows: rows.get().into(),
            cols: cols.get().into(),
        }),
        rows: (0..rows.get())
            .map(|row| rpc::Row {
                index: row.into(),
                cells: (0..cols.get())
                    .filter_map(|col| screen.cell(row, col))
                    .map(cell)
                    .collect(),
            })
            .collect(),
        cursor: Some(cursor(screen.cursor_position(), screen.hide_cursor())),
        alternate_screen: screen.alternate_screen(),
        mouse_mode: mouse_mode(screen.mouse_protocol_mode()),
        mouse_encoding: mouse_encoding(screen.mouse_protocol_encoding()),
        ..Default::default()
    }
}

pub(super) fn cell(value: &vt100::Cell) -> rpc::Cell {
    rpc::Cell {
        text: value.contents().into(),
        foreground: color(value.fgcolor()),
        background: color(value.bgcolor()),
        bold: value.bold(),
        italic: value.italic(),
        underline: value.underline(),
        inverse: value.inverse(),
        wide: value.is_wide(),
        continuation: value.is_wide_continuation(),
    }
}

fn color(value: vt100::Color) -> Option<rpc::Color> {
    use rpc::color::Value;
    let value = match value {
        vt100::Color::Default => return None,
        vt100::Color::Idx(index) => Value::Indexed(index.into()),
        vt100::Color::Rgb(r, g, b) => Value::Rgb(u32::from_be_bytes([0, r, g, b])),
    };
    Some(rpc::Color { value: Some(value) })
}
