#!/usr/bin/env bash
# From the root of the worktree: plays the changes of an evening in the hidden window, makes the sheets, checks the camera.
#   bash games/five-more-minutes/scripts/lab/moments.sh <out name> [seconds] [names, e.g. "layer hide"] [route folder] [more for playtest.py]
set -u
export PATH="$HOME/.rokit/bin:$PATH" LAB_STUDIOS=6
OUT=lab/out/$1; SEC=${2:-90}; ONLY=${3:-}; ROUTE=${4:-wake}; shift $(( $# > 4 ? 4 : $# ))
G=games/five-more-minutes
mkdir -p "$OUT/route"
if [ -n "$ONLY" ]; then sed "s/local ONLY = nil/local ONLY = \"$ONLY\"/" $G/scripts/lab/$ROUTE/five-more-minutes.luau > "$OUT/route/five-more-minutes.luau"
else cp $G/scripts/lab/$ROUTE/five-more-minutes.luau "$OUT/route/five-more-minutes.luau"; fi
python lab/playtest.py five-more-minutes --routes "$OUT/route" --seconds "$SEC" --out "$OUT" "$@" > "$OUT/play.txt" 2>&1
grep -iE "error|LAB_DRIVER|warn|\[Quilt\]|\[Turn\]|NEVER|Infinite|stack|attempt" "$OUT/five-more-minutes/output.log" | grep -v "^CAM" | sort | uniq -c | head -20
for n in open fall hide layer tuck alarm; do
  ls "$OUT/five-more-minutes/${n}_01_"*.jpg > /dev/null 2>&1 && python $G/scripts/lab/sheet.py "$OUT/five-more-minutes" $n
done
python $G/scripts/lab/path.py "$OUT/five-more-minutes/output.log" "$OUT/path.png"
