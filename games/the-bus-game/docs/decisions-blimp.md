# The blimp, all four vehicles, and "Again" (2026-12-25)

Pictures: [front](pictures/blimp/front.jpg), [back](pictures/blimp/back.jpg), [roll, filling, flying, ducked](pictures/blimp/fills-and-ducks.jpg), [the jobs](pictures/blimp/jobs.jpg). They are our real models drawn outside Studio (`scripts/outside/blimp`), without cloth textures and Roblox light. **Nobody has seen any of this in Studio.**

## Decided by the owner
- "Yes replace the wings with the blimp, and change Again too."
- The blimp takes trips 16 to 20. From trip 21 on it comes round with the others, not all four in every trip.
- Lost: again from the first trip of the stage the crew was in.

## Decided here, and built
| Choice | Why | How strong | Against it |
|---|---|---|---|
| Twelve panels: raincoat with its strip of buttons, striped curtain, green curtain, checked tablecloth. Seams with cream stitches, three rope rings, twelve ropes that end in iron hooks on the roof, four soft fins | The brief and `pictures/revamp/blimp-idea.jpg` | **Owner** for the look, we for the cloths | |
| It has three shapes: a roll at the back of the roof, a long flat one that ducks over the luggage, and the big one | Streets keep 28 x 26 studs free, and the big one is 40 high. The covered bridge is 26 high inside | tested: the spec drives the balloon through every road and past every bridge and stop | At a stop the crew stands beside the flat one, not under the big one |
| The stove hangs over the aisle from the ceiling, one pulls its cord. The roof hatch is in the last row and lets down a rope ladder only when it is needed | Nothing new stands in the way of anybody on the floor | we | the hole in the roof and the hatch are painted cloth under the ceiling, not real openings |
| Three jobs: feed the fire 2.4 s, sew 4 s, drop a sack 1.4 s. One alone can do each, two are twice as fast | "Alone works, together is fast" | **Owner** for the jobs, simulated for the seconds | |
| A low fire: 15 % slower, 0.1 s of the lead a second, and the bus flies up to 40 % lower. It never comes down | "It never falls down" | **Owner**, tested | |
| Never a hole and a gust at once, none in the storm, in a danger, in the quiet stretch or with a low fire | "One or two jobs at a time, never all together" | **Owner**, tested | |
| The fire on trip 16, holes from 17, gusts from 18 | One new thing a trip | we | 18 also has the fuse |
| Eight sacks of sand hang on the rack, two of them old suitcases. The luggage of the kids is never touched | the brief | **Owner**, tested | |
| Patches a crew has sewn on stay on the balloon until the next trip | One sees what one has done | Guess | |
| Every few seconds a kid at a window looks down at the clouds. When the wheels leave the ground the kids giggle and the view nods | the calm vehicle | **Owner** for the looking, Guess for the rest | |
| Only short soft sounds that were in the game already: a breath of the fire, a tear, a short whistle every 7 s while a hole is open | "Quieter than the boat" | **Owner** | filling still sounds like the wings did. New sounds need somebody who can hear |
| From 21 on in turn: boat and submarine, blimp and boat, blimp and submarine. The blimp starts at Lou's and lands before the storm or right after it, then come two stops on wheels | Any three trips have all four. An ordinary road lies between two levers | tested, simulated | trips 22 and 23 have no fish kids at the first houses |
| The lever says what is next in one word: Blimp, Boat, Dive, Wheels | the brief | **Owner** | the lever beside the driver has no picture of a blimp. It belongs to the job for the inside of the bus |
| Landing begins 12 s before the stop, not 7 | With a late lever the balloon was still up at the gate | tested | that road is 7 s longer |

## The trip of ten minutes
Two causes, both on trip 20, found by timing every road and stop of simulated trips:
1. **Everybody waited for the driver.** The crew decides about the fakes when all of them hold the same lever. The simulated driver never reached for it, although the rules allow it from the seat, so the others stood there until he counted as absent. The decision takes about 7 s now, it took 20 to 45.
2. **The hop to the little bus** was 16 s long, and gas stations and breakdowns may come on every road from 15 s on. So a gas station and broken headlamps came on the shortest road of the trip. It is 14 s now.

What is left of long trips are those with two storms. `Tune.FREE_LAST` (from the branch with everything together) helps there. The limits in `tests/sky.spec.luau` were not raised.

## How often careful crews finish trips 16 to 20
40 runs for each crew size, seats bought, the same seeds before and after:

| | 1 player | 2 | 3 | 4 |
|---|---|---|---|---|
| wings | 45 % | 50 % | 77 % | 97 % |
| blimp | 55 % | 62 % | 85 % | 95 % |

With 40 runs a difference of about 15 points can be luck.
