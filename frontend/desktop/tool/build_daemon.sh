#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "$root/sexy_terminal_daemon/sexy_terminald"
output="${1:-$root/prebuild_binaries/sexy_terminald}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
cargo zigbuild --release --locked \
  --target x86_64-unknown-linux-musl \
  --target aarch64-unknown-linux-musl \
  --target x86_64-pc-windows-gnu
target_dir="${CARGO_TARGET_DIR:-target}"
assets="$root/frontend/desktop/assets/daemon-binaries"
mkdir -p "$assets"
stage() {
  install -m 755 "$1" "$output/$2"
  install -m 755 "$output/$2" "$assets/$2"
}
stage "$target_dir/x86_64-unknown-linux-musl/release/sexy_terminald" sexy_terminald-linux-x86_64
stage "$target_dir/aarch64-unknown-linux-musl/release/sexy_terminald" sexy_terminald-linux-aarch64
stage "$target_dir/x86_64-pc-windows-gnu/release/sexy_terminald.exe" sexy_terminald-windows-x86_64.exe
if [[ "$(uname -s)" == Darwin ]]; then
  cargo build --release --locked
  stage "$target_dir/release/sexy_terminald" "sexy_terminald-macos-$(uname -m)"
fi
python3 "$root/frontend/desktop/tool/daemon_version.py" "$output"
