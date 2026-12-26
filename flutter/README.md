# Sexy Terminal desktop client

Flutter connects to the Rust daemon through a stdio relay. The daemon runs terminal processes and maintains screen state. Flutter renders the daemon’s styled screen updates and forwards keyboard input and viewport size.

The launcher adds a Localhost connection automatically when you have no saved local connection. It starts the local daemon if needed. For development, build the daemon with `cargo build` in `sexy_terminal_daemon/sexy_terminald`. For an installed app, place the daemon beside the app executable or on its PATH. Use **Add connection** to configure additional connections. Provide the path to an executable that supports `sexy_terminald relay`. For SSH, enter a host alias or `user@host`. The SSH host must already work with noninteractive OpenSSH authentication. The launcher groups workspace windows and their tabs by connection.

Profiles belong to the daemon. Use **Session settings** in a tab to edit its saved startup and restart options. Scroll inside the terminal pane to browse its retained primary buffer locally. Closing a workspace window detaches its streams and leaves the sessions running.

## Daemon builds and SSH setup

Run `bash flutter/tool/build_daemon.sh` from the repository root before packaging Flutter. The script uses Zig and `cargo-zigbuild` for the Linux musl and Windows builds and builds the native macOS daemon when run on macOS. It stages the outputs in `flutter/assets/daemon-binaries/` for bundling and keeps standalone copies in `prebuild_binaries/sexy_terminald/`.

Flutter extracts the appropriate bundled binary into its application-support directory on demand. For supported Linux and Windows SSH hosts, it uploads the matching build when the user approves installation or an update. For signed macOS releases, sign the native daemon before packaging the asset and verify that it launches after extraction.

In **Add connection → SSH**, the daemon executable path is optional. The app checks the remote executable with `--version`. If it is missing or the version differs from the client’s expected version, setup asks before uploading the matching daemon build. It checks the staged file’s length and version before installing it. Linux uses `~/.local/share/sexy_terminald/bin/sexy_terminald`. Windows uses a versioned directory under `%LOCALAPPDATA%\sexy_terminald\bin`. Windows sessions default to PowerShell. The setup starts the daemon if needed and verifies the gRPC connection through the SSH relay before saving the connection. If an older daemon is still running, restart it with the updated executable before reconnecting.

## Known issues

- Native Windows SSH support is experimental. Automatic daemon upload can fail or stall on Windows OpenSSH. To bypass the upload, copy the matching `sexy_terminald-windows-x86_64.exe` to the Windows host, place it at `%LOCALAPPDATA%\sexy_terminald\bin\sexy_terminald.exe`, and verify its version with `--version` before reconnecting. Manual installation bypasses the upload step. The Windows SSH relay still needs end-to-end validation.

- Resizing a terminal pane does not rewrap existing terminal output or scrollback. Narrowing the pane can clip the ends of existing lines, and widening it cannot restore clipped text.

## Development

From `flutter/`, run `fvm flutter pub get`, `fvm flutter run -d macos`, and `fvm flutter test`. To regenerate Dart gRPC bindings, install `protoc` and activate Dart's `protoc_plugin`. From the repository root run:

```sh
bash flutter/tool/generate_proto.sh
```

Set `PROTOC` to the compiler path if it is outside PATH.
