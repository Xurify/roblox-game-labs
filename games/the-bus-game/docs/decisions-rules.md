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
