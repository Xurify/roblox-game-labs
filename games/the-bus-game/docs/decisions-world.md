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

## An open school yard, and one line of kids (2026-12-25)

**What.** The iron gate, its pillars and the railings are gone. A pale path 9 studs wide leads from the door of the bus to the door of the school, with lawn, two round autumn trees, four lamps and low fences 17 studs to each side. The kids stand on it in one line. **Why, strong:** the owner tried a rough mock-up and wrote "I also like the area here. It's like more open and a line of school kids. Feels nicer." Pictures from our own meshes, drawn without Studio: [before](pictures/school/before.jpg), [after](pictures/school/after.jpg).

- **The building, the oak, the bell and the hut stand 8 studs further back.** Up to 14 kids wait here, and nobody should stand on the steps. The land behind moved with them, so the school sits on the ground as before.
- **3.2 studs apart, closer with more than nine** (2.2 with fourteen). Before it was always 2.4. **Guess:** a line that is a little tight looks better than kids on the stairs.
- **The first kid stands at x = 21, before it was 18 to 19.** From the ground in front of the door its face and its card fit into one view. Against it: from inside the bus the card is 2 studs further away. The prompt at the school reaches 14 studs instead of 12; the server already allowed 16.
- **The first three still hold a card, not only the first one.** The mock-up shows one card. With one card only one of four friends would have something to do, and the stop would take longer. This way the rule is the same as at every other stop. To try one card, change the two loops over three spots in `Sim/Trip`.
- **Left and right of the middle goes by place, never by kid** (`BusPlan.LINE.side`), and every third place waves. So neither says anything about a fake.
- **Whoever is let on or stopped leaves no gap.** A kid from further back walks past the others. A stopped kid steps aside at once, walks back up the path and goes into the school. Before, it walked through the wall.
- **One can walk up to the open door.** Before, an invisible wall stood across the yard. The steps are solid and low enough to climb; the hall is shut.
- **Under water** the pocket of air ends just behind the steps (`Water/Deep`). The whole line stands inside it, the school shows through its skin. The school is never sunk, so boat, dive and sky use the same path and the same line.
- **Dropped:** the arch with the acorn, the brick yard and the chalk drawings. Kids would have stood on the chalk, and it does not go on grass. The acorn over the porch stays.
- **Cost:** 140,900 triangles, before 130,400 (+8 %). Two point lights more, nothing new per frame.

## 2026-12-25: Seats of a private school

- **Decided by the owner:** the old benches with patches, drawers and three cloths do not look like the seats of a private school's luxury bus with heating.
- **Built:** each bench is two stuffed leather chairs in a walnut shell: stitched channels, firm sides, a headrest with the school crest in gold thread, an arm between the places, leather arms, cream piping, a leather pocket on the back. Under the cushion are slots for warm air. A heated row glows below as before, and a small light in the arm between the two places shows it from the front.
- **My proposal:** one leather for all rows, so that caps, bags and scarves are what is colourful. Navy; green and burgundy were drawn, too (`docs/pictures/rows/leather.jpg`). Green repeats the window frames, burgundy disappears in the carpet. The colour is one line: `LEATHER` in `Inside/Benches`.
- Size, height and places are unchanged (`BusPlan.BENCH`), so nobody sits differently and nobody is hidden. Patches and chalk drawings on the benches are gone; what kids draw hangs on the wall.

## Paint and homes (26 December 2026)
| Choice | Why | Strength | Against it |
|---|---|---|---|
| Every carved piece gets a light upper edge and a cool foot, walls get a few flat strokes | The goal looks painted, the game looked like flat plastic | owner: "much much much better"; drawn, not seen in Roblox | **Guess:** strokes on a pale wall in full sun may be too weak or too many |
| Houses stand on field stones, plants beside the door | They were boxes on a lawn | drawn | the same two pots at every door |
| Far homes in five shapes | "Homes are told apart from far by their shape and not only by colour" | owner's brief | none |
| No cat, letter box or lamp was added | They are there already, more would be clutter | own reasoning | |
