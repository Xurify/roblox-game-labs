# Decisions: rules (2026-12-24, by night)

Short, with the reason and the number. What the owner said comes from `design.md`, `people.md`, `wear.md`, `what-connects.md`.

## Round 1
- **The first trip lasts about three minutes** (simulated careful pair 2:35, one alone 3:10, careless 2:34 to 3:20). It ends with carrying the sleeping moth to Lantern House, because a trip should end with something warm in your arms, not with a clock. No tree, no wave: both begin trip 2, so each is learned alone.
- **A shuffled deck, not dice, decides the order of stops.** Dice repeat; a deck cannot. Two stretches of the same kind never touch. Checked over 30 trips x 40 seeds.
- **Lou's two presents** come after trips 1 and 2, when nobody can buy anything yet.
- **Only strangers get a clock at Lou's** (90 s). Friends leave when they sit in the bus.

## Part B
- **Each piece is a file and a switch.** One unfinished thing can be turned off in `Config.PART_B` without touching the rest.
- **Sleepers:** the stop gets 12 s longer for each, and a grown-up fetches a forgotten one after 16 s. Otherwise one alone would lose the storm race to a kindness.
- **The Lost and Found prank is one press.** `what-connects.md` imagines carrying a friend. A friend who is carried cannot do anything and does not laugh; two seconds in a box and out with a hat is the same joke without taking the game away.
- **Gas stations use the phase of the tree**, not a stop inside a leg. Everything that already works there (door, horn, rope, everybody back in) works at the pump on the first day. While the bus stands under the roof the storm comes on at 0.4 of its speed: it should feel like breathing out.
- **A flat tire: hold the pedal and the bus stands.** No new button, and it is what a driver would do.
- **The kid at the curb comes back by itself** at the next stop. Nobody is lost, but the driver has seen it.
- **Nikita's fate has no button that says what is right.** Doing nothing keeps him.
- **Whoever runs up with the key already down can work.** In real play the tester pressed two steps too early, the server said no, and nothing happened for 80 s although the key was down. The same with a scared kid in the wave: 40 s. Now everything you do by holding the key begins as soon as you are close enough, and goes on when the jack becomes the wheel.
- **Foam, box and hat are seen by the one they happen to** (plain, `Plain/Paws`). A prank the victim cannot see is not one.
- **Nobody can be left on the road.** Twice in real play the tester stood outside while the bus drove on: once pushed out of the doorway by the closing door, once by running out again in the second before it shut. Now the closing door pulls in whoever stands in it, and once a second the rules look whether anybody is outside.

## Numbers, simulated crews (24 December, by night; newer ones below)
Goal: a careful crew finishes trips 1 to 5 in 70 to 80 of 100 runs and trips 6 to 10 in 30 to 40, within 10 for every size of crew.

| crew | careful, trips 1 to 5 | careful, trips 6 to 10 | careless, trips 1 to 5 |
|---|---|---|---|
| 1 | 81 | 39 | 1 |
| 2 | 74 | 33 | 0 |
| 3 | 73 | 26 | 0 |
| 4 | 73 | 34 | 0 |

100 runs each, so every number can be 5 off. Three players are a little below the goal later on. With one who does nothing a careful pair still gets 70, with one who does harm 24. A trip takes 5.3 to 7.2 minutes, the first one 2.6 to 3.2. Again: `python scripts/fair.py 100`; one crew alone: `lune run scripts/pace 80 1 6 nothing 0.48`.

The kid in the costume, 156 takes: a careful pair gets back 81 %, a careless one 50 %.

## 25 December 2026: difficulty back to the design
**What was wrong.** On main nobody careful ever lost, and the storm never even caught them. Found by playing older commits with the same tool (12 runs each, a careful pair, trips 1 to 5):

| commit | caught a run | lead kept at the end of a trip | what happened |
|---|---|---|---|
| 5c06e6b | 2.67 | 48 s | as the design wants: 83 % finish |
| 21afcd6 | 0.67 | 59 s | kids wait for a yes. The bots never said it at a shelter, so each one cost them 45 s, and the storm was made slower to make up for it |
| 908f3cb | 0.00 | 108 s | the bots say yes at the shelter. The slower storm stayed |
| 90d1bf7 | 0.00 | 116 s | dark rows, pranks and lightning cost less courage, so careless crews no longer lose that way |

- **The 40 % of solo runs that went nowhere:** the simulation stopped after one hour, and one alone needed 11.6 minutes a trip. With 100 minutes 60 of 60 finish. No hang, neither in the rules nor in the bot. Now each trip gets 20 minutes, and a run that is cut off says `time`. A third way to lose, five angry calls (`fired`), was not counted either.
- **Why a careless pair lost and one careless player did not:** the storm came at 0.95 of its speed for two, but at 0.3 for one, 0.75 for three and 0.85 for four, and standing cost one alone about half. Two had the fewest hands for the most storm.
- **Why pressing at random always worked:** that bot is careful at everything except whom it grabs, and only its first two wrong grabs in a trip cost lead.

**What changed,** all in `Sim/Tune`:
- `PACE`: the storm is faster from trip 3 on. Trips 1 and 2 keep their numbers here; only the crew size below moves them a little, and in the 24 careful runs of the new spec nobody is caught there. Measured. I tried the dearer stops of before 21afcd6 first and dropped them: they made 17 % of careless pairs lose on trip 2.
- `PACE_CREW`: new numbers for each crew size, and a row for each stage. With one row for all later trips none of 12 crews of four finished trips 16 to 20. Measured.
- `JOBS`: the third catch in a run asks for 19, 39, 62, 85 jobs instead of 18, 35, 54, 75. A careful pair does about 42 in that minute, so it always got away, and the only way to lose was to be caught five to seven times. Measured.
- `WANT` for one alone 22 s instead of 14, `LEAK_EVERY` for one alone 60 s instead of 14: alone the bus stands for every wish and every leak. On trips 6 to 10 it stood for 4 and a half minutes a trip. Measured; that 60 s feels right on a boat is a **Guess**.

**Before and after,** 60 runs each, so every number can be 6 off:

| crew | trips 1 to 5 | trips 6 to 10 | careless, trips 1 to 5 |
|---|---|---|---|
| 1 | 100 → 82 | 60 → 47 | 100 → 0 |
| 2 | 100 → 83 | 100 → 43 | 65 → 0 |
| 3 | 100 → 82 | 100 → 53 | 100 → 0 |
| 4 | 100 → 82 | 100 → 43 | 98 → 0 |

With other seeds (40 runs): 72, 78, 88, 85 and 55, 42, 45, 45. These are the upper end of the design on purpose: bots know the rules and never look for a button.

**Not reached:**
- One alone needs 8.9 minutes for a finished trip 6 to 10 (11.6 before), 7.0 for trips 2 to 5. The design says 5 to 7. The rest is walking to and from the wheel, since the bus only drives with somebody at it.
- The first trip of two to four players takes 3.2 minutes as before, not 3.5.
- One who does harm costs a careful pair 36 points, not 10 (before nothing could cost them anything).
- Careless crews get past trip 2 and mostly lose on trip 4. None finishes; the design allows up to 25.
- Trips 11 and on were only checked with 20 runs for each crew and stage: 35 to 75 % finish. They need a round of their own.
- Coins for each trip played: careful crews lose at most 8 %, careless ones 17 to 19 %, because a lost trip is a short one. No pay was changed.

## What is weak
- Simulated crews are not people. They never laugh, so nobody knows yet whether the pranks are funny.
- `toilet`, foam and the box have no words in `copy.md`; they are pictures only.
- With one alone at a slow PC trip 5 (boss, two stations) took more than 7 minutes in real play. Watch it.
- Trips 4 and later are full: a wave, a station, a sleeper, perhaps a flat tire. Watch whether that is lively or too much, and turn off a switch before turning a number.
