# The Way You Came: report

Second design, five nights and endless ones after that, one to four players. Written 2026-12-23.

New since then: **One more**. When somebody is out, the night can go on. The rules, the saving and the choice work. On screen the choice is a plain placeholder, and the result does not show the number of people yet. NOTES.md says what is missing.

## 1. Open it

- Place: `games/the-way-you-came/build/the-way-you-came.rbxl` (in the shared play folder: `play/the-way-you-came.rbxl`). Double-click it, wait for Studio, press Play (F5). Wear headphones.
- Phone: Test > Device, then Play.
- Friends: Test > Clients and Servers, 2 to 4 players. Everybody is in the same house.

## 2. One-minute test

1. **0 s.** The house at night. Press Play.
2. **2 s.** You stand on the porch in front of the open door. Walk in and follow the mint yarn.
3. **15 s after the doorstep.** Knock, the door opens, your first doll comes in. The bead at the top is full.
4. **20 s.** Nell sits under the lamp. Walk into her. Her mittens are round your neck.
5. **On the way back.** Your own white footprints turn red just before the doll comes. Step aside. "Close!"
6. **At the front door.** It is shut, the number on it counts down. Wait beside your footprints, let the doll in, then slip out. It stays open for about four seconds.
7. **Outside.** You wear Nell's scarf and she runs to the fire. The night stands still. "One more" sends you back in for somebody else, with more dolls; "Stop" puts your buttons into the jar and shows the whole run from above.

To be caught on purpose: stand still on your own footprints.

## 3. What brings you back, and how to see it

F2 or the small T opens the tester list (Studio only).

| What | How to see it |
|---|---|
| A new thing every night: line of dolls, trap, lever and gate, darkness, yourself | Night 1 to Night 5 |
| One more person in the same night: more dolls, more buttons, everything to lose | "Out, choose"; or "Trip 3" |
| The most people in one night, saved | Get two people out in a night, then a third |
| Something to wear from everybody you save, also on your dolls | "Out, choose"; or All gifts |
| A new paint for your dolls at 60, 160, 320 and 560 buttons | 60 buttons, then leave to the title |
| Three stars a night, older nights can be played again | Nights 1 to 4 won, then the arrows on the title |
| Endless nights after the fifth | Night 6, 7, 8 |
| Friends in the same house | Test > Clients and Servers |
| Your save | Leave and come back; Forget everything |

There are no daily timers, no shop and no trading. The design leaves them out on purpose.

## 4. What was measured

In a hidden Studio window on this PC, 2026-12-23, with real key presses, except the two players, who are walked by a script. The commands are in NOTES.md.

| What | Result |
|---|---|
| Night 1, from the doorstep to outside | 47 s, first try, 18 buttons, three stars, Nell's scarf, one crash |
| Night 2 | 62 s, first try, 21 buttons, two stars, Otis's hat, one doll broken by the trap |
| Night 3, with lever and gate | 62 s, first try, 21 buttons, two stars, June's lantern, one crash |
| Night 4, dark | 92 s, first try, 35 buttons, one star, Pip's wings, one doll broken by a trap |
| Night 5 | 122 s, first try, 37 buttons, one star, wooden hands, two dolls broken by traps and two by a crash |
| Falls and script errors in all five | 0 and 0 |
| Caught, back on the porch | 2.2 s |
| Front door | Opened 1 s before the doll's step. Whoever stepped aside got out 2.6 s after the step, whoever ran at the door was caught |
| Simulation, nights 1 to 25, 120 runs each | A careful player is never caught. One who never looks is caught in 52 to 100% of the runs from night 2 on |
| Shut door | It holds, and rattles when you walk against it |
| Escape and the Roblox menu | The night stands still when you are alone |
| Reset, leave, play again, result screen with keys mashed | You are always back on the porch, able to walk |
| Phone screen (iPhone 14 size) | Nights 1 to 3 won, no overlapping words |
| Two players | one joined in the middle of night 1, was caught and came back after 15 s, both won together and both were in night 2. No errors from our scripts (logs only, no pictures) |

**One more**, same day, played with real keys by the scripted player:

| What | Result |
|---|---|
| Night 1, two trips, then "Stop" | Nell and Sam out in 92 s of night time, 33 buttons into the jar (18 after Nell, +10 for Sam, +5 for a crash) |
| Night 2, two trips, then "Stop" | Otis and Ada out with 49 buttons, in one of two tries. In the other the scripted player was caught with Ada on its back |
| Night 2, caught on the second trip | Otis stays saved, 39, 18 and 28 buttons gone, the result came 2.2 s after the touch |
| Phone screen (iPhone 14 size) | Night 1, two trips. No overlapping words on the choice, every patch big enough |
| Two players | Both on the porch when one of them was out, also the one who was caught at that moment. Two times "One more" started the second trip. When one said nothing, the night stopped after 10 s, both got the buttons, and both were in night 2 after "Next" (logs only) |
| Character reset while the question is open | New body on the porch, held until the answer, then it can walk in |
| From "One more" to walking | 0.2 s |
| Simulation, nights 1 to 12, 60 runs each | A careful player gets the second person out in 91 to 100% and the third in 86 to 100% of the runs. One who never looks fails the second in at least 76%, or never gets that far. The table is in docs/decisions.md |
| Cracks | 707 of 708 crashes were announced, 5.6 s before on average |

The checks (`scripts/check.sh`): format, lint, types, build and 87 tests pass in 30 s.

## 5. Not tested

- Nobody has listened to the sounds. The log only shows that they start.
- The mouse lock. The hidden window cannot lock a mouse. The code sets it on every frame while you walk.
- A real phone (only its screen size, played with keys, so nobody has tried the thumb stick and the round button), a gamepad, three or four players, saving on Roblox's own servers.
- What two players see. That test only has logs, its pictures were empty.
- Any night by a person. The scripted player knows the way and always sees the dolls.
- "One more" on a real phone or with a gamepad, and with three or four players. Whether people want to go back in at all: only people can say.

## 6. Known faults, worst first

1. When you stand aside in a doorway or a narrow piece, walls fill a large part of the view, just when the doll passes (the lab counts 47 to 52% of the time).
2. Most crashes happen where you can't see them. You hear them, the pieces glow through the walls and the beads burst, but the big one in front of you is rare.
3. A newcomer who stands on their own footprints right in front of the front door is caught at the very end of night 1. The red prints, the knock and the red lantern warn them. Whether that is fair or annoying is for a person to say.
4. With friends, a caught player waits 15 s and only sees the house from above.
5. Two hitches of 110 to 150 ms in a run, mostly while a house is built.
6. Each run has one gap of about 8 s in which no new sound starts.
7. Roblox logs "Wrap-deformer fetching meshes resulted in error" when a doll appears. In the pictures its hair and clothes are there, but layered clothes from the shop were not tried.
