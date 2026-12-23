# Catalyst Isles

An original Roblox elemental-gauntlet battlegrounds and co-op raid prototype built around a data-driven Elemental Chemistry Engine.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md). Why it works this way: [docs/decisions.md](docs/decisions.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/catalyst-isles/1-title.jpg" alt=""><br>The title drifts over the sea towards the island observatory.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/catalyst-isles/2-first-throw.jpg" alt=""><br>The first thing you do: burn the green urn under the light.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/catalyst-isles/3-chain.jpg" alt=""><br>Fire meets toxic gas: Dragonfire, four links long.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/catalyst-isles/4-steam-burst.jpg" alt=""><br>Frost meets fire: a Steam Burst, four links long.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/catalyst-isles/5-meltwater.jpg" alt=""><br>The ground takes part too: ice, water, oil and grass all react.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/catalyst-isles/6-bank.jpg" alt=""><br>Walk your shards to a shrine to keep them. The slate shows your longest chain.</td>
</tr>
</table>

## Core Loop
**A first visit starts calm.** Until you have banked once (or six minutes have passed) the town holds only the urns with their three rivals, then one weak rookie at a time. Nobody else can hurt you. After that first bank up to three rivals land, one by one; from the second visit on it is the full free-for-all.

1. **Burn the green urn.** You land facing it. It sets off its neighbours and the first rivals with it.
2. **Chain reactions.** Six elements (`Fire`, `Frost`, `Storm`, `Toxic`, `Wind`, `Stone`) react with auras on rivals and with the ground (`Water`, `Oil`, `Grass`, `Ice`, `Burning`, `Mud`, `Miasma`). Every link rings one note higher.
3. **Pour both.** Every reaction drops a gold bead into the dish between your flasks. Eight beads fill it. Then `C` (or a tap on the lit dish) sends both flasks up at once: they circle, drag the crowd in and land as one blast that throws everyone near it. Rivals can do it too, and a pink circle shows where to get out of.
4. **Bank.** Take your shards to a shrine. A porcelain slate shows your longest chain, your best and the next mark, and its button leads on to One Spark. Only unbanked shards are ever at risk.
5. **One Spark.** A courtyard with twelve urns and a goal on the wall, like "Break 5". You get one throw. Reach the goal and new urns rise for the next court; miss it and you see the best throw there was, and start again. How many courts can you reach? Every run is different, and every goal can be reached: the game plays out all 24 throws first.
6. **Raids and ranked duels.** Bots fill empty places. Boss armor breaks through reactions; raw damage does 10%.

## Controls
- **Touch (mobile-first):** Left thumbstick moves; right-hand 72 px circular buttons cast Slot 1, Slot 2, Slot 3 (Awakened), and Dash (60 px). A fourth, golden button appears when the dish is full. Soft lock-on (70° forward cone, 40-stud range) auto-targets enemies — no precision aim needed.
- **Keyboard & Mouse:** `LMB` / `Q` / `1` = Slot 1, `RMB` / `E` / `2` = Slot 2, `R` / `3` = Slot 3, `Shift` / `F` = Dash, `C` = pour both flasks, `Tab` = Menu, `G` = Gauntlets, `M` = Isles & Modes, `H` = Haven & Shop, `F2` = Studio Tester Panel.
- **Gamepad:** `R2`/`X` = Slot 1, `L2`/`Y` = Slot 2, `R1` = Slot 3, `L1` = pour both, `B` = Dash, `Select` = Menu.

## Architecture
- `src/shared/Config.luau` — Single source of truth for gauntlets, islands, rewards, raids, weather bosses, mutations, merchant, forge, and monetization stubs.
- `src/shared/Sim/` — Pure Luau simulation modules (zero Roblox globals): `ReactionData` (60 data-driven reactions), `Chemistry` (deterministic terminating chain resolver), `Progression`, `Profile`, `Session`, `Pacing`, `Merchant`, `Mutations`, `BotBrain`, `Matchmaking`, `Trading`, `Schedule`, `Raid`, `Catalyst` (how the dish fills), `Spark` (the row of courts, its goals and its solver).
- `src/server/` — Authoritative server runtime: `World` (destructible arena tiles/props, Haven hub, terrain ocean), `Combat`, `Bots`, `Modes` (Battlegrounds FFA, 1v1/2v2/3v3 Ranked, Co-op Raids, Awakening Trial, Hourly Weather Boss), `Economy`, `PlayerData` (`pcall`-wrapped DataStore with in-memory fallback), `Clock`, `Net`, `Tester`.
- `src/client/` — `Title`, `OneSpark`, `Slates`, `Audio`, `Scenery`, `Theme`, `FX` (primitives-only spell visuals, reaction bursts, hit-stop camera kick, telegraphs, overhead HP/aura/armor bars, soft-lock highlight), `Controls`, `HUD`, `Panels`, `TesterPanel` (Studio-only).

## Build & Verify
```bash
export PATH="$HOME/.rokit/bin:$PATH"
bash scripts/check.sh
```
Runs `stylua`, `selene`, `rojo sourcemap`, strict `luau-lsp`, `rojo build` (`build/catalyst-isles.rbxl`), and the Lune tests (`tests/`).
