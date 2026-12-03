#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
engine=${GODOT_BIN:-${XDG_CACHE_HOME:-$HOME/.cache}/bad-hatch/godot}
case ${1:-web} in
    web) preset=Web; target=web/index.html; mode=release ;;
    linux) preset=Linux; target=linux/battle-pets.x86_64; mode=release ;;
    android) preset=Android; target=android/battle-pets.apk; mode=debug ;;
    *) echo 'Usage: build.sh [web|linux|android]' >&2; exit 2 ;;
esac
if [[ $preset == Android ]]; then
    : "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK directory}"
    : "${JAVA_HOME:?Set JAVA_HOME to the JDK directory}"
    # Supply editor-only paths without changing the developer's global settings.
    config=$(mktemp -d)
    trap 'rm -rf "$config"' EXIT
    export XDG_CONFIG_HOME="$config"
    mkdir -p "$config/godot"
    python3 - "$config/godot/editor_settings-4.7.tres" <<'SETTINGS'
import json
import os
import sys
from pathlib import Path

text = '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
for key, env in [("java_sdk_path", "JAVA_HOME"), ("android_sdk_path", "ANDROID_HOME")]:
    text += f'export/android/{key} = {json.dumps(os.environ[env])}\n'
Path(sys.argv[1]).write_text(text)
SETTINGS
fi
mkdir -p godot/licenses "dist/${target%/*}"
cat LICENSE tools/ppc/LICENSE.upstream tools/ppc/THIRD_PARTY_NOTICES.md.upstream docs/licenses/Godot-{LICENSE,COPYRIGHT}.txt > godot/licenses/LICENSES.txt
"$engine" --headless --path godot --import
"$engine" --headless --path godot "--export-$mode" "$preset" "$PWD/dist/$target"
cp godot/licenses/LICENSES.txt "dist/${target%/*}/LICENSES.txt"
