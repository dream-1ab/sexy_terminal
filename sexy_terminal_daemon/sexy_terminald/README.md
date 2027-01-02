# sexy_terminald

## Platform support and builds

Build from this crate directory. The Linux release targets below link musl statically, so the resulting executable can run on a matching Linux CPU without a host glibc or musl installation.

| Target | CPU | Build |
| --- | --- | --- |
| `x86_64-unknown-linux-musl` | 64-bit Intel or AMD | Static Linux executable |
| `aarch64-unknown-linux-musl` | 64-bit ARM | Static Linux executable |
| `aarch64-apple-darwin` | Apple Silicon | Native development and test target |
| `x86_64-pc-windows-gnu` | 64-bit Intel or AMD | Windows executable, also tested under x64 emulation on Windows 11 ARM64 |

Run `python3 frontend/desktop/tool/build_daemon.py` from the repository root to stage Linux, Windows and native macOS builds for Flutter. Native macOS packaging requires macOS. The staged files in `prebuild_binaries/sexy_terminald/` and `frontend/desktop/assets/daemon-binaries/` stay out of Git.

For a cross-build from macOS or Linux, install [Zig](https://ziglang.org/download/) and run:

```sh
cargo install --locked cargo-zigbuild
rustup target add x86_64-unknown-linux-musl aarch64-unknown-linux-musl x86_64-pc-windows-gnu
cargo zigbuild --release --locked --target x86_64-unknown-linux-musl --target aarch64-unknown-linux-musl --target x86_64-pc-windows-gnu
```

The executables are at `target/<target>/release/sexy_terminald` or `sexy_terminald.exe` for Windows. On Linux, copy the build matching the server's `uname -m`. Terminal sessions require a working Linux PTY device (`/dev/ptmx` and `/dev/pts`) and the shell or program configured for each session.

`sexy_terminald` is the Rust backend for Sexy Terminal. The session owns the PTY and terminal buffer, including bounded scrollback, and keeps processing output while clients are detached. Clients will render a current screen snapshot and subscribe to subsequent updates. Resizing reflows wrapped primary screen lines and scrollback. The alternate screen resizes without reflow so full-screen programs can redraw.

The daemon owns profile loading, process startup and restart, and the session registry. The CLI connects to the daemon over gRPC.

## ACP conversations

The sibling `sexy_terminal_acp` library owns the ACP runtime, gRPC schema, and service implementation. The daemon registers the service and provides the persistent workspace store.

The `sexyterminal.acp.v1.AgentConversations` service runs ACP v1 agents as separate subprocesses. A conversation takes an absolute directory on the daemon host or the daemon user's home directory. List agent-owned sessions with `ListAgentSessions`. Use `AttachAgentSession` and `WatchConversation` to subscribe without starting execution. Multiple clients share the same live transcript and permission requests. `StartAgentSession` and `StopAgentSession` control execution independently of attachments.

`ForkAgentSession` uses ACP v1's optional `session/fork` extension. It returns the new agent session reference or an unsupported reason. Start the resulting session explicitly to chat with it.

Conversation snapshots include ACP initialization and session creation metadata, the latest configuration options, usage, available commands, and the latest successful prompt result when the agent provides them. Metadata updates are streamed separately from transcript replay. Use `SetSessionConfigOption` to change an advertised dropdown or toggle between turns.

`SendPrompt` accepts text, images, audio, resource links, and embedded resources. The daemon checks the agent's advertised prompt capabilities before sending media or embedded resources. Resource links are passed to the agent as URIs. Permission events include the tool call ID, title, kind, status, input, and locations when supplied by the agent.

A workspace agent tab stores its tab ID, agent ID, and agent-issued session ID. The Coding Agents list reads agent-owned sessions through ACP. Closing a view, removing a saved tab, or deleting its workspace preserves the underlying session. After a daemon restart, use Start to load or resume a saved session when the agent supports it. Remove older agent entries that include a name or working directory from the workspace configuration before loading it with this version.

The bundled catalog lists OpenCode and Codex. Install and authenticate the desired agent on the daemon host, then refresh the agent list. Discovery uses the daemon user's PATH. The daemon exposes installation instructions through gRPC and does not run those instructions.

## Workspace profiles

One config file contains all workspace profiles. Each workspace is one frontend window, and its sessions are the tabs in that window. The daemon can run sessions from several workspaces concurrently.

Use `daemon start --config FILE` to select an existing config file. The default is `~/.config/sexy_terminald/workspaces.json` on Unix and `%APPDATA%\sexy_terminald\workspaces.json` on Windows. An absolute `XDG_CONFIG_HOME` overrides the config directory. A missing default file is initialized to an empty list. The daemon saves session changes to the file it loaded.

```json
[
  {
    "name": "dev",
    "sessions": [
      {
        "id": "worker",
        "name": "Worker",
        "program": "./run-worker",
        "working_directory": "/path/to/project",
        "auto_start": true,
        "restart": { "mode": "on_failure", "delay_ms": 1000 }
      },
      {
        "id": "shell",
        "name": "Project shell",
        "startup_input": ["cd ~/project"],
        "auto_start": false
      }
    ]
  },
  {
    "name": "monitoring",
    "sessions": [
      {
        "id": "monitor",
        "name": "Monitor",
        "program": "htop"
      }
    ]
  }
]
```

Each session controls its own startup and restart policy. Omit `program` to use the default shell. Use `args` and `environment` to configure the child process. Each `startup_input` line is sent in order with Enter after spawn. Use a script when a later command needs to wait for an earlier command to finish. Restart modes are `never` (the default), `on_failure`, and `always`.

Workspaces and sessions can each have a `metadata` object, such as `{"colorTheme": "Solarized Dark"}`. Omitted metadata defaults to an empty object. The daemon stores it with the profile and leaves interpretation to clients.

The `List` RPC returns workspace metadata by name and session metadata on each session entry. `UpdateWorkspaceMetadata` and `UpdateSessionMetadata` replace the corresponding object and publish a change notification. Send `{}` to clear an object. An update keeps the running terminal attached.

## Daemon mode

The daemon runs on the host where the terminal processes execute and keeps sessions running when clients disconnect.

```sh
sexy_terminald daemon start
sexy_terminald daemon restart
sexy_terminald daemon stop
sexy_terminald daemon status
```

`daemon start` launches a background process and prints the path to its log file. By default logs go to `$XDG_STATE_HOME/sexy_terminald/daemon.log` or `~/.local/state/sexy_terminald/daemon.log` on Unix, and `%LOCALAPPDATA%\sexy_terminald\daemon.log` on Windows. `daemon serve --config workspaces.json` runs the same server in the foreground and shows errors during startup. `daemon stop` ends running sessions and cancels pending restarts. `daemon restart` reloads the original profile file and starts its auto-start sessions again. Running processes end when the daemon stops.

### Start at user login

Run the command on the daemon host as the account that owns the workspace.

| CLI | TerminalDaemon RPC | Effect |
| --- | --- | --- |
| `sexy_terminald daemon install` | `InstallDaemon(DaemonInstallRequest)` | Stage the current version, register login startup and start the daemon if stopped. |
| `sexy_terminald daemon status` | `GetDaemonLifecycleStatus(Empty)` | Report managed and running versions and paths, startup registration, workspace, log, OS and host architecture. |
| `sexy_terminald daemon uninstall` | `UninstallDaemon(Empty)` | Remove startup registration and stop the daemon and its sessions. Keep binaries, logs and workspace files. |

| Host | Managed binary | Current-user startup |
| --- | --- | --- |
| macOS | `~/.local/share/sexy_terminald/bin/<version>/sexy_terminald` | LaunchAgent in `~/Library/LaunchAgents/com.sexyterminal.daemon.plist` |
| Linux | `~/.local/share/sexy_terminald/bin/<version>/sexy_terminald` | `sexy-terminald.service` in the systemd user manager |
| Windows | `%LOCALAPPDATA%\sexy_terminald\bin\<version>\sexy_terminald.exe` | Task Scheduler logon task `SexyTerminalDaemon-<SID>` |

On Unix, an absolute `XDG_DATA_HOME` replaces `~/.local/share`. Linux requires a running systemd user manager. Windows requires permission to register tasks for the current user. Starting over Windows SSH uses a separate on-demand task so closing SSH leaves the daemon running. Ordinary `daemon start` does not enable login startup.

Installing while a daemon is running keeps its sessions and workspace open. The new executable takes effect at the next login. To activate it sooner, run `daemon restart` with the new executable when it is safe to end the sessions. To register a custom workspace, start with `--config FILE` before installing. A subsequent `daemon stop` leaves login startup enabled and a reinstall retains the registered workspace.

In status, `installed` means the selected managed binary exists. After uninstall it can still be true while `startupRegistration` and `running` are false. A versioned upload alone never enables login startup.

The CLI also works while stopped. The RPCs require a reachable daemon and return `DaemonLifecycleStatus`. Leave `DaemonInstallRequest.executable` unset to install the serving daemon. If supplied, it must be an absolute path to the same binary or a byte-identical copy on that host. Uninstall replies with the intended stopped state as the server drains active RPCs.

## CLI client mode

```sh
sexy_terminald sessions list
sexy_terminald sessions create --name dev/shell
sexy_terminald sessions attach --name dev/shell
sexy_terminald sessions stop --name dev/shell
sexy_terminald sessions restart --name dev/shell
sexy_terminald sessions rm --name dev/shell
```

Use `--name WORKSPACE/SESSION` or pass `--workspace WORKSPACE --name SESSION` separately. Creating a session in a new workspace creates that workspace and saves both to the config file. Use `--program PATH -- ARG ...` with `create` to launch a program instead of the default shell. Press Alt+D (Option+D on macOS) to detach and leave the process running. On macOS, the client also recognizes the `∂` character some terminals send for Option+D. F12 also detaches. Attaching to a configured session that has never started will start it.

Stopping a session cancels its pending automatic restarts and keeps its saved definition. Restarting starts a fresh run from that definition. Existing attachments close when the old run stops. Attach again to view the new run.

## Interactive client

Run `sexy_terminald tui`. Press `n` to choose an existing workspace or create a new one, then enter the session name. Creating the first session saves the new workspace automatically. Press Esc to cancel a prompt. Use the arrow keys and Enter to attach, then Alt+D to return to the browser. Press `s` to stop the selected session or Shift+R to restart it. Select a session and press D or Delete to remove it. Confirming stops its process and removes its saved definition.

## Communication

Tonic listens on `127.0.0.1:9876`. Local clients connect directly. Remote clients can forward a TCP port to the remote loopback listener through SSH. Local processes with access to the port can use the API.

`Attach` is bidirectional. The first client message selects the workspace and session. The server sends a screen snapshot, followed by revisioned updates. It sends a fresh snapshot when the receiver falls behind or a new PTY run begins. A closed attachment only disconnects that client. Attached clients currently share input and terminal dimensions.

## Filesystem API

The daemon exposes `sexyterminal.filesystem.v1.FileSystem` on the same gRPC listener as the session API. Flutter can generate a client from [filesystem.proto](proto/filesystem.proto) and use the same SSH tunnel for remote files.

- `Locations` returns the home and working directories. `ListDirectory` streams entries in filesystem order. `Stat` returns metadata for a path.
- `CreateDirectory` can create missing parents. `Move` uses the host's rename semantics, including destination replacement where supported. `Remove` requires `recursive: true` to remove a nonempty directory.
- `Download` streams a regular file with an optional byte range. `Upload` takes a header followed by data messages of up to 64 KiB. The parent directory must exist. An upload replaces an existing destination only when `overwrite` is set. The server publishes the destination after receiving the full upload and checking its declared size, if supplied.

Paths are absolute UTF-8 paths on the daemon host. Directory listing skips names that cannot be represented as UTF-8. Metadata identifies symbolic links, and removal of a symbolic link removes the link itself. File operations run with the daemon user's filesystem permissions.

Uploads use a uniquely named `.part` file in the destination directory. Include the expected SHA-256 in the upload header as 32 raw bytes to have the daemon verify the content before renaming. A checksum mismatch returns `DATA_LOSS` and leaves any existing destination intact.

For a full download, the client should write data chunks to a uniquely named local `.part` file beside the intended destination and hash the bytes as they arrive. The final message contains the daemon's SHA-256 digest for the streamed bytes, including for empty files. Require that message, a matching checksum, and successful RPC completion before flushing, closing, and renaming the file. For a ranged download, the digest covers only that range.

## System monitoring API

Select **System Monitor** in the TUI session list and press Enter to view CPU and memory history, GPU information, and top processes. Each GPU has side-by-side utilization and VRAM history charts. Use the arrow keys to scroll through GPUs when they do not all fit. Press Esc or q to return.

[monitoring.proto](proto/monitoring.proto) defines the read-only `sexyterminal.monitoring.v1.SystemMonitor` service. Use `GetSnapshot` for the latest reading or `Watch` for a live stream over the daemon's existing gRPC connection. The daemon samples once per second and skips stale readings for slow clients.

CPU usage is a percentage. Memory values are in bytes. Set `include_processes` to receive up to 512 processes ordered by CPU usage, then resident memory. The response reports the total process count and whether the included list was truncated. The Linux GNU build uses NVML to report NVIDIA GPU utilization, VRAM, temperature, and power when the NVIDIA driver exposes them. It loads the driver library at runtime. When NVML is unavailable, including in static musl builds, the daemon tries `nvidia-smi` on the host PATH. Windows builds also use `nvidia-smi` on PATH. The command requires a working NVIDIA driver.

Use `GetHardwareInfo` for logical CPU inventory, CPU model and vendor where reported, physical core count, and total installed memory as reported by the OS. The response can represent multiple GPUs and memory modules. On macOS, Metal supplies GPU names, registry IDs, and unified-memory status. On Linux, NVML or the `nvidia-smi` fallback supplies NVIDIA device inventory. macOS live GPU metrics and RAM module inventory are currently unavailable.
