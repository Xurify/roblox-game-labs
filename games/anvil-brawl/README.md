# Anvil Brawl

Original Roblox weapon-forging physics brawler built from code (Rojo + strict Luau + Lune specs). Snap parts onto a 5x6 grid inside a Weight/Power budget, assemble physical weapons with welds, springs, chains, rockets, magnets, and storm coils, then smash waves, tiered bosses, and rivals in always-on arenas.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Play in Roblox Studio
1. Run `bash scripts/check.sh` to format-check, lint, type-check, build `build/anvil-brawl.rbxl`, and run all Lune specs.
2. Double-click `build/anvil-brawl.rbxl` to open it in Roblox Studio, then press **Play (F5)**.
3. **Multiplayer**: Test tab → **Clients and Servers** (2–4 players).
4. **Mobile**: Test tab → **Device Emulator** (landscape phone).
5. **Studio Tester Panel**: Press **F2** or tap the on-screen **TEST** button (Studio only) to skip time, grant currency/items, trigger Forge Fever / Meteor Shower, rotate the Merchant, spawn/remove bots, jump progression stages, and simulate save/reset/rejoin.

## Controls
- **Touch (Mobile-first)**: Thumb-sized (`>= 56 px`) `SWING`, `BOOST`, and `SLAM` action buttons + top-right `FORGE`, `FIGHT`, `BAG`, `SHOP` buttons and hub ProximityPrompts.
- **Mouse & Keyboard**: Left Click / `F` = Swing, `Q` / `LeftShift` = Rocket Boost, Right Click / `R` / `G` = Special (Magnet yank / Gyro whirl / Slam), `B` = Forge, `M` = Menus, `Esc` = Close panel, `F2` = Studio Tester Panel.
- **Gamepad**: `R2` / `X` = Swing, `L2` / `B` = Boost, `Y` = Special.

## Architecture
- `src/shared/Config.luau`: Single source of truth for parts, presets, budgets, XP curve, materials, mutations, bosses, events, merchant pool, royalties, and monetization stubs.
- `src/shared/Sim/*`: Pure Luau simulation modules (zero Roblox globals): `Blueprint`, `Assembler`, `Progression`, `Combat`, `Rolls`, `Events`, `Merchant`, `BotBrain`, `Royalty`, `Profile`, `Pacing`, `Session`, `Economy`, `Rng`.
- `src/server/*`: Authoritative server runtime: `World` (hub, arenas, stations, portals built from primitives), `Store` (`DataStore` with `pcall` + in-memory fallback), `Weapons` (physical assemblies with `Weld`, `PrismaticConstraint` + `SpringConstraint`, `RopeConstraint`, `Motor6D`), `Fighters` (swings, knockback, boosts, specials), `Arenas` (training dummies, always-on Wave Pit with bot squad, tiered Boss Gate with slam telegraphs, Duel Ring with 3 s bot backfill), `Systems` (meta loop, smelter, merchant, blueprint board, royalties, hourly events), `Tester` (Studio-only backend).
- `src/client/*`: Mobile-first UI and feel: `UI`, `Net`, `Fx` (swing tweens, hit-stop, camera shake, FOV kick, floating numbers, telegraphs, shockwaves), `Hud` (waypoint beam, cooldown rings, wave/boss bars, cash-out), `Forge` (snap-grid editor with socket glow, ghost guide, live `Blueprint.validate`), `Menus` (Fight, Bag/Temper/Materials/Skins, Smelter, Merchant, Blueprint Board, Store stubs), `TesterPanel`, `Input`.
- `tests/*.spec.luau`: Lune specs covering 1,000-blueprint validator/assembler fuzzing, first-session pacing, 28-day casual/heavy economy, retention systems, and built-place verification.
