use std::{
    collections::VecDeque,
    future::Future,
    path::PathBuf,
    pin::Pin,
    sync::Arc,
    time::{Duration, Instant},
};

use agent_client_protocol::{
    Agent, Client, Error, UntypedMessage,
    schema::ProtocolVersion,
    v1::{
        ConnectionTo, Responder,
        schema::{
            CancelNotification, ClientCapabilities, CloseSessionRequest, CreateElicitationRequest,
            CreateElicitationResponse, ElicitationAction, ElicitationCapabilities,
            ElicitationFormCapabilities, ElicitationMode, ElicitationScope, Implementation,
            InitializeRequest, NewSessionRequest, PromptRequest, PromptResponse,
            RequestPermissionOutcome, RequestPermissionRequest, RequestPermissionResponse,
            SelectedPermissionOutcome, SessionId, SessionNotification,
            SetSessionConfigOptionRequest, SetSessionModeRequest,
        },
    },
};
use serde_json::{Value, json};
use tokio::sync::{mpsc, oneshot, watch};
use tonic::Status;
use uuid::Uuid;

use super::{
    agents::AgentLaunch,
    prompt::Prompt,
    rpc::{self, ConversationState, conversation_update::Update},
    sessions::{Command, Shared},
};

const STARTUP_TIMEOUT: Duration = Duration::from_secs(20);
const STEERING_TIMEOUT: Duration = Duration::from_secs(15);
const STOP_TIMEOUT: Duration = Duration::from_secs(10);
const MAX_QUEUED_PROMPTS: usize = 16;

type Pending<T> = Pin<Box<dyn Future<Output = Result<T, Error>> + Send>>;

pub(super) async fn run(
    client_version: &'static str,
    shared: Arc<Shared>,
    launch: AgentLaunch,
    cwd: PathBuf,
    existing_id: Option<String>,
    mut incoming: mpsc::Receiver<Command>,
    mut closing: watch::Receiver<bool>,
    mut shutdown: watch::Receiver<bool>,
    ready: oneshot::Sender<Result<(), Status>>,
) {
    let agent = launch.into_agent();
    let updates = Arc::clone(&shared);
    let permissions = Arc::clone(&shared);
    let elicitations = Arc::clone(&shared);
    let state = Arc::clone(&shared);
    let mut ready = Some(ready);
    let connection = Client
        .v1()
        .on_receive_notification(
            async move |notification: SessionNotification, _cx| {
                let update = serde_json::to_value(&notification.update)?;
                let payload = update.to_string();
                if payload.len() <= 256 * 1024 {
                    match update["sessionUpdate"].as_str() {
                        Some("config_option_update") => updates.metadata(|meta| {
                            meta.config_options_json = update["configOptions"].to_string();
                        }),
                        Some("current_mode_update") => {
                            if let Some(id) = update["currentModeId"].as_str() {
                                updates.current_mode(id);
                            }
                        }
                        Some("usage_update") => updates.metadata(|meta| {
                            meta.usage_json = payload.clone();
                        }),
                        Some("available_commands_update") => updates.metadata(|meta| {
                            meta.available_commands_json = update["availableCommands"].to_string();
                        }),
                        _ => {}
                    }
                }
                updates.record_agent_update(update);
                Ok(())
            },
            agent_client_protocol::on_receive_notification!(),
        )
        .on_receive_request(
            async move |request: RequestPermissionRequest,
                        responder: Responder<RequestPermissionResponse>,
                        cx: ConnectionTo<Agent>| {
                let tool = serde_json::to_value(&request.tool_call)?;
                let string = |key: &str| tool[key].as_str().map(str::to_owned);
                let permission = rpc::Permission {
                    id: Uuid::new_v4().to_string(),
                    tool_call_json: tool.to_string(),
                    tool_call_id: request.tool_call.tool_call_id.to_string(),
                    title: string("title"),
                    tool_kind: string("kind"),
                    tool_status: string("status"),
                    raw_input_json: tool.get("rawInput").map(Value::to_string),
                    locations: tool["locations"]
                        .as_array()
                        .into_iter()
                        .flatten()
                        .filter_map(|location| {
                            Some(rpc::ToolLocation {
                                path: location["path"].as_str()?.to_owned(),
                                line: location["line"]
                                    .as_u64()
                                    .and_then(|line| u32::try_from(line).ok()),
                            })
                        })
                        .collect(),
                    options: request
                        .options
                        .into_iter()
                        .map(|option| rpc::PermissionOption {
                            id: option.option_id.to_string(),
                            label: option.name,
                            kind: serde_json::to_value(option.kind)
                                .ok()
                                .and_then(|value| value.as_str().map(str::to_owned))
                                .unwrap_or_default(),
                        })
                        .collect(),
                };
                let Some(decision) = permissions.request_permission(permission) else {
                    return responder.respond(RequestPermissionResponse::new(
                        RequestPermissionOutcome::Cancelled,
                    ));
                };
                cx.spawn(async move {
                    let outcome = match decision.await.ok().flatten() {
                        Some(option) => RequestPermissionOutcome::Selected(
                            SelectedPermissionOutcome::new(option),
                        ),
                        None => RequestPermissionOutcome::Cancelled,
                    };
                    responder.respond(RequestPermissionResponse::new(outcome))
                })
            },
            agent_client_protocol::on_receive_request!(),
        )
        .on_receive_request(
            async move |request: CreateElicitationRequest,
                        responder: Responder<CreateElicitationResponse>,
                        cx: ConnectionTo<Agent>| {
                let ElicitationMode::Form(form) = request.mode else {
                    return responder
                        .respond(CreateElicitationResponse::new(ElicitationAction::Decline));
                };
                let conversation = elicitations.info();
                if !matches!(&form.scope, ElicitationScope::Session(scope)
                    if conversation.agent_session_id.as_deref() == Some(scope.session_id.0.as_ref()))
                    || conversation.state() == ConversationState::Starting
                {
                    return responder.respond(CreateElicitationResponse::new(ElicitationAction::Decline));
                }
                let schema = serde_json::to_value(form.requested_schema)?;
                let Some(answer) = elicitations.request_elicitation(request.message, schema) else {
                    return responder
                        .respond(CreateElicitationResponse::new(ElicitationAction::Cancel));
                };
                cx.spawn(async move {
                    let response = answer.await.unwrap_or_else(|_| {
                        CreateElicitationResponse::new(ElicitationAction::Cancel)
                    });
                    responder.respond(response)
                })
            },
            agent_client_protocol::on_receive_request!(),
        )
        .connect_with(agent, async |cx: ConnectionTo<Agent>| {
            let setup = async {
                let init = cx
                    .send_request(
                        InitializeRequest::new(ProtocolVersion::V1)
                            .client_info(Implementation::new("sexy_terminald", client_version))
                            .client_capabilities(
                                ClientCapabilities::new().elicitation(
                                    ElicitationCapabilities::new()
                                        .form(ElicitationFormCapabilities::new()),
                                ),
                            ),
                    )
                    .block_task()
                    .await?;
                if init.protocol_version != ProtocolVersion::V1 {
                    return Err(Error::invalid_params().data("The agent did not negotiate ACP v1"));
                }
                let steering = init
                    .meta
                    .as_ref()
                    .and_then(|meta| meta.get("steering"))
                    .and_then(|value| value.get("supported"))
                    .and_then(Value::as_bool)
                    == Some(true);
                let can_close = init.agent_capabilities.session_capabilities.close.is_some();
                let (session_id, session_json, config_options, modes) =
                    if let Some(existing) = &existing_id {
                        let id = SessionId::new(existing.as_str());
                        if init.agent_capabilities.load_session {
                            state.clear_replay();
                            let result = cx
                                .send_request(
                                    agent_client_protocol::v1::schema::LoadSessionRequest::new(
                                        id.clone(),
                                        cwd,
                                    ),
                                )
                                .block_task()
                                .await?;
                            (
                                id,
                                serde_json::to_string(&result)?,
                                result.config_options,
                                result.modes,
                            )
                        } else if init
                            .agent_capabilities
                            .session_capabilities
                            .resume
                            .is_some()
                        {
                            let result = cx
                                .send_request(
                                    agent_client_protocol::v1::schema::ResumeSessionRequest::new(
                                        id.clone(),
                                        cwd,
                                    ),
                                )
                                .block_task()
                                .await?;
                            (
                                id,
                                serde_json::to_string(&result)?,
                                result.config_options,
                                result.modes,
                            )
                        } else {
                            return Err(Error::invalid_params()
                                .data("Agent does not support reopening saved sessions"));
                        }
                    } else {
                        let result = cx
                            .send_request(NewSessionRequest::new(cwd))
                            .block_task()
                            .await?;
                        (
                            result.session_id.clone(),
                            serde_json::to_string(&result)?,
                            result.config_options,
                            result.modes,
                        )
                    };
                let init_json = serde_json::to_string(&init)?;
                let configs = serde_json::to_string(&config_options)?;
                let modes_json = serde_json::to_string(&modes)?;
                if init_json.len() + session_json.len() + configs.len() > 512 * 1024 {
                    return Err(
                        Error::invalid_params().data("ACP startup metadata exceeds the size limit")
                    );
                }
                state.metadata(|meta| {
                    let caps = &init.agent_capabilities.prompt_capabilities;
                    meta.prompt_capabilities = Some(rpc::PromptCapabilities {
                        image: caps.image,
                        audio: caps.audio,
                        embedded_context: caps.embedded_context,
                    });
                    meta.initialize_result_json = init_json;
                    meta.new_session_result_json = session_json;
                    if modes.is_some() {
                        meta.session_modes_json = modes_json;
                    }
                    if config_options.is_some() {
                        meta.config_options_json = configs;
                    }
                });
                Ok((session_id, steering, can_close))
            };
            let (id, steering, can_close) = tokio::select! {
                outcome = tokio::time::timeout(STARTUP_TIMEOUT, setup) => match outcome {
                    Ok(outcome) => outcome?,
                    Err(_) => return Err(Error::internal_error().data("ACP startup timed out")),
                },
                _ = closing.wait_for(|stopping| *stopping) => return Ok(()),
                _ = shutdown.wait_for(|stopping| *stopping) => return Ok(()),
            };
            state.enable_tool_timing();
            state.identify(id.to_string());
            state.status(ConversationState::Idle, 0, steering, String::new());
            if ready.take().unwrap().send(Ok(())).is_err() {
                return Ok(());
            }
            let result = conversation_loop(
                &cx,
                &state,
                id.clone(),
                steering,
                &mut incoming,
                &mut closing,
                &mut shutdown,
            )
            .await;
            state.cancel_pending_input();
            if can_close {
                let _ = tokio::time::timeout(
                    Duration::from_secs(2),
                    cx.send_request(CloseSessionRequest::new(id)).block_task(),
                )
                .await;
            }
            result
        })
        .await;

    shared.cancel_pending_input();
    let failed = connection.err().map(|error| error.to_string()).or_else(|| {
        (!*closing.borrow() && !*shutdown.borrow() && ready.is_none() && !incoming.is_closed())
            .then(|| "ACP agent disconnected unexpectedly".to_owned())
    });
    if let Some(ready) = ready {
        let status = if let Some(error) = &failed {
            Status::failed_precondition(format!("Cannot initialize ACP agent: {error}"))
        } else {
            Status::unavailable("ACP agent closed during startup")
        };
        let _ = ready.send(Err(status));
    }
    match failed {
        Some(error) => shared.status(ConversationState::Failed, 0, false, error),
        None => shared.status(ConversationState::Stopped, 0, false, String::new()),
    }
}

async fn conversation_loop(
    cx: &ConnectionTo<Agent>,
    shared: &Shared,
    id: SessionId,
    steering: bool,
    incoming: &mut mpsc::Receiver<Command>,
    closing: &mut watch::Receiver<bool>,
    shutdown: &mut watch::Receiver<bool>,
) -> Result<(), Error> {
    let mut prompt: Option<Pending<PromptResponse>> = None;
    let mut prompt_started = None;
    let mut hint: Option<(Prompt, Pending<Value>)> = None;
    let mut queue: VecDeque<Prompt> = VecDeque::new();
    let mut cancel_deadline = None;
    let mut config_closing = closing.clone();
    let mut config_shutdown = shutdown.clone();
    let mut tool_progress = tokio::time::interval(Duration::from_secs(1));
    tool_progress.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);
    loop {
        if prompt.is_none()
            && hint.is_none()
            && let Some(submission) = queue.pop_front()
        {
            prompt_started = Some(Instant::now());
            prompt = Some(start_prompt(cx, shared, &id, submission));
            shared.status(
                ConversationState::Running,
                queue.len(),
                steering,
                String::new(),
            );
        }
        tokio::select! {
            biased;
            _ = async { let _ = closing.wait_for(|stopping| *stopping).await; } => break,
            _ = async { let _ = shutdown.wait_for(|stopping| *stopping).await; } => break,
            _ = async { tokio::time::sleep_until(cancel_deadline.unwrap()).await }, if cancel_deadline.is_some() => {
                return Err(Error::internal_error().data("ACP agent did not acknowledge Stop"));
            }
            result = async { prompt.as_mut().unwrap().await }, if prompt.is_some() => {
                let elapsed_ms = prompt_started.take().map(|start| start.elapsed().as_millis() as u64);
                prompt = None;
                if hint.is_none() {
                    cancel_deadline = None;
                }
                shared.cancel_pending_input();
                shared.clear_tool_timers();
                let completion = match result {
                    Ok(response) => {
                        let result = serde_json::to_string(&response)?;
                        if result.len() <= 256 * 1024 {
                            shared.metadata(|meta| meta.last_prompt_result_json = result);
                        }
                        rpc::TurnFinished {
                        stop_reason: serde_json::to_value(response.stop_reason)?.as_str().unwrap_or_default().to_owned(),
                        error: String::new(),
                        elapsed_ms,
                    }},
                    Err(error) => rpc::TurnFinished { stop_reason: String::new(), error: error.to_string(), elapsed_ms },
                };
                shared.record(Update::TurnFinished(completion));
                let phase = if cancel_deadline.is_some() {
                    ConversationState::Cancelling
                } else if hint.is_some() {
                    ConversationState::Running
                } else {
                    ConversationState::Idle
                };
                shared.status(phase, queue.len(), steering, String::new());
            }
            result = async { hint.as_mut().unwrap().1.as_mut().await }, if hint.is_some() => {
                let (submission, _) = hint.take().unwrap();
                let mut failure = String::new();
                match result {
                    Ok(value) if value["outcome"] == "injected" => {
                        shared.record(Update::Prompt(rpc::SubmittedPrompt {text: submission.text, steered: true, attachments: submission.attachments}));
                    }
                    Ok(value) if value["outcome"] == "promptRequired" && cancel_deadline.is_none() => {
                        queue.push_front(submission);
                    }
                    Ok(value) if value["outcome"] == "startedNewTurn" => {
                        return Err(Error::invalid_params().data("ACP agent started an untracked turn instead of steering"));
                    }
                    Ok(value) if value["outcome"] == "promptRequired" => {}
                    outcome => {
                        failure = match outcome {
                            Err(error) => error.to_string(),
                            Ok(_) => "ACP agent did not accept the hint".to_owned(),
                        };
                    }
                }
                if prompt.is_none() {
                    cancel_deadline = None;
                }
                let phase = if cancel_deadline.is_some() { ConversationState::Cancelling }
                    else if prompt.is_some() { ConversationState::Running } else { ConversationState::Idle };
                shared.status(phase, queue.len(), steering, failure);
            }
            _ = tool_progress.tick() => shared.publish_tool_progress(),
            command = incoming.recv() => match command {
                Some(Command::Prompt {prompt: submission, steer, done}) => {
                    let result = if cancel_deadline.is_some() {
                        Err(Status::failed_precondition("Wait for the current ACP turn to stop"))
                    } else if prompt.is_none() && hint.is_none() && queue.is_empty() {
                        prompt_started = Some(Instant::now());
            prompt = Some(start_prompt(cx, shared, &id, submission));
                        shared.status(ConversationState::Running, 0, steering, String::new());
                        Ok(())
                    } else if queue.len() >= MAX_QUEUED_PROMPTS {
                        Err(Status::resource_exhausted("Too many queued ACP prompts"))
                    } else if steering && steer && prompt.is_some() && hint.is_none() {
                        let request = UntypedMessage::new("_session/steering", json!({
                            "sessionId": id, "prompt": submission.blocks,
                            "_meta": { "steering": { "idleBehavior": "promptRequired" } },
                        }))?;
                        let response = cx.send_request(request).block_task();
                        hint = Some((submission, Box::pin(async move {
                            tokio::time::timeout(STEERING_TIMEOUT, response).await
                                .map_err(|_| Error::internal_error().data("ACP hint acknowledgment timed out"))?
                        })));
                        Ok(())
                    } else {
                        queue.push_back(submission);
                        shared.status(ConversationState::Running, queue.len(), steering, String::new());
                        Ok(())
                    };
                    let _ = done.send(result);
                }
                Some(Command::SetMode {id: mode_id, done}) => {
                    if prompt.is_some() || hint.is_some() || !queue.is_empty() {
                        let _ = done.send(Err(Status::failed_precondition("Wait for the agent to finish before changing modes")));
                        continue;
                    }
                    let request = cx.send_request(SetSessionModeRequest::new(id.clone(), mode_id.clone())).block_task();
                    let result = tokio::select! {
                        _ = config_closing.wait_for(|stopping| *stopping) => break,
                        _ = config_shutdown.wait_for(|stopping| *stopping) => break,
                        result = tokio::time::timeout(STEERING_TIMEOUT, request) => match result {
                            Ok(Ok(_)) => {
                                shared.current_mode(&mode_id);
                                Ok(())
                            }
                            Ok(Err(error)) => Err(Status::failed_precondition(error.to_string())),
                            Err(_) => Err(Status::deadline_exceeded("ACP mode change timed out")),
                        },
                    };
                    let _ = done.send(result);
                }
                Some(Command::SetConfig {id: config_id, value, done}) => {
                    if prompt.is_some() || hint.is_some() || !queue.is_empty() {
                        let _ = done.send(Err(Status::failed_precondition("Wait for the agent to finish before changing settings")));
                        continue;
                    }
                    let request = cx.send_request(SetSessionConfigOptionRequest::new(id.clone(), config_id, value)).block_task();
                    let result = tokio::select! {
                        _ = config_closing.wait_for(|stopping| *stopping) => break,
                        _ = config_shutdown.wait_for(|stopping| *stopping) => break,
                        result = tokio::time::timeout(STEERING_TIMEOUT, request) => match result {
                            Ok(Ok(response)) => {
                                let options = serde_json::to_string(&response.config_options)?;
                                if options.len() <= 256 * 1024 {
                                    shared.metadata(|meta| meta.config_options_json = options);
                                    Ok(())
                                } else {
                                    Err(Status::resource_exhausted("ACP config response exceeds the size limit"))
                                }
                            }
                            Ok(Err(error)) => Err(Status::failed_precondition(error.to_string())),
                            Err(_) => Err(Status::deadline_exceeded("ACP config change timed out")),
                        },
                    };
                    let _ = done.send(result);
                }
                Some(Command::Cancel {done}) => {
                    queue.clear();
                    if (prompt.is_some() || hint.is_some()) && cancel_deadline.is_none() {
                        cx.send_notification(CancelNotification::new(id.clone()))?;
                        shared.status(ConversationState::Cancelling, 0, steering, String::new());
                        shared.cancel_pending_input();
                        cancel_deadline = Some(tokio::time::Instant::now() + STOP_TIMEOUT);
                    }
                    let _ = done.send(Ok(()));
                }
                None => break,
            },
        }
    }
    if (prompt.is_some() || hint.is_some()) && cancel_deadline.is_none() {
        shared.status(ConversationState::Cancelling, 0, steering, String::new());
        let _ = cx.send_notification(CancelNotification::new(id));
    }
    shared.cancel_pending_input();
    Ok(())
}

fn start_prompt(
    cx: &ConnectionTo<Agent>,
    shared: &Shared,
    id: &SessionId,
    submission: Prompt,
) -> Pending<PromptResponse> {
    let request = PromptRequest::new(id.clone(), submission.blocks);
    shared.record(Update::Prompt(rpc::SubmittedPrompt {
        text: submission.text,
        steered: false,
        attachments: submission.attachments,
    }));
    Box::pin(cx.send_request(request).block_task())
}
