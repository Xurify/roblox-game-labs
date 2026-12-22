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
| Interact / Jobs / Clues | `E` (ProximityPrompt) | `X` | Tap prompt |
| Role Ability | `Q` | `Y` | `ABILITY` button |
| Strike (3 hits KO) | `F` | `B` | `STRIKE` button |
| Ping Wheel | `P` | `DPad Up` | `PING` button |
| Crew Manifest & Clues | `M` / `Tab` | `DPad Right` | `CREW & CLUES` |
| Depot Hub (Menus) | `H` | `DPad Left` | `HUB` button |
| Studio Tester Panel | `F2` | — | `TEST F2` button |

## What's inside
- `src/shared/Config.luau` — all tunables (match balance, roles, catalog, mutations, economy, weekly bulletin, Studio shop stubs).
- `src/shared/Sim/` — pure Luau simulation (`Match`, `BotBrain`, `Meta`, `Pacing`, `Rng`), zero Roblox globals.
- `src/shared/Net.luau` — remote names, ping kinds, job labels, car names.
- `src/server/` — `World` (code-built train, platform, depot), `Rigs` (bot crew + coat/cosmetic dressing), `Profiles` (DataStore with memory fallback), `MetaService` (economy, loom, merchant, mutations, trading, pass, weekly), `MatchService` (authoritative match loop + clues + witness radius), `TesterService` (Studio-only tester commands).
- `src/client/` — `Scenery` (scrolling taiga, blizzard, Aurora ribbons, train rumble), `UI` (mobile-first HUD, manifest, hearing vote, ping wheel, depot hub, results, tester panel).
- `tests/` — Lune specs for voyage balance (1,000+ sims), pacing, 28-day economy, and built-place smoke checks.

See [REPORT.md](REPORT.md) for the 60-second test script, retention hook checklist, check output, and self-score.
