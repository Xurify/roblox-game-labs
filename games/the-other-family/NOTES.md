# Notes for whoever builds on

What the game is: [docs/design.md](docs/design.md). How it should look: [docs/look.md](docs/look.md). Who does what: [docs/who-builds-what.md](docs/who-builds-what.md). Why it is like that: [docs/decisions.md](docs/decisions.md).

## Craft vocabulary
- **Quiet**: seconds since your own family last moved something in this room. The one resource of the game.
- **Strong**: a fright of 55 or more. Only these count.
- **Gold**: one of the others looks at the thing in your reach, so now it would be strong (once it was quiet).
- **Sign**: something you see or hear of the others.
- **Tell**: their lantern. Where it shines is where they look.
- **Nerves**: three strong frights and you are outside for 10 s.
- **Director**: brings company to a player who waits, or whom nobody has frightened.
- **Clip**: the best fright of the round, recorded by the server, shown from both sides at the end.

## Where is what
| Place | What |
|---|---|
| `src/shared/Config.luau` | every number of the rules |
| `src/shared/Sim/House` | every size and place: cells, openings, things, furniture, boards, windows. Walls, bots and specs follow it |
| `src/shared/Sim/Round` | one round: things, looks, frights, score, clock, clip |
| `src/shared/Sim/Fright` | how strong a fright is |
| `src/shared/Sim/Bots` | the relatives and the others, and the director |
| `src/shared/Sim/Post` | who may know what. Everything a client gets goes through here |
| `src/shared/Sim/Profile` | what stays: best, level, rounds, new things |
| `src/shared/Contract.luau` | every message between server and client, in words |
| `src/server` | `Main` remotes, `Game` seats, rounds and walk check, `Save` |
| `src/client/Main.client` | glue: messages in, picture, hand, sending. The state is `title`, `play`, `out` or `end` |
| `src/client/Look/*` | everything you see in the world |
| `src/client/Sound`, `Kit/Sfx` | everything you hear. All asset numbers are in `Sound` |
| `src/client/Hud`, `Ui`, `End`, `Stage` | screen in play, buttons and letters, the end, the double picture. The title is in `Main.client` ("the title") |
| `src/client/Walk`, `Input` | walking and looking; keys, touch, gamepad |
| `src/client/Watch` | what the test routes read. Nothing in the game depends on it |

## The world: what you may change
Everything inside `src/client/Look/`. The rules never look at a part, a colour or a light, and nothing in the world collides: walking is computed from `Sim/House`. Keep these doors, the rest of the client uses them and nothing else:

| Module | What the rest needs from it |
|---|---|
| `World` | `World.new(season)` yields while it draws, `World.loaded` 0 to 1, `World.took` seconds; `World.Origin`, `:at(x, z, height)`, `.props[id]`, `:paint(season)`, `:reset(things, moved, season)`, `:wake(id)`, `:step(dt)`, `:print`, `:breath`, `:front(0..1)` swings both halves of the front on hinges, `:door(0..1 or nil)` front door, nil = opens by itself for a camera close to it, `:merge(from, 0..1)` lets the other season flow through the house |
| `World`, for the double picture | `World.set(cell, parent, origin, x0, x1)`: 17 studs of one room, open at the front, with its furniture; fills itself in about half a second. Also for the four stairs. `World.foot(...)` where a thing stands |
| `Things` | `Things.build(def, parent, foot, season)` gives a prop: `.model`, `.kind`, `.on`, `.light`, `.flame`, `set(on, instant?)`, `pulse()`, `place(CFrame)`, `step(dt)` true while it moves, `shed(family)` it jumps and leaves or snow fly off, `season(1 or 2)`, `middle()`. `Things.isPulse(kind)` |
| `Folk` | `Folk.new(name, family, parent)` never yields: `place(feet, yaw, speed, dt)` every frame, `light(on)`, `jump()`, `fade(0..1)`, `look(yaw, pitch)` turns the head (`look()` = free again), `wave(on)`, `destroy()`, `.pos`, `.lantern`. The end hangs the name on `rig.groups.body.parts[1].part` |
| `Lantern` | `Lantern.new(season, parent, mine?)`: `place`, `on`, `fall(floor height, done)`, `destroy`, `.cf`, `.lit` |
| `Season` | `set`, `merge`, `fright(0..1)` (also makes the lamps swing and dust fall), `dark(on)`, `eye(house studs)` narrow focus from the garden |
| `Paint` | colours. The rest uses `Gold`, `Ink`, `White` |
| `Make` | `Stage` uses `Make.part` |

How it is drawn, from the paint to the picture:

| Module | What |
|---|---|
| `Look/Skins` | 18 surfaces painted in code (wood, wallpaper, tiles ...). See them without Studio: `lune run scripts/skins <folder>`, `python scripts/skins.py <folder>` |
| `Kit/Mesh`, `Look/Shape` | shapes. `pens("wood")` gives one mesh for each kind of surface; `Shape.keep` draws once and copies |
| `Look/Rooms`, `Decor` | walls, floors, windows, stairs; furniture and what hangs about. `Rooms.warp` bends everything that is fixed to the house |
| `Look/Models` | every thing you can use |
| `Look/Outside` | front, roofs, garden, hills, sky. Whatever belongs to a season is a `Change`, `World:turn` moves them |
| `Look/Doll`, `Folk` | how people look, how they move |
| `Look/Fall` | leaves and snow in the air, and what flies off a thing |

- **Colour of a surface:** a full colour picture in a SurfaceAppearance hides the colours of the mesh. Grey surfaces are therefore a dark see-through wash over them (`TINT` in `Skins`). Measured in the test window.
- **Glowing parts** come out much brighter than their colour: use `seen(hex)` in `Outside`.
- **One picture of a place:** `SPOTS="hall1 hall1w both" bash games/the-other-family/lab/look.sh <name>`, places are listed in `lab/look`, `w` at the end = winter.

- **More decoration:** free, as long as it is flat on a wall, on the ceiling or on a table. Whatever stands on the floor goes into `House.furniture`, then people walk round it.
- **Front of the rooms (small z):** keep it low or empty. At the end the front opens and tall things there show their backs.
- **Everything directly in the folder `Front` swings with the front**, in two halves: `world.leaves`. Hang new things for the front in there with `pens(x, y)` in `Outside.front`.
- **The end picture is made of the same house**, seen from 84 studs in front of it: roof, garden and all seven rooms at once.

### Joining this world with the interface branch
Tried on a copy on 2026-12-23: code merges without a conflict and passes `check.sh`; only NOTES, README, REPORT and `docs/decisions.md` clash. Four things stand double and need one owner:
- **The front.** `Moments/Front` swings every part in `world.open` by itself and adds a door of plain parts and two lanterns. The house now has a drawn door and two hinged halves. Let `Front.open` call `world:front(amount)`, let `Front.door` call `world:door(amount)` and `world:door(nil)` when it is over, and drop the cutting and the plain door. Otherwise two hands move the same parts, because `World:step` opens the door for a camera close to it.
- **The sky.** `Moments/Sky` hangs a cloth at z 68. The hills, clouds, sun and moon in `Look/Outside` are the sky now, `world:merge` paints both seasons.
- **Leaves and snow at the end.** `world:merge` already blows them through the rooms and leaves drifts. `Moments/Drift.pour` would add a second storm.
- **Loading, the most urgent one.** `World.new(1)` in `Main.client` now takes many seconds, and `Pane.start()` runs only after it. The fogged pane has to be up *before* `World.new(1)`, wiped after it; it can follow `World.loaded`. On this branch nothing covers the empty screen while the house is drawn.

### Do not break
- A thing you can use stands out in its room, also from the door.
- The lanterns of the others are the brightest cold (or warm) spots on your side. They are how you play.
- The thing in reach has a cream outline, gold when one of them looks. Gold outlines are for nothing else.
- Never show the other family before the end. There is nothing to show either: the client does not know where they are, and `tests/secret.spec.luau` fails if that changes.
- Doors turn to glass when they swing into your face (`peek` in `Main.client`, by `LocalTransparencyModifier`).

## The interface: what you may change
All of `Hud`, `Ui`, `End`, `Stage` and the title. What comes in:
- `Hud.score / time / level / goal / nerve / lantern / focus / now / quiet / number / note / sign / edge / big / show`, called from `Main.client`. Keep names and arguments, draw them any way you like.
- `End.show(world, data, again)`, `data` is the message "over" (see `Contract`). `End.hide()` can come at any moment, also in the middle of the double picture.
- `Stage.new(clip)`, `:step(dt)` returns true when it is over, `:destroy()`. `clip.spots` says where the two stood; a person whose cell is `porch` runs out of the picture.
- Jumps without a transition today: title to play, being put outside and back, house to double picture, Again. `on.round` and `on.place` in `Main.client` are the places.
- Touch buttons are 104 and 150 px at 1080 lines and hidden on desktop. `Input.touch(use, light)` connects them.

## Test
| What | Command | Time |
|---|---|---|
| Everything that can be checked without Studio | `bash scripts/check.sh` | 10 s |
| **Every moment as a strip of 12 frames** | from the root: `python lab/playtest.py the-other-family --routes games/the-other-family/lab/moments --seconds 130 --out lab/out/m`, then `python games/the-other-family/lab/frames.py lab/out/m/the-other-family` | 3 to 4 min |
| Two whole rounds with real keys | same, `--routes games/the-other-family/lab/route --seconds 640` | 12 min |
| The tester panel, every button | `--routes games/the-other-family/lab/tester --seconds 150` | 4 min |
| A phone | `--routes games/the-other-family/lab/phone --device iphone_14 --seconds 100` | 3 min |
| Two players against each other | `bash lab/mp/build.sh`, then `python lab/mp.py games/the-other-family/build/mp.rbxl lab/out/mp --players 2 --seconds 90` | 3 min |
| Do the rules still hold | `lune run scripts/fair even 1 200`, `... rattle`, `lune run scripts/seat 1 60 0.4 1`, `lune run scripts/replay 1 60` | 30 to 60 s each |

## What costs time
- `export LAB_STUDIOS=6` first, or a play-test waits for other builders.
- A play-test needs 20 to 60 s before the title is there. Use the strips (`lab/moments`) for the look, the whole rounds only at the end.
- Pictures go missing when two are taken at once or the PC is busy ("shot failed (no capture)" in the log). The strips take them one by one; run it again if a strip has holes.
- The first click on Play can miss, because the lab's window still changes its size. The routes click again.
- The lab draws 10 to 16 frames a second and frees the mouse. That is the lab. For real numbers: `python lab/perf.py the-other-family --routes games/the-other-family/lab/moments`.
- `card.txt` complains about "one colour" and "lens blocked": autumn is one colour, and you stand with your hand on things. Read `output.log` for errors instead.
- After changing a rule, simulate about 200 rounds before you believe it; and compare old and new on the same seeds. A change that looked good on 180 rounds was nothing on 300.

## Not good yet
- Nobody has listened to the 30 new sounds in `docs/sounds.md`.
- In half of the rounds there is a stretch of about 110 seconds or more in which nobody frightens you properly (weak ones and signs keep coming).
- "All of them outside at once" is built and tested, but it never happened in simulated rounds.
- A thread as a trap for finding them (from the plan) is not built. Flour and the bell are.
- Drawing the house takes long: about 23 s in the lab with a busy PC (`World.took` holds the seconds). A loading picture can follow `World.loaded` (0 to 1).
- About 1.06 million triangles stand in the whole house. Frames per second on a normal desktop and on a phone are not measured.
