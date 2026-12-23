# Sandsail Corsairs: report

## 1. Open it
`C:\Users\Stream\Projects\_Roblox\sandsail-corsairs\build\sandsail-corsairs.rbxl`
- **Solo**: double-click it, wait for Studio, press Play (F5).
- **Multiplayer**: Test > Clients and Servers, 2 players.
- **Phone**: Test > Device Emulator, pick a phone in landscape, press Play.

## 2. 60-second test
1. Press Play. You see your ship walking under the title, and one button: SET SAIL.
2. Press `F` or the button. You stand on deck at the helm, and the first wreck is ahead on the compass strip.
3. Hold `W`. The legs walk, the sail fills, sand sprays from each step.
4. Press `F2`, then **Signal tower**. A page asks: go home with half the hold, or push on. Press `1`.
5. You see the last page: what happened, one number, the next mark, and one button. Press `F`. You sail again.
6. Press `F2`, then **Sunk by captain**. You see your ship folded in the sand, who did it, and SAIL BACK FOR your cargo.
7. Press `F`. The compass points at your own wreck, and the captain who sank you is waiting beside it.
8. Sail to the wreck and press `E`. Your cargo is back on board.

## 3. Retention hooks
| Hook | How to trigger it in the Tester Panel (`F2`) | What you should see |
| --- | --- | --- |
| H1 first win | Sail Shallows | A wreck close ahead, a crate on board inside two minutes |
| H1 bots | +1 bot, Spawn raider | A crew mate on deck, a red walker on the strip |
| H2 the decision | Signal tower | Half the hold now, or all of it later |
| H2 your wreck | Sunk by captain, then set sail | Your own hull with your cargo, guarded by the captain who sank you |
| H2 last seconds | Last 12 seconds | The countdown, HOME!, then the haul page |
| H2 rare roll | Roll mutation | A mutation, announced to the server |
| H2 session unlock | Mid day 3 | Progress to the next renown in the Captain's Log |
| H3 coming back | 2 days away | One line that names what happened while you were gone |
| H3 overnight | +1 h, +1 day, +7 days | Refinery jobs finish, the merchant changes every 2 h |
| H3 new layer | End day 6 | Breach pods, the vault and the Glass Canyon are open |
| H4 player market | Seed market | Blueprints for sale; royalties on yours |
| H4 hourly events | Caravan, Glass rain, Sandstorm, Open beacon | The event starts, with a slip on the right |
| Saving | Save and rejoin | The same profile, with the same wreck |

## 4. Checks
`bash scripts/check.sh`: format, lint, types, build and tests ok, `CHECK PASSED`. 35 Lune specs, 0 failed.
- Pacing: median voyage 13.6 min; longest stretch without an event 28 s; progress to the next unlock at session end 66 % (median).
- Economy, 28 days: the casual player is at gear score 64 and renown 13 on day 28 with goals left; the heavy player owns every module on day 19.
- Studio runs with a driver: signal tower to last page 1.0 s; last page to sailing again 0.44 s; from a wreck, sailing back 0.10 s after the press; cargo reclaimed after 15.3 s. These four times come from an earlier build.
- Two players in one server: 0 script errors, both players see each other.
- Phone (iPhone XR in the simulator): the whole loop ran, 0 script errors, 61 fps at the end. Page and server matched at 120, 420 and 420; the cargo from the wreck was reclaimed. The driver used keys, so the touch controls were not played by touch.
- Desktop, whole loop on the final code (commit `abc1a5a`, 124 s): 0 script errors, 0 warnings. Turned back with 120, wrecked with 420 lying, reclaimed it, beat the rival (1:1), home with 477. Every page matched the server.

## 5. Self-scores

Independent tester, 2026-12-23: **8.8 / 10**, given before the last round of fixes. The table below is the builder's own view.
| Area | Score | Evidence |
| --- | --- | --- |
| First-minute clarity | 8 | One button on the title; one prompt on the first screen |
| Game feel | 8 | One heavy step per stride, staggered guns, a camera that turns to watch the enemy fall |
| Mobile comfort | 7 | Cross left, round buttons right; tested in the simulator, not in a hand |
| D1 hook | 8 | Your own wreck, your cargo and the captain who took it wait on the next voyage |
| D7 hook | 6 | Refinery timers, merchant and day 6 unlocks exist and pass specs; no real player has met them |
| Originality | 8 | A walking galleon in a flat-colour comic desert, and a wreck that is your own save |

## Known gaps
1. No human has played it. All playtests were a scripted driver plus specs, so fun, difficulty and the ear test of the sound are open.
2. Frame rate is not proven. With nine Studios open and the CPU at 100 %, the final run showed 57 to 60 fps in calm stretches, 26 to 39 fps in busy ones, and two freezes (3.3 s and 12.3 s) that are probably the machine but were not traced. A real phone has not been measured.
3. Fight balance is set by specs and a driver (22 to 41 s per raider in three rig fights), not by people.
