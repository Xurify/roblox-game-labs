#!/usr/bin/env bash
# Builds every game into play/<game>.rbxl. For one game: bash scripts/build-all.sh <game>
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
mkdir -p play
fail=0
for g in ${@:-$(ls games)}; do
	(cd "games/$g" && rojo build default.project.json -o "../../play/$g.rbxl" >/dev/null) && echo "play/$g.rbxl" || fail=1
done
exit $fail
