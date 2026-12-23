#!/usr/bin/env bash
# Real play-test in a hidden Studio:  bash games/smaller/lab/go.sh <name> "<plan plan ...>" [seconds] [more playtest.py options]
# plans: wall train high all cat none, and with +cup behind it they drink the cup. Pictures and log: lab/out/smaller-<name>/smaller/
# +film makes sheets of twelve pictures (sheet-shrink, -ride, -cat, -home): bash games/smaller/lab/go.sh film "train+cup+film" 120
set -u
cd "$(dirname "$0")/../../.." || exit 1
export LAB_STUDIOS=6
name="$1" plan="$2" seconds="${3:-200}"
shift 3 2>/dev/null || shift $#
dir="lab/out/smaller-$name-route"
mkdir -p "$dir"
phone=no
[[ " $* " == *" --device "* ]] && phone=yes
sed "s/@PLAN@/$plan/; s/@PHONE@/$phone/" "games/smaller/lab/${ROUTE:-play}.luau" >"$dir/smaller.luau"
python lab/playtest.py smaller --routes "$dir" --seconds "$seconds" --out "lab/out/smaller-$name" "$@"
code=$?
python games/smaller/lab/sheets.py "lab/out/smaller-$name/smaller"
exit $code
