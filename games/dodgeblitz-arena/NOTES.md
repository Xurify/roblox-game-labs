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
- Client modules in `src/client`: `Main`, `Kit/*` (Screen, Motion, Icons, Paint, Stage, Mesh, Sfx), `Theme`, `Images`, `World/*`, `Athlete`, `BallArt`, `Cam`, `Controls`, `Fx`, `Sound`, `Hud/*`, `Results`, `Versus`, `Menus` + `Menu/*`, `Title`, `TesterPanel`.
- `Rivals` (server) owns the loop's per-player tallies and feud; `Sim/Feud` holds its rules.
- Ball flights are deterministic quadratic Béziers (`Sim/Trajectory`) stamped in server time. Clients render local ghosts from the Fx event, so motion is smooth with no part replication. The server resolves hits from the same curve.
- Remotes and the GameState folder live in `default.project.json`, so they exist before any script runs.

## Art direction
Sports poster and streetwear: coral #FF5A4D against teal #12C8C0, off-white #FFF6EA, navy #141B34, gold #FFB52E, violet #6B4C9A. Montserrat Black Italic plus Permanent Marker. Slanted plates, brush strokes, halftone, stickers and tape. Never a generic rounded panel. One instruction at a time.

## The loop: call them out
- **Trigger:** a round ends. **Question:** who got me, and can I get them back?
- **Truth:** a poster of the player who got you most, how often and from which side. "SO CLOSE!" only for a margin of 2 or less.
- **Number:** wins in a row or longest rally, whichever is worth saying, always with the next mark. A new best gets a stamp; an ended run shows the best, never a loss stamp.
- **Next thing:** one button, CALL OUT JUNO. The rival is put on the other team, walks out under a spotlight, and the versus poster shows the feud. First to three keeps a sticker for the ball. The rival's skill never changes.
- **Exit:** press nothing and the plaza opens after 8 s. If every human presses, the next round starts within 4 s.
- **Moment loop:** a catch thrown back within 2 s is a rally. The count rides over the ball, which gets faster, brighter and louder.
- **Away:** the feud is saved and painted on the court wall. Nothing is said about rivals, bests or returns until one round has been finished.

## Sound
- `Sound.luau` routes game events to the lead's `Kit/Sfx.luau` v2 (do not edit that or `Kit/SoundSheet.luau`). Materials: rubber, wood floor, packed hall, buzzer, boom-bap at about 92 bpm.
- The crowd bed follows ball speed and how close the score is. A perfect catch ducks everything for 120 ms, then glove, rising third, crowd.
- **Spec exception:** `tests/place.spec.luau` bans asset ids everywhere, except that the script named `Sfx` may hold the bare `rbxassetid://` prefix, because it builds ids from `SoundSheet`. It still fails if digits follow the prefix, and it requires the sheet to say `id = 0, musicId = 0`. Filling in the sheet will fail this spec on purpose.

## Lessons
- The rally count failed twice as a BillboardGui (it had a size but never drew). It is now a screen-space label in `BallArt.count`; do not go back.
- Portraits must pose through `Athlete.still`, or they get caught mid-fall.
- New balls sit at the world origin for a frame or two before they reach a hand.
- Callouts live in one lane, 11% to 24% of the screen height (`Hud/Callout`). News and the line under the clock step aside through `Callout.changed`. The middle belongs to the game.
- Size a burst in pixels, once (`pixels` in `Fx`). A cap in studs broke every time, because the zoom punch follows the hit. A star opens behind the body.
- A slow-motion replay of the best knockout was half built and taken out on 2026-12-22: it recorded every fighter on every frame and made the results 3 s longer. Copy: `_Roblox/.agent/wip-20261222-2058/dodgeblitz-arena.patch`.
- In the first match both teams wear the clubhouse yellow for 2 to 3 s (busy PC) while their kits are built. `Athlete.preload` exists but nothing calls it.

## Status
- check.sh passes, 47 specs pass.
- The feud loop (results name a rival, call them out, versus card, next round) was played for two rounds with real input. Numbers are in REPORT.md section 4.
- Sound: 34 cues seen in the play logs across runs. Nobody has listened to them.
- Phone (iPhone XR in the rig): the coach strip covered THROW, so it now sits between the ammo plate and the buttons (`Coach.place`). Two players were not run on the last code.
- The Roblox thumbstick and jump button show behind the results poster on phones. `GuiService.TouchControlsEnabled` could hide them, but check that movement comes back in the next round.

## Next steps
- Somebody has to listen to the mix; so far only the play log has been checked.
- The heated trail looks blocky when the ball is close to the camera.
- Play a feud through to three wins with real input, not with the Tester.
