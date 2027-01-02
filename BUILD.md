# Building sexy_terminal

Run the release script from the repository root on an Apple Silicon Mac. Python 3.11 or newer is required. The default builds all targets.

```sh
python3 build_all.py
python3 build_all.py --platform linux-amd64
python3 build_all.py --help
```

| `--platform` | Flutter build environment | Release artifact |
| --- | --- | --- |
| `macos` | Apple Silicon Mac | `sexy_terminal-macos-arm64.zip` |
| `windows` | Parallels Windows guest over SSH | `sexy_terminal-windows-x64.zip` |
| `linux` | OrbStack Ubuntu ARM64 over SSH | `sexy_terminal-linux-arm64.tar.gz` |
| `linux-amd64` | OrbStack Ubuntu AMD64 over SSH | `sexy_terminal-linux-amd64.tar.gz` |
| `android` | Mac with Android SDK and NDK | `sexy_terminal-android-arm64-x64.apk` |
| `all` | All of the above | All five artifacts |

## Build environments

- **Mac.** Install Rust and Cargo. Cross-builds need Zig, `cargo-zigbuild`, and the relevant Rust targets (`aarch64-unknown-linux-musl`, `x86_64-unknown-linux-musl`, and `x86_64-pc-windows-gnu`). The macOS build also needs Xcode. The default local Flutter executable is `.fvm/flutter_sdk/bin/flutter`. Override it with `--flutter`.
- **Windows.** Start the Parallels guest with SSH, Flutter, and Visual Studio's C++ desktop build tools available. The script defaults to SSH host `10.211.55.5` and source share `\\Mac\ReMinal`. It syncs the shared source to a guest-local checkout, builds and checks the x64 app and daemon, then streams the ZIP back over SSH and removes the guest ZIP. Use `--windows-host`, `--windows-share`, `--windows-source`, and `--windows-flutter` to override the defaults.
- **Linux.** Start the OrbStack guests with Flutter, Clang, CMake, Ninja, GTK 3 development headers, and `readelf`. The repository must be visible in each guest at the same absolute path as on the Mac. Check access with `ssh Ubuntu-ARM64@orb uname -m` and `ssh Ubuntu-x64@orb uname -m`. Use `--orb-machine` or `--orb-amd64-machine` for different guest names.
- **Android.** The script uses `ANDROID_HOME` or `~/Library/Android/sdk`. It selects the NDK from `--android-ndk`, `ANDROID_NDK_HOME`, or the latest installed SDK NDK directory. Install the Rust targets `aarch64-linux-android` and `x86_64-linux-android` for the native SSH library. The APK contains only the `arm64-v8a` and `x86_64` ABIs.

## Linux Flutter setup

The desktop app uses Flutter's experimental windowing APIs. In each Linux guest, use a Flutter `main` SDK and run `flutter config --enable-windowing` with that SDK. Check `flutter config --list` for `enable-windowing: true`. If it reports `Unavailable`, use an SDK that exposes the flag before building. A stable SDK can build an app that fails when it creates its first window.

The build prefers `~/fvm/versions/main/bin/flutter`, then Flutter on the guest's `PATH`, then the latest Flutter executable it finds under `~/fvm/versions`. Set `--linux-flutter` for ARM64 or `--linux-amd64-flutter` for AMD64 to pass an explicit guest path.

Each Linux build copies the desktop source and assets into a guest-local temporary directory and resolves dependencies there. The guest SDK can select different SDK-pinned packages without changing the repository lockfile. The script runs the Flutter tests, builds for the guest architecture, checks the executable's ELF machine type, and writes the complete bundle to the Mac's shared staging directory. It removes the temporary guest checkout on exit. The SDK and package cache stay in the guest.

To try the app, extract the archive on the matching Linux guest and launch `./sexy_terminal` from a graphical session. Keep the bundled `data/` and `lib/` directories alongside the executable.

## Daemon assets and release output

The script runs the daemon tests on the Mac before calling [build_daemon.py](frontend/desktop/tool/build_daemon.py). The daemon builds natively for macOS and with Zig for Linux and Windows. The build stages binaries in `prebuild_binaries/sexy_terminald/` and in the desktop Flutter assets. The daemon version comes from Cargo.toml, must match Cargo.lock, and drives the generated manifest and desktop app version. The `all` and `android` selections also synchronize the mobile version.

A single desktop target refreshes its matching daemon binary and verifies that asset in the packaged app. Other daemon assets may come from earlier builds. Use `--platform all` to refresh all app targets and all remote-host daemon assets. The Android selection also refreshes and verifies all four daemon assets because mobile clients can upload them to remote hosts.

Verified app archives, staged daemon binaries and manifest under `daemon/`, and `SHA256SUMS` go into `prebuild_binaries/releases/<daemon-version>/`. A rerun at the same version replaces the artifacts it builds and updates their checksum entries. Other targets in that directory stay available. Check the published files from inside the release directory with `shasum -a 256 -c SHA256SUMS`.

Distribution is manual. The APK uses the project's current debug signing configuration, and macOS notarization is outside the script.
