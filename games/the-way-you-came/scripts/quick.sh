#!/usr/bin/env bash
# Format, lint and types only: a few seconds.
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
stylua src tests
selene src
rojo sourcemap default.project.json -o sourcemap.json >/dev/null
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="$HOME/.roblox-tools/globalTypes.None.d.luau" --no-strict-dm-types src 2>&1 | grep -v "INFO\|WARN"
