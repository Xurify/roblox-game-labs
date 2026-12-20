# Prop Panic: working notes

## Pitch
Night falls in Willow House. Four enchanted objects ("props") hide from one Collector.
Props wind brass Wind-up Keys (5 s each); every key brings dawn 15 s closer and pays coins.
The Collector must box every prop before dawn. Rounds are capped at 4 minutes.

## Craft Vocabulary (design terms used across code and tuning)
1. **Tell**: the visible cue a hidden prop leaks (wobble when moving, sparkle while winding a key, taunt noise).
2. **Telegraph**: a warning before a threat lands (radar pulse warns props 1 s early; bot hunter shows "?" before it swings).
3. **Whiff penalty**: a hunter swing that hits a real object or decoy costs time (slow or stun), so guessing has a price.
4. **Soft lock-on**: a tag without a precise target snaps to the closest object inside a short cone, for touch players.
5. **Hit-stop**: a 0.12 s freeze plus burst on a successful tag, so every catch feels heavy.
6. **Heartbeat Radar**: the anti-stall pulse; in the last 60 s the hunter sees jittered pings of every free prop.
7. **Rubber-banding**: the clock shrinks as props score, and the radar sharpens late, so both sides stay in the fight.
8. **Pity timer**: rare-form rolls get a guaranteed hit after N dry disguises; rookies get a gentler bot hunter.
9. **Rookie bracket**: sessions 1-5 face a bot hunter with weaker memory and slower swings.
10. **Line of sight (LOS)**: bot props only move when no hunter can see them; bot hunters only notice movement they can see.
11. **Noise ping**: keys, taunts, abilities and rattles emit noise that the bot hunter investigates.
12. **Juice**: particles, shakes, pops and toasts that make each action readable without words.

## Architecture
- `src/shared/Config.luau`: every tunable (round, balance, economy, catalog, events).
- `src/shared/Sim/*`: pure logic, Lune-tested. RoundSim (signature), Economy, Progression, Mutations,
  Merchant, Trade, HunterBrain, PropBrain, Events, Session, Rng, Profile.
- `src/server/*`: authoritative services (World build, Round, Actors/Disguise, Bots, Data, Shop, Trade, Tester).
- `src/client/*`: HUD, touch controls, camera lock, tester panel, shop/trade UI, effects.
- Remotes are declared in `default.project.json` so they exist in the built place.

## Decisions
- Props have 2 hearts: the first tag exposes and boosts them; the second boxes them. Less frustration than one-hit.
- Boxed props can Rattle (shake a random object as a fake tell) and be rescued at the Toy Box (3 s channel).
- Skins only show in the hub, on taunts and at round end, so cosmetics never hurt hiding (and never help).
- Rare forms ("Golden Teapot") do show in-round: risk/reward, 2x coins but you shine. Re-disguise to drop it.
- Time skips use a global server clock offset (`Clock`), so merchant, crates, day layers and events all move together.

## Status
- Server runtime complete (`Actors`, `Combat`, `Abilities`, `Bots`, `Round`, `Shop`, `Tester`, `Main`).
- Replaced Studio-only `GetDebugId` in `Bots.luau` with a weak-key Lua Instance ID table.
- Fixed `setCharacterHidden` in `Actors.luau` to avoid allocating a dummy Folder per descendant.
- Mobile-first client complete (`Theme`, `Effects`, `Panels`, `TesterUI`, `Main`).
- Extended `tests/place.spec.luau` to assert all server, client, shared scripts and remotes.
- `bash scripts/check.sh`: CHECK PASSED (34/34 tests, 0 lint warnings, 0 type errors, `build/prop-panic.rbxl` built).
- `README.md` and `REPORT.md` written.
