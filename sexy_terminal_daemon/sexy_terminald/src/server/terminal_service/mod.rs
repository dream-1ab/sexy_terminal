mod attachment;

use tokio::sync::mpsc;
use tokio_stream::wrappers::ReceiverStream;
use tonic::{Request, Response, Status};

use super::{
    Daemon,
    workspaces::{decode_metadata, session_key},
};
use crate::{
    lifecycle::Lifecycle,
    rpc::{self, attach_request::Request as Input, terminal_daemon_server::TerminalDaemon},
};
use attachment::{attachment, cell};

impl Daemon {
    fn lifecycle(&self) -> Lifecycle<'_> {
        Lifecycle::Serving {
            profile: self.workspaces.profile_path(),
            stop: &self.stop,
        }
    }
}

fn lifecycle_error(error: Box<dyn std::error::Error + Send + Sync>) -> Status {
    use std::io::ErrorKind;
    match error.downcast_ref::<std::io::Error>().map(|err| err.kind()) {
        Some(ErrorKind::InvalidInput) => Status::invalid_argument(error.to_string()),
        Some(ErrorKind::PermissionDenied) => Status::permission_denied(error.to_string()),
        Some(ErrorKind::WouldBlock) => Status::aborted(error.to_string()),
        _ => Status::internal(error.to_string()),
    }
}

#[tonic::async_trait]
impl TerminalDaemon for Daemon {
    type AttachStream = ReceiverStream<Result<rpc::ScreenUpdate, Status>>;

    async fn status(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::DaemonStatus>, Status> {
        use sysinfo::System;

        Ok(Response::new(rpc::DaemonStatus {
            profiles: Some(
                std::path::absolute(self.workspaces.profile_path())
                    .unwrap_or_else(|_| self.workspaces.profile_path().to_owned())
                    .to_string_lossy()
                    .into_owned(),
            ),
            version: crate::VERSION.into(),
            executable: std::env::current_exe()
                .ok()
                .map(|path| path.to_string_lossy().into_owned()),
            hostname: System::host_name(),
            operating_system: System::long_os_version()
                .or_else(|| Some(std::env::consts::OS.into())),
            architecture: Some(crate::lifecycle::host_architecture()),
            kernel_version: System::kernel_version(),
            working_directory: std::env::current_dir()
                .ok()
                .map(|path| path.to_string_lossy().into_owned()),
        }))
    }

    async fn install_daemon(
        &self,
        request: Request<rpc::DaemonInstallRequest>,
    ) -> Result<Response<rpc::DaemonLifecycleStatus>, Status> {
        let request = request.into_inner();
        self.lifecycle()
            .install(request.executable.as_deref().map(std::path::Path::new))
            .await
            .map(Response::new)
            .map_err(lifecycle_error)
    }

    async fn uninstall_daemon(
        &self,
        _: Request<rpc::Empty>,
    ) -> Result<Response<rpc::DaemonLifecycleStatus>, Status> {
        self.lifecycle()
            .uninstall()
            .await
            .map(Response::new)
            .map_err(lifecycle_error)
    }

    async fn get_daemon_lifecycle_status(
        &self,
        _: Request<rpc::Empty>,
    ) -> Result<Response<rpc::DaemonLifecycleStatus>, Status> {
        self.lifecycle()
            .status()
            .await
            .map(Response::new)
            .map_err(lifecycle_error)
    }

    async fn stop(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::Empty>, Status> {
        self.stop.send_replace(true);
        Ok(Response::new(rpc::Empty {}))
    }

    async fn create_workspace(
        &self,
        request: Request<rpc::WorkspaceRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.workspaces
            .edit_workspace(None, Some(request.into_inner().name))
            .await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn rename_workspace(
        &self,
        request: Request<rpc::RenameWorkspaceRequest>,
    ) -> Result<Response<rpc::Empty>, Status> {
        let request = request.into_inner();
        self.workspaces
            .edit_workspace(Some(request.name), Some(request.new_name))
            .await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn delete_workspace(
        &self,
        request: Request<rpc::WorkspaceRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.workspaces
            .edit_workspace(Some(request.into_inner().name), None)
            .await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn update_workspace_metadata(
        &self,
        request: Request<rpc::UpdateWorkspaceMetadataRequest>,
    ) -> Result<Response<rpc::Empty>, Status> {
        let request = request.into_inner();
        let name = request
            .workspace
            .ok_or_else(|| Status::invalid_argument("Workspace is required"))?
            .name;
        let metadata = decode_metadata(request.metadata)?;
        self.workspaces
            .update_workspace_metadata(name, metadata)
            .await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn update_session_metadata(
        &self,
        request: Request<rpc::UpdateSessionMetadataRequest>,
    ) -> Result<Response<rpc::Empty>, Status> {
        let request = request.into_inner();
        let key = session_key(
            request
                .session
                .ok_or_else(|| Status::invalid_argument("Session is required"))?,
        )?;
        let metadata = decode_metadata(request.metadata)?;
        self.workspaces
            .update_session_metadata(key, metadata)
            .await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn list(&self, _: Request<rpc::Empty>) -> Result<Response<rpc::SessionList>, Status> {
        Ok(Response::new(self.workspaces.list().await))
    }

    type WatchChangesStream = ReceiverStream<Result<rpc::ChangeNotice, Status>>;

    async fn watch_changes(
        &self,
        _: Request<rpc::Empty>,
    ) -> Result<Response<Self::WatchChangesStream>, Status> {
        let (tx, rx) = mpsc::channel(1);
        let mut changes = self.workspaces.changes();
        let mut stop = self.stop.subscribe();
        tokio::spawn(async move {
            tokio::select! {
                biased;
                _ = stop.wait_for(|stopping| *stopping) => {},
                _ = tx.closed() => {},
                _ = async {
                    loop {
                        let notice = changes.borrow_and_update().clone();
                        if tx.send(Ok(notice)).await.is_err() || changes.changed().await.is_err() {
                            break;
                        }
                    }
                } => {}
            }
        });
        Ok(Response::new(ReceiverStream::new(rx)))
    }

    async fn create(
        &self,
        request: Request<rpc::CreateSession>,
    ) -> Result<Response<rpc::SessionInfo>, Status> {
        self.workspaces
            .create(request.into_inner())
            .await
            .map(Response::new)
    }

    async fn stop_session(
        &self,
        request: Request<rpc::SessionRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.workspaces
            .change_session_run(request.into_inner(), false)
            .await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn restart_session(
        &self,
        request: Request<rpc::SessionRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.workspaces
            .change_session_run(request.into_inner(), true)
            .await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn rename_session(
        &self,
        request: Request<rpc::RenameSessionRequest>,
    ) -> Result<Response<rpc::SessionInfo>, Status> {
        self.workspaces
            .rename_session(request.into_inner())
            .await
            .map(Response::new)
    }

    async fn remove(
        &self,
        request: Request<rpc::SessionRef>,
    ) -> Result<Response<rpc::Empty>, Status> {
        self.workspaces.remove(request.into_inner()).await?;
        Ok(Response::new(rpc::Empty {}))
    }

    async fn get_session_profile(
        &self,
        request: Request<rpc::SessionRef>,
    ) -> Result<Response<rpc::SessionSettings>, Status> {
        self.workspaces
            .get_session_profile(request.into_inner())
            .await
            .map(Response::new)
    }

    async fn update_session_profile(
        &self,
        request: Request<rpc::SessionSettings>,
    ) -> Result<Response<rpc::SessionSettings>, Status> {
        self.workspaces
            .update_session_profile(request.into_inner())
            .await
            .map(Response::new)
    }

    async fn get_scrollback(
        &self,
        request: Request<rpc::ScrollbackRequest>,
    ) -> Result<Response<rpc::ScrollbackPage>, Status> {
        let request = request.into_inner();
        let key = session_key(
            request
                .session
                .ok_or_else(|| Status::invalid_argument("Session is required"))?,
        )?;
        let handle = self.workspaces.scrollback_handle(&key).await?;
        let mut screen = (*handle.snapshot().screen).clone();
        let total = screen.scrollback_len() as u32;
        let offset = request.offset.min(total);
        let limit = if request.limit == 0 {
            50
        } else {
            request.limit.min(100)
        };
        let count = limit.min(total - offset);
        let (height, cols) = screen.size();
        let mut rows = Vec::with_capacity(count as usize);
        let mut remaining = count;
        while remaining > 0 {
            screen.set_scrollback((offset + remaining) as usize);
            let visible = remaining.min(u32::from(height.get()));
            for row in 0..visible as u16 {
                rows.push(rpc::Row {
                    index: rows.len() as u32,
                    cells: (0..cols.get())
                        .filter_map(|col| screen.cell(row, col))
                        .map(cell)
                        .collect(),
                });
            }
            remaining -= visible;
        }
        Ok(Response::new(rpc::ScrollbackPage {
            rows,
            total_rows: total,
            next_offset: offset + count,
        }))
    }

    async fn attach(
        &self,
        request: Request<tonic::Streaming<rpc::AttachRequest>>,
    ) -> Result<Response<Self::AttachStream>, Status> {
        let mut incoming = request.into_inner();
        let mut stop = self.stop.subscribe();
        let first = tokio::select! {
            _ = stop.wait_for(|stopping| *stopping) => return Err(Status::unavailable("Daemon is stopping")),
            first = tokio::time::timeout(std::time::Duration::from_secs(5), incoming.message()) =>
                first.map_err(|_| Status::deadline_exceeded("Session selection timed out"))??,
        };
        let full_buffers = first.as_ref().is_some_and(|message| message.full_buffers);
        let Some(Input::Session(session)) = first.and_then(|message| message.request) else {
            return Err(Status::invalid_argument(
                "The first attach message must select a session",
            ));
        };
        let key = session_key(session)?;
        let active = self.workspaces.attach(&key).await?;
        let (tx, rx) = mpsc::channel(8);
        eprintln!("Attached client to {:?}/{:?}", key.0, key.1);
        tokio::spawn(async move {
            tokio::select! {
                _ = stop.wait_for(|stopping| *stopping) => {},
                _ = tx.closed() => {},
                result = attachment(active, incoming, &tx, full_buffers) => {
                    if let Err(status) = result { let _ = tx.try_send(Err(status)); }
                }
            }
            eprintln!("Detached client from {:?}/{:?}", key.0, key.1);
        });
        Ok(Response::new(ReceiverStream::new(rx)))
    }
}

#[cfg(all(test, unix))]
mod tests {
    use super::super::{
        terminal::screen::ScreenSnapshot,
        workspaces::{Workspaces, encode_metadata},
    };
    use super::*;
    use crate::profiles;
    use attachment::send_snapshot;
    use std::sync::Arc;
    use tokio::sync::watch;

    #[tokio::test]
    async fn updates_profile_metadata_without_starting_a_session() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("workspaces.json");
        std::fs::write(
            &path,
            r#"[{"name":"dev","sessions":[{"id":"shell","name":"Shell"}]}]"#,
        )
        .unwrap();
        let daemon = Daemon {
            workspaces: Arc::new(Workspaces::new(
                path.clone(),
                profiles::load(&path).unwrap(),
            )),
            stop: watch::channel(false).0,
        };
        let session = rpc::SessionRef {
            workspace: "dev".into(),
            name: "Shell".into(),
        };
        let workspace_metadata = r#"{"colorTheme":"Solarized"}"#;
        let session_metadata = r#"{"appearance":{"fontSize":14}}"#;
        daemon
            .update_workspace_metadata(Request::new(rpc::UpdateWorkspaceMetadataRequest {
                workspace: Some(rpc::WorkspaceRef { name: "dev".into() }),
                metadata: Some(rpc::ProfileMetadata {
                    json: workspace_metadata.into(),
                }),
            }))
            .await
            .unwrap();
        daemon
            .update_session_metadata(Request::new(rpc::UpdateSessionMetadataRequest {
                session: Some(session.clone()),
                metadata: Some(rpc::ProfileMetadata {
                    json: session_metadata.into(),
                }),
            }))
            .await
            .unwrap();
        assert_eq!(daemon.workspaces.changes().borrow().revision, 2);
        let invalid = daemon
            .update_session_metadata(Request::new(rpc::UpdateSessionMetadataRequest {
                session: Some(session.clone()),
                metadata: Some(rpc::ProfileMetadata { json: "[]".into() }),
            }))
            .await
            .unwrap_err();
        assert_eq!(invalid.code(), tonic::Code::InvalidArgument);
        let mut settings = daemon
            .get_session_profile(Request::new(session))
            .await
            .unwrap()
            .into_inner();
        settings.program = Some("/bin/sh".into());
        daemon
            .update_session_profile(Request::new(settings))
            .await
            .unwrap();
        daemon
            .rename_workspace(Request::new(rpc::RenameWorkspaceRequest {
                name: "dev".into(),
                new_name: "development".into(),
            }))
            .await
            .unwrap();
        let list = daemon
            .list(Request::new(rpc::Empty {}))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(
            list.workspace_metadata["development"].json,
            workspace_metadata
        );
        assert_eq!(
            list.sessions[0].metadata.as_ref().unwrap().json,
            session_metadata
        );
        assert!(!list.sessions[0].running);
        let saved = profiles::load(&path).unwrap();
        assert_eq!(encode_metadata(&saved[0].metadata).json, workspace_metadata);
        assert_eq!(
            encode_metadata(&saved[0].sessions[0].metadata).json,
            session_metadata
        );
    }

    #[tokio::test]
    async fn workspace_changes_persist() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("workspaces.json");
        let daemon = Daemon {
            workspaces: Arc::new(Workspaces::new(path.clone(), Vec::new())),
            stop: watch::channel(false).0,
        };
        use tokio_stream::StreamExt;
        let mut changes = daemon
            .watch_changes(Request::new(rpc::Empty {}))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(changes.next().await.unwrap().unwrap().revision, 0);
        daemon
            .create_workspace(Request::new(rpc::WorkspaceRef { name: "dev".into() }))
            .await
            .unwrap();
        daemon
            .rename_workspace(Request::new(rpc::RenameWorkspaceRequest {
                name: "dev".into(),
                new_name: "training".into(),
            }))
            .await
            .unwrap();
        let mut revision = 0;
        while revision < 2 {
            let notice = tokio::time::timeout(std::time::Duration::from_secs(2), changes.next())
                .await
                .unwrap()
                .unwrap()
                .unwrap();
            revision = notice.revision;
            if revision == 2 {
                assert_eq!(notice.workspace.as_deref(), Some("training"));
            }
        }
        assert_eq!(profiles::load(&path).unwrap()[0].name, "training");
        daemon
            .delete_workspace(Request::new(rpc::WorkspaceRef {
                name: "training".into(),
            }))
            .await
            .unwrap();
        assert!(profiles::load(&path).unwrap().is_empty());
    }

    #[tokio::test]
    async fn full_snapshot_contains_primary_history_while_alternate_is_active() {
        let rows = std::num::NonZeroU16::new(2).unwrap();
        let cols = std::num::NonZeroU16::new(12).unwrap();
        let mut parser = vt100::Parser::new(rows, cols, 10);
        parser.process(b"old\r\nprimary\r\nlive\x1b[?1049h\x1b[Halternate");
        let (tx, mut rx) = mpsc::channel(8);
        assert!(
            send_snapshot(
                &tx,
                1,
                ScreenSnapshot {
                    revision: 8,
                    screen: Arc::new(parser.screen().clone()),
                },
                true
            )
            .await
        );
        let primary = rx.recv().await.unwrap().unwrap().buffer_chunk.unwrap();
        let alternate = rx.recv().await.unwrap().unwrap().buffer_chunk.unwrap();
        let final_update = rx.recv().await.unwrap().unwrap();
        let line = |row: &rpc::Row| {
            row.cells
                .iter()
                .map(|cell| cell.text.as_str())
                .collect::<String>()
        };
        assert!(!primary.alternate);
        assert_eq!(
            primary.rows.iter().map(line).collect::<Vec<_>>(),
            ["old", "primary", "live"]
        );
        assert!(alternate.alternate);
        assert_eq!(line(&alternate.rows[0]), "alternate");
        assert!(final_update.alternate_screen);
        assert_eq!(final_update.retained_history_rows, Some(1));
        assert_eq!(final_update.revision, 8);
    }

    #[tokio::test]
    async fn manages_same_named_tabs_in_two_workspaces() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("workspaces.json");
        std::fs::write(&path, "[]").unwrap();
        let daemon = Daemon {
            workspaces: Arc::new(Workspaces::new(
                path.clone(),
                profiles::load(&path).unwrap(),
            )),
            stop: watch::channel(false).0,
        };
        for workspace in ["dev", "ops"] {
            daemon
                .create(Request::new(rpc::CreateSession {
                    session: Some(rpc::SessionRef {
                        workspace: workspace.into(),
                        name: "Shell".into(),
                    }),
                    program: Some("/bin/sh".into()),
                    args: vec!["-c".into(), "read -r line".into()],
                }))
                .await
                .unwrap();
        }
        let mut runs = Vec::new();
        for workspace in ["dev", "ops"] {
            runs.push(
                daemon
                    .workspaces
                    .active_run(&(workspace.into(), "Shell".into()))
                    .await
                    .expect("Create should start a session supervisor"),
            );
        }
        let active = tokio::time::timeout(std::time::Duration::from_secs(5), async {
            for run in &mut runs {
                assert!(run.wait_for(Option::is_some).await.is_ok());
            }
        })
        .await;
        active.expect("Both tabs should be running concurrently");
        let dev_handle = runs[0].borrow().as_ref().unwrap().1.clone();
        dev_handle.resize(132, 43).await.unwrap();
        let dev = rpc::SessionRef {
            workspace: "dev".into(),
            name: "Shell".into(),
        };
        daemon
            .stop_session(Request::new(dev.clone()))
            .await
            .unwrap();
        assert!(runs[0].borrow().is_none());
        assert!(runs[1].borrow().is_some());
        assert_eq!(profiles::load(&path).unwrap()[0].sessions[0].name, "Shell");

        daemon.restart_session(Request::new(dev)).await.unwrap();
        let mut restarted = daemon
            .workspaces
            .active_run(&("dev".into(), "Shell".into()))
            .await
            .expect("Restart should start a new session supervisor");
        assert!(
            tokio::time::timeout(
                std::time::Duration::from_secs(5),
                restarted.wait_for(Option::is_some),
            )
            .await
            .unwrap()
            .is_ok()
        );
        let (rows, cols) = restarted
            .borrow()
            .as_ref()
            .unwrap()
            .1
            .snapshot()
            .screen
            .size();
        assert_eq!((cols.get(), rows.get()), (132, 43));

        let ops = rpc::SessionRef {
            workspace: "ops".into(),
            name: "Shell".into(),
        };
        let mut profile = daemon
            .get_session_profile(Request::new(ops.clone()))
            .await
            .unwrap()
            .into_inner();
        profile.startup_input = vec!["echo saved".into()];
        profile.auto_start = true;
        daemon
            .update_session_profile(Request::new(profile))
            .await
            .unwrap();
        let profiles = profiles::load(&path).unwrap();
        assert!(profiles[1].sessions[0].auto_start);
        assert_eq!(profiles[1].sessions[0].startup_input, ["echo saved"]);
        let page = daemon
            .get_scrollback(Request::new(rpc::ScrollbackRequest {
                session: Some(ops),
                offset: 0,
                limit: 50,
            }))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(page.total_rows, 0);
        assert!(page.rows.is_empty());

        let renamed = daemon
            .rename_session(Request::new(rpc::RenameSessionRequest {
                session: Some(rpc::SessionRef {
                    workspace: "ops".into(),
                    name: "Shell".into(),
                }),
                new_name: "Monitoring".into(),
            }))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(renamed.id, profiles[1].sessions[0].id);
        assert!(renamed.running);
        assert!(!runs[1].has_changed().unwrap());
        assert_eq!(
            profiles::load(&path).unwrap()[1].sessions[0].name,
            "Monitoring"
        );

        let names = daemon
            .list(Request::new(rpc::Empty {}))
            .await
            .unwrap()
            .into_inner()
            .workspaces;
        daemon
            .remove(Request::new(rpc::SessionRef {
                workspace: "dev".into(),
                name: "Shell".into(),
            }))
            .await
            .unwrap();
        let persisted = profiles::load(&path).unwrap();
        daemon
            .remove(Request::new(renamed.session.unwrap()))
            .await
            .unwrap();

        assert_eq!(names, ["dev", "ops"]);
        assert!(persisted[0].sessions.is_empty());
        assert_eq!(persisted[1].sessions[0].name, "Monitoring");
    }
}
