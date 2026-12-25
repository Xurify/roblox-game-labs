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
