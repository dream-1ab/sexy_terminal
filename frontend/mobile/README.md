# Sexy terminal for mobile

The iOS and Android app uses Material navigation and touch controls. It depends on the desktop Flutter package for connection and workspace state, the terminal renderer and input pipeline, daemon RPCs, and monitoring history. SSH commands run through the standalone russh library and generated Flutter Rust Bridge bindings.

Add an SSH connection with the username, private key, and server's trusted SHA-256 host fingerprint. Credentials are kept in platform secure storage. The mobile app uses the desktop package's bundled daemon assets for approved uploads to Linux and Windows hosts. Run `bash frontend/desktop/tool/build_daemon.sh` from the repository root before packaging the app.

## Android

Android builds support only `arm64-v8a` and `x86_64`. Install the Android NDK and stage both SSH libraries from the repository root.

```sh
rustup target add aarch64-linux-android x86_64-linux-android
export ANDROID_NDK_HOME=/path/to/ndk
bash frontend/mobile/tool/stage_ssh_library.sh aarch64-linux-android
bash frontend/mobile/tool/stage_ssh_library.sh x86_64-linux-android
cd frontend/mobile
fvm flutter pub get
fvm flutter run
```

The generated shared libraries stay out of Git. From `frontend/mobile/`, run `fvm flutter build apk --release` for a combined APK. For split APKs, specify both targets so Flutter looks for exactly the two files Gradle produces.

```sh
fvm flutter build apk --release --split-per-abi --target-platform android-arm64,android-x64
```

## iOS

Build the library first. Xcode embeds it in the app during the build.

```sh
rustup target add aarch64-apple-ios aarch64-apple-ios-sim
bash mobile_ssh/tool/build.sh aarch64-apple-ios
bash mobile_ssh/tool/build.sh aarch64-apple-ios-sim
cd frontend/mobile
fvm flutter pub get
fvm flutter run
```

Select a signing team for a physical device.
