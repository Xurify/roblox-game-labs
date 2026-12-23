#!/usr/bin/env bash
# check.sh with short error lines
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." && stylua src tests lab && stylua src tests lab && bash scripts/check.sh > /tmp/dttc.txt 2>&1; r=$?
grep -v "^\[" /tmp/dttc.txt | sed -E 's/^e:.*client.(\w+\.luau) \[[^]]*\]/\1 /' | cut -c1-230 | head -${1:-30}
exit $r
