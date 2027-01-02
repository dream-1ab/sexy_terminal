use std::{collections::BTreeMap, path::PathBuf, sync::Arc};

use tokio::sync::{Mutex, Semaphore, broadcast, mpsc, oneshot, watch};
use tokio_stream::wrappers::ReceiverStream;
use tonic::{Request, Response, Status};
use uuid::Uuid;

use crate::{AgentLocation, AgentSessionProfile, WorkspaceAgentStore, prompt::Prompt};

mod agent_sessions;

use agent_sessions::{AgentSessionKey, AgentSessionRuntime};

use super::{
    agents::{self, AgentAvailability, AgentEnvironment, IAgent},
    rpc::{
        self,
        agent_conversations_server::{AgentConversations, AgentConversationsServer},
    },
    sessions::{Command, Session},
};

const MAX_CONVERSATIONS: usize = 32;

#[derive(Clone)]
pub struct AcpService {
    pub(super) agents: Arc<Vec<Box<dyn IAgent>>>,
    environment: Arc<Mutex<Option<Arc<AgentEnvironment>>>>,
    managed: Arc<Mutex<BTreeMap<AgentSessionKey, Arc<AgentSessionRuntime>>>>,
    shutdown: watch::Receiver<bool>,
    slots: Arc<Semaphore>,
    workspaces: Arc<dyn WorkspaceAgentStore>,
    client_version: &'static str,
}

impl AcpService {
    pub fn new(
        shutdown: watch::Receiver<bool>,
        workspaces: Arc<dyn WorkspaceAgentStore>,
        client_version: &'static str,
    ) -> crate::Result<Self> {
        Ok(Self {
            agents: Arc::new(agents::bundled()?),
            environment: Arc::default(),
            managed: Arc::default(),
            shutdown,
            slots: Arc::new(Semaphore::new(MAX_CONVERSATIONS)),
            workspaces,
            client_version,
        })
    }

    pub fn grpc(&self) -> AgentConversationsServer<Self> {
        AgentConversationsServer::new(self.clone())
    }

    pub async fn shutdown(&self) {
        let managed = std::mem::take(&mut *self.managed.lock().await);
        let mut sessions = Vec::new();
        for runtime in managed.into_values() {
            if let Some(session) = runtime.running.lock().await.take() {
                sessions.push(session);
            }
        }
        for session in &sessions {
            session.request_close();
        }
        for session in sessions {
            session.join().await;
        }
    }

    async fn session(&self, id: &str) -> Result<Arc<Session>, Status> {
        let runtime = self
            .managed_runtime(id)
            .await
            .ok_or_else(|| Status::not_found("Unknown ACP conversation"))?;
        let session = runtime.running.lock().await.clone();
        session.ok_or_else(|| Status::failed_precondition("Start the agent session first"))
    }

    async fn managed_runtime(&self, id: &str) -> Option<Arc<AgentSessionRuntime>> {
        self.managed
            .lock()
            .await
            .values()
            .find(|runtime| runtime.shared.info().id == id)
            .cloned()
    }

    async fn start_conversation(
        &self,
        agent_id: String,
        location: &AgentLocation,
    ) -> Result<rpc::Conversation, Status> {
        self.stopping()?;
        let cwd = working_directory(location).await?;
        let launch = self.resolve_launch(&agent_id).await?;
        let permit = Arc::clone(&self.slots).try_acquire_owned().map_err(|_| {
            Status::resource_exhausted("Close an ACP conversation before creating another")
        })?;
        let (session, ready) = Session::start(
            self.client_version,
            agent_id,
            cwd,
            launch,
            self.shutdown.clone(),
            permit,
        );
        ready
            .await
            .map_err(|_| Status::unavailable("ACP agent exited during startup"))??;
        let info = session.shared.info();
        let agent_session_id = info
            .agent_session_id
            .clone()
            .ok_or_else(|| Status::internal("Agent did not return a session ID"))?;
        let mut managed = self.managed.lock().await;
        self.stopping()?;
        match managed.entry((info.agent_id.clone(), agent_session_id)) {
            std::collections::btree_map::Entry::Vacant(entry) => {
                entry.insert(Arc::new(AgentSessionRuntime {
                    shared: Arc::clone(&session.shared),
                    running: Mutex::new(Some(Arc::new(session))),
                }));
            }
            std::collections::btree_map::Entry::Occupied(_) => {
                return Err(Status::already_exists(
                    "Agent returned an existing session ID",
                ));
            }
        }
        Ok(info)
    }

    async fn agent_environment(&self, refresh: bool) -> Arc<AgentEnvironment> {
        let mut cached = self.environment.lock().await;
        if refresh || cached.is_none() {
            *cached = Some(Arc::new(agents::shell_environment::capture().await));
        }
        Arc::clone(cached.as_ref().expect("environment snapshot initialized"))
    }

    async fn resolve_launch(&self, agent_id: &str) -> Result<super::agents::AgentLaunch, Status> {
        let agent_id = agent_id.to_owned();
        let environment = self.agent_environment(false).await;
        let agents = Arc::clone(&self.agents);
        tokio::task::spawn_blocking(move || {
            let agent = agents
                .iter()
                .find(|agent| agent.descriptor().id == agent_id)
                .ok_or_else(|| Status::not_found("Unknown ACP agent"))?;
            let descriptor = agent.descriptor();
            let launch = match agent.resolve_launch(&environment) {
                AgentAvailability::Ready(launch) => launch,
                AgentAvailability::Missing => {
                    return Err(Status::failed_precondition(format!(
                        "{} is not installed on the daemon host. {}",
                        descriptor.name, descriptor.setup_url
                    )));
                }
                AgentAvailability::UnsupportedPlatform => {
                    return Err(Status::failed_precondition(
                        "ACP agent is unavailable on this host platform",
                    ));
                }
            };
            Ok(launch)
        })
        .await
        .map_err(|_| Status::internal("ACP agent discovery failed"))?
    }

    fn stopping(&self) -> Result<(), Status> {
        if *self.shutdown.borrow() {
            return Err(Status::unavailable("Daemon is stopping"));
        }
        Ok(())
    }
}

#[tonic::async_trait]
impl AgentConversations for AcpService {
    async fn list_agent_sessions(
        &self,
        request: Request<rpc::ListAgentSessionsRequest>,
    ) -> Result<Response<rpc::ListAgentSessionsResponse>, Status> {
        self.list_agent_sessions_impl(request.into_inner())
            .await
            .map(Response::new)
    }

    async fn attach_agent_session(
        &self,
        request: Request<rpc::AgentSessionRef>,
    ) -> Result<Response<rpc::Conversation>, Status> {
        self.attach_agent_session_impl(request.into_inner())
            .await
            .map(Response::new)
    }

    async fn start_agent_session(
        &self,
        request: Request<rpc::AgentSessionRef>,
    ) -> Result<Response<rpc::Conversation>, Status> {
        self.start_agent_session_impl(request.into_inner())
            .await
            .map(Response::new)
    }

    async fn stop_agent_session(
        &self,
        request: Request<rpc::AgentSessionRef>,
    ) -> Result<Response<rpc::Accepted>, Status> {
        self.stop_agent_session_impl(request.into_inner()).await?;
        Ok(Response::new(rpc::Accepted {}))
    }

    async fn fork_agent_session(
        &self,
        request: Request<rpc::AgentSessionRef>,
    ) -> Result<Response<rpc::ForkAgentSessionResponse>, Status> {
        self.fork_agent_session_impl(request.into_inner())
            .await
            .map(Response::new)
    }

    async fn list_agents(
        &self,
        _: Request<rpc::ListAgentsRequest>,
    ) -> Result<Response<rpc::ListAgentsResponse>, Status> {
        let environment = self.agent_environment(true).await;
        let agents = Arc::clone(&self.agents);
        let agents = tokio::task::spawn_blocking(move || {
            agents
                .iter()
                .map(|agent| {
                    let descriptor = agent.descriptor();
                    let availability = match agent.resolve_launch(&environment) {
                        AgentAvailability::Ready(_) => rpc::Availability::Ready,
                        AgentAvailability::Missing => rpc::Availability::Missing,
                        AgentAvailability::UnsupportedPlatform => {
                            rpc::Availability::UnsupportedPlatform
                        }
                    };
                    rpc::Agent {
                        id: descriptor.id.clone(),
                        name: descriptor.name.clone(),
                        availability: availability.into(),
                        install_instructions: descriptor.install_instructions.clone(),
                        setup_url: descriptor.setup_url.clone(),
                    }
                })
                .collect()
        })
        .await
        .map_err(|_| Status::internal("ACP agent discovery failed"))?;
        Ok(Response::new(rpc::ListAgentsResponse { agents }))
    }

    async fn list_conversations(
        &self,
        _: Request<rpc::ListConversationsRequest>,
    ) -> Result<Response<rpc::ListConversationsResponse>, Status> {
        let conversations = self
            .managed
            .lock()
            .await
            .values()
            .map(|runtime| runtime.shared.info())
            .collect();
        Ok(Response::new(rpc::ListConversationsResponse {
            conversations,
        }))
    }

    async fn create_conversation(
        &self,
        request: Request<rpc::CreateConversationRequest>,
    ) -> Result<Response<rpc::Conversation>, Status> {
        let request = request.into_inner();
        use rpc::create_conversation_request::Location;
        let location = match request.location {
            Some(Location::AbsolutePath(path)) => AgentLocation::AbsolutePath(path.into()),
            Some(Location::Home(_)) => AgentLocation::Home,
            None => {
                return Err(Status::invalid_argument(
                    "Choose an absolute directory or the daemon user's home",
                ));
            }
        };
        let info = self.start_conversation(request.agent_id, &location).await?;
        Ok(Response::new(info))
    }

    async fn list_workspace_agents(
        &self,
        request: Request<rpc::ListWorkspaceAgentsRequest>,
    ) -> Result<Response<rpc::ListWorkspaceAgentsResponse>, Status> {
        let profiles = self
            .workspaces
            .agent_profiles(&request.into_inner().workspace)
            .await?;
        Ok(Response::new(rpc::ListWorkspaceAgentsResponse {
            agents: profiles.into_iter().map(workspace_agent).collect(),
        }))
    }

    async fn set_workspace_agent(
        &self,
        request: Request<rpc::SetWorkspaceAgentRequest>,
    ) -> Result<Response<rpc::WorkspaceAgent>, Status> {
        self.stopping()?;
        let request = request.into_inner();
        if request.agent_id.trim().is_empty()
            || request.session_id.trim().is_empty()
            || request.session_id.len() > 4096
            || request
                .id
                .as_ref()
                .is_some_and(|id| id.trim().is_empty() || id.len() > 4096)
        {
            return Err(Status::invalid_argument(
                "Provide a valid tab and agent session reference",
            ));
        }
        let profile = AgentSessionProfile::new(
            request.id.unwrap_or_else(|| Uuid::new_v4().to_string()),
            request.agent_id,
            request.session_id,
        );
        self.workspaces
            .set_agent(&request.workspace, profile.clone())
            .await?;
        Ok(Response::new(workspace_agent(profile)))
    }

    async fn remove_workspace_agent(
        &self,
        request: Request<rpc::WorkspaceAgentRef>,
    ) -> Result<Response<rpc::Accepted>, Status> {
        self.workspaces
            .remove_agent(&request.into_inner().id)
            .await?;
        Ok(Response::new(rpc::Accepted {}))
    }

    type WatchConversationStream = ReceiverStream<Result<rpc::ConversationUpdate, Status>>;

    async fn watch_conversation(
        &self,
        request: Request<rpc::ConversationRef>,
    ) -> Result<Response<Self::WatchConversationStream>, Status> {
        let id = request.into_inner().conversation_id;
        let runtime = self
            .managed_runtime(&id)
            .await
            .ok_or_else(|| Status::not_found("Unknown ACP conversation"))?;
        let shared = Arc::clone(&runtime.shared);
        let view = shared.view();
        let (tx, rx) = mpsc::channel(8);
        let mut shutdown = self.shutdown.clone();
        tokio::spawn(async move {
            let _view = view;
            let stream = async {
                let (mut replay, mut updates) = shared.subscribe();
                loop {
                    for event in replay.drain(..) {
                        if tx.send(Ok(event)).await.is_err() {
                            return;
                        }
                    }
                    loop {
                        match updates.recv().await {
                            Ok(event) => {
                                if tx.send(Ok(event)).await.is_err() {
                                    return;
                                }
                            }
                            Err(broadcast::error::RecvError::Lagged(_)) => {
                                (replay, updates) = shared.subscribe();
                                break;
                            }
                            Err(broadcast::error::RecvError::Closed) => return,
                        }
                    }
                }
            };
            tokio::select! {
                _ = shutdown.wait_for(|stop| *stop) => {},
                _ = tx.closed() => {},
                _ = stream => {},
            }
        });
        Ok(Response::new(ReceiverStream::new(rx)))
    }

    async fn set_session_mode(
        &self,
        request: Request<rpc::SetSessionModeRequest>,
    ) -> Result<Response<rpc::Accepted>, Status> {
        self.stopping()?;
        let request = request.into_inner();
        if request.mode_id.trim().is_empty() || request.mode_id.len() > 4096 {
            return Err(Status::invalid_argument("Provide a valid ACP mode ID"));
        }
        let session = self.session(&request.conversation_id).await?;
        let (done, accepted) = oneshot::channel();
        send(
            &session,
            Command::SetMode {
                id: request.mode_id,
                done,
            },
            accepted,
        )
        .await
    }

    async fn set_session_config_option(
        &self,
        request: Request<rpc::SetSessionConfigOptionRequest>,
    ) -> Result<Response<rpc::Accepted>, Status> {
        self.stopping()?;
        use rpc::set_session_config_option_request::Value;
        let request = request.into_inner();
        if request.config_id.is_empty() || request.config_id.len() > 4096 {
            return Err(Status::invalid_argument("Provide a valid ACP config ID"));
        }
        let value = match request.value {
            Some(Value::SelectValue(value)) if !value.is_empty() && value.len() <= 4096 => {
                value.as_str().into()
            }
            Some(Value::BooleanValue(value)) => value.into(),
            _ => return Err(Status::invalid_argument("Provide an ACP config value")),
        };
        let session = self.session(&request.conversation_id).await?;
        let (done, accepted) = oneshot::channel();
        send(
            &session,
            Command::SetConfig {
                id: request.config_id,
                value,
                done,
            },
            accepted,
        )
        .await
    }

    async fn send_prompt(
        &self,
        request: Request<rpc::SendPromptRequest>,
    ) -> Result<Response<rpc::Accepted>, Status> {
        self.stopping()?;
        let request = request.into_inner();
        let session = self.session(&request.conversation_id).await?;
        let steer = request.steer;
        let prompt = Prompt::from_request(request, &session.shared.prompt_capabilities())?;
        let (done, accepted) = oneshot::channel();
        send(
            &session,
            Command::Prompt {
                prompt,
                steer,
                done,
            },
            accepted,
        )
        .await
    }

    async fn answer_elicitation(
        &self,
        request: Request<rpc::AnswerElicitationRequest>,
    ) -> Result<Response<rpc::Accepted>, Status> {
        use rpc::answer_elicitation_request::Answer;
        let request = request.into_inner();
        let runtime = self
            .managed_runtime(&request.conversation_id)
            .await
            .ok_or_else(|| Status::not_found("Unknown ACP conversation"))?;
        let content = match request.answer {
            Some(Answer::ContentJson(json)) if json.len() <= 64 * 1024 => Some(
                serde_json::from_str(&json)
                    .map_err(|_| Status::invalid_argument("Invalid form answers"))?,
            ),
            Some(Answer::Decline(_)) => None,
            _ => return Err(Status::invalid_argument("A form answer is required")),
        };
        runtime
            .shared
            .answer_elicitation(&request.elicitation_id, content)?;
        Ok(Response::new(rpc::Accepted {}))
    }

    async fn answer_permission(
        &self,
        request: Request<rpc::AnswerPermissionRequest>,
    ) -> Result<Response<rpc::Accepted>, Status> {
        let request = request.into_inner();
        let runtime = self
            .managed_runtime(&request.conversation_id)
            .await
            .ok_or_else(|| Status::not_found("Unknown ACP conversation"))?;
        let answer = match request.answer {
            Some(rpc::answer_permission_request::Answer::OptionId(id)) => Some(id),
            Some(rpc::answer_permission_request::Answer::Cancel(_)) => None,
            None => {
                return Err(Status::invalid_argument(
                    "An ACP permission answer is required",
                ));
            }
        };
        runtime
            .shared
            .answer_permission(&request.permission_id, answer)?;
        Ok(Response::new(rpc::Accepted {}))
    }

    async fn cancel_turn(
        &self,
        request: Request<rpc::ConversationRef>,
    ) -> Result<Response<rpc::Accepted>, Status> {
        let session = self.session(&request.into_inner().conversation_id).await?;
        let (done, accepted) = oneshot::channel();
        send(&session, Command::Cancel { done }, accepted).await
    }
}

async fn send(
    session: &Session,
    command: Command,
    accepted: oneshot::Receiver<Result<(), Status>>,
) -> Result<Response<rpc::Accepted>, Status> {
    session
        .commands
        .try_send(command)
        .map_err(|error| match error {
            mpsc::error::TrySendError::Full(_) => {
                Status::resource_exhausted("ACP command queue is full")
            }
            mpsc::error::TrySendError::Closed(_) => {
                Status::failed_precondition("ACP conversation is no longer running")
            }
        })?;
    accepted
        .await
        .map_err(|_| Status::unavailable("ACP agent disconnected"))??;
    Ok(Response::new(rpc::Accepted {}))
}

fn is_terminal(conversation: &rpc::Conversation) -> bool {
    matches!(
        conversation.state(),
        rpc::ConversationState::Closed | rpc::ConversationState::Failed
    )
}

fn workspace_agent(profile: AgentSessionProfile) -> rpc::WorkspaceAgent {
    rpc::WorkspaceAgent {
        id: profile.id,
        agent_id: profile.agent_id,
        session_id: profile.session_id,
    }
}

async fn working_directory(location: &AgentLocation) -> Result<PathBuf, Status> {
    let path = match location {
        AgentLocation::AbsolutePath(path) => path.clone(),
        AgentLocation::Home => {
            #[cfg(windows)]
            let key = "USERPROFILE";
            #[cfg(unix)]
            let key = "HOME";
            std::env::var_os(key).map(PathBuf::from).ok_or_else(|| {
                Status::failed_precondition("Daemon user's home directory is unavailable")
            })?
        }
    };
    if !path.is_absolute() {
        return Err(Status::invalid_argument(
            "ACP working directory must be an absolute path on the daemon host",
        ));
    }
    if !tokio::fs::metadata(&path)
        .await
        .is_ok_and(|metadata| metadata.is_dir())
    {
        return Err(Status::invalid_argument(
            "ACP working directory is missing or inaccessible on the daemon host",
        ));
    }
    Ok(path)
}
