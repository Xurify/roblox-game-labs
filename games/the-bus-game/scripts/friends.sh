#!/usr/bin/env bash
# Two players in the hidden lab: friends.sh 2 <seconds> <fresh outdir> [trip].
set -eu
export PATH="$HOME/.rokit/bin:$PATH"
here="$(cd "$(dirname "$0")/.." && pwd)"
out="${3:-$here/../../lab/out/friends}"
mkdir -p "$out"
if compgen -G "$out/*_Studio_*_last.log" >/dev/null; then
	echo "Choose a fresh output directory to keep the client logs separate." >&2
	exit 2
fi
copy=$(mktemp -d "$out/copy.XXXXXX")
trap 'rm -rf "$copy"' EXIT
cp -r "$here/src" "$here/default.project.json" "$copy/"
sed "s/^local TRIP = 1$/local TRIP = ${4:-1}/" "$here/scripts/friends/Auto.client.luau" >"$copy/src/client/Auto.client.luau"
rojo build "$copy" -o "$out/friends.rbxl" >/dev/null
python -u "$here/../../lab/mp.py" "$out/friends.rbxl" "$out" --players "${1:-2}" --seconds "${2:-310}" --captures --release-editor
if [[ ${1:-2} == 2 ]]; then
	python "$here/scripts/friends/compare.py" "$out"
fi
