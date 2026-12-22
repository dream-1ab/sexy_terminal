mod filesystem;
mod monitoring;
mod screen_updates;
mod terminal_connection;
mod terminal_input;
mod terminal_session;
mod workspace_profile;

use std::{
    collections::{BTreeMap, BTreeSet},
    path::PathBuf,
    sync::Arc,
};

use tokio::sync::{Mutex, broadcast, mpsc, watch};
use tokio_stream::wrappers::{ReceiverStream, TcpListenerStream};
use tonic::{Request, Response, Status};

use crate::rpc::{
    self,
    attach_request::Request as Input,
    terminal_daemon_server::{TerminalDaemon, TerminalDaemonServer},
};

use self::{
    screen_updates::{ScreenSnapshot, ScreenUpdate},
    terminal_connection::TerminalHandle,
    terminal_input::{Direction, Key, Modifiers, TerminalCommand},
    terminal_session::TerminalSession,
    workspace_profile::{SessionProfile, WorkspaceProfile},
};

#[derive(Default)]
struct Registry {
    entries: BTreeMap<(String, String), Entry>,
    workspaces: BTreeSet<String>,
}

struct Entry {
    profile: SessionProfile,
    session: Option<TerminalSession>,
}

struct Daemon {
    sessions: Arc<Mutex<Registry>>,
    stop: watch::Sender<bool>,
    profile_path: PathBuf,
}

pub async fn serve(profiles: Option<PathBuf>) -> crate::Result<()> {
    let listener = std::net::TcpListener::bind(crate::ADDRESS)?;
    listener.set_nonblocking(true)?;
    // Reserve the address until the old sessions have been fully stopped.
    let incoming = tokio::net::TcpListener::from_std(listener.try_clone()?)?;
    let (profile_path, workspaces) = match profiles {
        Some(path) => {
            let workspaces = workspace_profile::load(&path)?;
            (path, workspaces)
        }
        None => workspace_profile::load_standard_config()?,
    };
    eprintln!("Daemon listening on {}", crate::ADDRESS);
    eprintln!("Loaded {} workspace profile(s)", workspaces.len());
    let sessions = Arc::new(Mutex::new(registry(workspaces)));
    let (stop, mut stopped) = watch::channel(false);
    let daemon = Daemon {
        sessions: Arc::clone(&sessions),
        stop: stop.clone(),
        profile_path,
    };
    let service = TerminalDaemonServer::new(daemon);
    let result = tonic::transport::Server::builder()
        .add_service(service)
        .add_service(filesystem::service(stop.subscribe()))
        .add_service(monitoring::service(stop.subscribe()))
        .serve_with_incoming_shutdown(TcpListenerStream::new(incoming), async {
            tokio::select! {
                _ = stopped.changed() => {},
                _ = tokio::signal::ctrl_c() => { stop.send_replace(true); },
            }
        })
        .await;
    eprintln!("Stopping daemon sessions");
    let sessions = std::mem::take(&mut *sessions.lock().await);
    let running: Vec<_> = sessions
        .entries
        .into_values()
        .filter_map(|entry| entry.session)
        .collect();
    for session in &running {
        session.request_stop();
    }
    for session in running {
        session.join().await?;
    }
    eprintln!("Daemon stopped");
    drop(listener);
    result?;
    Ok(())
}

fn registry(workspaces: Vec<WorkspaceProfile>) -> Registry {
    let names = workspaces
        .iter()
        .map(|profile| profile.name.clone())
        .collect();
    let entries = workspaces
        .into_iter()
        .flat_map(|workspace| {
            workspace.sessions.into_iter().map(move |profile| {
                let session = profile
                    .auto_start
                    .then(|| TerminalSession::start(profile.clone()));
                (
                    (workspace.name.clone(), profile.name.clone()),
                    Entry { profile, session },
                )
            })
        })
        .collect();
    Registry {
        entries,
        workspaces: names,
    }
}

fn session_key(session: rpc::SessionRef) -> Result<(String, String), Status> {
    if session.workspace.trim().is_empty() || session.name.trim().is_empty() {
        return Err(Status::invalid_argument(
            "Workspace and session names are required",
        ));
    }
    Ok((session.workspace, session.name))
}

fn info(key: &(String, String), entry: &Entry) -> rpc::SessionInfo {
    rpc::SessionInfo {
        session: Some(rpc::SessionRef {
            workspace: key.0.clone(),
            name: key.1.clone(),
        }),
        id: entry.profile.id.clone(),
        running: entry
            .session
            .as_ref()
            .is_some_and(|session| session.active.borrow().is_some()),
    }
}

impl Daemon {
    async fn change_session_run(
        &self,
        session: rpc::SessionRef,
        restart: bool,
    ) -> Result<(), Status> {
        let key = session_key(session)?;
        let mut registry = self.sessions.lock().await;
        let entry = registry
            .entries
            .get_mut(&key)
            .ok_or_else(|| Status::not_found("Unknown session"))?;
        if let Some(session) = entry.session.take() {
            session.request_stop();
            session
                .join()
                .await
                .map_err(|error| Status::internal(error.to_string()))?;
        }
        if restart {
            entry.session = Some(TerminalSession::start(entry.profile.clone()));
        }
        eprintln!(
            "{} session {:?}/{:?}",
            if restart { "Restarting" } else { "Stopped" },
            key.0,
            key.1
        );
        Ok(())
    }

    fn persist_change(
        &self,
        sessions: &Registry,
        key: &(String, String),
        replacement: Option<&SessionProfile>,
    ) -> Result<(), Status> {
        let mut profiles: BTreeMap<String, Vec<SessionProfile>> = sessions
            .workspaces
            .iter()
            .cloned()
            .map(|name| (name, Vec::new()))
            .collect();
        for (existing, entry) in &sessions.entries {
            if existing != key {
                profiles
                    .entry(existing.0.clone())
                    .or_default()
                    .push(entry.profile.clone());
            }
        }
        if let Some(profile) = replacement {
            profiles
                .entry(key.0.clone())
                .or_default()
                .push(profile.clone());
        }
        let profiles: Vec<_> = profiles
            .into_iter()
            .map(|(name, sessions)| WorkspaceProfile { name, sessions })
            .collect();
        workspace_profile::save(&self.profile_path, &profiles).map_err(|error| {
            eprintln!(
                "Could not save workspace profiles to {}: {error}",
                self.profile_path.display()
            );
            Status::internal("Could not save workspace profiles")
        })
    }
}

#[tonic::async_trait]
impl TerminalDaemon for Daemon {
    type AttachStream = ReceiverStream<Result<rpc::ScreenUpdate, Status>>;

    async fn status(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::DaemonStatus>, Status> {
        Ok(Response::new(rpc::DaemonStatus {
            profiles: Some(self.profile_path.to_string_lossy().into_owned()),
        }))
    }

    async fn stop(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::Empty>, Status> {
        self.stop.send_replace(true);
        Ok(Response::new(rpc::Empty {}))
    }

    async fn list(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::SessionList>, Status> {
        let registry = self.sessions.lock().await;
        let sessions = registry
            .entries
            .iter()
            .map(|(key, entry)| info(key, entry))
            .collect();
        Ok(Response::new(rpc::SessionList {
            sessions,
            workspaces: registry.workspaces.iter().cloned().collect(),
        }))
    }

    async fn create(
        &self,
        request: Request<rpc::CreateSession>,
    ) -> Result<Response<rpc::SessionInfo>, Status> {
        let request = request.into_inner();
        let key = session_key(
            request
                .session
                .ok_or_else(|| Status::invalid_argument("Session is required"))?,
        )?;
        let mut sessions = self.sessions.lock().await;
        if sessions.entries.contains_key(&key) {
            return Err(Status::already_exists("Session already exists"));
        }
        if sessions
            .entries
            .iter()
            .any(|((workspace, _), entry)| workspace == &key.0 && entry.profile.id == key.1)
        {
            return Err(Status::already_exists(
                "Session name conflicts with a configured session ID",
            ));
        }
        let profile = SessionProfile {
            id: key.1.clone(),
            name: key.1.clone(),
            program: request.program,
            args: request.args,
            working_directory: None,
            environment: Default::default(),
            startup_input: Vec::new(),
            auto_start: false,
            restart: Default::default(),
        };
        self.persist_change(&sessions, &key, Some(&profile))?;
        let entry = Entry {
            session: Some(TerminalSession::start(profile.clone())),
            profile,
        };
        let result = info(&key, &entry);
        eprintln!("Created session {:?}/{:?}", key.0, key.1);
        sessions.workspaces.insert(key.0.clone());
        sessions.entries.insert(key, entry);
        Ok(Response::new(result))
    }

    async fn stop_session(
        &self,
        request: Request<rpc::SessionRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.change_session_run(request.into_inner(), false).await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn restart_session(
        &self,
        request: Request<rpc::SessionRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.change_session_run(request.into_inner(), true).await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn remove(
        &self,
        request: Request<rpc::SessionRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        let key = session_key(request.into_inner())?;
        let entry = {
            let mut sessions = self.sessions.lock().await;
            if !sessions.entries.contains_key(&key) {
                return Err(Status::not_found("Unknown session"));
            }
            self.persist_change(&sessions, &key, None)?;
            sessions
                .entries
                .remove(&key)
                .expect("Session exists under registry lock")
        };
        if let Some(session) = entry.session {
            session.request_stop();
            session
                .join()
                .await
                .map_err(|error| Status::internal(error.to_string()))?;
        }
        eprintln!("Removed session {:?}/{:?}", key.0, key.1);
        Ok(Response::new(rpc::Empty {}))
    }

    async fn attach(
        &self,
        request: Request<tonic::Streaming<rpc::AttachRequest>>,
    ) -> Result<Response<Self::AttachStream>, Status> {
        let mut incoming = request.into_inner();
        let mut stop = self.stop.subscribe();
        let first = tokio::select! {
            _ = stop.wait_for(|stopping| *stopping) => return Err(Status::unavailable("Daemon is stopping")),
            first = tokio::time::timeout(std::time::Duration::from_secs(5), incoming.message()) =>
                first.map_err(|_| Status::deadline_exceeded("Session selection timed out"))??,
        };
        let Some(Input::Session(session)) = first.and_then(|message| message.request) else {
            return Err(Status::invalid_argument(
                "The first attach message must select a session",
            ));
        };
        let key = session_key(session)?;
        let active = {
            let mut sessions = self.sessions.lock().await;
            let entry = sessions
                .entries
                .get_mut(&key)
                .ok_or_else(|| Status::not_found("Unknown session"))?;
            if entry
                .session
                .as_ref()
                .is_none_or(TerminalSession::is_finished)
            {
                entry.session = Some(TerminalSession::start(entry.profile.clone()));
            }
            entry.session.as_ref().unwrap().active.clone()
        };
        let (tx, rx) = mpsc::channel(8);
        eprintln!("Attached client to {:?}/{:?}", key.0, key.1);
        tokio::spawn(async move {
            tokio::select! {
                _ = stop.wait_for(|stopping| *stopping) => {},
                _ = tx.closed() => {},
                result = attachment(active, incoming, &tx) => {
                    if let Err(status) = result { let _ = tx.try_send(Err(status)); }
                }
            }
            eprintln!("Detached client from {:?}/{:?}", key.0, key.1);
        });
        Ok(Response::new(ReceiverStream::new(rx)))
    }
}

async fn attachment(
    mut active: watch::Receiver<Option<(u64, TerminalHandle)>>,
    mut incoming: tonic::Streaming<rpc::AttachRequest>,
    tx: &mpsc::Sender<Result<rpc::ScreenUpdate, Status>>,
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
        if tx.send(Ok(snapshot(generation, initial))).await.is_err() {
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
                        Ok(ScreenUpdate::Patch(patch)) if patch.base_revision == revision => rpc::ScreenUpdate {
                            generation, revision: patch.revision, base_revision: Some(patch.base_revision),
                            rows: patch.changed_rows.iter().map(|row| rpc::Row {
                                index: u32::from(row.index), cells: row.cells.iter().map(cell).collect(),
                            }).collect(),
                            cursor: Some(cursor(patch.cursor.position, patch.cursor.hidden)),
                            ..Default::default()
                        },
                        Ok(ScreenUpdate::Snapshot(value)) => snapshot(generation, value),
                        Ok(_) | Err(broadcast::error::RecvError::Lagged(_)) => {
                            let (value, receiver) = handle.subscribe();
                            updates = receiver;
                            snapshot(generation, value)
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
    }
}

fn cell(value: &vt100::Cell) -> rpc::Cell {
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

#[cfg(all(test, unix))]
mod tests {
    use super::*;

    #[tokio::test]
    async fn manages_same_named_tabs_in_two_workspaces() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("workspaces.json");
        std::fs::write(&path, "[]").unwrap();
        let daemon = Daemon {
            sessions: Arc::new(Mutex::new(registry(
                workspace_profile::load(&path).unwrap(),
            ))),
            stop: watch::channel(false).0,
            profile_path: path.clone(),
        };
        for workspace in ["dev", "ops"] {
            daemon
                .create(Request::new(rpc::CreateSession {
                    session: Some(rpc::SessionRef {
                        workspace: workspace.into(),
                        name: "Shell".into(),
                    }),
                    program: Some("/bin/sh".into()),
                    args: vec!["-c".into(), "read -r line".into()],
                }))
                .await
                .unwrap();
        }
        let mut runs = {
            let registry = daemon.sessions.lock().await;
            registry
                .entries
                .values()
                .map(|entry| entry.session.as_ref().unwrap().active.clone())
                .collect::<Vec<_>>()
        };
        let active = tokio::time::timeout(std::time::Duration::from_secs(5), async {
            for run in &mut runs {
                assert!(run.wait_for(Option::is_some).await.is_ok());
            }
        })
        .await;
        active.expect("Both tabs should be running concurrently");
        let dev = rpc::SessionRef {
            workspace: "dev".into(),
            name: "Shell".into(),
        };
        daemon
            .stop_session(Request::new(dev.clone()))
            .await
            .unwrap();
        assert!(runs[0].borrow().is_none());
        assert!(runs[1].borrow().is_some());
        assert_eq!(
            workspace_profile::load(&path).unwrap()[0].sessions[0].name,
            "Shell"
        );

        daemon.restart_session(Request::new(dev)).await.unwrap();
        let mut restarted = {
            let registry = daemon.sessions.lock().await;
            registry.entries[&("dev".into(), "Shell".into())]
                .session
                .as_ref()
                .unwrap()
                .active
                .clone()
        };
        assert!(
            tokio::time::timeout(
                std::time::Duration::from_secs(5),
                restarted.wait_for(Option::is_some),
            )
            .await
            .unwrap()
            .is_ok()
        );

        let names = daemon
            .list(Request::new(rpc::Empty {}))
            .await
            .unwrap()
            .into_inner()
            .workspaces;
        daemon
            .remove(Request::new(rpc::SessionRef {
                workspace: "dev".into(),
                name: "Shell".into(),
            }))
            .await
            .unwrap();
        let persisted = workspace_profile::load(&path).unwrap();
        daemon
            .remove(Request::new(rpc::SessionRef {
                workspace: "ops".into(),
                name: "Shell".into(),
            }))
            .await
            .unwrap();

        assert_eq!(names, ["dev", "ops"]);
        assert!(persisted[0].sessions.is_empty());
        assert_eq!(persisted[1].sessions[0].name, "Shell");
    }
}
