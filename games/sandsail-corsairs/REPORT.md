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
`bash scripts/check.sh`: format, lint, types, build and tests ok, `CHECK PASSED`. 34 Lune specs, 0 failed.
- Pacing: median voyage 13.6 min; longest stretch without an event 28 s; progress to the next unlock at session end 66 % (median).
- Economy, 28 days: the casual player is at gear score 64 and renown 13 on day 28 with goals left; the heavy player owns every module on day 19.
- Studio runs with a driver: signal tower to last page 1.0 s; last page to sailing again 0.44 s; from a wreck, sailing back 0.10 s after the press; cargo reclaimed after 15.3 s. The number on the page matched the server's in all three endings (120, 420, 420).
- Two players in one server: 0 script errors, both players see each other.
- Phone (iPhone XR in the simulator): the whole loop ran, 0 script errors, 61 fps at the end. Page and server matched at 120, 420 and 860; cargo reclaimed and the rival beaten (1:1). The driver used keys, so the touch controls were not played by touch.
- Latest desktop fight run: 0 script errors, 56 fps at the end; the kill camera stays until the enemy hull is down.

## 5. Self-scores
| Area | Score | Evidence |
| --- | --- | --- |
| First-minute clarity | 8 | One button on the title; one prompt on the first screen |
| Game feel | 8 | Per-leg sound and sand, staggered guns, a camera that turns to watch the enemy fall |
| Mobile comfort | 7 | Cross left, round buttons right; tested in the simulator, not in a hand |
| D1 hook | 8 | Your own wreck, your cargo and the captain who took it wait on the next voyage |
| D7 hook | 6 | Refinery timers, merchant and day 6 unlocks exist and pass specs; no real player has met them |
| Originality | 8 | A walking galleon in a flat-colour comic desert, and a wreck that is your own save |

## Known gaps
1. No human has played it. All playtests were a scripted driver plus specs, so fun, difficulty and the ear test of the sound are open.
2. Frame rate is not proven. The shared machine showed 8 to 60 fps with up to nine Studios open; a phone has not been measured.
3. Fight balance is set by specs and a driver (22 to 41 s per raider in three rig fights), not by people. Raiders share one hull; only escorts, the caravan and your own ship look different.
