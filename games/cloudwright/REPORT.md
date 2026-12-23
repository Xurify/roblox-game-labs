# Cloudwright report

## 1. Open it
- **Place:** `C:\Users\Stream\Projects\_Roblox\cloudwright\build\cloudwright.rbxl`
- **Alone:** double-click the file, wait for Studio, press **Play (F5)**.
- **Several players:** Test tab, **Clients and Servers**, 2 to 4 players.
- **Phone:** Test tab, **Device Emulator**, any phone.

## 2. Sixty-second test
1. **Title.** You see your ship at the dock at golden hour. Press any key. The rope snaps, there is a breath of quiet, the hull groans, the sails fill and the ship drops away from the island.
2. **About 3 s after you get control.** A red tag on the wreck ahead says "Swing to the strongbox". Press `G`. You leave your own deck on a rope, land on the wreck and turn a wrench. Press `G` again on the mark to pull the strongbox free and swing home.
3. **Next.** Fly past the drifting crates and press `F`. Each one lands in the hold drawing at the lower right, and the note climbs with each crate.
4. **At the bell.** Follow the bell on the compass and press `B` at the dock. Coins fly to your purse, then the voyage page opens. It shows your route, your gleam and the strongbox you flew past.
5. **Press Enter.** The first time, the red button opens the shipyard with a part you can afford. Press **Build it**. After later trips the button sets a course to what you missed, and the ship turns there by itself.
6. **Near a wreck.** Press `L` to leave your lantern. Press `F2`, then **Rival flame** twice, then **Away 3 hours**. A card shows 3 crates and lights the flames one by one.

## 3. Retention checklist
Open the Tester Panel with **F2** or the small tab on the left edge. Button names are in bold.

| When | Hook | How to trigger it | What you should see |
| --- | --- | --- | --- |
| H1 | First win in seconds | Press Play, then `G` | Strongbox crate in the hold |
| H1 | A living sky | Just look; **Add a bot**, **Remove a bot** | Rival ships fly, haul and give way to you |
| H2 | A next trip after every sale | Sell, or **Show page** | One red button that names the next thing |
| H2 | Rare crates | **Rare next**, then haul one | A rare card, and a line to the whole server |
| H2 | Safe sinking | **Sink** with crates aboard | The desk closes, the ship goes down, and the page offers "Go back for N crates" |
| H2 | The leviathan passes over your deck | **Leviathan leap** | It rises beside the boat and drops gold scales |
| H2 | A pirate wants your cargo | Sell one haul, then **Pirate chase** (or fill 60% of the hold) | A rival chases you. Red balls show where shots will land; ring the bell, or shoot it down to half hull and it drops a crate |
| H3 | Lantern while you are away | `L`, **Rival flame**, **Away 3 hours** | The "While you were away" card |
| H3 | Crew errand | Logbook, 4 or 8 hours, then **Skip time** | A reward to collect |
| H3 | Merchant every 2 hours | **Skip time**, then Market | New crates at the stall |
| H3 | Days at sea | Skip one day | The next stamp in the logbook |
| H3 | Storm keel (days 4 to 6) | **A chart** four times, stage **Gale**, Logbook, **Forge it**, skip 8 hours | The Storm Wall lets you through |
| H4 | Hourly storm surge | **Storm surge** | Dark sky and more rare crates |
| H4 | Trading and paint royalties | Market, then Paints, **Sell this look** | A stall offer sells; a sold look pays 12 gleam |
| H4 | Weekly charter and renown | Skip 7 days; stage **Veteran** | A new charter; renown opens in the logbook |
| Save | Leave and return | **Leave, rejoin** | The same ship, purse and lantern |

## 4. Checks
`bash scripts/check.sh`, last run:
```
ok    format
ok    lint
ok    sourcemap
ok    types
ok    build
ok    tests
CHECK PASSED
```
48 specs passed, 0 failed. Numbers the specs print:
- **Ship carry (signature mechanic):** 0.000000 studs of drift at 62 degrees a second. The worst error over 20 jumps is 0.46 studs.
- **First session:** the bar to the next unlock is 83% full at the end (median).
- **28 days, simulated:** the casual captain is rank 27 and still has a goal ("Rank 28: new hull dye"). The heavy captain has every part on day 19. They spend 93% and 86% of what they earn.

A scripted player then played the real place in Studio at 1600x900, twice around the loop, with no script errors:

| Time after control | What happened |
| --- | --- |
| 3.5 s | Swings to the wreck with `G` |
| 6.2 s | First crate aboard, worth 34. The leviathan rises beside the ship |
| 19.7 s | Hold full, 8 crates |
| 28.4 s | Rings the bell: +158 gleam (49 to 207), rank 2 |
| 30.2 s | The voyage page opens and names the Twin Prop, which 207 gleam can buy |
| 36.0 s | "Build it" fits the Twin Prop, purse 27 |
| 52 s | Second trip: leaves the lantern by a wreck |
| 97.8 s | Sells 5 crates for 77, rank 3. The page offers "Go back for the strongbox" |
| 103 s | Presses Enter. The ship holds the course and has moved 171 studs about 10 s later |

A second driver left the lantern, skipped 3 hours and came back to 3 crates and 2 flames, worth 30% more. It also sank the ship and was offered its 4 lost crates.

A server with two clients also ran with no errors in any of the three logs. That run checked the logs only: nobody has watched two captains play together.

## 5. Scores

Independent tester, 2026-12-23: **8.5 / 10**, given before the last round of fixes. The table below is the builder's own view.
| | Score | Evidence |
| --- | --- | --- |
| First-minute clarity | 8 | One red tag, one key. The first crate is aboard about 6 s after control |
| Game feel | 8 | The swing, the leviathan beside the deck, the bell and the coins each have their own camera, shake and sound |
| Mobile comfort | 6 | Every action has a thumb button of at least 56 px. In the iPhone XR emulator a driver using only taps swung to the strongbox and had 6 crates aboard after 17 s, at 42 fps. Not tried on a real phone |
| Day 1 hook | 8 | Every sale ends on a page with one button: what you can now afford, or what you flew past |
| Day 7 hook | 7 | Lantern, crew errand, merchant, storm keel. All work in the Tester Panel; no real player has come back to them yet |
| Originality | 7 | A lantern that other captains add flames to, and a voyage page that sends you back for what you missed |

**Top gaps**
1. Nobody has listened to the sound. The rig logs which sounds play, not how they sit together.
2. The cannon locks to the nearest target. There is no free aim, so fights are the thinnest part of the game.
3. Pacing and economy numbers come from simulation. No real players have tested them.

