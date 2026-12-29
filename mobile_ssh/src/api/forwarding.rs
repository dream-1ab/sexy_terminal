use std::{collections::HashMap, io, sync::Arc, time::Duration};

use flutter_rust_bridge::frb;
use russh::{Channel, client};
use tokio::{
    io::{AsyncReadExt, AsyncWriteExt, copy_bidirectional},
    net::{TcpListener, TcpStream},
    sync::{Mutex, mpsc},
    task::JoinSet,
    time::timeout,
};

use super::ssh::{SshError, SshErrorKind, SshSession, failure};

type Incoming = mpsc::Sender<Channel<client::Msg>>;
pub(crate) type RemoteRoutes = Arc<Mutex<HashMap<u32, Incoming>>>;

pub enum ForwardDirection {
    Local,
    Remote,
    Dynamic,
}

pub struct ForwardRule {
    pub direction: ForwardDirection,
    pub listen_port: u16,
    pub host: String,
    pub port: u16,
}

#[frb(opaque)]
pub struct Forwarding {
    task: Mutex<Option<tokio::task::JoinHandle<()>>>,
    session: SshSession,
    remote: Vec<u32>,
}

impl Forwarding {
    pub async fn is_active(&self) -> bool {
        let running = self
            .task
            .lock()
            .await
            .as_ref()
            .is_some_and(|task| !task.is_finished());
        running && self.session.is_connected().await
    }

    pub async fn close(&self) {
        if let Some(task) = self.task.lock().await.take() {
            task.abort();
            let _ = task.await;
            self.session.cancel_remote(&self.remote).await;
        }
    }
}

impl SshSession {
    pub async fn open_forwarding(&self, rules: Vec<ForwardRule>) -> Result<Forwarding, SshError> {
        let mut listeners = JoinSet::new();
        let mut remote = Vec::new();
        for rule in rules {
            let result = match rule.direction {
                ForwardDirection::Remote => {
                    let (sender, mut incoming) = mpsc::channel(32);
                    self.request_remote(rule.listen_port.into(), sender).await.map(|()| {
                        remote.push(rule.listen_port.into());
                        listeners.spawn(async move {
                            let mut streams = JoinSet::new();
                            loop {
                                tokio::select! {
                                    next = incoming.recv() => {
                                        let Some(channel) = next else { break };
                                        let host = rule.host.clone();
                                        streams.spawn(async move {
                                            let mut channel = channel.into_stream();
                                            if let Ok(Ok(mut target)) = timeout(
                                                Duration::from_secs(10),
                                                TcpStream::connect((host.as_str(), rule.port)),
                                            ).await {
                                                let _ = copy_bidirectional(&mut target, &mut channel).await;
                                            }
                                        });
                                    }
                                    _ = streams.join_next(), if !streams.is_empty() => {}
                                }
                            }
                        });
                    })
                }
                _ => match TcpListener::bind(("127.0.0.1", rule.listen_port)).await {
                    Ok(listener) => {
                        let session = self.clone();
                        listeners.spawn(async move {
                            let mut streams = JoinSet::new();
                            loop {
                                tokio::select! {
                                    next = listener.accept() => {
                                        let Ok((stream, origin)) = next else { break };
                                        let session = session.clone();
                                        let host = rule.host.clone();
                                        let dynamic = matches!(rule.direction, ForwardDirection::Dynamic);
                                        streams.spawn(async move {
                                            let _ = relay(stream, origin, session, host, rule.port, dynamic).await;
                                        });
                                    }
                                    _ = streams.join_next(), if !streams.is_empty() => {}
                                }
                            }
                        });
                        Ok(())
                    }
                    Err(error) => Err(failure(
                        SshErrorKind::Unavailable,
                        "Bind local forwarding listener",
                        format!("127.0.0.1:{}: {error}", rule.listen_port),
                    )),
                },
            };
            if let Err(error) = result {
                drop(listeners);
                self.cancel_remote(&remote).await;
                return Err(error);
            }
        }
        let task = tokio::spawn(async move {
            let _ = listeners.join_next().await;
        });
        Ok(Forwarding {
            task: Mutex::new(Some(task)),
            session: self.clone(),
            remote,
        })
    }
}

async fn relay(
    mut stream: TcpStream,
    origin: std::net::SocketAddr,
    session: SshSession,
    host: String,
    port: u16,
    dynamic: bool,
) -> io::Result<()> {
    let (host, port) = if dynamic {
        timeout(Duration::from_secs(10), socks_destination(&mut stream)).await??
    } else {
        (host, port)
    };
    let channel = session.open_direct(host, port, origin).await;
    if dynamic {
        let status = if channel.is_ok() { 0 } else { 5 };
        stream
            .write_all(&[5, status, 0, 1, 0, 0, 0, 0, 0, 0])
            .await?;
    }
    let mut channel = channel
        .map_err(|error| io::Error::other(error.diagnostics))?
        .into_stream();
    copy_bidirectional(&mut stream, &mut channel).await?;
    Ok(())
}

async fn socks_destination(stream: &mut TcpStream) -> io::Result<(String, u16)> {
    let invalid = || io::Error::new(io::ErrorKind::InvalidData, "Invalid SOCKS5 request");
    if stream.read_u8().await? != 5 {
        return Err(invalid());
    }
    let mut methods = vec![0; stream.read_u8().await? as usize];
    stream.read_exact(&mut methods).await?;
    if !methods.contains(&0) {
        stream.write_all(&[5, 255]).await?;
        return Err(invalid());
    }
    stream.write_all(&[5, 0]).await?;
    let mut header = [0; 4];
    stream.read_exact(&mut header).await?;
    if header[..3] != [5, 1, 0] {
        stream.write_all(&[5, 7, 0, 1, 0, 0, 0, 0, 0, 0]).await?;
        return Err(invalid());
    }
    let host = match header[3] {
        1 => {
            let mut address = [0; 4];
            stream.read_exact(&mut address).await?;
            std::net::Ipv4Addr::from(address).to_string()
        }
        3 => {
            let mut name = vec![0; stream.read_u8().await? as usize];
            stream.read_exact(&mut name).await?;
            String::from_utf8(name).map_err(|_| invalid())?
        }
        4 => {
            let mut address = [0; 16];
            stream.read_exact(&mut address).await?;
            std::net::Ipv6Addr::from(address).to_string()
        }
        _ => {
            stream.write_all(&[5, 8, 0, 1, 0, 0, 0, 0, 0, 0]).await?;
            return Err(invalid());
        }
    };
    Ok((host, stream.read_u16().await?))
}
