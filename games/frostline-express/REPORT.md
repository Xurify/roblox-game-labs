# Frostline Express: prototype report

## 1. Open it
- Place: `C:\Users\Stream\Projects\_Roblox\frostline-express\build\frostline-express.rbxl`
- Solo: double-click it, wait for Studio, press **Play (F5)**.
- With friends: **Test > Clients and Servers**, 2 to 4 players. People replace bots; bots fill the rest of the 8 seats.
- Phone: **Test > Device Emulator**.

## 2. A 60-second test
1. Press Play. Output prints `server ready` and `client ready`. You see the train at night, the title and one button.
2. Press **Space** or the button. The curtain opens and you stand in the train with your ticket at the bottom left. A luggage tag on the left names your first job; an amber marker shows where.
3. Hold **E** at the marker. The job lands with a stamp and embers.
4. Wait for the first sabotage, or press **F2** and pick **Engine**. The waltz stops, the lamps die, and a match shows you one true thing about the culprit.
5. Press **M**. The casebook shows the crew, the clue and every habit you saw.
6. **F2**, then the hearing. Pick a portrait, watch the ballots, then the lantern swings green or red.
7. **F2**, then a crew win. The Evening Edition prints who did it, what gave them away and how often you caught it. Press **E** or tap **Same crew, next train**.
8. **F2**, then **Vote me off**. A panel with the crew's portraits opens: press **1** to **7** or tap to hang a red lamp over your suspect, or take the next train now.

## 3. Retention hooks and how to trigger them
| Tier | Hook | Tester Panel (F2) | Expected |
| --- | --- | --- | --- |
| H1 | Act within 10 s | Play | First job marker beside you, no tutorial |
| H1 | Win within 2 min | Do the first job | Stamp, embers, XP |
| H1 | Never an empty queue | Play solo | 7 bots at once |
| H2 | Session ends near the next unlock | Win the voyage | Gazette names the next unlock with a bar |
| H2 | Rare rolls, told to everyone | Void-Forged | Server-wide notice |
| H3 | Overnight loom, 8 h | Depot, Loom, then +1 day | Coat ready to collect |
| H3 | Merchant, every 2 h | +1 hour twice | New stock |
| H3 | Co-play bonus | Two players | +20% per extra person, cap 60% |
| H3 | Junction Route from day 4 | Stage day 4, Junction | Blizzard and a switch lever |
| H4 | Trading | Bot offer, Swap post | Offer you can accept or decline |
| H4 | Hourly Aurora Night | Aurora | Green sky, 3x rare rolls |
| H4 | Weekly bulletin | +7 days | New weekly challenge |
| H4 | Leave and come back | Rejoin | Profile saved and loaded |

## 4. Proof
```text
CHECK PASSED        tests: 26 passed, 0 failed
```
- **Played by a driver with real clicks and keys:** boarded at 7.4 s, first job at 45.5 s (the driver takes its time; the job is lit when you spawn), 5 legs, 4 hearings, 4 votes, ended at 717 s with a crew win. The paper on screen matched the server: "Jory let a habit slip 14 times. You caught it 4 times.", 1 of 4 verdicts right. Rematch: new depot after 1.3 s, moving after 5.5 s. Zero script errors.
- **Second full voyage:** crew win at 681 s, 17 jobs, 1 of 2 verdicts right, zero errors. The crew voted the innocent player off after the second stop (370 s), so the player only watched for the last 311 s. That wait is too long.
- **Two players:** a server and two clients ran together for 40 s with zero errors. Both stood in the same depot and saw each other. Nobody has played a whole voyage together yet.
- **Balance, 1,000 voyages:** traitors win 42.1% (target 40 to 60), median 10.9 min, 89% of sabotages leave a clue the crew finds. Rookie voyages 21.0%.
- **Habits:** guilty people slip 1.87 times a minute, innocent 0.38. That gap of 4.9x is the skill of the game.
- **Pacing:** session 23.8 min, median progress to the next unlock 67%.
- **Economy, 28 days:** casual rank 24 on day 28 and still has a next goal; heavy rank 41 on day 14 with tiers left. No negative balance.
- **Speed in the rig:** 50 to 61 fps at about 1,950 parts on a shared desktop, and 8 to 37 fps while other Studios loaded the same machine. Not measured on a real phone.
- **Not played in the rig:** the last balance change, a 9 s head start on every repair, was proven by specs. The full voyage above ran on an earlier build.

## 5. Self-score

Independent tester, 2026-12-23: **8.3 / 10**, given before the last round of fixes. The table below is the builder's own view.
- First-minute clarity 8: one lit marker and one line, no wall of text.
- Game feel 8: actions answer with a sound, a stamp and a movement, but several jobs share an animation and about ten sound cues were never triggered in a test run.
- Mobile comfort 6: a 76 s run at iPhone XR size had zero errors at 45 fps. The layout check on the last screen listed only the HUD hidden behind the paper. But small print is tiny, the job tag covers the distance marker and the Casebook tabs touch the top edge. No real thumb has tried it.
- D1 hook 8: the paper tells you what you missed, and the rematch is one press.
- D7 hook 7: loom, merchant and the day 4 route work, but only the specs have lived through 7 days.
- Originality 8: habits you learn to read, one honest glimpse, a lantern verdict.

### Top gaps
1. No human has played it. Balance comes from bots and simulation.
2. A player who is voted off early can wait five minutes with little to do.
3. Crew work poses are shared between jobs, and bots crowd when they answer the same alarm.
4. Sound is built from the few samples Roblox ships and was checked by event reports, never by a person's ear.
