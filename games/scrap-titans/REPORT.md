# Scrap Titans: report

## 1. Open it
- Place: `C:\Users\Stream\Projects\_Roblox\scrap-titans\build\scrap-titans.rbxl`
- Solo: double-click it, wait for Studio, press Play (F5).
- Together: Test > Clients and Servers, 2 to 4 players, Start.
- Phone: turn on the Device Emulator (landscape) before Play.

## 2. 60-second test
1. **0 s.** Press Play. The logo and OPEN THE BOX are there at once, and the box lid lifts off the yard when it has loaded (8 s on a busy test machine). Output prints `[Scrap Titans] server ready` and `client ready`.
2. **Then.** Press the button and pick one of the three box-art machines. You drop into a 5 v 5 with bots. TEAR THEM APART means go.
3. **First 40 s.** Drive with WASD, aim with the mouse, hold left mouse. Shoot one arm until it falls off. It lands on the ground as a real limb. About 20 s in, a rival takes one of yours. That blow is staged, once, in the first fight only.
4. **Then.** Walk to a fallen limb and press E. The magnet pulls it into your right fist, outlined in yellow. Get close and fire: you swing it. CLUBBED! means it landed. Press E again to throw it instead; it drops where it lands. A rival can also pick up an arm you lost: it steps back, a red ring closes on its fist, and it throws the arm at you. INCOMING! shows, and the arm has a red outline. Press E when CATCH shows to catch it, then press E again within 4 s to throw it back for 1.6 times the damage.
5. **Fight end.** A paper diagram shows which part went first and the share of damage each part took. Press the yellow button to brace yours. The number stamps from old to new, then the same button becomes REMATCH with the score between you and that pilot.
6. Press it. You are back in a fight about 10 s after the last one ended. Your rival wears a red name tag that shows across the arena, and the screen says who is back.

## 3. Retention hooks (F2 opens the Tester Panel)
| | Hook | Button | You should see |
|---|---|---|---|
| H1 | First act and first win | Wipe save, then pick a machine | In a fight within seconds, softer foes in rookie fights |
| H1 | Live yard | +3 bots, Clear bots | Mechs walk the yard, then leave |
| H2 | The wreck page | Win fight, Lose fight | The diagram, the brace button, then REMATCH |
| H2 | Unlock in reach | +500 XP | The rank bar moves toward the next named part |
| H2 | Rare parts | Rare roll | A server-wide line names the part; it waits in the garage |
| H3 | Overnight smelter | Start a run in THE BOX, then +1 day | The run is ready to claim |
| H3 | Trader | +2 hours | Four new offers |
| H3 | Day 4 parts | Day 4 lab | Hover pads, walker struts, clock and sensor parts in the bench |
| H3 | Fight while away | Leave 8 h | One card shows what your blueprint and your rival did. Nothing is lost |
| H4 | Blueprint shelf | Endgame, then THE BOX | Publish a mech, rent one. Only real rentals are counted |
| H4 | Hourly events | Scrapstorm, Rampage, Clear | The sky and the pay change, then go back |
| H4 | Weekly part | +7 days | The next featured part |
| | Raid | Raid R4 | The Colossus raid opens |

Co-op pay (+25% for each human teammate, up to +50%) needs two clients.

## 4. Checks
```text
ok   format, lint, sourcemap, types, build, tests
CHECK PASSED
    duel: 98 wins, 0 draws of 200, longest 40 s
    casual d28: rank 20, cpu lvl 18/25, coins 15
    heavy d14: rank 33, cpu lvl 20; d28: cpu lvl 22, finished nil
    joint cut: median 0.128 ms on 300 blocks (target 2 ms)
    session: 6 matches, 2150 xp, next goal 'Scatter Mortar' at 75%
tests: 43 passed, 0 failed
```
The full loop has been played by a driver with real key and mouse input in a hidden Studio: fight, wreck page, brace, rematch, second fight. Last wins 6-1, 5-3 and 3-1; one 0-6 loss, then a brace from 70 to 140 and a 6-0 rematch.

Every run figure below comes from builds before 22 Dec 13:26. Throwing a limb, rivals taking your arm, the lower camera and the larger labels came later and have passed `check.sh` but not a run.

## 5. Scores

Independent tester, 2026-12-23: **8.9 / 10**, given before the last round of fixes. The table below is the builder's own view.
- **First-minute clarity, 8.** One choice, then a fight. GRAB still has to be noticed.
- **Game feel, 7.** Limbs fall, land with weight, can be picked up and swung. On a test machine running about ten Studios at 100% CPU, the yard ran at 21 to 52 frames per second, the raid at 6 to 15, and the worst 2 seconds of a fight fell to 4, and in the last run below 1 (a freeze).
- **Mobile comfort, 7.** Thumb buttons and its own layout. All 14 screens of a tour on an iPhone XR profile (896 x 414) ran with 0 errors, no overlaps and no cut words. No human thumb has tried it.
- **Day 1 hook, 8.** Every fight ends on "why did I lose that arm" with one fix and one rematch.
- **Day 7 hook, 7.** Smelter, trader, day 4 parts and the away fight all work on the tester clock. No real week has passed.
- **Originality, 8.** Clubbing a mech with its own arm, and the autopsy page.

Top 3 known gaps:
1. The sound is written, wired and counted by a script, but nobody has listened to it. Levels may need a pass.
2. Frame rate in the busiest seconds, above all in a raid, is unproven on a machine that is not shared.
3. Feel is tuned by driver runs and pictures, not by people. Aim assist and swing timing need real hands.
