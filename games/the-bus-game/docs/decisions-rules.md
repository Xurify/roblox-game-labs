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

## Numbers, simulated crews
Goal: a careful crew finishes trips 1 to 5 in 70 to 80 of 100 runs and trips 6 to 10 in 30 to 40, within 10 for every size of crew.

| crew | careful, trips 1 to 5 | careful, trips 6 to 10 | careless, trips 1 to 5 |
|---|---|---|---|
| 1 | 81 | 39 | 1 |
| 2 | 74 | 33 | 0 |
| 3 | 73 | 26 | 0 |
| 4 | 73 | 34 | 0 |

100 runs each, so every number can be 5 off. Three players are a little below the goal later on. With one who does nothing a careful pair still gets 70, with one who does harm 24. A trip takes 5.3 to 7.2 minutes, the first one 2.6 to 3.2. Again: `python scripts/fair.py 100`; one crew alone: `lune run scripts/pace 80 1 6 nothing 0.48`.

The kid in the costume, 156 takes: a careful pair gets back 81 %, a careless one 50 %.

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
