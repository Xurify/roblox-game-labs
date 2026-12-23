#!/usr/bin/env bash
# scripts/trips.luau for nights 1 to 12, four at a time: bash scripts/trips.sh [runs] [people] [x = where they were caught]
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
nights="${NIGHTS:-1 2 3 4 6 7 8 9 10 11 12}"
dir=$(mktemp -d)
for n in $nights; do echo "$n"; done |
	xargs -P 4 -I{} sh -c 'nice -n 19 lune run scripts/trips "$1" "$2" "$2" "$3" $4 >"$5/$2" 2>&1' _ "${1:-60}" {} "${2:-4}" "${3:-}" "$dir"
for n in $nights; do cat "$dir/$n"; done
rm -r "$dir"
