#!/usr/bin/env bash
# Two real clients on one hidden test server:  bash games/smaller/lab/friends.sh [seconds]
# Pictures of both in lab/out/smaller-friends/player1-*.jpg and player2-*.jpg, what they saw: grep LAB_MP2 in the logs there.
set -u
export PATH="$HOME/.rokit/bin:$PATH" LAB_STUDIOS=6
cd "$(dirname "$0")/../../.." || exit 1
out="lab/out/smaller-friends"
mkdir -p "$out"
rm -f "$out"/player*.jpg "$out"/*.log
rojo build games/smaller/lab/friends.project.json -o "$out/smaller.rbxl" &&
	python -u lab/mp.py "$out/smaller.rbxl" "$out" --players 2 --seconds "${1:-130}" |
	python -u games/smaller/lab/pictures.py "$out"
