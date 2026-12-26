# The bus on wheels, on water, under water and in the air

The job never changes: bring the kids home before the storm. Only the way there does. It is always the same bus with the same crew and the same kids. A lever beside the driver changes what it is. For the player guide.
Trip numbers are read from the code: `Sim/Plan.luau`, `Sim/SkyWay.luau`, `Sim/Tune.luau`.

| | Trips | The bus gets | What is new to do |
|---|---|---|---|
| **Wheels** | 1 to 5, and the first part of later trips | | Drive, check cards, look after the kids, clear the road |
| **Boat** | 3 once, about 30 seconds. 6 to 10 | Red and white floats, a funnel | Pull the lever. Cork leaks in the floor; that goes twice as fast while the driver holds the boat steady |
| **Submarine** | 11 one long dive, 12 at the houses, 13 to 15 nearly all the way | Seals round the windows, a periscope, two propellers, fins | Shut the windows, then pull the lever. Switch the lights off when the Lantern Fish comes. Fish kids ride along |
| **Blimp** | 16 to 20, and two of three trips from 21 on | A long balloon Lou has sewn from raincoats, curtains and a tablecloth, a small stove under a hole in the roof, a roof hatch, sacks of sand | Feed the fire (from 16), sew a patch on a hole (from 17), drop sand when a gust pushes down (from 18). Kids float up to the ceiling: pull them down by a foot. A fake never floats, so it gives itself away. Trip 20: mend the broken school bus |
| **Three in one trip** | from 21 | Wheels and two more, in turn: boat and submarine (21, 24 ...), blimp and boat (22, 28 ...), blimp and submarine (23, 26 ...). All four only on the big trip 25, 45 ... | A surprise on every trip, two from trip 30 |

If nobody pulls the lever it goes by itself: after 5 seconds, before a dive after 9.

Why it changes: the storm brings more water every trip. First puddles, then flooded streets, then only roofs, and at the end it has pulled houses up into the sky.

## How you get to the next one
- Nothing to buy. Finish trip 5 and the boat stage opens, trip 10 the submarine, trip 15 the sky, trip 20 the twists. A stage is five trips, planned as about 30 minutes.
- The stage stays open for good. On the title, "Stages" lets you begin at trip 1, 6, 11, 16 or 21. The furthest player on board counts for the whole crew.
- If the run ends, coins, parts and open stages stay. "Again" begins at the first trip of the stage the crew was in when it lost: lost on trip 8, again from 6 (`Sim/Run.luau`).

## Gaps
- Fish kids do not leave through the round hatch at the back yet.
- `manual/` explains only the boat. The submarine and the blimp are missing there.
