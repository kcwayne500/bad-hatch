#!/usr/bin/env bash
# Linux x86_64. Keep downloads separate from tracked sources.
set -euo pipefail
cd "$(dirname "$0")/.."
cache=${XDG_CACHE_HOME:-$HOME/.cache}/bad-hatch
templates=${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.7.2.stable
mkdir -p "$cache" "$templates"
release=https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable
fetch() {
    local file=$1 digest=$2
    if ! echo "$digest  $cache/$file" | sha512sum --status -c - 2>/dev/null; then
        curl -fLsS --retry 3 "$release/$file" -o "$cache/$file.part"
        echo "$digest  $cache/$file.part" | sha512sum -c -
        mv "$cache/$file.part" "$cache/$file"
    fi
}
base=Godot_v4.7.2-stable
fetch "${base}_linux.x86_64.zip" 9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65
fetch "${base}_export_templates.tpz" ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079
stage=$(mktemp -d "$cache/setup.XXXXXX")
trap 'rm -rf "$stage"' EXIT
unzip -q "$cache/${base}_linux.x86_64.zip" -d "$stage"
mv -f "$stage/${base}_linux.x86_64" "$cache/${base}_linux.x86_64"
ln -sfn "${base}_linux.x86_64" "$cache/godot"
unzip -joq "$cache/${base}_export_templates.tpz" 'templates/android_*.apk' 'templates/linux_*.x86_64' 'templates/web_nothreads_*.zip' templates/version.txt -d "$templates"
python3 -m venv .venv
.venv/bin/pip install 'gd-tools-cli==0.10.0'
"$cache/godot" --headless --path godot --import

# The game consumes baked atlases. This SDK is only for generator tests and rebakes.
sdk=8.0.428
if [[ ! -x "$cache/dotnet/dotnet" ]] || [[ $("$cache/dotnet/dotnet" --version) != "$sdk" ]]; then
    archive="dotnet-sdk-$sdk-linux-x64.tar.gz"
    curl -fLsS --retry 3 "https://builds.dotnet.microsoft.com/dotnet/Sdk/$sdk/$archive" -o "$cache/$archive"
    echo "33212bb99a2bf003973d41106c7e8fe94208a12958ff601d4a476be379403c85a7dc9183a6ec64dfb44ded7102965be09f35add1758e68e9251bae7891d7b7bf  $cache/$archive" | sha512sum -c -
    mkdir -p "$cache/dotnet"
    tar -xzf "$cache/$archive" -C "$cache/dotnet"
fi
