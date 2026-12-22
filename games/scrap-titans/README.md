# Scrap Titans

An original Roblox block-mech combat and engineering game that revamps the classic voxel-vehicle brawler loop with localized sub-assembly shearing, zero pay-to-win power tiers, instant bot-filled matchmaking, 8-player Colossus Raids, and a royalty-paying Community Blueprint Marketplace.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Core Loop
1. **Pick a starter mech in one tap** (`Scrapper`, `Longshot`, or `Bruiser`) and drop straight into a 4v4 rookie battle within seconds.
2. **Shoot joints to shear off enemy limbs**: localized damage flows through `MechGraph`; destroying a joint detaches every disconnected block as tumbling physics debris and instantaneously recomputes mass, center of mass, suspension, thrust, and active weapons.
3. **Earn Scrap, XP, Coins, and rare mutated blocks** (`Overclocked`, `Volcanic`, `Void-Forged`, `Gilded`, `Prismatic`).
4. **Build and tune on a snap grid** in your Garage Bay (with Mirror Mode, Undo, Paint, Mutated Block inventory, and instant Test Range dummies), then fight again or tackle an 8-mech **Colossus Raid**.

## Architecture
- `src/shared/Config.luau` & `src/shared/Defs.luau` — all tunables, block specs, mutations, unlocks, events, and cosmetic shop stubs.
- `src/shared/Sim/` — pure Luau simulation layer (no Roblox globals; verified directly by Lune specs):
  - `MechGraph.luau` — integer-keyed 3D voxel connectivity graph, BFS shear detection, mass/COM/weapon/propulsion recomputation (`0.086 ms` median on 300 blocks).
  - `Blueprint.luau` — snap-grid placement, mirror symmetry, safe removal, CPU budget, encoding, validation.
  - `Drive.luau` — wheel/tread/hover/walker physics tuning + Day-4 logic blocks (`Pulse Clock` overdrive, `Proximity Eye` auto-fire).
  - `Matchmaking.luau`, `BotBuilds.luau`, `Brain.luau` — CPU-tier matchmaking, rookie mercy bracket, procedural symmetric bot builds, and kiting/strafing AI.
  - `Colossus.luau` — ~300-block raid boss with severable limbs and telegraphed stomp/barrage/beam attacks.
  - `Economy.luau`, `Loot.luau`, `Market.luau`, `Calendar.luau`, `Pacing.luau`, `Profile.luau` — infinite rank curve, pity-timed salvage rolls, overnight royalty flywheel, hourly Scrapstorm/Rampage, 2h Drifting Merchant, overnight Refinery, and save migration.
- `src/server/` — authoritative server runtime (`World`, `Mechs`, `Bots`, `Matches`, `Raids`, `Builder`, `Progression`, `Events`, `Clock`, `Data`, `Net`, `FxBus`, `Session`, `Tester`, `Main.server.luau`).
- `src/client/` — mobile-first UI and custom mech camera/controls (`CameraDrive`, `Fx`, `GarageUI`, `HudUI`, `TesterUI`, `UiKit`, `Main.client.luau`).

## Build & Verify
```bash
bash scripts/check.sh
```
Runs `stylua --check`, `selene`, `rojo sourcemap`, strict `luau-lsp`, `rojo build` → `build/scrap-titans.rbxl`, and the Lune test suite (`tests/`).

## Playing in Roblox Studio
1. Open `build/scrap-titans.rbxl` in Roblox Studio and press **Play (F5)**.
2. Use **Test > Clients and Servers** (2–4 players) to test co-op bonuses and live player-to-player marketplace rentals.
3. Use Studio's **Device Emulator** (e.g. iPhone landscape) to test the touch thumbstick, soft lock-on aim assist, and tap-to-place Garage Builder.
4. Press **F2** (or tap `F2 TEST` in the top bar) to open the Studio-only **Tester Panel** and exercise every retention hook in minutes.
