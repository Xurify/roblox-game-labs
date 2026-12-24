#!/usr/bin/env bash
# Pictures of the mock-ups: bash lab/run.sh <name> [seconds] [WxH] [route] [extra lab.py options]
# WxH "full" takes them at 1920 by 1080, whatever the size of the hidden window.
export PATH="$HOME/.rokit/bin:$PATH"
G="$(cd "$(dirname "$0")/.." && pwd)"; R="$G/../.."
bash "$G/lab/check.sh" > "$R/lab/out/check.txt" || { cat "$R/lab/out/check.txt"; exit 1; }
RUN=lab/lab.py; SIZE=(--size "${3:-1600x900}")
[ "$3" = full ] && RUN="$G/lab/full.py" && SIZE=(--size 1920x1120 --device hd_1080)
cd "$R" && python "$RUN" "$G/build/dont-touch-the-carpet.rbxl" "lab/out/$1" --driver "$G/lab/${4:-dont-touch-the-carpet}.luau" --seconds "${2:-120}" "${SIZE[@]}" "${@:5}" | cut -c1-240
