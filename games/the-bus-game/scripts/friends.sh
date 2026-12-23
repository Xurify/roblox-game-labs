#!/usr/bin/env bash
# Several players at once, each playing by itself: friends.sh <players> <seconds> <outdir>. Run it from anywhere.
set -e
export PATH="$HOME/.rokit/bin:$PATH"
here="$(cd "$(dirname "$0")/.." && pwd)"
out="${3:-$here/../../lab/out/friends}"
mkdir -p "$out"
copy="$out/copy"
rm -rf "$copy"
mkdir -p "$copy"
cp -r "$here/src" "$here/default.project.json" "$copy/"
cp "$here/scripts/friends/Auto.client.luau" "$copy/src/client/"
rojo build "$copy" -o "$out/friends.rbxl" >/dev/null
python "$here/../../lab/mp.py" "$out/friends.rbxl" "$out" --players "${1:-3}" --seconds "${2:-150}"
rm -rf "$copy"
