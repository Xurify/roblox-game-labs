#!/usr/bin/env bash
# Interface pieces alone, without the game: gallery.sh <route file without .luau> [seconds] [more lab.py options]
export PATH="$HOME/.rokit/bin:$PATH" LAB_STUDIOS=6
here="$(cd "$(dirname "$0")" && pwd)"; root="$(cd "$here/../../.." && pwd)"
out="$root/lab/out/ui-$1"; rm -rf "$out"; mkdir -p "$out"
rojo build "$here/gallery.project.json" -o "$out/gallery.rbxl" >/dev/null || exit 1
cd "$root" && python lab/lab.py "$out/gallery.rbxl" "$out" --driver "$here/$1.luau" --seconds "${2:-60}" "${@:3}" >"$out/run.txt" 2>&1
grep -hE "LAB_LOG|LAB_DRIVER_ERR|Error|error|Ui\]" "$out/output.log" "$out/run.txt" 2>/dev/null | grep -v "^ *$" | sort -u | tail -${LINES_MAX:-40}
ls "$out"/*.jpg 2>/dev/null
