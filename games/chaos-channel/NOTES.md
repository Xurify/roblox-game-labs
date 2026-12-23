# Chaos Channel: working notes

## Art direction (binds every screen)
**1970s variety show, live on air.** Everything on screen is a prop, a painted flat, a printed card or a broadcast graphic.
- **Palette** (`client/Palette.luau`): tomato, tangerine, marigold, teal, cream, and a warm brown ink instead of black. No neon, no blue-grey.
- **The stripe** (tomato, tangerine, marigold, teal) is the brand mark. It carries wipes, disaster banners, the arena edge and the health plate.
- **Type**: fat display letters for show words, a plain face for facts. Smallest text on desktop is 18 px; primary buttons are 36 px and up.
- **Shape**: cream card, ink outline, hard offset shadow, one small tilt. No glass, no gradients on panels, no floating pills.
- **Light**: the studio is dim with warm spots; Sunset Backlot has a painted sun; Glowshroom Marsh is teal night with lit caps.
- **Motion**: things arrive like stagecraft (flats slide, cards flip, letters stamp). One big thing at a time.
- **Sound**: brass means the show is speaking, the audience means you did something, low choir means the trailer. Hits are toy props, never weapons.

## The loop: Next time on...
1. Out, or the show ends -> results: the truth, one number to beat, who got you.
2. Three trailer cards, each a real arena + opening disaster + house rule. The room votes, or ROLL IT! starts it early.
3. The trailer plays, then the next show runs that card. The server owns the card from deal to match start.
4. The bot that got you is booked as a rival, keeps a score, and is no stronger than before.
5. "Previously on" plays once per visit, only after time away, never on a first visit.
Rules live in `Sim/Trailer` and `Sim/Record`; `tests/loop.spec.luau` covers them.

## Pitch
A live TV survival showdown. 10 contestants fight through a shrinking studio arena for 5-7 minutes while
an 11th seat, the **Show Director**, spends a recharging Chaos Energy budget on arena-wide events.
Eliminated contestants become the studio audience and vote on free "Audience Pick" events.
Between episodes everyone hangs out in the **Green Room** hub: wardrobe, rotating Prop Cart merchant,
Costume Workshop (overnight timers), trading stall, Director queue.

Source game (failed): a 10-player snowy survival battle royale with a human director. Original IP here:
no snow arena, no shared names, no drone, no cold meter. Our arenas are **Sunset Backlot** (red mesas,
studio rigs) and, from account day 4, **Glowshroom Marsh** (bounce caps, toxic pools, fog).

## Craft Vocabulary (design with these)
1. **Telegraph**: every Director hazard shows its footprint first. Meteors paint a red ring 1.5 s before
   impact; Supply Drops drop a light pillar; Sudden Death pulses the zone wall red for 3 s.
2. **Breadcrumb trail**: glowing footprints in each contestant's outfit colour, 7 s lifetime. Hunting
   reads tracks, not a minimap.
3. **Loot burst**: chests open on contact with zero channel time and pop their contents as floating icons.
4. **Soft lock-on**: melee picks the nearest target in a 70 degree cone; arrows bend up to 12 degrees toward a
   target. Mobile players aim with the camera and still land hits.
5. **Hit-stop**: a 60 ms hit flash plus camera kick on every confirmed hit, so hits feel heavy on phones.
6. **Tension meter (heat)**: the bot Director tracks seconds since each contestant's last encounter and
   spends energy on lures (Supply Drop, Sudden Death) when heat drops, on spectacle (Meteors, Giant) when hot.
7. **Rubber-banding**: zone shrink plus bot "hunt drive" after 10 s without contact keeps everyone within
   30 s of an encounter.
8. **Energy economy**: a recharging budget with per-event cooldowns and a global cooldown. A Director
   cannot chain-target one contestant: every event is global or semi-random.
9. **Rookie bracket**: a contestant's first 3 episodes get a bot Co-Star ally, a softened "Stagehand"
   bot to eliminate, and 45% less incoming damage. Guaranteed first elimination by minute 2.
10. **Pity timer**: outfit mutations are guaranteed within 30 rolls without one.
11. **FOMO window**: the Prime-Time episode at the top of every hour pays double.
12. **Cliffhanger unlock**: the XP curve is tuned so session 1 ends 65-85% toward the next visible unlock.

## Architecture
- `src/shared/Config.luau`: every tunable. Sim modules take config slices as arguments.
- `src/shared/Sim/*`: pure logic (no Roblox globals), injected deps, covered by Lune specs.
  - `Rng` seeded PRNG; `Zone` shrink schedule; `Director` energy, costs, perks; `DirectorAI` bot director;
    `BotBrain` contestant AI; `MatchSim` abstract 2D match (signature spec, pacing spec);
    `Progression` XP/levels/unlocks/rewards; `Mutations` rolls + pity; `Schedule` prime time, merchant
    epochs, weekly epochs, day gates; `Trade` validation + atomic swap; `Workshop` overnight jobs;
    `RateLimit` token buckets; `Profile` defaults + migration; `Votes` audience tallies; `Pacing`.
- `src/server/*`: authoritative game. `Main` boots; `World` builds hub/arena/lighting; `Net` remotes +
  validation; `Data` profiles (DataStore in pcall, memory fallback); `Match` state machine; `Bots`;
  `Meta` economy/merchant/workshop/trading/shop stubs; `Tester` Studio-only actions.
- `src/client/*`: `Main` boot; `Ui` helpers; `Hud`; `Controls`; `Panels`; `DirectorView`; `Fx`
  (client-side footprints, hit-stop, toasts); `Tester` panel.

## Decisions
- Footprints are client-side (each client stamps prints for every contestant model): zero network cost.
- Bots are code-built block rigs (Humanoid + HipHeight). No asset IDs, no avatar loading.
- Elimination = humanoid death. Eliminated humans respawn in the Green Room and spectate/vote.
- Hard cap of 7:00 (Final Bell): survivors ranked by health. This bounds the median above.
- Time-based systems read one server clock (`os.time() + offset`) so the Tester Panel can skip time.

## Things that bit us
- The stock camera zooms in on anything solid behind the player. `Lens` ghosts it instead with LocalTransparencyModifier.
  A dressed prop is an invisible collider plus separate meshes, so `Sets` ties them with `Lens.cover`: the mesh fades, the
  collider never shows. `Lens` also lifts the camera 2 studs when a rival is within 13 studs.
- A click before the client scripts load is lost, so `src/first/Curtain` listens for it and `Title` honours it.
- Prizes never open full screen over the wrap, the replay or camera 2. `Main.openTrunks` holds them and `Results` shows
  them as a card beside the trailers.
- News, the disaster timer and big words share one lane under the score bug (`Fx.luau`, `LANE`). News has it, the timer waits a
  row lower and starts when its banner has gone. Nothing leaves by sliding up: it would cross the score bug.
- On a phone the trailer cards give way to the audience vote while a ballot is open (`Hud.refresh`).
- `Camera2` owns the lens after a knockout until the show ends, a menu opens or the player walks off.
- Roblox resets CameraType to Custom on respawn. The crane takes it back every frame while it is active; `Replay` hands it back at the end.
- ViewportFrame portraits take about a second to appear when the machine is busy.
- `Kit/Sfx.luau` and `Kit/SoundSheet.luau` are shared files: use them, do not edit them here.

## Status
The redesign, the loop and the sound pass are in. Specs: 32 passed. Numbers are in REPORT.md.
Next steps:
- Listen on real speakers and balance the mix. Playback has only been confirmed by log.
- Measure frame rate on a real phone.
