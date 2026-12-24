# Notes for the next builder

Read in this order: `docs/design.md` (the game on one page), `docs/who-builds-what.md` (what is your part), `docs/look.md` (how it has to look), this page. The title stands once in the code: `Config.title`.

**State:** first version, one whole evening, 1 to 4 players, from the title to Again. The rules are done and tested. The world is sculpted (places, light, things, people, cat, sounds of the house). The interface and the transitions are made by the next builder.

## Where is what

| You want to change | File | Who uses it |
|---|---|---|
| What is solid, where things, tools, lights and marks are | `src/shared/Sim/Room` | everything |
| Sizes, speed, jump, camera distance at every size | `Sim/Size` | body, camera |
| Walking, climbing, riding | `Sim/Body` | you and the simulated players |
| The evening: take, prepare, drink, lift, caught, home | `Sim/Round` | server, and a mirror of it on the client |
| Cat, train, vacuum | `Sim/Cat`, `Train`, `Vacuum` | `Round` |
| What can be brought, where it stands in the town, how heavy it is | `Sim/Town` | shelf, town |
| What stays from evening to evening | `Sim/Profile`, `server/Save` | server |
| Simulated players | `Sim/Bots`, `Sim/Nav` | tests and `scripts/` only |
| Messages between server and client | `shared/Contract` | both |
| Colours, materials, basic shapes | `client/Look` | all look files |
| Room and hall: what stands where, light, fire, fish | `client/House`; the shapes in `client/Big/Walls`, `Furniture`, `Hall` | `Main.client` |
| The tiny town: what stands where, its lights | `client/TownLook`; the shapes in `client/Tiny/Homes`, `Street` | `Main.client` |
| Sculpting: every shape is drawn in code | `client/Kit/Make` (start here), `Kit/Mesh`, painted surfaces in `Kit/Weave` | all look files |
| Things to carry, tools, cup, bulbs | `client/Things` | house, town, hands, result card |
| People | `client/Figure` | players and townspeople |
| Train, vacuum, cat, red circle | `client/Toys` | `Main.client` |
| Lines of lights, dust and haze | `client/Trail`, `client/Air` | `Main.client` |
| Screen, words | `client/Ui/*` (see `docs/ui.md`), `client/Words` | `Main.client` |
| Every change from one state to another, and the camera in it | `client/Moments/*`, all places in `Moments/Spots` | `Main.client` |
| The first picture, before the game is there | `src/first/Load.client` | |
| Camera behind you, keys and touch | `client/Eye`, `client/Controls` | `Main.client` |
| Sounds | `client/Sound`, with every number in `docs/sounds.md`; what the house sounds like by itself in `client/Hum` | `Main.client` |
| Puts all of it together | `client/Main.client`, `server/Main.server` | |

## For the look: what you may change, and what must stay

You may rewrite everything inside these files. The rest of the game only calls what is listed here.

| File | Must keep |
|---|---|
| `Look` | `part` (nothing hits it), `box` (the camera stops at it), `light`, `model`, `kinds` |
| `House` | `new(parent)`, `:prepared(id, now)`, `:reset()`, `:step(dt, t, close, focus, size, flap)`, `.folder`, `.marks` (one model for each preparation, it lights up when it can be used) |
| `TownLook` | `new(parent)`, `:show(town, except)`, `:bring(what, k, from, scale, done)`, `:welcome(on)`, `:step(dt, me)`, `place(what, k)`, `.folder` |
| `Things` | `make(id, parent)`, `scale(model, s)`, `tall[id]`. Built as large as beside a person of 50 studs, the foot at the origin |
| `Figure` | `new(parent, 1 to 4)`, `:pose(feet, h, dt, state)`, `:clear(x)`, `:destroy()`, `hands(feet, h, u)`, `tool(feet, h)` |
| `Toys` | `train`, `vacuum`, `cat` (with `.head`: it carries the thing in its mouth), `circle` |
| `Trail`, `Air` | `new`, `:step` / `.step` |

Rules that keep it playable:
- **Solid is only what stands in `Room.Solids`.** Parts never collide. If you put something on the floor that people must walk around, give it a box there, and `Body`, `Cat`, `Nav`, the camera and the tests follow. Something you only see and may walk through needs no box: flat, or out of the way.
- **Keep the outline of the solid boxes.** Round them, carve them, lay cloth over them, but a small person stands exactly on `y1` and stops exactly at the sides. A `hidden` solid is drawn by `House` itself.
- **The camera only sees `Look.box` parts** inside `House.folder` and `TownLook.folder`. Fine detail goes through `Look.part`, or the camera jumps at every twig.
- **Keep readable at 6 cm:** the red circle on every floor (it makes the cat fair), the lines of lights, the little door from the far end of the hall, the wool to climb, the wagon.
- The four things on the shelf must be seen from the first second, without turning (`Room.Spawn`).
- Point lights reach 120 studs (measured in the lab). Highlights: Roblox draws 31 at once, we use up to 11.

## How the world is made
- `Make.put(name, draw, at, parent, scale)`: `draw(pen)` runs once for each name, then copies are cheap. `pen("wood")` gives a sculpting tool for one stuff. All stuffs stand in `Make.stuffs`.
- **Two kinds of stuffs.** The engine's own surfaces (`paint`, `ink`, `china`, `wood`, `cloth`, `hide`, `leaf`, `glow` ...) can have another colour for every shape. Surfaces painted in `Weave` (`fine`, `knit`, `fur`, `velvet`, `brass`, `boards`, `rug` ...) take ONE colour for the whole part, that of their first shape: the engine ignores colours in the corners when a picture lies on top. For a second colour use a second pen: `pen("knit#2")`.
- One part may have at most about 21,000 triangles (65,000 normals). More, and the log says "Normal count above limit" and the part is missing. Split it: `pen("leaf#2")`.
- Drawings look to -z. Turned by `ang(0, a, 0)`: `pi / 2` looks to -x, `-pi / 2` to +x.
- `glow` shines about twice as bright as its number. Orange with more than 110 green turns lemon yellow.
- `Make.progress` goes from 0 to 1 while the world is painted and sculpted, `Main.client` sets 1 when it is ready. That is for the loading picture. Nothing of the world is there before.
- `Air` owns the effects `WorldColour`, `WorldBloom`, `WorldLens` in Lighting and changes mood by place (living room, hall, town). `Air.sight = 2` moves the haze away for a wide picture. For a blur of your own make a second effect, do not touch these.
- `bash lab/photo.sh "town big small cat" 170` takes pictures from fixed places in one go, without playing (views in `lab/photo.luau`; `town:12` fills the town first, `cat` shows her poses and twelve steps of her walk). `bash lab/quick.sh`: format, lint, types, build, 10 s.

## The interface and the transitions
How it is built and how to look at one moment only: `docs/ui.md`. What the main script does with it:
- `Ui/Hud` is only called by `Main.client` and `Moments`, and calls back `Hud.play`, `Hud.again`, `Hud.keep(id)`. `Ui/Settings.isOpen()` stops keys, not the evening.
- `Moments` has the last word on the camera. Once a frame: `Eye` first, then `Moments.step`, then the town, then `Moments.after`. Nothing else may write `CurrentCamera.CFrame`.
- `Moments.busy()`: the player does not steer. Any key calls `Moments.hurry()`, which makes the ride 3.6 times as fast instead of cutting it.
- `state` in `Main.client` is `title`, `play`, `town`, `over`. The server has already started the evening when `begin()` runs, but nobody shrinks and the door does not close before something is taken. So the ride up to the shelf costs the player nothing.
- When the room, the passage or the town is built differently: change `Moments/Spots`, run `ROUTE=ui`, and read the `CAMERA` lines.
- The matchbox of the title, the splinters and the paw stand in `workspace.Moments`, not in `World`: the world only comes into the workspace when all of it is made.
- `Path2D` does not follow `UIScale`: every thread multiplies its points by `Thread.scale`.

## Words we use
- **evening**: one round. **thing**: what you carry. **preparation**: what you do while big (`Room.Preps`).
- **way**: whole when its preparations are done (`Room.Ways`; `Room.Broken` is the gap in its line of lights).
- **flap**: the one-way cat flap. It opens for the cat and the train.
- **kept**: the preparation that is already done next evening. **tired** (saved) and **gone** (tonight): the tool of the way that brought you home last time. It is not in the room, so that way is closed (`Profile.evening`, `Round.may`).
- **via**: the way somebody came through to the hall. **worth**: what the end offers to keep.
- **late**: how many seconds longer a friend stays big. Whoever presses Play second is the big one (`Round.late`).

## Traps we fell into
- Snapshots (`State`) may arrive late or in the wrong order. Whether somebody came or left is only told by `Tell` (`hello`, `left`). Before, a friend who came a moment later was invisible for the whole evening.
- A `Spherecast` that starts inside a part does not hit that part. The camera therefore first feels its way up from the middle of the body (`Eye.low`), and goes back level under low ceilings (`Eye.flat`).
- `BEAT back` in a lab log means that the server pulled the player back. It should never be there (`Round.fair`).
- What only the server fills in (`Round.act`, `Round.tick`) is empty in the mirror. The line about the cup asked `p.did` there and was never shown.
- Angles: camera and people use `CFrame.Angles(0, yaw, 0)` (0 looks to -z). The cat and "put down" use `atan2(dz, dx)` (0 looks to +x).
- The client keeps a mirror of `Round`, so `Round.can` answers there without asking the server. A new event in `Round.out` needs a function in the table `ON` in `Main.client`.
- `lathe` closes its ends with lids. An open cup needs a ring at the rim (`hoop`), else it is full to the brim with a flat lid.
- `cloth` (the engine's Fabric) is very dark. Threads, fringes and ribbons are `paint`, `ink` or `linen`.
- The world enters Workspace only when it is complete. A lab route must first call `Watch.wait()`, else it photographs an empty room.
- `Things.scale` changes the model only in steps of 0.6 %. Do not call `ScaleTo` every frame.

## Testing, and what it costs

| Command | What it tells | Time |
|---|---|---|
| `bash scripts/check.sh` (in this folder) | format, lint, types, build, 36 tests of the rules and 108 simulated evenings | 25 to 55 s |
| `lune run scripts/play 100 1 [kind]` | how often each kind of player gets home | 3 to 4 min for all 14 kinds, 20 s for one |
| `lune run scripts/lost 200 1` | random keys: does anybody get stuck | 2 to 3 min |
| `lune run scripts/heavy 60 clock` | how often the heaviest thing gets home | 2 to 3 min |
| `lune run scripts/trace <kind> <seed>` | one simulated evening, second by second | 1 s |
| `bash lab/go.sh <name> "<plans>" <seconds>` | real evenings with real keys in a hidden Studio, with pictures | 1 min to start, then 50 to 120 s for each evening |
| `bash lab/go.sh film "train+cup+film" 120` | the same evening with sheets of twelve pictures in order: shrinking, the ride, the cat's jump, coming home. Add `film("name", seconds between)` in `lab/play.luau` for a transition of yours | 3 min |
| `bash lab/again.sh <name> "<plans>" <seconds>` | like `go.sh`, but starts again when a Studio never begins to play, and prints the diary | 3 to 15 min on a busy PC |
| `ROUTE=views bash lab/go.sh views x 60` | is the camera squeezed against your head anywhere, at four sizes | 2 min |
| `bash lab/friends.sh 125` | two real clients on one server, with pictures of both | 4 min |
| `ROUTE=smooth bash lab/go.sh smooth x 70` | how evenly the camera moves at five sizes | 2 min |

- Plans: `train high wall all cat none`, with `+cup` behind it they drink the cup. Several in a row are several evenings of one player: `"train high+cup wall"`.
- Pictures and the log are in `lab/out/smaller-<name>/smaller`. `grep LAB_LOG` in the log reads like a diary.
- Only changed the look? `check.sh`, then one evening with `lab/go.sh look "train+cup" 90`. The simulated evenings do not see the look.
- Changed a box in `Room`? Then `scripts/play` and `scripts/lost` too: one box in the wrong place closed a way before.
- What costs time: waiting for a free hidden Studio when others build (up to 5 min), and real time in the evenings. To see one size only, use the tester panel (F2) or `Ask:FireServer("tester", "size", 2)` in a lab route.
- In the lab the mouse is free and cannot turn the view, the route turns with the arrow keys. It runs at 12 to 15 frames a second. That says nothing about the owner's PC.
