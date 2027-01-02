# Sexy Terminal desktop client

Flutter connects to the Rust daemon through a stdio relay. The daemon runs terminal processes and maintains screen state. Flutter renders the daemon’s styled screen updates and forwards keyboard input and viewport size.

The launcher adds a Localhost connection automatically when you have no saved local connection. It starts the local daemon if needed. For development, build the daemon with `cargo build` in `sexy_terminal_daemon/sexy_terminald`. For an installed app, place the daemon beside the app executable or on its PATH. Use **Add connection** to configure additional connections. Provide the path to an executable that supports `sexy_terminald relay`. For SSH, enter a host alias or `user@host`. The SSH host must already work with noninteractive OpenSSH authentication. The launcher groups workspace windows and their tabs by connection.

Profiles belong to the daemon. Use **Session settings** in a tab to edit its saved startup and restart options. Scroll inside the terminal pane to browse its retained primary buffer locally. Closing a workspace window detaches its streams and leaves the sessions running.

## Daemon builds and SSH setup

Run `python3 frontend/desktop/tool/build_daemon.py` from the repository root before packaging Flutter. The script uses Zig and `cargo-zigbuild` for the Linux musl and Windows builds and builds the native macOS daemon when run on macOS. It stages the outputs in `frontend/desktop/assets/daemon-binaries/` for bundling and keeps standalone copies in `prebuild_binaries/sexy_terminald/`.

For a Linux ARM64 test build, run `python3 frontend/desktop/tool/build_daemon.py --platform linux-arm64`. A single-platform build updates the selected binary, the desktop manifest, and the desktop app version. Build all platforms before packaging a release.

Flutter extracts the appropriate bundled binary to `daemon-binaries/<version>/<build-name>` under its application-support directory on demand. A content check allows the same file to be reused across connections. For signed macOS releases, sign the native daemon before packaging the asset and verify that it launches after extraction.

In **Add connection → SSH**, the daemon executable path is optional. The app checks the supplied executable, the managed version and the host PATH with `--version`. If no matching executable is available on a supported Linux or Windows host, setup asks before uploading a build. It checks the staged file’s length and version. SSH and [daemon install](../../sexy_terminal_daemon/sexy_terminald/README.md#start-at-user-login) share these host paths.

- Linux uses `~/.local/share/sexy_terminald/bin/<version>/sexy_terminald`. An absolute `XDG_DATA_HOME` replaces `~/.local/share`. The same managed path is probed on macOS, where the binary must already be present.
- Windows uses `%LOCALAPPDATA%\sexy_terminald\bin\<version>\sexy_terminald.exe`. Starting over SSH requires permission to run a scheduled task as the current user.

Setup uses the executable's `relay` command to check gRPC and starts a stopped daemon as needed. Uploading a build does not register login startup. If an older daemon is still running, restart it with the updated executable when it is safe to end the running sessions.

## Known issues

- If Windows OpenSSH cannot upload the binary, copy the matching `sexy_terminald-windows-x86_64.exe` to the managed path above, rename it to `sexy_terminald.exe`, and verify its version with `--version`.

## Development

From `frontend/desktop/`, run `fvm flutter pub get`, `fvm flutter run -d macos`, and `fvm flutter test`. To regenerate Dart gRPC bindings, install `protoc` and activate Dart's `protoc_plugin`. From the repository root run:

```sh
bash frontend/desktop/tool/generate_proto.sh
```

Set `PROTOC` to the compiler path if it is outside PATH.
