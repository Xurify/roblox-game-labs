#!/usr/bin/env bash
# What a careful player sees on the second trip of one night, for every room person 2 could sit in: bash scripts/rooms.sh <night> [runs]
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
for r in $(lune run scripts/four 1 "$1" 2 rooms | tr -d '\r'); do
	echo "room $r $(nice -n 19 lune run scripts/four "${2:-20}" "$1" 2 careful x "$r" "$r" | head -1 | sed 's/careful | 1: .*| 2:/|/')"
done
