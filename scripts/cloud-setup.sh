#!/usr/bin/env bash
# Makes a Linux cloud machine ready for a game's check.sh: the tools of rokit.toml and the Roblox types.
# Usage: bash scripts/cloud-setup.sh <slug>
set -euo pipefail
cd "$(dirname "$0")/../games/${1:?slug}"
ROKIT=1.2.0
if [ ! -x "$HOME/.rokit/bin/rokit" ]; then
	dir=$(mktemp -d)
	curl --max-time 20 --retry 3 -fsSL -o "$dir/rokit.zip" \
		"https://github.com/rojo-rbx/rokit/releases/download/v$ROKIT/rokit-$ROKIT-linux-x86_64.zip"
	python3 -m zipfile -e "$dir/rokit.zip" "$dir"
	chmod +x "$dir/rokit"
	"$dir/rokit" self-install
	rm -r "$dir"
fi
export PATH="$HOME/.rokit/bin:$PATH"
rokit install --no-trust-check
mkdir -p "$HOME/.roblox-tools"
cp ../../lab/types/globalTypes.None.d.luau "$HOME/.roblox-tools/"
