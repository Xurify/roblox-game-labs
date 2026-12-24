# Catalyst Isles: prototype report

## 1. The place and how to open it
- **File:** `games/catalyst-isles/build/catalyst-isles.rbxl`
- **Solo:** double-click it, wait for Studio, press **Play (F5)**. Output prints `[Catalyst Isles] server ready 0.4.0` and `[Catalyst Isles] client ready 0.4.0`.
- **Multiplayer:** Test > Clients and Servers, 2 to 4 players, Start.
- **Phone:** Test > Device, pick a phone in landscape. Click once in the view so Studio switches to touch; the flasks then move under the right thumb.

## 2. A 60-second test
1. **Press Play.** Blue tiles cover the screen and the title is laid tile by tile. Then the camera settles behind your mage, facing a green urn under a gold beam.
2. **Left click** (or tap the fire flask) at the green urn. *Dragonfire*: the urns go up together, two rivals fly off, bells climb with each link of the chain.
3. **Right click, then left click** near a rival: freeze, then melt.
4. **Walk to a shrine** when the goal says "Bank your shards". A porcelain slate shows shards banked, longest chain, your best and the next mark. Its gold button (**E**) takes you to **One Spark**.
5. **F2 > One Spark > Open the court.** The wall says "Break 3" and one urn blinks. Left click it: a big chain, then new urns rise and the wall says "Break 4". Go on until you miss a goal. The best throw plays as a pale chain, then a card says the court you reached. **Again** (or Space) starts a new run.
6. **F2 > Events > Duel 1v1.** Fight a mage. The rival lands its first hit within about 5 to 8 s, even on a new player. The result card names the rival and shows the score, the rating change and your longest chain. **Again** goes straight to the next arena.

## 3. Retention hooks and how to trigger them
Open the Tester Panel with **F2** or the small tab on the right edge (Studio only).

| Horizon | Hook | Tester Panel | Expect |
| --- | --- | --- | --- |
| H1 | Act within 10 s, win within 2 min | Players and saving > **Wipe save** | You face the green urn; its chain knocks out the first rivals |
| H1 | Live arena | **Remove bots**, **Add bots** | Rivals leave and return |
| H2 | Visible next unlock | Give > **Renown** | The tally fills; the next isle opens with a ceremony |
| H2 | Rare mutations, told to the server | Give > **Mutation**, **Rare news** | Ceremony for you, an announcement tile for everyone |
| H2 | One Spark, one more run | One Spark > **Open the court** | A goal on the wall, one throw, the next court; after a miss the best throw, your court and **Again** |
| H2 | One Spark, harder courts | One Spark > **Skip 5 courts** | "Break 6" and more. A new best of 10 or more is told to the others on the server |
| Safety | One Spark, saves from the daily court | One Spark > **Old save** | No "Best" on the wall or in the menu: the old number meant something else |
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
Lune: **98 passed, 0 failed**. `chemistry` (every reaction, all 46,656 six-element sequences end), `spark` (2,000 rows of courts: every goal can be reached; a random thrower gets to court 3.6, a thoughtful one to 8.6), `pacing`, `economy` (28 days, casual and heavy; One Spark never pays better than a duel), `sims`, `place`.

Measured by drivers on a hidden Studio at 1600 x 900, with other work on the machine:

| What | Result |
| --- | --- |
| First goal on screen | 5.4 to 8.7 s after the client starts |
| First urn chain and knockouts | 19.9 to 21.7 s |
| One Spark: a run of 6 courts with real clicks, a miss, Again, a second run | works at 1600 x 900 and on an iPhone XR profile; courts 11 to 15 too |
| One Spark: from the throw to the next goal on the wall | 1.6 to 4.1 s, depending on the chain; the new urns stand 1 s after that |
| One Spark: from a missed throw to the card | about 5 s, or at once with a click |
| One Spark: from Again to the next goal | 0.3 s |
| One Spark with two clients | same courts for both, each sees where the other is, and after a miss you watch the other play. No errors |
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
- **Mobile comfort: 6.** Built for thumbs and scaled for phones. One Spark was played on an iPhone XR profile, the fights were not.
- **D1 hook: 8.** Pacing spec holds, and One Spark has a next court after every throw.
- **D7 hook: 7.** Kiln, merchant, day 4 awakening. Nobody has lived with it for a week.
- **Originality: 9.** A one-throw puzzle that runs on the same chemistry as the brawl.

### Top 3 known gaps
1. **Not run on this build:** the fights on a phone profile, and a real person in One Spark. How far people get is so far only simulated.
2. **The mix has not been heard**, and some sounds (dash, hop, hover, forge, vortex, voyage, duel won and lost) have not been triggered by a driver.
3. **Mages are simple built figures**, and the arena's columns are plainer than the town behind them.
