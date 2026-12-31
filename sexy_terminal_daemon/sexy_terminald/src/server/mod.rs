mod filesystem;
mod monitoring;
mod screen_updates;
mod terminal_connection;
mod terminal_input;
mod terminal_session;
mod workspace_profile;

pub(crate) use workspace_profile::load_standard_config;

use std::{
    collections::BTreeMap,
    path::PathBuf,
    sync::{Arc, Mutex as StdMutex},
};

use tokio::sync::{Mutex, broadcast, mpsc, watch};
use tokio_stream::wrappers::{ReceiverStream, TcpListenerStream};
use tonic::{Request, Response, Status};

use crate::lifecycle::Lifecycle;
use crate::rpc::{
    self,
    attach_request::Request as Input,
    terminal_daemon_server::{TerminalDaemon, TerminalDaemonServer},
};

use self::{
    screen_updates::{ScreenSnapshot, ScreenUpdate},
    terminal_connection::{TerminalHandle, TerminalSize},
    terminal_input::{Direction, Key, Modifiers, TerminalCommand},
    terminal_session::TerminalSession,
    workspace_profile::{Metadata, RestartPolicy, SessionProfile, WorkspaceProfile},
};

#[derive(Default)]
struct Registry {
    entries: BTreeMap<(String, String), Entry>,
    workspaces: BTreeMap<String, Metadata>,
}

const BUFFER_CHUNK_ROWS: usize = 256;

struct Entry {
    profile: SessionProfile,
    session: Option<TerminalSession>,
    size: Arc<StdMutex<TerminalSize>>,
}

impl Entry {
    fn new(profile: SessionProfile) -> Self {
        Self {
            profile,
            session: None,
            size: Arc::default(),
        }
    }

    fn start(&mut self, changes: &watch::Sender<rpc::ChangeNotice>) {
        self.session = Some(TerminalSession::start(
            self.profile.clone(),
            changes.clone(),
            Arc::clone(&self.size),
        ));
    }
}

struct Daemon {
    sessions: Arc<Mutex<Registry>>,
    stop: watch::Sender<bool>,
    profile_path: PathBuf,
    changes: watch::Sender<rpc::ChangeNotice>,
}

pub async fn serve(profiles: Option<PathBuf>) -> crate::Result<()> {
    eprintln!(
        "Daemon PID {} binding {}",
        std::process::id(),
        crate::ADDRESS
    );
    let listener = std::net::TcpListener::bind(crate::ADDRESS)?;
    listener.set_nonblocking(true)?;
    // Reserve the address until the old sessions have been fully stopped.
    let incoming = listener.try_clone()?;
    // Tokio requires the cloned listener itself to be nonblocking.
    incoming.set_nonblocking(true)?;
    let incoming = tokio::net::TcpListener::from_std(incoming)?;
    eprintln!("Loading workspace configuration");
    let (profile_path, workspaces) = match profiles {
        Some(path) => {
            let workspaces = workspace_profile::load(&path)?;
            (path, workspaces)
        }
        None => load_standard_config()?,
    };
    eprintln!(
        "Loaded {} workspace profile(s) from {}",
        workspaces.len(),
        profile_path.display()
    );
    eprintln!(
        "Preparing {} auto-start session(s)",
        workspaces
            .iter()
            .flat_map(|workspace| &workspace.sessions)
            .filter(|session| session.auto_start)
            .count()
    );
    let (changes, _) = watch::channel(rpc::ChangeNotice::default());
    let sessions = Arc::new(Mutex::new(registry(workspaces, &changes)));
    let (stop, mut stopped) = watch::channel(false);
    let daemon = Daemon {
        changes,
        sessions: Arc::clone(&sessions),
        stop: stop.clone(),
        profile_path,
    };
    let service =
        TerminalDaemonServer::new(daemon).send_compressed(tonic::codec::CompressionEncoding::Gzip);
    eprintln!(
        "Serving terminal, filesystem, and monitoring RPCs on {}",
        crate::ADDRESS
    );
    let result = tonic::transport::Server::builder()
        .add_service(service)
        .add_service(filesystem::service(stop.subscribe()))
        .add_service(monitoring::service(stop.subscribe()))
        .serve_with_incoming_shutdown(TcpListenerStream::new(incoming), async {
            tokio::select! {
                _ = stopped.changed() => { eprintln!("gRPC shutdown requested"); },
                _ = tokio::signal::ctrl_c() => { eprintln!("Ctrl+C received"); stop.send_replace(true); },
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
    eprintln!("Stopping {} session supervisor(s)", running.len());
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

fn registry(
    workspaces: Vec<WorkspaceProfile>,
    changes: &watch::Sender<rpc::ChangeNotice>,
) -> Registry {
    let metadata = workspaces
        .iter()
        .map(|profile| (profile.name.clone(), profile.metadata.clone()))
        .collect();
    let entries = workspaces
        .into_iter()
        .flat_map(|workspace| {
            workspace.sessions.into_iter().map(move |profile| {
                let key = (workspace.name.clone(), profile.name.clone());
                let mut entry = Entry::new(profile);
                if entry.profile.auto_start {
                    entry.start(changes);
                }
                (key, entry)
            })
        })
        .collect();
    Registry {
        entries,
        workspaces: metadata,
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
        metadata: Some(encode_metadata(&entry.profile.metadata)),
        running: entry
            .session
            .as_ref()
            .is_some_and(|session| session.active.borrow().is_some()),
    }
}

fn session_list(registry: &Registry) -> rpc::SessionList {
    rpc::SessionList {
        sessions: registry
            .entries
            .iter()
            .map(|(key, entry)| info(key, entry))
            .collect(),
        workspaces: registry.workspaces.keys().cloned().collect(),
        workspace_metadata: registry
            .workspaces
            .iter()
            .map(|(name, metadata)| (name.clone(), encode_metadata(metadata)))
            .collect(),
    }
}

fn encode_metadata(metadata: &Metadata) -> rpc::ProfileMetadata {
    rpc::ProfileMetadata {
        json: serde_json::Value::Object(metadata.clone()).to_string(),
    }
}

fn decode_metadata(metadata: Option<rpc::ProfileMetadata>) -> Result<Metadata, Status> {
    let metadata = metadata.ok_or_else(|| Status::invalid_argument("Metadata is required"))?;
    serde_json::from_str(&metadata.json)
        .map_err(|_| Status::invalid_argument("Metadata must be a JSON object"))
}

impl Registry {
    fn profiles(&self) -> BTreeMap<String, WorkspaceProfile> {
        let mut profiles: BTreeMap<_, _> = self
            .workspaces
            .iter()
            .map(|(name, metadata)| {
                (
                    name.clone(),
                    WorkspaceProfile {
                        name: name.clone(),
                        metadata: metadata.clone(),
                        sessions: Vec::new(),
                    },
                )
            })
            .collect();
        for ((workspace, _), entry) in &self.entries {
            profiles
                .get_mut(workspace)
                .expect("Session workspace exists")
                .sessions
                .push(entry.profile.clone());
        }
        profiles
    }
}

pub(super) fn notify_change(
    changes: &watch::Sender<rpc::ChangeNotice>,
    workspace: Option<&str>,
    session: Option<&str>,
) {
    changes.send_modify(|notice| {
        notice.revision = notice.revision.wrapping_add(1);
        notice.workspace = workspace.map(str::to_owned);
        notice.session = session.map(str::to_owned);
    });
}

impl Daemon {
    fn lifecycle(&self) -> Lifecycle<'_> {
        Lifecycle::Serving {
            profile: &self.profile_path,
            stop: &self.stop,
        }
    }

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
            entry.start(&self.changes);
        }
        notify_change(&self.changes, Some(&key.0), Some(&key.1));
        eprintln!(
            "{} session {:?}/{:?}",
            if restart { "Restarting" } else { "Stopped" },
            key.0,
            key.1
        );
        Ok(())
    }

    async fn edit_workspace(
        &self,
        old: Option<String>,
        new: Option<String>,
    ) -> Result<Response<rpc::Empty>, Status> {
        let new = new.map(|name| name.trim().to_owned());
        if new.as_ref().is_some_and(|name| {
            name.is_empty() || name.contains('/') || name.chars().any(char::is_control)
        }) {
            return Err(Status::invalid_argument(
                "Enter a workspace name without slashes or control characters",
            ));
        }
        let mut registry = self.sessions.lock().await;
        if old
            .as_ref()
            .is_some_and(|name| !registry.workspaces.contains_key(name))
        {
            return Err(Status::not_found("Unknown workspace"));
        }
        if old == new {
            return Ok(Response::new(rpc::Empty {}));
        }
        if new
            .as_ref()
            .is_some_and(|name| registry.workspaces.contains_key(name))
        {
            return Err(Status::already_exists("Workspace already exists"));
        }
        let mut profiles = registry.profiles();
        let old_profile = old.as_ref().and_then(|name| profiles.remove(name));
        if let Some(name) = &new {
            let mut profile = old_profile.unwrap_or_else(|| WorkspaceProfile {
                name: name.clone(),
                metadata: Metadata::new(),
                sessions: Vec::new(),
            });
            profile.name.clone_from(name);
            profiles.insert(name.clone(), profile);
        }
        self.save_profiles(profiles)?;
        let mut stopped = Vec::new();
        let metadata = old
            .as_ref()
            .and_then(|name| registry.workspaces.remove(name));
        if let Some(old_name) = &old {
            for (mut key, entry) in std::mem::take(&mut registry.entries) {
                if key.0 == *old_name {
                    if let Some(name) = &new {
                        key.0 = name.clone();
                    } else {
                        if let Some(session) = entry.session {
                            session.request_stop();
                            stopped.push(session);
                        }
                        continue;
                    }
                }
                registry.entries.insert(key, entry);
            }
        }
        if let Some(name) = &new {
            registry
                .workspaces
                .insert(name.clone(), metadata.unwrap_or_default());
        }
        drop(registry);
        notify_change(&self.changes, new.as_deref().or(old.as_deref()), None);
        eprintln!("Workspace changed: {old:?} -> {new:?}");
        for session in stopped {
            session
                .join()
                .await
                .map_err(|error| Status::internal(error.to_string()))?;
        }
        Ok(Response::new(rpc::Empty {}))
    }

    fn persist_change(
        &self,
        sessions: &Registry,
        key: &(String, String),
        replacement: Option<&SessionProfile>,
    ) -> Result<(), Status> {
        let mut profiles = sessions.profiles();
        let workspace = profiles
            .entry(key.0.clone())
            .or_insert_with(|| WorkspaceProfile {
                name: key.0.clone(),
                metadata: Metadata::new(),
                sessions: Vec::new(),
            });
        workspace.sessions.retain(|profile| profile.name != key.1);
        if let Some(profile) = replacement {
            workspace.sessions.push(profile.clone());
        }
        self.save_profiles(profiles)
    }

    fn save_profiles(&self, profiles: BTreeMap<String, WorkspaceProfile>) -> Result<(), Status> {
        let profiles: Vec<_> = profiles.into_values().collect();
        workspace_profile::save(&self.profile_path, &profiles).map_err(|error| {
            eprintln!(
                "Could not save workspace profiles to {}: {error}",
                self.profile_path.display()
            );
            Status::internal("Could not save workspace profiles")
        })
    }
}

fn settings(session: rpc::SessionRef, profile: &SessionProfile) -> rpc::SessionSettings {
    use rpc::session_settings::Restart;
    let (restart, delay_ms) = match profile.restart {
        RestartPolicy::Never => (Restart::Never, 0),
        RestartPolicy::OnFailure { delay_ms } => (Restart::OnFailure, delay_ms),
        RestartPolicy::Always { delay_ms } => (Restart::Always, delay_ms),
    };
    rpc::SessionSettings {
        session: Some(session),
        program: profile.program.clone(),
        args: profile.args.clone(),
        working_directory: profile
            .working_directory
            .as_ref()
            .map(|path| path.to_string_lossy().into_owned()),
        environment: profile.environment.clone().into_iter().collect(),
        startup_input: profile.startup_input.clone(),
        auto_start: profile.auto_start,
        restart: restart.into(),
        delay_ms,
    }
}

fn lifecycle_error(error: Box<dyn std::error::Error + Send + Sync>) -> Status {
    use std::io::ErrorKind;
    match error.downcast_ref::<std::io::Error>().map(|err| err.kind()) {
        Some(ErrorKind::InvalidInput) => Status::invalid_argument(error.to_string()),
        Some(ErrorKind::PermissionDenied) => Status::permission_denied(error.to_string()),
        Some(ErrorKind::WouldBlock) => Status::aborted(error.to_string()),
        _ => Status::internal(error.to_string()),
    }
}

#[tonic::async_trait]
impl TerminalDaemon for Daemon {
    type AttachStream = ReceiverStream<Result<rpc::ScreenUpdate, Status>>;

    async fn status(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::DaemonStatus>, Status> {
        use sysinfo::System;

        Ok(Response::new(rpc::DaemonStatus {
            profiles: Some(
                std::path::absolute(&self.profile_path)
                    .unwrap_or_else(|_| self.profile_path.clone())
                    .to_string_lossy()
                    .into_owned(),
            ),
            version: crate::VERSION.into(),
            executable: std::env::current_exe()
                .ok()
                .map(|path| path.to_string_lossy().into_owned()),
            hostname: System::host_name(),
            operating_system: System::long_os_version()
                .or_else(|| Some(std::env::consts::OS.into())),
            architecture: Some(crate::lifecycle::host_architecture()),
            kernel_version: System::kernel_version(),
            working_directory: std::env::current_dir()
                .ok()
                .map(|path| path.to_string_lossy().into_owned()),
        }))
    }

    async fn install_daemon(
        &self,
        request: Request<rpc::DaemonInstallRequest>,
    ) -> Result<Response<rpc::DaemonLifecycleStatus>, Status> {
        let request = request.into_inner();
        self.lifecycle()
            .install(request.executable.as_deref().map(std::path::Path::new))
            .await
            .map(Response::new)
            .map_err(lifecycle_error)
    }

    async fn uninstall_daemon(
        &self,
        _: Request<rpc::Empty>,
    ) -> Result<Response<rpc::DaemonLifecycleStatus>, Status> {
        self.lifecycle()
            .uninstall()
            .await
            .map(Response::new)
            .map_err(lifecycle_error)
    }

    async fn get_daemon_lifecycle_status(
        &self,
        _: Request<rpc::Empty>,
    ) -> Result<Response<rpc::DaemonLifecycleStatus>, Status> {
        self.lifecycle()
            .status()
            .await
            .map(Response::new)
            .map_err(lifecycle_error)
    }

    async fn stop(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::Empty>, Status> {
        self.stop.send_replace(true);
        Ok(Response::new(rpc::Empty {}))
    }

    async fn create_workspace(
        &self,
        request: Request<rpc::WorkspaceRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.edit_workspace(None, Some(request.into_inner().name))
            .await
    }

    async fn rename_workspace(
        &self,
        request: Request<rpc::RenameWorkspaceRequest>,
    ) -> Result<Response<rpc::Empty>, Status> {
        let request = request.into_inner();
        self.edit_workspace(Some(request.name), Some(request.new_name))
            .await
    }

    async fn delete_workspace(
        &self,
        request: Request<rpc::WorkspaceRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.edit_workspace(Some(request.into_inner().name), None)
            .await
    }

    async fn update_workspace_metadata(
        &self,
        request: Request<rpc::UpdateWorkspaceMetadataRequest>,
    ) -> Result<Response<rpc::Empty>, Status> {
        let request = request.into_inner();
        let name = request
            .workspace
            .ok_or_else(|| Status::invalid_argument("Workspace is required"))?
            .name;
        let metadata = decode_metadata(request.metadata)?;
        let mut registry = self.sessions.lock().await;
        let current = registry
            .workspaces
            .get(&name)
            .ok_or_else(|| Status::not_found("Unknown workspace"))?;
        if current != &metadata {
            let mut profiles = registry.profiles();
            profiles.get_mut(&name).expect("Workspace exists").metadata = metadata.clone();
            self.save_profiles(profiles)?;
            registry.workspaces.insert(name.clone(), metadata);
            notify_change(&self.changes, Some(&name), None);
            eprintln!("Updated metadata for workspace {name:?}");
        }
        Ok(Response::new(rpc::Empty {}))
    }

    async fn update_session_metadata(
        &self,
        request: Request<rpc::UpdateSessionMetadataRequest>,
    ) -> Result<Response<rpc::Empty>, Status> {
        let request = request.into_inner();
        let key = session_key(
            request
                .session
                .ok_or_else(|| Status::invalid_argument("Session is required"))?,
        )?;
        let metadata = decode_metadata(request.metadata)?;
        let mut registry = self.sessions.lock().await;
        let entry = registry
            .entries
            .get(&key)
            .ok_or_else(|| Status::not_found("Unknown session"))?;
        if entry.profile.metadata != metadata {
            let mut profile = entry.profile.clone();
            profile.metadata = metadata;
            self.persist_change(&registry, &key, Some(&profile))?;
            registry
                .entries
                .get_mut(&key)
                .expect("Session exists")
                .profile = profile;
            notify_change(&self.changes, Some(&key.0), Some(&key.1));
            eprintln!("Updated metadata for session {:?}/{:?}", key.0, key.1);
        }
        Ok(Response::new(rpc::Empty {}))
    }

    async fn list(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::SessionList>, Status> {
        Ok(Response::new(session_list(&*self.sessions.lock().await)))
    }

    type WatchChangesStream = ReceiverStream<Result<rpc::ChangeNotice, Status>>;

    async fn watch_changes(
        &self,
        _: Request<rpc::Empty>,
    ) -> Result<Response<Self::WatchChangesStream>, Status> {
        let (tx, rx) = mpsc::channel(1);
        let mut changes = self.changes.subscribe();
        let mut stop = self.stop.subscribe();
        tokio::spawn(async move {
            tokio::select! {
                biased;
                _ = stop.wait_for(|stopping| *stopping) => {},
                _ = tx.closed() => {},
                _ = async {
                    loop {
                        let notice = changes.borrow_and_update().clone();
                        if tx.send(Ok(notice)).await.is_err() || changes.changed().await.is_err() {
                            break;
                        }
                    }
                } => {}
            }
        });
        Ok(Response::new(ReceiverStream::new(rx)))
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
            metadata: Metadata::new(),
        };
        self.persist_change(&sessions, &key, Some(&profile))?;
        let mut entry = Entry::new(profile);
        entry.start(&self.changes);
        let result = info(&key, &entry);
        eprintln!("Created session {:?}/{:?}", key.0, key.1);
        sessions.workspaces.entry(key.0.clone()).or_default();
        notify_change(&self.changes, Some(&key.0), Some(&key.1));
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

    async fn rename_session(
        &self,
        request: Request<rpc::RenameSessionRequest>,
    ) -> Result<Response<rpc::SessionInfo>, Status> {
        let request = request.into_inner();
        let key = session_key(
            request
                .session
                .ok_or_else(|| Status::invalid_argument("Session is required"))?,
        )?;
        let name = request.new_name.trim().to_owned();
        if name.is_empty() || name.contains('/') || name.chars().any(char::is_control) {
            return Err(Status::invalid_argument(
                "Enter a session name without slashes or control characters",
            ));
        }
        let mut registry = self.sessions.lock().await;
        let entry = registry
            .entries
            .get(&key)
            .ok_or_else(|| Status::not_found("Unknown session"))?;
        if name == key.1 {
            return Ok(Response::new(info(&key, entry)));
        }
        let new_key = (key.0.clone(), name);
        if registry.entries.contains_key(&new_key) {
            return Err(Status::already_exists("Session already exists"));
        }
        let mut profile = entry.profile.clone();
        profile.name.clone_from(&new_key.1);
        self.persist_change(&registry, &key, Some(&profile))?;
        let mut entry = registry
            .entries
            .remove(&key)
            .expect("Session exists under registry lock");
        entry.profile = profile;
        let result = info(&new_key, &entry);
        registry.entries.insert(new_key.clone(), entry);
        notify_change(&self.changes, Some(&new_key.0), Some(&new_key.1));
        eprintln!("Renamed session {:?}/{:?} to {:?}", key.0, key.1, new_key.1);
        Ok(Response::new(result))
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
        notify_change(&self.changes, Some(&key.0), Some(&key.1));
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

    async fn get_session_profile(
        &self,
        request: Request<rpc::SessionRef>,
    ) -> Result<Response<rpc::SessionSettings>, Status> {
        let session = request.into_inner();
        let key = session_key(session.clone())?;
        let registry = self.sessions.lock().await;
        let entry = registry
            .entries
            .get(&key)
            .ok_or_else(|| Status::not_found("Unknown session"))?;
        Ok(Response::new(settings(session, &entry.profile)))
    }

    async fn update_session_profile(
        &self,
        request: Request<rpc::SessionSettings>,
    ) -> Result<Response<rpc::SessionSettings>, Status> {
        use rpc::session_settings::Restart;
        let request = request.into_inner();
        let session = request
            .session
            .ok_or_else(|| Status::invalid_argument("Session is required"))?;
        let key = session_key(session.clone())?;
        let restart = match Restart::try_from(request.restart)
            .map_err(|_| Status::invalid_argument("Invalid restart policy"))?
        {
            Restart::Never => RestartPolicy::Never,
            Restart::OnFailure => RestartPolicy::OnFailure {
                delay_ms: request.delay_ms,
            },
            Restart::Always => RestartPolicy::Always {
                delay_ms: request.delay_ms,
            },
        };
        if request
            .startup_input
            .iter()
            .any(|line| line.contains(['\r', '\n']))
        {
            return Err(Status::invalid_argument(
                "Startup input entries must be single lines",
            ));
        }
        let mut registry = self.sessions.lock().await;
        let entry = registry
            .entries
            .get(&key)
            .ok_or_else(|| Status::not_found("Unknown session"))?;
        let profile = SessionProfile {
            id: entry.profile.id.clone(),
            name: entry.profile.name.clone(),
            program: request.program,
            args: request.args,
            working_directory: request.working_directory.map(PathBuf::from),
            environment: request.environment.into_iter().collect(),
            startup_input: request.startup_input,
            auto_start: request.auto_start,
            restart,
            metadata: entry.profile.metadata.clone(),
        };
        self.persist_change(&registry, &key, Some(&profile))?;
        registry.entries.get_mut(&key).unwrap().profile = profile.clone();
        notify_change(&self.changes, Some(&key.0), Some(&key.1));
        eprintln!("Updated saved profile {:?}/{:?}", key.0, key.1);
        Ok(Response::new(settings(session, &profile)))
    }

    async fn get_scrollback(
        &self,
        request: Request<rpc::ScrollbackRequest>,
    ) -> Result<Response<rpc::ScrollbackPage>, Status> {
        let request = request.into_inner();
        let key = session_key(
            request
                .session
                .ok_or_else(|| Status::invalid_argument("Session is required"))?,
        )?;
        let handle = {
            let registry = self.sessions.lock().await;
            registry
                .entries
                .get(&key)
                .ok_or_else(|| Status::not_found("Unknown session"))?
                .session
                .as_ref()
                .and_then(|session| {
                    session
                        .active
                        .borrow()
                        .as_ref()
                        .map(|(_, handle)| handle.clone())
                })
        }
        .ok_or_else(|| Status::failed_precondition("Session is stopped"))?;
        let mut screen = (*handle.snapshot().screen).clone();
        let total = screen.scrollback_len() as u32;
        let offset = request.offset.min(total);
        let limit = if request.limit == 0 {
            50
        } else {
            request.limit.min(100)
        };
        let count = limit.min(total - offset);
        let (height, cols) = screen.size();
        let mut rows = Vec::with_capacity(count as usize);
        let mut remaining = count;
        while remaining > 0 {
            screen.set_scrollback((offset + remaining) as usize);
            let visible = remaining.min(u32::from(height.get()));
            for row in 0..visible as u16 {
                rows.push(rpc::Row {
                    index: rows.len() as u32,
                    cells: (0..cols.get())
                        .filter_map(|col| screen.cell(row, col))
                        .map(cell)
                        .collect(),
                });
            }
            remaining -= visible;
        }
        Ok(Response::new(rpc::ScrollbackPage {
            rows,
            total_rows: total,
            next_offset: offset + count,
        }))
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
        let full_buffers = first.as_ref().is_some_and(|message| message.full_buffers);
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
                entry.start(&self.changes);
            }
            entry.session.as_ref().unwrap().active.clone()
        };
        let (tx, rx) = mpsc::channel(8);
        eprintln!("Attached client to {:?}/{:?}", key.0, key.1);
        tokio::spawn(async move {
            tokio::select! {
                _ = stop.wait_for(|stopping| *stopping) => {},
                _ = tx.closed() => {},
                result = attachment(active, incoming, &tx, full_buffers) => {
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

async fn send_snapshot(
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
    async fn updates_profile_metadata_without_starting_a_session() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("workspaces.json");
        std::fs::write(
            &path,
            r#"[{"name":"dev","sessions":[{"id":"shell","name":"Shell"}]}]"#,
        )
        .unwrap();
        let (changes, _) = watch::channel(rpc::ChangeNotice::default());
        let daemon = Daemon {
            sessions: Arc::new(Mutex::new(registry(
                workspace_profile::load(&path).unwrap(),
                &changes,
            ))),
            changes,
            stop: watch::channel(false).0,
            profile_path: path.clone(),
        };
        let session = rpc::SessionRef {
            workspace: "dev".into(),
            name: "Shell".into(),
        };
        let workspace_metadata = r#"{"colorTheme":"Solarized"}"#;
        let session_metadata = r#"{"appearance":{"fontSize":14}}"#;
        daemon
            .update_workspace_metadata(Request::new(rpc::UpdateWorkspaceMetadataRequest {
                workspace: Some(rpc::WorkspaceRef { name: "dev".into() }),
                metadata: Some(rpc::ProfileMetadata {
                    json: workspace_metadata.into(),
                }),
            }))
            .await
            .unwrap();
        daemon
            .update_session_metadata(Request::new(rpc::UpdateSessionMetadataRequest {
                session: Some(session.clone()),
                metadata: Some(rpc::ProfileMetadata {
                    json: session_metadata.into(),
                }),
            }))
            .await
            .unwrap();
        assert_eq!(daemon.changes.borrow().revision, 2);
        let invalid = daemon
            .update_session_metadata(Request::new(rpc::UpdateSessionMetadataRequest {
                session: Some(session.clone()),
                metadata: Some(rpc::ProfileMetadata { json: "[]".into() }),
            }))
            .await
            .unwrap_err();
        assert_eq!(invalid.code(), tonic::Code::InvalidArgument);
        let mut settings = daemon
            .get_session_profile(Request::new(session))
            .await
            .unwrap()
            .into_inner();
        settings.program = Some("/bin/sh".into());
        daemon
            .update_session_profile(Request::new(settings))
            .await
            .unwrap();
        daemon
            .rename_workspace(Request::new(rpc::RenameWorkspaceRequest {
                name: "dev".into(),
                new_name: "development".into(),
            }))
            .await
            .unwrap();
        let list = daemon
            .list(Request::new(rpc::Empty {}))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(
            list.workspace_metadata["development"].json,
            workspace_metadata
        );
        assert_eq!(
            list.sessions[0].metadata.as_ref().unwrap().json,
            session_metadata
        );
        assert!(!list.sessions[0].running);
        let saved = workspace_profile::load(&path).unwrap();
        assert_eq!(encode_metadata(&saved[0].metadata).json, workspace_metadata);
        assert_eq!(
            encode_metadata(&saved[0].sessions[0].metadata).json,
            session_metadata
        );
    }

    #[tokio::test]
    async fn workspace_changes_persist() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("workspaces.json");
        let daemon = Daemon {
            changes: watch::channel(rpc::ChangeNotice::default()).0,
            sessions: Arc::new(Mutex::new(Registry::default())),
            stop: watch::channel(false).0,
            profile_path: path.clone(),
        };
        use tokio_stream::StreamExt;
        let mut changes = daemon
            .watch_changes(Request::new(rpc::Empty {}))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(changes.next().await.unwrap().unwrap().revision, 0);
        daemon
            .create_workspace(Request::new(rpc::WorkspaceRef { name: "dev".into() }))
            .await
            .unwrap();
        daemon
            .rename_workspace(Request::new(rpc::RenameWorkspaceRequest {
                name: "dev".into(),
                new_name: "training".into(),
            }))
            .await
            .unwrap();
        let mut revision = 0;
        while revision < 2 {
            let notice = tokio::time::timeout(std::time::Duration::from_secs(2), changes.next())
                .await
                .unwrap()
                .unwrap()
                .unwrap();
            revision = notice.revision;
            if revision == 2 {
                assert_eq!(notice.workspace.as_deref(), Some("training"));
            }
        }
        assert_eq!(workspace_profile::load(&path).unwrap()[0].name, "training");
        daemon
            .delete_workspace(Request::new(rpc::WorkspaceRef {
                name: "training".into(),
            }))
            .await
            .unwrap();
        assert!(workspace_profile::load(&path).unwrap().is_empty());
    }

    #[tokio::test]
    async fn full_snapshot_contains_primary_history_while_alternate_is_active() {
        let rows = std::num::NonZeroU16::new(2).unwrap();
        let cols = std::num::NonZeroU16::new(12).unwrap();
        let mut parser = vt100::Parser::new(rows, cols, 10);
        parser.process(b"old\r\nprimary\r\nlive\x1b[?1049h\x1b[Halternate");
        let (tx, mut rx) = mpsc::channel(8);
        assert!(
            send_snapshot(
                &tx,
                1,
                ScreenSnapshot {
                    revision: 8,
                    screen: Arc::new(parser.screen().clone()),
                },
                true
            )
            .await
        );
        let primary = rx.recv().await.unwrap().unwrap().buffer_chunk.unwrap();
        let alternate = rx.recv().await.unwrap().unwrap().buffer_chunk.unwrap();
        let final_update = rx.recv().await.unwrap().unwrap();
        let line = |row: &rpc::Row| {
            row.cells
                .iter()
                .map(|cell| cell.text.as_str())
                .collect::<String>()
        };
        assert!(!primary.alternate);
        assert_eq!(
            primary.rows.iter().map(line).collect::<Vec<_>>(),
            ["old", "primary", "live"]
        );
        assert!(alternate.alternate);
        assert_eq!(line(&alternate.rows[0]), "alternate");
        assert!(final_update.alternate_screen);
        assert_eq!(final_update.retained_history_rows, Some(1));
        assert_eq!(final_update.revision, 8);
    }

    #[tokio::test]
    async fn manages_same_named_tabs_in_two_workspaces() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("workspaces.json");
        std::fs::write(&path, "[]").unwrap();
        let daemon = Daemon {
            changes: watch::channel(rpc::ChangeNotice::default()).0,
            sessions: Arc::new(Mutex::new(registry(
                workspace_profile::load(&path).unwrap(),
                &watch::channel(rpc::ChangeNotice::default()).0,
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
        let dev_handle = runs[0].borrow().as_ref().unwrap().1.clone();
        dev_handle.resize(132, 43).await.unwrap();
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
        let (rows, cols) = restarted
            .borrow()
            .as_ref()
            .unwrap()
            .1
            .snapshot()
            .screen
            .size();
        assert_eq!((cols.get(), rows.get()), (132, 43));

        let ops = rpc::SessionRef {
            workspace: "ops".into(),
            name: "Shell".into(),
        };
        let mut profile = daemon
            .get_session_profile(Request::new(ops.clone()))
            .await
            .unwrap()
            .into_inner();
        profile.startup_input = vec!["echo saved".into()];
        profile.auto_start = true;
        daemon
            .update_session_profile(Request::new(profile))
            .await
            .unwrap();
        let profiles = workspace_profile::load(&path).unwrap();
        assert!(profiles[1].sessions[0].auto_start);
        assert_eq!(profiles[1].sessions[0].startup_input, ["echo saved"]);
        let page = daemon
            .get_scrollback(Request::new(rpc::ScrollbackRequest {
                session: Some(ops),
                offset: 0,
                limit: 50,
            }))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(page.total_rows, 0);
        assert!(page.rows.is_empty());

        let renamed = daemon
            .rename_session(Request::new(rpc::RenameSessionRequest {
                session: Some(rpc::SessionRef {
                    workspace: "ops".into(),
                    name: "Shell".into(),
                }),
                new_name: "Monitoring".into(),
            }))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(renamed.id, profiles[1].sessions[0].id);
        assert!(renamed.running);
        assert!(!runs[1].has_changed().unwrap());
        assert_eq!(
            workspace_profile::load(&path).unwrap()[1].sessions[0].name,
            "Monitoring"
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
            .remove(Request::new(renamed.session.unwrap()))
            .await
            .unwrap();

        assert_eq!(names, ["dev", "ops"]);
        assert!(persisted[0].sessions.is_empty());
        assert_eq!(persisted[1].sessions[0].name, "Monitoring");
    }
}
