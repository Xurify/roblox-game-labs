# Dodgeblitz Arena: working notes

## Craft Vocabulary (design against these)
1. **Telegraph**: a 0.1 s wind-up glow before every throw, and a red ring on the target, so catches are readable on a phone.
2. **Catch window / late grace**: a press up to 300 ms early, or `0.10 + 0.5 × min(RTT, 0.18)` s late, still catches. Perfect window ±70 ms.
3. **Whiff lockout**: a press that catches nothing locks catch for 0.55 s, so spamming and biting on fakes are punished.
4. **Soft lock-on**: auto-target the enemy with the best distance × camera-angle score; throws curve toward it without aiming.
5. **Lead / dodge read**: balls aim at 60% of the target's predicted travel, so walking gets hit but a dash (with i-frames) dodges.
6. **Hit-stop**: a 60 ms freeze of the ball, plus camera kick, on every hit and catch.
7. **Rubber-banding**: warmup bots stop scoring when the rookie team falls behind, and a fresh joiner goes to the leading team.
8. **Rookie bracket**: the first 5 rounds face rookie bots (slow reactions, 25% catch), and perks are capped.
9. **Pity timer**: a mutation is guaranteed after 80 ball spawns without one.
10. **Hot potato**: a Fuse Bomb keeps burning after a catch, so passing and catching it is a risk.
11. **Rally**: a catch while holding a ball parries it back, and a perfect catch charges the next throw.
12. **Overtime / sudden death**: if the score is tied at 3:00, the next KO wins, with a 30 s cap.

## Name mapping (original IP)
- The source game's "ball up" move is our **Cannonball** (curl up so a teammate can throw you; a hit KOs).
- Its free-for-all mode is our **Scramble** (8-player FFA).
- Special balls: Fuse Bomb (bomb), Snare Cage (cage), Grav Well (gravity), Rail Sniper (sniper) and Boomerang.
- Currency: **Sparks**. Crew banners, lockboxes and the Bazaar merchant are our own.

## Architecture
- `src/shared/Config.luau` holds every tunable. `src/shared/Sim/*` holds the pure logic; Lune tests it.
- Server modules in `src/server`:
  - `State`: registries and remotes;
  - `Arena`: world build;
  - `Combat`: balls, flights, catches, KOs;
  - `Bots`: rigs and AI driven by `Sim/BotBrain`;
  - `Match`: the round loop;
  - `Profiles`: data and meta;
  - `Tester`.
- Client modules in `src/client`: `Ui`, `Hud`, `Controls`, `Fx`, `TesterPanel`.
- Ball flights are deterministic quadratic Béziers (`Sim/Trajectory`) stamped in server time. Clients render local ghosts from the Fx event, so motion is smooth with no part replication. The server resolves hits from the same curve.
- Remotes and the GameState folder live in `default.project.json`, so they exist before any script runs.

## Status
Playable prototype complete and passing `bash scripts/check.sh` (3081 ms, 38/38 Lune tests).
- `src/shared/Config.luau` + `src/shared/Sim/*`: catch netcode, Bézier trajectories, bot brain, round rules, economy, progression, profile, trade, crew, pacing & session models.
- `src/server/*`: `Main`, `Ctx` (typed hooks), `Net`, `WorldClock`, `Arena` (Hub, Neon Yard, Skyway), `Fighters`, `Balls`, `Bots`, `Match`, `Meta`, `Tester`.
- `src/client/*`: `Main`, `Ui`, `Fx` (ghost balls, lock-on, hit-stop, bot animation), `Controls` (≥ 56 px mobile buttons + KB/M/gamepad), `Hud`, `Menus`, `TesterPanel`.
- `build/dodgeblitz-arena.rbxl`, `README.md`, and `REPORT.md` generated.

## Next steps (after first Studio playtest)
- Tune Skyway `PrismaticConstraint` servo speed and bot gap-jumping feel if needed.
- Add synthesized / built-in hit, catch, parry, and KO sound cues.
- Collapse top HUD bar for narrow portrait viewports (< 520 px wide).
