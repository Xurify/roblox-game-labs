# Sandsail Corsairs — Prototype Report

## 1. Place File & How to Open
- **Built place:** `C:\Users\Stream\Projects\_Roblox\sandsail-corsairs\build\sandsail-corsairs.rbxl` (115,003 bytes)
- **Play solo:** Double-click `build/sandsail-corsairs.rbxl` → Roblox Studio opens → press **Play (F5)**. Output should print `[Sandsail Corsairs] server ready 0.3.0` and `[Sandsail Corsairs] client ready 0.3.0` with zero errors.
- **Multiplayer (2–4 players):** Studio → **Test** tab → **Clients and Servers** → pick **2–4 players** → **Start**. Players can open **CREW** to board another player's walker for the +20% co-play haul bonus.
- **Mobile check:** Studio → **Test** tab → **Device Emulator** → choose an iPhone / Android phone profile. Every action and hub button is ≥ 56 px; the bottom hub dock scrolls horizontally on narrow screens.

## 2. 60-Second Test Script
1. Press **Play (F5)**. You spawn in **Driftport** beside the compass spire, hub buildings, seasonal leaderboard, and bot sailors. Top bar shows Scrap, Sun Cores, Raw Glass, Gear score, Renown progress bar, and Caravan Convoy timer.
2. After 1.5 s, the large **`SET SAIL`** button pulses gold at the bottom-center. Tap **`SET SAIL`** (or press `E` at the Sector Chart).
3. Your dressed sand-walker teleports with bot crewmates into **Shallow Dunes (Cap T4)** with **Autopilot ON** steering toward Derelict 1 and its glowing golden crate beams.
4. Use the arrow keys or bottom-left touch pad to steer manually (notice legs stride faster with speed and autopilot switches off), then tap **`AUTO ON`** / press `H` to heave to beside the derelict.
5. Tap **`LOOT`** (or walk close and trigger `E`) to salvage crates. Unbanked cargo increments in the amber HUD pill.
6. Around minute 1:10 (or immediately via `F2 TEST` → **`Spawn Raider`**), a raider skiff circles and flashes cannonballs. Press `F` / **`FIRE`** for soft lock-on volleys, **`GRAPPLE`** / `G` to zip onto the enemy deck (coyote snap), and **`STRIKE`** / `Q` to repel boarders with hit-stop.
7. Press **`F2`** → **`Open Beacon`** → sail into the green ring (autopilot routes straight to it) and hold through the countdown. Or hit **`Extract Now`** to see the **Haul Reveal** banking loot into your permanent hangar and displaying the next Renown unlock progress bar.

## 3. Retention Hook Checklist (Tester Panel: `F2` or `F2 TEST` button)
| Hook | How to trigger in Tester Panel | Expected result |
| --- | --- | --- |
| **H1: First 60s action & win** | Fresh start (`Rookie (D1)`), tap `SET SAIL`, then `Spawn Raider` or wait 70s for maiden scout | Player acts within 10s with zero reading; bot crew fills empty seats instantly; maiden scout grants fast first win. |
| **H2: Session length & cliffhanger** | `Extract Now` after looting crates | **Haul Reveal** banks loot and displays Renown XP progress bar toward next unlock (`tests/pacing.spec.luau`: median 0.71). |
| **H2: Rare mutations (server-wide)** | `Roll Mutation` | Forces pity mutation roll (`Sunforged` / `Glassborn` / `Mirage` / `Stormcalled` / `Duneheart`) and broadcasts gold announcement banner. |
| **H2: Safe loss (no hangar loss)** | Loot crates, then `Force Wreck` | Wreck screen shows unbanked cargo lost and confirms ship + all hangar items/tiers/relics are 100% safe. |
| **H3: Overnight refinery timer** | Open `REFINE` → start smelting (`+10 Glass` if needed) → `F2` → **`+1 Day`** → `REFINE` | 8h batch flips to **`READY!`** with **`CLAIM`** granting +5 Sun Cores. |
| **H3: 2h rotating merchant** | Open `MERCH`, note offers & timer → `F2` → **`+1 Hour`** twice | Merchant stock rotates deterministically to a new window with fresh Core bundles, Glass, Relics, Cosmetics, or Mirage Charm. |
| **H3: Co-play bonus** | Test > Clients and Servers (2 players) → `CREW` → `JOIN` | +20% haul multiplier and faster cannon reloads apply; bot count shrinks to match open slots. |
| **H3: Day 4–6 layer (Deep Ergs + Vault)** | `End (D6/R7)` → `Sail Deep` → `Vault Dungeon` | Unlocks Deep Ergs (uncapped, sandstorms) and teleports into the Buried City Vault with 6 glowing Guardians and 4 rich Vault Crates. |
| **H4: Crew Trading Post** | `Seed Market` → open `TRADE` | Escrowed bot relic listings appear immediately; player can buy, list own relics, or cancel back to hangar. |
| **H4: Hourly Caravan Convoy** | `Caravan` (or `+1 Hour`) | Spawns boss Caravan Convoy + escorts, announces globally, lights `CONVOY LIVE!` chip. |
| **H4: Glass Rain & Sandstorm** | `Glass Rain` / `Sandstorm` | Tweens atmosphere haze/color; Glass Rain sets 3x mutation odds; Sandstorm deals hull damage outside beacon hold ring. |
| **H4: Weekly bounty & season board** | `Complete Bounty` → open `BOUNTY` | Progress maxes out, claims reward cosmetic, announces completion; Driftport SurfaceGui board ranks players + rival bots. |
| **Persistence / Rejoin** | `Grant +1k Scrap` → `Save & Rejoin` | Saves profile, wipes in-memory copy, reloads from store/fallback; scrap, gear, relics, and timers persist intact. |
| **Monetization stubs** | Open `SHOP` → `TRY FREE` | Grants Extra Hangar Bay / Gilded Sails / Cheer Emote / Voyage Pass free in Studio (disabled notice in live). |

## 4. `check.sh` Output & Test Counts
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 4119ms (target < 5000ms)
CHECK PASSED
```
Lune test summary (`lune run tests/run sandsail-corsairs`):
```text
    casual d28: gear 66, renown 13, glassreach, next upgrade 6403 scrap
    heavy maxes all modules on day 19
    heavy income/voyage d7 4358 -> d28 11317 (x2.6), d28 bank 29114
    casual income/voyage d7 4332 -> d28 4301 (x1.0), d28 bank 3989
    longest gap across 40 sessions: 28s
    end progress median 0.71 (p25 0.67, p75 0.75), renown 3 -> next: Glassreach Charter
    median voyage 817s (13.6 min)
    rookie extraction rate 0.642 over 1000 voyages
    extraction solo 0.66, crew of 3 0.79
tests: 27 passed, 0 failed
```

## 5. Self-Score (1–10)
- **First-minute clarity — 8/10:** Pulsing `SET SAIL` button within 1.5 s, autopilot engages immediately, golden crate beams read from afar, zero tutorial wall (`src/client/Hud.luau`).
- **Game feel — 8/10:** Ballistic arcs, muzzle flashes, screen shake, 60 ms hit-stop FOV punch, `Motor6D` leg stride scaled to ship speed, boarding zip coyote snap, red telegraph beam (`src/client/Fx.luau`, `src/server/Systems/Combat.luau`).
- **Mobile comfort — 8/10:** Every action/nav button is ≥ 56 px, horizontally scrollable hub dock for narrow phones, soft lock-on `FIRE`, one-tap `LOOT` & `AUTO ON/OFF` (`src/client/Hud.luau`).
- **D1 hook — 9/10:** Signature pacing passes cleanly (13.6 min median, 64.2% rookie extract, 28 s max gap, 0.71 unlock cliffhanger, pity-protected rare mutations with global announcements).
- **D7 hook — 8/10:** Deterministic 2h rotating merchant, 8h overnight refinery with Pass slot, +20% co-play crew bonus, and Day 4+ Deep Ergs + Buried City Vault dungeon (`src/server/Systems/Market.luau`, `src/server/Systems/Voyages.luau`).
- **Originality — 8/10:** Sun-baked desert land-walker extraction loop combining walkable moving decks, bot-filled solo crews, gear-capped sectors, and zero-wipe hangar safety with pure engine primitives.

### Top 3 Known Gaps
1. **Live Studio playtest not yet executed in this headless sandbox:** All 27 Lune tests and strict `luau-lsp` checks pass, including `.rbxl` structure verification, but visual polish (camera framing, terrain height variations around dock ramps, particle density) should be sanity-checked directly in Roblox Studio.
2. **Audio effects absent:** Per prototype constraints no external asset IDs are used; adding built-in `rbxasset://` cannon/wind/bell sounds would elevate combat and beacon immersion.
3. **Cross-server trading & leaderboard persistence:** The Trading Post escrow and seasonal leaderboard work seamlessly within a server (with bot liquidity and `DataStoreService` profile persistence); full multi-server sync via `MessagingService` / `OrderedDataStore` is stubbed for single-place Studio play.
