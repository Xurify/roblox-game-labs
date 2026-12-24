#!/usr/bin/env bash
# Shows one part alone in the hidden Studio and brings its pictures back.
#   bash scripts/demo.sh <part> [seconds] [device]     part = a folder in src/client with a Demo.luau in it, e.g. Folk, or Plain
# Pictures and log: lab/out/demo-<part>/the-bus-game. Fails when a script failed.
set -u
export PATH="$HOME/.rokit/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
part="$1" seconds="${2:-90}" device="${3:-}"
out="../../lab/out/demo-$part"
rm -rf "$out"
mkdir -p "$out"
sed "s|\"Workspace\": {|\"Workspace\": { \"\$attributes\": { \"Demo\": \"$part\"${SHOW:+, \"FolkShow\": \"$SHOW\", \"UiDemo\": \"$SHOW\", \"WaterDemo\": \"$SHOW\"} },|" default.project.json >demo-$part.project.json
rojo build demo-$part.project.json -o "$out/the-bus-game.rbxl" >/dev/null || { rm -f demo-$part.project.json; exit 1; }
rm -f demo-$part.project.json
cd ../.. || exit 1
python lab/playtest.py the-bus-game --builds "$PWD/lab/out/demo-$part" --routes lab/routes-extra/the-bus-game-demo \
	--seconds "$seconds" --out "lab/out/demo-$part" ${device:+--device "$device"}
log="lab/out/demo-$part/the-bus-game/output.log"
grep -a "ASK\|MOMENT\|SAY\| Error \|DEMO" "$log" | cut -c1-240 | sort | uniq -c | sort -rn | head -30
grep -aq "DEMO done" "$log" && ! grep -aq " Error " "$log"
