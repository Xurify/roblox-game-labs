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
