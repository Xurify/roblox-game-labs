# Sandsail Corsairs: working notes

## Pitch
Crew a land-sailer across a desert sea on 12–18 minute extraction voyages. Salvage derelicts, sink and
board raider skiffs, hunt the hourly Caravan Convoy, then reach an extraction beacon and hold it through a
countdown. Extracted loot banks into a permanent hangar; a wreck only costs the unbanked cargo.

## Craft Vocabulary (design terms used across the build)
1. **Heave to**: the autopilot stops alongside a derelict so the crew can salvage it. A ship
   that keeps sailing past its loot feels like a bug.
2. **Soft lock-on**: FIRE and GRAPPLE pick the best target inside a view cone, falling back to the
   nearest one. Phones never need precise aim.
3. **Telegraph**: raiders flash a red beam and a "BOARDERS!" warning 1.5 s before a boarding zip.
   Cannon volleys show a muzzle flash before they land.
4. **Hit-stop**: a melee hit freezes the attacker's camera for 60 ms, shakes it and flashes the
   target white. Cannon hits use a lighter shake.
5. **Pity timer**: a guaranteed mutation after N relic rolls without one. A **dead-stretch guard**
   also spawns a flotsam cache when nothing has happened for 30 s.
6. **Rubber-banding (threat director)**: the size of the next raider wave scales down when the hull
   is low and up when the crew is strong.
7. **Extraction countdown / hold zone**: the beacon timer only runs while the ship stays inside the
   ring. Raiders surge when it starts.
8. **Gear cap / bracket**: each sector clamps effective module tiers (Shallows: 4, Glassreach: 9), so
   veterans cannot stomp rookies with raw stats.
9. **Unbanked vs banked**: loot on the deck is at risk; loot in the hangar is permanent. The HUD
   always shows which is which.
10. **Coyote boarding**: a zip that is already in flight lands even if the target moves out of range
    mid-flight. Landing snaps to the deck, not to where the deck was.
11. **Co-play multiplier**: every extra human crewmate adds +20% to the banked haul and −10% to
    cannon reload.
12. **Almost-unlocked cliffhanger**: the HUD always shows the next Renown unlock with a progress bar.
    The first session is tuned to end near 75% of it.

## The loop: the wreck of your last voyage
- **Trigger**: every voyage end. Three outcomes: `extracted`, `turned` (signal tower, half the hold) and `wrecked`.
- **Question**: is my cargo still out there, and can I take it back from the captain who sank me?
- **Truth**: one drawn panel with the real cause ("Minute 11. The guns of Capt. Mire took the left legs."). `Sim/Wreck.truth` writes it from the server's record of the last damage.
- **Number**: this haul against your best haul, or the cargo still lying in the wreck. A new best is stamped, then the next mark (100, 250, 500, 1000, ...) shows how far is left.
- **Next thing**: one button that names the voyage: "SAIL BACK FOR 420" or the next mark. `F` starts it.
- **Exit**: "TO PORT" on the page, `Esc`, or the signal tower at 5:00 and 9:00. Turning back is a result, never a wreck.
- **Coming back**: one line after the title, once per visit; the title plate and the harbour chalkboard (`Look/Chalk.luau`) name the wreck's place and contents.
- One wreck per captain, kept in the profile. A second sinking replaces it. The server owns the record, places the hull, and pays it out once.

## Structure
- `Config.luau` holds every tunable. `Sim/*` is pure logic that takes `cfg` and its dependencies as arguments.
- The server is authoritative. Clients send `Intent` (action + payload); the server validates rate, cooldown, distance, ownership and phase.
- The server builds plain colliders and tags them. The client dresses tagged parts through `Dress.on(tag, fn)` with meshes built once at boot (`Look/Scene.luau`), so art never affects physics.
- UI pieces: `Theme` (colour, type, icons, letters), `Page` (comic pages), `Plate`, `Kit/Motion`, `Kit/Stage` (3D in a panel), `Inkship` (the flat drawn walker for title and wreck page).

## Look
Flat-colour comic desert with ink lines. Coral dunes #F08A5D, plum shade #8C4A6B, cream #FFF0D6, turquoise sky #4FC4C4, apricot #FFC772, ink #2B1B2E. Saffron and indigo stripes are ours, red is theirs. Sarpanch for display, Comic Neue Angular Bold for text.
- `TextSize` stops at 100. Bigger numbers sit in a frame with a `UIScale` (see `Haul.show`).
- Letters get one dark stroke. A second one closes the counters and turns the word into a blot.
- Pages are rotated a little, and `ClipsDescendants` does not clip rotated frames. Keep art inside its picture.
- At most two slips on the right, and never one that repeats the bottom prompt.

## Sound
Bronze, canvas and sand. `Audio.luau` defines every recipe; `Kit/Sfx.luau` and `Kit/SoundSheet.luau` belong to the shared kit, so do not edit them.
- Each leg is a low thud, a rumble and a sand hiss, left and right in turn, tempo from speed.
- Broadside guns fire 90 ms apart, with an echo off the dunes.
- The storm grows for a minute, a choir arrives with the wall, and inside it the world is ducked.
- Your wreck hums your ship's theme on one tone, louder as you get near. Raising it plays the full theme.
- `Sfx.report()` returns the recipes that played and those that did not.

## Decisions
- Bots are part-built figures welded to decks, not Humanoids. This avoids humanoid physics on moving decks.
- Boarding: the server authorizes a zip, the client moves its own character, and the server applies breach damage on its own timer.
- Cannonballs are visual on clients. The server resolves your shots from predicted lead and where the target is at impact.
- Raiders fire marked volleys (`Sim/Gunnery`): a ring shows where you will be if you hold course, and the guns fire at it 2.2 s later. The first ball decides for the whole volley. A dodge loads your guns at once. Volleys are rarer than the raider's reload and hit harder to match, so damage per second is unchanged.
- Hulls lose a leg at 66% and 33%. Raiders slow by 13% per leg; your own ship only looks it. Legs grow back when the hull is mended.
- In a fight the camera stands on the far side so both hulls share the frame. When a walker goes down it turns side-on to the pair.

- Raiders wear one of three hulls (skiff, barge, three-master), chosen per ship. The hull is looks only; strength comes from the plan.
- Landmarks fill the ring 60 to 250 m around the walker on every heading. Scenery is built one job per pass: near landmarks first, then the next voyage's start (`Desert.hold`), far rocks last. Everything large is built in slices across frames.
- The signal tower is drawn on the rim of the hold ring (`Side` on the pillar), so it never hides the ship. The ring's centre is still what counts.
- The walker rides on the average sand, or 4 studs over the highest sand under it, whichever is higher.
- Leg sound: one thud per full stride and a creak halfway, five pitches, quieter the longer you march.
- Rock that stands between the camera and the walker turns glassy (`veil`/`unveil` in `Look/Desert.luau`); it never blocks the view.
- Big words (CRASH, CRUNCH, DODGED, BOARDERS, MINE AGAIN) are shouts: `Caption.shout` puts them in the upper corner further from every walker, one at a time. World-pinned words are for small hits only, and wait while a shout is up. Pinning a big word above a hull failed twice: it covers the mast or the health bar.
- The bottom edge belongs to the guide line. Prompts step up while it is there (`Caption.onGuide`).
- Compass marks have no easing of their own: a mark still on its way slides across the others.
- A raider on its last legs crawls and can be walked over for double plunder (`Config.Combat.Trample`).

## Status
Build 0.3.0. The full loop was played in Studio by a driver: tower, page, sail again, sunk, sail back, reclaim, home. Two players in one server ran with no script errors.
Next steps, in order:
1. Look at the relic pictures in the trading post: written while Studio was signed out, so not checked yet.
2. Measure frame rate on a real phone; numbers from the shared build machine say nothing about one.
3. Tune raider health with people: a driver needed 22 to 41 s per raider.
4. Play ten voyages by hand and adjust `TowerAt` if five minutes feels long.
