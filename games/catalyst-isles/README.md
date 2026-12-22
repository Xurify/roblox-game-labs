# Catalyst Isles

An original Roblox elemental-gauntlet battlegrounds and co-op raid prototype built around a data-driven Elemental Chemistry Engine.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Core Loop
1. **Burn the green urn.** You land facing it. It sets off its neighbours and the first rivals with it.
2. **Chain reactions.** Six elements (`Fire`, `Frost`, `Storm`, `Toxic`, `Wind`, `Stone`) react with auras on rivals and with the ground (`Water`, `Oil`, `Grass`, `Ice`, `Burning`, `Mud`, `Miasma`). Every link rings one note higher.
3. **Bank.** Take your shards to a shrine. A porcelain slate shows your longest chain, your best and the next mark, and its button leads on to One Spark. Only unbanked shards are ever at risk.
4. **One Spark.** A courtyard of urns, new each UTC day and the same for everyone. One throw: how many break? Three counted tries, then practice. The board is small enough that the game knows how every opening would have gone.
5. **Raids and ranked duels.** Bots fill empty places. Boss armor breaks through reactions; raw damage does 10%.

## Controls
- **Touch (mobile-first):** Left thumbstick moves; right-hand 72 px circular buttons cast Slot 1, Slot 2, Slot 3 (Awakened), and Dash (60 px). Soft lock-on (70° forward cone, 40-stud range) auto-targets enemies — no precision aim needed.
- **Keyboard & Mouse:** `LMB` / `Q` / `1` = Slot 1, `RMB` / `E` / `2` = Slot 2, `R` / `3` = Slot 3, `Shift` / `F` = Dash, `Tab` = Menu, `G` = Gauntlets, `M` = Isles & Modes, `H` = Haven & Shop, `F2` = Studio Tester Panel.
- **Gamepad:** `R2`/`X` = Slot 1, `L2`/`Y` = Slot 2, `R1` = Slot 3, `B` = Dash, `Select` = Menu.

## Architecture
- `src/shared/Config.luau` — Single source of truth for gauntlets, islands, rewards, raids, weather bosses, mutations, merchant, forge, and monetization stubs.
- `src/shared/Sim/` — Pure Luau simulation modules (zero Roblox globals): `ReactionData` (60 data-driven reactions), `Chemistry` (deterministic terminating chain resolver), `Progression`, `Profile`, `Session`, `Pacing`, `Merchant`, `Mutations`, `BotBrain`, `Matchmaking`, `Trading`, `Schedule`, `Raid`, `Spark` (the daily court and its solver).
- `src/server/` — Authoritative server runtime: `World` (destructible arena tiles/props, Haven hub, terrain ocean), `Combat`, `Bots`, `Modes` (Battlegrounds FFA, 1v1/2v2/3v3 Ranked, Co-op Raids, Awakening Trial, Hourly Weather Boss), `Economy`, `PlayerData` (`pcall`-wrapped DataStore with in-memory fallback), `Clock`, `Net`, `Tester`.
- `src/client/` — `Title`, `OneSpark`, `Slates`, `Audio`, `Scenery`, `Theme`, `FX` (primitives-only spell visuals, reaction bursts, hit-stop camera kick, telegraphs, overhead HP/aura/armor bars, soft-lock highlight), `Controls`, `HUD`, `Panels`, `TesterPanel` (Studio-only).

## Build & Verify
```bash
export PATH="$HOME/.rokit/bin:$PATH"
bash scripts/check.sh
```
Runs `stylua`, `selene`, `rojo sourcemap`, strict `luau-lsp`, `rojo build` (`build/catalyst-isles.rbxl`), and the Lune tests (`tests/`).
