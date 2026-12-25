# The bus on wheels, on water, under water and in the air

The job never changes: bring the kids home before the storm. Only the way there does. It is always the same bus with the same crew and the same kids. A lever beside the driver changes what it is. For the player guide.
Trip numbers are read from the code: `Sim/Plan.luau`, `Sim/SkyWay.luau`, `Sim/Tune.luau`.

| | Trips | The bus gets | What is new to do |
|---|---|---|---|
| **Wheels** | 1 to 5, and the first part of later trips | | Drive, check cards, look after the kids, clear the road |
| **Boat** | 3 once, about 30 seconds. 6 to 10 | Red and white floats, a funnel | Pull the lever. Cork leaks in the floor; that goes twice as fast while the driver holds the boat steady |
| **Submarine** | 11 one long dive, 12 at the houses, 13 to 15 nearly all the way | Seals round the windows, a periscope, two propellers, fins | Shut the windows, then pull the lever. Switch the lights off when the Lantern Fish comes. Fish kids ride along |
| **Wings** | 16 to 20 | Wings of ladders, umbrellas and raincoats | Kids float up to the ceiling: pull them down by a foot. A fake never floats, so it gives itself away. Trip 20: mend the broken school bus |
| **All in one trip** | from 21 | Wheels, then boat, then submarine | A surprise on every trip, two from trip 30 |

If nobody pulls the lever it goes by itself: after 5 seconds, before a dive after 9.

Why it changes: the storm brings more water every trip. First puddles, then flooded streets, then only roofs, and at the end it has pulled houses up into the sky.

## How you get to the next one
- Nothing to buy. Finish trip 5 and the boat stage opens, trip 10 the submarine, trip 15 the sky, trip 20 the twists. A stage is five trips, planned as about 30 minutes.
- The stage stays open for good. On the title, "Stages" lets you begin at trip 1, 6, 11, 16 or 21. The furthest player on board counts for the whole crew.
- If the run ends, coins, parts and open stages stay. "Again" goes back to the trip this run began with (`Sim/Run.luau`), not to the furthest stage.

## Gaps
- The wings do not come back after trip 20. `story.md` says all of them do.
- Fish kids do not leave through the round hatch at the back yet.
- `manual/` explains only the boat. The submarine and the wings are missing there.
- Decided, not built: a blimp replaces the wings, and "Again" starts at the stage the crew was in (`CHECKLIST.md`).
