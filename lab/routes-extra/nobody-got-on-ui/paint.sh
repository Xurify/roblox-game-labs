#!/usr/bin/env bash
# painted pictures without Studio: paint.sh <name>... -> lab/out/pre/p.jpg
export PATH="$HOME/.rokit/bin:$PATH"; cd "$(dirname "$0")/../../.." && mkdir -p lab/out/pre
lune run lab/routes-extra/nobody-got-on-ui/paint.luau lab/out/pre "$@" && python lab/routes-extra/nobody-got-on-ui/paint.py lab/out/pre lab/out/pre/p.jpg "$@"
