#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
cache=${XDG_CACHE_HOME:-$HOME/.cache}/bad-hatch
export GODOT_BIN=${GODOT_BIN:-$cache/godot}
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_GENERATE_ASPNET_CERTIFICATE=false
export PATH="$(dirname "$GODOT_BIN"):$PATH"
"$GODOT_BIN" --headless --path godot --import
(cd godot && "$root/.venv/bin/gd-tools" test "$@")
(cd tools/ppc/harness && "${DOTNET_BIN:-$cache/dotnet/dotnet}" run -c Release -- test reports all 100)
