# Prop Panic: report

## 1. Open it
- File: `C:\Users\Stream\Projects\_Roblox\prop-panic\build\prop-panic.rbxl` (366 KB)
- Alone: double-click it, then **Play (F5)**. Bots fill the empty places.
- Together: **Test > Clients and Servers**, 2 to 4 players.
- Phone: turn on the **Device Emulator**, then Play.

## 2. A 60-second test
1. **Press F5.** The curtain opens on the title. Output prints `[Prop Panic] server ready` and `[Prop Panic] client ready`.
2. **Click a toy with a gold outline, or press E.** You turn into it with a pop, and it gains eyes.
3. **When the hiding time starts, walk somewhere and press Q.** You hold still. The top of the screen counts down to the Collector.
4. **Wait for him.** You feel the steps before you see him. When he comes close, the camera drops to toy height, the music box slows and you hear your heart.
5. **Hold E on a brass key for 5 s.** Morning comes 15 s sooner and you get coins. He heard it too.
6. **Stay hidden until morning, or press F2 and then Toys win.** A photo develops: his view of you at the closest moment, with the distance in metres.
7. **Press E on "Hide as the ...".** You are playing again as that toy in about 1.3 s.

## 3. Reasons to come back, and how to check each
Press **F2** (Studio only) for the Tester Panel.

| Hook | Press | You should see |
| :-- | :-- | :-- |
| First minute | nothing, just play | First action and first coins within 4 s in the simulated session |
| Gentle start | Rookie | The bot Collector forgets sooner and swings slower for five rounds |
| The photo | Show photo, Caught photo | The polaroid, its caption, and either the next mark or the reason you were found |
| The album | B, then the album page | One page per shape, open at your latest photo |
| Rare forms | Rare form | A rare form, announced to the whole server |
| Levels | 300 XP, Level 5 | The next trick unlocks |
| Collector's turn | I hunt next, I hide next | You hunt, or hide, next round. Alone you are asked at most once every 4 rounds |
| Crates, 8 hours | start one in the shop, then +1 day, or Ready crate | The crate can be opened |
| The cart, 2 hours | +1 hour twice | Different stock |
| Day 4 | Day 4 | The Warden and Moonlit Manor |
| Lights out, hourly | Lights Out, or Clock chime | The switch clunks, the house goes dark, the round pays double |
| Coming back | 3 days away | A greeting that counts days up. Nothing is lost |
| Weekly challenges | +7 days | Three new challenges |
| Late game | Endgame | The trophy shelf |
| Other rounds | Giant props, Two hunters, Tiny house | The next round changes |
| Trading | Aurora skin, then Trade in the book | A swap with the Rummage Bot |
| Saving | 500 coins, then Leave and rejoin | The same coins and level |

## 4. Checks
```text
ok   format, lint, sourcemap, types, build, tests
CHECK PASSED
economy: casual L17 380 coins, next goal reach level 40 | heavy L44, complete day 23
pacing: first action 4s, first reward 4s, first key 44s, longest gap 44s, level 3 at 75%
signature: props win 48.5%, median 192s, keys/round 2.38
tests: 43 passed, 0 failed
```

Played by a script in Studio with real key presses, on a hidden desktop:

- A whole round, hidden to results, in 260 s with 0 script errors.
- The photo said 0.8 m; the server had measured 0.78 m. A second round: 0.3 m shown, 0.34 m measured, 8 passes, 65 coins.
- From pressing the big button to hiding again: 1.29 to 1.33 s over three rounds.
- 60 frames per second when the machine was free, 44 to 57 as the Collector. It fell to 6 to 14 in the worst moments, with nine copies of Studio and the processor at 100%, so the frame rate of a long busy round is not settled.
- Memory did not grow over 170 s of play: about 3,600 parts, 640 interface pieces and 2.8 GB for all of Studio, start to end.
- On a simulated iPhone XR: a round, the results, the next round 1.2 s after the press, and the book, with 0 errors and 0 warnings. The machine was overloaded (7 frames per second), so this says nothing about speed on a real phone.
- Two players on one local server: both joined, both started and each saw the other, with 0 errors in all four logs. The run was 40 s and its windows drew no picture, so it does not show a round played together.
- As the Collector: walking, swinging, the book and Lights Out all worked, with 0 script errors.

## 5. Scores

Independent tester, 2026-12-23: **8.5 / 10**, given before the last round of fixes. The table below is the builder's own view.
| | Score | Why |
| :-- | :-- | :-- |
| First minute | 8 | One key turns you into a toy; the first coins come at 4 s |
| Game feel | 8 | The close shot, the slowing music box and the photo work together |
| Phone | 6 | Buttons and layout fit in the simulator; nobody has held it yet |
| Day 1 | 7 | A new shape to photograph after every round, level 3 at 75% |
| Day 7 | 6 | Crates, cart, Warden and manor all work; only simulated days were tested |
| Originality | 9 | Seeing his view of you afterwards is ours |

## 6. Known gaps
1. Nobody has played it with friends. Rounds were tested with bots and scripted input; with two players only joining was checked, not a round together.
2. The sounds are built from the clips that ship with Studio and were checked by their levels and by whether they played, not by ear.
3. Three maps. Each has its own furniture, wallpaper, windows, lamps and light. Willow House has had the most play.
