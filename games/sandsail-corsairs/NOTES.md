# Sandsail Corsairs: working notes

## Pitch
Crew a land-sailer across a desert sea on 12–18 minute extraction voyages. Salvage derelicts, sink and
board raider skiffs, hunt the hourly Caravan Convoy, then reach an extraction beacon and hold it through a
countdown. Extracted loot banks into a permanent hangar; a wreck only costs the unbanked cargo.

## Craft Vocabulary (design terms used across the build)
1. **Heave to**: the autopilot stops alongside a derelict so the crew can salvage it. A ship
   that keeps sailing past its loot feels like a bug.
2. **Soft lock-on**: FIRE and GRAPPLE pick the best target inside a view cone, falling back to the
   nearest one. Phones never need precise aim.
3. **Telegraph**: raiders flash a red beam and a "BOARDERS!" warning 1.5 s before a boarding zip.
   Cannon volleys show a muzzle flash before they land.
4. **Hit-stop**: a melee hit freezes the attacker's camera for 60 ms, shakes it and flashes the
   target white. Cannon hits use a lighter shake.
5. **Pity timer**: a guaranteed mutation after N relic rolls without one. A **dead-stretch guard**
   also spawns a flotsam cache when nothing has happened for 30 s.
6. **Rubber-banding (threat director)**: the size of the next raider wave scales down when the hull
   is low and up when the crew is strong.
7. **Extraction countdown / hold zone**: the beacon timer only runs while the ship stays inside the
   ring. Raiders surge when it starts.
8. **Gear cap / bracket**: each sector clamps effective module tiers (Shallows: 4, Glassreach: 9), so
   veterans cannot stomp rookies with raw stats.
9. **Unbanked vs banked**: loot on the deck is at risk; loot in the hangar is permanent. The HUD
   always shows which is which.
10. **Coyote boarding**: a zip that is already in flight lands even if the target moves out of range
    mid-flight. Landing snaps to the deck, not to where the deck was.
11. **Co-play multiplier**: every extra human crewmate adds +20% to the banked haul and −10% to
    cannon reload.
12. **Almost-unlocked cliffhanger**: the HUD always shows the next Renown unlock with a progress bar.
    The first session is tuned to end near 75% of it.

## Structure
- `src/shared/Config.luau` holds every tunable. `src/shared/Sim/*` is pure logic that takes `cfg` and its
  dependencies as arguments, so Lune specs drive the same code the server runs.
- The server is authoritative. Clients send `Intent` (action + payload). The server validates the rate
  (token bucket), cooldowns, distance, ownership and voyage phase.
- Ships are unanchored, welded assemblies owned by the server's physics. AlignPosition and
  AlignOrientation follow a pure `ShipMotion` integrator. Walkable decks carry players through physics.

## Decisions
- Bots are part-built figures welded to decks, not Humanoids. They move between deck spots by
  updating weld C0 and zip between ships while anchored. This avoids humanoid physics on moving decks.
- Boarding: the server authorizes a zip, the client moves its own character (the client owns the
  character), and the server applies breach damage on its own timer.
- Cannonballs are visual-only on clients. The server resolves hits by predicting the lead and checking
  where the target actually is at impact.

## Status / next steps
Complete prototype build on `feat/sandsail-corsairs-prototype`.
- Pure Sim layer (`src/shared/Sim/*`) and 27 Lune specs pass (pacing, 28-day economy, 1,000-voyage signature targets, system invariants, built `.rbxl` smoke test).
- Server engine systems complete (`Ctx`, `Build`, `Data`, `World`, `Figures`, `Ships`, `Combat`, `Voyages`, `Events`, `Market`, `Tester`, `Main.server.luau`).
- Client UI & FX complete (`Theme`, `Fx`, `Hud`, `TesterUi`, `Main.client.luau`), mobile-first (≥56 px buttons, horizontally scrollable hub dock, centered modals, `MouseLeave` steer release, hit-stop FOV punch).
- `bash scripts/check.sh` passes cleanly (4.1 s, 0 format/lint/type/test issues) and outputs `build/sandsail-corsairs.rbxl`.
- `README.md` and `REPORT.md` written. Ready for Studio playtest.
