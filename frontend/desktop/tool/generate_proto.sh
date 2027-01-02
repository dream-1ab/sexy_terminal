#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
proto="$root/sexy_terminal_daemon/sexy_terminald/proto"
acp_proto="$root/sexy_terminal_daemon/sexy_terminal_acp/proto"
output="$root/frontend/desktop/lib/daemon/generated"
export PATH="$root/.fvm/flutter_sdk/bin:${PUB_CACHE:-$HOME/.pub-cache}/bin:$PATH"

protoc_bin="${PROTOC:-protoc}"
command -v "$protoc_bin" >/dev/null || { echo 'Install protoc or set PROTOC to its path.' >&2; exit 1; }
command -v protoc-gen-dart >/dev/null || { echo 'Run dart pub global activate protoc_plugin first.' >&2; exit 1; }

mkdir -p "$output"
"$protoc_bin" -I "$proto" -I "$acp_proto" --dart_out="grpc:$output" "$proto"/*.proto "$acp_proto/acp.proto"
