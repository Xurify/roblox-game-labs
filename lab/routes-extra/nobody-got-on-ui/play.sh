#!/usr/bin/env bash
# The interface in the real game: play.sh <route> <out name> [seconds] [more lab.py options]
export PATH="$HOME/.rokit/bin:$PATH" LAB_STUDIOS=6
here="$(cd "$(dirname "$0")" && pwd)"; root="$(cd "$here/../../.." && pwd)"
out="$root/lab/out/$2"; rm -rf "$out"; mkdir -p "$out"
(cd "$root/games/nobody-got-on" && rojo build -o "$out/game.rbxl") >/dev/null || exit 1
cd "$root" && python lab/lab.py "$out/game.rbxl" "$out" --driver "$here/$1.luau" --seconds "${3:-200}" "${@:4}" >"$out/run.txt" 2>&1
grep -hE "LAB_LOG|LAB_DRIVER_ERR|Error|error|Stack|Script|warn" "$out/output.log" "$out/run.txt" 2>/dev/null | grep -v "^ *$" | sort -u | tail -${LINES_MAX:-50}
ls "$out"/*.jpg 2>/dev/null | wc -l
