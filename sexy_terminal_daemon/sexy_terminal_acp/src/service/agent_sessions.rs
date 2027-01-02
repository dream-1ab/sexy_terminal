use std::{path::Path, time::Duration};

use agent_client_protocol::{
    Agent, Client, Error, UntypedMessage,
    schema::ProtocolVersion,
    v1::{
        ConnectionTo,
        schema::{ErrorCode, ForkSessionRequest, Implementation, InitializeRequest},
    },
};
use serde_json::{Value, json};

use super::*;
use crate::sessions::Shared;

pub(super) type AgentSessionKey = (String, String);

pub(super) struct AgentSessionRuntime {
    pub(super) shared: Arc<Shared>,
    pub(super) running: Mutex<Option<Arc<Session>>>,
}

impl AcpService {
    pub(super) async fn list_agent_sessions_impl(
        &self,
        request: rpc::ListAgentSessionsRequest,
    ) -> Result<rpc::ListAgentSessionsResponse, Status> {
        self.stopping()?;
        if request
            .working_directory
            .as_deref()
            .is_some_and(|cwd| !Path::new(cwd).is_absolute())
        {
            return Err(Status::invalid_argument(
                "Specify an absolute working directory",
            ));
        }
        let launch = self.resolve_launch(&request.agent_id).await?;
        let permit = self.reserve_session()?;
        let response = tokio::time::timeout(
            Duration::from_secs(20),
            Client
                .v1()
                .connect_with(launch.into_agent(), async |cx: ConnectionTo<Agent>| {
                    let init = cx
                        .send_request(InitializeRequest::new(ProtocolVersion::V1).client_info(
                            Implementation::new("sexy_terminald", self.client_version),
                        ))
                        .block_task()
                        .await?;
                    if init.protocol_version != ProtocolVersion::V1
                        || init.agent_capabilities.session_capabilities.list.is_none()
                    {
                        return Err(Error::method_not_found()
                            .data("Agent does not advertise session listing"));
                    }
                    let mut params = json!({});
                    if let Some(cwd) = request.working_directory {
                        params["cwd"] = json!(cwd);
                    }
                    if let Some(cursor) = request.cursor {
                        params["cursor"] = json!(cursor);
                    }
                    cx.send_request(UntypedMessage::new("session/list", params)?)
                        .block_task()
                        .await
                }),
        )
        .await
        .map_err(|_| Status::deadline_exceeded("ACP session listing timed out"))?
        .map_err(|error| Status::failed_precondition(error.to_string()))?;
        drop(permit);
        let managed = self.managed.lock().await;
        let sessions = response["sessions"]
            .as_array()
            .into_iter()
            .flatten()
            .filter_map(|entry| {
                let id = entry["sessionId"].as_str()?.to_owned();
                let cwd = entry["cwd"].as_str()?.to_owned();
                if id.is_empty() || !Path::new(&cwd).is_absolute() {
                    return None;
                }
                let key = (request.agent_id.clone(), id.clone());
                let optional = |field: &str| entry[field].as_str().map(str::to_owned);
                Some(rpc::AgentSessionInfo {
                    session: Some(rpc::AgentSessionRef {
                        agent_id: request.agent_id.clone(),
                        session_id: id,
                        working_directory: cwd,
                    }),
                    title: optional("title"),
                    updated_at: optional("updatedAt"),
                    conversation: managed.get(&key).map(|runtime| runtime.shared.info()),
                })
            })
            .collect();
        Ok(rpc::ListAgentSessionsResponse {
            sessions,
            next_cursor: response
                .get("nextCursor")
                .and_then(Value::as_str)
                .map(str::to_owned),
        })
    }

    pub(super) async fn fork_agent_session_impl(
        &self,
        source: rpc::AgentSessionRef,
    ) -> Result<rpc::ForkAgentSessionResponse, Status> {
        use rpc::fork_agent_session_response::Outcome;

        self.stopping()?;
        let (agent_id, source_id) = validate_reference(&source)?;
        let cwd = working_directory(&AgentLocation::AbsolutePath(
            source.working_directory.clone().into(),
        ))
        .await?;
        let launch = self.resolve_launch(&agent_id).await?;
        let _permit = self.reserve_session()?;
        let mut shutdown = self.shutdown.clone();
        let request = ForkSessionRequest::new(source_id.clone(), cwd);
        let client_version = self.client_version;
        let fork =
            Client
                .v1()
                .connect_with(launch.into_agent(), async move |cx: ConnectionTo<Agent>| {
                    let init = cx
                        .send_request(
                            InitializeRequest::new(ProtocolVersion::V1)
                                .client_info(Implementation::new("sexy_terminald", client_version)),
                        )
                        .block_task()
                        .await?;
                    if init.protocol_version != ProtocolVersion::V1 {
                        return Err(
                            Error::invalid_params().data("The agent did not negotiate ACP v1")
                        );
                    }
                    if init.agent_capabilities.session_capabilities.fork.is_none() {
                        return Ok(None);
                    }
                    let result = cx.send_request(request).block_task().await?;
                    Ok(Some(result.session_id.to_string()))
                });
        let result = tokio::select! {
            _ = shutdown.wait_for(|stop| *stop) => return Err(Status::unavailable("Daemon is stopping")),
            result = tokio::time::timeout(Duration::from_secs(20), fork) => result
                .map_err(|_| Status::deadline_exceeded("ACP session fork timed out"))?,
        };
        let outcome = match result {
            Ok(Some(session_id)) if !session_id.is_empty() && session_id != source_id => {
                Outcome::Session(rpc::AgentSessionRef {
                    agent_id,
                    session_id,
                    working_directory: source.working_directory,
                })
            }
            Ok(Some(_)) => {
                return Err(Status::data_loss(
                    "Agent did not return a distinct fork session ID",
                ));
            }
            Ok(None) => {
                Outcome::UnsupportedReason("Agent does not advertise session forking".into())
            }
            Err(error) if error.code == ErrorCode::MethodNotFound => {
                Outcome::UnsupportedReason("Agent does not implement session/fork".into())
            }
            Err(error) => return Err(Status::failed_precondition(error.to_string())),
        };
        Ok(rpc::ForkAgentSessionResponse {
            outcome: Some(outcome),
        })
    }

    pub(super) async fn attach_agent_session_impl(
        &self,
        reference: rpc::AgentSessionRef,
    ) -> Result<rpc::Conversation, Status> {
        self.stopping()?;
        let key = validate_reference(&reference)?;
        if !self
            .agents
            .iter()
            .any(|agent| agent.descriptor().id == reference.agent_id)
        {
            return Err(Status::not_found("Unknown ACP agent"));
        }
        let mut managed = self.managed.lock().await;
        let runtime = managed.entry(key).or_insert_with(|| {
            let shared = Arc::new(Shared::new(
                reference.agent_id,
                Path::new(&reference.working_directory),
            ));
            shared.identify(reference.session_id);
            shared.status(rpc::ConversationState::Stopped, 0, false, String::new());
            Arc::new(AgentSessionRuntime {
                shared,
                running: Mutex::new(None),
            })
        });
        Ok(runtime.shared.info())
    }

    pub(super) async fn start_agent_session_impl(
        &self,
        reference: rpc::AgentSessionRef,
    ) -> Result<rpc::Conversation, Status> {
        let key = validate_reference(&reference)?;
        self.attach_agent_session_impl(reference).await?;
        let runtime = self
            .managed
            .lock()
            .await
            .get(&key)
            .cloned()
            .ok_or_else(|| Status::unavailable("Daemon is stopping"))?;
        let mut running = runtime.running.lock().await;
        self.stopping()?;
        if let Some(running) = running.as_ref() {
            let info = running.shared.info();
            if !is_terminal(&info) && info.state() != rpc::ConversationState::Stopped {
                return Ok(info);
            }
        }
        if let Some(previous) = running.take() {
            previous.join().await;
        }
        let shared = Arc::clone(&runtime.shared);
        let cwd = working_directory(&AgentLocation::AbsolutePath(
            shared.info().working_directory.into(),
        ))
        .await?;
        let launch = self.resolve_launch(&key.0).await?;
        let permit = self.reserve_session()?;
        shared.status(rpc::ConversationState::Starting, 0, false, String::new());
        let (session, ready) = Session::spawn(
            self.client_version,
            shared,
            cwd,
            launch,
            self.shutdown.clone(),
            permit,
            Some(key.1),
        );
        let result = ready.await;
        match result {
            Ok(Ok(())) => {
                let info = session.shared.info();
                *running = Some(Arc::new(session));
                Ok(info)
            }
            Ok(Err(status)) => {
                session.join().await;
                Err(status)
            }
            Err(_) => {
                session.request_close();
                session.join().await;
                Err(Status::unavailable("ACP agent exited during startup"))
            }
        }
    }

    pub(super) async fn stop_agent_session_impl(
        &self,
        reference: rpc::AgentSessionRef,
    ) -> Result<(), Status> {
        let key = validate_reference(&reference)?;
        let runtime = self.managed.lock().await.get(&key).cloned();
        if let Some(runtime) = runtime {
            let mut running = runtime.running.lock().await;
            runtime.shared.cancel_pending_input();
            if let Some(session) = running.take() {
                session.request_close();
                session.join().await;
            }
            runtime
                .shared
                .status(rpc::ConversationState::Stopped, 0, false, String::new());
        }
        Ok(())
    }

    fn reserve_session(&self) -> Result<tokio::sync::OwnedSemaphorePermit, Status> {
        Arc::clone(&self.slots)
            .try_acquire_owned()
            .map_err(|_| Status::resource_exhausted("Stop an ACP session before starting another"))
    }
}

fn validate_reference(reference: &rpc::AgentSessionRef) -> Result<AgentSessionKey, Status> {
    if reference.agent_id.is_empty()
        || reference.session_id.is_empty()
        || reference.session_id.len() > 4096
        || !Path::new(&reference.working_directory).is_absolute()
    {
        return Err(Status::invalid_argument(
            "Provide an agent, session ID and absolute working directory",
        ));
    }
    Ok((reference.agent_id.clone(), reference.session_id.clone()))
}
