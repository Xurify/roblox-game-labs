#!/usr/bin/env bash
# Films moments of the bus game: bash lab/routes-extra/the-bus-game-moments/run.sh <out name> "<parts>" [seconds] [device]
# parts: glass title enter quick leave arrive town sea paper wires off offwrong lost home again
# Leaves lab/out/<out name>/<part>.jpg (sheets) and fails when the camera jumped or a script failed.
set -u
cd "$(dirname "$0")/../../.."
export LAB_STUDIOS="${LAB_STUDIOS:-6}"
name="$1" parts="$2" seconds="${3:-90}" device="${4:-}"
dir="lab/out/$name"
rm -rf "$dir"; mkdir -p "$dir/route"
sed "s/@PART@/$parts/" lab/routes-extra/the-bus-game-moments/route.luau >"$dir/route/the-bus-game.luau"
python lab/playtest.py the-bus-game --routes "$dir/route" --seconds "$seconds" --out "$dir" ${device:+--device "$device"} >"$dir/run.txt" 2>&1
log="$dir/the-bus-game/output.log"
for p in glass enter quick leave arrive town sea paper wires off tail lost home again; do
	set -- "$dir"/the-bus-game/$p-[0-9][0-9].jpg
	[ -e "$1" ] && python lab/sheet.py "$dir/$p.jpg" 4 640 "$@"
done
grep -a "JUMP\|QUICK\|ROLL\|FILM\|WATCH\|LAB_DRIVER_ERR\| Error \| Warning " "$log" | cut -c17-260 | grep -v "infinite yield on 'Players" | sort | uniq -c | sort -rn | head -40
! grep -aq "JUMP\|LAB_DRIVER_ERR\| Error " "$log"
