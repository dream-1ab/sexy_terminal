use std::{
    collections::BTreeMap,
    path::{Path, PathBuf},
    sync::Arc,
    time::Duration,
};

use tokio::sync::{Mutex, watch};
use tokio_stream::wrappers::TcpListenerStream;
use tonic::{Status, Streaming};

use super::{
    AcpService, AgentSessionProfile, WorkspaceAgentStore,
    agents::{AgentAvailability, AgentDescriptor, AgentLaunch, IAgent},
    rpc::{
        self, agent_conversations_client::AgentConversationsClient, conversation_update::Update,
        create_conversation_request::Location,
    },
};

struct MemoryWorkspaces(Mutex<BTreeMap<String, Vec<AgentSessionProfile>>>);

#[tonic::async_trait]
impl WorkspaceAgentStore for MemoryWorkspaces {
    async fn agent_profiles(&self, workspace: &str) -> Result<Vec<AgentSessionProfile>, Status> {
        self.0
            .lock()
            .await
            .get(workspace)
            .cloned()
            .ok_or_else(|| Status::not_found("Unknown workspace"))
    }

    async fn set_agent(&self, workspace: &str, profile: AgentSessionProfile) -> Result<(), Status> {
        let mut workspaces = self.0.lock().await;
        let tabs = workspaces
            .get_mut(workspace)
            .ok_or_else(|| Status::not_found("Unknown workspace"))?;
        if let Some(existing) = tabs.iter_mut().find(|tab| tab.id == profile.id) {
            *existing = profile;
        } else {
            tabs.push(profile);
        }
        Ok(())
    }

    async fn remove_agent(&self, id: &str) -> Result<(), Status> {
        let mut workspaces = self.0.lock().await;
        for agents in workspaces.values_mut() {
            if let Some(index) = agents.iter().position(|agent| agent.id == id) {
                agents.remove(index);
                return Ok(());
            }
        }
        Err(Status::not_found("Unknown workspace agent"))
    }
}

const TEST_AGENT: &str = r#"
reply() {
    id=$(printf '%s\n' "$line" | sed -nE 's/.*"id"[[:space:]]*:[[:space:]]*("[^"]*"|[0-9]+).*/\1/p')
    printf '{"jsonrpc":"2.0","id":%s,"result":%s}\n' "$id" "$1"
}
read -r line
initialize=$line
reply '{"protocolVersion":1,"agentCapabilities":{"promptCapabilities":{"image":true},"sessionCapabilities":{"close":{},"list":{},"resume":{}}}}'
read -r line || exit 0
case "$line" in
  *'"session/fork"'*)
    case "$line" in *'"sessionId":"saved-fixture"'*) ;; *) exit 6 ;; esac
    reply '{"sessionId":"forked-fixture"}'
    exit 0
    ;;
  *'"session/list"'*) reply '{"sessions":[{"sessionId":"saved-fixture","cwd":"/tmp","title":"Saved fixture"}]}' ; exit 0 ;;
  *'"session/resume"'*) reply '{}' ;;
  *) reply '{"sessionId":"synthetic-'"$$"'","modes":{"currentModeId":"build","availableModes":[{"id":"build","name":"Build"},{"id":"plan","name":"Plan"}]},"configOptions":[{"id":"mode","name":"Mode","type":"select","category":"mode","currentValue":"default","options":[{"value":"default","name":"Default"},{"value":"plan","name":"Plan"}]}]}' ;;
esac
while read -r line; do
    case "$line" in
    *'"session/close"'*)
        reply '{}'
        exit 0
        ;;
    *'"session/set_mode"'*)
        case "$line" in *'"modeId":"plan"'*) ;; *) exit 7 ;; esac
        reply '{}'
        ;;
    *'"session/set_config_option"'*)
        reply '{"configOptions":[{"id":"mode","name":"Mode","type":"select","category":"mode","currentValue":"plan","options":[{"value":"default","name":"Default"},{"value":"plan","name":"Plan"}]}]}'
        printf '%s\n' '{"jsonrpc":"2.0","method":"session/update","params":{"sessionId":"synthetic-session","update":{"sessionUpdate":"usage_update","used":500,"size":10000}}}'
        ;;
    *'"session/prompt"'*)
        prompt=$line
        case "$line" in
          *'"text":"Ask a question"'*)
            case "$initialize" in *'"elicitation":{"form":{}}'*) ;; *) exit 8 ;; esac
            printf '%s\n' '{"jsonrpc":"2.0","id":"question","method":"elicitation/create","params":{"mode":"form","sessionId":"synthetic-'$$'","message":"Install scope","requestedSchema":{"type":"object","properties":{"scope":{"type":"string","oneOf":[{"const":"cli","title":"CLI only"},{"const":"all","title":"CLI and configuration"}]}},"required":["scope"]}}}'
            read -r line
            case "$line" in *'"action":"accept"'*'"scope":"cli"'*) ;; *) exit 9 ;; esac
            line=$prompt
            printf '%s\n' '{"jsonrpc":"2.0","method":"session/update","params":{"sessionId":"synthetic-session","update":{"sessionUpdate":"agent_message_chunk","content":{"type":"text","text":"done"}}}}'
            reply '{"stopReason":"end_turn"}'
            continue
            ;;
        esac
        case "$line" in
          *'"text":"Test prompt"'*'"type":"image"'*|*'"type":"image"'*'"text":"Test prompt"'*) ;;
          *) exit 5 ;;
        esac
        printf '%s\n' '{"jsonrpc":"2.0","id":"permission","method":"session/request_permission","params":{"sessionId":"synthetic-session","toolCall":{"toolCallId":"read-1","title":"Mock read","locations":[{"path":"fixture.txt","line":4}]},"options":[{"optionId":"deny-id","name":"Reject once","kind":"reject_once"}]}}'
        reason=end_turn
        read -r line
        case "$line" in
          *'"session/cancel"'*) reason=cancelled; read -r line ;;
        esac
        if [ "$reason" = cancelled ]; then
            case "$line" in *'"cancelled"'*) ;; *) exit 2 ;; esac
        else
            case "$line" in *'"deny-id"'*) ;; *) exit 3 ;; esac
        fi
        printf '%s\n' '{"jsonrpc":"2.0","method":"session/update","params":{"sessionId":"synthetic-session","update":{"sessionUpdate":"agent_message_chunk","content":{"type":"text","text":"done"}}}}'
        line=$prompt
        reply "{\"stopReason\":\"$reason\"}"
        ;;
    *) exit 4 ;;
    esac
done
"#;

struct FixtureAgent {
    descriptor: AgentDescriptor,
    available: bool,
}

impl FixtureAgent {
    fn new(id: &str, available: bool) -> Self {
        let descriptor = serde_json::from_value(serde_json::json!({
            "id": id, "name": id, "platforms": [], "program": "fixture", "args": [],
            "install_instructions": ["Install the fixture manually."], "setup_url": "https://example.com/",
        })).unwrap();
        Self {
            descriptor,
            available,
        }
    }
}

impl IAgent for FixtureAgent {
    fn descriptor(&self) -> &AgentDescriptor {
        &self.descriptor
    }

    fn resolve_launch(&self, _: &crate::agents::AgentEnvironment) -> AgentAvailability {
        if !self.available {
            return AgentAvailability::Missing;
        }
        AgentAvailability::Ready(AgentLaunch {
            executable: PathBuf::from("/bin/sh"),
            environment: BTreeMap::new(),
            args: vec![
                "-c".into(),
                if self.descriptor.id == "fixture" {
                    TEST_AGENT.replace(r#""resume":{}"#, r#""resume":{},"fork":{}"#)
                } else {
                    TEST_AGENT.into()
                },
            ],
        })
    }
}

fn create(agent: &str, cwd: &Path) -> rpc::CreateConversationRequest {
    rpc::CreateConversationRequest {
        agent_id: agent.to_owned(),
        location: Some(Location::AbsolutePath(cwd.to_string_lossy().into_owned())),
    }
}

fn reference(conversation: &rpc::Conversation) -> rpc::ConversationRef {
    rpc::ConversationRef {
        conversation_id: conversation.id.clone(),
    }
}

async fn next(stream: &mut Streaming<rpc::ConversationUpdate>) -> Update {
    stream.message().await.unwrap().unwrap().update.unwrap()
}

async fn permission(stream: &mut Streaming<rpc::ConversationUpdate>) -> rpc::Permission {
    loop {
        if let Update::Permission(permission) = next(stream).await {
            return permission;
        }
    }
}

async fn finished(stream: &mut Streaming<rpc::ConversationUpdate>) -> rpc::TurnFinished {
    let mut received_output = false;
    loop {
        match next(stream).await {
            Update::AgentUpdateJson(value) => {
                let update: serde_json::Value = serde_json::from_str(&value).unwrap();
                assert_eq!(update["content"]["text"], "done");
                received_output = true;
            }
            Update::TurnFinished(turn) => {
                assert!(received_output);
                return turn;
            }
            _ => {}
        }
    }
}

#[tokio::test]
async fn independent_conversations_stream_permissions_cancel_and_close_over_grpc() {
    tokio::time::timeout(Duration::from_secs(12), async {
        let (stop, signal) = watch::channel(false);
        let workspaces = Arc::new(MemoryWorkspaces(Mutex::new(BTreeMap::from([(
            "test".into(),
            Vec::new(),
        )]))));
        let mut service = AcpService::new(signal.clone(), workspaces.clone(), "test").unwrap();
        service.agents = Arc::new(vec![
            Box::new(FixtureAgent::new("fixture", true)),
            Box::new(FixtureAgent::new("missing", false)),
            Box::new(FixtureAgent::new("no-fork", true)),
        ]);
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        let mut shutdown = signal.clone();
        let server = tokio::spawn(
            tonic::transport::Server::builder()
                .add_service(service.grpc())
                .serve_with_incoming_shutdown(TcpListenerStream::new(listener), async move {
                    let _ = shutdown.wait_for(|stopped| *stopped).await;
                }),
        );
        let mut client = AgentConversationsClient::connect(format!("http://{address}"))
            .await
            .unwrap();
        let agents = client
            .list_agents(rpc::ListAgentsRequest {})
            .await
            .unwrap()
            .into_inner()
            .agents;
        assert_eq!(agents[0].availability(), rpc::Availability::Ready);
        assert_eq!(agents[1].availability(), rpc::Availability::Missing);
        assert_eq!(
            agents[1].install_instructions,
            ["Install the fixture manually."]
        );
        let one_dir = tempfile::tempdir().unwrap();
        let two_dir = tempfile::tempdir().unwrap();
        assert_eq!(
            client
                .create_conversation(create("missing", one_dir.path()))
                .await
                .unwrap_err()
                .code(),
            tonic::Code::FailedPrecondition
        );
        assert_eq!(
            client
                .create_conversation(create("fixture", Path::new("relative")))
                .await
                .unwrap_err()
                .code(),
            tonic::Code::InvalidArgument
        );
        let first = client
            .create_conversation(create("fixture", one_dir.path()))
            .await
            .unwrap()
            .into_inner();
        let saved = client
            .set_workspace_agent(rpc::SetWorkspaceAgentRequest {
                workspace: "test".into(),
                agent_id: first.agent_id.clone(),
                session_id: first.agent_session_id.clone().unwrap(),
                id: None,
            })
            .await
            .unwrap()
            .into_inner();
        let saved_ref = rpc::WorkspaceAgentRef {
            id: saved.id.clone(),
        };
        let second = client
            .create_conversation(create("fixture", two_dir.path()))
            .await
            .unwrap()
            .into_inner();
        assert_ne!(first.id, second.id);
        assert_ne!(first.working_directory, second.working_directory);

        let mut one = client
            .watch_conversation(reference(&first))
            .await
            .unwrap()
            .into_inner();
        let mut two = client
            .watch_conversation(reference(&second))
            .await
            .unwrap()
            .into_inner();
        let Update::Snapshot(initial) = next(&mut one).await else {
            panic!("expected initial metadata snapshot");
        };
        let metadata = initial.metadata.unwrap();
        assert!(metadata.config_options_json.contains("default"));
        assert!(metadata.session_modes_json.contains("build"));
        client
            .set_session_mode(rpc::SetSessionModeRequest {
                conversation_id: first.id.clone(),
                mode_id: "plan".into(),
            })
            .await
            .unwrap();
        let Update::Metadata(mode_metadata) = next(&mut one).await else {
            panic!("expected mode metadata update");
        };
        let mode: serde_json::Value =
            serde_json::from_str(&mode_metadata.session_modes_json).unwrap();
        assert_eq!(mode["currentModeId"], "plan");
        assert!(metadata.prompt_capabilities.unwrap().image);
        assert!(
            metadata
                .initialize_result_json
                .contains("agentCapabilities")
        );
        client
            .set_session_config_option(rpc::SetSessionConfigOptionRequest {
                conversation_id: first.id.clone(),
                config_id: "mode".into(),
                value: Some(rpc::set_session_config_option_request::Value::SelectValue(
                    "plan".into(),
                )),
            })
            .await
            .unwrap();
        assert!(matches!(next(&mut two).await, Update::Snapshot(_)));
        for conversation in [&first, &second] {
            client
                .send_prompt(rpc::SendPromptRequest {
                    conversation_id: conversation.id.clone(),
                    text: "Test prompt".into(),
                    steer: false,
                    content: vec![rpc::PromptContent {
                        block: Some(rpc::prompt_content::Block::Image(rpc::PromptMedia {
                            data: vec![1, 2, 3],
                            mime_type: "image/png".into(),
                            name: "fixture.png".into(),
                        })),
                    }],
                })
                .await
                .unwrap();
        }
        let first_request = permission(&mut one).await;
        assert_eq!(first_request.tool_call_id, "read-1");
        assert_eq!(first_request.title.as_deref(), Some("Mock read"));
        assert_eq!(first_request.locations[0].path, "fixture.txt");
        assert_eq!(first_request.locations[0].line, Some(4));
        drop(one);
        let mut reconnected = AgentConversationsClient::connect(format!("http://{address}"))
            .await
            .unwrap();
        async {
            let mut profiles = workspaces.0.lock().await;
            let entries = profiles.remove("test").unwrap();
            profiles.insert("renamed".into(), entries);
        }
        .await;
        let agents = reconnected
            .list_workspace_agents(rpc::ListWorkspaceAgentsRequest {
                workspace: "renamed".into(),
            })
            .await
            .unwrap()
            .into_inner()
            .agents;
        assert_eq!(agents[0].id, saved_ref.id);
        assert_eq!(agents[0].session_id, saved.session_id);
        let reopened = reconnected
            .attach_agent_session(rpc::AgentSessionRef {
                agent_id: saved.agent_id.clone(),
                session_id: saved.session_id.clone(),
                working_directory: first.working_directory.clone(),
            })
            .await
            .unwrap()
            .into_inner();
        assert_eq!(reopened.id, first.id);
        let mut one = reconnected
            .watch_conversation(reference(&reopened))
            .await
            .unwrap()
            .into_inner();
        let Update::Snapshot(snapshot) = next(&mut one).await else {
            panic!("expected transcript snapshot after reconnect");
        };
        assert_eq!(snapshot.permissions[0].id, first_request.id);
        let metadata = snapshot.metadata.unwrap();
        let config: serde_json::Value =
            serde_json::from_str(&metadata.config_options_json).unwrap();
        assert_eq!(config[0]["currentValue"], "plan");
        let usage: serde_json::Value = serde_json::from_str(&metadata.usage_json).unwrap();
        assert_eq!(usage["used"], 500);
        while !matches!(next(&mut one).await, Update::Prompt(_)) {}
        let second_request = permission(&mut two).await;
        assert_ne!(first_request.id, second_request.id);
        let answer = |option_id: &str| rpc::AnswerPermissionRequest {
            conversation_id: second.id.clone(),
            permission_id: second_request.id.clone(),
            answer: Some(rpc::answer_permission_request::Answer::OptionId(
                option_id.into(),
            )),
        };
        assert_eq!(
            client
                .answer_permission(answer("unknown"))
                .await
                .unwrap_err()
                .code(),
            tonic::Code::InvalidArgument
        );
        client.answer_permission(answer("deny-id")).await.unwrap();
        assert_eq!(finished(&mut two).await.stop_reason, "end_turn");
        client.cancel_turn(reference(&first)).await.unwrap();
        assert_eq!(finished(&mut one).await.stop_reason, "cancelled");

        client
            .send_prompt(rpc::SendPromptRequest {
                conversation_id: first.id.clone(),
                text: "Ask a question".into(),
                ..Default::default()
            })
            .await
            .unwrap();
        let question = loop {
            if let Update::Elicitation(question) = next(&mut one).await {
                break question;
            }
        };
        let mut another_view = reconnected
            .watch_conversation(reference(&first))
            .await
            .unwrap()
            .into_inner();
        let Update::Snapshot(snapshot) = next(&mut another_view).await else {
            panic!("expected initial question snapshot");
        };
        assert_eq!(snapshot.elicitations, vec![question.clone()]);
        let answer = |content: &str| rpc::AnswerElicitationRequest {
            conversation_id: first.id.clone(),
            elicitation_id: question.id.clone(),
            answer: Some(rpc::answer_elicitation_request::Answer::ContentJson(
                content.into(),
            )),
        };
        assert_eq!(
            client
                .answer_elicitation(answer(r#"{"scope":"invalid"}"#))
                .await
                .unwrap_err()
                .code(),
            tonic::Code::InvalidArgument
        );
        reconnected
            .answer_elicitation(answer(r#"{"scope":"cli"}"#))
            .await
            .unwrap();
        assert_eq!(
            client
                .answer_elicitation(answer(r#"{"scope":"all"}"#))
                .await
                .unwrap_err()
                .code(),
            tonic::Code::NotFound
        );
        for stream in [&mut one, &mut another_view] {
            loop {
                if let Update::ElicitationResolved(id) = next(stream).await {
                    assert_eq!(id, question.id);
                    break;
                }
            }
        }
        assert_eq!(finished(&mut one).await.stop_reason, "end_turn");
        drop(another_view);

        let mut replay = client
            .watch_conversation(reference(&second))
            .await
            .unwrap()
            .into_inner();
        let Update::Snapshot(snapshot) = next(&mut replay).await else {
            panic!("expected transcript snapshot");
        };
        assert!(snapshot.permissions.is_empty());
        assert!(matches!(next(&mut replay).await, Update::Prompt(_)));
        drop(replay);
        let switched = client
            .set_workspace_agent(rpc::SetWorkspaceAgentRequest {
                workspace: "renamed".into(),
                id: Some(saved_ref.id.clone()),
                agent_id: second.agent_id.clone(),
                session_id: second.agent_session_id.clone().unwrap(),
            })
            .await
            .unwrap()
            .into_inner();
        assert_eq!(switched.id, saved_ref.id);
        assert_ne!(switched.session_id, saved.session_id);
        client
            .remove_workspace_agent(saved_ref.clone())
            .await
            .unwrap();
        let agents = client
            .list_workspace_agents(rpc::ListWorkspaceAgentsRequest {
                workspace: "renamed".into(),
            })
            .await
            .unwrap()
            .into_inner()
            .agents;
        assert!(agents.is_empty());
        let remaining = client
            .list_conversations(rpc::ListConversationsRequest {})
            .await
            .unwrap()
            .into_inner()
            .conversations;
        assert!(remaining.iter().any(|session| session.id == first.id));
        assert!(remaining.iter().any(|session| session.id == second.id));
        let list = client
            .list_agent_sessions(rpc::ListAgentSessionsRequest {
                agent_id: "fixture".into(),
                ..Default::default()
            })
            .await
            .unwrap()
            .into_inner();
        assert_eq!(list.sessions[0].title.as_deref(), Some("Saved fixture"));
        let saved_session = list.sessions[0].session.clone().unwrap();
        let fork = client
            .fork_agent_session(saved_session.clone())
            .await
            .unwrap()
            .into_inner();
        use rpc::fork_agent_session_response::Outcome;
        let Some(Outcome::Session(forked)) = fork.outcome else {
            panic!("expected an agent-owned fork");
        };
        assert_eq!(forked.session_id, "forked-fixture");
        assert_eq!(forked.agent_id, saved_session.agent_id);
        assert_eq!(forked.working_directory, saved_session.working_directory);
        let stopped_fork = client
            .attach_agent_session(forked)
            .await
            .unwrap()
            .into_inner();
        assert_eq!(stopped_fork.state(), rpc::ConversationState::Stopped);

        let unsupported = client
            .fork_agent_session(rpc::AgentSessionRef {
                agent_id: "no-fork".into(),
                ..saved_session.clone()
            })
            .await
            .unwrap()
            .into_inner();
        assert!(matches!(
            unsupported.outcome,
            Some(Outcome::UnsupportedReason(_))
        ));
        let attached = client
            .attach_agent_session(saved_session.clone())
            .await
            .unwrap()
            .into_inner();
        assert_eq!(attached.state(), rpc::ConversationState::Stopped);
        let mut left = client
            .watch_conversation(reference(&attached))
            .await
            .unwrap()
            .into_inner();
        let mut right = reconnected
            .watch_conversation(reference(&attached))
            .await
            .unwrap()
            .into_inner();
        let (started, duplicate) = tokio::join!(
            client.start_agent_session(saved_session.clone()),
            reconnected.start_agent_session(saved_session.clone()),
        );
        let started = started.unwrap().into_inner();
        assert_eq!(duplicate.unwrap().into_inner().id, started.id);
        assert_eq!(attached.id, started.id);
        assert_eq!(started.attached_views, 2);
        client
            .send_prompt(rpc::SendPromptRequest {
                conversation_id: started.id.clone(),
                text: "Test prompt".into(),
                content: vec![rpc::PromptContent {
                    block: Some(rpc::prompt_content::Block::Image(rpc::PromptMedia {
                        mime_type: "image/png".into(),
                        data: vec![1],
                        name: "shared.png".into(),
                    })),
                }],
                steer: false,
            })
            .await
            .unwrap();
        let (left_permission, right_permission) =
            tokio::join!(permission(&mut left), permission(&mut right));
        assert_eq!(left_permission.id, right_permission.id);
        let answer = rpc::AnswerPermissionRequest {
            conversation_id: started.id.clone(),
            permission_id: left_permission.id.clone(),
            answer: Some(rpc::answer_permission_request::Answer::OptionId(
                "deny-id".into(),
            )),
        };
        let (a, b) = tokio::join!(
            client.answer_permission(answer.clone()),
            reconnected.answer_permission(answer),
        );
        assert_eq!(usize::from(a.is_ok()) + usize::from(b.is_ok()), 1);
        for stream in [&mut left, &mut right] {
            loop {
                if let Update::PermissionResolved(id) = next(stream).await {
                    assert_eq!(id, left_permission.id);
                    break;
                }
            }
        }
        client
            .stop_agent_session(saved_session.clone())
            .await
            .unwrap();
        for stream in [&mut left, &mut right] {
            loop {
                if let Update::Conversation(info) = next(stream).await
                    && info.state() == rpc::ConversationState::Stopped
                {
                    break;
                }
            }
        }
        assert_eq!(
            client
                .start_agent_session(saved_session)
                .await
                .unwrap()
                .into_inner()
                .id,
            started.id
        );
        drop(left);
        drop(right);
        drop(one);
        drop(two);
        drop(client);
        stop.send_replace(true);
        server.await.unwrap().unwrap();
        service.shutdown().await;
    })
    .await
    .expect("ACP gRPC integration test timed out");
}
