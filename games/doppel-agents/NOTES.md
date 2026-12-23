# Doppel Agents: working notes

## Craft Vocabulary (design with these)
1. **Blend-in**: a spy is safe only while its movement statistics match the crowd (speed, pause length, pause share).
2. **Tell**: any observable that separates a spy from an NPC: sprinting, trespassing, gadget flashes, standing still too long.
3. **Heat (suspicion)**: a 0–100 meter that tells accumulate into; at 100 the spy is *exposed*.
4. **Exposure ping**: a short, always-on-top silhouette shown to every spy. The punishment for loud play.
5. **Telegraph**: every threat warns before it lands: turrets spin up 0.6 s, the vault crack hums, the extract countdown pulses.
6. **Soft lock-on**: gadgets pick the best target in a forward cone; no precise aim needed on a phone.
7. **Schedule**: NPCs follow role routines (guests drift between public rooms, staff serve, security patrols); a heist-time "toast" shifts crowds.
8. **Loiter autopilot**: when a spy releases the stick, it walks the same schedule model as NPCs, leashed to its room.
9. **Extraction pressure**: a short countdown after the vault cracks that forces the carrier to move and everyone else to hunt.
10. **Rubber-banding / rookie bracket**: bots go easy on a player's first heists (slower cracks, no targeting the rookie).
11. **Pity timer**: a guaranteed disguise mutation after N copies without one.
12. **Unbanked loot**: intel carried in a heist is the only thing a spy can lose; outfits and ranks are never at risk.

## Core loop (6-minute heist, 8 spies, 60+ NPCs)
- Spawn straight into the running heist in a random guest disguise (drop-in; never a queue).
- Copy looks from NPCs (tap ACT near anyone) to enter staff / security / VIP zones.
- Search writing desks (E) for intel. Restricted terminals pay double.
- Vault opens when the server banks enough intel or at the vault deadline. Crack it (hold) while carrying ≥ 2 intel.
- The carrier extracts at one of two points before a 75 s countdown runs out. Everyone else hunts the pinged carrier.
- Loud pistol = turrets + exposure ping. Silent gadgets (tranq, tripwire, decoy, EMP) win fights.
- Results → 20 s Safehouse intermission (merchant, wardrobe, decrypt rack, trades) → next heist.

## Retention map
- H1: act in ≤ 10 s (copy look prompt), first intel ≈ 35 s, Rank 2 before 2:00 (guaranteed first-intel bonus + rookie outfit).
- H2: 3 heists ≈ 19 min; ranks unlock gadgets/agents; mutations announced server-wide.
- H3: Decrypt Rack overnight timers (6–12 h), Tailor merchant rotates every 2 h, Crew bonus (+20 %), day-4 layer = Meridian Observatory map + agent Moth (long-range mimic).
- H4: outfit trading (players and bot fences), hourly Gala Night (more NPCs + bonus vault + 3× mutation), weekly Dossier contracts with a Saturday reset.

## Architecture
- `src/shared/Sim/*`: pure logic (Dossier, Chase, Rng, Maps, Crowd, Suspicion, Heist, Progression, Economy, Events, Trade, Looks, SpyBrain, Photo, Pacing).
- `src/server/*`: Roblox runtime wrappers; server authoritative.
- `src/client/*`: HUD, input, procedural limb animation (same for NPCs, bots, players), loiter autopilot, tester panel.
- Players spawn as a code-built StarterCharacter that uses the same rig as NPCs; an empty `Animate` override keeps animation identical.

## Art direction (Dec 2026)
- 1960s Saul Bass title card: everything is cut paper. Palette in `src/client/Palette.luau`: burgundy, ivory, manila, ink, teal, ochre, red. No gradients, no rounded panels.
- `Ui/Cut` cuts and paints paper shapes at run time (`Kit/Paint`, EditableImage), so there are no uploads. `Cut.head` = Oswald caps, `Cut.typed` = typewriter. Display words are cut glyphs (`Ui/Glyphs`).
- `Kit/Paint` paints in the background; `Paint.hurry()` finishes everything now (called when a round ends).
- One meaning per colour: ochre = the odd one out, red = a rival or danger, teal = safe or go.
- Files: `Title` (credits, iris), `Play` (HUD), `Unmask` (stage), `Results` (gazette), `Telegram`, `Menu` (dossier), `Tester`.
- The look of guests, rivals and players is `client/Tailor.luau`, shared by world, portraits and paper doll.

## The loop: the unmasking
- **Trigger**: a heist ends. **Question**: "who was that beside me?"
- **Truth** (about 5 s): up to three figures who stood longest within 10 studs of you walk under a spotlight and the masks come off: only a guest, or a rival's name. Data comes from `Dossier.tick`, once a second on the server; fewer than three if fewer were near.
- **Number**: longest cover, the longest unbroken time beside a rival without being suspected, against your best and the next mark (`Dossier.Marks`).
- **Next thing**: one open file on one rival, with the running score and one true habit per meeting (what they wear, which desk they rob first, what they do under pressure). Bots really follow `Dossier.Agents`; skill is the same for all, only manners differ.
- **Exit**: one button, "Beat Juniper again" or "Take it back from Magpie". When every human has pressed it the doors open, and that rival is on the next guest list.
- **Return**: after 10 min or more away a telegram names the open rival and the score, once per visit, closes itself, never covers Play. No open file, no telegram. Nothing of this shows before the first finished round.
- Server: `GameService` owns it, `Dossier.book()` cleans old saves. Tester: "Unmasking" and "8 h away".

## Sound
- `Ui/Sounds.luau` on the kit's `Sfx` and `SoundSheet`; built-in `rbxasset://` samples only.
- The band is a suspicion meter: melody leaves at 12% heat, vibraphone at 26%, brushes at 40%, snaps at 55%, bass at 82%. Then you hear only footsteps, placed in the room.
- `Sounds.hush(true)` silences everything for the unmasking (hall), `Sounds.reveal(rival, step)` plays the big-band chord or the sad slide.
- Check in Studio: set the LocalPlayer attribute `SoundAsk` to a new value, read `SoundReport`.

## What may stand in front of the player (22 Dec)
- One lane for callouts: headlines (`band`) hang above the middle of the picture; telegrams wait in the queue while one is up.
- `You.create` returns `headAt` and `crown`, the free height above your head. The prompt note and the goal marker never hang lower than `crown` when they would lie on you.
- `Lens.feel` probes five times a second: tilt over stairs, step aside from walls, come through doors. `Lens.posts` fades everything tagged `Column` that is beside the lens or between it and you. Per frame there is only easing.
- The lab's pictures (CaptureService) leave out every AlwaysOnTop billboard: the prompt note, the guard's "!", the photograph rings. Turn AlwaysOnTop off in the route to see them. They do draw inside a ScreenGui.
- The play-test card counts YouRing and MarkPool, pictures lying on the floor, as cover. They hide nothing.

## Status / next
- `bash scripts/check.sh` is the gate. The rig (`../../lab/lab.py`) plays the place and takes shots.
- Next: a human listen to the mix, a real phone, and more than two real players.
