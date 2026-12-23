# The Way You Came: report

Second design, five nights and endless ones after that, one to four players. Written 2026-12-23.

## 1. Open it

- Place: `games/the-way-you-came/build/the-way-you-came.rbxl` in this worktree. Double-click it, wait for Studio, press Play (F5). Wear headphones.
- Phone: Test > Device, then Play.
- Friends: Test > Clients and Servers, 2 to 4 players. Everybody is in the same house.

## 2. One-minute test

1. **0 s.** The house at night. Press Play.
2. **2 s.** You stand on the porch in front of the open door. Walk in and follow the mint yarn.
3. **15 s after the doorstep.** Knock, the door opens, your first doll comes in. The bead at the top is full.
4. **20 s.** Nell sits under the lamp. Walk into her. Her mittens are round your neck.
5. **On the way back.** Your own white footprints turn red just before the doll comes. Step aside. "Close!"
6. **At the front door.** It is shut. Wait beside it, a doll comes in, slip out past it.
7. **Outside.** You wear Nell's scarf, she runs to the fire, then the whole run from above with three stars. Press Next. Your dolls wear the scarf too.

To be caught on purpose: stand still on your own footprints.

## 3. What brings you back, and how to see it

F2 or the small T opens the tester list (Studio only).

| What | How to see it |
|---|---|
| A new thing every night: line of dolls, trap, lever and gate, darkness, yourself | Night 1 to Night 5 |
| Something to wear from everybody you save, also on your dolls | Win; or All gifts |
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
| Night 1, from the doorstep to outside | 47 s, first try, 18 buttons, three stars, Nell's scarf |
| Night 2, with a trap and waiting before a narrow piece | 62 s, first try, 23 buttons, two stars, Otis's hat, one doll broken by the trap for 5 buttons |
| Night 2, running at the front door the moment it opens | Caught there three times out of three, 8 to 10 studs inside |
| Night 3, with lever and gate | 62 s, first try, 21 buttons, two stars, June's lantern |
| Front door, standing 7 studs to the side | Opened 1.0 s before the doll, which stood on the porch. It went past 7 studs away, out 2.6 s after its step |
| Night 4, dark, with two traps | 92 s, first try, 32 buttons, one star, Pip's wings, two dolls broken by traps (the star needs three) |
| Night 5 | 122 s, first try, 42 buttons, one star, wooden hands, two dolls broken by traps and two by a crash |
| Night 17, new house | Caught once before a narrow piece near the door. The second try ran out of test time in the entrance hall |
| Night 25, new house | 182 s, first try, 59 buttons, two stars, eight dolls broken, the first three breaks paid 5 each, the others nothing |
| Caught, back on the porch | 2.24 s, on a phone screen 2.21 s |
| Turning and standing in the front door while it shuts | Moved 0.00 studs |
| Walking against the shut door | It holds |
| Standing in the gate while it sinks | Moved 0.00 studs, the gate waits |
| Falls, pushes, script errors | 0, 0, 0 |
| Pause, then the tester list | The night stands still, nothing holds the mouse afterwards |
| Ending of night 5, title with everybody at the fire, Play again | Works |
| Two players | Joined in the middle, one caught and back after 15 s, both out together, both in night 2 |

The checks (`scripts/check.sh`): format, lint, types, build and 55 tests pass.

## 5. Not tested

- Nobody has listened to the sounds. The log only shows that they start.
- The mouse lock. The hidden window cannot lock a mouse. The code sets it on every frame while you walk.
- A real phone (only its screen size, played with keys, so nobody has tried the thumb stick and the round button), a gamepad, three or four players, saving on Roblox's own servers.
- What two players see. That test only has logs, its pictures were empty.
- Any night by a person. The scripted player knows the way and always sees the dolls.

## 6. Known faults, worst first

1. When you stand aside in a doorway or a narrow piece, walls fill a large part of the view, just when the doll passes (the lab counts 53 to 60% of the time).
2. Endless nights after night 45 were not tried with the careful test player one by one. Up to night 45 it was never caught.
3. Night 4 is only just hard enough: keeping right without looking is caught 46% of the time, the target is 45%.
4. Nothing shows you how to cause a crash on purpose. The third star of night 2 is easier now: one broken doll, your trap counts too.
5. With friends, a caught player waits 15 s and only sees the house from above.
6. When a trap breaks a doll you hear it, its bead splits and you get 5 buttons, but no tape comes.
7. One to three hitches of 100 to 140 ms in a run, mostly while a house is built.
8. Each run has one gap of 7 to 12 s in which no new sound starts, at different moments.
9. Roblox logs "Wrap-deformer fetching meshes resulted in error" when a doll appears. In the pictures its hair and clothes are there, but layered clothes from the shop were not tried.
10. The first time the pause sheet opens, its small icons appear a moment later than the rest.

The checks take 10 s, their own target is 5 s.
