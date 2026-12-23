# Notes for the next builder

> **Read `docs/who-builds-what.md` and `docs/look.md` first (new, 2026-12-23, 17:25, from the lead). They win over your prompt.**

**State (2026-12-23):** the whole round is playable alone and with friends, in plain shapes. Rules, world and look are apart.

## Interface and transitions (branch wip/five-more-minutes-ui)
Everything new is in `src/client/Ui`, `src/client/Moments` and `src/first`. The main script only calls it.

| Part | File |
|---|---|
| Materials: cloth, buttons, labels, thread, painted in code | `Ui/Sew`, `Ui/Letters` (embroidered letters), `Ui/Woven` (labels), `Moments/Skin` (cloth for the world) |
| Signs | `Ui/Title`, `Ui/Home` (time, Sleep, result), `Ui/Night` (alarm clock, labels, thumbs), `Ui/Pause` (settings, key P), `Ui/Patterns` + `Ui/Shapes` (outlines on the wall), `Ui/Dial` |
| Camera of the title, falling asleep, waking; `Evening.join` keeps place and speed at every change | `Moments/Evening` |
| Waking, frame by frame | `Moments/Morning` |
| The land goes through your hands | `Moments/Gather` |
| The seam opens, one layer deeper | `Moments/Turn` |
| Wool in front of the lens; you under a fold | `Moments/Flaps`, `Moments/Under` |
| Blanket, sheet and ropes, feathers, eyelids | `Moments/Quilt`, `Net`, `Down`, `Lids`, `src/first/Shut.client.luau` |

**Two rules that cost a bug each:**
- Whatever moves the body or the camera at once (held, let go, put somewhere) has to count up `leaps` in the main script. `Evening.join` then turns it into one move.
- Nothing called from the frame may wait. Painting (`Sew.*`) and measuring letters both wait. Paint the piece when the module loads.

**Hooks in shared files, keep them when you merge:**
- `Look/Ground`: `Ground.raw()` and `Ground.taken` (Gather and Turn move or copy its cloth).
- `Session.hurry` and `Config.Skip`: any key hurries the way.
- `Sim/Land.height`: the wave of a new layer swells over 0.7 s. Before, it jumped up 5.5 studs in one frame.
- `Eye.dream`: goes to your own eyes under a fold.
- `Watch.phase` begins with "title".

**When the world of branch wip/five-more-minutes comes in:**
- Its own journeys (`Eye.over`, `Eye.fall`, `Eye.rise`, the boards of the floor, `Hud.light`) are replaced by `Moments/Evening` and `Moments/Morning`.
- Things in folders other than `workspace.Dream` (for example `Look/Far`) are not pulled along by Gather yet. Hand them over in `away`, or let them fade.
- The blanket is sewn for a bed 6.6 wide, its foot 5.45 from the middle, its top 3.2 above the floor.

**EditableMeshes that stay open:** Ground, Quilt, Turn. Everything else goes through the queue of `Kit/Mesh`.

**Look at it:** `bash games/five-more-minutes/scripts/lab/moments.sh <name> 125 "layer tuck alarm"` from the root of the worktree plays the changes, puts twelve pictures of each on a sheet and says whether the camera jumped. Names: open fall hide layer tuck alarm.

## Where is what
| Part | File | May the look builder touch it? |
|---|---|---|
| Every number of the rules | `src/shared/Config.luau` | no |
| The dream: things, hearing, catching, folds, alarm | `src/shared/Sim/Dream.luau` | no |
| Shape of the ground (server, feet and picture use the same function) | `src/shared/Sim/Land.luau` | only with `lune run scripts/odds` and the tests afterwards |
| List of things, weights, odds | `src/shared/Sim/Things.luau` | no |
| What server and client say | `src/shared/Contract.luau` | no |
| Order of an evening, one frame | `src/client/Main.client.luau` | the timing of the two journeys: `floorOf`, `bodyOf`, `shine` |
| Camera poses | `src/client/Eye.luau` (`fall`, `rise`, `home`, `dream`) | yes |
| Everything you see | `src/client/Look/*` | yes, replace freely; keep the functions named at the top of each file |
| Words and buttons | `src/client/Hud.luau` | yes, no new words |
| Sounds | `src/client/Sound.luau` + `docs/sounds.md` | yes |

## Things that cost time
- A `BillboardGui` inside a `ScreenGui` is not drawn. It has to sit in PlayerGui itself.
- The hidden test window sends arrow keys as number keys (KeypadFour, KeypadSix), and loses keys pressed in the first two or three seconds.
- The server moves a body 0.4 s after it said so. Until then the client already draws the way, so nobody sees a jump. Keep that order.
- The bedroom hangs 320 studs above the middle of the dream (`Shared/Place`). Light and fog run on the height of the camera, so there is nothing to switch.
- The ground is one editable mesh of 65 x 65 points; rows are moved in turn, about 30 whole passes a second.
- `Mesh.loft` closes both ends unless you say `false, false`. A lid on a half tunnel shuts the way in, and from outside it looks like a boulder.
- Pictures from the test window leave out signs that float above everything. Both robot routes switch that off for the word on a thing (`Offer`).
- The camera never moves in when something is in the way. Pillows and figures get thin instead (`Dreamland.veil`, `Tuckers.veil`); new big things need the same.
- A tester skip moves the time of the dream. Whoever lies in somebody's arms is moved with it, or they would wake at once.
- A test Studio can hang while it starts: nothing but `_wrap.luau` in the folder after three minutes while your own Studio process is running. Stop only that one (its path has your worktree in it) and start again.

## Test it
```
bash scripts/check.sh                                   # everything without a window, about 8 s
lune run scripts/odds 300                               # how often simulated players come home, 25 s
# from the root of the worktree, hidden window, one at a time:
export LAB_STUDIOS=6
python lab/playtest.py five-more-minutes --routes games/five-more-minutes/scripts/lab --seconds 330 --out lab/out/<name>
python lab/playtest.py five-more-minutes --routes games/five-more-minutes/scripts/lab/phone --device iphone_14 --seconds 80 --out lab/out/<name>
# short ones: scripts/lab/hide (creeps under a fold, one of them comes by), scripts/lab/again (from her arms back to walking), both with --seconds 45
# from the game's folder: two players in two nights
python scripts/lab/friends.py ../../lab/out/<name>      # then: grep -h FRIENDS ../../lab/out/<name>/*.log
```

## Next, in this order
1. **Look:** bedroom and dream in real cloth; the two journeys (`Eye.fall`, `Eye.rise`, `Mood`, `floorOf`). The way up already turns the land into a blanket seen from above; it could end as the very blanket on your bed. Now a cream light covers the last step.
2. **Ears:** nobody has listened to a single sound. Start with the hum and the bell (docs/sounds.md).
3. **A person has to play it.** The robots say it works and that 0:30 is safe and 3:00 is a gamble. They cannot say whether it is fun.
4. After the best is 3:00 and the row is full there is nothing left to do. That is fine for this version.

## Craft words we design with
bet, telegraph (hum before sight), last known position, line of retreat, push your luck, swap or keep, mercy at the layer change, honest near miss, trophy that lives, last-second grab.
