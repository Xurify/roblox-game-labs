# The Other Family

Two families live in the same house and cannot see each other, only what the others move. Scare them out before they scare you out.

First version: one house, one complete round, plain shapes. The look comes next. What the game is: [docs/design.md](docs/design.md). Why it is like that: [docs/decisions.md](docs/decisions.md). For the next builder: [docs/next.md](docs/next.md).

## Play it
1. `bash scripts/check.sh` builds `build/the-other-family.rbxl` and runs every check.
2. Double-click `build/the-other-family.rbxl`, press Play (F5), click Play.
3. With friends: Test tab > Clients and Servers. Phone: Test tab > Device emulator.

| | Keys | Gamepad | Touch |
|---|---|---|---|
| Walk | W A S D | left stick | left half of the screen |
| Look | mouse or arrow keys | right stick | right half |
| Use | E or left click | X or R2 | big button |
| Light on, off | Q or F | Y | small button |

F2 opens the tester panel (only in Studio): frighten me, frighten one of them, end the round, 1 minute rounds, level, music box, jack-in-the-box, leave and come back, show the end again.

## Measure
- `lune run scripts/fair even 1 200` equal families, `... rattle` waiting against rattling, `... skill` good against weak bots
- `lune run scripts/seat 1 60 0.4 1` what one real player notices and gives (player strength, level)
- `lune run scripts/level 60` how much the level matters
- `lune run scripts/gap` the longest calm stretches, `lune run scripts/gap 12` what happened in one
- Play-test with real keys, from the repo root: `python lab/playtest.py the-other-family --routes games/the-other-family/lab/route --seconds 640 --out lab/out/x`
- Two players: `bash lab/mp/build.sh`, then `python lab/mp.py games/the-other-family/build/mp.rbxl lab/out/mp --players 2 --seconds 90`
