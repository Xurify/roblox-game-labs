# Notes for the next builder

> **Read `docs/who-builds-what.md` and `docs/look.md` first (new, 2026-12-23, 17:25, from the lead). They win over your prompt.**

**State (2026-12-23, night):** one game. World, interface and transitions are merged on `feat/five-more-minutes-prototype`. The whole round is playable alone and with friends. Nothing is pushed.

## Interface and transitions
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

**Hooks in shared files:**
- `Look/Ground`: `Ground.raw()` and `Ground.taken` (Gather and Turn move or copy its cloth).
- `Session.hurry` and `Config.Skip`: any key hurries the way.
- `Sim/Land.height`: the wave of a new layer swells over 0.7 s. Before, it jumped up 5.5 studs in one frame.
- `Eye.dream`: goes to your own eyes under a fold.
- `Watch.phase` begins with "title".

**Where the two halves hold hands:**
- The bedroom and its things are built first. Dream, sky, figures and the copy for the layer change are sewn while the title is on the screen (`sewn` in the main script). E before that is remembered (`again`).
- `Far.seen(on)`: headboard, lamp and big clock exist only while you are in the dream, or you see them through the small window.
- `Room.cover(slot, on)`: the blanket of a bed gives way to the moving one of `Moments/Quilt`. `Room.front(k)`: soft light from the camera, 0.22 at the title, 0.9 at the clock.
- `Gather` also takes `Far`, the tassels (`Far.fringe`), the caps of the figures (`one.tail`) and whatever stands in a child folder `Far` of a fold.
- `Turn.wear(most)` sews the copy of the old land in the cloth of the layer you are in, 60 cells a frame, between two changes.
- `Ground.covered`: when the blanket or the seam hides the land it is dressed at once, otherwise at most 900 cells a frame.
- `Eye.glance(yaw, k)`: under a fold your eyes go to whoever comes, until you look about yourself.
- `Mood` swings the canopy with the bell (`SkyboxOrientation`).
- The blanket is sewn for a bed 6.6 wide, its foot 5.45 from the middle, its top 3.2 above the floor.

**EditableMeshes that stay open:** Ground, Quilt, Turn and a few small ones, about eight. Everything else goes through the queue of `Kit/Mesh`.

**Look at it:** `bash games/five-more-minutes/scripts/lab/moments.sh <name> 125 "layer tuck alarm"` from the root of the worktree plays the changes, puts twelve pictures of each on a sheet and says whether the camera jumped. Names: open fall hide layer tuck alarm.

## Where is what
| Part | File | May the look builder touch it? |
|---|---|---|
| Every number of the rules | `src/shared/Config.luau` | no |
| The dream: things, hearing, catching, folds, alarm | `src/shared/Sim/Dream.luau` | no |
| Shape of the ground (server, feet and picture use the same function) | `src/shared/Sim/Land.luau` | only with `lune run scripts/odds` and the tests afterwards |
| List of things, weights, odds | `src/shared/Sim/Things.luau` | no |
| What server and client say | `src/shared/Contract.luau` | no |
| Order of an evening, one frame | `src/client/Main.client.luau` | only with `scripts/lab/moments.sh` afterwards |
| Camera: home, dream, in her arms | `src/client/Eye.luau`; the ways between are `Moments/Evening` | yes |
| Everything you see | `src/client/Look/*` | yes, replace freely; keep the functions named at the top of each file |
| Words and buttons | `src/client/Hud.luau` calls `src/client/Ui/*` | yes, no new words |
| Sounds | `src/client/Sound.luau` + `docs/sounds.md` | yes |

## The world: what sits where (`src/client/Look`)
| File | What |
|---|---|
| `Cloth.luau` | Every surface, painted in code. `Cloth.square(i, j, layer?)` -> colour, stuff, star, seams of one piece of the quilt; `Cloth.cell(stuff, star, cx, cz, seams?, size?)` -> where that piece is in the one big picture (size 1 near, 2 from about 60 studs, 3 on the horizon). `Cloth.took` = seconds each picture took |
| `Canopy.luau` | The sky: hanging cloth, sewn stars. Six faces, painted once |
| `Ground.luau` | The quilt. `Ground.cut(r, c, layer, size?)` = places and colours of one cell, `Ground.home(k)` = back to the cloth of your blanket on the way up, `Ground.raw()` and `Ground.taken` for the transitions |
| `Mood.luau` | Light for each of the six layers, `THREAD` and `GLOW` = how much the thread glows |
| `Layers.luau` | What stands on the quilt in each layer (feathers and flowers, wool grass, coats, spools, bricks, pins), and the zip of layers 3 and 4 (only to look at, nobody can fall in). `SMALL` things throw a shadow only within about 55 studs |
| `Far.luau` | Headboard with a sock over it, lamp, big clock, sheets around the world, tassels at the hem, the hole in the canopy you came through (smaller in every layer). `seahill` = the last sheets rise a little: the engine draws a dark line along the horizon and they hide it |
| `Tuckers.luau` | The one who tucks in. Drawn 3.6 studs behind the point of the rules (`BACK`), so that her hands are on it. `drag` = the rope of her cap |
| `Things.luau` | `Things.life(model, id, t, k)` makes a thing move in your hands |
| `Room.luau`, `Attic.luau` | Bedroom; chair, clothes, books, paper mobile. `Room.garland.Parent = nil` takes the name of the game off the wall |
| `../Bodies.luau` | Night cap, night shirt, slippers. In bed (`tucked`) the lower half of the shirt and the slippers are hidden, or they come through the blanket |

## Things that cost time
- A `BillboardGui` inside a `ScreenGui` is not drawn. It has to sit in PlayerGui itself.
- The hidden test window sends arrow keys as number keys (KeypadFour, KeypadSix), and loses keys pressed in the first two or three seconds.
- The server moves a body 0.4 s after it said so. Until then the client already draws the way, so nobody sees a jump. Keep that order.
- The bedroom hangs 320 studs above the middle of the dream (`Shared/Place`). Light and fog run on the height of the camera, so there is nothing to switch.
- The ground is one editable mesh of 65 x 65 points; rows are moved in turn, about 30 whole passes a second.
- `Mesh.loft` closes both ends unless you say `false, false`. A lid on a half tunnel shuts the way in, and from outside it looks like a boulder.
- Pictures from the test window leave out signs that float above everything. Both robot routes switch that off for the word on a thing (`Offer`).
- The camera never moves in when something is in the way. Pillows and figures get thin instead (`Dreamland.veil`, `Tuckers.veil`); new big things need the same.
- `CreateSurfaceAppearanceAsync` takes only live `EditableImage` pictures, a baked one is refused. Live pictures have no smaller copies, so wool flickers far away. `Cloth.copies` paints them into the same picture.
- `Make.shape` keeps the first shape of a name. Two files with a shape "thread" get the same one.
- The robot's report says "hidden: Dream.Blankets" while you see yourself quite well: its ray hits the invisible floor of the rules. Look at the `flag_` picture before you change the camera.
- The first E is remembered until the dream is ready (up to 12 s on a full PC). A route has to wait that long for `fall`.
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
# scripts/lab/count adds up the triangles by shape, scripts/lab/walk takes two rows of twelve pictures (the way down, she comes), scripts/lab/self looks at you from close by, scripts/lab/sights stands still in front of each sight (title, clock, first view, hole, sock, layers, zip)
# the full robot also takes fall_NN and wake_NN: python games/five-more-minutes/scripts/lab/sheet.py lab/out/<name>/five-more-minutes fall
# short ones: scripts/lab/hide (creeps under a fold, one of them comes by), scripts/lab/again (from her arms back to walking), both with --seconds 45
# pictures only, from the game's folder: bash scripts/look.sh <name> stage 200 (first look, all four sides, she comes) or deep 300 (every layer, alarm)
# from the game's folder: two players in two nights
python scripts/lab/friends.py ../../lab/out/<name>      # then: grep -h FRIENDS ../../lab/out/<name>/*.log
```

## Next, in this order
1. **Ears:** nobody has listened to a single sound. Start with the hum and the bell (docs/sounds.md).
2. **A person has to play it.** The robots say it works and that 0:30 is safe and 3:00 is a gamble. They cannot say whether it is fun.
3. After the best is 3:00 and the row is full there is nothing left to do. That is fine for this version.

## Craft words we design with
bet, telegraph (hum before sight), last known position, line of retreat, push your luck, swap or keep, mercy at the layer change, honest near miss, trophy that lives, last-second grab.
