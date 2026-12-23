#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root/sexy_terminal_daemon/sexy_terminald"
output="${1:-$root/prebuild_binaries/sexy_terminald}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
cargo zigbuild --release --locked \
  --target x86_64-unknown-linux-musl \
  --target aarch64-unknown-linux-musl \
  --target x86_64-pc-windows-gnu
target_dir="${CARGO_TARGET_DIR:-target}"
install -m 755 "$target_dir/x86_64-unknown-linux-musl/release/sexy_terminald" "$output/sexy_terminald-linux-x86_64"
install -m 755 "$target_dir/aarch64-unknown-linux-musl/release/sexy_terminald" "$output/sexy_terminald-linux-aarch64"
install -m 755 "$target_dir/x86_64-pc-windows-gnu/release/sexy_terminald.exe" "$output/sexy_terminald-windows-x86_64.exe"
if [[ "$(uname -s)" == Darwin ]]; then
  cargo build --release --locked
  install -m 755 "$target_dir/release/sexy_terminald" "$output/sexy_terminald-macos-$(uname -m)"
fi
