mod acp;
mod filesystem;
pub(crate) mod monitoring;
mod terminal;
mod terminal_service;
mod workspaces;

use crate::{profiles, rpc::terminal_daemon_server::TerminalDaemonServer};
use std::{path::PathBuf, sync::Arc};
use tokio::sync::watch;
use tokio_stream::wrappers::TcpListenerStream;
use workspaces::Workspaces;

struct Daemon {
    workspaces: Arc<Workspaces>,
    stop: watch::Sender<bool>,
}

pub async fn serve(config: Option<PathBuf>) -> crate::Result<()> {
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
    let (profile_path, workspaces) = match config {
        Some(path) => {
            let workspaces = profiles::load(&path)?;
            (path, workspaces)
        }
        None => profiles::load_standard_config()?,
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
            .filter(|session| matches!(session, profiles::WorkspaceSessionProfile::Terminal(terminal) if terminal.auto_start))
            .count()
    );
    let workspaces = Arc::new(Workspaces::new(profile_path, workspaces));
    let (stop, mut stopped) = watch::channel(false);
    let acp = acp::new(stop.subscribe(), Arc::clone(&workspaces))?;
    let daemon = Daemon {
        workspaces: Arc::clone(&workspaces),
        stop: stop.clone(),
    };
    let service =
        TerminalDaemonServer::new(daemon).send_compressed(tonic::codec::CompressionEncoding::Gzip);
    eprintln!(
        "Serving terminal, filesystem, monitoring, and agent RPCs on {}",
        crate::ADDRESS
    );
    let result = tonic::transport::Server::builder()
        .add_service(service)
        .add_service(acp.grpc())
        .add_service(filesystem::service(stop.subscribe()))
        .add_service(monitoring::service(stop.subscribe()))
        .serve_with_incoming_shutdown(TcpListenerStream::new(incoming), async {
            tokio::select! {
                _ = stopped.changed() => { eprintln!("gRPC shutdown requested"); },
                _ = tokio::signal::ctrl_c() => { eprintln!("Ctrl+C received"); stop.send_replace(true); },
            }
        })
        .await;
    stop.send_replace(true);
    acp.shutdown().await;
    eprintln!("Stopping daemon sessions");
    workspaces.shutdown().await?;
    eprintln!("Daemon stopped");
    drop(listener);
    result?;
    Ok(())
}
