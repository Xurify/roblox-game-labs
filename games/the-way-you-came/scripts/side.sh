#!/usr/bin/env bash
# One script for many nights, four at a time, printed in order: bash scripts/side.sh <script> "<nights>" [runs] [more ...]
# The script takes [runs] [night] [more ...].
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
script=$1 nights=$2 runs=${3:-20}
shift 3
dir=$(mktemp -d)
for n in $nights; do echo "$n"; done | xargs -P 4 -I{} sh -c 'n=$1; dir=$2; s=$3; r=$4; shift 4; nice -n 19 lune run "scripts/$s" "$r" "$n" "$@" >"$dir/$n" 2>&1' _ {} "$dir" "$script" "$runs" "$@"
for n in $nights; do cat "$dir/$n"; done
rm -r "$dir"
