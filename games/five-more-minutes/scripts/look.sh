#!/usr/bin/env bash
# Pictures of everything, hidden window. Usage: bash scripts/look.sh <name> [route folder] [seconds]
export PATH="$HOME/.rokit/bin:$PATH" LAB_STUDIOS=6
cd "$(dirname "$0")/.." || exit 1
rojo build default.project.json -o build/five-more-minutes.rbxl >/dev/null || exit 1
cd ../.. || exit 1
rm -rf "lab/out/$1"
timeout 900 python lab/playtest.py five-more-minutes --routes "games/five-more-minutes/scripts/lab/${2:-look}" --seconds "${3:-110}" --out "lab/out/$1" 2>&1 | tail -5
grep -E "ScriptError|Error|error|warn|NEVER|MEMORY|LAB_DRIVER|\[Look\]|\[Kit\]|HOME|PAINT|fps|stack" "lab/out/$1/five-more-minutes/output.log" | cut -c1-220 | sort | uniq -c | sort -rn | head -25
ls "lab/out/$1/five-more-minutes" | tr '\n' ' '
