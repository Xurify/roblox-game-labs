#!/usr/bin/env bash
# Two real clients on one hidden test server:  bash games/smaller/lab/friends.sh [seconds]
set -u
export PATH="$HOME/.rokit/bin:$PATH" LAB_STUDIOS=3
cd "$(dirname "$0")/../../.." || exit 1
out="lab/out/smaller-friends"
mkdir -p "$out"
rojo build games/smaller/lab/friends.project.json -o "$out/smaller.rbxl" &&
	python lab/mp.py "$out/smaller.rbxl" "$out" --players 2 --seconds "${1:-130}"
