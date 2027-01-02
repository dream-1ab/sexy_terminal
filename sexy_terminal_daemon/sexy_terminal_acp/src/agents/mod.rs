use std::{
    collections::BTreeMap,
    env,
    ffi::{OsStr, OsString},
    path::{Path, PathBuf},
};

use serde::Deserialize;

pub(crate) mod shell_environment;

pub type AgentEnvironment = BTreeMap<OsString, OsString>;

#[derive(Deserialize)]
struct Catalog {
    schema_version: u32,
    agents: Vec<AgentDescriptor>,
}

#[derive(Deserialize)]
pub struct AgentDescriptor {
    pub id: String,
    pub name: String,
    platforms: Vec<String>,
    program: String,
    #[serde(default)]
    environment: BTreeMap<String, String>,
    home_program: Option<PathBuf>,
    args: Vec<String>,
    pub install_instructions: Vec<String>,
    pub setup_url: String,
}

pub struct AgentLaunch {
    pub executable: PathBuf,
    pub args: Vec<String>,
    pub environment: AgentEnvironment,
}

pub enum AgentAvailability {
    Ready(AgentLaunch),
    Missing,
    UnsupportedPlatform,
}

pub trait IAgent: Send + Sync {
    fn descriptor(&self) -> &AgentDescriptor;
    fn resolve_launch(&self, environment: &AgentEnvironment) -> AgentAvailability;
}

struct CatalogAgent(AgentDescriptor);

impl IAgent for CatalogAgent {
    fn descriptor(&self) -> &AgentDescriptor {
        &self.0
    }

    fn resolve_launch(&self, environment: &AgentEnvironment) -> AgentAvailability {
        if !self.0.platforms.iter().any(|os| os == env::consts::OS) {
            return AgentAvailability::UnsupportedPlatform;
        }
        if self.0.program.is_empty() {
            return AgentAvailability::Missing;
        }
        #[cfg(unix)]
        let home = env::var_os("HOME");
        #[cfg(windows)]
        let home = env::var_os("USERPROFILE");
        let preferred = home
            .as_deref()
            .and_then(|home| home_executable(Path::new(home), self.0.home_program.as_deref()));
        match preferred.or_else(|| {
            environment
                .get(OsStr::new("PATH"))
                .and_then(|path| resolve(&self.0.program, path))
        }) {
            Some(executable) => AgentAvailability::Ready(AgentLaunch {
                executable,
                args: self.0.args.clone(),
                environment: environment
                    .iter()
                    .map(|(key, value)| (key.clone(), value.clone()))
                    .chain(
                        self.0
                            .environment
                            .iter()
                            .map(|(key, value)| (key.into(), value.into())),
                    )
                    .collect(),
            }),
            None => AgentAvailability::Missing,
        }
    }
}

#[derive(Deserialize)]
struct Registry {
    agents: Vec<RegistryAgent>,
}

#[derive(Deserialize)]
struct RegistryAgent {
    id: String,
    name: String,
    repository: Option<String>,
    website: Option<String>,
    distribution: Distribution,
}

#[derive(Default, Deserialize)]
struct Distribution {
    #[serde(default)]
    binary: BTreeMap<String, BinaryDistribution>,
    npx: Option<PackageDistribution>,
    uvx: Option<PackageDistribution>,
}

#[derive(Deserialize)]
struct BinaryDistribution {
    cmd: String,
    #[serde(default)]
    args: Vec<String>,
    #[serde(default)]
    env: BTreeMap<String, String>,
}

#[derive(Deserialize)]
struct PackageDistribution {
    package: String,
}

impl RegistryAgent {
    fn descriptor(self) -> AgentDescriptor {
        let os = if env::consts::OS == "macos" {
            "darwin"
        } else {
            env::consts::OS
        };
        let target = format!("{os}-{}", env::consts::ARCH);
        let binary = self.distribution.binary.get(&target);
        let compatible =
            binary.is_some() || self.distribution.npx.is_some() || self.distribution.uvx.is_some();
        let mut install_instructions = vec![format!(
            "Install {} on the daemon host using its installation guide.",
            self.name,
        )];
        if let Some(package) = &self.distribution.npx {
            install_instructions.push(format!("Node.js package: {}", package.package));
        }
        if let Some(package) = self.distribution.uvx {
            install_instructions.push(format!("Python package: {}", package.package));
        }
        let program = binary
            .and_then(|build| build.cmd.rsplit(['/', '\\']).next())
            .or_else(|| {
                // A global npm install commonly exposes a command named after
                // the unscoped package. Resolve the installed command on PATH.
                let package = &self.distribution.npx.as_ref()?.package;
                let name = package.rsplit('/').next()?.split('@').next()?;
                Some(name)
            })
            .unwrap_or_default();
        #[cfg(windows)]
        let program = program.strip_suffix(".exe").unwrap_or(program);
        AgentDescriptor {
            id: self.id,
            name: self.name,
            platforms: if compatible {
                vec![env::consts::OS.into()]
            } else {
                vec![]
            },
            program: program.to_owned(),
            home_program: None,
            args: binary.map(|build| build.args.clone()).unwrap_or_default(),
            environment: binary.map(|build| build.env.clone()).unwrap_or_default(),
            install_instructions,
            setup_url: self
                .website
                .or(self.repository)
                .unwrap_or_else(|| "https://agentclientprotocol.com/get-started/registry".into()),
        }
    }
}

pub fn bundled() -> crate::Result<Vec<Box<dyn IAgent>>> {
    let catalog: Catalog = serde_json::from_str(include_str!("../agents.json"))?;
    if catalog.schema_version != 1 {
        return Err("Unsupported bundled ACP catalog version".into());
    }
    let registry: Registry = serde_json::from_str(include_str!("../registry.json"))?;
    let agents = catalog.agents.into_iter().chain(
        registry
            .agents
            .into_iter()
            .filter(|agent| !matches!(agent.id.as_str(), "opencode" | "codex-acp" | "opencode-v2"))
            .map(RegistryAgent::descriptor),
    );
    Ok(agents
        .map(|agent| Box::new(CatalogAgent(agent)) as Box<dyn IAgent>)
        .collect())
}

impl AgentLaunch {
    pub fn into_agent(self) -> agent_client_protocol::AcpAgent {
        agent_client_protocol::AcpAgent::new(
            agent_client_protocol::AcpAgentConfig::new(self.executable)
                .args(self.args)
                .envs(self.environment.into_iter().filter_map(|(key, value)| {
                    Some((key.into_string().ok()?, value.into_string().ok()?))
                })),
        )
    }
}

fn home_executable(home: &Path, program: Option<&Path>) -> Option<PathBuf> {
    let program = program?;
    if !home.is_absolute() || !program.is_relative() {
        return None;
    }
    #[cfg(windows)]
    let program = program.with_extension("exe");
    let path = home.join(program);
    executable(&path).then_some(path)
}

fn resolve(program: &str, path: &OsStr) -> Option<PathBuf> {
    env::split_paths(path)
        .filter(|directory| directory.is_absolute())
        .find_map(|directory| {
            #[cfg(windows)]
            let candidates =
                [".exe", ".cmd", ".bat"].map(|ext| directory.join(format!("{program}{ext}")));
            #[cfg(unix)]
            let candidates = [directory.join(program)];

            candidates.into_iter().find(|path| executable(path))
        })
}

fn executable(path: &Path) -> bool {
    let Ok(metadata) = path.metadata() else {
        return false;
    };
    #[cfg(unix)]
    {
        use std::os::unix::fs::PermissionsExt;
        metadata.is_file() && metadata.permissions().mode() & 0o111 != 0
    }
    #[cfg(windows)]
    metadata.is_file()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn discovers_installed_npm_adapter_from_registry() -> crate::Result<()> {
        let directory = tempfile::tempdir()?;
        let command = directory.path().join(if cfg!(windows) {
            "pi-acp.cmd"
        } else {
            "pi-acp"
        });
        std::fs::write(&command, [])?;
        #[cfg(unix)]
        {
            use std::os::unix::fs::PermissionsExt;
            std::fs::set_permissions(&command, std::fs::Permissions::from_mode(0o700))?;
        }
        let agent = bundled()?
            .into_iter()
            .find(|agent| agent.descriptor().id == "pi-acp")
            .unwrap();
        assert!(matches!(
            agent.resolve_launch(&AgentEnvironment::new()),
            AgentAvailability::Missing
        ));
        let environment =
            AgentEnvironment::from([("PATH".into(), directory.path().as_os_str().into())]);
        assert!(
            matches!(agent.resolve_launch(&environment), AgentAvailability::Ready(launch) if launch.executable == command)
        );
        Ok(())
    }

    #[test]
    fn detects_catalog_program_on_daemon_path() -> crate::Result<()> {
        let directory = tempfile::tempdir()?;
        #[cfg(unix)]
        let program = directory.path().join("opencode");
        #[cfg(windows)]
        let program = directory.path().join("opencode.exe");
        assert!(resolve("opencode", directory.path().as_os_str()).is_none());
        std::fs::write(&program, [])?;
        #[cfg(unix)]
        {
            use std::os::unix::fs::PermissionsExt;
            assert!(resolve("opencode", directory.path().as_os_str()).is_none());
            std::fs::set_permissions(&program, std::fs::Permissions::from_mode(0o700))?;
        }
        assert_eq!(
            home_executable(directory.path(), Some(Path::new("opencode"))),
            Some(program.clone())
        );
        assert_eq!(
            resolve("opencode", directory.path().as_os_str()),
            Some(program)
        );
        let agents = bundled()?;
        let ids: Vec<_> = agents
            .iter()
            .map(|agent| agent.descriptor().id.as_str())
            .collect();
        assert!(ids.len() > 2);
        assert!(ids.contains(&"opencode") && ids.contains(&"codex") && ids.contains(&"claude-acp"));
        assert!(!ids.contains(&"codex-acp"));
        assert_eq!(
            ids.iter().collect::<std::collections::BTreeSet<_>>().len(),
            ids.len()
        );
        Ok(())
    }
}
