use std::sync::Arc;

use sexy_terminal_acp::{AgentSessionProfile, WorkspaceAgentStore};
use tokio::sync::watch;
use tonic::Status;

use super::workspaces::Workspaces;

pub(super) use sexy_terminal_acp::AcpService;

pub(super) fn new(
    shutdown: watch::Receiver<bool>,
    workspaces: Arc<Workspaces>,
) -> crate::Result<AcpService> {
    AcpService::new(shutdown, workspaces, crate::VERSION)
}

#[tonic::async_trait]
impl WorkspaceAgentStore for Workspaces {
    async fn agent_profiles(&self, workspace: &str) -> Result<Vec<AgentSessionProfile>, Status> {
        Workspaces::agent_profiles(self, workspace).await
    }

    async fn set_agent(&self, workspace: &str, profile: AgentSessionProfile) -> Result<(), Status> {
        Workspaces::set_agent(self, workspace, profile).await
    }

    async fn remove_agent(&self, id: &str) -> Result<(), Status> {
        Workspaces::remove_agent(self, id).await
    }
}
