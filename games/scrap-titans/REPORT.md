# Scrap Titans: report

THE CLIMB is the main mode since 2026-12-23: rip a part off, bolt it on, fight something bigger. Your own avatar sits in a glass cabin where a robot has its head, and V puts you in the cockpit.

## 1. Open it
- Place: `games/scrap-titans/build/scrap-titans.rbxl`
- Solo: double-click it, wait for Studio, press Play (F5).
- Together: Test > Clients and Servers, 2 to 4 players, Start. Everyone climbs in a yard of their own.
- Phone: turn on the Device Emulator (landscape) before Play.

## 2. 60-second test
1. **Press Play (F5) in Studio, then the yellow PLAY button.** You stand in a workshop hall as your own avatar, next to a small yellow Mecha with one arm and an open door. Walk about with W A S D. Output prints `[Scrap Titans] server ready` and `client ready`.
   **Walk up to a parked robot.** CLIMB IN appears only next to a robot. A parked one takes you to the test area, G brings you back. Your own, in the middle, starts a climb.
   **Press E at your own Mecha.** You run up and jump in, the lamps come on, and the valley opens.
2. **About 1 s later** Tinpot drops from the sky in front of you, 12 m tall, blue, with one huge arm.
3. **Hold the left mouse button on the blue arm** until it comes off.
4. **Press E.** The arm flies to your empty shoulder and stays blue. The number under your picture counts from 9 m to about 10.6 m, and both guns fire.
5. **Finish Tinpot.** Fusebox, 16 m, drops in. Take his arm as well.
6. **Watch for the red strip on the ground.** Without his big arm he runs at you along it. Press Shift to dash out of the way. Yellow stars circle his head for 2.4 s, and he takes double damage.
7. **Press V.** You sit in the cockpit: the blue and the purple module on the dashboard are the arms you took. V goes back outside.
8. **Lose or win.** If you lose, you climb out and jump down. Then you see the Mecha you built, its height and your best. Click one of its parts to keep it. You are back in the garage, and your Mecha wears it.
9. **Press T** for the test area. Press 6: every part flies on and you are about 23 m tall. Press 0 and you are 9 m again.

## 3. Check every hook quickly (F2 opens the Tester Panel)
| Hook | Button | You should see |
|---|---|---|
| Next foe, bigger you | CLIMB: Beat this foe, then E | The part flies on, the height goes up, the next foe drops |
| The losing screen | CLIMB: Lose now | You climb out, then YOU LOST and up to three parts to keep |
| One more run | Click a part | A new climb with that part as your second arm |
| Taller foes after a win | Win once, then keep a part | Tinpot is 13 m instead of 12 m |
| Your best, your part and your view stay | Press V, then REJOIN: Leave 8 h, then climb again | You start in the cockpit with the kept part on, and BEST still counts the old height |
| The older modes | YARD in the garage (H) | The yard, with BATTLE, BUILD and SHOP |

## 4. Measured
Played with real key presses in a hidden Studio on 2026-12-23. The good scripted player aims well and dashes now and then.

| | Target | Result |
|---|---|---|
| Script errors | 0 | 0 on desktop, on a phone screen and with two players |
| Foes alive in one yard | 1 | never more, also with two players |
| First part on | within 35 s | 10 to 15 s |
| Full climb | 2.5 to 4 min | 146 s and 154 s in the last two climbs |
| Size | at least 2 times | 9 m to about 23 m |
| Sound cues a minute | 200 at most | 207, just over. It was 411 with the first version of the new sounds |
| A shot starts at the barrel you see | 0 studs off | 0.0 drawn, at most 1.8 on the server. It was up to 9.0 and 16.4 |
| Your own Mecha in a grey picture 320 pixels wide | stands out | yes: you are light, foes are dark, at all five heights |
| Parked robots | all three | each opens the test area with that robot, on desktop and on a phone screen |
| Main work in a frame, median | about as before (1.03 ms) | 1.16 ms at PC size, 1.18 ms at phone screen size |
| Graphics card in a frame, median | about as before (5.47 ms) | 5.25 ms at PC size. The phone screen run gave no graphics card time |
| Drawing work on the processor, slowest 5% of frames | 4.17 ms, for 240 pictures a second | 7.1 ms at PC size, 8.0 ms at phone screen size. Over the target |

### The three dullest stretches
All three were the same: his big arm is on you, and he keeps shooting with the small gun until he falls. Now he runs at you.

| From "arm on" to "he falls" | Before, longest time with nothing new | Now |
|---|---|---|
| Foe 5, Old Brass | 24.4 s | 9.1 and 11.1 s |
| Foe 4, Hailstone | 17.3 to 24.7 s | 5.9 and 6.2 s |
| Foe 3, Potshot | 15.9 to 20.9 s | 5.9 and 7.5 s |

A scripted player who stands still is hit by the first run, loses 17% of the hull, and goes on to win that fight.

How far players get, in the fight model with 400 climbs each: a beginner ends on foe 2, an average player on foe 3, a good player clears it in 68% of climbs.

### Sound
[docs/sounds.md](docs/sounds.md) lists all 127 recordings with number, name, maker, length, time to the loudest moment and loudness. In the game all 127 load, 0 fail.
The loudest five, as set in the mix: arm torn off 2.16, arm bolted on 1.80, foe drops in 1.56, foe runs into you 1.52, foe lands 1.16.

```text
ok   format, lint, sourcemap, types, build, tests
CHECK PASSED
tests: 77 passed, 0 failed
```

## 5. Known gaps
1. **The mouse.** The test tools always free the mouse, so only a person can confirm that turning with the mouse feels right in a climb.
2. **Nobody has listened to the sounds.** They were chosen by who made them, by name and by measurement. Whether they are nice is for a person to say.
3. No person has played this version. Whether the runs of a foe are fun, too easy or too hard is a guess.
4. A real phone and a gamepad have not been tried. The gamepad cannot leave a climb or switch parts in the test area.
5. The speed was measured with two other Studio windows open on this PC. On a real phone it has not been measured.
