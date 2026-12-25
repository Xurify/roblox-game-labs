#!/usr/bin/env bash
# Makes a Linux cloud machine ready for a game's check.sh: the tools of its rokit.toml and the Roblox types.
# Usage: bash scripts/cloud-setup.sh <slug>
# Rokit itself looks tools up through the GitHub API, which Claude's cloud sessions refuse for other repositories.
# So the pinned files are downloaded directly, and each must have the checksum written here.
set -euo pipefail
cd "$(dirname "$0")/../games/${1:?slug}"
bin="$HOME/.rokit/bin"
mkdir -p "$bin" "$HOME/.roblox-tools"

# get <tool> <repository@version> <tag> <file> <sha256>
get() {
	if ! grep -qF "\"$2\"" rokit.toml; then
		echo "rokit.toml wants another version than $2: update scripts/cloud-setup.sh" >&2
		return 1
	fi
	[ "$(cat "$bin/.$1" 2>/dev/null)" = "$5" ] && return 0
	local dir
	dir=$(mktemp -d)
	curl --max-time 20 --retry 3 -fsSL -o "$dir/a.zip" "https://github.com/${2%@*}/releases/download/$3/$4"
	echo "$5  $dir/a.zip" | sha256sum -c --quiet
	python3 -m zipfile -e "$dir/a.zip" "$dir"
	install -m 755 "$dir/$1" "$bin/$1"
	echo "$5" >"$bin/.$1"
	rm -r "$dir"
}
get rojo rojo-rbx/rojo@7.8.1 v7.8.1 rojo-7.8.1-linux-x86_64.zip 4d451aa970f3c5f2bd28382fab7998c4e4e15c2090ba5dbd59b807d6eeacd863 &
a=$!
get lune lune-org/lune@0.11.2 v0.11.2 lune-0.11.2-linux-x86_64.zip 319d7ffaca3a0c18ce3bea918f05a9c4d92baec66b9dde4b497d528bdead6b7e &
b=$!
get selene Kampfkarren/selene@0.33.0 0.33.0 selene-0.33.0-linux.zip 713a9c35758e51ca008a00f6fdc2bdfe36504a04212f06e63013fa5a6fe41168 &
c=$!
get stylua JohnnyMorganz/StyLua@2.7.0 v2.7.0 stylua-linux-x86_64-musl.zip aabe53d02e8f13a8a105a4d440f0352cb6eb4f22989f337c79bc5ef659277856 &
d=$!
get luau-lsp JohnnyMorganz/luau-lsp@1.71.0 1.71.0 luau-lsp-linux-x86_64.zip 8da6ed202c577bca5907ba40d43eb8f50c8807f427a866622c8831fdc11418c2 &
e=$!
for p in $a $b $c $d $e; do wait "$p"; done
cp ../../lab/types/globalTypes.None.d.luau "$HOME/.roblox-tools/"
for t in rojo lune selene stylua luau-lsp; do echo "$t: $("$bin/$t" --version | head -1)"; done
