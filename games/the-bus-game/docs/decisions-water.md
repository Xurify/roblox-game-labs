# Decisions: the outside of the bus, the water, the river

Labels as in `docs/DECISIONS.md`. **Guess** = nobody has tested it with players.

## The bus from outside
| What | Why | Strength |
|---|---|---|
| Lamps are pressed glass: bright in the middle, honey at the rim, ribs. No flat neon discs | The eyes were two burnt-out white ovals, and the face is what one falls in love with | seen in our own pictures |
| Things from the shop fly in, tremble with the spanner, sit with a pop, brass sparks and a hop of everything that hangs. 1.1 s, only when bought during play, never when somebody joins | Money has to become visible at once (`polish.md`: every deed is answered three times) | Guess |
| The door swings on a spring, bangs shut and lets out two puffs of steam | It is the thing players see open most often | Guess |
| Every wheel hops by itself over the stones, and a foot of rubber under it gets fat when it comes down | A turning mesh cannot be squashed upright without shearing it, so the squash is its own piece that does not turn | limit of the engine |
| Rivets, three sewn-on pieces of raincoat, a petrol cap on the right at `FILLER` | Whoever waits at the door has this wall in front of the nose | our own pictures of real play |
| The back of the bus is squarer than the nose (corner 1.7 instead of 4.2) and 0.25 longer | The cocoa machine stands in that corner and poked through the wall, across the tail lamps. The hull has to hold what the plan puts inside | our own pictures |
| The haze in front of the headlights is off while the camera is in the bus; the light on the ground stays | From the driver's seat one looks along it, and it showed two hard edges on every road | tested: lights switched off one by one in the demo |
| Bus.step runs `inside:drive` and `inside:step`; the old straps, bell and needles are gone | Before, every frame of the joined game stopped at `inside.fire` | error in the log |

## The river
| What | Why | Strength |
|---|---|---|
| The map stands still, the bus goes down the hill, through a ford, and swims. `Road.setSink` only says **when** | Letting the whole town drop 12 studs in 6 s would look like an earthquake; so it looks like a river | own reasoning, pictures |
| The bridge stands on the left, broken, and we go beside it, not over its end | The lever may be pulled 0 to 5 s late; an edge to fall off would always be at the wrong place | from `Sim/Trip` |
| Whoever pulls the lever back too late slides up the ramp on the floats | Nobody may ever hang in the ground | Guess |
| Foam is lumps like cotton wool, not a picture of foam | One hand made it all: this world is sewn and carved | `model-check.md` 8 |
| Something longer than the bus swims past it once, on the door side and then ahead of the driver, and does nothing | `worlds.md`: "the shadow under you is longer than the bus". Beside, not under: in the bus's own shadow nobody can see it | Guess |
| The small hills of the town are islands with lit windows | You know them from trip 1; every lit window is somebody at home | `worlds.md` |
| Puddles: none on trip 1, nearly all the time on trip 5 | The flood is announced without a word | `worlds.md`, "one town" |

## Sounds that are asked for
`water_ford` wheels go into the ford, `water_float` one bead of the life belt swells, `water_lap` a small wave against the side,
`water_puddle` a wheel in a puddle.

## Limits found
- One mesh of foam may hold about 35 round lumps (320 triangles each). With 54 the engine said "Normal count above limit", `build()` gave nil, and there was no foam at all without a red line. Look for `mesh build failed` in the log.
- `Water:step` costs 0.12 to 0.17 ms a frame on this machine (`scripts/demo.sh Water`, last line).

## Weak
- From the driver's seat the giant is hardly seen; from the side windows and from above it is clear.
- The bus's own shadow on the water is a hard dark blue wedge.
- The puddles on the hill still look a little like paint.

## Trips 11 to 15: the bus dives (2026-12-24)

Sources read: `docs/story.md` (the run), `docs/worlds.md` 6 (the city under water), `docs/dangers.md` (row 11), `docs/contract.md` (heights and doors). "Guess" means nobody has tested it with players.

| Choice | Why | Source or strength | Against it |
|---|---|---|---|
| Trip 11 has one long dive, trip 12 dives at every house, 13 and later are deep all the way; the storm itself is met on top, between the roofs | "first dive at 11, all of it from 13". A wave needs a sky | `story.md` | trip 11 shows the new world for one road only |
| Boat to roofs has no lever. The water simply rises | The bus does not change, so there is nothing to do. A lever that does nothing is a chore | Guess | some will not notice when the streets became roofs |
| The dive is the same town as trip 1, with the lamps on, kelp in the gardens and fish that keep to the right | "dive down to the same front doors". Knowing the street is the point | `story.md`, `worlds.md` 6 | fewer new houses |
| Where you get out there is a round pocket of air: at the door of a house, at a petrol pump, at a repair | Kids need a place to wait, and every job on foot works as before. Nobody can walk out of it | the task, `contract.md` (front doors) | fish kids do not swim to the back lock yet |
| New job: before a dive two to four windows are pulled down by kids who want a last look. Shut them, then pull the lever (9 s) | "windows to shut". One easy job, more of it, for more hands. An open one under water only makes a puddle and costs a little of the lead | `story.md`, `dangers.md` rule "more to do, never harder" | alone it is a walk there and back |
| New danger: the Lantern Fish on odd trips. The water turns black, you switch the lights off, it swims by. Lit for more than 10 s it takes one lamp | It is the danger the plan had for trip 11, and it uses a switch the bus already has | `dangers.md` row 11 | kids are afraid in the dark, so 3 s is all it takes |
| Its face is round and soft: big honey eyes under thick sleepy lids, freckles, warm cheeks, a small smile, no teeth. The first new model was thrown away | "way too smooth", "doesn't look cheap", "soft and cute only" | owner's words; [pictures](pictures/dive/lantern-fish.jpg) | less scary than the name |
| Its body is one skin from the inside of the mouth to the tail, bent by bones, instead of pieces that turn | The rejected fish showed a ring where the tail began. With bones the jaw opens for the yawn and the tail swings without a cut | [EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh), `AddBone` | more to build, so it is made when a trip that has it begins to dive |
| It is matte like felt: painted colour, a fine relief, roughness near 1. The side lights are painted into the skin and glow | Plastic with a white shine looked cheap | [AssetService](https://create.roblox.com/docs/reference/engine/classes/AssetService), `CreateSurfaceAppearanceAsync`; pictures | its pictures stay in memory, about 6 MB |
| Its lamp is an amber bulb with a small bright heart. Only the soft lamp light falls on its face | The old white light bleached everything | seen in pictures before and after | the water around it is a little darker |
| Light: teal from above, blue eats the distance, shafts from the surface, warm lamps in the bus | Three depths of light in the plan; the first try was flat cyan with neon grass and was thrown away after looking at pictures | `worlds.md` 6, pictures in `lab/out/demo-Water` | the third depth, the trench, is not built |
| Trip 15: one more kid, and the storm reaches down. Every ten seconds a flash comes through the water, then a wave bends all the kelp and pushes the bus | The big storm has to be felt where there is no rain | Guess | no new object for it |
| Between the roofs the covered bridge floats at lake height, and nothing else reaches over the road: no viaduct arch, no crowns | The town is 24 lower there. Beams of the bridge hung at seat height inside the bus | seen in playtests of trips 13 and 15 (`lever-dive`) | the viaduct has a gap where we pass |
| `Water.set` with 0 seconds now really sets the water | It never did, so a player who joined during a boat trip saw no lake | seen in `d01-boat` before and after | none |

## The dark of the Lantern Fish (26 December 2026)
| Choice | Why | Source or strength | Against it |
|---|---|---|---|
| The water gets dark by exposure and one tint, and the air keeps its colour | A new colour of the air arrived in parts: a black band stood in turquoise water | [photograph](pictures/look-95/1-water-band-outside.jpg), numbers and links in `look.md` | the lamps of the bus get darker, too. Nobody has seen it in Roblox |
| Deep blue-green, never black | The owner: hill, plants and bus have to keep an outline | owner's brief | a little less frightening |
