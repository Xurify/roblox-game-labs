#!/usr/bin/env bash
# Paints the pieces of the interface without Studio:  bash lab/art.sh [piece ...]  ->  lab/out/art/_page.jpg
cd "$(dirname "$0")/.." || exit 1
export PATH="$HOME/.rokit/bin:$PATH"
out=../../lab/out/art
mkdir -p "$out"
nice -n 19 lune run lab/art "$out" "$@" && python lab/art.py "$out"
