use std::{
    collections::{BTreeMap, VecDeque},
    path::PathBuf,
    sync::{Arc, Mutex},
    time::Instant,
};

use agent_client_protocol::v1::schema::{CreateElicitationResponse, ElicitationAction};
use serde_json::{Value, json};
use tokio::{
    sync::{OwnedSemaphorePermit, broadcast, mpsc, oneshot, watch},
    task::JoinHandle,
};
use tonic::Status;
use uuid::Uuid;

use super::{
    agents::AgentLaunch,
    protocol,
    rpc::{self, conversation_update::Update},
};

const MAX_HISTORY_BYTES: usize = 2 * 1024 * 1024;
const MAX_HISTORY_EVENTS: usize = 2048;
const MAX_EVENT_BYTES: usize = 1024 * 1024;
const MAX_ACTIVE_TOOL_TIMERS: usize = 256;
const MAX_PERMISSION_REQUESTS: usize = 16;

pub enum Command {
    Prompt {
        prompt: crate::prompt::Prompt,
        steer: bool,
        done: oneshot::Sender<Result<(), Status>>,
    },
    SetMode {
        id: String,
        done: oneshot::Sender<Result<(), Status>>,
    },
    SetConfig {
        id: String,
        value: agent_client_protocol::v1::schema::SessionConfigOptionValue,
        done: oneshot::Sender<Result<(), Status>>,
    },
    Cancel {
        done: oneshot::Sender<Result<(), Status>>,
    },
}

pub struct Session {
    pub shared: Arc<Shared>,
    pub commands: mpsc::Sender<Command>,
    stop: watch::Sender<bool>,
    task: tokio::sync::Mutex<Option<JoinHandle<()>>>,
}

impl Session {
    pub fn start(
        client_version: &'static str,
        agent_id: String,
        cwd: PathBuf,
        launch: AgentLaunch,
        shutdown: watch::Receiver<bool>,
        slot: OwnedSemaphorePermit,
    ) -> (Self, oneshot::Receiver<Result<(), Status>>) {
        let shared = Arc::new(Shared::new(agent_id, &cwd));
        Self::spawn(client_version, shared, cwd, launch, shutdown, slot, None)
    }

    pub fn spawn(
        client_version: &'static str,
        shared: Arc<Shared>,
        cwd: PathBuf,
        launch: AgentLaunch,
        shutdown: watch::Receiver<bool>,
        slot: OwnedSemaphorePermit,
        existing_id: Option<String>,
    ) -> (Self, oneshot::Receiver<Result<(), Status>>) {
        let (commands, incoming) = mpsc::channel(32);
        let (stop, closing) = watch::channel(false);
        let (ready, startup) = oneshot::channel();
        let task_shared = Arc::clone(&shared);
        let task = tokio::spawn(async move {
            let _slot = slot;
            protocol::run(
                client_version,
                task_shared,
                launch,
                cwd,
                existing_id,
                incoming,
                closing,
                shutdown,
                ready,
            )
            .await;
        });
        (
            Self {
                shared,
                commands,
                stop,
                task: tokio::sync::Mutex::new(Some(task)),
            },
            startup,
        )
    }

    pub fn request_close(&self) {
        self.stop.send_replace(true);
    }

    pub async fn join(&self) {
        if let Some(task) = self.task.lock().await.take() {
            let _ = task.await;
        }
    }
}

impl Drop for Session {
    fn drop(&mut self) {
        self.request_close();
    }
}

struct PendingElicitation {
    form: rpc::Elicitation,
    schema: Value,
    reply: oneshot::Sender<CreateElicitationResponse>,
}

struct State {
    conversation: rpc::Conversation,
    metadata: rpc::SessionMetadata,
    history: VecDeque<(usize, rpc::ConversationUpdate)>,
    history_bytes: usize,
    history_truncated: bool,
    tool_timing_enabled: bool,
    tool_starts: BTreeMap<String, Instant>,
    elicitations: BTreeMap<String, PendingElicitation>,
    permissions: BTreeMap<String, (rpc::Permission, oneshot::Sender<Option<String>>)>,
}

pub struct Shared {
    state: Mutex<State>,
    events: broadcast::Sender<rpc::ConversationUpdate>,
}

impl Shared {
    pub fn new(agent_id: String, cwd: &std::path::Path) -> Self {
        Self {
            state: Mutex::new(State {
                conversation: rpc::Conversation {
                    id: Uuid::new_v4().to_string(),
                    agent_id,
                    working_directory: cwd.to_string_lossy().into_owned(),
                    state: rpc::ConversationState::Idle.into(),
                    ..Default::default()
                },
                metadata: Default::default(),
                history: VecDeque::new(),
                history_bytes: 0,
                history_truncated: false,
                tool_timing_enabled: false,
                tool_starts: BTreeMap::new(),
                permissions: BTreeMap::new(),
                elicitations: BTreeMap::new(),
            }),
            events: broadcast::channel(128).0,
        }
    }

    pub fn identify(&self, id: String) {
        self.state.lock().unwrap().conversation.agent_session_id = Some(id);
    }

    pub fn clear_replay(&self) {
        let mut state = self.state.lock().unwrap();
        state.history.clear();
        state.history_bytes = 0;
        state.history_truncated = false;
        state.tool_starts.clear();
        state.metadata = Default::default();
        drop(state);
        self.publish(Update::ResetReplay(true));
    }

    pub fn view(self: &Arc<Self>) -> View {
        self.change_view_count(true);
        View(Arc::clone(self))
    }

    fn change_view_count(&self, attached: bool) {
        let mut state = self.state.lock().unwrap();
        if attached {
            state.conversation.attached_views += 1;
        } else {
            state.conversation.attached_views -= 1;
        }
        self.publish(Update::Conversation(state.conversation.clone()));
    }

    pub fn prompt_capabilities(&self) -> rpc::PromptCapabilities {
        self.state
            .lock()
            .unwrap()
            .metadata
            .prompt_capabilities
            .clone()
            .unwrap_or_default()
    }

    pub fn info(&self) -> rpc::Conversation {
        self.state.lock().unwrap().conversation.clone()
    }

    pub fn status(
        &self,
        phase: rpc::ConversationState,
        queued: usize,
        steering: bool,
        error: String,
    ) {
        let mut state = self.state.lock().unwrap();
        let info = &mut state.conversation;
        info.state = phase.into();
        info.queued_prompts = queued as u32;
        info.steering = steering;
        info.error = error;
        self.publish(Update::Conversation(info.clone()));
    }

    pub fn subscribe(
        &self,
    ) -> (
        Vec<rpc::ConversationUpdate>,
        broadcast::Receiver<rpc::ConversationUpdate>,
    ) {
        let state = self.state.lock().unwrap();
        let mut replay = Vec::with_capacity(state.history.len() + 1);
        replay.push(wrap(Update::Snapshot(rpc::ConversationSnapshot {
            conversation: Some(state.conversation.clone()),
            permissions: state
                .permissions
                .values()
                .map(|(permission, _)| permission.clone())
                .collect(),
            history_truncated: state.history_truncated,
            metadata: Some(state.metadata.clone()),
            elicitations: state
                .elicitations
                .values()
                .map(|pending| pending.form.clone())
                .collect(),
        })));
        replay.extend(state.history.iter().map(|(_, event)| event.clone()));
        (replay, self.events.subscribe())
    }

    pub fn current_mode(&self, id: &str) {
        self.metadata(|metadata| {
            if let Ok(mut modes) = serde_json::from_str::<Value>(&metadata.session_modes_json)
                && modes.is_object()
            {
                modes["currentModeId"] = json!(id);
                metadata.session_modes_json = modes.to_string();
            }
        });
    }

    pub fn metadata(&self, apply: impl FnOnce(&mut rpc::SessionMetadata)) {
        let mut state = self.state.lock().unwrap();
        apply(&mut state.metadata);
        self.publish(Update::Metadata(state.metadata.clone()));
    }

    pub fn enable_tool_timing(&self) {
        self.state.lock().unwrap().tool_timing_enabled = true;
    }

    pub fn record_agent_update(&self, mut update: Value) {
        let now = Instant::now();
        let mut state = self.state.lock().unwrap();
        if state.tool_timing_enabled {
            add_tool_timing(&mut state.tool_starts, &mut update, now);
        }
        self.record_locked(&mut state, Update::AgentUpdateJson(update.to_string()));
    }

    pub fn publish_tool_progress(&self) {
        let now = Instant::now();
        let state = self.state.lock().unwrap();
        for (id, started) in &state.tool_starts {
            self.publish(Update::AgentUpdateJson(
                json!({
                    "sessionUpdate": "tool_call_update",
                    "toolCallId": id,
                    "sexyTerminalElapsedMs": elapsed_millis(*started, now),
                })
                .to_string(),
            ));
        }
    }

    pub fn clear_tool_timers(&self) {
        self.state.lock().unwrap().tool_starts.clear();
    }

    pub fn record(&self, update: Update) {
        self.record_locked(&mut self.state.lock().unwrap(), update);
    }

    fn record_locked(&self, state: &mut State, update: Update) {
        use prost::Message;
        let event = wrap(update);
        let size = event.encoded_len();
        if size > MAX_EVENT_BYTES {
            state.history_truncated = true;
            return;
        }
        while state.history.len() >= MAX_HISTORY_EVENTS
            || state.history_bytes + size > MAX_HISTORY_BYTES
        {
            let (evicted, _) = state.history.pop_front().unwrap();
            state.history_bytes -= evicted;
            state.history_truncated = true;
        }
        state.history_bytes += size;
        state.history.push_back((size, event.clone()));
        let _ = self.events.send(event);
    }

    pub fn request_permission(
        &self,
        permission: rpc::Permission,
    ) -> Option<oneshot::Receiver<Option<String>>> {
        use prost::Message;
        let mut state = self.state.lock().unwrap();
        if state.permissions.len() >= MAX_PERMISSION_REQUESTS
            || state.conversation.state == i32::from(rpc::ConversationState::Cancelling)
            || permission.encoded_len() > MAX_EVENT_BYTES
        {
            return None;
        }
        let (reply, decision) = oneshot::channel();
        state
            .permissions
            .insert(permission.id.clone(), (permission.clone(), reply));
        self.publish(Update::Permission(permission));
        Some(decision)
    }

    pub fn answer_permission(&self, id: &str, choice: Option<String>) -> Result<(), Status> {
        let mut state = self.state.lock().unwrap();
        let (permission, _) = state
            .permissions
            .get(id)
            .ok_or_else(|| Status::not_found("No pending ACP permission with that ID"))?;
        if let Some(choice) = &choice
            && !permission.options.iter().any(|option| option.id == *choice)
        {
            return Err(Status::invalid_argument(
                "Choose one of the advertised permission options",
            ));
        }
        let (_, reply) = state.permissions.remove(id).unwrap();
        let result = reply.send(choice);
        self.publish(Update::PermissionResolved(id.to_owned()));
        result.map_err(|_| Status::failed_precondition("ACP permission request already ended"))
    }

    pub fn request_elicitation(
        &self,
        message: String,
        schema: Value,
    ) -> Option<oneshot::Receiver<CreateElicitationResponse>> {
        use prost::Message;
        let form = rpc::Elicitation {
            id: Uuid::new_v4().to_string(),
            message,
            schema_json: schema.to_string(),
        };
        let mut state = self.state.lock().unwrap();
        if state.elicitations.len() >= MAX_PERMISSION_REQUESTS
            || state.conversation.state() == rpc::ConversationState::Cancelling
            || form.encoded_len() > 64 * 1024
        {
            return None;
        }
        let (reply, answer) = oneshot::channel();
        state.elicitations.insert(
            form.id.clone(),
            PendingElicitation {
                form: form.clone(),
                schema,
                reply,
            },
        );
        self.publish(Update::Elicitation(form));
        Some(answer)
    }

    pub fn answer_elicitation(&self, id: &str, content: Option<Value>) -> Result<(), Status> {
        let mut state = self.state.lock().unwrap();
        let pending = state
            .elicitations
            .get(id)
            .ok_or_else(|| Status::not_found("This question has already been resolved"))?;
        let response = if let Some(content) = content {
            let fields = content
                .as_object()
                .ok_or_else(|| Status::invalid_argument("Expected form answers"))?;
            if pending.schema["required"]
                .as_array()
                .into_iter()
                .flatten()
                .any(|key| key.as_str().is_some_and(|key| !fields.contains_key(key)))
                || fields.iter().any(|(key, value)| {
                    let field = &pending.schema["properties"][key];
                    !valid_form_value(field, value)
                })
            {
                return Err(Status::invalid_argument(
                    "Answer the required fields using the advertised options",
                ));
            }
            serde_json::from_value(json!({"action": "accept", "content": content}))
                .map_err(|_| Status::invalid_argument("Invalid form answers"))?
        } else {
            CreateElicitationResponse::new(ElicitationAction::Decline)
        };
        let pending = state.elicitations.remove(id).unwrap();
        let result = pending.reply.send(response);
        self.publish(Update::ElicitationResolved(id.to_owned()));
        result.map_err(|_| Status::failed_precondition("This question has already ended"))
    }

    pub fn cancel_pending_input(&self) {
        let mut state = self.state.lock().unwrap();
        for (id, pending) in std::mem::take(&mut state.elicitations) {
            let _ = pending
                .reply
                .send(CreateElicitationResponse::new(ElicitationAction::Cancel));
            self.publish(Update::ElicitationResolved(id));
        }
        for (id, (_, reply)) in std::mem::take(&mut state.permissions) {
            let _ = reply.send(None);
            self.publish(Update::PermissionResolved(id));
        }
    }

    fn publish(&self, update: Update) {
        let _ = self.events.send(wrap(update));
    }
}

fn valid_form_value(field: &Value, value: &Value) -> bool {
    let typed = match field["type"].as_str() {
        Some("string") => value.is_string(),
        Some("boolean") => value.is_boolean(),
        Some("integer") => value.is_i64() || value.is_u64(),
        Some("number") => value.is_number(),
        Some("array") => value.as_array().is_some_and(|items| {
            items
                .iter()
                .all(|item| item.is_string() && is_form_choice(&field["items"], item))
                && field["minItems"]
                    .as_u64()
                    .is_none_or(|min| items.len() as u64 >= min)
                && field["maxItems"]
                    .as_u64()
                    .is_none_or(|max| items.len() as u64 <= max)
        }),
        _ => false,
    };
    typed && is_form_choice(field, value)
}

fn is_form_choice(field: &Value, value: &Value) -> bool {
    if let Some(choices) = field["enum"].as_array() {
        return choices.contains(value);
    }
    field["oneOf"]
        .as_array()
        .or_else(|| field["anyOf"].as_array())
        .is_none_or(|choices| {
            choices
                .iter()
                .any(|choice| choice.get("const") == Some(value))
        })
}

fn elapsed_millis(started: Instant, now: Instant) -> u64 {
    now.saturating_duration_since(started).as_millis() as u64
}

fn add_tool_timing(starts: &mut BTreeMap<String, Instant>, update: &mut Value, now: Instant) {
    if !matches!(
        update["sessionUpdate"].as_str(),
        Some("tool_call" | "tool_call_update")
    ) {
        return;
    }
    let Some(id) = update["toolCallId"].as_str() else {
        return;
    };
    let started = match update["status"].as_str() {
        Some("in_progress") if starts.len() < MAX_ACTIVE_TOOL_TIMERS => {
            Some(*starts.entry(id.to_owned()).or_insert(now))
        }
        Some("completed" | "failed") => starts.remove(id),
        _ => starts.get(id).copied(),
    };
    if let Some(started) = started {
        update["sexyTerminalElapsedMs"] = json!(elapsed_millis(started, now));
    }
}

fn wrap(update: Update) -> rpc::ConversationUpdate {
    rpc::ConversationUpdate {
        update: Some(update),
    }
}

pub struct View(Arc<Shared>);

impl Drop for View {
    fn drop(&mut self) {
        self.0.change_view_count(false);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn measures_first_running_update_to_completion() {
        let mut starts = BTreeMap::new();
        let now = Instant::now();
        let mut update =
            json!({"sessionUpdate": "tool_call", "toolCallId": "a", "status": "pending"});
        add_tool_timing(&mut starts, &mut update, now);
        assert!(update.get("sexyTerminalElapsedMs").is_none());
        update["status"] = json!("in_progress");
        add_tool_timing(&mut starts, &mut update, now);
        assert_eq!(update["sexyTerminalElapsedMs"], 0);
        add_tool_timing(
            &mut starts,
            &mut update,
            now + std::time::Duration::from_millis(100),
        );
        assert_eq!(update["sexyTerminalElapsedMs"], 100);

        let mut finished =
            json!({"sessionUpdate": "tool_call_update", "toolCallId": "a", "status": "completed"});
        add_tool_timing(
            &mut starts,
            &mut finished,
            now + std::time::Duration::from_millis(250),
        );
        assert_eq!(finished["sexyTerminalElapsedMs"], 250);
        assert!(starts.is_empty());

        let mut replay =
            json!({"sessionUpdate": "tool_call", "toolCallId": "b", "status": "completed"});
        add_tool_timing(&mut starts, &mut replay, now);
        assert!(replay.get("sexyTerminalElapsedMs").is_none());
    }
}
