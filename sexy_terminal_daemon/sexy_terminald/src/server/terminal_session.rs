use std::{
    io,
    sync::{Arc, Mutex},
};

use tokio::{sync::watch, task::JoinHandle};

use super::{
    terminal_connection::{TerminalConnection, TerminalHandle, TerminalSize},
    terminal_input::{Key, Modifiers, TerminalCommand},
    workspace_profile::SessionProfile,
};

/// Owns the lifecycle of successive PTY runs for a single profile.
pub struct TerminalSession {
    stop: watch::Sender<()>,
    task: JoinHandle<()>,
    pub active: watch::Receiver<Option<(u64, TerminalHandle)>>,
}

impl TerminalSession {
    pub fn start(
        profile: SessionProfile,
        changes: watch::Sender<crate::rpc::ChangeNotice>,
        size: Arc<Mutex<TerminalSize>>,
    ) -> Self {
        let (stop, mut stop_rx) = watch::channel(());
        let (active_tx, active) = watch::channel(None);
        let task = tokio::spawn(async move {
            // The session can move to a renamed workspace while it runs.
            let notify = || super::notify_change(&changes, None, None);
            let mut generation = 0;
            loop {
                eprintln!("Starting PTY for session {:?}", profile.name);
                let command = profile.command();
                let id = profile.id.clone();
                let name = profile.name.clone();
                let size = Arc::clone(&size);
                let started = tokio::task::spawn_blocking(move || {
                    TerminalConnection::with_size(id, name, size).try_start(command)
                })
                .await;
                let success = match started {
                    Ok(Ok(mut connection)) => {
                        generation += 1;
                        eprintln!("Started session {:?}, run {generation}", profile.name);
                        active_tx.send_replace(Some((generation, connection.handle())));
                        notify();
                        let exit = tokio::select! {
                            biased;
                            _ = stop_rx.changed() => {
                                eprintln!("Stop requested for session {:?}", profile.name);
                                active_tx.send_replace(None);
                        notify();
                                connection.kill().await;
                                return;
                            },
                            exit = async {
                                if !profile.startup_input.is_empty() {
                                    eprintln!("Queueing {} startup line(s) for session {:?}", profile.startup_input.len(), profile.name);
                                }
                                for line in &profile.startup_input {
                                    if connection.send(TerminalCommand::Text(line.clone())).await.is_err()
                                        || connection.send(TerminalCommand::Key {
                                            key: Key::Enter, modifiers: Modifiers::default(),
                                        }).await.is_err()
                                    {
                                        break;
                                    }
                                }
                                connection.wait_for_exit().await
                            } => exit,
                        };
                        active_tx.send_replace(None);
                        notify();
                        connection.kill().await;
                        match exit {
                            Ok(status) => {
                                eprintln!("Session '{}' exited with {status}", profile.name);
                                status.success()
                            }
                            Err(error) => {
                                eprintln!("Session '{}' failed: {error}", profile.name);
                                false
                            }
                        }
                    }
                    Ok(Err(error)) => {
                        eprintln!("Could not start session '{}': {error}", profile.name);
                        false
                    }
                    Err(error) => {
                        eprintln!("Session '{}' startup task failed: {error}", profile.name);
                        false
                    }
                };
                let Some(delay) = profile.restart.delay(success) else {
                    break;
                };
                eprintln!("Restarting session {:?} after {delay:?}", profile.name);
                tokio::select! {
                    biased;
                    _ = stop_rx.changed() => break,
                    _ = tokio::time::sleep(delay) => {}
                }
            }
        });
        Self { stop, task, active }
    }

    pub fn is_finished(&self) -> bool {
        self.task.is_finished()
    }

    pub fn request_stop(&self) {
        self.stop.send_replace(());
    }

    pub async fn join(self) -> io::Result<()> {
        self.task.await.map_err(io::Error::other)
    }
}
