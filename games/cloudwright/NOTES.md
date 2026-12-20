# Cloudwright: working notes

## Pitch
Sky-salvage co-op. You captain a walkable airship over a sea of clouds: grapple floating wrecks, bank cargo at sky docks, refit in the hangar, then push through stormier altitudes until you can pierce the Storm Wall into the Abyssal Isles.

## Craft Vocabulary (design terms used in this build)
1. **Ship-local frame**: every passenger, crewmate and breach lives in the ship's coordinate frame; world position is `shipPose * local`. Nothing on deck is simulated in world space.
2. **Kinematic carry**: each frame the client moves its character by `newPose * oldPose:Inverse()` and rotates its velocity by the same delta, so the deck is an inertial floor.
3. **Dead reckoning with error decay**: clients replay the server's ship integrator from the last snapshot to "now", then bleed the correction off over ~120 ms instead of snapping.
4. **Telegraph**: leviathan lunges and storm-wall shoves glow/rumble 1.5 s before they land.
5. **Hit-stop and screen punch**: crate catches and cannon hits freeze motion for 60 ms and kick the camera.
6. **Pity timer**: a mutation is guaranteed after N mutation-less crates; Storm Surge shortens N.
7. **Rubber-banding (soft)**: rival salvagers slow down when they are far ahead of a new captain on the same wreck.
8. **Rookie bracket**: captains below rank 5 never meet PvP, and hostile creatures deal half damage to them.
9. **Soft gate / time gate**: the Storm Wall needs a Storm Keel, which needs 4 daily Storm Charts plus an overnight forge.
10. **Run loot vs banked loot**: only cargo in the hold is ever at risk; ships, modules and gleam are permanent.
11. **Coyote grace**: you stay attached to your ship for 1.5 s after leaving the deck, so jumps and short grapples land on the moving ship.
12. **Session cliffhanger**: the progress bar is tuned so a typical session ends ~75% toward the next rank unlock.

## Architecture
- `src/shared/Sim/*` pure logic, tested in Lune: Xform (rigid transforms matching `CFrame.fromEulerAnglesYXZ`), ShipMotion (integrator), ShipFrame (carry, attach), ShipPredictor (client dead reckoning), ShipStats (modules -> handling), Economy, Progression, WorldClock, Merchant, Trade, BotBrain, SessionSim (pacing/economy simulations).
- Ships are **anchored assemblies**: an anchored `Root` part with every hull part welded to it. The server integrates ShipMotion and pivots `Root` each Heartbeat (server raycasts, cannonballs and bots stay exact). It broadcasts a 10 Hz snapshot (state + controls + server time).
- Clients re-pose every ship each PreRender and PreSimulation from ShipPredictor, so replication never shows a 20 Hz stutter. Because the deck is anchored and CFrame-driven, the Humanoid sees zero floor velocity, and the client carry is the only thing moving the character with the ship.
- Passengers report `(shipId, localCFrame)` at 15 Hz over an UnreliableRemoteEvent. The server validates (distance/speed) and republishes as character attributes. Other clients draw remote passengers at `theirPredictedPose * local`, so latency never makes crewmates float off the deck.
- Crew bots are welded to the ship root; walking = changing the weld's C0, so they cannot drift by construction.

## Status / next steps
See git log. Update this section at handoff.
