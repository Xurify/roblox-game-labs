# Thimble Town: report

First version of the rules: one whole evening, 1 to 4 players. Since then the world has been sculpted; the interface and the transitions are still plain. Written 2026-12-23.

You are shrinking. Grab something while you are big and carry it to the tiny town behind the wall.

## 1. Open it
- Place: `games/smaller/build/smaller.rbxl`. Double-click it, wait for Studio, press Play (F5).
- Phone: Test > Device, then Play.
- Friends: Test > Clients and Servers, 2 to 4 players.

## 2. Two-minute test
1. **0 s.** The town. Press Play.
2. **1 s.** You stand in front of a shelf, four things shine. Walk up, press E. From now on you shrink, the size stands on top.
3. **10 s.** Pull the red lever by the tree (hold E). A line of lights runs to the little door: your way is open.
4. **15 s.** Drink the cup on the chest (a line tells you). You shrink quickly, the room becomes huge.
5. **40 s.** Step onto the wagon when the train stops at the tree. It takes you past the rug and through the wall into the hall.
6. **70 s.** Get off, run to the little door. If the cat comes: a red circle shows where it lands. Stop or turn when the circle stands still.
7. **90 s.** The town comes running, your thing gets its place, something new is on the shelf, press Again.

In the next evening the wagon is not there. You need another way: drawers and ruler (high up), or the biscuit (inside the wall).

## 3. What brings you back, and how to see it
F2 or the small T opens the tester panel (only in Studio).

| What | How to see it |
|---|---|
| The town grows by what you carried, for good | Town 0, Town 4, Town 12 |
| Something new on the shelf after the 1st to the 5th thing | Bring one home |
| The way that brought you home is closed next evening | Again: "No wagon tonight." |
| One preparation of your choice stays for next time | The buttons on the end card, or 1 to 5. Only shown when something is worth keeping |
| Your save | Leave, come back; Delete save |
| Friends: one of you stays big and can lift the others | Clients and Servers, press Play in one window, then in the other |

There is no shop, no daily timer and no trading, as asked.

## 4. What was measured
In a hidden Studio on this PC with real key presses (the two players are walked by a script), and with simulated players. The commands are in NOTES.md.

| What | Result |
|---|---|
| Three evenings in a row, as a new player | home every time: train 116 s without the cup, high way 84 s with one theft, inside the wall 57 s. Lamp, snow globe and teacup stand in the town |
| First thing in the hand | after 1 s with keys, after 5.6 s at the latest with simulated players (7.1 s for slow ones) |
| Who prepares a way arrives with the thing | biscuit 86 %, drawers and ruler 89 %, train 93 % (wanted: 75 to 90 %) |
| Who prepares nothing | 18 % (wanted: at most 35 %) |
| A slow newcomer in the first evening who pulls the lever | 100 % |
| 200 evenings of random keys, every second one with the heavy clock | nobody stuck |
| Does the picture shake | walking straight at five sizes the speed of the camera changes by 0 to 1 % from frame to frame, 4 % at worst |
| Camera, 17 560 views tested on every free spot | at thumb size never squeezed, no wall in between in the little door (6 of 33 places before today). While you are big, 4 to 8 % of the views are tight, with your back right against a wall |
| Two players on one server | both see each other, one lifts the other and puts them down, no errors |
| Phone (iPhone XR) | a whole evening in 50 s, no text too small, nothing overlaps |
| Script errors in all runs | 0 |

`bash scripts/check.sh` passes: format, lint, types, build, 36 tests of the rules and 108 simulated evenings.

**Found and mended today, all seen in the lab first:** a friend who pressed Play a moment later was invisible for the whole evening; the line about the cup never appeared; after a hitch on the train the server pulled you back up to five times; in the little door the camera stayed outside in front of the wall; the townspeople never came running.

## 5. Do I want to press Again?
Judged from pictures and logs, no person has played it: I think yes, for three reasons. Each thing stands in the town afterwards and the next one is already shown. The way of last time is closed, so the second evening is a different game. And an evening is short enough to do one more. The town was three toy houses on an empty yard then. Now it is a hill of books full of lit houses that you see at once when you come through the door.

## 6. Known gaps
1. **Shorter than planned.** Somebody who knows the game needs 45 to 110 s for an evening, a slow newcomer 2 to 4 minutes (simulated). The plan said 5 to 6. More waiting would not make it better; more rooms or a second thing to fetch would.
2. **Nobody has played it with a mouse, a gamepad or a real finger, and nobody has listened to the sounds.** The lab cannot do either.
3. **The wait.** Who has opened a way and does not drink the cup waits up to 65 s to become small. A line now says so in the first three evenings; before today it never appeared.
4. The heavy clock gets home in only 48 % of the evenings on two of the three ways. Meant as the hard one; perhaps too hard.
5. Up to three friends can wait up to two minutes at the end card for somebody who came in late.
