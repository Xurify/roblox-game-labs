# Doppel Agents

An original social-stealth heist game for Roblox built with pure Luau simulation, procedural geometry, shared block rigs and a mobile-first HUD.

Eight spies blend into dense NPC crowds (64 normally, 88 during hourly Gala Nights) across compact two-floor maps (**The Glasshouse** and **Meridian Observatory**). Each heist lasts 6 minutes:

1. **Copy looks** from nearby NPCs to gain access to `STAFF`, `SECURITY` and `VIP` zones.
2. **Hack terminals** for intel (restricted terminals yield `+2`).
3. **Crack the vault** with 2+ intel (or the Gala Bonus Vault for a bonus mutation roll).
4. **Extract** before the 75-second countdown expires while rival spies hunt the pinged carrier.

Loud pistols panic the crowd, spike heat, wake ceiling turrets (0.6 s laser telegraph) and ping your silhouette. Gadgets (**Tranq Dart**, **Decoy Hologram**, **Tripwire**, **EMP**) use soft lock-on cones so phone and desktop controls stay native.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Controls

| Action | Keyboard / Mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move | WASD | Left Stick | Thumbstick |
| Context Action (Copy / Hack / Crack / Extract / Pickup) | `E` | `X` | `ACT` (138×68 px) |
| Sprint (builds Heat) | `Shift` (hold) | `L3` | `WALK / SPRINT` (72×60 px) |
| Gadgets (`tranq`, `decoy`, `tripwire`, `emp`) | `1` `2` `3` `4` | — | 4 buttons (64×60 px) |
| Loud Pistol | `F` | `R2` | `LOUD` (62×60 px) |
| Safehouse Hub (Wardrobe / Tailor / Rack / Trade / Agents / Weekly / Maps / Shop) | `Tab` / `B` | — | `HUB` |
| Studio Tester Panel (Studio only) | `F2` | — | `F2` |

Release movement for 2.5 s and **loiter autopilot** walks your spy with the same crowd schedule model as NPCs.

## Running & checking

- Open `build/doppel-agents.rbxl` in Roblox Studio and press **Play (F5)**.
- For multiplayer testing, use **Test > Clients and Servers** (2–4 players).
- For mobile comfort, use the **Studio Device Emulator**.
- Verify formatting, lint, strict types, Rojo build and Lune tests:

```bash
bash scripts/check.sh
```

## Architecture

- `src/shared/Config.luau`: shared tunables (no Roblox globals).
- `src/shared/Remotes.luau`: manifest of all 14 RemoteEvents (mirrored in `default.project.json`).
- `src/shared/Rig.luau`: shared procedural block rig & hats used identically by NPCs, bots and players.
- `src/shared/Sim/*`: pure Luau simulation modules (`Maps`, `Crowd`, `Heist`, `Suspicion`, `SpyBrain`, `Looks`, `Economy`, `Progression`, `Events`, `Trade`, `Rng`, `Pacing`).
- `src/server/*`: `WorldBuilder`, `Store` (pcall DataStore with in-memory fallback), `GameService` (authoritative loop + Bot Fence trading + Studio Tester Panel), `Main.server.luau`.
- `src/client/*`: `Animator` (uniform procedural limb cycle), `Effects` (`Highlight` pings + Lighting transitions), `Hud` (responsive mobile-first UI), `Main.client.luau`.
- `tests/*`: Lune specs covering signature blend & tick cost, map clearances, pacing, 28-day economy, meta/trade rules, and place smoke checks.
