# Chaos Channel: working notes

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

## Status
Prototype complete and verified (`check.sh` passed all 6 steps; 26/26 Lune tests passed; `build/chaos-channel.rbxl` built at 109 KB).
- Sim layer: signature spec (median 328 s, min 7 Director events, worst cold gap 18.0 s), pacing spec (73% unlock progress, 21 s first elim, 32 s worst gap), economy spec (casual L17 day 28 / heavy done day 21).
- Server layer: `Clock`, `Net`, `Data`, `World`, `Rig`, `Meta`, `Match`, `Tester`, `Main.server`.
- Client layer: `Ui`, `Hud`, `Controls`, `Fx`, `Panels`, `DirectorView`, `Tester`, `Main.client`.
- Docs: `README.md` and `REPORT.md` written.
Next steps (if iterating after Studio playtest): add built-in/procedural SFX, add Accept/Decline modal for player trade invites, add responsive `UIScale` pass for tiny phone viewports.
