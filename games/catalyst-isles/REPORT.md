# Catalyst Isles — Prototype Report

## 1. Place File & How to Open
- **Place file:** `C:\Users\Stream\Projects\_Roblox\catalyst-isles\build\catalyst-isles.rbxl`
- **Solo playtest:** Double-click `catalyst-isles.rbxl` to open Roblox Studio, then press **Play (F5)**. Output prints `[Catalyst Isles] server ready 0.4.0` and `[Catalyst Isles] client ready 0.4.0` with zero errors.
- **Multiplayer test:** In Studio, go to **Test > Clients and Servers**, choose **2–4 Players**, and click **Start** to verify cross-player reaction assist credit, co-play `+20%` bonus, shared raids, and player-to-player relic trading.
- **Mobile test:** In Studio, open **Test > Device** (Device Emulator) and pick a phone preset (portrait or landscape) to verify the 72 px thumb cast arc, 60 px Dash button, 56 px top buttons, responsive HUD placement, and zero-aim soft lock-on.

---

## 2. 60-Second Test Script
1. **0–5 s — Spawn & immediate combat:** Press Play (F5). You spawn at the Haven-side edge of the Battlegrounds with **Cinder** (Fire) and **Rime** (Frost) equipped, facing a low-HP Rookie duelist (`Rookie <Name>`) highlighted by a golden soft-lock ring.
2. **5–15 s — Trigger elemental reactions:** Tap/click **Rime** (`RMB` / `2` / touch button) to chill the duelist (`FROST` aura), then **Cinder** (`LMB` / `1` / touch button) to detonate **MELT!** — see floating damage, glowing reaction burst, hit-stop camera kick, and a wet puddle left on the floor.
3. **15–30 s — First knockout & guaranteed win:** Finish the Rookie duelist. Expect a `KO!` burst, the **First Spark chest (+60 shards)** banner, a server announcement, and unbanked run shards appearing in the top-left cyan pill.
4. **30–45 s — Bank & spend:** Walk into a cyan **Bank Shrine** pillar in the arena (or cross the south bridge to the Haven) to bank your run shards safely (`SHARDS BANKED!`). Open **Gauntlets (`G`)** to see mastery XP, unlock thresholds, and mutation pity (`0/20`).
5. **45–60 s — Raid & Tester Panel:** Press **`F2`** (or tap **Tester** top-right) and click **Raid: Glacier**. Within seconds you enter a 4-mage co-op raid with 3 reaction-aware bot allies; notice raw hits barely scratch the boss while reactions chip its cyan **Armor** bar until **EXPOSED! 1.5x DMG** flashes and red slam telegraphs fill on the ground.

---

## 3. Retention Hook Checklist (H1–H4)

| Horizon | Hook | How to Trigger via Tester Panel (`F2`) | Expected Result |
| --- | --- | --- | --- |
| **H1 (60 s)** | Action ≤ 10 s, guaranteed win ≤ 120 s, live arena with instant bot fill | Click **Wipe Profile** (or fresh Play) | Spawns facing a 55 HP Rookie duelist + live FFA bots; first KO awards First Spark (+60 shards). |
| **H2 (Day 1)** | 65–85% end-of-session unlock progress | Play or click **+300 Renown** / check top-left bar | Island bar tracks progress % toward the next isle (e.g. Ember Atoll → Frostfen Reach); crossing threshold fires `NEW ISLAND` unlock banner + perk. |
| **H2 (Day 1)** | Rare spell mutations + server announcement + pity timer | Click **Roll Mutation** (or attune gauntlets in `G`) | Applies a mutation (`Volcanic`, `Void-Forged`, `Prismatic`, `Tempest-Born`, `Glacial Heart`, `Plaguebloom`), shows badge above cast button, emits pillar FX, and broadcasts a server-wide announcement banner. |
| **H2 (Day 1)** | Mobile-first controls & soft lock-on | Switch Studio to Device Emulator and tap Cast 1/2/Dash | Every combat button is 60–72 px; spells auto-aim at the golden soft-locked enemy. |
| **H3 (Day 7)** | 8-hour overnight Relic Forge timer | Click **Isle 2 Frostfen** + **+1000 Shards** → Haven (`H`) → **Forge (8h)** → **Start Infusion** → Tester **Finish Forge** (or **+1 Day**) → **Collect Ready Relics** | Starts 8 h countdown; skipping time flips slot to `READY TO COLLECT!` and awards a rolled relic. |
| **H3 (Day 7)** | 2-hour rotating Merchant | Open Haven (`H`) → **Merchant (2h)**, note the 4 offers → Tester **+2h Merchant** | Offer list deterministically rotates and countdown resets cleanly. |
| **H3 (Day 7)** | Co-play `+20%` bonus | Click **Toggle Co-Play** (or join with 2+ clients in Test > Clients and Servers) | Top-left shows `Co-Play +20%`; all shard, renown, and mastery XP grants scale by 1.2×. |
| **H3 (Day 7)** | Day 4–6 Awakening (3rd element slot) | Click **Set Day 4 Trial** → open **Isles & Play (`M`)** → **Start Trial** (or Tester **Run Trial** / **Unlock 3rd Slot**) | Catalyst Echo raid unlocks; clearing it (or clicking Unlock 3rd Slot) activates the 3rd circular cast button and `Slot 3` in Gauntlets. |
| **H4 (Day 28+)** | Relic trading (player-to-player + bot Exchange) | Click **Grant Relic** → Haven (`H`) → **Relics & Trade** | Sell for 60%, swap shards via Bot Relic Exchange, or send/accept atomic player offers in 2-player Test mode. |
| **H4 (Day 28+)** | Hourly Weather Bosses | Click **Boss: Storm** / **Cinder** / **Rime** / **Blight** (or **+1 Hour**) | Arena lighting & weather particles shift (Rain/Heatwave/Snow/Smog), boss spawns in Battlegrounds with reaction armor, and all contributors share shards + renown + relic. |
| **H4 (Day 28+)** | Weekly Season & Cache | Open Haven (`H`) → **Weekly & Shop** → **Claim** → Tester **+7 Days** | Featured element (1.5× XP) rotates to next season and Weekly Cache becomes claimable again. |
| **Safety** | Save / Rejoin persistence & Studio fallback | Click **Save & Rejoin** (after earning shards/islands), then **Wipe Profile** | Unloads and reloads profile from DataStore (or in-memory fallback in unpublished place) with zero errors; session counter increments and progress stays intact. |

---

## 4. Verification Output & Test Counts
Tail of `bash scripts/check.sh`:
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 4519ms (target < 5000ms)
CHECK PASSED
```
Lune test suite (`lune run tests/run catalyst-isles`): **84 passed, 0 failed**
- `tests/chemistry.spec.luau`: 67 tests — matrix completeness across all 6×6 pairs + 2 statuses + 3 core surfaces, all 60 individual reactions fired and verified, 5 headline combos (`Dragonfire`, roaming `Tornado`, `Ice` skate paths, cross-player `Freeze → Shatter → Conduct`, `Storm → Oil → Inferno`), and exhaustive termination/determinism check over all 6^6 = 46,656 6-element chains.
- `tests/pacing.spec.luau`: 4 tests — first action ≤ 10 s (4 s), first reward ≤ 120 s (32 s), max dead stretch ≤ 45 s, session-end progress 65–85% toward next island, mid-session unlock.
- `tests/economy.spec.luau`: 3 tests — 28-day casual (20 min/day) still has a next goal on day 28; heavy (2 h/day) cannot exhaust content before day 14; zero negative balances and no runaway inflation.
- `tests/sims.spec.luau`: 9 tests — 2 h merchant rotation, mutation pity timer, raid armor gate + expose window, matchmaking Elo/rookie/rubber-banding, atomic trading, bot brain primer/detonator/raid logic, hourly/weekly schedule, profile migration, Awakening & endless Rift Isles.
- `tests/place.spec.luau`: 1 comprehensive smoke test — verifies `build/catalyst-isles.rbxl` contains all 10 server modules, 7 client modules, `Config` + 13 `Sim` modules, and all 8 `RemoteEvent` instances.

---

## 5. Self-Score (1–10) & Top 3 Known Gaps

- **First-minute clarity: 9/10** — Spawning directly at the Battlegrounds edge facing a highlighted 55 HP Rookie duelist with labeled `AURA` badges overhead and a compact next-goal hint removes tutorial walls (`src/server/Modes.luau`, `src/client/HUD.luau`).
- **Game feel: 8/10** — Distinct spell geometry (cones, ground zones, arcing lightning chains, lingering clouds, ground slams), tier-scaled reaction bursts, floating `COMBO` callouts, 60 ms hit-stop camera kick, and filling red boss slam telegraphs (`src/client/FX.luau`).
- **Mobile comfort: 8/10** — 72 px right-thumb cast arc + 60 px Dash + 56 px top buttons, viewport-aware HUD repositioning so portrait phones clear the left touch thumbstick, and forgiving 70°/40-stud soft lock-on (`src/client/Controls.luau`, `src/client/HUD.luau`).
- **D1 hook: 9/10** — Verified by `tests/pacing.spec.luau`: 4 s first action, 32 s First Spark reward, 65–85% next-island progress bar at session end, server-wide mutation announcements, and protected sessions 1–5 (`src/shared/Sim/Session.luau`, `src/server/Economy.luau`).
- **D7 hook: 9/10** — 8 h overnight Relic Forge, 2 h deterministic rotating Merchant, `+20%` co-play bonus, and Day 4–6 Awakening Trial unlocking a 3rd gauntlet slot—all verifiable via Tester Panel (`src/server/Tester.luau`, `src/client/Panels.luau`).
- **Originality: 9/10** — 100% original archipelago IP, 60-reaction data-driven chemistry matrix with roaming tornadoes, ice skate paths, destructible barrels/pillars, reaction-gated boss armor, and zero BR queue friction (`src/shared/Sim/ReactionData.luau`).

### Top 3 Known Gaps
1. **No procedural SFX yet:** All combat feedback is visual and camera-driven (primitives, particles, floating callouts, hit-stop shake); adding synthesized/built-in audio cues on casts, reactions, and armor breaks would further elevate impact.
2. **Simple mage character silhouettes:** Bots and bosses are built from clean geometric primitives (robes, hoods, neon gauntlet orbs) without skeletal casting animations; player avatars use default R15 animations without custom gauntlet mesh welds.
3. **Player-to-player trade offer builder is single-relic quick-offer:** The Trade tab lets players send 1 relic for 80% shard value with one tap (mobile-friendly) and supports full Bot Relic Exchange, rather than a multi-item custom counter-offer grid.
