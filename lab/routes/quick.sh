#!/bin/bash
# quick.sh: format, lint, types, build. No tests.
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/../../games/the-way-you-came" || exit 1
stylua src tests || exit 1
selene src | grep -v "^$\|Results\|errors\|warnings" | head -30
rojo sourcemap default.project.json -o sourcemap.json >/dev/null
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="$HOME/.roblox-tools/globalTypes.None.d.luau" --no-strict-dm-types src 2>&1 | grep -v "INFO\|WARN" | sed 's/.*Client\///' | cut -c1-260 | head -30
mkdir -p build; rojo build default.project.json -o build/the-way-you-came.rbxl | grep -v "Building\|Built"
