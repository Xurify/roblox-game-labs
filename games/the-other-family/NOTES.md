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
| `src/client/Hud` | the only door between the game and the screen in a round. Draws nothing itself |
| `src/client/Ui/*` | the pieces of the screen: `Art` paints them pixel by pixel (pure numbers), `Painted` hands them to the engine, `Ui` puts them down; `Score`, `Nerves`, `Brush`, `Sign`, `Key`, `Settings` are the finished things |
| `src/client/Moments/*` | every way from one state to the next, and the only owner of the camera (`Cam`). Title, the front on its hinges, garden, the end, the double frame, Again |
| `src/client/Stage` | the two small rooms inside the double picture |
| `src/client/Walk`, `Input` | walking and looking; keys, touch, gamepad |
| `src/client/Watch` | what the test routes read. Nothing in the game depends on it |

## The world: what you may change
Everything inside `src/client/Look/`. The rules never look at a part, a colour or a light, and nothing in the world collides: walking is computed from `Sim/House`. Keep these doors, the rest of the client uses them and nothing else:

| Module | What the rest needs from it |
|---|---|
| `World` | `World.new(season)`, `World.Origin`, `:at(x, z, height)`, `.props[id]`, `:paint(season)`, `:reset(things, moved, season)`, `:wake(id)`, `:step(dt)`, `:print`, `:breath`, `:front(0..1)` opens the front wall, `:merge(from, 0..1)` lets the other season flow through the house |
| `World`, for the double picture | `World.set(cell, parent, origin, x0, x1)`: 17 studs of one room, open at the front, with its furniture. Also for the four stairs (about one round in forty). `World.foot(...)` where a thing stands |
| `Things` | `Things.build(def, parent, foot, season)` gives a prop: `.model`, `.kind`, `.on`, `.light`, `.flame`, `set(on, instant?)`, `pulse()`, `place(CFrame)`, `step(dt)` true while it moves, `shed(family)` leaves or snow fall off, `season(1 or 2)`, `middle()`. One builder for each model name. `Things.isPulse(kind)` |
| `Folk` | `Folk.new(name, family, parent)`: `place(feet, yaw, speed, dt)` every frame, `light(on)`, `jump()`, `fade(0..1)`, `destroy()`, `.pos`, `.lantern`. The end hangs the name on `rig.groups.body.parts[1].part` |
| `Lantern` | `Lantern.new(season, parent, mine?)`: `place`, `on`, `fall(floor height, done)`, `destroy`, `.cf`, `.lit` |
| `Season` | `set`, `merge`, `fright(0..1)`, `dark(on)` |
| `Paint` | colours. The rest uses `Gold`, `Ink`, `White` |
| `Make` | `Stage` uses `Make.part` |

- **More decoration:** free, as long as it is flat on a wall, on the ceiling or on a table. Whatever stands on the floor goes into `House.furniture`, then people walk round it.
- **Front of the rooms (small z):** keep it low or empty. At the end the front opens and tall things there show their backs.
- **`World:front` only fades BaseParts that lie directly in the folder `Front`.** Models, decals and lights in the front wall need a line there.
- **The end picture is made of the same house**, seen from 84 studs in front of it: roof, garden and all seven rooms at once.

### Do not break
- A thing you can use stands out in its room, also from the door.
- The lanterns of the others are the brightest cold (or warm) spots on your side. They are how you play.
- The thing in reach has a cream outline, gold when one of them looks. Gold outlines are for nothing else.
- Never show the other family before the end. There is nothing to show either: the client does not know where they are, and `tests/secret.spec.luau` fails if that changes.
- Doors turn to glass when they swing into your face (`peek` in `Main.client`, by `LocalTransparencyModifier`).

## The interface and the ways
**Hud** (called from `Main.client`): `score / time / level / goal / nerve / lantern / focus / now / quiet / number / note / sign / edge / big / show / pressed / duck`. Keep names and arguments, draw them any way you like. `Hud.quiet(q, model)`: the line goes round that model, or round the tag when it is behind you.

**Moments** is one clock and one camera:

| Call | From where | What |
|---|---|---|
| `start(world)` | once | cuts the folder `world.open` in two, hangs it on hinges, puts up board, sky, small frame, foggy window |
| `title(profile, play)` | connected | wipes the window, shows the key |
| `enter(d, apply, done)` | `on.round` | flies into your room. `apply()` once while the front is shut: there the world changes season. Messages that come before `done()` wait in `queue` |
| `out(d, from)`, `back(d)` | `on.place` | the garden and in again. `from` = where you stood |
| `over(data, again)`, `leave(family, shut)` | `on.over`, `again()` | the end and away from it |
| `fright(lights)` | strong fright | the short hold, the ducking lights |
| `step(dt)` | every frame after `Walk` | `Walk` only says where your eyes would be (`Walk.cf`, `Walk.fov`); `Cam` decides |

- **Never set `CurrentCamera.CFrame` anywhere else.** For a new way give `Cam.way({ { t, at, yaw, pitch, fov }, ... })`; it takes over position and speed from where the camera is. `Cam.home(seconds)` goes back to your eyes.
- `Cam.shift(from, to, scale)` with `Frame:move` jumps between two places that show the same picture (the frame small on the piano and 13 times as big round the `Stage`). It is the only jump.
- A key during a way: `Moments.skip()`, the way runs five times as fast, it is still the same way.
- **When the world changes:** `Moments` needs `world.open` (all of the front, roof pieces that cross the middle as plain Parts), `world.at`, `world.props[..].middle/set`, `world.merge`, and these numbers in house studs: middle 43, front at z = -1, door 40.5 to 45.5, top of the piano (84.75, 5.36, 9) in `Moments.start`, porch and garden (`Walk.Garden`). `Front` brings its own double door and two lanterns: take the door out of the world.
- A MeshPart that crosses the middle of the front cannot be cut in two. Give the front a seam at x = 43.
- **A new piece of the screen:** paint it in `Art.Pieces.name`, look at it with `lune run scripts/art <folder> name && python scripts/art.py <folder>`, add its size to `SIZE` in `Ui`, use `Ui.picture(parent, "name")`.
- Springs, not tweens, for everything a player can interrupt (`Ui/Spring`: `to`, `set`, `kick`).
- Settings are P, Select or the cog. They last until you leave: `Profile` has no place for them yet.

## Test
| What | Command | Time |
|---|---|---|
| Everything that can be checked without Studio | `bash scripts/check.sh` | 10 s |
| **Every way between two states as a strip of 12, and the camera in numbers** (`CAMERA` lines in `output.log`) | from the root: `python lab/playtest.py the-other-family --routes games/the-other-family/lab/ways --seconds 330 --out lab/out/w`, then `python games/the-other-family/lab/frames.py lab/out/w/the-other-family` | 6 min |
| Settings, skipping with a key, three rounds in a row | `--routes games/the-other-family/lab/board --seconds 170` | 4 min |
| The same sign in six fonts | `--routes games/the-other-family/lab/fonts --seconds 40` | 2 min |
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
- The whole house is plain blocks. People are block dolls. The lantern in your hand is a plain box. (The world builder is at it.)
- Nobody has listened to the 30 new sounds in `docs/sounds.md`.
- In half of the rounds there is a stretch of about 110 seconds or more in which nobody frightens you properly (weak ones and signs keep coming).
- "All of them outside at once" is built and tested, but it never happened in simulated rounds.
- A thread as a trap for finding them (from the plan) is not built. Flour and the bell are.
