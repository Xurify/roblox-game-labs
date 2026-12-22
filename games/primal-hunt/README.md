# Primal Hunt

Original asymmetric 4v1 monster hunt for Roblox (built with Rojo from code and engine primitives only). Revamps the core loop of an abandoned asymmetric hunting game without its names, maps, characters, audio, or text.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Play it
1. Build (already built at `build/primal-hunt.rbxl`): `bash scripts/check.sh`
2. Double-click `build/primal-hunt.rbxl` to open it in Roblox Studio, then press **Play (F5)**.
3. **Multiplayer**: Test tab > **Clients and Servers** (2–4+ players). Bots fill every empty slot instantly.
4. **Phone**: Test tab > **Device emulator**. All action buttons are at least 56 px for thumb play.

## Core loop & retention features
- **4v1 Hunt (plus 2v8 Chaos Mode every 4th match)**: Snarer (Dome), Mender (Heal), Warden (Shield + Orbital Strike), and Striker (Guard) hunt **Thornmaw** or **Gloomwing** (day-4 unlock) across a compact vertical biome.
- **Fast first contact (≤ 45 s)**: glowing footprints, startled Skitterwing flocks, rotating Feeding Hotspots, and vertical perches.
- **Comeback curves**: Stage 1 monster stealth bursts and fast traversal; Stage 3 monster exposes 3 destructible weak-point crystals that stagger and deal bonus damage through armor.
- **Emberwood Lodge hub**: Practice Target (instant action in < 4 s), physical 10-slot Trophy Wall with mutation lighting, 3 Workshop Curing Benches (Quick / Overnight timers + Infusion Bones sink), 2-hour rotating Merchant, Rank-4 Trading Post (atomic cosmetic & trophy swaps with Lodge Trader fallback for solo testing), and Weekly Contracts.
- **Hourly World Events**: Blood Moon (`:00`, faster evolution + 3× mutation odds + crimson atmosphere) and Stampede (`:30`, extra wildlife herds).
- **Studio Tester Panel (F2 or TEST button)**: time skip, currency/item/Volcanic trophy grants, event triggers, bot spawn/remove, progression/stage jumps, and save/reset/load rejoin simulation.

## Controls
- **Touch**: Roblox left thumbstick to move; right-side `FIRE`/`CLAW`, `JET`/`EAT`, `AB1`, `AB2`, `BURROW`/`EVOLVE`.
- **Keyboard & mouse**: WASD to move, `LMB`/`F` fire or claw, `Shift` jetpack or eat, `Q` primary ability, `E` secondary ability (Orbital / Breath), `R` burrow/evolve, `F2` Tester Panel.
- **Gamepad**: `R2` fire/claw, `L2` jetpack/eat, `X` primary ability, `Y` secondary ability, `B` burrow/evolve.

## Develop
- Tools come from rokit (`~/.rokit/bin`): `rojo`, `lune`, `selene`, `stylua`, `luau-lsp`.
- `bash scripts/check.sh` runs format, lint, sourcemap, strict types, Rojo build, and all Lune specs.
- `src/shared/Sim` holds pure Roblox-free logic; `src/server` runs the authoritative server; `src/client` runs mobile-first HUD, input, FX, and Tester Panel.
- Optional live sync: `rojo serve`, plus the Rojo Studio plugin.
