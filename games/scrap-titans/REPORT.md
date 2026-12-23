# Scrap Titans: report

THE CLIMB is the main mode since 2026-12-23: rip a part off, bolt it on, fight something bigger. Your own avatar sits in the Mecha, and V puts you in a cockpit with working controls.

## 1. Open it
- Place: `games/scrap-titans/build/scrap-titans.rbxl`
- Solo: double-click it, wait for Studio, press Play (F5).
- Together: Test > Clients and Servers, 2 to 4 players, Start. Everyone climbs in a yard of their own.
- Phone: turn on the Device Emulator (landscape) before Play.

## 2. 60-second test
1. **Press Play (F5) in Studio, then the yellow PLAY button.** You stand in a hall under the ribs of a dead titan, as your own avatar, next to a small yellow Mecha with one arm and an open window. Walk about with W A S D. Output prints `[Scrap Titans] server ready` and `client ready`.
   **Press E.** You run up and jump in, the window shuts, the eyes light up, and the yard opens.
2. **About 1 s later** Tinpot drops from the sky in front of you, 12 m tall, blue, with one huge arm. One line says: HE HAS A RAIL ARM. TAKE IT.
3. **Hold the left mouse button on the blue arm.** It comes off. RIPPED IT OFF!
4. **Press E.** The arm flies to your empty shoulder and stays blue. The number under your picture counts from 9 m to about 10.6 m, your Mecha swells and the camera pulls back. Both guns fire now.
5. **Finish Tinpot.** Fusebox, 16 m, drops in. A short hint says you can sit in the cockpit.
6. **Press V.** The lamps come on one after another. A blue module sits in the dashboard: the arm you took. Walk, aim and shoot, and watch the sticks and your hands. Tear off Fusebox's arm and press E: a hand pulls the striped lever, and a purple module drops into the empty slot. V goes back outside.
7. **Lose or win.** The picture starts on your face and draws back to the Mecha you built, its height and your best. Click one of its parts. You are back in the garage, and your Mecha wears it.
8. **Press T.** You climb in and stand in the test area with five targets. Press 6: every part flies on and you are 23 m tall. Hold the mouse button and the meter at the top right counts your damage. Press 0 and you are 9 m again. G takes you back to the garage. Turn round there and walk out of the hall: that is the square, with the height board and the two gates.

## 3. Check every hook quickly (F2 opens the Tester Panel)
| Hook | Button | You should see |
|---|---|---|
| Next foe, bigger you | CLIMB: Beat this foe, then E | The part flies on, the height goes up, the next foe drops |
| The losing screen | CLIMB: Lose now | "... IS STILL STANDING", up to three parts to keep |
| One more run | Click a part | A new climb with that part as your second arm |
| Taller foes after a win | Win once, then keep a part | Tinpot is 13 m instead of 12 m |
| Your best, your part and your view stay | Press V, then REJOIN: Leave 8 h, then climb again | You start in the cockpit with the kept part on, and BEST still counts the old height |
| The older modes | House button on the end screen | The yard, with BATTLE, BUILD and THE BOX |

## 4. Measured
Played with real key presses in a hidden Studio on commit `acda6d1`. Frame times come from a run with no other Studio open, in the shoulder view.

| | Target | Result |
|---|---|---|
| Foes alive, Mecha in one yard | 1 and 2 | never more, in every run, also with two players |
| First part on | within 35 s | 14.7 s (good aim), 26 s and 33 s (clumsy aim); slowest of all runs 33 s |
| Size, same camera distance | at least 2 times | 9 m to 23.9 m; about 4 times taller in the picture |
| Sound cues a minute | 200 at most (was 520) | 196 desktop, 193 phone |
| Full climb | 2.5 to 4 min | 162 s desktop, 153 s phone |
| Click a part, walking again | 6 s at most | 1.0 s |
| Script errors | 0 | 0 on desktop, on a phone screen, with two players |
| Main work in a frame (median) | not worse than before | 0.91 ms, was 2.27 ms |
| Graphics card in a frame (median) | not worse than before | 4.60 ms, was 5.50 ms |

How far players get:
- **Fight model, 400 climbs each:** a beginner ends on foe 2, an average player on foe 3, a good player clears it in 90% of climbs. Nobody loses before the first part is on; the slowest beginner has it on after 38 s.
- **Clumsy scripted player** (aim on the arm 22% of the time, stands still half the time): lost to foe 4, then to foe 4 again but taller (15.9 m, then 18.1 m). In a second test it lost to foe 3, then to foe 5 (12.5 m, then 21.2 m). The kept part carried it further both times.
- **Good scripted player:** cleared 10 of the 11 climbs played since the last change to the foes' strength.

The older modes still work from the yard: a 5 v 5 was won 6 to 1, through the results page and into a rematch, and the raid starts and can be fought.

```text
ok   format, lint, sourcemap, types, build, tests
CHECK PASSED
tests: 60 passed, 0 failed
```

### The pilot and the cockpit
Measured on 2026-12-23 against `cacd44b`, the build from before this step. The aim pairs ran on commit `124d7f9`; the full climbs, coverage and frame times on `8212c39` and `3772357`, which changed gauges, sounds and effects but not how you aim.

| | Target | Result |
|---|---|---|
| Pilot's head and shoulders at the start, 1612 x 832 | at least 45 px | 52 px |
| The same later on | recognisable | 44 to 45 px after foe 2 and 37 px after foe 4. The end picture starts close to your face |
| Dashboard | about 30% of the height | 30.6% at foe 1, 30.8% at foe 5 |
| Middle of the cockpit view | clear | your own Mecha and the dashboard cover 0.0% of the middle ninth, at foe 1 and at foe 5 |
| Your Mecha's share of the cockpit view | compare foe 1 and foe 5 | 25.9% at foe 1, 34.1% at foe 5. The old cockpit had no dashboard and covered 12.5% and 22.7% |
| Aim on the foe's arm from the cockpit, three paired runs | at least as good as before | 75, 71 and 77%, was 73, 68 and 67% |
| First part on, in those runs | within 35 s | 13.4, 9.1 and 14.0 s |
| Sounds a minute | 200 at most | 192 in the cockpit, 194 on a phone screen |
| Script errors | 0 | 0 on desktop, on a phone screen, and with two players on one server |
| Frame time | at most 0.5 ms worse | median main work: cockpit 1.13 ms, was 1.11; outside 1.03 ms, was 0.90. Graphics card outside 5.47 ms, was 5.35. One run each |
| Pieces of the last climb in the new yard | 0 | 0 in all five climbs we checked. The old build left 1, 1 and 0 |

## 5. Known gaps
1. No person has played it. Aim, feel and difficulty come from scripts and pictures.
2. Nobody has listened to the new sounds. They are counted, and the mix is set by numbers.
3. A real phone and a gamepad have not been tried. The touch buttons were pressed by mouse in a copy of the place; FIRE by touch was pressed, but no hit from it was recorded.
4. In the cockpit, containers hide the foe more often than in the shoulder view, because your eyes are lower.
5. Nobody has steered the cockpit with a mouse yet. The aim numbers come from a script that turns with the arrow keys, and only keys, gamepad and touch get aim help.
6. The good scripted player finishes in about 2 min 40 s, near the short end of the target.
