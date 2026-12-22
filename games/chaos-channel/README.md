# Chaos Channel

An original Roblox TV-studio survival showdown prototype. Ten contestants compete in a shrinking
studio arena for 5–7 minutes while an eleventh seat—the **Show Director**—spends a recharging
Chaos Energy budget on arena-wide events. Eliminated players become the studio audience and vote
on free Audience Pick events. Between episodes, everyone hangs out in the **Green Room** hub.

Built strictly from code and engine primitives (zero asset IDs, free models, or toolbox items).

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Open and Play

1. Double-click `C:\Users\Stream\Projects\_Roblox\chaos-channel\build\chaos-channel.rbxl` to open in Roblox Studio.
2. Press **Play (F5)** for solo play. Bots fill every empty contestant slot and act as the Show Director (`Mx. Volt`) when no human takes the seat.
3. Use **Test > Clients and Servers** (2–4 players) to test multiplayer fights, human Director queuing, audience voting, and player-to-player outfit trading.
4. Use the **Device Emulator** (Studio > Test tab) to verify mobile touch buttons (≥ 56 px) and text legibility.
5. Press **F2** (or tap **TEST [F2]**) in Studio to open the Tester Panel and verify every H1–H4 retention hook.

## Controls

| Action | Touch (Mobile) | Keyboard / Mouse | Gamepad |
| --- | --- | --- | --- |
| Swing Axe | `AXE` button (82 px) | `LMB` | `R2` |
| Shoot Bow | `BOW` button (66 px) | `RMB` or `Q` | `L2` |
| Use Medkit | `MED` button (60 px) | `F` | `X` |
| Place Trap | `TRAP` button (60 px) | `T` | `Y` |
| Craft Bow / Sharp Axe / Trap / Medkit | Craft strip (58 px) | `1` / `2` / `3` / `4` | — |
| Hub Stations | Quick bar buttons / walk up & tap prompt | `E` at booth or click quick bar | `X` prompt |
| Tester Panel (Studio only) | `TEST [F2]` button | `F2` | — |

## Architecture

- `src/shared/Config.luau` — all tunables (match pacing, zone schedule, weapons, crafting, Director events & perks, mutations, merchant, workshop, weekly challenges, shop stubs).
- `src/shared/Sim/*` — pure Luau modules (no Roblox globals), covered by Lune specs:
  - `Rng`, `Zone`, `Director`, `DirectorAI`, `BotBrain`, `MatchSim`, `Pacing`, `Economy`, `Progression`, `Mutations`, `Schedule`, `Profile`, `Trade`, `Workshop`, `RateLimit`, `Votes`.
- `src/server/*` — authoritative game server:
  - `Main.server.luau`, `Clock`, `Net` (rate-limited intent validation), `Data` (`pcall`-wrapped DataStore with in-memory fallback), `World` (Green Room hub, Sunset Backlot & Glowshroom Marsh arenas, lighting), `Rig` (block-rig bots, outfits, mutation FX, gear), `Meta` (crates, Prop Cart, Workshop, trading + bot trader Fennel, weekly/daily, Director queue, shop stubs), `Match` (state machine, combat, zone, Director AI, Audience Votes), `Tester` (Studio-only hooks).
- `src/client/*` — mobile-first UI & zero-network FX:
  - `Main.client.luau`, `Ui`, `Hud`, `Controls`, `Fx` (client-side glowing footprints, limb swing, prismatic hue cycling, hit-stop flash + camera kick, toasts/banners), `Panels`, `DirectorView`, `Tester`.

## Development Checks

```bash
export PATH="$HOME/.rokit/bin:$PATH"
stylua src tests
bash scripts/check.sh
```

Runs `stylua --check`, `selene`, `rojo sourcemap`, strict `luau-lsp analyze`, `rojo build`, and `lune run tests/run chaos-channel`.
