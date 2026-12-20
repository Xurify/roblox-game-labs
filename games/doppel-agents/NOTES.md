# Doppel Agents: working notes

## Craft Vocabulary (design with these)
1. **Blend-in**: a spy is safe only while its movement statistics match the crowd (speed, pause length, pause share).
2. **Tell**: any observable that separates a spy from an NPC: sprinting, trespassing, gadget flashes, standing still too long.
3. **Heat (suspicion)**: a 0–100 meter that tells accumulate into; at 100 the spy is *exposed*.
4. **Exposure ping**: a short, always-on-top silhouette shown to every spy. The punishment for loud play.
5. **Telegraph**: every threat warns before it lands: turrets spin up 0.6 s, the vault crack hums, the extract countdown pulses.
6. **Soft lock-on**: gadgets pick the best target in a forward cone; no precise aim needed on a phone.
7. **Schedule**: NPCs follow role routines (guests drift between public rooms, staff serve, security patrols); a heist-time "toast" shifts crowds.
8. **Loiter autopilot**: when a spy releases the stick, it walks the same schedule model as NPCs, leashed to its room.
9. **Extraction pressure**: a short countdown after the vault cracks that forces the carrier to move and everyone else to hunt.
10. **Rubber-banding / rookie bracket**: bots go easy on a player's first heists (slower cracks, no targeting the rookie).
11. **Pity timer**: a guaranteed disguise mutation after N copies without one.
12. **Unbanked loot**: intel carried in a heist is the only thing a spy can lose; outfits and ranks are never at risk.

## Core loop (6-minute heist, 8 spies, 60+ NPCs)
- Spawn straight into the running heist in a random guest disguise (drop-in; never a queue).
- Copy looks from NPCs (tap ACT near anyone) to enter staff / security / VIP zones.
- Hack terminals (hold ACT) for intel. Restricted terminals pay double.
- Vault opens when the server banks enough intel or at the vault deadline. Crack it (hold) while carrying ≥ 2 intel.
- The carrier extracts at one of two points before a 75 s countdown runs out. Everyone else hunts the pinged carrier.
- Loud pistol = turrets + exposure ping. Silent gadgets (tranq, tripwire, decoy, EMP) win fights.
- Results → 20 s Safehouse intermission (merchant, wardrobe, decrypt rack, trades) → next heist.

## Retention map
- H1: act in ≤ 10 s (copy look prompt), first intel ≈ 35 s, Rank 2 before 2:00 (guaranteed first-intel bonus + rookie outfit).
- H2: 3 heists ≈ 19 min; ranks unlock gadgets/agents; mutations announced server-wide.
- H3: Decrypt Rack overnight timers (6–12 h), Tailor merchant rotates every 2 h, Crew bonus (+20 %), day-4 layer = Meridian Observatory map + agent Moth (long-range mimic).
- H4: outfit trading (players and bot fences), hourly Gala Night (more NPCs + bonus vault + 3× mutation), weekly Dossier contracts with a Saturday reset.

## Architecture
- `src/shared/Sim/*`: pure logic (Rng, Maps, NavGraph, Crowd, Suspicion, Heist, Progression, Economy, Events, Trade, Looks, SpyBrain, Session).
- `src/server/Services/*`: Roblox runtime wrappers; server authoritative.
- `src/client/*`: HUD, input, procedural limb animation (same for NPCs, bots, players), loiter autopilot, tester panel.
- Players spawn as a code-built StarterCharacter that uses the same rig as NPCs; an empty `Animate` override keeps animation identical.

## Status
- Pure Sim layer, layout clearance spec, signature blend/tick spec, pacing spec, 28-day economy spec, meta/trade spec complete (`194ee28`).
- Full Roblox runtime complete (`7b90f93`): procedural `WorldBuilder` (Glasshouse, Observatory, Safehouse), shared `Rig`, `Store` (pcall DataStore + memory fallback + time offset), authoritative `GameService` (crowd 64/88, 8-spy bots, soft lock-on gadgets, loud pistol/turrets, loiter autopilot, Bot Fence + P2P trading, Studio Tester Panel), uniform procedural `Animator`, `Effects` (`Highlight` pings + Lighting), responsive mobile-first `Hud` (>= 56 px buttons), and extended `tests/place.spec.luau` verifying all scripts and 14 RemoteEvents.
- `bash scripts/check.sh` passes in ~4.8 s (0 errors, 0 warnings, 35/35 Lune tests passing). `README.md` and `REPORT.md` written.
- Next optional polish after human Studio Play (F5): tune stair slope smoothness, camera framing/lighting brightness, add built-in `rbxasset://` SFX, and add a subtle directional arrow to the nearest objective.
