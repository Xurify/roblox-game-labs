# Decisions: trips without an end (2026-12-25)

Big and quiet trips, harder in steps, somebody who hands over each new thing, stories that end, the record. Brief: `docs/briefs/endless.md` on the branch `docs/bus-checklist`. Rules: `Sim/Course`, `Sim/Turns`, `Sim/Hand`, `Sim/Small`, `Sim/Record`. Words: `copy.md`, 10c. Topics for code: `contract.md`, "Trips without an end".

**Measured** = simulated crews or counted plans. **Pictures** = our real models drawn outside Studio (`scripts/outside/endless`), without cloth and without Roblox light. **Nobody has seen any of this in Studio, and nobody has played it.**

![The board](pictures/endless/board.jpg)

## Decided by the owner
- "I kinda like this concept that they do. How can we use and learn from this for our game?" We take the build of it (no last trip, a person for each new thing, a big event every five, small stories with an end), nothing of its content.
- Every fifth trip is the big one for ever. A quiet one between two of them. The next five on the board at the depot, without text.
- Harder in steps one can feel, level where a very good four wins about half.
- Nika ends by about trip 20. Then small stories, one at a time.
- One value for the stage screen, one small painted number for every ten trips. No daily list, nothing that punishes staying away.
- Decided in the blimp job: from 21 on the blimp takes turns with the others, not all four in every trip.

## Trips 1 to 60 as they were
Means of 40 plans for each trip, two players, `lune run scripts/endless sheet 40` on `test/bus-all-together` before this work.

| Trip | Big one | Ways | Kids | Fakes | Dangers | Troubles | Surprises | Boss | Minutes of road |
|---|---|---|---|---|---|---|---|---|---|
| 1 |  | wheels | 10.0 | 2.0 | 0.0 | 1.0 | 0.0 |  | 2.8 |
| 2 |  | wheels | 10.0 | 2.0 | 1.0 | 1.0 | 0.0 |  | 3.0 |
| 3 |  | wheels | 10.0 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.3 |
| 4 |  | wheels | 10.0 | 2.0 | 1.0 | 1.0 | 0.0 |  | 3.2 |
| 5 | storm | wheels | 11.0 | 2.0 | 1.0 | 1.0 | 0.0 | yes | 3.5 |
| 6 |  | wheels boat | 11.8 | 2.0 | 2.0 | 1.0 | 0.0 |  | 3.4 |
| 7 |  | wheels boat | 11.9 | 2.0 | 2.0 | 2.0 | 0.0 |  | 3.7 |
| 8 |  | wheels boat | 11.8 | 2.0 | 1.0 | 2.0 | 0.0 |  | 3.4 |
| 9 |  | wheels boat | 11.9 | 2.0 | 2.0 | 2.0 | 0.0 |  | 3.7 |
| 10 | storm | wheels boat | 12.6 | 2.0 | 1.2 | 2.0 | 0.0 | yes | 3.9 |
| 11 |  | wheels boat submarine | 12.5 | 2.0 | 1.0 | 2.0 | 0.0 |  | 4.1 |
| 12 |  | wheels boat submarine | 12.9 | 2.0 | 1.0 | 1.3 | 0.0 |  | 4.1 |
| 13 |  | wheels submarine | 12.5 | 2.0 | 1.0 | 2.0 | 0.0 |  | 4.2 |
| 14 |  | wheels submarine | 12.7 | 2.0 | 1.0 | 2.0 | 0.0 |  | 4.2 |
| 15 | storm | wheels submarine | 13.2 | 2.0 | 1.0 | 2.0 | 0.0 | yes | 4.2 |
| 16 |  | wheels air | 13.4 | 2.0 | 2.0 | 2.0 | 0.0 |  | 3.9 |
| 17 |  | wheels air | 13.5 | 2.0 | 2.0 | 2.0 | 0.0 |  | 3.9 |
| 18 |  | wheels air | 13.1 | 2.0 | 1.0 | 2.0 | 0.0 |  | 3.6 |
| 19 |  | wheels air | 13.4 | 2.0 | 2.0 | 2.0 | 0.0 |  | 3.8 |
| 20 | storm | wheels air | 13.8 | 2.0 | 1.2 | 2.0 | 0.0 | yes | 4.4 |
| 21 |  | wheels boat submarine | 14.0 | 2.4 | 1.0 | 1.5 | 1.0 |  | 4.1 |
| 22 |  | wheels boat submarine | 13.5 | 2.1 | 1.0 | 1.8 | 1.0 |  | 4.2 |
| 23 |  | wheels boat submarine | 14.0 | 2.4 | 1.0 | 1.6 | 1.0 |  | 4.2 |
| 24 |  | wheels boat submarine | 13.9 | 2.1 | 1.0 | 1.6 | 1.0 |  | 4.2 |
| 25 | storm | wheels boat submarine | 14.2 | 2.2 | 0.0 | 1.5 | 1.0 | yes | 4.2 |
| 26 |  | wheels boat submarine | 14.0 | 2.1 | 1.0 | 1.6 | 1.0 |  | 4.2 |
| 27 |  | wheels boat submarine | 13.8 | 2.0 | 1.0 | 1.6 | 1.0 |  | 4.2 |
| 28 |  | wheels boat submarine | 14.1 | 2.1 | 1.0 | 1.6 | 1.0 |  | 4.2 |
| 29 |  | wheels boat submarine | 14.0 | 2.2 | 1.0 | 1.5 | 1.0 |  | 4.2 |
| 30 | storm | wheels boat submarine | 13.9 | 2.4 | 0.0 | 1.7 | 2.0 | yes | 4.2 |
| 31 |  | wheels boat submarine | 14.0 | 2.3 | 1.0 | 1.7 | 2.0 |  | 4.2 |
| 32 |  | wheels boat submarine | 14.7 | 2.5 | 1.0 | 1.5 | 2.0 |  | 4.1 |
| 33 |  | wheels boat submarine | 13.7 | 2.5 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 34 |  | wheels boat submarine | 13.6 | 2.3 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 35 | storm | wheels boat submarine | 13.8 | 2.4 | 0.0 | 1.5 | 2.0 | yes | 4.2 |
| 36 |  | wheels boat submarine | 13.7 | 2.4 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 37 |  | wheels boat submarine | 14.2 | 2.3 | 1.0 | 1.6 | 2.0 |  | 4.1 |
| 38 |  | wheels boat submarine | 13.6 | 2.1 | 1.0 | 1.8 | 2.0 |  | 4.3 |
| 39 |  | wheels boat submarine | 14.0 | 2.7 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 40 | storm | wheels boat submarine | 14.3 | 2.3 | 0.0 | 1.6 | 2.0 | yes | 4.1 |
| 41 |  | wheels boat submarine | 14.2 | 2.2 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 42 |  | wheels boat submarine | 14.1 | 2.5 | 1.0 | 1.5 | 2.0 |  | 4.1 |
| 43 |  | wheels boat submarine | 14.0 | 2.3 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 44 |  | wheels boat submarine | 13.5 | 2.4 | 1.0 | 1.6 | 2.0 |  | 4.1 |
| 45 | storm | wheels boat submarine | 14.0 | 2.3 | 0.0 | 1.7 | 2.0 | yes | 4.2 |
| 46 |  | wheels boat submarine | 13.6 | 2.4 | 1.0 | 1.7 | 2.0 |  | 4.2 |
| 47 |  | wheels boat submarine | 13.9 | 2.3 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 48 |  | wheels boat submarine | 14.2 | 2.4 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 49 |  | wheels boat submarine | 13.2 | 2.5 | 1.0 | 1.7 | 2.0 |  | 4.2 |
| 50 | storm | wheels boat submarine | 14.2 | 2.2 | 0.0 | 1.4 | 2.0 | yes | 4.1 |
| 51 |  | wheels boat submarine | 13.8 | 2.4 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 52 |  | wheels boat submarine | 14.0 | 2.3 | 1.0 | 1.6 | 2.0 |  | 4.1 |
| 53 |  | wheels boat submarine | 13.8 | 2.2 | 1.0 | 1.7 | 2.0 |  | 4.2 |
| 54 |  | wheels boat submarine | 13.9 | 2.3 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 55 | storm | wheels boat submarine | 14.1 | 2.5 | 0.0 | 1.6 | 2.0 | yes | 4.2 |
| 56 |  | wheels boat submarine | 14.0 | 2.2 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 57 |  | wheels boat submarine | 13.4 | 2.4 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 58 |  | wheels boat submarine | 13.9 | 2.3 | 1.0 | 1.5 | 2.0 |  | 4.1 |
| 59 |  | wheels boat submarine | 14.2 | 2.5 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 60 | storm | wheels boat submarine | 13.7 | 2.3 | 0.0 | 1.8 | 2.0 | yes | 4.2 |

The holes:
1. **The big trips after 20 were easier than the others.** The boss pushed the only danger out, and nothing came in its place.
2. **From 31 on every trip is the same trip:** 14 kids, one danger, two surprises, 4.2 minutes, for ever.
3. No trip was ever quieter than the one before.
4. The air never came back after trip 20. (The blimp job has repaired that since.)
5. A careless four won 80 % of trip 60, a careful four all of them.

## Built: the same table now
| Trip | Big one | Ways | Kids | Fakes | Dangers | Troubles | Surprises | Boss | Minutes of road |
|---|---|---|---|---|---|---|---|---|---|
| 1 |  | wheels | 10.0 | 2.0 | 0.0 | 1.0 | 0.0 |  | 2.8 |
| 2 |  | wheels | 10.0 | 2.0 | 1.0 | 1.0 | 0.0 |  | 3.0 |
| 3 |  | wheels | 10.0 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.3 |
| 4 |  | wheels | 10.0 | 2.0 | 1.0 | 1.0 | 0.0 |  | 3.2 |
| 5 | storm | wheels | 11.0 | 2.0 | 1.0 | 1.0 | 0.0 | yes | 3.5 |
| 6 |  | wheels boat | 11.8 | 2.0 | 2.0 | 1.0 | 0.0 |  | 3.4 |
| 7 |  | wheels boat | 11.9 | 2.0 | 2.0 | 2.0 | 0.0 |  | 3.7 |
| 8 | *quiet* | wheels boat | 11.8 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.0 |
| 9 |  | wheels boat | 11.9 | 2.0 | 2.0 | 2.0 | 0.0 |  | 3.7 |
| 10 | storm | wheels boat | 12.6 | 2.0 | 1.2 | 2.0 | 0.0 | yes | 3.9 |
| 11 |  | wheels boat submarine | 12.5 | 2.0 | 1.0 | 2.0 | 0.0 |  | 4.1 |
| 12 |  | wheels boat submarine | 12.9 | 2.0 | 1.0 | 1.3 | 0.0 |  | 4.1 |
| 13 | *quiet* | wheels submarine | 12.5 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.7 |
| 14 |  | wheels submarine | 12.7 | 2.0 | 1.0 | 2.0 | 0.0 |  | 4.2 |
| 15 | storm | wheels submarine | 13.2 | 2.0 | 1.0 | 2.0 | 0.0 | yes | 4.2 |
| 16 |  | wheels blimp | 13.4 | 2.0 | 2.0 | 2.0 | 0.0 |  | 4.0 |
| 17 |  | wheels blimp | 13.5 | 2.0 | 2.0 | 2.0 | 0.0 |  | 4.0 |
| 18 | *quiet* | wheels blimp | 13.1 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.3 |
| 19 |  | wheels blimp | 13.4 | 2.0 | 2.0 | 2.0 | 0.0 |  | 4.0 |
| 20 | broken bus | wheels blimp | 13.8 | 2.0 | 1.2 | 2.0 | 0.0 | yes | 4.5 |
| 21 |  | wheels boat submarine | 14.0 | 2.4 | 1.0 | 1.5 | 1.0 |  | 4.1 |
| 22 |  | wheels boat blimp | 13.6 | 2.1 | 2.0 | 0.8 | 1.0 |  | 3.9 |
| 23 | *quiet* | wheels submarine blimp | 13.4 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.7 |
| 24 |  | wheels boat submarine | 13.9 | 2.3 | 1.0 | 1.6 | 1.0 |  | 4.2 |
| 25 | every vehicle | wheels boat submarine blimp | 14.1 | 2.0 | 1.0 | 1.4 | 0.0 |  | 4.2 |
| 26 |  | wheels submarine blimp | 13.8 | 2.1 | 1.0 | 1.8 | 1.0 |  | 4.2 |
| 27 |  | wheels boat submarine | 14.0 | 2.2 | 1.0 | 1.6 | 1.0 |  | 4.2 |
| 28 | *quiet* | wheels boat blimp | 14.1 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.4 |
| 29 |  | wheels submarine blimp | 14.1 | 2.1 | 1.0 | 1.9 | 1.0 |  | 4.3 |
| 30 | Marge rides along | wheels boat submarine | 14.0 | 2.1 | 1.0 | 1.7 | 1.0 |  | 4.2 |
| 31 |  | wheels boat blimp | 14.1 | 2.2 | 2.0 | 0.8 | 2.0 |  | 4.0 |
| 32 |  | wheels submarine blimp | 14.7 | 2.6 | 1.0 | 1.7 | 2.0 |  | 4.2 |
| 33 | *quiet* | wheels boat submarine | 14.0 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.7 |
| 34 |  | wheels boat blimp | 13.8 | 2.2 | 2.0 | 0.8 | 2.0 |  | 3.9 |
| 35 | bus nine | wheels submarine blimp | 15.1 | 2.0 | 1.0 | 1.9 | 0.7 |  | 4.3 |
| 36 |  | wheels boat submarine | 13.6 | 2.5 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 37 |  | wheels boat blimp | 14.3 | 2.7 | 2.0 | 0.7 | 2.0 |  | 3.9 |
| 38 | *quiet* | wheels submarine blimp | 13.7 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.7 |
| 39 |  | wheels boat submarine | 14.0 | 2.2 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 40 | inspection | wheels boat blimp | 14.5 | 2.4 | 1.8 | 0.0 | 1.0 | yes | 3.8 |
| 41 |  | wheels submarine blimp | 14.2 | 2.3 | 1.0 | 1.8 | 2.0 |  | 4.3 |
| 42 |  | wheels boat submarine | 14.1 | 2.2 | 1.0 | 1.5 | 2.0 |  | 4.1 |
| 43 | *quiet* | wheels boat blimp | 14.4 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.4 |
| 44 |  | wheels submarine blimp | 13.5 | 2.2 | 1.0 | 1.9 | 2.0 |  | 4.2 |
| 45 | every vehicle | wheels boat submarine blimp | 14.2 | 2.5 | 1.0 | 1.5 | 1.0 |  | 4.1 |
| 46 |  | wheels boat blimp | 13.9 | 2.1 | 2.0 | 0.8 | 2.0 |  | 3.9 |
| 47 |  | wheels submarine blimp | 13.9 | 2.2 | 1.0 | 1.8 | 2.0 |  | 4.3 |
| 48 | *quiet* | wheels boat submarine | 14.4 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.7 |
| 49 |  | wheels boat blimp | 13.3 | 2.4 | 2.0 | 0.8 | 2.0 |  | 3.9 |
| 50 | Marge rides along | wheels submarine blimp | 14.2 | 2.0 | 1.0 | 1.8 | 1.0 |  | 4.3 |
| 51 |  | wheels boat submarine | 13.8 | 2.3 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 52 |  | wheels boat blimp | 14.1 | 2.5 | 2.0 | 0.8 | 2.0 |  | 4.0 |
| 53 | *quiet* | wheels submarine blimp | 14.0 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.7 |
| 54 |  | wheels boat submarine | 14.0 | 2.5 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 55 | bus nine | wheels boat blimp | 15.8 | 2.0 | 2.0 | 0.8 | 0.7 |  | 4.0 |
| 56 |  | wheels submarine blimp | 14.0 | 2.4 | 1.0 | 1.8 | 2.0 |  | 4.2 |
| 57 |  | wheels boat submarine | 13.6 | 2.5 | 1.0 | 1.6 | 2.0 |  | 4.2 |
| 58 | *quiet* | wheels boat blimp | 14.4 | 2.0 | 0.0 | 1.0 | 0.0 |  | 3.4 |
| 59 |  | wheels submarine blimp | 14.2 | 2.2 | 1.0 | 1.8 | 2.0 |  | 4.3 |
| 60 | inspection | wheels boat submarine | 13.7 | 2.1 | 1.0 | 0.0 | 1.0 | yes | 3.9 |

### Big trips after 20 take turns
| Trip | What | Made of |
|---|---|---|
| 25, 45, 65 ... | Every vehicle in one trip: blimp to the school, two stops on wheels, the boat, then down | the four vehicles there are |
| 30, 50 ... | Marge rides along. She stands at the front with her headset, counts the kids and says when there is one too many. A cocoa makes her happy, once | Marge from the depot, her radio lines |
| 35, 55 ... | **Bus nine has broken down and its kids come over.** Two to five more at the stop of the rescue, they pay | **the really new one.** The bus is the one of trip 20, washed, with a 9 and an open flap |
| 40, 60 ... | Inspection. Arthur Cole gets on twice, nothing lies on the road, and the storm is closer behind | the boss there was |

| Decided here | Why | How strong | Against it |
|---|---|---|---|
| Trip 25 is the only one with all four vehicles, the others keep their three | the owner does not want all four in every trip, the brief wants one big trip with every vehicle | **Owner**, both | three levers in one trip |
| A big trip has one surprise less than its neighbours | the big thing is the surprise | Guess | |
| The surprises "fake cards" and "a whole class" never meet bus nine | they also change who gets on | spec | |
| After 20 the boss comes only on his own trip | he was there on every big one, so he was no event | Guess | with him goes one reason to keep the bus clean on the others |
| The quiet trip is the third after a big one: 8, 13, 18, 23 ... | the middle, so it goes up, down, up | Guess | |
| Quiet up to 20: no danger and one trouble less. After 20 also a short storm without lightning, at half the pace, and no surprise | trips up to 20 are full of new things, they should change little | measured | trip 13 has no lantern fish any more. 11 and 15 have it |
| Marge has no story on her trip | two people who talk at the same time | Guess | |

![The signs](pictures/endless/signs.jpg)

These flat signs were replaced by paintings the same day, see the end of this page. The order and the meaning are the same.

The board hangs over Lou's counter, turned to the door of the bus. Signs, first row: wheels, boat, submarine, blimp, a normal day, quiet, storm. Second: broken bus, every vehicle, Marge, bus nine, inspection, and then the surprises that were there. A sign always tells the truth: the board asks the same rule as the plan (spec).

## Harder in steps
After every big trip one thing gets harder, and Marge says which, once. After 56 nothing more comes.

| From | What | Numbers (`Tune.LATE`) |
|---|---|---|
| 26 | less time | the storm 0.05 a second faster, 30 % more to do in it |
| 31 | two at once | two surprises that go together, two things that overlap |
| 36 | less time | 0.1 and 55 % |
| 41 | more to see through | better fakes, bold ones and mischief more often |
| 46 | less time | 0.13 and 80 % |
| 51 | two at once | a kid stiff with cold in every storm |
| 56 | less time | 0.15 and 100 %, and there it stays |

These are for one crew size in the middle; `Tune.LATE_CREW` and `Tune.STORM_CREW` share them out, so that one player alone gets less of both.

**Bots, 40 trips each, how many were finished.** `lune run scripts/endless bots 40`. Every trip is begun with a full lead, seats bought. "Very good" is a new style, `sharp`: sees everything at once and knows every rule.

| | | 21 | 30 | 40 | 60 |
|---|---|---|---|---|---|
| **One player, before** | careless | 85 % | 85 % | 67 % | 77 % |
| | normal | 100 % | 95 % | 95 % | 95 % |
| | very good | 100 % | 100 % | 100 % | 97 % |
| **One player, now** | careless | 85 % | 57 % | 2 % | 0 % |
| | normal | 100 % | 90 % | 65 % | 5 % |
| | very good | 100 % | 97 % | 82 % | **40 %** |
| **Four, before** | careless | 62 % | 80 % | 70 % | 80 % |
| | normal | 100 % | 100 % | 100 % | 100 % |
| | very good | 100 % | 100 % | 100 % | 100 % |
| **Four, now** | careless | 62 % | 20 % | 0 % | 0 % |
| | normal | 100 % | 100 % | 52 % | 7 % |
| | very good | 100 % | 100 % | 90 % | **52 %** |

The level part, very good four, ordinary trips, 24 each:

| Boat and submarine | Blimp and boat | Blimp and submarine |
|---|---|---|
| 57: 54 %, 66: 37 %, 69: 58 %, 72: 62 % | 61: 20 %, 64: 62 %, 67: 50 % | 56: 29 %, 59: 50 %, 62: 75 %, 71: 33 %, 74: 70 %, 77: 62 %, 86: 20 %, 89: 66 % |

- With 40 runs a difference of 15 points can be luck, with 24 even 20.
- **The first trip after a big one is the hardest of its five** (56, 61, 71, 86: 20 to 33 %). That comes from the pace of a stage, which was there before (`Tune.PACE`). Not changed.
- Blimp with submarine was won by only 13 % after the merge with the blimp. `Tune.WAY_LATE` gives that pair a little time back.
- On the inspection nothing lies on the road, so trip 60 was easier than 57 (80 % to 50 %). `Tune.CHECK_PACE` repairs that.
- **What speaks against it:** a normal crew hardly gets past 60, a careless one hardly past 40. Before, both went on for ever. The brief asks for the middle of a very good crew, so this follows from it. If it feels too hard, make `PACE_LATE` in the last two lines of `Tune.LATE` smaller.
- Trips 1 to 20 were compared on the same seeds with the branch before: careless pair, first stage: 25 of 96 runs finished now, 24 of 96 before. Careful pair on 16 to 20: the usual trip lasts 430 s now, 441 s before. No difference beyond luck.

## Somebody hands it over
![In the hall](pictures/endless/handing-over.jpg)

They stand beside the door of the bus in the hall and hold it out. One line, then you take it. Whoever drives off has it anyway. It is kept for each player, so it never comes twice, and a friend who had it long ago sees nobody.

| Before trip | Thing | Who | For |
|---|---|---|---|
| 1 | list | Marge | the list |
| 2 | pump, pencils | Lou, Mrs. Park | flat tire, drawing |
| 3 | clothespins | Albert | wet blankets |
| 4 | thermos, switches | June, Lou | gas, seat heating and windows |
| 5 | stamp, broom | Arthur Cole, Lou | he rides along, dirt stays |
| 6 | corks | Lou | the boat leaks |
| 7 | water can | Lou | the engine boils |
| 8 | straps, oil can | Mrs. Park, Lou | the shelves, the door jams |
| 9 | headlamp | June | headlamps go out |
| 11 | jug, syrup | Nika's mother, Albert | fish kids, cold or sick |
| 15 | cover | Lou | the red button |
| 16 | needle and thread | Lou | the balloon |
| 18, 19 | fuse, wheel lock | Lou | the fuse box, the lock |

![Who hands over](pictures/endless/people.jpg)

June Patel is a beaver now: until here she was only a voice and a name. Species: we, a **Guess**. The things are for the hand-over only; the tool itself works as before.

## All stories
One table in code: `Small.WHEN`. "Planned" is when it should end, "measured" is when half of 80 careers have seen its last scene (`lune run scripts/stories 80`).

| Story | Who | From | Planned end | Measured | Last scene | What stays |
|---|---|---|---|---|---|---|
| Sightings | everybody on board | 3 | 20 | 21 | nine in line | nothing |
| **Nika** | Nika, Elfi, Josie | 10 | 19 | 17 to 19 | Josie is told | a photo at Lou's |
| Lana | Lana | 2 | 10 | 9 to 19 | a lamp on the dark door | a drawing in the bus |
| Greta | Greta | 21 | 26 | 31 | last year's class | a drawing in the bus |
| Benno | Benno | 21 | 21 | 21 | his own door | he rides again |
| Benno in disguise | Benno | 2 | 10 or 15 | 19 | the boss asks, at the inspection | cap or pencil |
| **Lou's boat** | Lou, Mrs. Park, Albert | 22 | 30 | 33 | once around the lake, at five in the morning | its name, "Nearly", on the hull |
| **Marge's pigeon** | Marge, Mrs. Park | 22 | 36 | 42 | three on the shelf | a nest of blue wool |
| Ira | Ira, Tessa | 1 | 42 | 48 | under one blanket | a paper lantern |
| **The old ticket** | Arthur Cole, Albert | 22 | 48 | 55 | home for soup | the ticket |
| Mrs. Park | Mrs. Park | 1 | 54 | after 60 | she forgets nothing | scarf, umbrella |

The boat, the pigeon and the ticket are new and written completely, four steps each. Nika's main story used to be over for half of the players by 27, now by 22.

![The boat has a name](pictures/endless/boat.jpg)

| Decided here | Why | How strong | Against it |
|---|---|---|---|
| After 20 one story at a time, a begun one goes on first | the brief | **Owner**, spec | |
| Benno in disguise comes beside the thread, before trip 20 | nobody has to follow him, he is a joke at the door | Guess | so it is not quite "one at a time" |
| When all are told, Marge has six lines about how everybody is now, every other trip | "other small moments take their place" | Guess for the number | only six. Then they come round again |
| The furthest player on board counts | the brief. Nobody misses the end | **Owner**, spec | a new friend may see a last scene without its beginning |

## The record
- The slip at the end of a run has "This crew: trip 34" when there are friends. A crew is exactly these players, in any order. The save holds a number made from their ids, never a name, and at most 20 crews.
- `you.record` holds my best, the best of this crew, and the number for the bus. The stage screen already shows the best trip of a player from the same place in the save.
- 10, 20, 30 ... in cream paint under the windows on the side of the door, at most five, then the oldest makes room. It is the furthest player on board. Nothing else on the outside was changed.

![The numbers](pictures/endless/numbers.jpg)

## Three rounds of pictures: what was wrong
1. June's tail was not joined to her. Things that were held out stuck in bellies. The board hung behind the awning of the counter. Numbers had corners like cut paper.
2. The people held their own tool and the new thing at once. The flap of bus nine opened inwards. The washed bus still had the cards of the fakes in it. The name of the boat floated beside the hull. On the signs, shoulders came out over the frame.
3. After the merge: the signs for the air showed a bus that flies without its balloon. The 40 on the bus touched a chip in the paint, and a sixth number would have been under the wheel arch.

![Bus nine](pictures/endless/bus-nine.jpg)
![Marge on board](pictures/endless/marge-on-board.jpg)

## Tests that were changed, and why
- `tests/run`: `endless`, `sky` and `difficulty` are shared out test by test, because all long specs had landed in one of the six parts (11 minutes). `stories` must not be: it shares out its own seeds, and both together would play only a sixth of them.
- `sky.spec`, `plan.spec`, `difficulty.spec`: more seeds for the same limits (12 for 6, for two players 18 for 12, 32 for 8). Each small sample had an unlucky draw. On larger ones the branch before and this one are alike: 6 trips of 139 over the time limit and 4 of 137; 72 frozen kids and 74; 24 of 96 careless pairs through the first stage and 25 of 96.
- `plan.spec`: on a quiet trip two calm roads may follow each other. `deep.spec`: no fish on the quiet trip 13. `twists.spec`: trip 25 has every vehicle.
- Each new rule has a case in `endless.spec` or `stories_screen.spec` that was seen to fail without it (25 on a copy, by a script, and those for the pair of vehicles by hand). What is only drawn has none.

## Missing, and weak
- **Not seen in Studio, not played.** Loading time and frame rate are not measured.
- A quiet trip is quiet only by its rules. There is no sunshine and there are no puddles to look at.
- Bus nine on trip 35 waits on a street that may lie under water at that moment. Its place at the stop was only drawn dry.
- The hand-over uses sounds that were there. No new recordings.
- `scripts/words.py` was **not** run. `copy.md` and `Words.luau` had grown apart in 576 lines before this work, and running it would throw newer words away. The new lines were put into both by hand.
- `selene` cannot load its list in the cloud, so lint did not run there.

## The pictures on the board are paintings now (25 December)
| Decided | Why | How strong | Against it |
|---|---|---|---|
| Every trip has a small painting on paper instead of a sign cut from flat shapes, on the board over the counter and on the workshop door | "Let's make these paintings or whatever look better" | **Owner** asked, the style is our proposal | 21 packed pictures travel with the game; each is unpacked only when it hangs there |
| They are painted from the real bus, town and animals (`scripts/outside/paintings`) | the flat bus was not quite ours, and the whole looked like app icons | seen in pictures | whoever changes a model or the eyes has to paint again |
| One clear thing in each: four small views for "every vehicle", a pale blue bus for bus nine, a grey one in the bushes for the broken bus | they hang two studs wide across a hall | seen small, not tested with players | |

![The paintings](pictures/paintings/sheet.jpg)

**Size of the paintings (built, 25 December).** 21 of them at 384 pixels were 904,000 characters, which every player loads before the
start. At 320 pixels and stronger compression they are 505,000, and side by side at the size of the board I see no difference. They have
a limit of their own in `tests/stages.spec.luau` (600,000); the five stage pictures keep theirs (1,500,000).
