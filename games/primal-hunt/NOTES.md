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

## Direction
- The screens are hide, bone and warpaint. Display type is Grenze Gotisch, text is Titillium Web. No rounded dark boxes.
- Palette: teal 1F5A5E, deep pine 16332E, fog 8FB9B0, bone EADFC8, blood orange E4572E, fungus glow 6FF0C0,
  lodge amber FFB45A.
- The one image to remember: the beast tears out of its cocoon, birds go up and the ground heaves.
- Light rule: four hunters stand around one beast, so hunter lamps stay at 0.7 and pack hits flash it at 0.15.
  Anything stronger washes the beast out to cream.

## The loop: the one that got away
Trigger: a named beast from last time is still in the woods, with its tracks at the porch and its hide by the path.
Question: can we finish it this time? Truth: the results name the beast and draw its hide with the wounds you really
gave it, by body zone. Number: the health it had left when it walked, or the time it took to bring it down. Next thing:
a mark just under that number, and one button, "Hunt it again". It comes back with its scars and one open wound that
takes 1.35x damage. Exit: Lodge, where its place on the wall stays empty until its head goes up.
Rules are in `Sim/Quarry.luau` (spec: `tests/quarry.spec.luau`). `MatchHost` owns the hits and `LodgeService` saves
the file, with a default for old saves. Pictures: `Ui/Results`, `Ui/Den`, `Actors/BeastMesh.wound`.

## Sound
- `Kit/Sfx.luau` and `Kit/SoundSheet.luau` are shared kit files. Do not edit them here; recipes live in `Sound.luau`.
- The beast's voice is voice + rumble + tone (growl) + air. Its power follows distance and stage.
- Cocoon: the heart speeds up for 5 s, the shell cracks, 300 ms of nothing, then the roar, the impact and the drums.
- Blood Moon: a choir, and the forest bed goes silent. Drums follow the hunt's heat.
- `Sfx.report()` lists what played and what never did.
- Budget: under 450 cues a minute besides my own shots and hits. The pack takes turns with one shot sound, the beast's
  tread is one step in two or three, my bolts land as one beat every 0.32 s (`Effects.shoot`). Measured on the fixed
  route: 932 cues a minute before, 433 after, of which 169 are not mine.
- `hit` is a claw landing on me, `heavyHit` a big number or a leap, `reward` the pay on the results card, `open` a lodge
  page. `hit`, `reward` and `open` have no recording in `SoundSheet` yet, so they stay on their recipes.

## Map of the code
- `src/shared/Sim`: pure rules. `src/server/MatchHost`: the hunt. `LodgeService`: profile, shop, trades, tester.
- `src/client`: `Kit` (shared tools), `World` (forest, lodge, gate, light), `Actors` (beast, hunters), `Fx`,
  `View/Camera`, `Ui` (title, hud, results, menu, tester), `Sound`, `State` (bus and last snapshot).

## Learned the hard way
- The film camera must be seated by raycast. `Effects.seat` tries angles and keeps the one with most beast in view.
- `State.place` is the only truth about yard, hunt or results.
- `Scene.layout` is empty until `Scene.build` is done, and that yields. `Cast` once planted its trunk grid before that:
  `Cast.solid` was always false, so trunks never faded and the film camera never saw them. Wait for `Scene.ready`.
- Trunks are not camera obstacles. `Cast.unveil` fades what stands between lens and hunter; rock and ground still push
  the lens, up rather than in. In a fight the lens steps back with the beast's stage and looks down 36 degrees at most.
- Whatever stands round the player stands before the lens too. The cage fades within 28 studs of its wall and the ward
  keeps only a rim. A ring's band grows with its radius, so rings that run past 14 studs use a thinner hoop.
- Building a beast mesh in one go stalls the game. `BeastMesh.get(species, stage, true)` builds it quietly over many
  frames; `Cast` asks for all stages when a hunt starts, and for the next species while the results are up.
- A leap has two events: `coil` (ring on the ground, `Config.Leap.Coil` seconds) and `pounce` (it lands). A person's
  harpoon in between gives `felled`. The snapshot's `coiled` tells the client a coil was broken off. Not played yet.
  `MatchSim` still leaps at once, so its win rate does not include the coil.
- `MatchHost` tells the results what comes next (`ahead`), by the same rule that starts the next hunt.
- Pacing and win rate come from `tests/signature.spec.luau`. Rerun it after any change to damage or evolution.

## Next steps
- A picker for live trades between two players in the menu. The server rule exists (`Sim/Trade.luau`).
- A second forest. One arena is the ceiling of the look today.
