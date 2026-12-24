#!/usr/bin/env bash
# SPOTS="hall1 open" bash games/the-other-family/lab/look.sh <name>     pictures in lab/out/<name>/the-other-family
export LAB_STUDIOS=6 PATH="$HOME/.rokit/bin:$PATH"
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
out="$root/lab/out/$1"
mkdir -p "$out/routes"
sed "s/%SPOTS%/${SPOTS:-hall1}/" "$here/look/the-other-family.luau" >"$out/routes/the-other-family.luau"
cd "$root" && rojo build games/the-other-family/default.project.json -o games/the-other-family/build/the-other-family.rbxl >/dev/null
python lab/playtest.py the-other-family --routes "$out/routes" --seconds "${SECONDS_MAX:-170}" --out "$out" >"$out/run.txt" 2>&1
grep -v "^$" "$out/the-other-family/output.log" | grep -iv "deprecat\|\[Lab\] shot" | cut -c1-260 | tail -${TAIL:-25}
ls "$out/the-other-family/"*.jpg
