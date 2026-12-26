use std::{
    collections::{BTreeMap, HashSet},
    io,
    path::PathBuf,
};

use portable_pty::CommandBuilder;
use serde::{Deserialize, Serialize};

pub type Metadata = serde_json::Map<String, serde_json::Value>;

#[derive(Clone, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct WorkspaceProfile {
    pub name: String,
    pub sessions: Vec<SessionProfile>,
    #[serde(default, skip_serializing_if = "Metadata::is_empty")]
    pub metadata: Metadata,
}

#[derive(Clone, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct SessionProfile {
    pub id: String,
    pub name: String,
    pub program: Option<String>,
    #[serde(default)]
    pub args: Vec<String>,
    pub working_directory: Option<PathBuf>,
    #[serde(default)]
    pub environment: BTreeMap<String, String>,
    #[serde(default)]
    pub startup_input: Vec<String>,
    #[serde(default)]
    pub auto_start: bool,
    #[serde(default)]
    pub restart: RestartPolicy,
    #[serde(default, skip_serializing_if = "Metadata::is_empty")]
    pub metadata: Metadata,
}

#[derive(Clone, Default, Deserialize, Serialize)]
#[serde(tag = "mode", rename_all = "snake_case", deny_unknown_fields)]
pub enum RestartPolicy {
    #[default]
    Never,
    OnFailure {
        delay_ms: u64,
    },
    Always {
        delay_ms: u64,
    },
}

impl RestartPolicy {
    pub fn delay(&self, success: bool) -> Option<std::time::Duration> {
        match *self {
            Self::OnFailure { delay_ms } if !success => {
                Some(std::time::Duration::from_millis(delay_ms))
            }
            Self::Always { delay_ms } => Some(std::time::Duration::from_millis(delay_ms)),
            _ => None,
        }
    }
}

impl SessionProfile {
    pub fn command(&self) -> CommandBuilder {
        let mut command = if cfg!(unix) && self.program.is_none() && self.args.is_empty() {
            // portable-pty starts the user's default Unix shell with login argv[0].
            CommandBuilder::new_default_prog()
        } else {
            let program = self
                .program
                .clone()
                .unwrap_or_else(super::terminal_connection::get_default_shell);
            let mut command = CommandBuilder::new(program);
            command.args(&self.args);
            command
        };
        command.env("TERM", "xterm-256color");
        for (key, value) in &self.environment {
            command.env(key, value);
        }
        if let Some(directory) = &self.working_directory {
            command.cwd(directory);
        }
        command
    }
}

pub fn load(path: &std::path::Path) -> io::Result<Vec<WorkspaceProfile>> {
    let profiles: Vec<WorkspaceProfile> = serde_json::from_reader(std::fs::File::open(path)?)
        .map_err(|err| io::Error::new(io::ErrorKind::InvalidData, err))?;
    let mut workspaces = HashSet::new();
    for workspace in &profiles {
        let mut names = HashSet::new();
        let mut ids = HashSet::new();
        if workspace.name.trim().is_empty() || !workspaces.insert(&workspace.name) {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "Workspace names must be nonempty and unique",
            ));
        }
        for session in &workspace.sessions {
            if session.name.trim().is_empty()
                || session.id.trim().is_empty()
                || !names.insert(&session.name)
                || !ids.insert(&session.id)
            {
                return Err(io::Error::new(
                    io::ErrorKind::InvalidData,
                    format!(
                        "Session names and IDs must be nonempty and unique in workspace '{}'",
                        workspace.name
                    ),
                ));
            }
            if session
                .startup_input
                .iter()
                .any(|line| line.contains(['\r', '\n']))
            {
                return Err(io::Error::new(
                    io::ErrorKind::InvalidData,
                    format!(
                        "Startup input entries must be single lines in session '{}'",
                        session.name
                    ),
                ));
            }
        }
    }
    Ok(profiles)
}

pub fn load_standard_config() -> io::Result<(PathBuf, Vec<WorkspaceProfile>)> {
    let root = std::env::var_os("XDG_CONFIG_HOME")
        .map(PathBuf::from)
        .filter(|path| path.is_absolute())
        .or_else(|| std::env::var_os("HOME").map(|home| PathBuf::from(home).join(".config")))
        .or_else(|| std::env::var_os("APPDATA").map(PathBuf::from))
        .ok_or_else(|| {
            io::Error::new(io::ErrorKind::NotFound, "Cannot determine config directory")
        })?;
    let path = root.join("sexy_terminald").join("workspaces.json");
    let workspaces = match load(&path) {
        Ok(workspaces) => workspaces,
        Err(error) if error.kind() == io::ErrorKind::NotFound => {
            save(&path, &[])?;
            Vec::new()
        }
        Err(error) => return Err(error),
    };
    Ok((path, workspaces))
}

pub fn save(path: &std::path::Path, profiles: &[WorkspaceProfile]) -> io::Result<()> {
    let directory = path.parent().expect("Profile path has a parent");
    std::fs::create_dir_all(directory)?;
    let mut file = tempfile::NamedTempFile::new_in(directory)?;
    serde_json::to_writer_pretty(file.as_file_mut(), profiles)?;
    file.as_file().sync_all()?;
    file.persist(path).map_err(|error| error.error)?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn saves_and_reloads_multiple_workspaces() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("workspaces.json");

        let session: SessionProfile =
            serde_json::from_str(r#"{"id":"shell","name":"Shell","args":["-l"]}"#).unwrap();
        save(
            &path,
            &[
                WorkspaceProfile {
                    name: "operations".into(),
                    sessions: vec![session.clone()],
                    metadata: Metadata::new(),
                },
                WorkspaceProfile {
                    name: "dev".into(),
                    sessions: vec![session],
                    metadata: Metadata::new(),
                },
            ],
        )
        .unwrap();
        let workspaces = load(&path).unwrap();
        assert_eq!(workspaces.len(), 2);
        assert_eq!(workspaces[1].name, "dev");
        assert_eq!(workspaces[1].sessions[0].name, "Shell");
        assert_eq!(workspaces[0].sessions[0].args, ["-l"]);
    }
}
