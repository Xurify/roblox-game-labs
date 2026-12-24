# The Other Family

Two families live in the same house and cannot see each other, only what the others move. Scare them out before they scare you out.

First version: one house, one complete round. Interface and transitions are finished, the house and the people are still plain shapes. What the game is: [docs/design.md](docs/design.md). Why it is like that: [docs/decisions.md](docs/decisions.md). For the next builder: [NOTES.md](NOTES.md). What was measured: [REPORT.md](REPORT.md).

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
| Settings | P, or the cog | Select | the cog |
| A flight takes too long | any key | A | tap |

F2 opens the tester panel (only in Studio): frighten me, frighten one of them, end the round, 1 minute rounds, level, music box, jack-in-the-box, leave and come back.

## Measure
- `lune run scripts/fair even 1 200` equal families, `... rattle` waiting against rattling, `... skill` good against weak bots
- `lune run scripts/seat 1 60 0.4 1` what one real player notices and gives (player strength, level)
- `lune run scripts/level 60` how much the level matters
- `lune run scripts/replay 1 60` is there a replay after every round
- `lune run scripts/gap` the longest calm stretches, `lune run scripts/gap 12` what happened in one
- Every play-test with its command: [NOTES.md](NOTES.md)
