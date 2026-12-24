#!/usr/bin/env bash
# Like go.sh, but tries up to three times: on a busy PC a Studio sometimes never starts to play.
#   bash lab/again.sh <name> "<plans>" [seconds]      prints the diary and every error
cd "$(dirname "$0")/../../.." || exit 1
log="lab/out/smaller-$1/smaller/output.log"
rm -f "$log"
for _ in 1 2 3; do
	timeout 560 bash games/smaller/lab/go.sh "$@" >/dev/null 2>&1
	[ -s "$log" ] && break
done
grep -aE "LAB_LOG|BEAT|rror|attempt|\[Make\]|\[Weave\]|\[Kit\]|Stack" "$log" | cut -c1-240 | tail -90
