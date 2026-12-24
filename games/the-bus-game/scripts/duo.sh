#!/usr/bin/env bash
# Duo real-client benchmark runner:
#   bash scripts/duo.sh <players> <seconds> <fresh outdir> <trip|join-land|join-water>
set -eu
export PATH="$HOME/.rokit/bin:$PATH"
here="$(cd "$(dirname "$0")/.." && pwd)"
players="${1:-2}"
seconds="${2:-260}"
out="${3:-$here/../../lab/out/duo-run}"
mode="${4:-1}"
mkdir -p "$out"
if compgen -G "$out/*_Studio_*_last.log" >/dev/null; then
	echo "Choose a fresh output directory." >&2
	exit 2
fi
copy=$(mktemp -d "$out/copy.XXXXXX")
trap 'rm -rf "$copy"' EXIT
cp -r "$here/src" "$here/default.project.json" "$copy/"
extra=()
trip=1
case "$mode" in
	join-land)
		trip=1
		sed "s/^local TRIP = 1$/local TRIP = $trip/; s/^local PLAYERS = 2$/local PLAYERS = $players/; s/^local MODE = \"trip\"/local MODE = \"join-land\"/" "$here/scripts/duo/Duo.client.luau" >"$copy/src/client/Duo.client.luau"
		cp "$here/scripts/duo/Join.server.luau" "$copy/src/server/Join.server.luau"
		extra+=(--stagger)
		;;
	join-water)
		trip=6
		sed "s/^local TRIP = 1$/local TRIP = $trip/; s/^local PLAYERS = 2$/local PLAYERS = $players/; s/^local MODE = \"trip\"/local MODE = \"join-water\"/" "$here/scripts/duo/Duo.client.luau" >"$copy/src/client/Duo.client.luau"
		sed 's/"join-land"/"join-water"/' "$here/scripts/duo/Join.server.luau" >"$copy/src/server/Join.server.luau"
		extra+=(--stagger)
		;;
	*[!0-9]*)
		echo "Expected trip number (1, 3, 6) or join-land / join-water" >&2
		exit 2
		;;
	*)
		trip="$mode"
		sed "s/^local TRIP = 1$/local TRIP = $trip/; s/^local PLAYERS = 2$/local PLAYERS = $players/" "$here/scripts/duo/Duo.client.luau" >"$copy/src/client/Duo.client.luau"
		;;
esac
rojo build "$copy" -o "$out/duo.rbxl" >/dev/null
python -u "$here/../../lab/mp.py" "$out/duo.rbxl" "$out" --players "$players" --seconds "$seconds" --captures --release-editor "${extra[@]}"
python "$here/scripts/duo/bench.py" "$out" --json "$out/metrics.json"
