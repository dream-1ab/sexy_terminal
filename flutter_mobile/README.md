# Sexy terminal for mobile

The iOS and Android app uses Material navigation and touch controls. It depends on the desktop Flutter package for connection and workspace state, the terminal renderer and input pipeline, daemon RPCs, and monitoring history. SSH commands run through the standalone russh library and generated Flutter Rust Bridge bindings.

Add an SSH connection with the username, private key, and server's trusted SHA-256 host fingerprint. Credentials are kept in platform secure storage. This build expects a compatible daemon executable on the SSH host.

## Android

From the repository root, stage the arm64 library with the Android NDK installed.

```sh
rustup target add aarch64-linux-android
ANDROID_NDK_HOME=/path/to/ndk bash flutter_mobile/tool/stage_ssh_library.sh aarch64-linux-android
cd flutter_mobile
fvm flutter pub get
fvm flutter run
```

Use `x86_64-linux-android` with the staging script for x64 emulators. The generated shared libraries stay out of Git.

## iOS

Build the library first. Xcode embeds it in the app during the build.

```sh
rustup target add aarch64-apple-ios aarch64-apple-ios-sim
bash mobile_ssh/tool/build.sh aarch64-apple-ios
bash mobile_ssh/tool/build.sh aarch64-apple-ios-sim
cd flutter_mobile
fvm flutter pub get
fvm flutter run
```

Select a signing team for a physical device.
