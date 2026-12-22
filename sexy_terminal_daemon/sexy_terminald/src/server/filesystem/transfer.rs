use std::{io, path::PathBuf};

use sha2::{Digest, Sha256};
use tokio::{
    fs,
    io::{AsyncReadExt, AsyncWriteExt},
    sync::mpsc,
};
use tonic::{Status, Streaming};

use super::{rpc, status, target};

pub(super) const CHUNK_SIZE: usize = 64 * 1024;

pub(super) async fn send_download(
    mut file: tokio::io::Take<fs::File>,
    tx: &mpsc::Sender<Result<rpc::FileChunk, Status>>,
) {
    let mut checksum = Sha256::new();
    let mut buffer = vec![0; CHUNK_SIZE];
    while file.limit() != 0 {
        let result = match file.read(&mut buffer).await {
            Ok(0) => Err(Status::data_loss("File was truncated during download")),
            Ok(size) => {
                checksum.update(&buffer[..size]);
                Ok(rpc::FileChunk {
                    data: buffer[..size].to_vec(),
                    sha256: None,
                })
            }
            Err(error) => Err(status(error)),
        };
        let failed = result.is_err();
        if tx.send(result).await.is_err() || failed {
            return;
        }
    }
    let _ = tx
        .send(Ok(rpc::FileChunk {
            data: Vec::new(),
            sha256: Some(checksum.finalize().to_vec()),
        }))
        .await;
}

pub(super) async fn upload(
    mut incoming: Streaming<rpc::UploadRequest>,
) -> Result<rpc::UploadResponse, Status> {
    let Some(rpc::upload_request::Part::Header(header)) =
        incoming.message().await?.and_then(|message| message.part)
    else {
        return Err(Status::invalid_argument(
            "The first upload message must be a header",
        ));
    };
    let expected: Option<[u8; 32]> = header
        .sha256
        .map(|digest| {
            digest
                .try_into()
                .map_err(|_| Status::invalid_argument("SHA-256 must contain 32 bytes"))
        })
        .transpose()?;
    let mut checksum = expected.map(|_| Sha256::new());
    let path = target(&header.path)?.to_path_buf();
    let parent = path.parent().unwrap();
    let temporary = tempfile::Builder::new()
        .prefix(".sexy-terminal-upload-")
        .suffix(".part")
        .tempfile_in(parent)
        .map_err(status)?;
    let mut file = fs::File::from_std(temporary.reopen().map_err(status)?);
    let mut bytes_written = 0_u64;
    while let Some(message) = incoming.message().await? {
        let Some(rpc::upload_request::Part::Data(data)) = message.part else {
            return Err(Status::invalid_argument("Expected upload data"));
        };
        if data.len() > CHUNK_SIZE {
            return Err(Status::invalid_argument(
                "Upload chunks must be at most 65536 bytes",
            ));
        }
        bytes_written = bytes_written
            .checked_add(data.len() as u64)
            .ok_or_else(|| Status::out_of_range("Upload size overflow"))?;
        if header.size.is_some_and(|size| bytes_written > size) {
            return Err(Status::invalid_argument("Upload exceeds declared size"));
        }
        file.write_all(&data).await.map_err(status)?;
        if let Some(checksum) = &mut checksum {
            checksum.update(&data);
        }
    }
    if header.size.is_some_and(|size| size != bytes_written) {
        return Err(Status::invalid_argument(
            "Upload did not match declared size",
        ));
    }
    if let Some((expected, checksum)) = expected.zip(checksum) {
        let actual: [u8; 32] = checksum.finalize().into();
        if actual != expected {
            return Err(Status::data_loss("Upload SHA-256 checksum mismatch"));
        }
    }
    file.sync_all().await.map_err(status)?;
    drop(file);
    publish(temporary, path, header.overwrite).await?;
    Ok(rpc::UploadResponse { bytes_written })
}

async fn publish(
    temporary: tempfile::NamedTempFile,
    path: PathBuf,
    overwrite: bool,
) -> Result<(), Status> {
    tokio::task::spawn_blocking(move || {
        let result = if overwrite {
            temporary.persist(path)
        } else {
            temporary.persist_noclobber(path)
        };
        result.map(|_| ()).map_err(|error| status(error.error))
    })
    .await
    .map_err(|error| Status::internal(error.to_string()))?
}
