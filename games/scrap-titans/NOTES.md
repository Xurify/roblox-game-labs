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

## Art direction
- **One idea:** a scale model kit at sunset. Mechs are moulded plastic, menus are the box, the sprue, the paper instructions and the decal sheet. The yard is a giant's diorama with a dead titan behind it.
- **Palette:** kit red #E23B2E, blue #2557C7, yellow #FFC61A, armour #F1EDE2, gunmetal #3B4048, sky #F58A4B to #5B3A7A, ink #1B1B20. Yellow means "you" or "press this". Red is the foe and the fight button.
- **Type:** BuilderExtended for headlines, RobotoMono for part numbers and captions.
- **HUD:** at most five clusters: score, armour card, gun tray, target card, one hint of four words or fewer.
- **Never:** grey rounded panels, dark glass, neon outlines, a second main button.

## The loop: autopsy, refit, rematch
- **Trigger:** every fight ends on a paper diagram of a wreck, yours if you fell, theirs if you broke one.
- **Question:** why did I lose that arm?
- **Truth:** `Sim/Autopsy.luau` books every point of damage by zone on the server. The page shows what came off first and the share each zone took.
- **Number:** wrecks (or arms, or damage) this fight, stamped NEW BEST when it is, with the next mark under it.
- **Next thing:** one yellow button braces the part that went first (typically 70 damage to tear becomes 140) with one legal, unlocked part inside the power budget. It then turns into REMATCH and the rival's name, with the score between you.
- **Exit:** the house icon. After 30 minutes away, `Sim/Duel.luau` works out a seeded fight between your blueprint and the rival's, and one card shows it. Nothing is won or lost there.
- **Bots are bots:** pilots are characters with two-word names. The shelf counts real rentals only.

## Status and next
- **2026-12-23, branch `feat/scrap-titans-closed-cockpit`:** the owner chose the storybook look for everything. Stage 1 is built: a person clearly drives (glass cabin instead of a head, `Mech/Mecha.luau`; moves in `Mech/Pilot.luau`; climbing out in `Mech/Bail.luau`). Measure it with `lab/routes-extra/driver*` and `python lab/driver.py <folder>`. Next: the owner looks at it, then stage 2.
- Working: yard, build bench, 5 v 5 fights with parts that shear off and become clubs, the loop above, raids, orders, shelf, trades, smelter, Tester Panel.
- Sound: every recipe is in `src/client/Audio.luau` (heavy metal, hydraulics, relays), and `Audio.mode` changes place and music. `Sfx.report()` counts what played and what never did.
- A held limb swings with FIRE when a foe is close, so the club needs no extra button.
- Never move replicated parts through a model whose parent is nil: clients get a delete and a new part, and the moulded shell is lost. `Mechs.shed` parents the Chunk to the debris folder first.
- Rig note: `lab.py` sends arrow keys as number pad keys, so `CameraDrive` accepts both. Drivers before 08:32 on 22 Dec never aimed.
- The Colossus is dressed in `Look.luau` (`PLATES`): the players' own armour parts at 4 to 6 times size, each hung on one block, over plain girders. A plate falls when its block is shot out.
- Mechs that are not yours fade while they stand within 18 studs of the camera (`Rig.pose`).
- Phones: `Box.cluster` takes a scale and a position for small screens (`compactK`, `compactPos`). Fitted text may shrink to 6, because a floor of 14 cut words off.
- A part name in `Look.Sided` also needs an entry in `MIRROR` in `Parts.luau`. Without it the left side draws nothing and raises no error.
- First match only: about 20 s in, one rival tears off one of the player's arms (`bite` in `Matches.luau`, `Mechs.snipe`). It is staged so that a new pilot meets the threat and the brace page has a story.
- Scenery: `Crush` tramples cars, barriers and tyres within 3.7 cells of a mech's middle. Everything else is a plain box; `wayRound` in `Mechs.luau` slides a mech along it after 1 s of pushing without headway.
- `src/first/Lid.client.luau` draws the logo and the button before anything else has loaded. `Title.luau` takes over when the yard is ready.
- The aim ray starts level with your own mech (`aimPoint`). Before, an ally between it and the camera could turn the mech round.
- Thrown limbs (`Club.throw`, `Club.hurl`, `Config.Club`): a bot winds up for 0.8 s (`throwwarn`) before it lets go, and only at 24 to 105 studs with a clear line. A bot that holds your own arm steps back for room and throws first (`Brain.throwsLimb`, `Bots.arm`). A catch opens 0.45 s before contact. A caught limb is `Hot` for 4 s and hits 1.6 times as hard.
- A bot that shot your arm off looks only for that arm for 14 s, then takes any limb again.
- The chase camera looks down 0.42 rad at most (`LOWEST` in `CameraDrive.luau`) and hardly climbs while it does, so the skyline and the target stay in view.
- A squadmate that covers you or the crosshair is thinned out, as far as the foe under the crosshair (`Rig.Sight`). Fading only 30 studs past the player did not help: 3.2% of the fight stayed blocked.
- `thinPlates` in `Hud.luau` shows one name where two would touch, and none under a stamp.
- Sound in a fight goes through `hear` in `Fx.luau`. Pass `mine` for what the player does or suffers. Everyone else shares one lane for crashes and one for small noises. A new effect that calls `Sfx.play` directly plays for all ten mechs.
- `News` shows one strip at a time. The rest wait, a strip about the same event replaces the old one, and a `warn` jumps the queue because it answers a press. `News.lift` moves the strips above THE BOX while it is open.
- In a rematch the server sets `Rival` on the rival's model. `plateFor` in `Hud.luau` draws that name on a red tag seen from 600 studs.

## THE CLIMB (the main mode since 2026-12-23)
**Rip a part off. Bolt it on. Fight something bigger.** One robot, one foe at a time, five foes, one number: your height.

Craft words for it: *trophy* (the one oversized part a foe carries), *socket* (armL, armR, shoulderL, shoulderR, back), *limb pool* (one health number per limb), *hull* (the core's health), *rung* (foe 1 to 5), *ghost arm* (outline in the empty socket), *drop-in*, *hit-stop*, *patchwork*, *shelf part* (the one you keep).

Design:
- `Sim/Climb.luau` holds every number (foes, sizes, hulls, height) and a pure fight model for the difficulty curve. `Sim/Graft.luau` turns a list of worn parts into blocks. A part is a small record `{gun, paint, big, size, rung}`, never a pile of leftover blocks, so a torn arm is always whole.
- A climb robot has one health pool for the hull and one for each limb (`Wear` in `Mechs.luau`). A hit anywhere on an arm wears its shoulder; at zero the whole arm comes off. Torso and legs feed the hull.
- Growth: height in metres is height in studs. `cell = height / 6.5`. `Mechs.regraft` changes the live robot in place (same id, speed, aim); the client rebuilds its shell on the `Rev` attribute and plays the growth from the old size.
- `server/Climb.luau` runs it: one arena per player, one foe alive, mercy floor on the hull until the first bolt-on.
- Client: `Ui/ClimbHud.luau` (doll with height, foe with health, five pips, one hint), `Ui/ClimbEnd.luau` (KEEP ONE PART).
- Saves: `profile.climb = {runs, best, clears, shelf}`. The title button starts the climb; the yard is behind the house button on the end screen. A garage opening comes in the next pass, so the starting robot is one record (`Climb.startWorn` and `Graft.Body` in `Sim/Climb.luau`) that a garage can replace.
- Two views, V switches: over the shoulder (default) and a cockpit. Player text calls the robots "Mecha".
- Cockpit: `Rig.seated(view)` hangs the arms on the camera after it has moved, in the same render step, so they never lag. Mounts (`joint`, `collar`) are hidden there because they point at the crosshair. `Motion.level` turns view roll off, and `Fx` shrinks flashes near the lens.
- A bolt-on in the cockpit calls `CameraDrive.lookAtMe(1.5)`: the view swings out, you see yourself grow, it swings back.
- Camera: prop colliders are invisible (`Dress.hide`), so a ray that skips invisible parts never finds them. `clearView` in `CameraDrive.luau` turns props between you and the lens to glass (`Scene.seeThrough`). In the climb the camera stays within 144 studs of the yard's middle, because the heaps start at 150.
- Foes aim where you were `lag` seconds ago (`Sim/Climb.luau`), so moving is how you are missed.
- Sound in the climb: every kind of cue has a lane with a rest (`REST` in `Fx.luau`), and `hush` silences the rest around a tear and a bolt-on.
- Measuring: `lab/routes/scrap-titans.luau` plays a full climb with keys and logs every step. `lab/routes-extra/climb-looks` shows each stage in both views, `climb-two` is the two-player check for `lab/mp.py --driver`, `team-fight` and `raid` check the older modes from the yard.
- The phone emulator in the lab still reports a mouse, so touch buttons only show in a copy of the place where `UserInputService.MouseEnabled` is replaced by false.

### The pilot and the cockpit
- **Pilot** (`Mech/Pilot.luau`). `Players:GetHumanoidDescriptionFromUserIdAsync` and `CreateHumanoidModelFromDescriptionAsync` work from a LocalScript: 0.3 s and 1.0 s. The kit figure sits there until then, and stays if loading fails three times.
- New avatars have no Motor6D. They hang together with AnimationConstraint and BallSocketConstraint, so `calm` removes every joint, constraint and script, anchors the parts, and `step` places them from the `...RigAttachment` positions. No Humanoid is animated.
- `Pilot.source(userId)` keeps the whole avatar, legs included. Climbing in and out later starts from there.
- Size: `Cab.pilot(k)`, 0.92 of life size at 9 m up to about 1.4 at 24 m. At true size the head was too small to see at the end.
- The seat replaces the robot's head only on Mecha that belong to a player (`Look.crew`). Back guns stand on a wide mast, and shoulder guns sit further out, so nothing hides the pilot. That moved the server's blocks in `Sim/Graft.luau` too.
- **Cockpit** (`Mech/Cockpit.luau`). One folder, `workspace.Cab`, built a few parts per frame while the climb starts. `Cockpit.seated` runs in the camera's render step. It never rolls, sits a little below your line of sight, and stays lower when you look up.
- Dashboard: upper row hull, back module and height; lower row name, scope and warning lamp. The lower edge of the picture cuts off anything below v = -0.24 on the panel, so keep new things above it.
- The outside seat and pilot are hidden while the camera is inside (`rig.near`), and the see-through arm is not drawn there.
- Aim help from the seat (`steady` in `CameraDrive.luau`): slows the turn over the foe's big arm and follows part of its movement. Keys, gamepad and touch only. A mouse gets none.
- `profile.climb.view` and `.told` keep the chosen view and whether the hint about V was shown.
- A dead foe sheds the parts it still wore. They never expired, so they lay in the next climb. `Mechs.sweep(zone)` empties the yard when a climb ends or starts.
- Lab: `routes-extra/pilot` (pictures and pixel height), `cab` (cockpit at every foe, and `green.py` counts how much of the view your machine covers), `cab-states` (hint, cracks, lamp, lost module), `climb-save` (view after rejoining).

### The closed Mecha and the garage (first version, 2026-12-23)
- **Hull** (`Mech/HullParts.luau`): drawn around the chest block. `Look.crew` picks the cabin (`Look.Kind`: chest, doors, cage), `Look.pieces` skips the chest blocks behind it and gives `yoke`, `sideplate` and `keel` the paint of the part's old owner. Waiting for the owner to choose; then delete the other two and the old open seat in `CabParts.luau`.
- **Window**: `canopy`, `canopybars` and `canopyglass` are the group `hatch` and turn around `Look.Hinge`. The model attribute `Empty` means nobody is in it: window open, eyes off, no pilot. `Rig.board` closes it, `Rig.wake` switches the lights.
- **Garage**: `server/Hangar.luau` (bays, avatar, wearing another part), `World.buildHangar`, `Scene/Hangar.luau` (ribs, sails, bays), `Ui/Bay.luau` (CLIMB IN, YOUR PARTS, YARD), `Mech/Board.luau` (the climbing-in moment). The mode is called `bay`; `garage` is still the old build bench in the yard.
- On foot you are a normal Roblox character with Roblox's own controls and camera, scaled to `Cab.inside`. The controls are switched on only after the character exists, or Roblox warns about it.
- `Climb.keep` only stores the part. `Main.server` then sends you to the garage.
- **Steps**: `Sim/Weight.luau` holds every number for a footfall. Size sets pitch and dust, speed only adds to push and shake.
- Lab: every climb route now presses E in the garage first. `routes-extra/hangar` plays the garage from start to finish, `weight` shows the dust at three sizes, `cabins` shows the three cabins.

### The lobby and the test area (2026-12-23)
- **Square**: `World.buildHangar` places tagged parts (`ScrapSquare`, `ScrapGate`, `ScrapTallest`, `ScrapPole`), `Scene/Lobby.luau` draws them. A gate's attribute `Go` is the mode it leads to.
- **Height board**: `server/Tallest.luau`, an OrderedDataStore with the players present as fallback. In an unpublished place it can only show players present who have a best height.
- **Test area**: `server/Proving.luau`, `Ui/Proving.luau`, zone `test`. The server mode is `test`, but the client is told `climb` with `test = true`, so camera, cockpit and HUD are the same as in a climb.
- Roblox's walking controls: the client says `walk` once its character has arrived, then the server switches them on. A client may not set `DevTouchMovementMode` itself, and switching earlier gives a warning.
- A Mecha with the attribute `Empty` is parked. It is never a foe: aim help and the lab drivers skip it.
- Lab: `routes-extra/lobby` plays all of this, `mp-extra/scrap-titans-test-area.luau` checks it with two players.

Next: credits, buying a frame and parts. `Climb.outfit` is what the garage hands over.
