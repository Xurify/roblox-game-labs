# Scrap Titans: working notes

## Craft Vocabulary (design against these)
1. **Sub-assembly shear**: cutting a joint block drops everything no longer connected to the Pilot Core as one physics chunk.
2. **Center-of-mass drift**: suspension forces live on the propulsion blocks themselves, so losing the left wheels makes the left side sag and drag.
3. **CPU budget (power tier)**: every block costs CPU; mech CPU picks the matchmaking tier. Tiers are earned, never sold.
4. **Hit-confirm / hit-stop**: hitmarker, block flash, damage number and a short camera kick on every hit; a heavier kick on a shear.
5. **Telegraph**: every Colossus attack shows a red ring or beam line 1.2–1.6 s before it lands.
6. **Soft lock-on (aim assist)**: on touch and gamepad, aim snaps toward the nearest enemy inside a 7° cone.
7. **Rubber-banding / mercy**: rookie-bracket enemies aim worse and back off while a new player trails.
8. **Pity timer**: a guaranteed mutation after N dry salvage rolls.
9. **Time-to-kill (TTK)**: tuned so a starter vs starter fight lasts about 6–10 s.
10. **Kiting / strafing**: bots hold a preferred range per weapon and circle-strafe instead of ramming.
11. **Mirror symmetry**: builder mirror mode places across the X=0 plane.
12. **Royalty flywheel**: published blueprints earn coins whenever anyone (or a bot renter) deploys them.

## Design decisions
- No Humanoid characters (`CharacterAutoLoads=false`). The player *is* the mech; custom camera, virtual stick and buttons.
- Server owns all mech physics; clients send intents (move, aim point, fire, boost) at ≤20 Hz.
- Block grid: 2-stud cells for mechs, 4-stud cells for the Colossus. Packed integer cell keys.
- Economy kept to three clear things: **XP → Rank → new blocks (free)**, **Scrap → CPU upgrades**, **Coins → rentals, merchant, paint**. Mutated blocks are rare inventory items.

## Status (complete)
- Pure Sim layer + 26 passing Lune specs (`mechgraph` 0.086 ms median on 300 blocks, `pacing` 75% next unlock, `economy` 28-day casual/heavy sim, `systems`, `place`).
- Full server runtime (`World`, `Mechs`, `Bots`, `Matches`, `Raids`, `Builder`, `Progression`, `Events`, `Clock`, `Data`, `Net`, `FxBus`, `Session`, `Tester`, `Main`).
- Full mobile-first client runtime (`UiKit`, `Fx`, `CameraDrive`, `GarageUI`, `HudUI`, `TesterUI`, `Main`).
- `build/scrap-titans.rbxl`, `README.md`, and `REPORT.md` generated and verified with `bash scripts/check.sh`.
