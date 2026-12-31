use std::path::PathBuf;

mod client;
mod lifecycle;
#[cfg(windows)]
mod scheduler;
mod server;

mod rpc {
    tonic::include_proto!("sexyterminal.v1");
}

mod monitoring_rpc {
    tonic::include_proto!("sexyterminal.monitoring.v1");
}

const VERSION: &str = env!("CARGO_PKG_VERSION");
const ADDRESS: &str = "127.0.0.1:9876";
type Result<T> = std::result::Result<T, Box<dyn std::error::Error + Send + Sync>>;

#[tokio::main]
async fn main() -> Result<()> {
    let args: Vec<_> = std::env::args().skip(1).collect();
    if matches!(args.as_slice(), [flag] if flag == "--version" || flag == "-V") {
        println!("sexy_terminald {VERSION}");
        return Ok(());
    }
    if args.is_empty() || matches!(args[0].as_str(), "-h" | "--help") {
        println!(
            "sexy_terminald daemon <start|serve> [--config FILE]\n\
                  sexy_terminald daemon <install|uninstall|status|stop|restart>\n\
                  sexy_terminald relay\n\
                  sexy_terminald tui\n\
                  sexy_terminald sessions list\n\
                  sexy_terminald sessions <create|attach|stop|restart|rm> --name WORKSPACE/SESSION"
        );
        return Ok(());
    }
    match args.as_slice() {
        [mode, action, rest @ ..] if mode == "daemon" && action == "serve" => {
            server::serve(profile_path(rest)?).await
        }
        [mode, action, rest @ ..] if mode == "daemon" && action == "start" => {
            client::start(profile_path(rest)?).await
        }
        [mode, action] if mode == "daemon" && action == "install" => lifecycle::Lifecycle::Local
            .install(None)
            .await
            .map(|status| {
                println!("Installed executable: {}", status.installed_executable);
            }),
        [mode, action] if mode == "daemon" && action == "uninstall" => {
            lifecycle::Lifecycle::Local.uninstall().await.map(|_| {
                println!("Daemon stopped and startup registration removed.");
            })
        }
        [mode, action] if mode == "daemon" && action == "status" => {
            let status = lifecycle::Lifecycle::Local.status().await?;
            print_status(&status);
            Ok(())
        }
        [mode, action] if mode == "daemon" && action == "stop" => client::stop().await.map(|_| ()),
        [mode, action] if mode == "daemon" && action == "restart" => {
            let profiles = client::stop().await?;
            client::start(Some(PathBuf::from(
                profiles.ok_or("The daemon did not report a config file")?,
            )))
            .await
        }
        [mode] if mode == "relay" => client::relay::run(),
        [mode] if mode == "tui" => client::tui::run().await,
        [mode, rest @ ..] if mode == "sessions" => client::sessions(rest).await,
        _ => Err("Unknown command. See --help.".into()),
    }
}

fn profile_path(args: &[String]) -> Result<Option<PathBuf>> {
    match args {
        [] => Ok(None),
        [flag, path] if flag == "--config" => Ok(Some(std::fs::canonicalize(path)?)),
        _ => Err("Expected --config FILE".into()),
    }
}

fn print_status(status: &rpc::DaemonLifecycleStatus) {
    println!("installed: {}", status.installed);
    println!("installedExecutable: {}", status.installed_executable);
    println!("installedVersion: {}", status.installed_version);
    println!("startupRegistration: {}", status.startup_registered);
    println!("startupMechanism: {}", status.startup_mechanism);
    println!("running: {}", status.running);
    println!("runningExecutable: {}", status.running_executable);
    println!("runningVersion: {}", status.running_version);
    println!("workspaceConfig: {}", status.workspace_config);
    println!("logPath: {}", status.log_path);
    println!("hostOperatingSystem: {}", status.host_operating_system);
    println!("hostArchitecture: {}", status.host_architecture);
}
