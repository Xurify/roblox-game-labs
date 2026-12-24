#!/usr/bin/env bash
# Pictures from fixed places, no playing:  bash lab/photo.sh "town big small" [seconds]   (views are in photo.luau)
cd "$(dirname "$0")/../../.." || exit 1
for _ in 1 2 3; do # a Studio on a busy PC sometimes never starts to play
	ROUTE=photo timeout 400 bash games/smaller/lab/go.sh photo "$1" "${2:-100}" >/dev/null 2>&1
	[ -s lab/out/smaller-photo/smaller/output.log ] && break
done
grep -aE "LAB_LOG|Error|error:|attempt|\[Make\]|\[Weave\]|\[Kit\]|Stack" lab/out/smaller-photo/smaller/output.log | cut -c1-420 | sort | uniq -c | sort -k3n | head -30
