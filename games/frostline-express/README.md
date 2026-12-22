# Frostline Express

An original Roblox social-deduction survival game set aboard a snowbound five-car train. Eight crew members (two secret traitors) fight to reach **Aurora Terminal** in 10–12 minutes across 4 scavenging stops, station hearings, forensic clue tracking, and anti-random-kill mutiny rules.

This folder is the source of truth (Rojo project). `build/frostline-express.rbxl` is built from it.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Play it
1. Run `bash scripts/check.sh` to format, lint, typecheck, build `build/frostline-express.rbxl`, and run all Lune specs.
2. Double-click `build/frostline-express.rbxl` to open it in Roblox Studio, then press **Play (F5)**.
3. Multiplayer: **Test > Clients and Servers** (2–4 players).
4. Phone layout: **Test > Device Emulator**.

## Controls
| Action | PC | Gamepad | Touch |
| --- | --- | --- | --- |
| Work, search, open doors | Hold `E` | `X` | Hold the prompt |
| Your role's skill | `Q` | `Y` | Button on your ticket |
| Strike | `F` | `B` | Strike |
| Signal the crew | `P` | D-pad up | Signal |
| Hang a red lamp (after you are voted off) | `1` to `7` | | Tap a portrait |
| Same crew, next train | `E` or `Enter` | `A` | Tap the red sign |
| Casebook | `M` or `Tab` | D-pad right | Casebook |
| Depot (passport, merchant, loom, locker, swap post, settings) | `H` | D-pad left | Depot |
| Tester Panel, Studio only | `F2` | | Tab on the right edge |

The title waits for you and boards by itself after 60 s.

## What's inside
- `src/shared/Config.luau` — all tunables (match balance, roles, catalog, mutations, economy, weekly bulletin, Studio shop stubs).
- `src/shared/Sim/` — pure Luau simulation (`Match`, `BotBrain`, `Meta`, `Pacing`, `Rng`), zero Roblox globals.
- `src/shared/Net.luau` — remote names, ping kinds, job labels, car names.
- `src/server/` — `World` (code-built train, platform, depot), `Rigs` (bot crew + coat/cosmetic dressing), `Profiles` (DataStore with memory fallback), `MetaService` (economy, loom, merchant, mutations, trading, pass, weekly), `MatchService` (authoritative match loop + clues + witness radius), `TesterService` (Studio-only tester commands).
- `src/client/World/`: the train, the land that slides past, the stations and the crew. `src/client/Art/` holds the code that sculpts every mesh.
- `src/client/UI/`: one file per screen (title, ticket reveal, HUD, casebook, vote, scenes, gazette, depot, tester) and `Sounds`, the whole score.
- `src/client/Kit/`: shared mesh, motion and sound tools.
- `tests/` — Lune specs for voyage balance (1,000+ sims), pacing, 28-day economy, and built-place smoke checks.

See [REPORT.md](REPORT.md) for the 60-second test script, retention hook checklist, check output, and self-score.
