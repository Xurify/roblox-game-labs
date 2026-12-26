#!/usr/bin/env bash
# Takes pictures of a real trip with a free camera: bash scripts/photos.sh <name> <seconds> <file with the options in Luau>
# Pictures and log: lab/out/<name>. The options say which trip it is, how many friends ride along, and where the camera looks when: scripts/play/photos/*.luau
set -eu
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.."
name="$1" seconds="$2" options="$3"
out="../../lab/out/$name"
rm -rf "$out"
mkdir -p "$out"
{
	sed '/^local OPTIONS = {} --OPTIONS/,$d' scripts/play/photos.luau
	echo "local v3 = Vector3.new"
	echo "local OPTIONS = {"
	cat "$options"
	echo "}"
	sed '1,/^local OPTIONS = {} --OPTIONS/d' scripts/play/photos.luau
} >"$out/route.luau"
sed 's|"Workspace": {|"Workspace": { "$attributes": { "ForceQuality": "high" },|' default.project.json >"photos-$name.project.json"
trap 'rm -f "photos-$name.project.json"' EXIT
rojo build "photos-$name.project.json" -o "$out/place.rbxl" >/dev/null
python ../../lab/lab.py "$out/place.rbxl" "$out" --driver "$out/route.luau" --seconds "$seconds" --size "${SIZE:-2560x1440}" --shots "" | grep -v "^shot\|LAB_CMD" | cut -c1-200 | grep -v ' NOW ' | tail -40
