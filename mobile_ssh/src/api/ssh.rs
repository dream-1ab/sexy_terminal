use std::{sync::Arc, time::Duration};

use flutter_rust_bridge::frb;
use russh::{
    ChannelMsg, ChannelReadHalf, ChannelWriteHalf, Disconnect, client,
    keys::{HashAlg, PrivateKeyWithHashAlg, PublicKeyOrCertificate, decode_secret_key},
};
use tokio::{sync::Mutex, time::timeout};

#[derive(Debug)]
pub enum SshErrorKind {
    Timeout,
    Unavailable,
    HostKey,
    Authentication,
    Protocol,
}

#[derive(Debug)]
pub struct SshError {
    pub kind: SshErrorKind,
    pub operation: String,
    pub diagnostics: String,
}

pub(crate) fn failure(kind: SshErrorKind, operation: &str, diagnostics: impl ToString) -> SshError {
    SshError {
        kind,
        operation: operation.into(),
        diagnostics: diagnostics.to_string(),
    }
}

use super::forwarding::RemoteRoutes;

struct HostVerifier(String, RemoteRoutes);

impl client::Handler for HostVerifier {
    type Error = russh::Error;

    async fn check_server_key(
        &mut self,
        key: &PublicKeyOrCertificate,
    ) -> Result<bool, Self::Error> {
        Ok(matches!(key, PublicKeyOrCertificate::PublicKey { key, .. }
            if key.fingerprint(HashAlg::Sha256).to_string() == self.0))
    }

    async fn server_channel_open_forwarded_tcpip(
        &mut self,
        channel: russh::Channel<client::Msg>,
        address: &str,
        port: u32,
        _: &str,
        _: u32,
        reply: client::ChannelOpenHandle,
        _: &mut client::Session,
    ) -> Result<(), Self::Error> {
        if address != "127.0.0.1" {
            return Ok(());
        }
        let sender = self.1.lock().await.get(&port).cloned();
        if let Some(sender) = sender
            && let Ok(slot) = sender.try_reserve()
        {
            reply.accept().await;
            slot.send(channel);
        }
        Ok(())
    }
}

#[frb(opaque)]
#[derive(Clone)]
pub struct SshSession(
    Arc<Mutex<Option<client::Handle<HostVerifier>>>>,
    RemoteRoutes,
);

#[frb(opaque)]
pub struct SshCommand {
    input: ChannelWriteHalf<client::Msg>,
    output: Mutex<ChannelReadHalf>,
}

pub enum SshEventKind {
    Stdout,
    Stderr,
    Exit,
    Closed,
}

pub struct SshEvent {
    pub kind: SshEventKind,
    pub bytes: Vec<u8>,
    pub code: u32,
}

pub async fn connect_ssh(
    host: String,
    port: u16,
    user: String,
    private_key: String,
    passphrase: Option<String>,
    host_fingerprint: String,
) -> Result<SshSession, SshError> {
    let key = decode_secret_key(&private_key, passphrase.as_deref())
        .map_err(|error| failure(SshErrorKind::Authentication, "Read private key", error))?;
    let mut config = client::Config::default();
    config.keepalive_interval = Some(Duration::from_secs(15));
    config.keepalive_max = 3;
    let routes = RemoteRoutes::default();
    let mut session = timeout(
        Duration::from_secs(10),
        client::connect(
            Arc::new(config),
            (host.as_str(), port),
            HostVerifier(host_fingerprint, routes.clone()),
        ),
    )
    .await
    .map_err(|_| {
        failure(
            SshErrorKind::Timeout,
            "SSH handshake",
            "Timed out after 10 seconds",
        )
    })?
    .map_err(|error| {
        let kind = if matches!(error, russh::Error::UnknownKey) {
            SshErrorKind::HostKey
        } else {
            SshErrorKind::Unavailable
        };
        failure(kind, "SSH handshake", error)
    })?;
    let auth = timeout(Duration::from_secs(10), async {
        let hash = session.best_supported_rsa_hash().await?.flatten();
        session
            .authenticate_publickey(user, PrivateKeyWithHashAlg::new(Arc::new(key), hash))
            .await
    })
    .await
    .map_err(|_| {
        failure(
            SshErrorKind::Timeout,
            "SSH authentication",
            "Timed out after 10 seconds",
        )
    })?
    .map_err(|error| failure(SshErrorKind::Authentication, "SSH authentication", error))?;
    if !auth.success() {
        return Err(failure(
            SshErrorKind::Authentication,
            "SSH authentication",
            "Server rejected the public key",
        ));
    }
    Ok(SshSession(Arc::new(Mutex::new(Some(session))), routes))
}

impl SshSession {
    pub(crate) async fn request_remote(
        &self,
        port: u32,
        sender: tokio::sync::mpsc::Sender<russh::Channel<client::Msg>>,
    ) -> Result<(), SshError> {
        let operation = "Request remote forwarding";
        let session = self.0.lock().await;
        let session = session
            .as_ref()
            .ok_or_else(|| failure(SshErrorKind::Unavailable, operation, "Session is closed"))?;
        {
            let mut routes = self.1.lock().await;
            if routes.contains_key(&port) {
                return Err(failure(
                    SshErrorKind::Protocol,
                    operation,
                    format!("Port {port} already forwarded"),
                ));
            }
            routes.insert(port, sender);
        }
        match timeout(
            Duration::from_secs(10),
            session.tcpip_forward("127.0.0.1", port),
        )
        .await
        {
            Ok(Ok(_)) => Ok(()),
            result => {
                self.1.lock().await.remove(&port);
                let detail = match result {
                    Ok(Err(error)) => error.to_string(),
                    _ => "Timed out".into(),
                };
                Err(failure(
                    SshErrorKind::Protocol,
                    operation,
                    format!("127.0.0.1:{port}: {detail}"),
                ))
            }
        }
    }

    pub(crate) async fn cancel_remote(&self, ports: &[u32]) {
        let session = self.0.lock().await;
        for port in ports {
            self.1.lock().await.remove(port);
            if let Some(session) = session.as_ref() {
                let _ = timeout(
                    Duration::from_secs(3),
                    session.cancel_tcpip_forward("127.0.0.1", *port),
                )
                .await;
            }
        }
    }

    pub(crate) async fn open_direct(
        &self,
        host: String,
        port: u16,
        origin: std::net::SocketAddr,
    ) -> Result<russh::Channel<client::Msg>, SshError> {
        let operation = "Open forwarded TCP connection";
        let session = self.0.lock().await;
        let session = session
            .as_ref()
            .ok_or_else(|| failure(SshErrorKind::Unavailable, operation, "Session is closed"))?;
        timeout(
            Duration::from_secs(10),
            session.channel_open_direct_tcpip(
                host,
                port.into(),
                origin.ip().to_string(),
                origin.port().into(),
            ),
        )
        .await
        .map_err(|error| failure(SshErrorKind::Timeout, operation, error))?
        .map_err(|error| failure(SshErrorKind::Protocol, operation, error))
    }

    pub async fn is_connected(&self) -> bool {
        self.0
            .lock()
            .await
            .as_ref()
            .is_some_and(|session| !session.is_closed())
    }

    pub async fn open_command(&self, command: String) -> Result<SshCommand, SshError> {
        let session = self.0.lock().await;
        let session = session.as_ref().ok_or_else(|| {
            failure(
                SshErrorKind::Unavailable,
                "Open SSH command",
                "Session is closed",
            )
        })?;
        let channel = timeout(Duration::from_secs(10), async {
            let channel = session.channel_open_session().await?;
            channel.exec(true, command).await?;
            Ok::<_, russh::Error>(channel)
        })
        .await
        .map_err(|_| {
            failure(
                SshErrorKind::Timeout,
                "Open SSH command",
                "Timed out after 10 seconds",
            )
        })?
        .map_err(|error| failure(SshErrorKind::Protocol, "Open SSH command", error))?;
        let (output, input) = channel.split();
        Ok(SshCommand {
            input,
            output: Mutex::new(output),
        })
    }

    pub async fn close(&self) {
        if let Some(session) = self.0.lock().await.take() {
            let _ = timeout(
                Duration::from_secs(2),
                session.disconnect(Disconnect::ByApplication, "", ""),
            )
            .await;
        }
    }
}

impl SshCommand {
    pub async fn read(&self) -> SshEvent {
        let mut output = self.output.lock().await;
        loop {
            match output.wait().await {
                Some(ChannelMsg::Data { data }) => {
                    return SshEvent {
                        kind: SshEventKind::Stdout,
                        bytes: data.to_vec(),
                        code: 0,
                    };
                }
                Some(ChannelMsg::ExtendedData { data, .. }) => {
                    return SshEvent {
                        kind: SshEventKind::Stderr,
                        bytes: data.to_vec(),
                        code: 0,
                    };
                }
                Some(ChannelMsg::ExitStatus { exit_status }) => {
                    return SshEvent {
                        kind: SshEventKind::Exit,
                        bytes: vec![],
                        code: exit_status,
                    };
                }
                Some(ChannelMsg::Failure) => {
                    return SshEvent {
                        kind: SshEventKind::Exit,
                        bytes: vec![],
                        code: 255,
                    };
                }
                Some(ChannelMsg::Close) | None => {
                    return SshEvent {
                        kind: SshEventKind::Closed,
                        bytes: vec![],
                        code: 0,
                    };
                }
                _ => {}
            }
        }
    }

    pub async fn write(&self, bytes: Vec<u8>) -> Result<(), SshError> {
        self.input
            .data_bytes(bytes)
            .await
            .map_err(|error| failure(SshErrorKind::Protocol, "Write SSH command", error))
    }

    pub async fn finish_input(&self) -> Result<(), SshError> {
        self.input
            .eof()
            .await
            .map_err(|error| failure(SshErrorKind::Protocol, "Finish SSH command input", error))
    }

    pub async fn close(&self) {
        let _ = timeout(Duration::from_secs(2), self.input.close()).await;
    }
}
