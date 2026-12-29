#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

target="${1:?Pass a Rust target such as aarch64-linux-android}"
if [[ "$target" == *-linux-android ]]; then
  ndk="${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME to the Android NDK directory}"
  toolchain=( "$ndk"/toolchains/llvm/prebuilt/*/bin )
  arch="${target%%-*}"
  case "$arch" in
    aarch64|x86_64) ;;
    *) echo "Unsupported Android architecture: $arch" >&2; exit 1 ;;
  esac
  linker="${toolchain[0]}/${arch}-linux-android${ANDROID_API_LEVEL:-24}-clang"
  cargo_target="$(printf '%s' "$target" | tr '[:lower:]-' '[:upper:]_')"
  rust_target="${target//-/_}"
  export "CARGO_TARGET_${cargo_target}_LINKER=$linker"
  export "CC_${rust_target}=$linker"
  export "AR_${rust_target}=${toolchain[0]}/llvm-ar"
fi
case "$target" in
  *-unknown-linux-gnu|*-pc-windows-gnu)
    cargo zigbuild --release --locked --target "$target"
    ;;
  *)
    cargo build --release --locked --target "$target"
    ;;
esac
