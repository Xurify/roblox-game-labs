#!/usr/bin/env bash
# What costs the draws and triangles of one scene: bash scripts/bench_speed/census.sh <place.rbxl> <out folder> <workshop|hall|inside|road|seats|outside|boat|tour> [shadow|move|scene|seen]
set -u
place="$(realpath "$1")" scene="$3" what="${4:-shadow}"
mkdir -p "$2" && out="$(realpath "$2")"
cd "$(dirname "$0")" || exit 1
sed "s/^local SCENE, WHAT = .*/local SCENE, WHAT = \"$scene\", \"$what\"/" census.luau >"$out/census.luau"
seconds=150
[ "$what" = move ] && seconds=100
python ../../../../lab/lab.py "$place" "$out" --driver "$out/census.luau" --seconds "$seconds" >"$out/lab.txt" 2>&1
grep -aq CENSUS_DONE "$out/output.log" || echo "NOT FINISHED: read $out/output.log"
tr -d '\r' <"$out/output.log" | grep -a "CENSUS " | sed 's/.*CENSUS //' >"$out/census.txt"
[ "$what" = seen ] && python seen.py "$out"
exit 0
