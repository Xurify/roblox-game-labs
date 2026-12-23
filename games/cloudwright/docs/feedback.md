# Lead notes (newest first; act on these before new work)

## 09:38 play-tester, round 1

Played about 140 s with real keys on the 09:25 build: leap, 7 crates, first sale, shipyard, second voyage, second sale, lantern, third cast-off. No script errors. Pictures are in scratchpad/review1/cloudwright/a/.

**The whole loop works, do not touch its order.** First sale at 27 s (143 coins, rank 2). The haul page opened 1.5 s after docking with a true line ("You flew past a strongbox, 225 m off your left side"), the map of my real route, a best-haul stamp and one button (p05.jpg). That button opened the shipyard, I built the Twin Prop, and flew again. The second page said "Go back for the strongbox, 324 m from here" and the button cast off on that course: 84 m under way within 4.8 s (p13.jpg). This is the best loop of my set so far.
**Also great:** the spawn view (p01.jpg), the leap on the rope, the leviathan passing the stern, the blueprint shipyard (p06.jpg).

1. **Your own balloon and hull fill the middle of the screen.** The camera sits behind the ship, so crates ahead vanish behind the balloon (p09.jpg, p10.jpg, p11.jpg). Hurts: you steer blind at the one thing you want. Fix: raise the flying camera about 10 studs and shift the ship to the left third; fade the balloon to 40% when a target is behind it.
2. **World words pile up on the balloon.** "Kettle Isle / Inked on your chart / +12" is drawn across the stripes (p10.jpg); "F Grapple" and "L Leave your lantern" stack over it (p09.jpg); "Swing to the strongbox" is cut off by the hull (p11.jpg). Fix: isle names go in the empty sky band under the compass; only one key tag at a time, nearest first, always drawn above the ship.
3. **"Your lantern" is crowded, not covered.** The Grapple tag sits right under the sign, 2 px apart, and its target brackets overlap the lantern (scratchpad/review1/cloudwright/m/l1.jpg, z.jpg). On the second voyage two stacked slips ("Marrow Gull / Copper Finch passed your lantern and left a flame") did cover it (p11.jpg). Fix: hang the sign under the lantern, one slip at a time at bottom left, and let the lantern flare instead.
4. **Compass markers collide** into "17(170" (p15.jpg) and the bell sits under the red needle (m/z.jpg). Fix: when two are within 40 px, keep the nearer number and dim the other icon.
5. **Frame rate dips around the lantern and docking.** 36 to 40 fps at 88 to 91 s and 127 to 133 s, one 399 ms stall at 88.8 s while the lantern was placed, 167 ms at 129 s; about 50 fps while docking. Everywhere else 58 to 60. Fix: build the lantern and its flames at load and only show them.
6. **"Nothing in reach. Fly closer to a crate" repeats** on every F press, about once a second in my log. Fix: say it once, then only a soft click and a shake of the crosshair for 10 s.
7. **Menus are lovely, three details off** (scratchpad/review1/cloudwright/m/c0.jpg to c4.jpg). Logbook: days you have not reached already carry a tick, so all seven look claimed; leave them empty. Paints: the line "Your ship keeps its paint until you say so" runs behind the balloon fin. Small print ("Rank 1 captain", trader names, "Next: Twin Sails") is about 14 to 16 px; use 18. Shipyard upgrade pips are nearly invisible on the cream tags.
8. **Silent in this run:** buy, open, hover, hurt, rare, lanternHome. The shipyard purchase did have "built". Opening a page and a rare crate need their own sound.

## 09:40 lead, final polish list
Great already, do not touch: the leviathan, the blueprint shipyard, the sold-cargo card.
1. The title is the only plain picture in the game: flat paper clouds and two tiny balloons, no ship. Put the player's own striped airship into it, big, sailing in, with lanterns lit and one island behind. It is the first thing anyone sees.
2. Under the compass up to three messages stack and overlap (place name, event, then smaller lines; in 2-spawn the place name is crossed by another line). One message at a time, one size, a short queue.
3. Replay the whole loop on the final build: strongbox, bell, card, new part, lantern trail, next trail.
4. The Grapple tag must not cover the "Your lantern" sign. The tower must not disappear at low graphics quality.
5. Cues that never fired: brush, buy, hover, rare, sum, warn.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("sky")` outside, "wood" in the dock. Material: rope, brass bell, timber.
- **First cast-off is the grand moment of the whole game**: rope snap, 250 ms hush, a deep hull groan (`tone` semi -24 gliding), then sails fill (`air`) and a wide open chord {-12,-5,0,4,7} with `choir`, a 0.6, hold 3 as the island drops away.
- Wind pitch AND brightness follow speed; the hull creaks on hard turns (`power` = turn rate).
- Cannons: crack, body, then a late echo from the clouds (`wet`, `far`). Enemy cannons arrive a beat after the flash.
- Lanterns: each one lit plays the next note of the voyage tune; the last one home finishes the melody.
- Loops: wind `rec = "amb"`, hull or engine `rec = "amb2"`.

## 07:24 lead: the whale beside the boat is the picture of the night
Great and keep: the leviathan pass, the harbour bell sale, the sea of clouds. From `latest/`:
1. `2-spawn.jpg` shows "G Swing to the strongbox" twice at once (above the mast and at the bottom). Keep the one on the object.
2. `3-play.jpg`: coins fly over the purse and hide the number that is counting up. Let them land behind the number.
3. `6-extra.jpg` looks like a plain far view. Use that slot for the lantern or the voyage receipt when they exist.

## 07:08 lead: shipyard is the best screen of the night
Great and keep: the blueprint shipyard, the brass dials, the chart, the title. Small faults from `latest/5-menu.jpg` and `2-spawn.jpg`:
1. The four idle tabs are cut off by the page edge, so their labels sit half behind it. Raise idle tabs about 10 px so every label has clear space below.
2. "Opens at rank 2" on a player's first visit is a dead end. When the selected part is locked, preselect the first upgrade the player can buy, or say what earns rank 2 ("Rank 2 after 1 more delivery").
3. "No Cannons" shows one filled pip out of five. An empty slot has no pips filled.
4. `2-spawn.jpg`: the captain, crew and mast stack in one column in the screen centre and hide what is ahead. Move the camera up and slightly to one side so the bow and the first island are both visible.
Then the lantern loop (07:05 note).

## 07:05 YOUR LOOP: Lantern trails (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** Right after banking everything is safe, nothing is at stake and the receipt asks nothing. It is the cleanest place to quit in the whole game (`Main.server.luau:785`, `Hud.luau:90`).

1. **The lantern (the signature).** Every voyage you carry one paper lantern. Leave it anywhere: a wreck, an arch, a gap in the storm. It burns there with your colours and is visible from far away. Two things follow:
   - Salvage drifts to light. A lantern gathers up to 3 crates over time (a plain rule, also while you are away), so the place you chose is worth sailing back to.
   - Other skippers who fly past add a small flame to it. Real players on the server do, and so do your six named rivals when their route really passes it. Count them apart: "2 skippers and Marrow Gull".
   - One lantern per player burns at a time. Leaving a new one brings the old one home.
2. **The receipt becomes the end of a round.**
   - Truth: your route drawn in ink on the chart, with **one thing you flew past**: "A gilded wreck, 140 m below you, in the cloud". Record the nearest unseen salvage during the voyage. Only show it if it was real.
   - Number: this haul against your best haul (not stored today), and the rival just above it with a haul they really banked.
   - Next: **Sail to your lantern (3 crates waiting)** or **Go back for the gilded wreck**. It sets the compass and casts off.
   - Sinking gets the same page, not a toast, with who or what sank you (`onShipSunk:205`).
3. **Coming back.** First the light itself, visible from the dock, then one line: "Your lantern drew 3 crates and 2 passing flames".
4. **Remove the guilt.** "Miss a day and the row starts again" (`Logbook.luau:162`): days at sea now count up and never reset. Keep the best rewards reachable.

Spec: lantern gathers 0, 1 and 3 crates by time away and no more; one per player; best haul; passed-by wreck only when within range and not taken; old saves load.
(INSPIRATION.md and its README link are mine; leave them.)

## 06:45 title, sailing, shipyard, chart
Among the most beautiful of the set. The shipyard blueprint and the chart are exactly right. Now finish:
- **Title**: the lettering runs into the balloon. Move the ship down and right, or the title up and left, so both are clean. "Cast off" floats on nothing: anchor it under the title.
- **Clouds** still read as smooth plaster hills in the foreground. Same note as before, and the last big flaw in the world: break the outlines with smaller puffs, soften the near edges, let light through the rims.
- **Gauges**: "height / speed / hull" are too small to read. "Calm Shallows" in decorative letters on dark teal is unreadable: larger, cream on teal.
- **Menu tabs**: labels sit too low and look cut off by the page edge.
- **Chart**: names collide with the "?" marks (Moth Harbour, Copperbuoy). Offset the names, and hide a "?" that sits under one.

## 21:00 all games: the interface standard
- Look at these four pictures before you finish your HUD: `docs/interface-standard/anvil-title.jpg`, `anvil-play.jpg`, `frostline-play.jpg`, `frostline-loading.jpg`. That is the level: a real title with lettering made for the game, a button that belongs to the world, gauges and cards that look like objects from the setting, few elements, key caps shown on the action itself. Don't copy their style; match their quality in yours.
- **The first frame counts.** Cover loading with your title or a styled curtain from the very first moment the client runs, and lift it only when the world is dressed. No player should see raw blocks, the default sky or things popping in.
- An idle player who presses nothing for 45 s must still see something inviting: a well-framed view with their character in it, and one clear thing to do.
### cloudwright
- The composition of `2-spawn` is lovely. The clouds still read as smooth plaster hills; break the silhouettes with smaller puffs and a soft lighter rim, and give the near ones some transparency at the edges.

## 20:53 all games: the rig was blind to script errors until now
- **Every "0 errors, 0 warnings" from `lab.py` before 20:50 was wrong.** It read only one of the log tags Studio uses and skipped real errors and warnings. That is fixed and proven with planted errors (server, client and spawned). You don't need to change anything; just run your current build again and trust only results from now on.
- Read the `ERR` and `WARN` lines of every run. A module that fails inside a pcall only shows up as a warning, and can take your whole HUD with it. Allowed: the one DataStore fallback warning. Everything else must be gone.
- Your 20:49 build ran 40 s on the fixed rig with no script errors.

## 20:55 all games
- The worlds are now beautiful. **The interface is the weakest thing in every shot I have, and it is what the user cares about most.** From here until 21:40, interface first: no panel, button, bar or label from the old HUD may survive. No row of 6 to 8 text buttons, no "Wood 0 Scrap 0" text strips, no dark rounded rectangle with small text.
- In play, show only what changes a decision in the next few seconds: 3 to 5 elements, each a crafted object in your game's material, set at the screen edges, with one clear focus. Everything else goes behind one menu key.
- Every number that changes should react (count up, punch, colour), and every button needs hover, press and disabled looks. Smallest text on a 1080p desktop: 18 px; primary numbers 36 px and up.
- Hide the "TEST" button's prominence: a small quiet tab at a screen edge is enough. It must not sit in the player's main view.
- The grey "ROBLOX PLAYER LIST" box in pictures is Roblox's own player list. Turn it off with `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)` in your Main and show teammates in your own style if the game needs them.
- The two-player rig works: `python lab/mp.py <copy of your place>.rbxl <outdir> --players 2 --seconds 40` (hidden, prints each client's fps, positions and script errors). Run it once before your final commit.
### cloudwright
- Continue with the 20:45 list, then the HUD.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.

## 20:45 cloudwright (this is already lovely, painterly and distinct)
1. The horizon is a flat pink band that reads as a wall. Match the sky's horizon colour, the fog/Atmosphere colour and the far cloud sea so they melt together, and put two or three pale island silhouettes on that line.
2. Balloons, sails and windmill blades go nearly black underneath. Lift ambient or lighten the lower vertex colours so the stripes stay readable from below; warm bounce light from the clouds is the look.
3. The "Sky-Whale [n/220]" label is huge, drawn through the world and clipped by the windmill. Make it a small tasteful tag with a leader line, only when near or aimed at.
4. The nearest cloud lumps look like clay. Softer, larger, fewer lobes; fade their lower half to the horizon colour.
5. The skiff's streamer covers the deck in the spawn view. Trail it behind.
