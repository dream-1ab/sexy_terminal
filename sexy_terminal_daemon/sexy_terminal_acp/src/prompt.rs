use agent_client_protocol::v1::schema::ContentBlock;
use base64::{Engine, engine::general_purpose::STANDARD};
use prost::Message;
use serde_json::json;
use tonic::Status;

use crate::rpc::{self, prompt_content::Block, prompt_embedded_resource::Data};

pub struct Prompt {
    pub(crate) blocks: Vec<ContentBlock>,
    pub(crate) text: String,
    pub(crate) attachments: Vec<String>,
}

impl Prompt {
    pub fn from_request(
        request: rpc::SendPromptRequest,
        capabilities: &rpc::PromptCapabilities,
    ) -> Result<Self, Status> {
        if request.encoded_len() > 1024 * 1024 || request.content.len() > 32 {
            return Err(Status::resource_exhausted(
                "ACP prompts allow up to 1 MiB and 32 content blocks",
            ));
        }
        let mut prompt = Self {
            blocks: Vec::new(),
            text: String::new(),
            attachments: Vec::new(),
        };
        if !request.text.trim().is_empty() {
            prompt.push(Block::Text(request.text), capabilities)?;
        }
        for part in request.content {
            prompt.push(
                part.block
                    .ok_or_else(|| Status::invalid_argument("Missing ACP content block"))?,
                capabilities,
            )?;
        }
        if prompt.blocks.is_empty() || prompt.text.len() > 128 * 1024 {
            return Err(Status::invalid_argument(
                "Provide content and no more than 128 KiB of prompt text",
            ));
        }
        Ok(prompt)
    }

    fn push(&mut self, block: Block, caps: &rpc::PromptCapabilities) -> Result<(), Status> {
        let wire = match block {
            Block::Text(text) => {
                if text.trim().is_empty() {
                    return Ok(());
                }
                if !self.text.is_empty() {
                    self.text.push('\n');
                }
                self.text.push_str(&text);
                json!({"type":"text", "text":text})
            }
            Block::Image(media) => self.media(media, "image", caps.image)?,
            Block::Audio(media) => self.media(media, "audio", caps.audio)?,
            Block::ResourceLink(link) => {
                require_uri(&link.uri)?;
                if link.name.trim().is_empty() || link.size.is_some_and(|size| size < 0) {
                    return Err(Status::invalid_argument(
                        "Provide a resource name and valid size",
                    ));
                }
                self.attachments.push(link.name.clone());
                json!({"type":"resource_link", "uri":link.uri, "name":link.name, "mimeType":link.mime_type, "size":link.size, "description":link.description})
            }
            Block::Resource(resource) => {
                if !caps.embedded_context {
                    return Err(Status::failed_precondition(
                        "Agent does not support embedded resources",
                    ));
                }
                require_uri(&resource.uri)?;
                self.attachments.push(resource.uri.clone());
                let mut wire = json!({"uri":resource.uri, "mimeType":resource.mime_type});
                match resource.data {
                    Some(Data::Text(text)) => wire["text"] = json!(text),
                    Some(Data::Blob(blob)) => wire["blob"] = json!(STANDARD.encode(blob)),
                    None => return Err(Status::invalid_argument("Provide embedded resource data")),
                }
                json!({"type":"resource", "resource":wire})
            }
        };
        self.blocks.push(
            serde_json::from_value(wire)
                .map_err(|_| Status::invalid_argument("Invalid ACP content block"))?,
        );
        Ok(())
    }

    fn media(
        &mut self,
        media: rpc::PromptMedia,
        kind: &str,
        supported: bool,
    ) -> Result<serde_json::Value, Status> {
        if !supported {
            return Err(Status::failed_precondition(format!(
                "Agent does not support {kind} prompts"
            )));
        }
        let valid_mime = media
            .mime_type
            .split_once('/')
            .is_some_and(|(prefix, subtype)| {
                prefix == kind
                    && !subtype.is_empty()
                    && subtype
                        .bytes()
                        .all(|b| b.is_ascii_alphanumeric() || b".+-_".contains(&b))
            });
        if media.data.is_empty() || !valid_mime {
            return Err(Status::invalid_argument(format!(
                "Provide {kind} bytes and a valid {kind} MIME type"
            )));
        }
        self.attachments.push(if media.name.is_empty() {
            media.mime_type.clone()
        } else {
            media.name
        });
        Ok(json!({"type":kind, "data":STANDARD.encode(media.data), "mimeType":media.mime_type}))
    }
}

fn require_uri(uri: &str) -> Result<(), Status> {
    if !uri.split_once(':').is_some_and(|(scheme, resource)| {
        scheme
            .as_bytes()
            .first()
            .is_some_and(u8::is_ascii_alphabetic)
            && scheme
                .bytes()
                .all(|b| b.is_ascii_alphanumeric() || b"+-.".contains(&b))
            && !resource.is_empty()
            && !resource.chars().any(char::is_whitespace)
    }) {
        return Err(Status::invalid_argument("Provide an absolute resource URI"));
    }
    Ok(())
}
