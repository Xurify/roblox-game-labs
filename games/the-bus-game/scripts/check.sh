#!/usr/bin/env bash
# One command for the whole sandbox loop: format, lint, types, build, tests.
# Usage: bash scripts/check.sh   (run from anywhere). What does not need the other runs at the same time.
set -uo pipefail
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
SLUG="$(basename "$PWD")"
DEFS="$HOME/.roblox-tools/globalTypes.None.d.luau"
start=$(date +%s%3N)
dir=$(mktemp -d)
mkdir -p build

# step <name> <command...>: keeps what it says in a file, and its exit code beside it
step() {
	local name="$1"
	shift
	"$@" >"$dir/$name" 2>&1
	echo $? >"$dir/$name.code"
	return "$(cat "$dir/$name.code")"
}
types() {
	step sourcemap rojo sourcemap default.project.json -o sourcemap.json &&
		step types luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="$DEFS" --no-strict-dm-types src
}
# the specs, in 24 small parts, never more than 8 at a time: no part keeps the others waiting
specs() {
	local bad=0 at_once
	at_once=$(nproc 2>/dev/null || echo 6)
	[ "$at_once" -gt 8 ] && at_once=8
	seq 0 23 | dir="$dir" SLUG="$SLUG" xargs -P "$at_once" -I{} sh -c 'lune run tests/run "$SLUG" {} 24 >"$dir/part{}" 2>&1' || bad=1
	cat "$dir"/part*
	awk '/^tests:/ { p += $2 } END { print "all tests: " p " passed" }' "$dir"/part*
	return $bad
}
# the specs look into the built place, so they come after it
place() {
	step build rojo build default.project.json -o "build/$SLUG.rbxl" && step tests specs
}
step format stylua --check src tests &
step lint selene src &
types &
place &
wait

fail=0
for name in format lint sourcemap types build tests; do
	code=$(cat "$dir/$name.code" 2>/dev/null || echo "not run")
	if [ "$code" = 0 ]; then
		echo "ok   $name"
		[ "$name" = tests ] && cat "$dir/tests"
	else
		echo "FAIL $name"
		[ -f "$dir/$name" ] && tail -40 "$dir/$name"
		fail=1
	fi
done
rm -r "$dir"
echo "elapsed $(($(date +%s%3N) - start))ms"
[ "$fail" -eq 0 ] && echo "CHECK PASSED" || echo "CHECK FAILED"
exit "$fail"
