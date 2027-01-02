use std::path::PathBuf;

use serde::{Deserialize, Serialize};
use tonic::Status;

#[tonic::async_trait]
pub trait WorkspaceAgentStore: Send + Sync {
    async fn agent_profiles(&self, workspace: &str) -> Result<Vec<AgentSessionProfile>, Status>;
    async fn set_agent(&self, workspace: &str, profile: AgentSessionProfile) -> Result<(), Status>;
    async fn remove_agent(&self, id: &str) -> Result<(), Status>;
}

#[derive(Clone, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct AgentSessionProfile {
    kind: AgentKind,
    pub id: String,
    pub agent_id: String,
    pub session_id: String,
}

#[derive(Clone, Deserialize, Serialize)]
#[serde(rename_all = "snake_case")]
enum AgentKind {
    Agent,
}

#[derive(Clone, Deserialize, Serialize)]
#[serde(tag = "kind", content = "path", rename_all = "snake_case")]
pub enum AgentLocation {
    AbsolutePath(PathBuf),
    Home,
}

impl AgentSessionProfile {
    pub fn new(id: String, agent_id: String, session_id: String) -> Self {
        Self {
            kind: AgentKind::Agent,
            id,
            agent_id,
            session_id,
        }
    }
}
