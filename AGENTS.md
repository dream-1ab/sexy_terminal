# Daemon changes

For each change to the Rust daemon or its gRPC protocol, bump the daemon version in `sexy_terminal_daemon/sexy_terminald/Cargo.toml`, update the daemon package entry in `Cargo.lock`.

Run `bash frontend/desktop/tool/build_daemon.sh` from the repository root before handing off the change. It generates the bundled daemon manifest and synchronizes both Flutter pubspec versions from Cargo. Verify the refreshed binaries in `prebuild_binaries/sexy_terminald/` report the new version. Keep the prebuilt binaries out of Git.
