# The Way You Came: report

Second design, five nights and endless ones after that, one to four players. Written 2026-12-23.

New since then: **One more**. When somebody is out, you stand on the porch in front of the dark house and choose: back in for the next one, or stop and keep the buttons. The number of the night is how many people you got out. The floor cracks open 6 seconds before two of your dolls break each other.

New since then, too: **the house fills up.** Where two dolls broke, the hole stays open and breaks nobody again that night. The others edge past it, back to the wall, and do not take their faces off each other. So there is about 1 to 2 dolls in the house on the first trip, 3 to 5 on the second, 4 to 6 on the third.

## 1. Open it

- Place: `games/the-way-you-came/build/the-way-you-came.rbxl` (in the shared play folder: `play/the-way-you-came.rbxl`). Double-click it, wait for Studio, press Play (F5). Wear headphones.
- Phone: Test > Device, then Play.
- Friends: Test > Clients and Servers, 2 to 4 players. Everybody is in the same house.

## 2. One-minute test

1. **0 s.** The house at night. Press Play.
2. **2 s.** You stand on the porch in front of the open door. Walk in and follow the mint yarn.
3. **15 s after the doorstep.** Knock, the door opens, your first doll comes in. The bead at the top is full.
4. **20 s.** Leah sits under the lamp. Walk into her. Her mittens are round your neck.
5. **On the way back.** Your own white footprints turn red just before the doll comes. Step aside. "Close!"
6. **At the front door.** It is shut, the number on it counts down. Wait beside your footprints, let the doll in, then slip out. It stays open for about four seconds.
7. **Outside.** Leah jumps off your back, waves and runs to the fire. The house goes dark, a ball of yarn in another colour rolls in and waits, and you hear your dolls in there. "One more" sends you back in for Owen, with more dolls. "Stop" pours your buttons into the jar, shows you in Leah's scarf, and then the whole night from above with the people you got out.
8. **On the second trip.** Red light from a crack in the floor: stay away and watch, two of your dolls break each other there. After that the hole stays, your red footprints lead round it, and so do the dolls. Get caught now and the jar on the result falls over: tonight's buttons are gone, Leah stays saved.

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
| Night 1, from the doorstep to outside | 47 s, first try, 18 buttons, three stars, Leah's scarf, one crash |
| Night 2 | 62 s, first try, 21 buttons, two stars, Noah's hat, one doll broken by the trap |
| Night 3, with lever and gate | 62 s, first try, 21 buttons, two stars, Maya's lantern, one crash |
| Night 4, dark | 92 s, first try, 35 buttons, one star, Liam's wings, one doll broken by a trap |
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
| Night 1, two people | Leah and Owen out in 92 to 107 s of night time with 33 to 36 buttons, four times in four runs |
| Night 2, three people | Noah, Ada and Ethan out in 182 s with 97 buttons, in one of two runs. The result says "3 out", "Best 3" and shows an empty place with a 4. In the other run a doll got the scripted player on the third trip: 54 buttons gone, Noah and Ada stay saved |
| Night 3, two people | Maya and Lucas out in 122 s, 49 buttons, first try |
| Night 2, caught on the second trip | Noah stays saved, 26 buttons gone. The result came 2.4 s after the touch (3.7 s in the run above), the jar falls over and the number runs from 26 to 0 |
| Phone screen (iPhone 14 size) | Night 1 with two people, 33 buttons. No words overlap, "One more" is 224 x 74 px and "Stop" 132 x 58 |
| Two players | Both see the choice with both heads on it. Both said yes: second trip. Then one said nothing: the night stopped after 10 s, both got the 46 buttons and both were in night 2 after "Next" (logs only) |
| Character reset while the question is open | New body on the porch, held until the answer, then it can walk in |
| From stepping out to the question | 1.2 s in all ten cases, the clock runs 7.5 s on in that time |
| Script errors in these runs | 0 |
| Simulation, nights 1 to 12, 60 runs each | A careful player gets the second person out in 95 to 100% and the third in 71 to 95% of the runs (98% on night 1). One who never looks fails the second in at least 71%, or never gets that far. The tables are in docs/decisions.md |
| Cracks in the simulation | 2447 of 2451 crashes were announced, 5.6 s before on average |
| Cracks in the played nights | Night 1 and 2 (five trips): all seven crashes had a crack first, 6 s before when nobody stepped out in between, and burst less than a fifth of a stud away from it. An eighth crack was still open when the player said "Stop". Three of the eight opened within 30 studs of the player |
| A fault this found | On night 3 three crashes came without a crack: two dolls saw each other round a corner for less than a twentieth of a second. The forecast looks closer now (before: 18 of 3588 missed, now 3) and has a test |
| How far you see a crack | In pictures from 11, 24 and 41 studs away: boards up to about 25, from 41 the light on the ceiling, the glow over the doll's head and the sparks |

**A second tester tried to break it**, same day, hidden Studio, real keys and two scripted clients:

| What | Result |
|---|---|
| Standing about for 16 s before the lever (nights 3, 5, 7, 9, 11) | Before: no doll ever got to the lever and the gate stayed shut for good. Now it lifts after 17 s for whoever stands at it. Has a test |
| Everybody on nights 1 to 12, ten trips each, and every trap, treasure and button | All can be reached by a body 2.1 studs wide (own search, not the game's), never the room just used |
| Keys mashed while you turn round and while you are asked | One answer counts, the first one a third of a second after the patches appear. E, Enter and Space say "One more" |
| P, Tab and Escape while asked | The question stays, you stay on the porch, E works afterwards |
| Pause between "One more" and the doorstep, also on the doorstep | The night stands still, you are held |
| Leaving while asked, and from inside on trip 2 | Buttons kept, buttons lost. People and best kept every time |
| Night 1 with three people, then night 2 with three | Both first try, 79 and 71 buttons, 152 and 182 s. Eight crashes of two dolls, each after a crack; a ninth crack was still open at "Stop" |
| One friend says "One more", the other "Stop" | The night stops for both, both get the buttons |
| A friend joins while the night is paused, or while somebody is asked alone | Before: stood still without end. Now the night goes on, or both see 10 s |
| 160 nights of random walks, joins, leaves, pauses and choices in the rules | No error, no dead end, 326 crashes, all with a crack |
| Script errors and falls in these runs | 0 and 0 |

**The house fills up**, 2026-12-23, evening:

| What | Result |
|---|---|
| Dolls in the house, careful player, 60 runs a night | Trip 1: 1.0 to 2.3. Trip 2: 2.9 to 4.8 (before: 1.4 to 3.6). Trip 3: 4.1 to 5.8 on nights 2 to 12 (before: 1.4 to 2.9), 2.8 on night 1 |
| Quiet stretches of more than 20 s | None on any trip of ten of the eleven nights. Night 12, second trip: in 40% of the runs. Before: up to 100% on nights 10, 11 and 12 |
| Buttons for three people out in a night | 100 on average, before 85. With those who get caught it is 88 and 84 |
| Eight people out in one night, careful player | Night 4 20%, night 8 20%, night 12 60%. Before: 30%, 90%, 100% |
| Dolls that break at an old hole all the same | 0 to 0.2 a night: two that walk the same way in the same second. Never two that meet face to face (has a test) |
| Night 1 and night 2 with three people each, real keys | Both first try, 72 and 100 buttons, 181 and 182 s. No fall, no script error |
| Night 6 with three people, twice | First: Ada, Eli and Ethan out in 227 s with 120 buttons. Second: caught on trip 3, 96 buttons gone |
| How often you see it yourself | In these two runs of night 6 the player saw a doll at a hole four times, each time a single one, from 8 to 28 studs away |
| Dolls that pass each other, in pictures | Nights 1, 2 and 6, four times each, frame by frame: `docs/pictures/14-past.jpg`, `15-doorway.jpg` |
| Nights 13 to 25, 40 runs each, only simulated | Second person out in 87 to 100% of the runs, third in 67 to 100%. Dolls on trip 2 3.6 to 6.1, on trip 3 5.3 to 7.4. 86 to 140 buttons. Night 21 is too easy on trip 3 (100%). Night 17: in 0.7 of the nights a pair breaks at an old hole all the same |
| Two real clients in one house, 170 s | Both got the same crashes, cracks, votes and buttons (46), "One more" and "Stop" worked, night 2 started for both. No script error. No pictures of it. Players never walked past an old hole together |
| `scripts/check.sh` | Passed, 121 tests. Five runs on a busy PC: 18, 19, 20, 21 and 30 s. Before: 30 to 40 s with 93 tests. The aim was about 15 s, not reached there |

## 5. Not tested

- Nobody has listened to the sounds. The log only shows that they start.
- The mouse lock. The hidden window cannot lock a mouse. The code sets it on every frame while you walk.
- A real phone (only its screen size, played with keys, so nobody has tried the thumb stick and the round button), a gamepad, three or four players, saving on Roblox's own servers.
- What two players see. That test only has logs, its pictures were empty.
- Any night by a person. The scripted player knows the way and always sees the dolls.
- "One more" on a real phone or with a gamepad, and with three or four players. Whether people want to go back in at all: only people can say.
- Whether people understand the hole without a word. The pictures say yes, but the pictures were chosen by whoever built it.
- The new sounds (the floor creaking open, the floor closing) were put together from recordings that were already in the game. Nobody has heard them. Roblox's own meter shows them quieter than a doll's step (150 and 124 against 238).

## 6. Known faults, worst first

0. The moment when two dolls pass each other at a hole is the best one of the new rule, and you rarely stand where you can see it.
0. Night 12 has a quiet stretch of more than 20 s on the second trip in 40% of the simulated runs, and night 1 does not get fuller on the third trip.
1. When you stand aside in a doorway or a narrow piece, walls fill a large part of the view, just when the doll passes (the lab counts 37 to 54% of the time).
2. Most crashes still happen where you can't see them. The crack is there 6 seconds before and lights up walls and ceiling, but only in the same room or hall. The scripted player had the first one 78 studs away with walls in between.
3. A newcomer who stands on their own footprints right in front of the front door is caught at the very end of night 1. The red prints, the knock and the red lantern warn them. Whether that is fair or annoying is for a person to say.
4. With friends, a caught player waits 15 s and only sees the house from above.
5. Two hitches of 110 to 150 ms in a run, mostly while a house is built.
6. Each run has one gap of about 8 s in which no new sound starts.
7. A crash that happens in the second between stepping out and the question pays too, so the number can still go up while you turn round.
8. The hole in the floor is painted. Nobody falls in, you can walk over it, and buttons and yarn hang over it.
9. From the sixth person on it hardly gets harder, because there are never more than 8 dolls (simulation).
10. On a phone the patches of the question are cut off at the edge of the safe area while they slide away, for about 0.2 s.
11. Roblox logs "Wrap-deformer fetching meshes resulted in error" when a doll appears. In the pictures its hair and clothes are there, but layered clothes from the shop were not tried.
