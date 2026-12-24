#!/usr/bin/env bash
# One command for the whole sandbox loop: format, lint, types, build, tests.
# Usage: bash scripts/check.sh   (run from anywhere). Target: under ~5 seconds.
set -uo pipefail
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
SLUG="$(basename "$PWD")"
DEFS="$HOME/.roblox-tools/globalTypes.None.d.luau"
start=$(date +%s%3N)
fail=0

step() {
	local name="$1" out
	shift
	if out=$("$@" 2>&1); then
		echo "ok   $name"
	else
		echo "FAIL $name"
		echo "$out" | tail -40
		fail=1
	fi
}

step format stylua --check src tests
step lint selene src
step sourcemap rojo sourcemap default.project.json -o sourcemap.json
step types luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="$DEFS" --no-strict-dm-types src
mkdir -p build
step build rojo build default.project.json -o "build/$SLUG.rbxl"
# the specs in three parts at the same time
for i in 1 2 3; do lune run tests/run "$SLUG" $i 3 >"build/tests$i.txt" 2>&1 & pids[i]=$!; done
for i in 1 2 3; do
	if wait "${pids[i]}"; then echo "ok   $(tail -1 "build/tests$i.txt")"; else echo "FAIL tests, part $i"; tail -40 "build/tests$i.txt"; fail=1; fi
done

echo "elapsed $(($(date +%s%3N) - start))ms (target < 5000ms)"
[ "$fail" -eq 0 ] && echo "CHECK PASSED" || echo "CHECK FAILED"
exit "$fail"
