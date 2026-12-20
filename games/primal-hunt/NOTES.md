# Primal Hunt: working notes

Original asymmetric 4v1 monster hunt for Roblox. Revamps the core loop of a failed 2015 Steam hunter-vs-monster game
without its names, maps, characters or text.

## Craft Vocabulary (design with these)
1. **Telegraph**: every big hit (orbital strike, pounce, breath) shows a ground marker or wind-up before damage lands.
2. **Soft lock-on**: the fire button snaps to the best target inside a cone around the camera, so touch players never
   need precise aim. Weak-point crystals win ties.
3. **Hit-stop / hit-flash**: on a landed hit the target flashes (Highlight) and the camera kicks for 60 ms.
4. **Rubber-banding (comeback curve)**: the losing side gets tools that scale with the deficit: Stage 1 speed and
   stealth bursts for a hunted monster, weak-point crystals for hunters facing Stage 3.
5. **Snowball**: the failure mode of the source game. Measured by the bot-vs-bot spec (win rate 45–55%).
6. **Breadcrumbs**: glowing footprints, startled flocks and Feeding Hotspots that pull both sides together (first
   contact ≤ 45 s).
7. **Kiting**: hunters hold 25–45 studs from the monster; the monster closes with pounce.
8. **Burst window**: dome trap + stagger + evolve cocoon are the windows where hunters unload abilities.
9. **Pity timer**: mutation rolls guarantee a mutation after N dry rolls.
10. **Herding / boids**: wildlife flocks with separation, cohesion and flee steering.
11. **Threat table**: Bristleboars (fight-back wildlife) charge whoever hurt them most recently.
12. **Drop-in**: a joining player replaces a bot mid-match, so the queue is never empty.

## Name map (original IP)
- Hunter roles: Snarer (trap / dome), Mender (healer), Warden (shields + orbital strike), Striker (heavy damage).
- Monsters: Thornmaw (species 1: pounce, ember breath, burrow) and Gloomwing (species 2, day-4 unlock: glide pounce,
  shriek, veil).
- Wildlife: Mossbuck (herding grazer), Bristleboar (fights back), Skitterwing (startled flocks).
- Hub: Emberwood Lodge. Currency: Bones. Objective at Stage 3: the Beacon.

## Status
- Complete playable prototype wired end-to-end on branch `feat/primal-hunt-prototype`.
- Pure simulation layer in `src/shared/Sim` (`Engine`, `MatchSim`, `Combat`, `BotBrain`, `Economy`, `Catalog`, `Mutation`, `Trade`, `WorldClock`, `Session`, `Pacing`, `Rng`).
- Server modules in `src/server`: `World` (Emberwood Lodge + compact vertical arena + actor rigs + FX), `Store` (pcall DataStore with in-memory fallback + Tester clock/events), `MatchHost` (0.1 s `Engine` host + practice target + drop-in), `LodgeService` (economy, workshop, merchant, trophy wall, trading with solo Lodge Trader fallback, Studio Tester Panel), `Main.server`.
- Client modules in `src/client`: `Theme`, `Fx`, `Hud` (mobile-first ≥56 px buttons + 6 lodge drawers + results overlay + soft lock-on reticle), `TesterPanel` (F2 / TEST button), `Main.client`.
- Key runtime safety fixes made during verification:
  - Set `Anchored = false`, `Massless = true`, `CanCollide = false` on welded player monster rigs so monster players can move freely.
  - Replaced lowercase Vector3 `.x/.y/.z` accesses with `.X/.Y/.Z` and narrowed strict `luau-lsp` types.
  - Simplified `UDim2.new` calls to `UDim2.fromOffset`/`UDim2.fromScale` so `selene` passes with 0 errors and 0 warnings.

## Next steps (post-prototype polish)
- Tune client-side visual animation (wing flap, tail sway, footstep audio via procedural/built-in `rbxasset://`).
- Add direct player-to-player live trade request picker alongside the solo Lodge Trader fallback.
- Add directional off-screen compass arrow HUD for active Feeding Hotspot / Monster Intel ping.
