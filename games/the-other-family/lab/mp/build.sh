#!/usr/bin/env bash
# A test build in which every client plays by itself: bash lab/mp/build.sh
# then from the worktree root: python lab/mp.py games/the-other-family/build/mp.rbxl lab/out/mp --players 2 --seconds 90
cd "$(dirname "$0")/../.." || exit 1
python - <<'PY'
import json
d = json.load(open("default.project.json"))
d["tree"]["StarterPlayer"]["StarterPlayerScripts"]["Auto"] = {"$path": "lab/mp/Auto.client.luau"}
json.dump(d, open("mp.project.json", "w"))
PY
rojo build mp.project.json -o build/mp.rbxl
rm -f mp.project.json
