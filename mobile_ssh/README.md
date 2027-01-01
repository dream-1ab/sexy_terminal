# Sexy terminal SSH bridge

The desktop app uses system OpenSSH. The mobile adapter uses russh through the generated Flutter Rust Bridge bindings in `frontend/mobile/lib/transport/bridge`. Both implement the shared transporter and command-channel contracts in `frontend/desktop/lib/transport/transporter.dart`.

An SSH command channel exposes separate stdout and stderr streams, binary stdin, an input half-close, a remote exit status, and abort. The in-app transporter authenticates with a private key and verifies the server against a supplied OpenSSH SHA-256 fingerprint. Supply the key through the credential callback and obtain the server fingerprint through a trusted channel. Closing the transporter closes its command channels and SSH session.

## Build

Build the standalone library with Cargo. For Android, the script uses the NDK's Clang linker directly.

```sh
rustup target add aarch64-linux-android aarch64-apple-ios
ANDROID_NDK_HOME=/path/to/ndk bash mobile_ssh/tool/build.sh aarch64-linux-android
bash mobile_ssh/tool/build.sh aarch64-apple-ios
cargo build --locked --manifest-path mobile_ssh/Cargo.toml
```

The Android output is `mobile_ssh/target/aarch64-linux-android/release/libsexy_terminal_ssh.so`. The iOS output is a device dylib. Embedding and signing it in the iOS app is a separate step.

### Desktop libraries

Use the same build script for desktop. Linux (glibc) and Windows (GNU) builds use `cargo-zigbuild` and Zig. Run the macOS builds with Xcode installed.

```sh
rustup target add x86_64-apple-darwin x86_64-pc-windows-gnu \
  x86_64-unknown-linux-gnu aarch64-unknown-linux-gnu
bash mobile_ssh/tool/build.sh aarch64-apple-darwin
bash mobile_ssh/tool/build.sh x86_64-apple-darwin
bash mobile_ssh/tool/build.sh x86_64-pc-windows-gnu
bash mobile_ssh/tool/build.sh x86_64-unknown-linux-gnu
bash mobile_ssh/tool/build.sh aarch64-unknown-linux-gnu
```

Each output is in `mobile_ssh/target/<target>/release/`. The filename is `libsexy_terminal_ssh.dylib` on macOS, `libsexy_terminal_ssh.so` on Linux, and `sexy_terminal_ssh.dll` on Windows. These libraries can be loaded through the same generated bindings. The desktop app currently selects system OpenSSH.

From the repository root, regenerate bindings using `flutter_rust_bridge_codegen` 2.12.0 and the project's Dart SDK.

```sh
export PATH="$PWD/.fvm/flutter_sdk/bin:$PATH"
flutter_rust_bridge_codegen generate \
  --rust-root mobile_ssh --rust-input crate::api \
  --dart-root frontend/mobile --dart-output frontend/mobile/lib/transport/bridge \
  --no-web --no-deps-check
```

From `frontend/mobile/`, run the probe against an SSH host that permits remote command execution. It checks SSH authentication, a binary round trip, separate stderr, and the remote exit code.

```sh
fvm dart run tool/ssh_probe.dart \
  ../../mobile_ssh/target/debug/libsexy_terminal_ssh.dylib \
  HOST PORT USER KEY_FILE HOST_FINGERPRINT
```

The in-app transporter supports local TCP forwarding (`-L`), remote TCP forwarding (`-R`), and a local SOCKS5 TCP proxy (`-D`). Listeners request loopback addresses. The server must allow the requested forwarding direction. Forwarding uses SSH channels on the authenticated connection, alongside remote command channels.

The shared SSH interface also covers file uploads. System OpenSSH supports SFTP uploads. The in-app transporter reports SFTP as unsupported and the app can use its SSH command upload fallback where applicable.
