# Dodgeblitz Arena

Original Roblox dodgeball brawler built as a Rojo project (`build/dodgeblitz-arena.rbxl` is generated from `src/` and `default.project.json`).

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/dodgeblitz-arena/1-title.jpg" alt=""><br>Step on court.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/dodgeblitz-arena/2-game-on.jpg" alt=""><br>Three against three. Grab a ball.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/dodgeblitz-arena/3-perfect.jpg" alt=""><br>A perfect catch turns the ball hot: throw it straight back.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/dodgeblitz-arena/4-rally.jpg" alt=""><br>Three catches in a row. The ball gets faster every time.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/dodgeblitz-arena/5-result.jpg" alt=""><br>The result names the player who got you, with one button to call them out.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/dodgeblitz-arena/6-call-out.jpg" alt=""><br>First to three settles it.</td>
</tr>
</table>

## Play it
1. Run `bash scripts/check.sh` to format-check, lint, type-check, build `build/dodgeblitz-arena.rbxl`, and run all Lune specs.
2. Double-click `games/dodgeblitz-arena/build/dodgeblitz-arena.rbxl` to open it in Roblox Studio, then press **Play (F5)**.
3. Multiplayer: **Test > Clients and Servers** (2–4 players).
4. Phone layout: **Test > Device Emulator** (all touch buttons are ≥ 56 px).

## Controls
- **Throw:** Left-click / `E` / `R2` / **THROW** button
- **Catch / Parry:** Right-click / `F` / `L2` / **CATCH** button
- **Curve / Lob cycle:** `Q` / `L1` / **STRAIGHT** button
- **Dash (with i-frames):** `LeftShift` / `B` / **DASH** button
- **Ball-Up (Cannonball):** `C` / `Y` / **BALL UP** button
- **Fake throw:** `R` / `X` / **FAKE** button
- **Pass to teammate:** `G` / `R1` / **PASS** button
- **Hub Menu:** `M` or the **CLUBHOUSE** button, or walk up to a stall (`E`)
- **Tester Panel (Studio only):** `F2` or **TEST (F2)** button

## Architecture
- `src/shared/Config.luau` — all tunables (catch windows, ball stats, bot skills, unlocks, economy, catalog, crews).
- `src/shared/Sim/` — pure Luau simulation modules tested under Lune (no Roblox globals): `Catch`, `Trajectory`, `BotBrain`, `Round`, `MatchSim`, `Economy`, `Profile`, `Progression`, `Trade`, `Crew`, `Pacing`, `Session`, `Rng`.
- `src/server/` — authoritative server: `Main`, `Ctx`, `Net`, `WorldClock`, `Arena`, `Fighters`, `Balls`, `Bots`, `Match`, `Rivals`, `Lesson`, `Meta`, `Tester`.
- `src/client/` — local FX, prediction, UI and input: `Main`, `Kit`, `Theme`, `World`, `Athlete`, `BallArt`, `Fx`, `Sound`, `Controls`, `Hud`, `Results`, `Versus`, `Menus`, `Title`, `TesterPanel`.
- `tests/` — Lune specs: `signature`, `pacing`, `economy`, `meta`, `feud`, `place`.

## Modes & Retention Hooks
- **Call them out:** the result names who got you most; one press puts them across the court for the next round. First to three wins settles it and earns their sticker for your ball.
- **Rally:** throw a catch straight back within 2 s and the ball gets faster and hotter, with the count above it.
- **3v3 Brawl** (3 min, first to 20 KOs, sudden-death overtime) and **8-player Scramble** FFA.
- **Arenas:** Neon Yard (default) and **Skyway** (moving `PrismaticConstraint` platforms over a void, unlocks Day 5).
- **Special balls:** Fuse Bomb, Snare Cage, Grav Well, Rail Sniper, Boomerang, plus Cannonball (Ball-Up ally throw).
- **Ping-tolerant netcode:** `0.10 + 0.5 × min(RTT, 0.18)` s late grace; deterministic client ghost trajectories.
- **Meta:** Sparks, level/unlock track with prestige stars, win-streak auras, rookie bracket (first 5 rounds), overnight Lockboxes, rotating 2-hour Bazaar merchant, hourly Ball Frenzy / Mutation Surge events, weekly remix + catch chest, rare ball mutations with pity timer, player-to-player + bot-bid trading (5% tax), crews with custom banners, Studio-stubbed cosmetic purchases.
