# The Other Family: report

First version, one house, one round of 4:30, one to four players. Rules finished; interface and every way between two states finished; the world itself still has plain shapes. Written 2026-12-23.

## 1. Open it
- `E:\t3-worktrees\roblox-game-labs\the-other-family\games\the-other-family\build\the-other-family.rbxl` (made by `bash scripts/check.sh`). Double-click it, wait for Studio, press Play (F5). Wear headphones.
- Phone: Test > Device, then Play.
- Friends: Test > Clients and Servers, 2 to 4 players. The second player sits in the other family.

## 2. One-minute test
1. **0 s.** A foggy window. A hand wipes it, the wings open: the house, half snow, half autumn. Click Play.
2. **3 s.** The board folds down, the front swings open, you fly in, it closes behind you. You stand in front of a rocking chair. A lantern nobody holds comes through the door. That is one of the others.
3. **About 5 s.** The lantern looks at the chair. The chair and the E turn gold. Press E.
4. **At once.** A number over the hand, 55 or more is strong: the lantern falls, your score goes to 1.
5. **Walk** to another thing near a lantern. Wait: a line is drawn round the thing while your family is quiet. Gold and closed: E.
6. **At some point** something moves by itself in front of you. The view jumps, your heart beats, your lantern falls. After three of those you run out of the front door and sit in the leaves for 10 seconds.
7. **F2, "End the round in 5 s".** The lamps go on, the front opens, autumn and winter flow into each other, both families see each other. You and the nearest of them lift a hand. Then the camera goes to the piano and into the frame: your best fright from both sides.
8. **Again.** Now you are the winter family.

## 3. Everything that brings you back, and how to see it (F2, only in Studio)
| What | Button | You see |
|---|---|---|
| Your strongest fright and the next mark | Frighten one of them, End the round in 5 s | "New best!  Next: 88" |
| The level of the others, one up after a win | Level 8 from the next round | "Level 8" under the clock; they look, wait and strike better |
| After 3 rounds a music box, after 6 a jack-in-the-box | 3 rounds played, 6 rounds played | it stands in the hall, in the nursery |
| It is saved | Leave and come back | same best, same level on the title |
| All of the others outside at once | All of them outside | the round is won at once |

## 4. What was measured
| Wanted | Found |
|---|---|
| Equal families win 45 to 55 % | 217 : 233 in 450 simulated rounds (48 %) |
| Waiting beats rattling in at least 75 % | 100 of 100 |
| A strong fright on either side at least every 45 s | in 9 of 10 rounds at most 41 s, half of them at most 28 s, worst 86 s |
| Never more than 30 s without a sign of the others, for a real player | median 12 s, 9 of 10 rounds at most 19 s, worst 35 s (300 rounds) |
| First sign within 10 s | at most 1 s in the same rounds |
| A replay after every round | 60 of 60 at the end, before this repair 48 of 60 |
| A real player at level 1 (a middling bot in the seat) | wins about two rounds in three, gives 5 to 6 strong frights, takes 3 to 4 |

Played in the hidden lab with real keys: a round as autumn and a round as winter, then one more round after the last rule change. Won 10 : 9, 16 : 15 and 16 : 13. No script errors. In the last round the first strong fright (74) came 2 seconds after the start. One slammed door frightened three at once (76, 76, 69) and two of them ran outside.

Two players in one round: each sees what the other moves, nobody is thrown back while walking. Phone (iPhone 14 screen): every button works by touch.

Check: format, lint, types, build, 38 specs, all passed.

### Three questions
- **Do I know within 10 seconds what to do?** Yes, if you look at the lantern. The chair turns gold without a text.
- **Is there a dead stretch?** Something always happens. But in half of the rounds nobody frightens *you* properly for about 110 seconds.
- **Do I want to go again?** Likely, because of close scores, the next mark, and the other side of the house. No person has played it yet, so this is our guess.

### Interface and transitions
WAYS

## 5. Found in the last pass and repaired
1. No replay at all when the fright drove somebody out of the house (12 of 60 rounds). Now the person drops the light, jumps and runs out of the picture.
2. When two people got a fright from the same thing, the replay showed the weaker one.
3. A glimpse from the corner of the eye was settled after 0.3 s. Now you have 0.8 s to turn round to it, and then it can get you.
4. Weak numbers covered strong ones; numbers covered the word "Quiet"; end texts lay on the people in the hall.
5. On a phone the tester button was under Roblox's own buttons, and Again was 52 px high instead of 56.

Tried and taken out: choosier hunters for a calm player. No difference on 300 equal rounds.

## 6. Not tested, not there
- No person has played it. Fun is not proven.
- Nobody has listened to the 30 new sounds. The lab is silent.
- The mouse: the lab frees it, so mouse looking only shows in a real Studio window. Dragging a thumb and a real gamepad were not tried either.
- Speed on your PC was not measured. The lab draws about 15 frames a second for every game.
- Three and four players, and joining in the middle of a round, are written but were not played.
- Real saving needs a published place. In Studio it is kept in memory.
- A thread as a trap is not built. The look of the house, the things and the people comes next: [docs/look.md](docs/look.md).
- Settings last until you leave. They are not saved.
