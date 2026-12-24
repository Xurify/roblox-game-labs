# Thimble Town

You are shrinking. Grab something while you are big and carry it to the tiny town behind the wall.

## Play it
1. `bash scripts/check.sh` builds `build/smaller.rbxl` and runs every check.
2. Double-click `build/smaller.rbxl`, wait for Roblox Studio, press Play (F5). The world is painted and sculpted when the game starts, so the first picture takes some time (25 to 35 s in the hidden test Studio on a busy PC).
3. With friends: Test tab, Clients and Servers, 2 to 4 players. On a phone: Test tab, Device Emulator.

| | Keys | Gamepad | Phone |
|---|---|---|---|
| Walk | W A S D | left stick | left thumb |
| Look | mouse or arrows | right stick | drag on the right |
| Jump | Space | A | Jump |
| Use | E or left mouse button (hold for some) | X | Use |
| Put the thing down | Q | B | Drop |
| Keep something at the end | 1 to 5 or click | left, up, right | tap |

**F2** or the small **T** opens the tester panel (only in Studio): any size, every preparation, wake the cat, 8 seconds left, a town of 0, 4 or 12 things, leave and come back, delete the save.

## Look into it
- `REPORT.md`: how it plays today, what was measured, what is missing.
- `NOTES.md`: for whoever builds next: where is what, what may be changed, how to test.
- `docs/design.md`: the game on one page, and which file is what.
- `docs/decisions.md`: every choice with its reason and how sure we are.
- `docs/sounds.md`: every sound with its number.
- `lune run scripts/play 100 1`: how simulated players do with each way.
- `lune run scripts/lost 200 1`: press anything, does it ever get stuck?
- `bash lab/go.sh a "train+cup" 200`: a real play-test in a hidden Studio, pictures in `lab/out/smaller-a`.
