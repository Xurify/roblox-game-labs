#!/usr/bin/env bash
# Two players in the hidden lab: friends.sh 2 <seconds> <fresh outdir> [trip|cases|late|late-stop|late-wave|miss].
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
extra=()
case "${4:-1}" in
	late|late-stop|late-wave)
		[[ ${1:-2} == 2 ]] || exit 2
		trip=1
		if [[ "$4" == late-wave ]]; then trip=2; fi
		sed "s/^local TRIP = 1$/local TRIP = $trip/" "$here/scripts/friends/Auto.client.luau" >"$copy/src/client/Auto.client.luau"
		sed "s/\"late\"/\"$4\"/" "$here/scripts/friends/Arrival.server.luau" >"$copy/src/server/Arrival.server.luau"
		extra+=(--stagger)
		;;
	miss)
		sed "s/^local MISS = false/local MISS = true/" "$here/scripts/friends/Auto.client.luau" >"$copy/src/client/Auto.client.luau"
		;;
	cases|drop-curled|drop-sleeper)
		cp "$here/scripts/friends/Auto.client.luau" "$here/scripts/friends/Cases.luau" "$copy/src/client/"
		sed "s/\"cases\"/\"$4\"/" "$here/scripts/friends/Cases.server.luau" >"$copy/src/server/Cases.server.luau"
		if [[ "$4" == drop-curled ]]; then extra+=(--stagger); fi
		# Delay one receiver's reliable messages in the copy only. No global Studio settings.
		sed -i '/^tell.OnClientEvent:Connect/a\	if me.UserId == -2 then task.wait(0.25) end' "$copy/src/client/Main.client.luau"
		;;
	*[!0-9]*) echo "Expected a trip number, cases or late" >&2; exit 2 ;;
	*) sed "s/^local TRIP = 1$/local TRIP = ${4:-1}/" "$here/scripts/friends/Auto.client.luau" >"$copy/src/client/Auto.client.luau" ;;
esac
rojo build "$copy" -o "$out/friends.rbxl" >/dev/null
python -u "$here/../../lab/mp.py" "$out/friends.rbxl" "$out" --players "${1:-2}" --seconds "${2:-310}" --captures --release-editor "${extra[@]}"
if [[ ${1:-2} == 2 ]]; then
	python "$here/scripts/friends/compare.py" "$out"
fi
