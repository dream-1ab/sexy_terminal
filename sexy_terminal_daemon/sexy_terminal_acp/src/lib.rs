mod agents;
mod prompt;
mod protocol;
mod service;
mod sessions;
#[cfg(all(test, unix))]
mod tests;
mod workspace;

pub use service::AcpService;
pub use workspace::{AgentLocation, AgentSessionProfile, WorkspaceAgentStore};

type Result<T> = std::result::Result<T, Box<dyn std::error::Error + Send + Sync>>;

pub mod rpc {
    tonic::include_proto!("sexyterminal.acp.v1");
}
