#!/usr/bin/env bash
# One command for the whole sandbox loop: format, lint, types, build, tests.
# Usage: bash scripts/check.sh   (run from anywhere). Everything that does not need the other runs next to it. Target: 15 s.
set -uo pipefail
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
SLUG="$(basename "$PWD")"
DEFS="$HOME/.roblox-tools/globalTypes.None.d.luau"
PARTS=56 # of the big tests: about one each, so nobody waits for a long one
SIDE=16  # so many at once
export SLUG PARTS
start=$(date +%s%3N)
dir=$(mktemp -d)
export dir
mkdir -p build

step() { # name command...: its output goes to a file, and a file name.bad when it fails
	local name="$1"
	shift
	"$@" >"$dir/$name" 2>&1 || touch "$dir/$name.bad"
}
types() {
	rojo sourcemap default.project.json -o sourcemap.json &&
		luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="$DEFS" --no-strict-dm-types src
}
build() { rojo build default.project.json -o "build/$SLUG.rbxl"; }
# part 0: all small tests, some of them read the built place. The big ones: a queue, the next one starts when one is done
small() { [ -e "$dir/build.bad" ] || lune run tests/run "$SLUG" 0 "$PARTS"; }
big() {
	seq 1 "$PARTS" | xargs -P "$SIDE" -I{} sh -c 'lune run tests/run "$SLUG" {} "$PARTS" >"$dir/part{}" 2>&1 || touch "$dir/tests.bad"'
}
step format stylua --check src tests scripts &
step lint selene src &
step types types &
{ step build build; step tests small; } &
big &
wait

for name in format lint types build tests; do
	if [ -e "$dir/$name.bad" ]; then
		echo "FAIL $name"
		tail -40 "$dir/$name"
	else
		echo "ok   $name"
	fi
done
grep -h '  FAIL' "$dir"/part* | sort
cat "$dir"/tests "$dir"/part* | awk '/^tests: /{p += $2; f += $4} END {print "tests: " p " passed, " f " failed"}'
fail=0
ls "$dir"/*.bad >/dev/null 2>&1 && fail=1
rm -r "$dir"
echo "elapsed $(($(date +%s%3N) - start)) ms"
[ "$fail" -eq 0 ] && echo "CHECK PASSED" || echo "CHECK FAILED"
exit "$fail"
