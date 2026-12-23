# Catalyst Isles: prototype report

## 1. The place and how to open it
- **File:** `C:\Users\Stream\Projects\_Roblox\catalyst-isles\build\catalyst-isles.rbxl`
- **Solo:** double-click it, wait for Studio, press **Play (F5)**. Output prints `[Catalyst Isles] server ready 0.4.0` and `[Catalyst Isles] client ready 0.4.0`.
- **Multiplayer:** Test > Clients and Servers, 2 to 4 players, Start.
- **Phone:** Test > Device, pick a phone in landscape. Click once in the view so Studio switches to touch; the flasks then move under the right thumb.

## 2. A 60-second test
1. **Press Play.** Blue tiles cover the screen and the title is laid tile by tile. Then the camera settles behind your mage, facing a green urn under a gold beam.
2. **Left click** (or tap the fire flask) at the green urn. *Dragonfire*: the urns go up together, two rivals fly off, bells climb with each link of the chain.
3. **Right click, then left click** near a rival: freeze, then melt.
4. **Walk to a shrine** when the goal says "Bank your shards". A porcelain slate shows shards banked, longest chain, your best and the next mark. Its gold button (**E**) takes you to **One Spark**.
5. **F2 > One Spark > Open the court.** Pick a flask and an urn: one throw. The slate says how many of 12 broke, how many of the 24 openings you beat, and the best possible today. **Throw again** is one press.
6. **F2 > Events > Duel 1v1.** Fight a mage. The rival lands its first hit within about 5 to 8 s, even on a new player. The result card names the rival and shows the score, the rating change and your longest chain. **Again** goes straight to the next arena.

## 3. Retention hooks and how to trigger them
Open the Tester Panel with **F2** or the small tab on the right edge (Studio only).

| Horizon | Hook | Tester Panel | Expect |
| --- | --- | --- | --- |
| H1 | Act within 10 s, win within 2 min | Players and saving > **Wipe save** | You face the green urn; its chain knocks out the first rivals |
| H1 | Live arena | **Remove bots**, **Add bots** | Rivals leave and return |
| H2 | Visible next unlock | Give > **Renown** | The tally fills; the next isle opens with a ceremony |
| H2 | Rare mutations, told to the server | Give > **Mutation**, **Rare news** | Ceremony for you, an announcement tile for everyone |
| H2 | One Spark, new each UTC day | One Spark > **Open the court**, **Tries back**, **Next court** | Three counted tries, then practice; the next court has a new layout |
| H3 | Coming back | One Spark > **Next court** after playing | Yesterday's court is drawn on the wall with its best opening |
| H3 | Kiln, 8 h | Menu > Market, start the kiln; Time > **Kiln ready** or **+1 day** | The relic is ready to collect |
| H3 | Merchant, every 2 h | Time > **+2 hours** | A new set of offers |
| H3 | Co-play bonus, 20% | Players and saving > **Co-op bonus** | Shards, renown and mastery are 1.2 times higher |
| H3 | Awakening, day 4 | Jump to > **Day 4**, Events > **Echo Trial**, or **Awaken** | The trial opens; a third flask |
| H4 | Relic trading | Give > **Relic**, then Menu > Relics | Sell, swap or offer to a player |
| H4 | Hourly weather bosses | Events > **Leviathan**, **Colossus**, **Rime Wyrm**, **Matron** | The weather turns and the boss arrives |
| H4 | Raids | Events > **Raid 1** to **3** | Four mages, bots fill; armor breaks through reactions |
| H4 | Weekly cache | Time > **Weekly reset** or **+7 days** | The cache can be claimed again |
| Safety | Saving | Players and saving > **Leave, rejoin** | Progress is still there |

## 4. Checks
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
CHECK PASSED
```
Lune: **92 passed, 0 failed**. `chemistry` (every reaction, all 46,656 six-element sequences end), `spark` (731 daily courts: same day same court, the best opening is reachable, three tries), `pacing`, `economy` (28 days, casual and heavy), `sims`, `place`.

Measured by drivers on a hidden Studio at 1600 x 900, with other work on the machine:

| What | Result |
| --- | --- |
| First goal on screen | 5.4 to 8.7 s after the client starts |
| First urn chain and knockouts | 19.9 to 21.7 s |
| One Spark: slate after the throw | 3.90, 2.32 and 1.86 s |
| One Spark: again, and aiming | 0.43 s |
| One Spark: number on the slate = number from the server | 5 = 5, 2 = 2, 1 = 1 |
| Ranked: won 5 to 4, rating 1000 to 1016 | the card matches the server |
| Duel as a newcomer: first hit from the rival | 5.0 and 8.3 s; standing still for 14 s left 43 and 46 of 100 health |
| Loading on a starved machine (eight Studios at once) | 34 s to control; the curtain never waits longer than 28 s for scenery |
| Storm Leviathan, mutation, ranked start in one run | no script errors, 3,568 parts, 25 per second under that load |
| Frames | 57 to 61 per second when the machine is free, 5 to 32 when several Studios run at once |

## 5. Sound
Every action has a voice of glazed ceramic, built from Roblox's own sounds. Each element has its own body. Each link of a chain climbs the scale and the end is a chord. One Spark goes quiet before the throw. Sea and wind loops run under it. The rig counts which sounds play but cannot hear them, so the mix needs human ears.

Original recordings wait in `assets/audio/sounds.ogg` and `assets/audio/music.ogg`. Until you upload them the game plays its built-in versions. To switch: upload both at create.roblox.com > Creations > Audio, then put the two numbers in `id` and `musicId` in `src/client/Kit/SoundSheet.luau`.

## 6. Self-score

Independent tester, 2026-12-23: **8.7 / 10**, given before the last round of fixes. The table below is the builder's own view.
- **First-minute clarity: 8.** One goal, one urn, one beam; a driver had its first knockouts at about 20 s.
- **Game feel: 8.** Urns, launched rivals, climbing bells, kintsugi threads that show the chain's path.
- **Mobile comfort: 6.** Built for thumbs and scaled for phones, but this build was not run on a phone profile.
- **D1 hook: 8.** Pacing spec holds, and One Spark gives a result, a record and an "again".
- **D7 hook: 7.** A new court each day, kiln, merchant, day 4 awakening. Nobody has lived with it for a week.
- **Originality: 9.** A daily one-throw puzzle that runs on the same chemistry as the brawl.

### Top 3 known gaps
1. **Not run on this build:** a phone profile and two real clients.
2. **The mix has not been heard**, and some sounds (dash, hop, hover, forge, vortex, voyage, duel won and lost) have not been triggered by a driver.
3. **Mages are simple built figures**, and the arena's columns are plainer than the town behind them.
