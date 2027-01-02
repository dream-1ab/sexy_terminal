# Daemon changes

For each change to the Rust daemon or its gRPC protocol, bump the daemon version in `sexy_terminal_daemon/sexy_terminald/Cargo.toml`, update the daemon package entry in `Cargo.lock`.

Run `python3 frontend/desktop/tool/build_daemon.py` from the repository root before handing off the change. It generates the bundled daemon manifest and synchronizes Flutter version metadata from Cargo. A selected-platform build updates the desktop bundle and desktop version. Verify the refreshed binaries in `prebuild_binaries/sexy_terminald/` report the new version. Keep the prebuilt binaries out of Git.
