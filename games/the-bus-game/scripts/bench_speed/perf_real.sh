#!/usr/bin/env bash
# Frame budget of a real trip, driven with real keys.
#   bash scripts/bench_speed/perf_real.sh <place.rbxl> <out folder> <trip> [seconds] [more flags for perf.py, e.g. --busy]
set -u
place="$(realpath "$1")" trip="$3" seconds="${4:-200}"
mkdir -p "$2/routes" "$2/builds" && out="$(realpath "$2")"
cd "$(dirname "$0")/../../../.." || exit 1
[ "$trip" = 1 ] && options="trips = 1, first = true" || options="trips = 1, trip = $trip"
cp "$place" "$out/builds/the-bus-game.rbxl"
{
	echo "local OPTIONS = { $options }"
	echo "return function(Lab)"
	cat games/the-bus-game/scripts/bench_speed/timeline.luau
	echo "	return (function()"
	sed "s|^local OPTIONS = {} --OPTIONS||" games/the-bus-game/scripts/play/the-bus-game.luau
	echo "	end)()(Lab)"
	echo "end"
} >"$out/routes/the-bus-game.luau"
python lab/perf.py the-bus-game --builds "$out/builds" --routes "$out/routes" --out "$out" --seconds "$seconds" "${@:5}" >"$out/card.txt" 2>&1
tr -d '\r' <"$out/the-bus-game/output.log" | grep -a "TL " | sed 's/.*TL //' >"$out/timeline.txt"
