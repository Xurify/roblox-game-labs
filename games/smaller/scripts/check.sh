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
		[ "$name" = tests ] && echo "$out"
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
# the simulated evenings in two processes, next to all the other specs. The PC is shared: lowest priority
tests() {
	local pids=() bad=0 dir
	dir=$(mktemp -d)
	for i in 0 1 2; do
		nice -n 19 lune run tests/run "$SLUG" "$i" 2 >"$dir/$i" 2>&1 &
		pids+=($!)
	done
	for p in "${pids[@]}"; do wait "$p" || bad=1; done
	cat "$dir"/*
	rm -r "$dir"
	return $bad
}
step tests tests

echo "elapsed $(($(date +%s%3N) - start))ms (target < 5000ms)"
[ "$fail" -eq 0 ] && echo "CHECK PASSED" || echo "CHECK FAILED"
exit "$fail"
