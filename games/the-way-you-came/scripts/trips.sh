#!/usr/bin/env bash
# scripts/trips.luau for nights 1 to 12 side by side: bash scripts/trips.sh [runs] [people] [x = where they were caught]
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
dir=$(mktemp -d)
for n in 1 2 3 4 6 7 8 9 10 11 12; do lune run scripts/trips "${1:-60}" $n $n "${2:-4}" ${3:-} >"$dir/$n" 2>&1 & done
wait
for n in 1 2 3 4 6 7 8 9 10 11 12; do cat "$dir/$n"; done
rm -r "$dir"
