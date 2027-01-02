use super::terminal::{
    connection::{TerminalHandle, TerminalSize},
    session::TerminalSession,
};
use crate::{
    profiles::{
        self, AgentSessionProfile, Metadata, RestartPolicy, SessionProfile, WorkspaceProfile,
        WorkspaceSessionProfile,
    },
    rpc,
};
use std::{
    collections::BTreeMap,
    path::{Path, PathBuf},
    sync::{Arc, Mutex as StdMutex},
};
use tokio::sync::{Mutex, watch};
use tonic::Status;

#[derive(Default)]
struct Registry {
    entries: BTreeMap<(String, String), Entry>,
    agents: BTreeMap<String, (String, AgentSessionProfile)>,
    workspaces: BTreeMap<String, Metadata>,
}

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
            {
                let changes = changes.clone();
                // A running session can move to a renamed workspace.
                move || notify_change(&changes, None, None)
            },
            Arc::clone(&self.size),
        ));
    }
}

fn registry(
    workspaces: Vec<WorkspaceProfile>,
    changes: &watch::Sender<rpc::ChangeNotice>,
) -> Registry {
    let mut registry = Registry::default();
    for workspace in workspaces {
        for profile in workspace.sessions {
            match profile {
                WorkspaceSessionProfile::Terminal(profile) => {
                    let key = (workspace.name.clone(), profile.name.clone());
                    let mut entry = Entry::new(profile);
                    if entry.profile.auto_start {
                        entry.start(changes);
                    }
                    registry.entries.insert(key, entry);
                }
                WorkspaceSessionProfile::Agent(profile) => {
                    registry
                        .agents
                        .insert(profile.id.clone(), (workspace.name.clone(), profile));
                }
            }
        }
        registry
            .workspaces
            .insert(workspace.name, workspace.metadata);
    }
    registry
}

pub(super) fn session_key(session: rpc::SessionRef) -> Result<(String, String), Status> {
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

pub(super) fn encode_metadata(metadata: &Metadata) -> rpc::ProfileMetadata {
    rpc::ProfileMetadata {
        json: serde_json::Value::Object(metadata.clone()).to_string(),
    }
}

pub(super) fn decode_metadata(metadata: Option<rpc::ProfileMetadata>) -> Result<Metadata, Status> {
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
                .push(WorkspaceSessionProfile::Terminal(entry.profile.clone()));
        }
        for (workspace, profile) in self.agents.values() {
            profiles
                .get_mut(workspace)
                .expect("Agent workspace exists")
                .sessions
                .push(WorkspaceSessionProfile::Agent(profile.clone()));
        }
        profiles
    }
}

fn notify_change(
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

#[derive(Default)]
pub(super) struct WorkspaceEdit {
    stopped: Vec<TerminalSession>,
}

impl WorkspaceEdit {
    pub(super) async fn join(self) -> Result<(), Status> {
        for session in self.stopped {
            session
                .join()
                .await
                .map_err(|error| Status::internal(error.to_string()))?;
        }
        Ok(())
    }
}

pub(super) struct Workspaces {
    sessions: Mutex<Registry>,
    profile_path: PathBuf,
    changes: watch::Sender<rpc::ChangeNotice>,
}

impl Workspaces {
    pub(super) fn new(profile_path: PathBuf, profiles: Vec<WorkspaceProfile>) -> Self {
        let (changes, _) = watch::channel(rpc::ChangeNotice::default());
        let sessions = Mutex::new(registry(profiles, &changes));
        Self {
            sessions,
            profile_path,
            changes,
        }
    }

    pub(super) fn profile_path(&self) -> &Path {
        &self.profile_path
    }

    pub(super) fn changes(&self) -> watch::Receiver<rpc::ChangeNotice> {
        self.changes.subscribe()
    }

    pub(super) async fn list(&self) -> rpc::SessionList {
        session_list(&*self.sessions.lock().await)
    }

    pub(super) async fn shutdown(&self) -> crate::Result<()> {
        let sessions = std::mem::take(&mut *self.sessions.lock().await);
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
        Ok(())
    }

    pub(super) async fn change_session_run(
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

    pub(super) async fn edit_workspace(
        &self,
        old: Option<String>,
        new: Option<String>,
    ) -> Result<WorkspaceEdit, Status> {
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
            return Ok(WorkspaceEdit::default());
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
        let mut edit = WorkspaceEdit::default();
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
                            edit.stopped.push(session);
                        }
                        continue;
                    }
                }
                registry.entries.insert(key, entry);
            }
        }
        if let Some(old_name) = &old {
            registry.agents.retain(|_, (workspace, _)| {
                if workspace != old_name {
                    return true;
                }
                if let Some(new_name) = &new {
                    workspace.clone_from(new_name);
                    return true;
                }
                false
            });
        }
        if let Some(name) = &new {
            registry
                .workspaces
                .insert(name.clone(), metadata.unwrap_or_default());
        }
        drop(registry);
        notify_change(&self.changes, new.as_deref().or(old.as_deref()), None);
        eprintln!("Workspace changed: {old:?} -> {new:?}");
        Ok(edit)
    }

    pub(super) async fn agent_profiles(
        &self,
        workspace: &str,
    ) -> Result<Vec<AgentSessionProfile>, Status> {
        let registry = self.sessions.lock().await;
        if !registry.workspaces.contains_key(workspace) {
            return Err(Status::not_found("Unknown workspace"));
        }
        Ok(registry
            .agents
            .values()
            .filter(|(owner, _)| owner == workspace)
            .map(|(_, profile)| profile.clone())
            .collect())
    }

    pub(super) async fn set_agent(
        &self,
        workspace: &str,
        profile: AgentSessionProfile,
    ) -> Result<(), Status> {
        let mut registry = self.sessions.lock().await;
        if registry
            .agents
            .get(&profile.id)
            .is_some_and(|(owner, _)| owner != workspace)
        {
            return Err(Status::already_exists(
                "Agent tab belongs to another workspace",
            ));
        }
        let mut profiles = registry.profiles();
        let sessions = &mut profiles
            .get_mut(workspace)
            .ok_or_else(|| Status::not_found("Unknown workspace"))?
            .sessions;
        match sessions.iter_mut().find(|entry| entry.id() == profile.id) {
            Some(entry @ WorkspaceSessionProfile::Agent(_)) => {
                *entry = WorkspaceSessionProfile::Agent(profile.clone());
            }
            Some(_) => return Err(Status::already_exists("Workspace tab ID already exists")),
            None => sessions.push(WorkspaceSessionProfile::Agent(profile.clone())),
        }
        self.save_profiles(profiles)?;
        registry
            .agents
            .insert(profile.id.clone(), (workspace.to_owned(), profile));
        notify_change(&self.changes, Some(workspace), None);
        Ok(())
    }

    pub(super) async fn remove_agent(&self, id: &str) -> Result<(), Status> {
        let mut registry = self.sessions.lock().await;
        let (workspace, _) = registry
            .agents
            .get(id)
            .ok_or_else(|| Status::not_found("Unknown workspace agent"))?;
        let mut profiles = registry.profiles();
        profiles
            .get_mut(workspace)
            .expect("Agent workspace exists")
            .sessions
            .retain(|session| session.id() != id);
        self.save_profiles(profiles)?;
        notify_change(&self.changes, Some(workspace), None);
        registry.agents.remove(id);
        Ok(())
    }

    pub(super) async fn update_workspace_metadata(
        &self,
        name: String,
        metadata: Metadata,
    ) -> Result<(), Status> {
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
        Ok(())
    }

    pub(super) async fn update_session_metadata(
        &self,
        key: (String, String),
        metadata: Metadata,
    ) -> Result<(), Status> {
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
        Ok(())
    }

    pub(super) async fn create(
        &self,
        request: rpc::CreateSession,
    ) -> Result<rpc::SessionInfo, Status> {
        let key = session_key(
            request
                .session
                .ok_or_else(|| Status::invalid_argument("Session is required"))?,
        )?;
        let mut sessions = self.sessions.lock().await;
        if sessions.entries.contains_key(&key)
            || sessions
                .agents
                .values()
                .any(|(workspace, profile)| workspace == &key.0 && profile.id == key.1)
        {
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
        Ok(result)
    }

    pub(super) async fn rename_session(
        &self,
        request: rpc::RenameSessionRequest,
    ) -> Result<rpc::SessionInfo, Status> {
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
            return Ok(info(&key, entry));
        }
        let new_key = (key.0.clone(), name);
        if registry.entries.contains_key(&new_key)
            || registry
                .agents
                .values()
                .any(|(workspace, profile)| workspace == &new_key.0 && profile.id == new_key.1)
        {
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
        Ok(result)
    }

    pub(super) async fn remove(&self, request: rpc::SessionRef) -> Result<(), Status> {
        let key = session_key(request)?;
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
        Ok(())
    }

    pub(super) async fn get_session_profile(
        &self,
        request: rpc::SessionRef,
    ) -> Result<rpc::SessionSettings, Status> {
        let session = request;
        let key = session_key(session.clone())?;
        let registry = self.sessions.lock().await;
        let entry = registry
            .entries
            .get(&key)
            .ok_or_else(|| Status::not_found("Unknown session"))?;
        Ok(settings(session, &entry.profile))
    }

    pub(super) async fn update_session_profile(
        &self,
        request: rpc::SessionSettings,
    ) -> Result<rpc::SessionSettings, Status> {
        use rpc::session_settings::Restart;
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
        Ok(settings(session, &profile))
    }

    pub(super) async fn scrollback_handle(
        &self,
        key: &(String, String),
    ) -> Result<TerminalHandle, Status> {
        {
            let registry = self.sessions.lock().await;
            registry
                .entries
                .get(key)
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
        .ok_or_else(|| Status::failed_precondition("Session is stopped"))
    }

    pub(super) async fn attach(
        &self,
        key: &(String, String),
    ) -> Result<watch::Receiver<Option<(u64, TerminalHandle)>>, Status> {
        let mut sessions = self.sessions.lock().await;
        let entry = sessions
            .entries
            .get_mut(key)
            .ok_or_else(|| Status::not_found("Unknown session"))?;
        if entry
            .session
            .as_ref()
            .is_none_or(TerminalSession::is_finished)
        {
            entry.start(&self.changes);
        }
        Ok(entry.session.as_ref().unwrap().active.clone())
    }

    #[cfg(all(test, unix))]
    pub(super) async fn active_run(
        &self,
        key: &(String, String),
    ) -> Option<watch::Receiver<Option<(u64, TerminalHandle)>>> {
        let registry = self.sessions.lock().await;
        registry
            .entries
            .get(key)?
            .session
            .as_ref()
            .map(|session| session.active.clone())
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
        workspace.sessions.retain(|profile| !matches!(profile, WorkspaceSessionProfile::Terminal(terminal) if terminal.name == key.1));
        if let Some(profile) = replacement {
            workspace
                .sessions
                .push(WorkspaceSessionProfile::Terminal(profile.clone()));
        }
        self.save_profiles(profiles)
    }

    fn save_profiles(&self, profiles: BTreeMap<String, WorkspaceProfile>) -> Result<(), Status> {
        let profiles: Vec<_> = profiles.into_values().collect();
        profiles::save(&self.profile_path, &profiles).map_err(|error| {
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
