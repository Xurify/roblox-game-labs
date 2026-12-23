#!/usr/bin/env bash
# what I hold, drawn without Studio in three seconds: lab/out/pre/a.jpg
export PATH="$HOME/.rokit/bin:$PATH"; cd "$(dirname "$0")/../../.." && mkdir -p lab/out/pre
lune run lab/routes-extra/nobody-got-on-ui/carve.luau lab/out/pre/a.json && python lab/routes-extra/nobody-got-on-ui/carve.py lab/out/pre/a.json lab/out/pre/a.jpg "${1:-900}"
