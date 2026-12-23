# Lead notes (newest first; act on these before new work)

## 09:48 play-tester, round 1

Played four runs on the 09:32 build, about 8 minutes: one full natural round of 181 s as a toy plus the next round, one tour as the Collector and through the book, one map tour, one button run. Then two runs on the 09:47 build: a second map tour and an iPhone XR run. No script errors. Pictures are in `scratchpad/review1/prop-panic/`, written as `R/` below.

**Already great, keep it:** the results card with the polaroid of me and the villain, "Next mark: 1.0 m" and "Hide as the reading lamp" (`R/p1/s16.jpg`) is the best end of round of my five games. E had me playing again in 1.3 s, as the lamp, in a "Lights out! Double pay" round (`R/p1/s17.jpg`). The stitched cloth interface, the sleeping clock and the button shelf belong to this world and to no other game. The album is lovely (`R/phone/p5.jpg`).

1. **A post hides the villain at the best moment.** While "Don't sneeze! Pinch your nose" was up, a dark door post covered a large part of the picture, right where the Collector stood (`R/p1/s12.jpg`, also `R/p1/s08.jpg`). In the bedroom a shelf turned glassy and that works (`R/maps/Tiny-2.jpg`), so do the same for door posts, walls and clocks, and when the Collector is within 15 studs swing the camera so both he and I are in the picture.
2. **The results card arrives in pieces.** In the 09:32 build "0.0 m" and the lines float over the fireplace with a plain dark rectangle above (`R/p1/s15.jpg`). In the 09:47 build the card is there first, but as flat green and flat cream, without cloth, ribbon or photo, and the textures pop in later (`R/maps2/Manor-res.jpg`, then `R/maps2/Manor-curtain.jpg`). Fix: preload the cloth, paper and ribbon images at boot, bring in the card whole, then develop the photo, then count the number up.
3. **The Collector blocks his own view.** As the hunter his back and sack cover the middle of the screen, where the toys are. Fix: shoulder camera about 4 studs to the right and 2 up, and fade him to half when a toy is behind him.
4. **The prompt sits on my face.** "Be the beach ball" covers the lamp's top half and eyes at spawn (`R/maps/Tiny-1.jpg`). Fix: anchor the tag to the prop it speaks about, and push it aside when it overlaps the player.
5. **Hot spot on the rug.** A blown-out spot sits under the button shelf and washes out the toys on shelf slots 2 to 4 (`R/maps/Tiny-0.jpg`, `R/maps/Manor-2.jpg`). In the 09:47 build it is gone in the manor and still there, in yellow, in the attic (`R/maps2/Tiny-1.jpg`). Fix: cut that light to a third.
6. **Maps: solved in the 09:47 build, and lovely.** Attic Nook has plank walls, beams, a round window on a sunset, trunks and a rocking horse (`R/maps2/Tiny-1.jpg`). Moonlit Manor has a stone chequer floor, two suits of armour, a lattice window, shields and spears (`R/maps2/Manor-2.jpg`). Neither feels like Willow House any more. One wish: the manor is blue on blue, so armour, wall and floor melt together (`R/maps2/Manor-3.jpg`). Add two or three warm candle pools and make the armour paler silver.
7. **Phone: the bottom edge cuts things off.** On the iPhone XR the thumb buttons are right: big, in an arc, no key caps (`R/dev/p1.jpg`). But the shape badge ("Teapot", "Story Books") and the big button's label ("Be the vase") are cut in half by the bottom edge: the badge text runs to y 441 and the label to y 428 on a 413 high screen. The coin panel also covers the last keys in the top tray, and the "rolled a rare Frosted Toolbox!" banner covers the prompt (`R/dev/p2.jpg`). Fix: lift badge and label about 35 px, shrink the tray, and hold the banner while a prompt is up. The curtain wait is good, a hall with giant books where you can try shapes (`R/maps2/Manor-0.jpg`), but the badge there still has an empty name line above "Try on any shape you like".
8. **Sound.** In 204 s the fire crackle played 517 times, the clock 335 and the heartbeat 158, but sneeze, taunt, hit and reward never sounded in my natural round. Fix: crackle as one loop, ticking only in the last 30 s, and check that a won round and a finished key have a loud happy sound.

Scores: interface 9, world 9, fun 8.

## 09:40 lead, final polish list
Great already, do not touch: the letters, the vase with a cold, the villain, the album.
1. Moonlit Manor and Attic Nook reuse Willow House's furniture. Give each at least six pieces of its own (manor: suit of armour, candelabra, throne, harpsichord, bust, chandelier; attic: trunk, dress form, rocking horse, telescope, birdcage, old radio), its own light and its own wallpaper or beams, so a new map feels like a new place.
2. See your last three fixes with your own eyes: curtain wait, thumb buttons, badge name.
3. In 3-play and 4-moment the "Don't sneeze" cloth covers the row of small icons under it. Hide one or move it.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("room")`, "hall" in the big toy hall. Material: clockwork, music box, tin.
- **Grand in a tiny world**: the Collector is huge. His steps are `thud` + `rumble` + rattling toys near you, with `power` by distance, and his breath is above you.
- **The closest shave**: as he leans in, the music box slows (lower the pitch of each note `to` 0.9), the heart takes over, then only his breathing. When he turns away, one bright chord and the box runs again.
- Morph: ratchet clicks, a pop, then each prop's own little voice (cup clinks, drum booms, plush squeaks).
- **Lights out**: a big switch clunk with a hall tail, everything drops for 400 ms, then a single music-box note.
- Air loop `rec = "amb"`.

## 07:08 lead: lovely toy box, one text problem
Great and keep: the felt book, the stitched ribbons, the toy strip, the eyes on props. From `latest/`:
1. `3-play.jpg`: "Pick a shape, find a spot", the Taunt/Freeze/Decoy labels, "Lv 1" and "Willow House" are about 11 to 13 px at 1080p. Minimum 18. Drop the ones the player does not need instead of shrinking them.
2. `3-play.jpg`: a large flat pale wall slab on the left and a flower prop pushed into the camera at the bottom. Fade or hide any prop between camera and player, and paper that wall like the others.
3. The doorways are black holes. Put a warm spill of light or a dim hallway behind each.
4. "New Propdex form: Globe +10": rename it. "Propdex" leans on somebody else's brand; the book already calls it "Toys met".
5. `1-title.jpg` is a blank purple frame. If that is the closed curtain, open it within 1 s and show the logo on the curtain while it is closed.
Then the solo Collector bug and the polaroid loop (07:05 note). The bug comes first.

## 07:05 YOUR LOOP: The closest shave (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**0. Fix this bug before anything else.** Alone with bots you are a toy in rounds 1 and 2 and then the Collector in **every** round after that (`Round.luau:396-453` takes the first player with the default preference, and `roundsSinceHunter` is written but never read). The hiding game disappears about 7 minutes in. Collector at most once every 4 rounds, longest wait first, and ask first: "Your turn on the stairs?". Spec it.

**Why the loop.** The delicious part of hiding is something you cannot see: how close they came. The game knows ("Close call!", `Round.luau:958`) and never shows you.

1. **The polaroid (the signature).** At the end of the round, an instant photo drops onto the sewing box and develops over 2 s: *his* view at the closest moment, with you in it. A ViewportFrame of that corner of the room from the Collector's eyes at the recorded position. Caption in handwriting: "He walked past you 4 times. Closest: 0.9 m".
   - If you were caught, the photo is the moment before, and says why: "You moved." or "Wrong shelf: teapots live in the kitchen."
   - As the Collector: the toy you walked past most. "Mabel was the teapot. You passed her 4 times."
   - Number: closest shave without being caught, for each toy shape. Stamp a best, then the next mark.
   - Next: one big button with a real suggestion: **Hide as the teapot (no photo yet)**. It sets the shape, and when every human has pressed, the next round starts within 5 s (today 31 s with nothing to press).
2. **The album.** One page per toy shape with its best photo; empty corners where there is none. Put it in the bedroom as an object you can open.
3. **Coming back.** The album lies open at your last photo. Say the login line after the curtain, not behind it. Days count up and never reset.

Also: `latest/1-title.jpg` is a plain dark purple frame. If the title really starts empty for seconds, fix it; if the shot was early, retake it. "lights out" labels any bonus: name the real one.
Spec: closest distance while hidden and uncaught; passes counted once per approach; best per shape; hunter turns over 12 solo rounds.
(INSPIRATION.md and its README link are mine; leave them.)

## 21:05 the interface is now far behind the room (latest/2-spawn.jpg)
- The room is the most charming set of the eleven. On top of it sit the old HUD's dark boxes with tiny text and five square text buttons (KEY, TAUNT, LOCK, DECOY, BE TEDDY), plus HUB and TEST. That is now your most important job; nothing else until it is replaced.
- Build it from the toy room: stitched felt patches with buttons, a wooden toy clock for the round timer, a wind-up key for the key action, paper luggage tags for names, building blocks for the score. Show only the actions that work right now, each as an icon with its key cap.
- Title: letters cut from felt or toy blocks, resting on the rug in the scene.
- The "Chat '/?' or '/help'" line is in this picture. Your project file has the fix now; check that it is gone from a new build.
- Your avatar is a dark default character in a pastel toy world. Dress the player as a toy or a child in pyjamas, so the hero belongs here.

## 21:00 all games: the interface standard
- Look at these four pictures before you finish your HUD: `docs/interface-standard/anvil-title.jpg`, `anvil-play.jpg`, `frostline-play.jpg`, `frostline-loading.jpg`. That is the level: a real title with lettering made for the game, a button that belongs to the world, gauges and cards that look like objects from the setting, few elements, key caps shown on the action itself. Don't copy their style; match their quality in yours.
- **The first frame counts.** Cover loading with your title or a styled curtain from the very first moment the client runs, and lift it only when the world is dressed. No player should see raw blocks, the default sky or things popping in.
- An idle player who presses nothing for 45 s must still see something inviting: a well-framed view with their character in it, and one clear thing to do.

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
### prop-panic
- Best room of all eleven: wallpaper, rug, toy train, sleeping clock. Do not lose this look.
- The HUD on top of it is still the old one. Felt panels, sewing-button buttons, brass wind-up keys and the felt heart, as in your direction file.
- `spawn3.jpg` still shows the old chat window; confirm it is gone after the project-file fix.
- Now make the play as good as the room: becoming a prop needs a squash, a puff of stuffing and a pop; the blinking eyes on hidden props must be readable at a glance; the seeker's approach should be felt (floor creak dust, heart, light sweeping).

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.
