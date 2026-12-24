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
| Families | Grown-ups are what their kids are (`Town.familyAt`). In the Lantern House the parents of whoever gets off come down. Father on the mat, mother and a sibling beside him | A hedgehog kid went home to two moles; two identical fathers stood in one door |
| Moth parents | New figures: wings as a cape, feathers on the head, his glasses, her bow | The kind was missing, moth kids went home to hares |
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
