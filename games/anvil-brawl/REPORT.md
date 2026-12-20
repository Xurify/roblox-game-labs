# Anvil Brawl — Prototype Report

## 1. Place File & How to Open
- **Absolute path:** `C:\Users\Stream\Projects\_Roblox\anvil-brawl\build\anvil-brawl.rbxl`
- **Solo play:** Double-click `build\anvil-brawl.rbxl` → Roblox Studio opens → press **Play (F5)**. Confirm Output prints `[Anvil Brawl] server ready 0.4.0` and `[Anvil Brawl] client ready 0.4.0` with zero errors.
- **Multiplayer (2–4 players):** Studio **Test** tab → **Clients and Servers** → start a Local Server with 2–4 Players.
- **Mobile:** Studio **Test** tab → **Device Emulator** (e.g., iPhone / landscape phone) → verify every button is thumb-sized (`>= 56 px`) and readable.

## 2. 60-Second Test Script
1. **Spawn (0–5 s):** You spawn in the Forge Hub holding a **Scrap Stick** with three **Training Dummies** directly ahead and a live objective prompt (`Tap SWING near a dummy: smash 3 training dummies`).
2. **First action (5–15 s):** Walk up to the dummies and tap **SWING** (or Left Click / `F`). You should see a wind-up + strike tween, 60 ms hit-stop, camera kick, floating damage numbers, and scrap/XP popups. Smashing 3 dummies triggers the `TRAINING COMPLETE!` splash and aims a golden waypoint beam at the **Anvil**.
3. **Rocket Hammer forge (15–40 s):** Walk to the Anvil (press `E` or tap **FORGE**). The Forge opens with glowing blue snap sockets and a pulsing gold ghost guide walking you through the 4-part **Rocket Hammer** (`Haft` → `Haft` → `Hammer Head` → `Rocket`). Tap the pulsing cells, watch the live Weight (`11 / 14`) and Power (`3 / 5`) bars stay green, then tap **FORGE IT!**. You should see `ROCKET HAMMER FORGED!` and your character now holds a physical Rocket Hammer with a glowing flame nozzle.
4. **Boost + Wave Pit (40–60 s):** Tap **BOOST** (or `Q`) to rocket-dash forward with an FOV kick and ember burst. Step onto the orange **Wave Pit** portal pad (or tap **FIGHT → ENTER WAVE PIT**). Two bot allies (`[BOT] ...`) join your squad immediately so the arena is never empty, Wave 1 Scrap Golems spawn, and clearing Wave 1 pops `FIRST WAVE CLEARED!` with unbanked loot shown on the green **CASH OUT** button.

## 3. Retention Hook Checklist (H1–H4 via Studio Tester Panel)
Open the Studio Tester Panel with **F2** or the on-screen **TEST** button.

| Horizon | Hook | How to trigger with Tester Panel | Expected result |
|---|---|---|---|
| **H1** | First action <= 10 s, win <= 2 min, live squad | Click **New Player (Lv1 D1)**, smash 3 dummies, follow ghost guide in Forge, enter Wave Pit | Action in < 10 s; Rocket Hammer built in 4 placements; 2 bot allies spawn instantly in Wave Pit; Duel Ring spawns a bot rival after 3 s |
| **H2** | Session ends ~75% to next unlock (Lv 6, 77% in pacing spec) | Play Wave Pit / use **+500 XP** & **Skip Current Wave** | Top-left XP bar fills smoothly, level-up splash announces new unlocked parts and higher Weight/Power budget |
| **H2** | Variable rare rolls + server shouts + 20-roll pity | Click **+500 Scrap**, **Prime Pity (19/20)**, then open **BAG** and tap **TEMPER** | Guaranteed rare mutation (`VOLCANIC` / `VOID-FORGED` / `STARFORGED`) rolls with splash, server-wide announcement banner, and glowing particles on weapon head |
| **H3** | Overnight Smelter timer (8–12 h) | Click **Grant Ores/Mats/Skins**, walk to **Smelter** (`E`), smelt **Ember Ore**, then click **+8 Hours (Smelt)** or **Finish Smelt Now** | Smelt completes, unlocks **Magmasteel** material with toast notification, equippable in **BAG** |
| **H3** | 2-hour rotating Merchant | Walk to **Merchant** (`E`), note 3 items + countdown, click **Rotate Merchant** (or **+1 Hour** twice) | Merchant stock rotates deterministically to a new shelf; buying deducts scrap and grants item |
| **H3** | Co-play bonus | Start **Test > Clients and Servers** (2+ players) and enter Wave Pit together | Scrap/XP gains scale up by `+25%` per extra human (up to `1.75x`) |
| **H3** | Day 4–6 mechanical layer + boss tier | Click **Day 4 Layer (Lv10)** (or **+1 Day** x3 + **+500 XP**), open **FORGE** and **FIGHT** | **Storm Coil** (chain-lightning arcs) & **Gyro Core** (360° whirl special) unlock in Forge; **Tier 2 Void Warden** boss opens in Fight menu |
| **H4** | Blueprint sharing + royalties | Click **Bot Royalty Tick** (auto-publishes equipped build if needed) or walk to **Blueprint Board** (`E`), publish, then click **Bot Royalty Tick** | Blueprint appears on Board; bot rentals trigger `💰 [BOT] ... rented your ... +6 scrap` toasts and advance daily royalty cap |
| **H4** | Hourly Forge Fever & Meteor Shower | Click **Forge Fever (2x)** and **Meteor Shower** | Top banner switches to `🔥 FORGE FEVER` (2x scrap & 2x rare temper odds) / `☄ METEOR SHOWER` with glowing ore shards falling around the hub to collect |
| **H4** | Weekly modifier & chest | Click **Next Weekly Mod**, then walk to **Weekly Chest** (`E`) | Weekly modifier rotates (e.g., Rocket Week → Heavy Metal Week); claiming chest grants `+300 scrap` + `1 Temper Catalyst` |
| **Core** | Persistence / Rejoin | Click **Save Profile**, change state or click **Reset (Unsaved)**, then **Simulate Rejoin** | Profile saves to DataStore/memory fallback, clears, reloads cleanly, and applies offline royalties/smelt |
| **Core** | Monetization stubs (no P2W) | Open **SHOP → STORE** tab, tap **+1 Blueprint Slot** or a **Material Skin** | Immediately grants slot/cosmetic skin in Studio; never sells stats/power |

## 4. Verification Output (`scripts/check.sh`) & Test Counts
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 4026ms (target < 5000ms)
CHECK PASSED
```
Lune test runner (`lune run tests/run anvil-brawl`): **18 passed, 0 failed** across 5 spec suites:
- `tests/blueprint.spec.luau` (4 tests): 1,000-blueprint validator/assembler fuzz (`within=445 over=155 unbuildable=400 accepted=445`), Rocket Hammer preset (`4 <= 6` placements, Lv 1 valid, >= 2x starter DPS, every placement on a snap socket), Day 4 storm lock/unlock, payload sanitization.
- `tests/pacing.spec.luau` (4 tests): first action `<= 10 s`, first reward `<= 120 s`, Rocket Hammer forged `<= 75 s` & first Wave Pit kill `<= 120 s`, longest dead stretch `18.8 s <= 45 s`, 18-minute session ends at Lv 6 (`77%` to next unlock, inside `65–85%`).
- `tests/economy.spec.luau` (4 tests): casual Day 28 at Lv 25 with active goal (`"Lv 34: Star Sovereign fight"`), heavy player finishes no earlier than Day 26 (`>= Day 14`), no negative balances or runaway inflation, steady weekly progression.
- `tests/systems.spec.luau` (5 tests): 20-roll pity timer, Forge Fever 2x rare odds & Catalyst common-skip, hourly Forge Fever / 2 h Merchant / 7-day Weekly rotation, BotBrain decisions, Royalty daily cap + Profile sanitization & offline smelt.
- `tests/place.spec.luau` (1 test): deserializes `build/anvil-brawl.rbxl` and confirms all 14 `Shared.Sim` modules, `Config`, `Remotes.Intent`/`Push`, 10 server modules, and 9 client modules exist.

## 5. Self-Score (1–10) & Known Gaps
- **First-minute clarity: 9/10** — Spawn faces training dummies with immediate swing prompt, golden waypoint beam guides to the Anvil, and the pulsing ghost guide builds a 4-part Rocket Hammer without any tutorial wall (`src/client/Hud.luau`, `src/client/Forge.luau`).
- **Game feel: 8/10** — Physical weapon joints (`Weld`, `PrismaticConstraint` + `SpringConstraint`, `RopeConstraint`) pair with 3-phase swing tweens, 60 ms hit-stop, camera shake, FOV punch, rocket boost impulses, and boss slam telegraphs (`src/server/Weapons.luau`, `src/client/Fx.luau`).
- **Mobile comfort: 8/10** — Thumb-sized `>= 56 px` buttons everywhere, landscape-adapted sideways 5x6 Forge grid, wrapping button rows in menus, and touch/mouse/keyboard/gamepad parity (`src/client/UI.luau`, `src/client/Forge.luau`, `src/client/Menus.luau`).
- **D1 hook: 9/10** — Pacing spec verifies 18-min first session lands at `77%` toward next unlock (`tests/pacing.spec.luau`), with server-announced rare mutations, 20-roll pity, and instant bot-filled co-op queues (`src/server/Systems.luau`, `src/server/Arenas.luau`).
- **D7 hook: 9/10** — Overnight 8–12 h Smelter, 2 h rotating Merchant, co-play scrap/XP multiplier, and Day 4 Storm Coil / Gyro Core + Void Warden boss tier are all wired and testable (`src/server/Systems.luau`, `src/client/TesterPanel.luau`).
- **Originality: 8/10** — Original Forge Hub, 9 physical part types, exotic smelted materials, hourly Forge Fever + Meteor Shower, and Blueprint Board with bot-simulated royalties (`src/shared/Config.luau`, `src/server/World.luau`).

### Top 3 Known Gaps
1. **No procedural sound effects yet:** Hit-stop, swings, boosts, and rare mutation announcements are visual/haptic only; synthesized/built-in Roblox audio cues (`Sound` instances) would amplify impact feedback.
2. **No 3D preview viewport inside the Forge modal:** The Forge shows a clear color-coded 5x6 snap grid with live stats and equips the 3D weapon immediately on save, but lacks a rotating live `ViewportFrame` preview of the assembled weapon inside the editor.
3. **Station proximity required for remote Smelter/Merchant/Board actions:** Opening `SMELT`, `SHOP`, or `BOARD` from the top-right HUD away from the hub station displays live status/stock, while committing an action asks the player to walk up to that station (preventing remote exploitation, though a "Teleport to station" shortcut in the hub could reduce walk friction).
