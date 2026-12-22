# Sandsail Corsairs

An original Roblox extraction prototype built from code (`rojo` + `luau-lsp` + `lune`). Crew a sand-walker across desert seas on 12–18 minute voyages, salvage derelicts, sink and board raider skiffs, hunt the hourly Caravan Convoy, then hold an extraction beacon to bank loot into your permanent hangar.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Core Design
- **Never lose your ship or hangar**: Only unbanked deck cargo is ever at risk. No offline raids, no wipes.
- **Gear-bracketed sectors**: Shallow Dunes (Cap T4, rookie bracket, PvE only), Glassreach (Cap T9, Sun Cores), and Deep Ergs (uncapped, day 4+, sandstorms + Buried City Vault dungeon).
- **Walkable moving decks**: Unanchored welded assemblies driven by `AlignPosition`/`AlignOrientation` from the pure `ShipMotion` integrator, with `Motor6D` walker legs animated on the client.
- **Solo-first + co-play bonus**: Bot crewmates fill empty stations automatically (passive cannon fire, defending against raider boarders). Human crewmates grant +20% haul bonus and faster reloads.
- **Mobile-first controls**: Large thumb-sized touch buttons (≥ 56 px) for steering, autopilot toggle, `FIRE` (soft lock-on), `STRIKE` (melee + hit-stop), `GRAPPLE`, `BREACH` (R3+), `LOOT`, and `RECALL`. Keyboard & gamepad shortcuts also work.

## Structure
- `src/shared/Config.luau`: single source of truth for all economy, pacing, combat, sector, and event tunables.
- `src/shared/Sim/*`: pure Luau simulation modules (zero Roblox globals) tested directly in Lune (`Rng`, `Economy`, `Loot`, `Hangar`, `Director`, `ShipMotion`, `Voyage`, `Campaign`, `Pacing`, `Merchant`, `Clock`, `Trading`, `Season`, `RateLimit`).
- `src/server/Main.server.luau` + `src/server/Systems/*`: server-authoritative game loop (`Ctx`, `Build`, `Data`, `World`, `Figures`, `Ships`, `Combat`, `Voyages`, `Events`, `Market`, `Tester`).
- `src/client/Main.client.luau` + `src/client/*`: UI, VFX, animations, and Studio-only Tester Panel (`Theme`, `Fx`, `Hud`, `TesterUi`).
- `tests/`: Lune specs covering pacing, 28-day economy, 1,000-voyage signature targets, system invariants, and built `.rbxl` place smoke test.

## Controls
| Action | Touch | Keyboard / Mouse | Gamepad |
| --- | --- | --- | --- |
| Steer helm | Bottom-left arrows | Arrow keys | — |
| Toggle autopilot | `AUTO ON/OFF` | `H` | — |
| Fire cannons | `FIRE` | `F` | `R2` |
| Melee strike | `STRIKE` | `Q` / Left Click | `X` |
| Grapple board | `GRAPPLE` | `G` | — |
| Breach Pod (R3+) | `BREACH` | `B` | — |
| Salvage nearby crate | `LOOT` | `E` prompt | `X` prompt |
| Cheer emote | — | `C` | — |
| Tester Panel (Studio only) | `F2 TEST` | `F2` | — |
| Close modal | `✕` | `Esc` | — |

## Build & Verify
```bash
export PATH="$HOME/.rokit/bin:$PATH"
stylua src tests
bash scripts/check.sh
```
Outputs `build/sandsail-corsairs.rbxl`. Open it in Roblox Studio and press Play (F5).

See [REPORT.md](REPORT.md) for the test script, retention checklist, check output, and self-score.
