# Anvil Brawl: prototype report

## 1. Open it
- File: `C:\Users\Stream\Projects\_Roblox\anvil-brawl\build\anvil-brawl.rbxl`
- Double-click it, wait for Studio, press **Play (F5)**. Output prints `[Anvil Brawl] server ready 0.4.0` and `[Anvil Brawl] client ready 0.4.0`. The only warning is the DataStore fallback of an unpublished place.
- Multiplayer: **Test > Clients and Servers**, 2 to 4 players. Phone: **Test > Device Emulator**, landscape.

## 2. A 60-second test
1. Press **Light the forge**. You stand in the crater with three dummies ahead.
2. Swing (left click or `F`) until all three fall. The goal changes to the forge.
3. Press `B`. Pick the hammer head, then the rocket: the glowing socket shows where. Press **Forge it**.
4. You drop into the pit with two bot smiths. At least one golem always comes for you. Hold `Shift`, aim at a pile, let go. A plate stamps "3 in one blow".
5. Press `C` to cash out, or let a golem flatten you. The plaque shows the wave, what hurt you most, what you kept and what the next wave pays.
6. Press `E` to go again, or `R` for the Big Bell. Swing when the lamp is in the middle; it stops where you hit it. The plaque says which part gave you the metres and which one to change. Change it, swing well, and the bell rings.
7. The boss is wave 5. A pink disc on the floor means leave: the blow lands when the white ring reaches its middle.

## 3. Retention hooks (tester panel: `F2` or the edge tab)
| Horizon | Hook | Button | You see |
|---|---|---|---|
| H1 | Act at once, win early | Fresh | Dummies ahead, hammer forged, pit full of bots |
| H1 | Go again | Fall in pit, Win duel, Lose duel | The plaque, then one press back into the fight |
| H1 | The Big Bell | Good swing, Late swing | Height, best part, metres lost to timing, next name |
| H2 | Next unlock in sight | 500 xp | The bar under your health names the next part |
| H2 | Rare finish | Rare next, then Temper in Weapons | A rare finish, told to the server |
| H3 | Smelter | Ores, start a smelt, +8 h | New metal ready |
| H3 | Caravan every 2 h | Merchant | New stock |
| H3 | New parts on day 4 and 6 | Day 4, Day 6 | Storm Coil, Gyro Core, next boss tier |
| H3 | While you were away | Away 8 h, then Load | Which bot smiths rented your weapon, chalk marks on the slate |
| H4 | Blueprints pay | Royalty | Rental scrap up to the daily cap |
| H4 | Events and week rule | Fever, Meteors, New week | Banner, meteors, new rule on the fight page |
| Core | Saving | Save, Reset, Load | Everything returns, bests included |

Buying is stubbed in Studio. It covers looks and slots, never power.

## 4. Checks
`bash scripts/check.sh`: format, lint, types, build and tests pass. **30 specs, 0 failed.**
- First session spec: level 6, 67% to the next unlock, longest gap 18.8 s.
- 28 days: casual reaches level 25 with "Star Sovereign at level 34" ahead; heavy finishes on day 27.

Played by a driver with real key presses in Studio, 1600x900, times from pressing Play:
- Dummies done at 8.6 s, hammer forged at 14.5 s.
- Death to plaque 0.97 s, plaque to standing in the pit with a foe in sight 1.05 s.
- Wave, scrap kept, scrap lost, next pay, bell height and duel score on the plaques matched what the server sent.
- A slower run on a busy machine: dummies 12.5 s, forged 19.0 s, 0 errors. Bot allies kept an idle player alive for 45 s in the pit, so the death above was triggered from the Tester Panel.
- With the wave plaque up, B opens the forge and M opens the menu; the plaque closes and the HUD returns afterwards. 0 errors, 61 fps in the hub.
- Two clients: the server and the first client started with 0 errors, but the second client had not finished joining after 40 s on the overloaded machine. Two-player play is unproven.
- Not run: the phone layout this session, and a duel since the rookie rival's damage was capped.

## 5. Scores

Independent tester, 2026-12-23: **8.5 / 10**, given before the last round of fixes. The table below is the builder's own view.
- First-minute clarity **8**: weapon in hand by 14.5 s, no text wall.
- Game feel **8**: charge, launch, ducked slam, stamped count, own sounds.
- Mobile comfort **6**: large buttons and a landscape layout, but no thumb has tested it.
- D1 hook **8**: every round ends on a number and the next one.
- D7 hook **7**: smelter, caravan, day 4 parts and rentals all work from the panel; real returns are unproven.
- Originality **8**: one weapon, three questions: the pit, the ring and the bell.

### Known gaps
1. The boss wave ran at 32 to 34 fps in the last measured run, on a machine shared with about 20 Studio processes. It needs a clean measure.
2. Nobody has judged the sound by ear. It was checked by log: which cues fire and when.
3. Difficulty of waves 3 to 6 and of duels after the first five is tuned by specs and bots, not by people.
