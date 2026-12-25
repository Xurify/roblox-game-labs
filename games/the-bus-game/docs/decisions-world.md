# The world after the first playtest: decisions

| What | Decision | Why |
|---|---|---|
| Walls | Invisible boxes made from the carved shapes themselves (`Sim/Walls`), only while the bus stands (`Solid`) | A wall is where you see one; nobody writes boxes by hand; no collision with raw meshes |
| Ways | The way from the bus door to every card spot, handle, front door, pump and little house is cut free of boxes | A wall must never lock a player out of a task |
| Edge | Four invisible walls round every place where the bus stands. Who gets out all the same is set back inside | Nobody falls off the map, nobody is lost |
| Hall | The hall tells the road its box (`Road.hold`): nothing of the street stands in it, the road lies under its floor | Trunks, lamp and houses stood in the workshop |
| Two gates | The road begins behind one of the two gates and the bus swings over in the first 50 studs (`Road.side`) | The bus drove through the post between the gates |
| Kerb at a trouble, yard at a pump | Nothing of the street stands there (`Road.put` asks the halts of the plan) | Planks and crowns lay inside crates and lamp posts |
| Cones | A row of striped cones with a lamp across the road at both ends of a stop | An edge you cannot see is a bug; this one belongs to a bus that stands in the road |
| Fallen tree | You can walk through its trunk | It lies between the bus and the left handle: solid, it would lock the second worker out |
| Families | Grown-ups are what their kids are (`Town.familyAt`). In the Lantern House the parents of whoever gets off come down. Mother, father and a sibling, all from `Live.people`, so there is one family per door | A hedgehog kid went home to two moles; two identical fathers stood in one door |
| Moth parents | Drawn first, then replaced by the lead with a snow fox family | The kind was missing |
| Storm clouds | They carry their painted colours themselves (Neon with a dark tint) | Lit only by the shade they were black over a bright meadow |
| Wool house | One thick hem instead of 54 threads, the end wall reaches the blanket, the drowned dormer is gone | The threads looked like open ribs with the sky behind them |
| Land behind a home | Goes down at both sides | From the road the hill ended like a cut cake |
| Cat | Walks on the wall as the road lies now, never where a stop or a hall is | The road got its bends after the cat was put down: it hung beside the wall |

## The way up to Marge's office

Lou's back shelf and the rail of the steps left 1.5 studs between them, and a player is 2 wide: nobody got up to the office. The shelf now stops you a little later and the rail begins at the second step, so 3 studs are free. The carved things stand where they stood. Measured with a walk from the bus to the top of the steps (`scripts/world.sh`, walk = true).

## Where the petrol stations stand

The road asked the plan for `leg.exit`, which no plan ever had, so nothing was cleared beside the pumps. `Sim/Stations.of(plan, tune)` now says it, with the rule of `Sim/Petrol`; a spec holds the two together over 240 plans. From trip 10 the visitor may take a station away: then a free piece of ground stays, nothing else.

## The green at the petrol station

The mesh with all leaves of the station was refused by the engine ("Normal count above limit"), so the tree was bare and the flowers in the tubs hung in the air. Leaves are now cut into meshes of 9,000 triangles instead of 14,000. The floor of the station stays level towards the street and two puddles moved off the kerb: before, the kerb stones of the road looked through both.

## The strip of evening in the storm

It was one picture, 2,900 studs wide, that turned to the camera. Whoever looked across the road, at a house for example, had it a few studs before their eyes: every home near the storm was washed out in yellow. It is now two still panels at the horizon.

## Seats in rows (2026-12-25)

Before, the benches stood along both walls and everybody faced the aisle, like a tram. The owner tried a rough mock-up with rows: "The seat structure here is better than our game and it's more bus like. We should learn from this and improve our game and the interior of our bus."

| What | Decision | Why | How strong | Against it |
|---|---|---|---|---|
| Rows | Five rows, a bench for two on each side, everybody looks ahead (`BusPlan.SEATS`). Same numbers, neighbours and `ROW_Z` | It reads as a bus at once, and the driver sees faces in the mirror | the owner's words | From the back of the bus you see caps, not faces |
| Backs end at 3.35, not at 4.6 | A standing animal looks from 4.9, the middle of a kid's head is at 3.17. With 4.6, more than 500 of about 4,000 looks from the aisle did not reach a head; with 3.35 all of them do, from two rows away and in the mirror too | A kid you cannot see is a wish you cannot see | measured (`tests/rows.spec.luau`) | Lower than in the mock-up. For a kid it still reaches up to the ears |
| Aisle 6.6 studs | Benches from x 3.3 to 8.5 | Two animals are 4 wide, the carpet is 5.2. Paper tests had found 5.4 too narrow (decisions.md) | measured | It was 9.6: four players at once will be closer together |
| Odd number = window, and it is taken first | An empty bench fills up from the window (`board` in Sim/Trip) | Nobody climbs over somebody | spec | If the kid at the window gets off first, it still passes the knees of its neighbour, through 3.5 studs of room |
| Upstairs stays along the walls | Seats 19 to 26 unchanged | Nobody can see that floor yet | the task allows it | Two kinds of rows in one bus |
| Who wants something turns to the nearest player | Head and shoulders together up to 77 degrees. Somebody behind the back: over the shoulder on the side of the aisle | Facing ahead, a kid would talk to the back in front of it | **Guess**, not seen in motion | It may look twisted: check in Studio |
| Braking | Kids nod forward, no longer sideways | They sit the other way now | follows from the seats | |
| Puddles | What is spilt between the rows runs into the aisle (`BusPlan.stand`) | Under a bench nobody can wipe | spec | |
| Standing up from a bench | You stand between the rows and look at the aisle | In the aisle you could land in a friend | **Guess** | |
| Blinds have the same range as windows, 9 | Before 7 | The aisle ends 2.5 studs further from the window | measured: 6.8 from the edge of the aisle | |
| Look | Today's three cloths, patches, piping, drawers and buttons. New: a wooden shell with two round humps, a rail, a handle wrapped in red wool, behind it a net pocket for each place (book, letter, crayons) and chalk drawings. The brass ends of the rail are gone | Soft and warm, and nice to see from the row behind | seen in pictures without Studio | Cloth, light and movement were not seen |
| Triangles | All nine benches 38,454, before 32,700: 18 % more | A back has two sides now | measured | |

Not taken from the mock-up: its plain blocks and the height of its backs.
Pictures of our own model code, drawn without Studio (no cloth, no real light, no water): [from the front](pictures/rows/front.jpg), [from the back](pictures/rows/back.jpg), [one bench](pictures/rows/bench.jpg), [its back](pictures/rows/pocket.jpg).

**2026-12-25, no flags across the bus.** The three lines of coloured flags under the ceiling are gone. Why: the owner, "It's a school bus". The flags in the town and in the workshop stay.

**2026-12-25, a plain school bus ceiling.** Ten round lights flat against the ceiling instead of flower lamps on brass rods, ribs in the colour of the ceiling, teal bars, wooden shelves with a lip instead of string nets with hooks. Why: the owner, "The ceiling still feels off"; with hanging lamps and brass it looked like a dining car. A lamp is still lit by hand, by the same rules as before; the prompt and the paw go up to the glass. The boss does not duck any more, nothing hangs there. How bright the glass looks has to be judged in Studio.

## 2026-12-25: Seats of a private school

- **Decided by the owner:** the old benches with patches, drawers and three cloths do not look like the seats of a private school's luxury bus with heating.
- **Built:** each bench is two stuffed leather chairs in a walnut shell: stitched channels, firm sides, a headrest with the school crest in gold thread, an arm between the places, leather arms, cream piping, a leather pocket on the back. Under the cushion are slots for warm air. A heated row glows below as before, and a small light in the arm between the two places shows it from the front.
- **My proposal:** one leather for all rows, so that caps, bags and scarves are what is colourful. Navy; green and burgundy were drawn, too (`docs/pictures/rows/leather.jpg`). Green repeats the window frames, burgundy disappears in the carpet. The colour is one line: `LEATHER` in `Inside/Benches`.
- Size, height and places are unchanged (`BusPlan.BENCH`), so nobody sits differently and nobody is hidden. Patches and chalk drawings on the benches are gone; what kids draw hangs on the wall.
