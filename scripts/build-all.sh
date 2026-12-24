#!/usr/bin/env bash
# Builds every game into latest/<game>.rbxl. For one game: bash scripts/build-all.sh <game>
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
mkdir -p latest
fail=0
for g in ${@:-$(ls games)}; do
	(cd "games/$g" && rojo build default.project.json -o "../../latest/$g.rbxl" >/dev/null) && echo "latest/$g.rbxl" || fail=1
done
exit $fail
