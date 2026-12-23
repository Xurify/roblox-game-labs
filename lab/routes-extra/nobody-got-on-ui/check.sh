#!/usr/bin/env bash
# format, lint and types only, in two seconds
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/../../../games/nobody-got-on" || exit 1
stylua src tests; selene src | grep -A5 "^error\|^warning" | head -40
rojo sourcemap default.project.json -o sourcemap.json >/dev/null
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="$HOME/.roblox-tools/globalTypes.None.d.luau" --no-strict-dm-types src 2>&1 | grep -v "INFO\|WARN" | sed 's/.*nobody-got-on.src.//' | head -${1:-20}
