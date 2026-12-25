#!/usr/bin/env bash
# Plays the game in the hidden Studio with real keys, all by itself: scripts/play/the-bus-game.luau.
#   bash scripts/play.sh <name> [seconds] [options] [device]
#   options are written in Luau: "trips = 1, trip = 3, first = true, tests = { { 'coins', 500 } }"
# Pictures and log: lab/out/<name>/the-bus-game. Fails when a script failed or no trip was finished.
set -u
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
name="$1" seconds="${2:-420}" options="${3:-first = true}" device="${4:-}"
out="../../lab/out/$name"
rm -rf "$out"
mkdir -p "$out/routes"
sed "s|^local OPTIONS = {} --OPTIONS|local OPTIONS = { $options }|" scripts/play/the-bus-game.luau >"$out/routes/the-bus-game.luau"
rojo build default.project.json -o "$out/the-bus-game.rbxl" >/dev/null || exit 1
cd ../.. || exit 1
python lab/playtest.py the-bus-game --builds "$PWD/lab/out/$name" --routes "$PWD/lab/out/$name/routes" \
	--seconds "$seconds" --out "lab/out/$name" ${device:+--device "$device"}
play_exit=$?
log="lab/out/$name/the-bus-game/output.log"
if [ -f "$log" ]; then
	grep -a " Error \|LAB_DRIVER_ERR\|PLAYED\| Warning " "$log" | cut -c1-240 | sort | uniq -c | sort -rn | head -30
fi
if [ "$play_exit" -ne 0 ]; then
	exit "$play_exit"
fi
grep -aqE "PLAYED trips [1-9]" "$log" && ! grep -aq " Error " "$log"
