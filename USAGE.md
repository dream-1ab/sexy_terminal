# Usage

## SSH connections

SSH setup can upload a matching daemon to a Linux or Windows host with your approval. On Windows, background startup over SSH requires permission to create a task in Task Scheduler. Closing SSH leaves the daemon and terminal sessions running.

## Start the daemon at login

Run `sexy_terminald daemon install` on the host as the user who owns the workspace. This registers login startup and starts the daemon if needed. Use `sexy_terminald daemon status` to check which executable is running and which version is registered for the next login.

Use `sexy_terminald daemon stop` to stop the current sessions while keeping login startup enabled. Use `sexy_terminald daemon uninstall` to stop sessions and remove login startup. Uninstall keeps your workspace files and the versioned binary. See the [daemon guide](sexy_terminal_daemon/sexy_terminald/README.md#start-at-user-login) for paths and platform requirements.

## Workspace profiles

A workspace profile is a named configuration for one project or workflow. It stores the dock layout and the terminal sessions that should be opened when the profile starts.

Each session can define:

- Display name
- Tab color
- Shell executable
- Initial working directory
- Startup commands
- Restart behavior

For example, a model-training profile can open terminals for Codex, a training script, TensorBoard, and a GPU monitor, each with its own directory and startup command.

## Startup commands

Startup commands are entered into the session shell after it starts. This supports workflows that require several interactive steps:

```text
ssh gpu-server
cd ~/projects/model
source .venv/bin/activate
tensorboard --logdir runs
```

Commands use the normal local shell, so SSH login, directory changes, virtual-environment activation, and interactive command-line tools follow the same input path as normal typing.

This makes it easy to prepare remote-development workflows, such as connecting to a GPU server, starting a training job, and opening monitoring tools across several sessions.

## Session management

Terminal sessions can be restarted when a process or SSH connection gets stuck. Dock-level startup commands can also prepare a complete multi-terminal workflow when a workspace opens.
