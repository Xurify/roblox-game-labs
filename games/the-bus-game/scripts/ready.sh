#!/usr/bin/env bash
# What the list "Ready to be published" asks for and one player can check: scripts/play/ready.luau in the hidden Studio.
#   bash scripts/ready.sh <name> [device or ""] [ready, edges, hall] [part of hall, 1/2]        pictures and log: lab/out/<name>
set -eu
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.."
out="$PWD/../../lab/out/$1"
mkdir -p "$out"
rojo build default.project.json -o "$out/ready.rbxl" >/dev/null
driver="scripts/play/${3:-ready}.luau"
if [ -n "${4:-}" ]; then # hall only: 1/2 and 2/2 at the same time take half as long
	sed "s|^local PART, PARTS = 1, 1|local PART, PARTS = ${4%/*}, ${4#*/}|" "$driver" >"$out/driver.luau"
	driver="$out/driver.luau"
fi
python ../../lab/lab.py "$out/ready.rbxl" "$out" --driver "$driver" --seconds 175 --shots "" ${2:+--device "$2"} >"$out/run.txt" 2>&1 || true
log="$out/output.log"
[ -f "$log" ] || { tail -20 "$out/run.txt"; exit 1; }
grep -aE "CHECK|BOOK|MOTION|LETTERS| Error |PLAYED|SHELF|EYE|HIGH|THROWN|LAB_DEVICE" "$log" | cut -c1-400
# Studio loads its own plugins from the cloud; when that fails it is not an error of the game
grep -aq "PLAYED checks all ok" "$log" && ! grep -a " Error " "$log" | grep -vq "Failed to load \(installed plugins\|plugin permissions\) from cloud"
