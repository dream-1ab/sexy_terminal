#!/usr/bin/env bash
set -euo pipefail
mobile="$(cd "$(dirname "$0")/.." && pwd)"
bridge="$mobile/../../mobile_ssh"
target="${1:?Supply a Rust target}"
bash "$bridge/tool/build.sh" "$target"
case "$target" in
  aarch64-linux-android) abi=arm64-v8a ;;
  x86_64-linux-android) abi=x86_64 ;;
  *) echo "Use the iOS Xcode build phase to embed $target" >&2; exit 1 ;;
esac
destination="$mobile/android/app/src/main/jniLibs/$abi"
mkdir -p "$destination"
install -m 755 "$bridge/target/$target/release/libsexy_terminal_ssh.so" "$destination/"
