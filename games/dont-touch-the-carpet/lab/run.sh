#!/usr/bin/env bash
# Pictures of the mock-ups: bash lab/run.sh <name> [seconds] [WxH] [route] [extra lab.py options]
export PATH="$HOME/.rokit/bin:$PATH"
G="$(cd "$(dirname "$0")/.." && pwd)"; R="$G/../.."
bash "$G/lab/check.sh" > "$R/lab/out/check.txt" || { cat "$R/lab/out/check.txt"; exit 1; }
cd "$R" && python lab/lab.py "$G/build/dont-touch-the-carpet.rbxl" "lab/out/$1" --driver "$G/lab/${4:-dont-touch-the-carpet}.luau" --seconds "${2:-120}" --size "${3:-1600x900}" "${@:5}" | cut -c1-240
