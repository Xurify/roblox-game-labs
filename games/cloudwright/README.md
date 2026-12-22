# Cloudwright

Original Roblox sky-salvage co-op prototype built from pure engine primitives (zero asset IDs, free models, or toolbox items). Captain a walkable moving airship over a sea of clouds, grapple floating wrecks, bank cargo at sky docks, refit modular ship systems in the hangar, hunt Sky-Whales and Sky Leviathans, trade at the Sky Bazaar, and forge a Storm Keel to pierce the Storm Wall into the Abyssal Isles.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Play It
1. Build and verify: `bash scripts/check.sh` produces `build/cloudwright.rbxl`.
2. Double-click `build/cloudwright.rbxl` to open it in Roblox Studio, then press **Play (F5)**.
3. **Multiplayer:** Test tab → **Clients and Servers** (2–4 players; co-play crew aboard a captain's deck earns +15% per player + crew shares).
4. **Mobile:** Test tab → **Device Emulator** (every control has ≥ 56 px thumb buttons).
5. **Studio Tester Panel:** press **F2** or click the top-left **Tester [F2]** button to test every retention hook (time skips, grants, world events, bots, progression stages, leave/rejoin persistence, and 30° bank-circle deck walking).

## Controls
- **Fly (Helm Mode, active on spawn):** `W/S` throttle, `A/D` steer (banks up to 30°), `Q/Space` climb, `Z/LeftShift` dive, or bottom-left touch Helm Pad.
- **Walk & Jump on Moving Deck:** `E` (or **Walk Deck** button) steps off the helm while the ship keeps cruising; `WASD + Space` walks and jumps on deck in ship-local space.
- **Actions:** `F` Grapple salvage crate (or reel back aboard if fallen off), `X` Fire cannons, `B` Bank & repair at a Sky Dock, `H` Hangar, `M` Bazaar & Merchant, `P` Patch hull breach, `R` Recall to deck.

## Architecture
- `src/shared/Config.luau`: single source of truth for modules, zones, mutations, economy, bots, and monetization stubs.
- `src/shared/Sim/*`: pure Luau simulation modules tested in Lune (`ShipFrame`, `ShipMotion`, `ShipPredictor`, `ShipStats`, `Economy`, `Progression`, `WorldClock`, `WorldGen`, `Bazaar`, `BotBrain`, `Wallet`, `Rng`, `Pacing`, `SessionSim`).
- `src/server/*`: authoritative server (`World`, `Ships`, `Creatures`, `Bots`, `Net`, `Data`, `Build`, `Clock`, `Main.server.luau`).
- `src/client/*`: dead-reckoning & kinematic carry (`ShipCarry`), tactile FX (`Fx`), unified controls (`Input`), mobile-first UI (`Hud`), and Studio-only `TesterPanel`.
- `tests/`: Lune specs for ship-frame math (signature target), first-session pacing, 28-day economy, core systems, and built-place smoke test.
