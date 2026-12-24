# Set the Alarm: report

![The bedroom](docs/pictures/1-bedroom.jpg)
![In the dream](docs/pictures/3-dream.jpg)
![Falling asleep](docs/pictures/2-way-down.jpg)
![The alarm](docs/pictures/6-way-up.jpg)

More pictures from real plays in `docs/pictures`; `row-…` are twelve moments in order.

The whole round works. The world has its second look: everything in it is bedding. The interface is still the plain one; the new one is made in the worktree `five-more-minutes-ui`. Written 2026-12-23, the look added the same evening.
First version. The whole round works. Interface and transitions are finished; the world is still in plain shapes on this branch and is built next door. Written 2026-12-23.

You set the alarm, fall asleep, and whatever you hold when it rings comes home with you.

## 1. Open it
- Place: `E:\t3-worktrees\roblox-game-labs\five-more-minutes-ui\games\five-more-minutes\build\five-more-minutes.rbxl`. Double-click it, wait for Studio, press Play (F5).
- Phone: Test > Device, then Play.
- Friends: Test > Clients and Servers, 2 to 4 players. Everybody sleeps in the same room.

## 2. One-minute test
1. **0 s.** Your eyes open. The title is sewn on your blanket. Press any key.
2. **Press E** (or the yellow button). The blanket goes over your head, the sheet comes closer until its threads are ropes, you sink through onto the land. No cut. Any key makes it quicker.
3. **Straight ahead lies a sheep.** Walk there with W, press E. You carry it over your head.
4. **Somebody tall and soft comes slowly.** She goes to where she last heard you. Hold Shift to be quiet, or lie still under a blanket with a warm lining.
5. **At 0:10** the alarm rings from the sky, the colours go, the ground shakes, and all of them come.
6. **At 0:00** the whole land is pulled up into your hands. Feathers, up through the sheet, the blanket is thrown back, you sit there with the sheep. A second later it jumps out of your arms and lives in your room. Its name is sewn on the blanket.
7. **Turn the clock** with A and D, the wheel, or by pulling the hand with the mouse. 1:00 goes one layer deeper, where bigger things lie.

To lose on purpose: run about with a 1:30 alarm. To bring one of them home: be in her arms at 0:00, or let her carry your thing at 0:00.

## 3. What brings you back, and how to see it
F2 or the small T opens a list to jump about with (Studio only).

| What | How to see it |
|---|---|
| The outlines sewn on the wall light up as far as your alarm reaches; three rare things show their odds | Turn the clock |
| Everything you bring home does something | All things |
| Your longest alarm, and the next mark | Best 1:30 |
| Woken too early: how many seconds were missing | Tuck me in |
| One of them under your bed: hums at night, one more in each dream, everything counts twice, until a night light comes home | One under the bed |
| Your save | Leave and come back; Forget everything |

## 4. The plays in the hidden test window
A robot with real keys and the real mouse plays 0:30, 1:00 and 1:30 one after the other (`scripts/lab/five-more-minutes.luau`). It walks loudly and is not clever. I looked at the pictures of every play and changed at most three things after each.

| Play | What happened | What was wrong | What I changed |
|---|---|---|---|
| 1 | 0:30 with the sheep, then caught twice | The robot could not turn: arrow keys arrive as number keys there. Things were hidden behind your own back. The button was off the screen | Both kinds of keys, things over the head, a fixed place for the button |
| 2 | Sheep, teapot and one of them under the bed, caught at 0:47 of 1:30 | 23 s in which nothing happened while you hold something. The camera went into pillows. The moment in its arms could not be seen | The early thing under a pillar of light, camera from the front in its arms |
| 3 | Sheep, "0:02 too early", "0:19 too early" | On the way up two seconds of black. She stood between you and the camera, all blue. The blankets to hide under looked like boulders | You look down at the shrinking land, whoever is in the way gets thin, blankets are open and warm inside |
| 4 | Sheep, "0:47 too early", moon in the hands and "0:19 too early" | A second one stood in front of the camera while the first held you. The room with all things was much too bright. The row of things did not fit on a phone | Figures in front get thin there too, one lamp stays the light of the room, the rainbow stands behind the bed, the row fits |
| 5 | At 1:00 a sheep, swapped for a small sea, hid under a blanket, and eight seconds before the end swapped again for the moon with two of them behind it: home with the moon | The very first E got lost; later traced to the test window, which was not ready yet, not to the game. Hidden, you stood half beside the blanket and what you carried stuck out. She still blocked the view from close by | E counts as soon as the server knows you, you creep in by yourself and hold your thing against you, wider thinning |
| 6 | Sheep, "0:37 too early", then a button swapped for the teapot that came up early, "1:03 too early" | Nothing new. The view was blocked 7 % of the time, 20 % in play 3 | |
| 7 (new look) | 0:30: sheep, swapped in the last seconds for a cloud, home with it, and one of them came too. 1:00: a small sea came home. 1:30: caught after 17 s | The bed shirt came through the blanket and hid your feet, so you seemed to glide. The lamp clicked again and again while you woke | Shorter shirt, red slippers on your feet, one click |
| 8 and 9 (new look) | Home from 0:30 with a sheep, then with a teapot; caught at 1:00 and 1:30 both times | At every step the bare leg swung out over the slipper. A dark line on the horizon | Red stockings. The last sheets rise a little and hide the line |
| 7, with the new interface | Cloud, "0:15 too early", "0:37 too early", one layer deeper on the way | The mitten that points to her stayed on the screen for ever | It draws back; nothing waits inside a frame any more |

**The three questions, answered as well as somebody can who only sees pictures and a log:**
- *Do I know within 10 seconds what to do?* I think so. One clock, one yellow button, and the first thing lies straight ahead: the robot holds the sheep 1.8 s after landing. In the dream only the word on a thing and "Shift Quiet" are written.
- *Is there a dead stretch?* The longest gap between two things that ask something of you was 23 s in play 2 and is 17 s now (a chase runs through it). In between you hold something and listen for the hum.
- *Do I want to go again, and why?* Three reasons are on the screen when you wake: how many seconds were missing, the next mark 0:15 further, and dark shapes that light up when you turn the clock. The bet works in numbers: 0:30 is safe, 3:00 is a gamble. Whether it is fun is not proven. No human has played it.

## 5. Measured
| What | Wanted | Result |
|---|---|---|
| Careful simulated player comes home from 0:30 / 1:30 / 3:00 | 95 % / 75 to 85 % / 35 to 50 % | 97 % / 80 % / 46 % (300 dreams each) |
| One who only runs about, 1:30 | fails at least 60 % | fails 100 % |
| One who only stands still, 1:30 | | fails 100 % |
| First thing at home after the very first start | 90 s | 46 s in the test window, with E pressed after 3 s |
| Very first dream: careful / only runs about | | 98 % and more / 80 % and more, a test fails otherwise |
| Two players in one window test, walked by a script | | Again with the new look: one dream, the door carried together, caught, pulled out, back into the same dream, the door came home with one of them, no script errors. First time: one room, one alarm, a door carried together, one tucked in and pulled out 1.0 s later, both home, the door for the one who still held it. Second night: left alone in her arms, home after 10 s, lay down again and fell back into the same dream |
| Hiding, with a teapot in the hands | | she came as near as 8 studs and went on; the blanket was flat after 10 s |
| Phone (iPhone 14, simulated) | buttons at least 56 px | the yellow one at home 240x64, Take 92x92, Quiet 76x76; clock, bed, take and drop work with a tap |
| Frames, new look (the test window stops at 60) | 240 on the owner's PC | Middling frame 16.9 ms, so 60 a second, with six other test windows running (110 s of play, 5,673 frames). Our scripts 4.0 ms, the graphics card 2.5 ms. One frame in twenty took 52 ms or longer. The three longest took 0.3 to 0.6 s, with our scripts at 5 ms or less in them; our own longest was 92 ms, once, near the start of a dream. With pictures being taken and more windows open it was 12 to 16 a second. **240 is not measured.** At 240 a frame has 4.2 ms, and our scripts alone use nearly all of it in these numbers |
| What is drawn in the dream | | 45 draw calls and 133,000 triangles, shadows 124 calls and 626,000 triangles (769,000 before small things stopped throwing shadows far away). The plain version had 10 calls and 25,000 triangles. Measure again on a quiet PC: `python lab/perf.py five-more-minutes --routes games/five-more-minutes/scripts/lab` |
| Phone (iPhone 14, simulated) | buttons at least 56 px | the yellow one at home 238x75, Take 92x92, Quiet 78x78; clock, bed, take and drop work with a tap |
| Frames, play 4 (the test window stops at 60) | 240 on the owner's PC | 58 a second, one stall of 155 ms in three rounds; six more while the list put all things into the room at once. In the other plays the PC was full of other tests: 14 to 15 a second. **240 is not measured** |
| What is drawn in the dream | | 10 draw calls and 25,000 triangles, shadows 120,000 more. Our scripts take 4.1 ms in a middling frame at 15 frames a second beside another test. The ground moves a fixed number of rows a second, so a frame at 240 carries a sixteenth of that work. Measure again on a quiet PC: `python lab/perf.py five-more-minutes --routes games/five-more-minutes/scripts/lab` |
| `bash scripts/check.sh` | passes | CHECK PASSED, 29 tests, 7 to 10 s (the house target is 5: the simulated players need the rest) |

## 6. Does the idea carry?
As far as a robot, numbers and pictures can say: yes. The bet is clear, it works in both directions, and the picture of a bed in a land made of the same bed explains the game without a word. What had to change on the way: a second offer half way through every layer, because holding a sock and waiting was dull; figures that forget you, because hiding did nothing before; a wake-up that shows how close you were.

What I am not sure about:
- **Waiting between two tries.** From her arms to walking again took 11.5 s, now 9.8 s (measured): 2.6 in her arms, 2.8 up, 4.2 down. Beautiful the first ten times, maybe long the thirtieth.
- **Turning the clock down.** Nothing stops you from playing 0:30 for ever. It is safe and brings socks. Only the dark shapes and the next mark pull you deeper.
- **After 3:00.** The mark ends there. Then only the row of things is left.

## 7. Not tested
- By a person: fun, fear, mouse feel, how loud or harsh the sounds are. Nobody has listened to a sound.
- Gamepad: built, never pressed.
- The new look with friends: the script played it with two, but windows of a two-player test cannot be photographed. Nobody has seen two night shirts in one room.
- Four players: the rules are tested with simulated ones, windows only with two.
- Saving on Roblox: an unpublished place has no store, it falls back to memory. "Leave and come back" in the tester list goes through the same save code.
- Sounds that never came up in the plays with one player: a blanket going flat, a friend pulled out, the train.
- The night shirt on other people's avatars: tried only on the one of the test window. Shoes, hats and layered clothes of others may look different.
