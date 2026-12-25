# Decisions: rules (2026-12-24, by night)

**The trips on which things begin are out of date here:** the table that counts is in [`decisions-together.md`](decisions-together.md).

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

## 2026-12-25: shelves and the kids' own things
The owner said yes to the plan: big things go up, favourite things stay on the lap. What was still open, and what I decided:

| Decision | Why | How strong | What speaks against it |
|---|---|---|---|
| **It begins on trip 7, not in the first stage** | It should come on an early trip on which nothing else is new. Trips 2 to 6 each bring something for sure (flat tire; river, costume, damp blankets; petrol, the Tapper; fire and the boss; the boat). On 7 and 8 only the engine can boil and the door can jam, and both come from hard driving: in 160 simulated careful trips each neither happened once | measured | a new crew plays half an hour before it sees a kite. `Tune.SHELF.BIG_FROM = 4` is the only change needed, and it costs simulated crews nothing in stage 1 |
| Favourite things on 8, falling on 12, parked tools on 14, the fake on 17 | One new thing at a time. 12, 14 and 17 are trips without anything else that is new | rule of the owner | all of it is far away; the numbers stand in one block |
| No big thing on every fifth trip | Boss and big storm fill it already. A lone player then had 50 s without anything nice | measured | |
| Alone only every second trip has a big thing | With 80 % long flights (over 800 s) went from 5 to 13 of 600. With 50 % it is 7 | measured, small numbers | |
| A kid without a place gets the blocked one and stands beside it | So lifting that thing always solves it, and nothing else in the rules has to know a kid without a seat | reasoned | a kid stands while the bus drives |
| The wish stops after 40 s and comes back 30 s later. It costs a little mood, never courage | The storm clock is enough pressure. A wish that counts as given up would scare the whole crew for a kite | **Guess** | it can be ignored |
| A fallen thing has wobbled for 1.4 s, and who takes it in that time has saved it | A warning everybody can see turns bad driving into a job for the friend in the back | **Guess** for the 1.4 s | |
| A hard brake is a fall from above 40 to below 24 within 0.6 s | The hook `brake` that makes the crew sit down comes with the first touch of the pedal at full speed. It is the same trigger here, but the pedal has to stay down, else nobody could slow down carefully | reasoned, tested | one more condition than for sitting down |
| Steering hard is measured as in `feat/bus-control-panel`: 0.8 lanes, of which 0.6 a second are forgiven | One system after the merge. In 260 minutes of simulated careful driving it never went off; one lane to the side around a bump is about 0.5 | measured | people steer more than simulated drivers |
| Nothing falls in the storm wave | There everybody has to brake for the kids | same rule as the twists | |
| Only ONE of the crew keeps a forgotten thing in the save | With a copy for everybody it would exist four times | reasoned | whoever keeps it has to be there when it is given back |
| A brother or sister may take a forgotten thing home | The number is the same, and it comes back sooner | the owner: either thing is right | |
| Kids who live with friends today bring nothing | Their number is another one tomorrow | reasoned | |
| Honest kids also say "mine" about their own thing | If only the fake did, the bubble alone would give him away | reasoned | |
| A fake takes whatever you give him. Caught, he drops it; not caught, it lies on his seat | The mistake costs a walk, not a kite | reasoned | |
| No words for whose it is, no glow on the right kid | "Told apart by looking" | the owner | the twist with the wrong bags does lift the right prompt a little |
| Two pictures for the wishes: up to a board, down from a board | Kite, ring and backpack need the same help, so one picture is learned once | **Guess** | |

**Next to `feat/bus-control-panel`.** That branch lets lunch boxes and mugs roll down the aisle after wild driving. Its names and its trigger are used here (`contract.md` says which). Two things are left for the merge. Its lunch boxes come on trip 7 and its curious kid on trip 8, exactly where the kite and the teddy begin here: one of the two has to move, because of the rule of one new thing a trip. And there every touch of the pedal at full speed sends something rolling, here only a pedal that stays down lets something fall, because careful driving never drops anything.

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

**How it looks (25 December, second version)**
- **Owner:** "This doesn't look like a control panel btw. Why is there so much wood as well". On trip 1 it was twelve blank wooden squares: covers over switches that did not work yet, on a wooden desk on a wooden dashboard.
- No covers any more. Every switch is there from trip 1, paler and without its light until it works, so one sees what will come.
- Every kind has its own shape: five rockers with a letter and rising heat, a rocker with a window, a small steering wheel that turns, a red button in warning stripes. **Our proposal.**
- The empty last row holds a gauge for the power in use (green, yellow, red) and a loudspeaker. Neither can be pressed, so nothing looks like a switch and does nothing. The four free places stay in `Sim/Dash`.
- Painted metal in the green of the instruments. The dashboard is seat green with cream doors. Wood stays on the steering wheel, the window frames and the ceiling. **Our proposal**, to be judged by the owner.
- The cloth over the vehicle lever is a checked tea towel now: plain blue, its two humps looked like somebody's knees.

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

## 25 December 2026: holding paws, and "alone works, together is fast"
The owner: "holding a paw is better" than carrying, and about helping each other: "I love this mindset. We should use this throughout." The rule itself stands at the top of `what-connects.md`. Where no source is named it is that or a measurement here; the rest is marked **Guess**.

**What existed already.** Kids and fakes have been led by the paw since 241fc3a5, also a sleepy one to its door; the bored kid that walks to the front, since the control panel. Every job that is held counted two players from the beginning (`holds` in `Trip`), the workshop, too (`Run`). All of that was used as it is.

**Paws** (`Sim/Paws`, on the screen `client/Pair` and `Sim/Beside`, switch `paws`)
- **The packed bag** was the one case without a paw: you held it for 2 s, then the kid walked back alone. Now it goes back on your paw. The 2 s are the same, and letting go costs nothing, so nobody is slower than before. With a mop or a blanket in your paws it goes alone: nobody should have to drop something for it. Against it: one press more for whoever does not want to walk along.
- **Two kids, one on each side,** only at a stop where both get off. With one paw full you can still nudge the second one. You walk as fast as with one. **Guess** that this is not too easy: there are never more than two or three sleepers.
- **A friend at the other paw:** 15 studs a second instead of 12, the crew walks 16. Within 5 studs to take it, more than 9 apart and it slips out: closer would make it fiddly, further would look like a rubber arm. **Guess**, both.
- **Courage:** +5 for both after 8 studs together, once for each kid, so that nobody walks in circles for it; both get the +10 at the door that one got before.
- **It swings** after the first 3 studs on the pavement and then every 14. From the step to a door it is only 14, so mostly once. Not in the aisle: three do not fit side by side there. **Guess**, nobody has seen it in Studio.
- **Whoever leads the kid lets go, falls or leaves: the friend leads on.** A kid that stands in the rain although somebody holds its paw would be a mistake of the game, not of the crew. The storm, the horn and the end of the run let go of every paw.
- **Fakes:** never. They pull; two at their paws would be an arrest, not a walk.
- No new word: "Take hand", "Wake", "Let off", "Let go" were there.

**Together** (`Sim/Both`). Every job that takes longer than about 2 s:

| Job | One alone | What a second one does | Two together |
|---|---|---|---|
| Tree, mud; flat tire, steam, headlamps, jammed door | 20 s | the other handle | 10 s, as before |
| Broken bus of the fakes (trip 20), each part | 5 s | the same part | 2.5 s, as before |
| Workshop: fetch a part, then bolt it on | 0.4 s, then 5 s | the same part | half, as before |
| Leak | 2.4 s | cork it, too, or hold the wheel steady | 1.2 s, as before (0.6 s with all three: the one place where three helps count. It was like that and stays) |
| Friend on the floor | 3 s (oneself 4.5 s, once a trip) | pull, too | 1.5 s, as before |
| Lamp | 3 s | reach up, too | 1.5 s, as before |
| Fuse | 3 s | the same box | 1.5 s, as before |
| Packed bag at the door | 2 s | the other paw | 1 s, as before |
| Song | 4 s | sing along | 2 s, as before |
| Crooked cake, misty mirror (from trip 21) | 1.6 s, 1.2 s | the same | half, as before |
| Kid stiff with cold | 10 s (a block of ice 20 s) | a different help: one the heating, one a blanket or cocoa | 5 s (10 s), as before |
| Cold kid | 8 s in a warm row | a different help: a blanket | at once, as before |
| Cocoa | 3 s | a different help: a steady wheel | 1.8 s, as before |
| Kid in the little house | 9 s | knock | 5 s, as before |
| **Puddle** | 2.2 s with a paw, 1 s with the mop | wipe, too | 1.1 s with two paws. **Mop and paw 0.7 s;** before, the slower one could set the pace: 1.1 s, slower than the mop alone |
| **Fire** | 2 s with the extinguisher | nothing until now, there is only one. **Now: hold the hose** | **1.05 s** |
| **Sleepy kid to its door** | 12 studs a second | nothing until now. **Now: the other paw** | **15 studs a second.** Not twice as fast: the crew itself only walks 16 |
| **Two sleepers at one stop** | two trips to the door until now, **now one trip with both** | one each | one trip, as before |

Left out on purpose:
- **Refuelling (10 s) and the drying rack (20 s)** run by themselves, nobody stands there. Under the roof of the gas station everybody gets courage back, so faster would be less.
- **Drinking a mug (2 s):** two do not drink from one mug.
- **The window motor (4 s):** it is a machine. A friend can shut windows by hand meanwhile, that already counts.
- **Shorter than 2 s alone:** a scared kid or a fight (0.6 s), a nudge (1 s), the lever (1 s), a floating kid (0.9 s). Two paws count there, too, but nobody would see it.
- **The hose:** a friend who helps does not turn white with foam, although everybody else near the machine does. A friend without the extinguisher does nothing alone; that is the "one more pair of paws" of the rule, and it keeps the search for the real extinguisher as it is.

**The bots** take the other paw, take two sleepers at once, hold the hose and lend a second pair of paws, always with the time it takes to walk and to look. Whoever only lends a paw drops it for the first job nobody does.

**Before and after.** Before = the control panel branch at 9e4178b. 60 runs each, same seeds; every share can be about 6 points off.

| crew | finished | lost to storm | lost to courage | caught a run | wrong box a trip | min a trip | coins a trip |
|---|---|---|---|---|---|---|---|
| careful x1, 1 to 5 | 93% → **95%** | 7% → **5%** | 0% | 2.20 → **2.12** | 0.01 | 6.2 | 129 |
| careful x2, 1 to 5 | 85% → **78%** | 15% → **22%** | 0% | 2.52 → **2.60** | 0.01 | 5.0 → **4.9** | 147 → **148** |
| careful x3, 1 to 5 | 82% → **88%** | 17% → **12%** | 2% → **0%** | 3.10 → **3.13** | 0.00 | 5.1 → **5.2** | 163 |
| careful x4, 1 to 5 | 93% | 7% → **5%** | 0% → **2%** | 3.48 → **3.55** | 0.00 | 5.3 | 169 → **167** |
| careless x1, 1 to 5 | 0% | 100% | 0% | 1.98 | 0.07 | 4.6 | 99 → **100** |
| careless x2, 1 to 5 | 0% | 93% → **92%** | 7% → **8%** | 2.00 → **2.02** | 0.05 → **0.06** | 3.6 | 105 → **104** |
| careless x3, 1 to 5 | 0% | 97% | 3% | 2.00 | 0.03 | 3.7 | 118 |
| careless x4, 1 to 5 | 0% | 95% → **98%** | 5% → **2%** | 2.02 → **1.98** | 0.00 | 3.6 → **3.7** | 124 → **121** |
| careful x1, 6 to 10 | 48% → **52%** | 52% → **48%** | 0% | 3.38 → **3.37** | 0.02 | 8.0 → **8.1** | 148 → **149** |
| careful x2, 6 to 10 | 75% → **63%** | 25% → **37%** | 0% | 3.75 → **3.83** | 0.04 | 6.4 → **6.2** | 177 → **174** |
| careful x3, 6 to 10 | 87% → **70%** | 13% → **30%** | 0% | 3.35 → **3.65** | 0.00 | 6.4 → **6.2** | 187 → **184** |
| careful x4, 6 to 10 | 75% → **73%** | 23% → **27%** | 2% → **0%** | 4.03 → **4.27** | 0.00 | 6.3 → **6.4** | 195 → **191** |
| random x2, 1 to 5 | 60% → **47%** | 40% → **53%** | 0% | 3.50 → **3.52** | 1.21 → **1.29** | 4.8 → **4.6** | 136 → **137** |
| careful x2 + idle | 100% | 0% | 0% | 1.77 → **1.73** | 0.01 → **0.00** | 5.2 | 164 → **163** |
| careful x2 + spoiler | 70% → **72%** | 30% → **28%** | 0% | 5.22 → **5.25** | 1.36 → **1.48** | 5.4 | 159 → **162** |
| solo trip 3 | 100% | 0% | 0% | 0.00 | 0.00 | 6.5 | 134 |
| solo trip 5 | 100% | 0% | 0% | 0.03 → **0.02** | 0.00 | 7.2 | 152 → **153** |

Bold: different from the version before.

- **With 120 other seeds,** the same ones with `paws` off and on: trips 1 to 5 two players 85 → 88 %, three 89 → 88, four 80 → 84. Trips 6 to 10 two players 50 → 49, three 76 → 75. So it does not change how hard the game is, the jumps in the table above are the seeds, and no number of the storm was touched.
- One player alone (95 %) and four (93 %) are above the 90 asked for in the table, as before (93 and 93). One alone must not get worse, so that stays.
- With `paws` off 11 of 12 runs are the same as before, trip by trip. One with four players is not: `Sim/Both` (mop and paw, the hose) has no switch.
- **One spec still stands on the edge:** `sky.spec`, "careful crews", allows no trip over 560 s (see also `decisions-trouble.md`). Trip 20 takes about 500 s on average. With 48 other seeds for each crew of 2 to 4, 11 of 113 trips 20 were longer than that before, 7 of 107 with paws. So it passes or fails by its seeds. It was not changed; of equally good numbers for how gladly a bot takes the other paw (3 to 5) one was taken with which its own seeds pass (5).

**Found and not changed**
- `Tune.SIT` stands there twice: 2 s for sitting down beside a scared kid, and further below 0.6 courage a second for whoever sits. The second one wins, so comforting a kid takes 0.6 s and not 2. Putting it right would make the job slower for one alone. The owner decides.
- `rad_tw_04` on the radio still says "carry them to their doors", and `scripts/words.py --check` says that `copy.md` and `Words.luau` differ, as it did before this.

**Weak**
- Nobody has seen any of it in Studio: how the paws meet, the swing, the left paw in first person.
- Bots rarely take the other paw, because there is nearly always something else to do. Watch whether people do.

## What is weak
- Simulated crews are not people. They never laugh, so nobody knows yet whether the pranks are funny.
- `toilet`, foam and the box have no words in `copy.md`; they are pictures only.
- With one alone at a slow PC trip 5 (boss, two stations) took more than 7 minutes in real play. Watch it.
- Trips 4 and later are full: a wave, a station, a sleeper, perhaps a flat tire. Watch whether that is lively or too much, and turn off a switch before turning a number.

## 2026-12-25: a bus one likes to stay in
Rules in `Sim/Lull`, `Sim/Hum` and `Sim/Keepsakes`, numbers in the block "cosy bus" of `Tune`. Labels: **Owner**, **Measured**, **Guess**.

- **The quiet stretch is a piece of a road that was there already, 12 to 20 s** (Owner: about 20). The dice of the trip choose the road, three times as likely one before something bigger. It gets its easy road by moving things, not by adding time: the bumps go to later roads and a tree goes back to 64 % of the way. If no road is long enough, one borrows up to 4 s from the longest, so the trip has the same seconds of road. *Against it:* bumps lie closer together elsewhere.
- **Nothing begins in it, and from the stop before it nothing new is started** (wishes, mischief, leaks, chores). Otherwise it would nearly always find something open. *Measured:* careful crews get it in 83 to 97 % of trips, careless ones in 53 to 83 %, on average 14 to 18 s. *Against it:* a careless crew, which could use the rest most, gets it less often. The owner asked that it never begins with something open.
- **What is put off comes afterwards.** The phone, the lamp of the tank and the next wish wait; they are not cancelled.
- **The storm keeps coming at its usual speed** in it. A stop of the storm would be a gift that makes the race easier, and somebody would drive slowly to have it longer.
- **Wiping a window pays nothing** (Guess). With coins it would be a job.
- **Humming: everybody content for 5 s, at least two kids, nothing open, nobody speaking for 3.5 s, no radio, song or danger.** It gives no mood, coins or courage. (Owner)
- **The first gift comes after trip 1 (half the time) or else trip 2, then 88 % of trips, one at most** (Guess for the numbers). Only a real kid whose mood is at least 0.5 gives something. It is the player's as soon as it is given, so a lost trip cannot take it.
- **With all places full, the oldest of the same kind goes.** 24 is the most the save ever holds, each a short word of at most 40 letters. What is no such word, a kid nobody knows or a place given twice is left out when loading.
- **Among friends everybody's things are seen**, because the parts of the bus work like that too: whatever anybody owns is on the bus. If two have something in the same place, whoever came on board first is seen. Each keeps their own in the save, and every player on board gets the gift. *Against it:* with four old players your own things may be hidden for that run.
- **Who gets the wave:** whoever holds the kid's hand, else whoever stands nearest the door. Nothing waits for it.
- **Found on the way and put right:** a fake that was caught stayed in the client's list of riders, with its wish (`Follow`).
- **Balance** (Measured, 60 runs of each crew, two of them again with more): careful crews finish stage 1 in 100 % before and after; that was above the goal of 75 to 90 % already, and making the game harder is not part of this. A careless pair: 74 % before, 73 % after (400 runs). One careful player in trips 6 to 10 shows 64 % before and 76 % after, but nobody loses there: the simulation stops after an hour, five such trips take 58 minutes, and each is now 10 s shorter. With 90 minutes all 80 of 80 finish, before and after.

## 2026-12-25: a clean bus, and seats with things on them
**Owner:** "One thing I worry about is if a kid can sit on a seat that has something already on it? Like the pencil box?" and "at the end of a shift we should clean up messes that were left behind [...] a messy bus in general should hurt us". The brief is `docs/briefs/clean-bus.md`. Rules in `Sim/Mess`, numbers in `Tune.MESS`, switch `Config.PART_B.mess`. Labels: **Owner**, **Brief**, **Measured**, **Guess**.

| Decision | Why | How strong | What speaks against it |
|---|---|---|---|
| **One question for every seat: `Trip.lies`.** It asks every piece through `blocks`, and `openSeats` uses it | Whatever is built next only has to answer `blocks`; a spec puts such a made-up thing on every seat | Owner, tested | |
| **A damp blanket now counts as a thing on a seat**, and a kid no longer kicks it off onto the seat it sits on. It goes to a free seat of that bench, else into the aisle beside it | It used to lie under the kid that had just kicked it off. That was the one case the owner feared which really existed | found in the code | one more place to look for blankets |
| With every seat taken, the last kid gets the blocked place, stands beside it and looks at the thing and at you in turn | The rule for big things (`Shelf.standing`) already did this. It now holds for everything | Brief | it stands while the bus drives |
| **On trips 1 and 2 there are only puddles, as before**, and Lou takes them away | The first trips stay as calm as they were | Brief | |
| Spots come only from something that happened: a candy (paper, sometimes the lollipop on the seat), a kid that sneezes, a backpack that falls, cake, tipped cocoa, a window or leak, the crew or a kid coming in from the rain, the mud | One can say whose it is | Brief | |
| "In the rain" = the storm is less than 45 s away, or the second half of the trip; under water always, over the clouds never | The same rule as the pictures of `feat/bus-drawing-time` | reasoned | the rules do not know what the sky on the screen looks like |
| **Old spots are nobody's emergency.** Only a puddle of this trip wets boots, counts as an open job and holds up the quiet stretch, as before | Else a dirty bus would fill the list of jobs, and the job director would send fewer wishes: a filthy bus would be the easier one | reasoned, tested | |
| **Marge's word about the floor is no call for the record**, and wet boots alone are never the last call | It must never end a run by itself. Before, five puddle calls could | Brief, tested | puddles are a little less dangerous than before |
| The cut is 15 % of the coins times the part of the kids who got on a filthy bus, rounded down | Whoever cleans in the middle of a trip gets something for it at once | Brief for the 15 % | it is not shown: Marge says it |
| **After a lost trip the bus is clean** | Failing is soft (`look.md`), and one more try should not begin with a mop | **Guess** | one could lose on purpose to save 20 s of mopping |
| The save keeps the bus one rode in last, for everybody who was on it. A crew that comes back finds it as soon as it begins at stage 6 or later; with trip 1 Lou has cleaned | A run itself is not saved, only who has reached what | reasoned | two friends with two dirty buses: the one who joins brings none |
| What has dried takes four times as long as a fresh puddle | With one second for each spot a crew was done before Lou had said anything | **Measured** | |
| The bus does not leave while somebody is wiping. The clock among strangers and the horn still win | Nobody should be driven off with the cloth in the paw | reasoned | |

**The drawing box, for whoever joins `feat/bus-drawing-time`:**
- `trip:boxPlace(r)` says where the box of the kid `r` lies now: the number of the seat beside it, or nil = on its lap. Ask every time it is told or shown and keep nothing: the place is never reserved, so whoever needs it sits down, and the next answer is "on the lap".
- When no kid draws and the case still lies on a seat (`sketch.case.at == "seat"`), it is a thing like any other: `function Drawing.blocks(self, taken) if self.sketch.case.at == "seat" and not inUse(self) and not sits(self, self.sketch.case.seat) then taken[self.sketch.case.seat] = "case" end end` (`sits` = some rider has that seat; then the case is on its lap).
- `Drawing.use("case")` can take it from there with the same button. In `Offers.taken` add the same seat, so that no "Sit" is shown.
- In `tests/clean.spec.luau` add the case to `KINDS`.

**Simulated crews** (Measured, `scripts/clean 40 6 4`, trips 6 to 9, 160 trips each, before and after with the same seeds):

| Crew | Coins a trip, before | after | of it lost to mess | Runs lost | Happy kids | Filthy at the start | Cleaning takes |
|---|---|---|---|---|---|---|---|
| 1 careful | 158.0 | 159.7 | 0.1 | 0 % / 0 % | 97 % / 97 % | 0 % | 17 s, 2.8 spots |
| 2 careful | 179.5 | 180.9 | 0 | 0 % / 0 % | 95 % / 96 % | 0 % | 13 s, 3.4 spots |
| 4 careful | 197.0 | 196.8 | 0.1 | 0 % / 0 % | 100 % / 100 % | 0 % | 9 s, 3.7 spots |
| 1 careless | 140.1 | 130.2 | 7.6 | 5 % / 2.5 % | 87 % / 88 % | 34 % | 40 s, 5.4 spots |
| 2 careless | 158.7 | 149.2 | 10.7 | 0 % / 0 % | 92 % / 91 % | 39 % | 21 s, 5.1 spots |
| 4 careless | 174.6 | 158.0 | 16.1 | 0 % / 0 % | 100 % / 99 % | 49 % | 11 s, 2.5 spots |

Careful crews clean every time, careless ones before about every third trip. **The brief wants about 20 s for a careful pair and 40 s for one alone; simulated ones need 13 and 17.** They know where every spot is and never look for one, so people will need longer. Measure it with people before turning `Tune.MESS.DRIED`.
## Fish kids (2026-12-25)
From trip 11 on, wherever the bus dives. Rules in `Sim/Plan`, `Sim/Trip` (`fillBowl`, `bowls`, `chat`), numbers in the fish block of `Tune`, tests in `tests/fish.spec.luau`.

- **A bowl sinks in two steps of 38 to 60 s, then the kid asks.** Half a bowl is something to see, not a job. In a storm, during a chase, with nobody inside or in somebody's arms it waits. **Guess**, nobody has played it.
- **The bowl of a fake never sinks.** That is the clue. A copy of a kid with half a bowl stands there with a full one. The server sends nothing else that differs: no extra field, no extra message (spec).
- **A full bowl takes the jug and runs over.** A quiet "no" would have told honest kids from fakes for free. Honest: the kid is pleased, and there is a puddle to mop. Fake: the water floats over its cap, as cocoa does. The puddle is the price of finding out, as the other test costs a cup.
- **The jug is always full and there are as many as somebody needs,** three of them to be seen. Blankets are scarce already; a second scarce thing would only be the same job again. The pump and the jugs are there only when fish ride.
- **Fish are never cold, hot or thirsty,** only frightened in a storm. Against it: they have fewer different wishes than the others.
- **A fish in the costume has no bowl to fill:** nobody sees it under the sheet.
- **Small talk is the same for honest fish and fakes,** from lines without a contraction, because a fake never uses one. Getting on, "Finally, my bowl's light again." and asking for water stay with the honest ones, as the lines of the other kids do today. `f_land_*` is only heard from trip 21 on: on trips 11 to 15 no fish is on board while the bus is on dry land.
- **The button at the pump says "Pump"** (`act_pump`, in copy.md for exactly this), over a bowl "Fill". No new words.
- **Filling a bowl counts as comfort** for the kids' drawing, not as cocoa.
- **The families live in the houses of their streets** (bakery, boat house, tower), not in the one with hare ears. The small brother or sister at the door keeps its bowl: the cap sits on the glass.
- **Clear water in front of the face, the colour behind the head.** Before, orange cheeks came out green.
- **Not built: Rory's story.** None of the four stories has any code yet, so there is no way "the other stories work" to follow.

Simulated, 20 runs of five trips, careful crews: trips 1 to 10 are the same to the last digit. Trips 11 to 15, before and after: two, three and four players finish 20 of 20 both times, 6.9, 6.9 and 6.8 minutes a trip both times. One alone needs 14.2 instead of 13.6 minutes a trip; no solo run gets through five trips within the simulated hour, before or after. Bots fill 82 to 96 % of the bowls that ask. From trip 21 on, solo runs that get through five trips within the hour go from 7 to 3 of 20.

## A wrong grab leaves no slime (2026-12-25)
The owner grabbed a real kid, had slime on both paws and asked why. It said the opposite of what is true: slime belongs to fakes. Now the kid complains and sulks, you hold up clean paws and can do nothing for 3 s instead of 8. The lead, the courage and the mood it costs are as before, so grabbing everybody still does not pay.

## After the owner's second go (2026-12-25)
- **Tab opens the menu, P still does.** The owner never found P, and it lies far from the hand that walks. Roblox's own list of players, which used Tab, is switched off in this game.
- **A curtain can be drawn with a scared kid beside it.** The kid's prompt always won. Looking straight at the window (14 degrees) now means the window.
- **The storm has soft paws, not bony hands.** It is a sleepy bear of cloud; the hands were older than that story.
- **The door you see and the door you bump into are one.** After a trip that ended with a shut door the next one began with an open door that nobody could walk through.
- **Windows and curtains are in reach from the aisle beside them, not from two rows away** (7.6 studs instead of 9; the rules allow 9 instead of 10).
- **A proper dock.** The owner: "I went outside and walked around for a bit and it just felt weird. Also make it a proper dock". Three faults: the road's meadow covered the water; an invisible wall stood a few steps out on the boards; the boards lay on the ground. Now the road leaves its ground out there (`bank` and `hole` in Road), the water lies 1.45 studs below the boards, the walkway is 8 wide and 38 long with a square at the end, posts and rope, two lamps, a ladder and the boat. One walks on the boards to the very end and nowhere else. The kids get off over the side beside their mother. Drawn from the game's code: `pictures/kyuti/dock-door.jpg`, `dock-lake.jpg`.
- **Tab also closes the pages behind the menu.** It opened Controls and then did nothing.
- **The Kyutis introduce themselves on trip 1.** Their mother calls "Nika! Lana! Soup's ready." and then tells the crew "The last driver never waited at the door." That is the first hint at the night a year ago. The owner had stood at that dock and asked where the family was.
- **The pictures over the kids say what they mean the first three times each.** The owner asked what the red phone and the cloud were.

**The gate waits for the town** (25 December 2026). In a test with little computing power the bus drove to the first stop through empty mist: the town needed 26 s, and nothing held the bus back. Now each computer says when its town is built (`town`), and the gate of the hall stays shut until everybody on board has one, at most `TOWN_WAIT` = 90 s (first 25; a computer at full load needed more than 60, and drove through nothing). Against it: whoever is very quick sits at the wheel for some seconds behind shut doors. Better than an empty world as the first picture. Since the same evening it holds for every trip: the computer says so again as soon as another world comes next (river, sky), because pictures of trip 11 showed the bus in an empty cream-coloured nothing. Since 25 December, 16:30, it also waits for the parts of the bus that the trip needs (`Bus.whole`): the balloon, the floats, the seals of the submarine. The film of trip 16 showed the bus high above the clouds with no balloon: on a busy computer it was still being sewn.
