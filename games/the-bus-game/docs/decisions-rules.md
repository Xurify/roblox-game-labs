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

## 25 December 2026: the control panel
The owner's idea, tried in a mock-up. The rule above all: the panel must never replace running around. Where no page is named, the source is the owner's own list for this work or a measurement here; everything else is marked **Guess**.

**Order.** One new thing a trip: heating 2, motor 4, fuse 5, red button 8, wheel lock 9, rolling things 10, bored kid 11, fake at the switches 12. Trips 3, 6 and 7 are left out, because the bolder fakes, cold or sick and the pairs of problems begin there. On trip 2 a row cannot get too hot, and before trip 5 a fourth switch only clicks: first learn the switch, then what it costs. Against it: the red button is the funniest part and comes late.

**Leaning in**
- The camera leans, no menu opens: the road, the kids and the friends stay in sight. Owner. 0.25 s there and back.
- Three rows of four switches, 0.42 apart, seen with a field of view of 55. On 640 x 360 the smallest is above 56 px, on 1920 x 1080 a strip of the road stays above the panel. Calculated in `tests/dash.spec.luau`. Four places are covered and free for headlights, wipers, door and radio.
- One's own paws are not drawn while leaning; friends see the bear bend forward. They hid the switches in the pictures. **Guess** that nobody misses them.
- It ends by itself when a phase begins, a danger or a friend's fright has you, you stumble, curl up, or leave the wheel.

**Heating**
- 8 s in a warm row against at once with a blanket: the blanket has to stay worth the run. A row that nobody needs is pleasant for 20 s, then one kid every 8 s begins to sweat. **Guess**, both chosen so that a pair makes this mistake now and then.
- It warms a cold kid and does nothing for a sick one. So it is also a test: whoever still shivers in a warm row is sick. The crews learn that, too; they do not know it before.
- Rows have letters, because house numbers are numbers.
- The heater at the drying rack only dries blankets now.

**Power**
- Three things at once. What was on comes back on after the reset, the one that was too much stays off: otherwise the fuse would go again at once.
- The motor shuts everything in 4 s and then rests for 40 s. Without the rest it took the storm wave's work away from the crew. Each window it shuts counts as a storm job like one shut by hand; without that, trips 6 to 10 became harder with the motor than without. Measured.
- The fourth place of power costs 220 coins, between the rack fan (200) and the lamps (240). **Guess**.

**Red button:** bounce, a badly played horn, colours, a sneeze. No new sound. It stops at once when a danger or the lever comes. It never costs or earns anything.

**The frozen kid is not carried any more.** It thaws in its seat, 10 s with one warm thing, 5 with two, on a clock of 25 s. The old tests about carrying were rewritten, with the reason beside them. Too late it is a block of ice, and the same warm things help in twice the time; before, somebody tossed it out. That is my decision: without carrying, the toss had nothing left to begin with.

**A fake at the switches** never blows the fuse: a dark bus would hide the clue. It runs bent over; the bored kid walks upright and slowly with a paw out. A bold fake at the wheel or at the door presses a switch, too. Never two on their way at once.

**Wheel lock:** 10 s, sign at 3 s, then 15 s of rest. It does not lock unless 7 s of road are free of bumps, trouble, danger, lever, wave and gas station. While it holds, the bus keeps the lead a driver would have earned; without that, locking cost the race. A bold fake does not sit down at a locked wheel: it holds the door instead, because the lock promises no other punishment.

**Things that roll:** hard steering is 0.8 of a lane within a moment. At most three, at least 16 s apart, at the edge of the aisle. Stumbling takes 0.9 s. **Guess**, all of it.

**The bored kid** gets up on 6 of 10 roads that have time for it, the one in the worst mood first, and sits down when something bigger begins.

**Changed beside the panel, because the crews showed it**
- A gas station's sign no longer disappears because a danger begins, when the tank would not last. A crew could run dry without having seen a sign.
- Kids float up a little less often for 3 and 4 players (every 12 and 13 s instead of 11): with the two branches below this one joined, the sky spec is over its own limit without the panel, too.
- The storm on trips 1 to 5 is 2 to 5 % faster for 2 to 4 players. The heating is a help, and with it careful crews finished 90 % and more. Measured with 160 to 480 runs: about 90 % before, about 87 after, so this is at the edge of what the runs can show.
- The wind test now only counts windows that the gust opened. It counted every open window, and a fake that opens one is allowed to.

**Simulated crews play it honestly:** 0.8 s to lean in and look, they do not count the lamps every time, from the front they cannot tell sick from cold, and they walk to the fuse box.

**Before and after.** Before = the seat branch and the harder ideas joined, without the panel. 60 runs each, same seeds; every share can be about 6 points off.

| crew | finished | lost to storm | lost to courage | caught a run | wrong box a trip | min a trip | coins a trip |
|---|---|---|---|---|---|---|---|
| careful x1, 1 to 5 | 85% → **93%** | 15% → **7%** | 0% | 2.40 → **2.20** | 0.01 | 6.1 → **6.2** | 126 → **129** |
| careful x2, 1 to 5 | 88% → **85%** | 12% → **15%** | 0% | 2.23 → **2.52** | 0.01 | 5.0 | 146 → **147** |
| careful x3, 1 to 5 | 93% → **82%** | 7% → **17%** | 0% → **2%** | 2.75 → **3.10** | 0.00 | 5.2 → **5.1** | 164 → **163** |
| careful x4, 1 to 5 | 85% → **93%** | 12% → **7%** | 3% → **0%** | 2.60 → **3.48** | 0.00 | 5.0 → **5.3** | 168 → **169** |
| careless x1, 1 to 5 | 0% | 100% | 0% | 1.93 → **1.98** | 0.06 → **0.07** | 4.6 | 100 → **99** |
| careless x2, 1 to 5 | 0% | 92% → **93%** | 8% → **7%** | 1.95 → **2.00** | 0.05 | 3.6 | 106 → **105** |
| careless x3, 1 to 5 | 0% | 95% → **97%** | 5% → **3%** | 2.00 | 0.04 → **0.03** | 3.6 → **3.7** | 120 → **118** |
| careless x4, 1 to 5 | 0% | 93% → **95%** | 7% → **5%** | 1.95 → **2.02** | 0.00 | 3.7 → **3.6** | 127 → **124** |
| careful x1, 6 to 10 | 53% → **48%** | 42% → **52%** | 0% | 3.28 → **3.38** | 0.03 → **0.02** | 8.1 → **8.0** | 149 → **148** |
| careful x2, 6 to 10 | 70% → **75%** | 30% → **25%** | 0% | 3.77 → **3.75** | 0.03 → **0.04** | 6.3 → **6.4** | 176 → **177** |
| careful x3, 6 to 10 | 77% → **87%** | 23% → **13%** | 0% | 3.82 → **3.35** | 0.00 | 6.3 → **6.4** | 185 → **187** |
| careful x4, 6 to 10 | 70% → **75%** | 30% → **23%** | 0% → **2%** | 4.07 → **4.03** | 0.00 | 6.3 | 191 → **195** |
| random x2, 1 to 5 | 60% | 38% → **40%** | 2% → **0%** | 3.33 → **3.50** | 1.30 → **1.21** | 4.7 → **4.8** | 136 |
| careful x2 + idle | 98% → **100%** | 2% → **0%** | 0% | 1.70 → **1.77** | 0.01 | 5.1 → **5.2** | 158 → **164** |
| careful x2 + spoiler | 57% → **70%** | 43% → **30%** | 0% | 4.85 → **5.22** | 1.66 → **1.36** | 5.1 → **5.4** | 159 |
| solo trip 3 | 100% | 0% | 0% | 0.00 | 0.00 | 6.6 → **6.5** | 134 |
| solo trip 5 | 100% | 0% | 0% | 0.08 → **0.03** | 0.00 | 7.3 → **7.2** | 154 → **152** |

Bold: different from the version before.

In this table one player and four are above the 90 % asked for, both at 93 %. With 160 other seeds and the same numbers it was 87, 91, 88 and 84 % for 1 to 4 players. I left it there: more tuning would only fit the seeds.

**How long somebody has nothing to do,** a careful pair, 20 runs, only while the bus drives (`lune run scripts/bored 20`):

| trips | who | | nothing to do | 95 % of the pauses are shorter than | longest | longer than 15 s, a trip-hour |
|---|---|---|---|---|---|---|
| 3 to 5 | driver | before | 68 % of the road | 17.3 s | 52.0 s | 25.5 |
| 3 to 5 | driver | after | 60 % of the road | 14.4 s | 50.5 s | 15.1 |
| 3 to 5 | others | before | 1 % of the road | 5.3 s | 5.4 s | 0.0 |
| 3 to 5 | others | after | 1 % of the road | 8.0 s | 20.0 s | 0.3 |
| 6 to 10 | driver | before | 67 % of the road | 15.7 s | 24.7 s | 20.9 |
| 6 to 10 | driver | after | 61 % of the road | 13.0 s | 22.4 s | 9.8 |
| 6 to 10 | others | before | 1 % of the road | 5.7 s | 18.3 s | 0.2 |
| 6 to 10 | others | after | 1 % of the road | 5.1 s | 5.8 s | 0.0 |

**Weak**
- Nobody has seen it in Studio yet.
- On trip 3 there are still whole roads on which the driver only drives: the longest was 50 s, the same as before.
- Heating is so near that a driver could do all of it alone. The limits are the three lamps, the sweating and the sick ones. Watch whether friends still run with blankets.

## What is weak
- Simulated crews are not people. They never laugh, so nobody knows yet whether the pranks are funny.
- `toilet`, foam and the box have no words in `copy.md`; they are pictures only.
- With one alone at a slow PC trip 5 (boss, two stations) took more than 7 minutes in real play. Watch it.
- Trips 4 and later are full: a wave, a station, a sleeper, perhaps a flat tire. Watch whether that is lively or too much, and turn off a switch before turning a number.
