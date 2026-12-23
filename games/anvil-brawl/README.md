# Anvil Brawl

Original Roblox weapon-forging physics brawler built from code (Rojo + strict Luau + Lune specs). Snap parts onto a 5x6 grid inside a Weight/Power budget, assemble physical weapons with welds, springs, chains, rockets, magnets, and storm coils, then smash waves, tiered bosses, and rivals in always-on arenas.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/anvil-brawl/1-title.jpg" alt=""><br>The forge festival on the lip of a volcano. One button lights the forge.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/anvil-brawl/2-forge.jpg" alt=""><br>The forge. Snap parts onto the grid and the hammer slams them together.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/anvil-brawl/3-pit.jpg" alt=""><br>The Pit: waves of living scrap. Cash out in time or get flattened.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/anvil-brawl/4-duel.jpg" alt=""><br>A duel with Rivet, the rival who keeps forging something better.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/anvil-brawl/5-colossus.jpg" alt=""><br>The Furnace Colossus. Get out of the pink circle, then hit back.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/anvil-brawl/6-arenas.jpg" alt=""><br>Three places to take a weapon: the Pit, the Colossus and the Duel Ring.</td>
</tr>
</table>

## Play in Roblox Studio
1. Run `bash scripts/check.sh` to format-check, lint, type-check, build `build/anvil-brawl.rbxl`, and run all Lune specs.
2. Double-click `build/anvil-brawl.rbxl` to open it in Roblox Studio, then press **Play (F5)**.
3. **Multiplayer**: Test tab → **Clients and Servers** (2–4 players).
4. **Mobile**: Test tab → **Device Emulator** (landscape phone).
5. **Studio Tester Panel**: Press **F2** or tap the on-screen **TEST** button (Studio only) to skip time, grant currency/items, trigger Forge Fever / Meteor Shower, rotate the Merchant, spawn/remove bots, jump progression stages, and simulate save/reset/rejoin.

## Controls
- **Touch**: swing, launch and special buttons at the thumb, at least 56 px. Hold launch to charge it, let go to fly.
- **Mouse and keyboard**: left click or `F` swing, hold `Shift` launch, `R` special, `B` forge, `M` menu, `C` cash out or leave, `F2` tester panel (Studio only). On a result plaque `E` is always the next thing to do.
- **Gamepad**: `R2` swing, `L2` launch, `Y` special, d-pad up forge, d-pad down cash out.

## The loop
Forge a weapon, take it into the pit, cash out or get flattened. A plaque says how far you got, what hurt you and what the next wave pays. One press puts you back in, or on the Big Bell, where the same weapon rings a height and the plaque names the part that did it. One press more opens the forge.

## Architecture
- `src/shared/Config.luau`: every number: parts, budgets, waves, bosses, bell, events, merchant, royalties.
- `src/shared/Sim/*`: pure rules without Roblox globals, all covered by Lune specs (blueprints, combat, rolls, bell, round results, pacing, economy).
- `src/server/*`: the authority. `Arenas` (pit, bosses, duels, round results), `Bell`, `Fighters`, `Weapons`, `Systems` (smelter, merchant, blueprints, events), `Store` (DataStore with an in-memory fallback), `Tester`.
- `src/client/*`: `Title`, `Hud`, `Forge`, `Menus/`, `Result` and `RoundEnd` (the plaques), `BigBell`, `Fx`, `Sound`, `TesterPanel`. `Art/` sculpts the place, smiths, creatures and weapons from parts.
- `tests/*.spec.luau`: 30 specs, including one that opens the built place.
