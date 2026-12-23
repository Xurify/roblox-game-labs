#!/usr/bin/env bash
# Runs every game's check.sh, four at a time. Prints one line per game and the failing steps.
cd "$(dirname "$0")/../games" || exit 1
ls -d */ | tr -d / | xargs -P 4 -I{} bash -c '
	if out=$(bash "{}/scripts/check.sh" 2>&1); then echo "ok   {}"; else echo "FAIL {}"; echo "$out" | grep -A 20 "^FAIL"; exit 1; fi'
