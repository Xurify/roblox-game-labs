#!/usr/bin/env bash
# Only format, lint, types and the build: enough after a change to the look.  bash lab/quick.sh
set -u
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
stylua src || exit 1
selene src 2>&1 | grep -vE '^(Results|0 errors|0 warn|0 parse|$)' | head -40
rojo sourcemap default.project.json -o sourcemap.json >/dev/null
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="$HOME/.roblox-tools/globalTypes.None.d.luau" --no-strict-dm-types src 2>&1 | grep -E 'Error|Warn' | head -40
rojo build default.project.json -o build/smaller.rbxl 2>&1 | tail -1
