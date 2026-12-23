# The Way You Came: report

Second design, five nights and endless ones after that, one to four players. Written 2026-12-23.

New since then: **One more**. When somebody is out, you stand on the porch in front of the dark house and choose: back in for the next one, or stop and keep the buttons. The number of the night is how many people you got out. The floor cracks open 6 seconds before two of your dolls break each other.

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
7. **Outside.** Nell jumps off your back, waves and runs to the fire. The house goes dark, a ball of yarn in another colour rolls in and waits, and you hear your dolls in there. "One more" sends you back in for Sam, with more dolls. "Stop" pours your buttons into the jar, shows you in Nell's scarf, and then the whole night from above with the people you got out.
8. **On the second trip.** Red light from a crack in the floor: stay away and watch, two of your dolls break each other there. Get caught now and the jar on the result falls over: tonight's buttons are gone, Nell stays saved.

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
| Night 1, two people | Nell and Sam out in 92 to 107 s of night time with 33 to 36 buttons, four times in four runs |
| Night 2, three people | Otis, Ada and Tom out in 182 s with 97 buttons, in one of two runs. The result says "3 out", "Best 3" and shows an empty place with a 4. In the other run a doll got the scripted player on the third trip: 54 buttons gone, Otis and Ada stay saved |
| Night 3, two people | June and Max out in 122 s, 49 buttons, first try |
| Night 2, caught on the second trip | Otis stays saved, 26 buttons gone. The result came 2.4 s after the touch (3.7 s in the run above), the jar falls over and the number runs from 26 to 0 |
| Phone screen (iPhone 14 size) | Night 1 with two people, 33 buttons. No words overlap, "One more" is 224 x 74 px and "Stop" 132 x 58 |
| Two players | Both see the choice with both heads on it. Both said yes: second trip. Then one said nothing: the night stopped after 10 s, both got the 46 buttons and both were in night 2 after "Next" (logs only) |
| Character reset while the question is open | New body on the porch, held until the answer, then it can walk in |
| From stepping out to the question | 1.2 s in all ten cases, the clock runs 7.5 s on in that time |
| Script errors in these runs | 0 |
| Simulation, nights 1 to 12, 60 runs each | A careful player gets the second person out in 91 to 100% and the third in 86 to 100% of the runs. One who never looks fails the second in at least 76%, or never gets that far. The table is in docs/decisions.md |
| Cracks in the simulation | 3585 of 3588 crashes were announced, 5.7 s before on average (`lune run scripts/cracks 30`) |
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

The checks (`scripts/check.sh`): format, lint, types, build and 93 tests pass in 30 s.

## 5. Not tested

- Nobody has listened to the sounds. The log only shows that they start.
- The mouse lock. The hidden window cannot lock a mouse. The code sets it on every frame while you walk.
- A real phone (only its screen size, played with keys, so nobody has tried the thumb stick and the round button), a gamepad, three or four players, saving on Roblox's own servers.
- What two players see. That test only has logs, its pictures were empty.
- Any night by a person. The scripted player knows the way and always sees the dolls.
- "One more" on a real phone or with a gamepad, and with three or four players. Whether people want to go back in at all: only people can say.
- The new sounds (the floor creaking open, the floor closing) were put together from recordings that were already in the game. Nobody has heard them. Roblox's own meter shows them quieter than a doll's step (150 and 124 against 238).

## 6. Known faults, worst first

0. **The house does not fill up.** On nights 2 to 12 the second trip has about as many dolls as the first (1.4 to 3.4 on average, never 8), because all of them break on the same spot. On most nights no doll ever walks out and in again. So going back in is hardly a risk for somebody who looks. The numbers and a rule that would fix it are in docs/decisions.md. It needs a decision.
0. Between two things that happen there can be long quiet stretches on later trips: in the simulation over 20 s without a doll near you, a pickup or a touch on nights 4, 6, 10 and 12, on night 10 in most runs of the third trip.
1. When you stand aside in a doorway or a narrow piece, walls fill a large part of the view, just when the doll passes (the lab counts 37 to 54% of the time).
2. Most crashes still happen where you can't see them. The crack is there 6 seconds before and lights up walls and ceiling, but only in the same room or hall. The scripted player had the first one 78 studs away with walls in between.
3. A newcomer who stands on their own footprints right in front of the front door is caught at the very end of night 1. The red prints, the knock and the red lantern warn them. Whether that is fair or annoying is for a person to say.
4. With friends, a caught player waits 15 s and only sees the house from above.
5. Two hitches of 110 to 150 ms in a run, mostly while a house is built.
6. Each run has one gap of about 8 s in which no new sound starts.
7. A crash that happens in the second between stepping out and the question pays too, so the number can still go up while you turn round.
8. The hole in the floor is painted. Nobody falls in, and a doll can walk over it before it bursts.
9. From the third or fourth person on it hardly gets harder, because there are never more than 8 dolls (simulation). If people find that, the pay or the limit has to change.
10. On a phone the patches of the question are cut off at the edge of the safe area while they slide away, for about 0.2 s.
11. Roblox logs "Wrap-deformer fetching meshes resulted in error" when a doll appears. In the pictures its hair and clothes are there, but layered clothes from the shop were not tried.
