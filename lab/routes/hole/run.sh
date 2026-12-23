#!/usr/bin/env bash
# bash lab/routes/hole/run.sh <night> [trip] [passes] [near] [seconds]: the pictures of one night go to lab/out/hole<night>
cd "$(dirname "$0")/../../.." || exit 1
dir=lab/out/routes-hole$1
mkdir -p "$dir"
sed "s/^local NIGHT, TRIP, MOST, HIGH, NEAR = .*/local NIGHT, TRIP, MOST, HIGH, NEAR = $1, ${2:-3}, ${3:-4}, 4.8, ${4:-10}/" lab/routes/hole/the-way-you-came.luau >"$dir/the-way-you-came.luau"
python lab/playtest.py the-way-you-came --routes "$dir" --seconds "${5:-170}" --out "lab/out/hole$1" >"lab/out/hole$1.txt" 2>&1
grep -a "LAB_LOG\|DRIVER_ERR\|rror" "lab/out/hole$1/the-way-you-came/output.log" | cut -c1-170 >"lab/out/hole$1.log"
