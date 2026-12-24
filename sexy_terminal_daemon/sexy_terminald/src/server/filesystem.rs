use std::{io, path::Path, time::UNIX_EPOCH};

use tokio::{
    fs,
    io::{AsyncReadExt, AsyncSeekExt},
    sync::{mpsc, watch},
};
use tokio_stream::wrappers::ReceiverStream;
use tonic::{Request, Response, Status, Streaming};

pub(crate) mod rpc {
    tonic::include_proto!("sexyterminal.filesystem.v1");
}

use rpc::file_system_server::{FileSystem, FileSystemServer};

mod copy;
mod transfer;

pub(crate) struct Filesystem {
    stop: watch::Receiver<bool>,
}

pub(crate) fn service(stop: watch::Receiver<bool>) -> FileSystemServer<Filesystem> {
    FileSystemServer::new(Filesystem { stop })
}

fn absolute(value: &str) -> Result<&Path, Status> {
    let path = Path::new(value);
    if !path.is_absolute() || value.contains('\0') {
        return Err(Status::invalid_argument(
            "Expected an absolute filesystem path",
        ));
    }
    Ok(path)
}

fn target(value: &str) -> Result<&Path, Status> {
    let path = absolute(value)?;
    let trimmed = value.trim_end_matches(std::path::is_separator);
    let last = trimmed.rsplit(std::path::is_separator).next().unwrap_or("");
    if path.file_name().is_none() || matches!(last, "" | "." | "..") {
        return Err(Status::invalid_argument(
            "Expected a named file or directory",
        ));
    }
    let path = Path::new(trimmed);
    Ok(path)
}

fn status(error: io::Error) -> Status {
    let code = match error.kind() {
        io::ErrorKind::NotFound => tonic::Code::NotFound,
        io::ErrorKind::PermissionDenied => tonic::Code::PermissionDenied,
        io::ErrorKind::AlreadyExists => tonic::Code::AlreadyExists,
        io::ErrorKind::InvalidInput => tonic::Code::InvalidArgument,
        io::ErrorKind::DirectoryNotEmpty
        | io::ErrorKind::IsADirectory
        | io::ErrorKind::NotADirectory
        | io::ErrorKind::CrossesDevices => tonic::Code::FailedPrecondition,
        io::ErrorKind::StorageFull => tonic::Code::ResourceExhausted,
        _ => tonic::Code::Internal,
    };
    Status::new(code, error.to_string())
}

fn metadata(value: std::fs::Metadata) -> rpc::FileMetadata {
    let kind = value.file_type();
    let kind = if kind.is_symlink() {
        rpc::FileKind::Symlink
    } else if kind.is_file() {
        rpc::FileKind::File
    } else if kind.is_dir() {
        rpc::FileKind::Directory
    } else {
        rpc::FileKind::Other
    };
    let modified_unix_ms = value.modified().ok().and_then(|time| {
        let millis = match time.duration_since(UNIX_EPOCH) {
            Ok(duration) => duration.as_millis() as i128,
            Err(error) => -(error.duration().as_millis() as i128),
        };
        i64::try_from(millis).ok()
    });
    #[cfg(unix)]
    let unix_mode = {
        use std::os::unix::fs::PermissionsExt;
        Some(value.permissions().mode() & 0o7777)
    };
    #[cfg(not(unix))]
    let unix_mode = None;
    rpc::FileMetadata {
        kind: kind.into(),
        size: value.len(),
        modified_unix_ms,
        unix_mode,
    }
}

async fn stopped(stop: &mut watch::Receiver<bool>) {
    let _ = stop.wait_for(|value| *value).await;
}

#[tonic::async_trait]
impl FileSystem for Filesystem {
    type ListDirectoryStream = ReceiverStream<Result<rpc::DirectoryEntry, Status>>;
    type DownloadStream = ReceiverStream<Result<rpc::FileChunk, Status>>;

    async fn locations(
        &self,
        _: Request<rpc::LocationsRequest>,
    ) -> Result<Response<rpc::LocationsResponse>, Status> {
        let home = std::env::var("HOME")
            .or_else(|_| std::env::var("USERPROFILE"))
            .ok();
        let working_directory = std::env::current_dir()
            .map_err(status)?
            .into_os_string()
            .into_string()
            .map_err(|_| Status::failed_precondition("Working directory is not UTF-8"))?;
        Ok(Response::new(rpc::LocationsResponse {
            home,
            working_directory,
        }))
    }

    async fn list_directory(
        &self,
        request: Request<rpc::PathRequest>,
    ) -> Result<Response<Self::ListDirectoryStream>, Status> {
        let request = request.into_inner();
        let mut directory = fs::read_dir(absolute(&request.path)?)
            .await
            .map_err(status)?;
        let (tx, rx) = mpsc::channel(16);
        let mut stop = self.stop.clone();
        tokio::spawn(async move {
            tokio::select! {
                _ = stopped(&mut stop) => {},
                _ = tx.closed() => {},
                _ = async {
                    loop {
                        let result = match directory.next_entry().await {
                            Ok(Some(entry)) => {
                                match entry.file_name().into_string() {
                                    Ok(name) => match entry.metadata().await {
                                        Ok(value) => Ok(rpc::DirectoryEntry { name, metadata: Some(metadata(value)) }),
                                        Err(error) if error.kind() == io::ErrorKind::NotFound => continue,
                                        Err(error) => Err(status(error)),
                                    },
                                    Err(_) => continue,
                                }
                            }
                            Ok(None) => break,
                            Err(error) => Err(status(error)),
                        };
                        let failed = result.is_err();
                        if tx.send(result).await.is_err() || failed { break; }
                    }
                } => {},
            }
        });
        Ok(Response::new(ReceiverStream::new(rx)))
    }

    async fn stat(
        &self,
        request: Request<rpc::PathRequest>,
    ) -> Result<Response<rpc::FileMetadata>, Status> {
        let value = fs::symlink_metadata(absolute(&request.get_ref().path)?)
            .await
            .map_err(status)?;
        Ok(Response::new(metadata(value)))
    }

    async fn create_directory(
        &self,
        request: Request<rpc::CreateDirectoryRequest>,
    ) -> Result<Response<rpc::MutationResponse>, Status> {
        let request = request.into_inner();
        let path = target(&request.path)?;
        if request.parents {
            fs::create_dir_all(path).await
        } else {
            fs::create_dir(path).await
        }
        .map_err(status)?;
        Ok(Response::new(rpc::MutationResponse {}))
    }

    async fn copy(
        &self,
        request: Request<rpc::CopyRequest>,
    ) -> Result<Response<rpc::MutationResponse>, Status> {
        let request = request.into_inner();
        let source = target(&request.source)?.to_path_buf();
        let destination = target(&request.destination)?.to_path_buf();
        tokio::task::spawn_blocking(move || copy::copy(&source, &destination))
            .await
            .map_err(|error| Status::internal(error.to_string()))?
            .map_err(status)?;
        Ok(Response::new(rpc::MutationResponse {}))
    }

    async fn r#move(
        &self,
        request: Request<rpc::MoveRequest>,
    ) -> Result<Response<rpc::MutationResponse>, Status> {
        let request = request.into_inner();
        let source = target(&request.source)?;
        let destination = target(&request.destination)?;
        if request.no_replace {
            let source = source.to_path_buf();
            let destination = destination.to_path_buf();
            tokio::task::spawn_blocking(move || copy::move_exclusive(&source, &destination))
                .await
                .map_err(|error| Status::internal(error.to_string()))?
                .map_err(status)?;
        } else {
            fs::rename(source, destination).await.map_err(status)?;
        }
        Ok(Response::new(rpc::MutationResponse {}))
    }

    async fn remove(
        &self,
        request: Request<rpc::RemoveRequest>,
    ) -> Result<Response<rpc::MutationResponse>, Status> {
        let request = request.into_inner();
        let path = target(&request.path)?;
        let kind = fs::symlink_metadata(path)
            .await
            .map_err(status)?
            .file_type();
        if kind.is_dir() {
            if request.recursive {
                fs::remove_dir_all(path).await
            } else {
                fs::remove_dir(path).await
            }
        } else {
            #[cfg(windows)]
            {
                use std::os::windows::fs::FileTypeExt;
                if kind.is_symlink_dir() {
                    fs::remove_dir(path).await
                } else {
                    fs::remove_file(path).await
                }
            }
            #[cfg(not(windows))]
            fs::remove_file(path).await
        }
        .map_err(status)?;
        Ok(Response::new(rpc::MutationResponse {}))
    }

    async fn download(
        &self,
        request: Request<rpc::DownloadRequest>,
    ) -> Result<Response<Self::DownloadStream>, Status> {
        let request = request.into_inner();
        let path = absolute(&request.path)?;
        if !fs::metadata(path).await.map_err(status)?.is_file() {
            return Err(Status::failed_precondition(
                "Downloads require a regular file",
            ));
        }
        let mut file = fs::File::open(path).await.map_err(status)?;
        let file_metadata = file.metadata().await.map_err(status)?;
        if !file_metadata.is_file() {
            return Err(Status::failed_precondition(
                "Downloads require a regular file",
            ));
        }
        if request.offset > file_metadata.len() {
            return Err(Status::out_of_range("Offset exceeds file size"));
        }
        file.seek(io::SeekFrom::Start(request.offset))
            .await
            .map_err(status)?;
        let available = file_metadata.len() - request.offset;
        let file = file.take(request.length.unwrap_or(available).min(available));
        let (tx, rx) = mpsc::channel(4);
        let mut stop = self.stop.clone();
        tokio::spawn(async move {
            tokio::select! {
                _ = stopped(&mut stop) => {},
                _ = tx.closed() => {},
                _ = transfer::send_download(file, &tx) => {},
            }
        });
        Ok(Response::new(ReceiverStream::new(rx)))
    }

    async fn upload(
        &self,
        request: Request<Streaming<rpc::UploadRequest>>,
    ) -> Result<Response<rpc::UploadResponse>, Status> {
        let mut stop = self.stop.clone();
        tokio::select! {
            _ = stopped(&mut stop) => Err(Status::unavailable("Daemon is stopping")),
            result = transfer::upload(request.into_inner()) => result.map(Response::new),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use rpc::upload_request::Part;
    use sha2::{Digest, Sha256};
    use tokio_stream::wrappers::TcpListenerStream;
    use transfer::CHUNK_SIZE;

    #[tokio::test]
    async fn manages_files_over_grpc() {
        let root = tempfile::tempdir().unwrap();
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let address = listener.local_addr().unwrap();
        let (stop, signal) = watch::channel(false);
        let mut shutdown = signal.clone();
        let server = tokio::spawn(
            tonic::transport::Server::builder()
                .add_service(service(signal))
                .serve_with_incoming_shutdown(TcpListenerStream::new(listener), async move {
                    stopped(&mut shutdown).await;
                }),
        );
        let mut client =
            rpc::file_system_client::FileSystemClient::connect(format!("http://{address}"))
                .await
                .unwrap();
        let directory = root.path().join("files").to_str().unwrap().to_owned();
        let path = Path::new(&directory)
            .join("sample")
            .to_str()
            .unwrap()
            .to_owned();
        client
            .create_directory(rpc::CreateDirectoryRequest {
                path: directory.clone(),
                parents: false,
            })
            .await
            .unwrap();

        let upload = |overwrite, size, data: Vec<u8>, sha256| {
            tokio_stream::iter([
                rpc::UploadRequest {
                    part: Some(Part::Header(rpc::UploadHeader {
                        path: path.clone(),
                        overwrite,
                        size: Some(size),
                        sha256,
                    })),
                },
                rpc::UploadRequest {
                    part: Some(Part::Data(data)),
                },
            ])
        };
        let data = vec![b'x'; CHUNK_SIZE];
        let count = client
            .upload(upload(
                false,
                data.len() as u64,
                data.clone(),
                Some(Sha256::digest(&data).to_vec()),
            ))
            .await
            .unwrap()
            .into_inner();
        assert_eq!(count.bytes_written, data.len() as u64);
        assert_eq!(
            client
                .upload(upload(false, 1, vec![b'!'], None))
                .await
                .unwrap_err()
                .code(),
            tonic::Code::AlreadyExists
        );
        assert_eq!(
            client
                .upload(upload(true, 2, vec![b'!'], None))
                .await
                .unwrap_err()
                .code(),
            tonic::Code::InvalidArgument
        );

        let error = client
            .upload(upload(true, 1, vec![b'!'], Some(vec![0; 32])))
            .await
            .unwrap_err();
        assert_eq!(error.code(), tonic::Code::DataLoss);

        let mut listing = client
            .list_directory(rpc::PathRequest {
                path: directory.clone(),
            })
            .await
            .unwrap()
            .into_inner();
        let entry = listing.message().await.unwrap().unwrap();
        assert_eq!(entry.name, "sample");
        assert_eq!(entry.metadata.unwrap().size, data.len() as u64);
        assert!(listing.message().await.unwrap().is_none());
        let mut download = client
            .download(rpc::DownloadRequest {
                path: path.clone(),
                offset: 10,
                length: Some(123),
            })
            .await
            .unwrap()
            .into_inner();
        assert_eq!(
            download.message().await.unwrap().unwrap().data,
            data[10..133]
        );
        let final_message = download.message().await.unwrap().unwrap();
        assert!(final_message.data.is_empty());
        assert_eq!(
            final_message.sha256.unwrap(),
            Sha256::digest(&data[10..133]).to_vec()
        );
        assert!(download.message().await.unwrap().is_none());

        let destination = Path::new(&directory)
            .join("renamed")
            .to_str()
            .unwrap()
            .to_owned();
        client
            .r#move(rpc::MoveRequest {
                source: path,
                destination: destination.clone(),
                no_replace: true,
            })
            .await
            .unwrap();
        let value = client
            .stat(rpc::PathRequest {
                path: destination.clone(),
            })
            .await
            .unwrap()
            .into_inner();
        assert_eq!(value.kind, rpc::FileKind::File as i32);
        assert_eq!(
            client
                .remove(rpc::RemoveRequest {
                    path: directory.clone(),
                    recursive: false
                })
                .await
                .unwrap_err()
                .code(),
            tonic::Code::FailedPrecondition
        );
        client
            .remove(rpc::RemoveRequest {
                path: destination,
                recursive: false,
            })
            .await
            .unwrap();
        client
            .remove(rpc::RemoveRequest {
                path: directory,
                recursive: false,
            })
            .await
            .unwrap();

        stop.send_replace(true);
        drop(client);
        server.await.unwrap().unwrap();
    }
}
