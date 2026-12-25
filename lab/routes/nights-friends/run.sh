#!/bin/bash
# run.sh ["4, 5"] [seconds]: two players in these nights, hidden. Prints what both clients saw.
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/../../.."
N="${1:-4, 5, 6, 7}"; T="${2:-150}"
OUT=lab/out/nights-friends
mkdir -p $OUT; rm -f $OUT/run/*.log
sed "s/NIGHTS/$N/g" lab/routes/nights-friends/friends.client.luau >$OUT/friends.client.luau
python - <<'PY'
import json
p = json.load(open("games/the-way-you-came/default.project.json"))
def fix(n):
    for k, v in n.items():
        if k == "$path": n[k] = "../../../games/the-way-you-came/" + v
        elif isinstance(v, dict): fix(v)
fix(p["tree"])
p["tree"]["StarterPlayer"]["StarterPlayerScripts"]["Friends"] = {"$path": "friends.client.luau"}
json.dump(p, open("lab/out/nights-friends/friends.project.json", "w"))
PY
rojo build $OUT/friends.project.json -o $OUT/friends.rbxl
timeout $(( $T + 120 )) python lab/mp.py $OUT/friends.rbxl $OUT/run --players 2 --seconds "$T" > $OUT/mp.txt 2>&1
grep -ahE "\] MP Player|LAB_ERR|,Error,? ?\[FLog::Creator" $OUT/run/*.log | sed -E 's/^[^]]*\] //' | grep -v "Redundant" | sort -t' ' -k3,3n -s | cut -c1-200 | head -90
