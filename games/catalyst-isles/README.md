# Catalyst Isles

An original Roblox elemental-gauntlet battlegrounds and co-op raid prototype built around a data-driven Elemental Chemistry Engine.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Core Loop
1. **Drop in and fight within 5 s** — Spawn at the edge of the live Battlegrounds with two starter gauntlets (**Cinder** / Fire cone and **Rime** / Frost zone) facing a rookie duelist.
2. **Chain elemental reactions** — Combine six elements (`Fire`, `Frost`, `Storm`, `Toxic`, `Wind`, `Stone`) across target auras (`Frozen`, `Wet`) and arena surfaces (`Water`, `Oil`, `Grass`, `Ice`, `Burning`, `Mud`, `Miasma`). Cross-player combos share assist credit and shards.
3. **Bank & spend shards** — Bank run shards at arena **Bank Shrines** or by crossing the bridge into the **Haven** hub (only unbanked run shards are ever at risk). Spend shards on mastery attunements, new gauntlets, the rotating Merchant, and 8-hour Relic Forge infusions.
4. **Run co-op Boss Raids & Ranked Duels** — Bots fill empty slots within seconds. Raid and Weather Boss armor only breaks through elemental reactions (raw damage deals 10%).

## Controls
- **Touch (mobile-first):** Left thumbstick moves; right-hand 72 px circular buttons cast Slot 1, Slot 2, Slot 3 (Awakened), and Dash (60 px). Soft lock-on (70° forward cone, 40-stud range) auto-targets enemies — no precision aim needed.
- **Keyboard & Mouse:** `LMB` / `Q` / `1` = Slot 1, `RMB` / `E` / `2` = Slot 2, `R` / `3` = Slot 3, `Shift` / `F` = Dash, `G` = Gauntlets, `M` = Isles & Modes, `H` = Haven & Shop, `F2` = Studio Tester Panel.
- **Gamepad:** `R2`/`X` = Slot 1, `L2`/`Y` = Slot 2, `R1` = Slot 3, `B` = Dash.

## Architecture
- `src/shared/Config.luau` — Single source of truth for gauntlets, islands, rewards, raids, weather bosses, mutations, merchant, forge, and monetization stubs.
- `src/shared/Sim/` — Pure Luau simulation modules (zero Roblox globals): `ReactionData` (60 data-driven reactions), `Chemistry` (deterministic terminating chain resolver), `Progression`, `Profile`, `Session`, `Pacing`, `Merchant`, `Mutations`, `BotBrain`, `Matchmaking`, `Trading`, `Schedule`, `Raid`.
- `src/server/` — Authoritative server runtime: `World` (destructible arena tiles/props, Haven hub, terrain ocean), `Combat`, `Bots`, `Modes` (Battlegrounds FFA, 1v1/2v2/3v3 Ranked, Co-op Raids, Awakening Trial, Hourly Weather Boss), `Economy`, `PlayerData` (`pcall`-wrapped DataStore with in-memory fallback), `Clock`, `Net`, `Tester`.
- `src/client/` — `Theme`, `FX` (primitives-only spell visuals, reaction bursts, hit-stop camera kick, telegraphs, overhead HP/aura/armor bars, soft-lock highlight), `Controls`, `HUD`, `Panels`, `TesterPanel` (Studio-only).

## Build & Verify
```bash
export PATH="$HOME/.rokit/bin:$PATH"
bash scripts/check.sh
```
Runs `stylua`, `selene`, `rojo sourcemap`, strict `luau-lsp`, `rojo build` (`build/catalyst-isles.rbxl`), and all 84 Lune tests (`tests/`).
