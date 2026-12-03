#!/usr/bin/env bash
# Publish only Godot web export files to this fork's GitHub Pages branch.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=kcwayne500/bad-hatch
remote=https://github.com/$repo.git
scripts/build.sh web
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
git -C "$stage" init -q -b gh-pages
git -C "$stage" remote add origin "$remote"
if [[ -n $(git ls-remote --heads "$remote" refs/heads/gh-pages) ]]; then
    git -C "$stage" fetch -q --depth=1 origin gh-pages
    git -C "$stage" reset -q --hard FETCH_HEAD
    test -f "$stage/.bad-hatch-export" || { echo 'Unrecognized deployment branch' >&2; exit 1; }
    git -C "$stage" rm -qr -- .
fi
cp dist/web/index.{html,js,wasm,pck,png,icon.png,apple-touch-icon.png,audio.worklet.js,audio.position.worklet.js} dist/web/LICENSES.txt "$stage/"
touch "$stage/.nojekyll" "$stage/.bad-hatch-export"
git -C "$stage" add --all
if ! git -C "$stage" diff --cached --quiet; then
    git -C "$stage" -c user.name="$(git config user.name)" -c user.email="$(git config user.email)" commit -qm "Publish Battle Pets web export"
    git -C "$stage" push origin HEAD:gh-pages
fi
if [[ $(gh api "repos/$repo" --jq .has_pages) == false ]]; then
    gh api -X POST "repos/$repo/pages" -f 'source[branch]=gh-pages' -f 'source[path]=/' --jq .html_url
else
    gh api "repos/$repo/pages" --jq '.html_url'
fi
