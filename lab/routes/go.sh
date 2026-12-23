#!/bin/bash
# go.sh <routes folder> <out name> <seconds> [log lines]: quick check and build, play the route hidden, print the log
D="$(cd "$(dirname "$0")" && pwd)"
bash "$D/quick.sh"
cd "$D/../.."
timeout $(( $3 + 200 )) python lab/playtest.py the-way-you-came --routes "lab/routes/$1" --seconds "$3" --out "lab/out/$2" >/dev/null 2>&1
grep -a "LAB_LOG\|DRIVER_ERR\| Error \|\[Kit\]\|\[World\]" "lab/out/$2/the-way-you-came/output.log" | cut -c1-260 | head -${4:-40}
