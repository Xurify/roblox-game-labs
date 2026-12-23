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

## Art direction: a toy box sewn by hand
- The whole house is a doll's house for toys: felt, stitched cloth, painted wood, rounded corners. The Collector is huge.
- Palette: plum night, honey lamplight, coral for danger and the one main button, leaf for safe, cream paper to read on.
- Type: a round display face for titles and numbers, a handwritten face for anything somebody would have written by hand.
- UI is cloth: ribbons, tabs, paper pages, a sewing box for the results, a felt album for the menu. Smallest text is 18 px at 1080p.
- Every toy has eyes. They blink, look at the Collector and shut when he is close.
- Sound: clockwork, music box and tin, all from `Kit/Sfx` recipes in `src/client/Sound.luau`. Props speak in their own voice.

## The loop: the closest shave
- **Trigger:** the lamps go down and you have a few seconds to become something.
- **Question:** how close did he come? You cannot see it while you hide.
- **Truth:** a photo drops onto the sewing box and develops. It is his view at the nearest moment, with you in it. If he caught you, it is the moment before, with the reason.
- **Number:** the closest distance in metres, measured on the server (`Sim/Shave`, `server/Album`). A best gets a stamp and the next mark.
- **Next thing:** one big button, "Hide as the ...", for a shape with no photo yet, or the one easiest to beat. It sets your shape; the round starts as soon as every human has pressed.
- **Exit:** the album lies open in the hall at your last photo. After time away there is one line about it, once.
- **Fair turns:** you carry the lantern at most once in four rounds, longest wait first, and only after saying yes (`Sim/Turns`).

## Architecture
- `src/shared/Config.luau`: every tunable (round, balance, economy, catalog, events).
- `src/shared/Sim/*`: pure logic, Lune-tested. Loop: Shave, Turns, Tickle (the sneeze). Round: RoundSim, HunterBrain, PropBrain, Pacing. The rest is economy, trade, events and profile.
- `src/server/*`: authoritative. Round, Combat, Actors, Bots, Album (measures the photo), Payout, Data, Shop, Tester, World.
- `src/client/House/*`: meshes and paint laid over the server's plain parts, by tag. The server never knows about them.
- `src/client/UI/*`: Felt (cloth kit), Hud, Results, Photo, Title, Signs, Book (the menu).
- `src/client/Kit/*`: shared kit (Mesh, Paint, Motion, Sfx, Screen). `Sfx.luau` and `SoundSheet.luau` come from outside; do not edit them here.
- Remotes are declared in `default.project.json` so they exist in the built place.

## Decisions
- Props have 2 hearts: the first tag exposes and boosts them; the second boxes them. Less frustration than one-hit.
- Boxed props can Rattle (shake a random object as a fake tell) and be rescued at the Toy Box (3 s channel).
- Skins only show in the hub, on taunts and at round end, so cosmetics never hurt hiding (and never help).
- Rare forms ("Golden Teapot") do show in-round: risk/reward, 2x coins but you shine. Re-disguise to drop it.
- Time skips use a global server clock offset (`Clock`), so merchant, crates, day layers and events all move together.

## Status
- The loop runs from server to screen and has been played by a driver; numbers are in `REPORT.md`.
- `bash scripts/check.sh` passes, 43 tests.
- The curtain waits for the hall (25 s at most) and the title waits for the rooms (11 s at most). `RoomDressing` carries `BuiltIn`, the seconds it took: 3.8 s in the last desktop run.
- `ClearView` owns every nudge of the play camera: off the walls, over the Collector's shoulder (`SHOULDER`), and round the toy until the Collector is in the picture while it is about to sneeze. It lets go for 1.2 s when the player turns the camera.
- `ClearView` also runs through the close-up and until the results card is up. Everything big that is dressed in the house must register there: `add` (furniture, frames), `wall` (with the paper and panels that hang on it) or `cage`.
- The play-test probe reports the player's own toy as `Critters.<Kind>` under "hidden" and "lens". Compare with the player's Kind before you chase it.
- Sound rule: ticking means the last half minute, the heart means he is near and looking. Hall sounds go through `murmur` so they stay in the hall.
- While a disguise covers a player, the server keeps each part's real transparency in the `OrigT` attribute. Client code that hides or shows an avatar must respect it, or the avatar stands inside the toy.
- Clocks can be heard from 12 studs, and all over the house in the last 30 s (`Sound.late`).
- The second round on a new server is always Lights Out, because the hourly event is due by then. A dark house there is not a bug.

## Next
- Play a whole round with two people. On 22 December `mp.py` showed two players joining with 0 errors, but no round.
- Moonlit Manor and Attic Nook have their own pieces in `src/client/House/Heirlooms.luau`, their own papers in `Patterns.luau` and their own light in `Mood.luau` (`ManorHide`, `TinyHunt` and so on). The small toys on the floor are shared by all three.
- Trading between two real players has only been checked by reading and by `Sim/Trade` tests, not played.
- Balance numbers come from simulations. Nobody but a driver and bots has played whole evenings.
