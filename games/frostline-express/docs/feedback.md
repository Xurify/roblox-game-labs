# Lead notes (newest first; act on these before new work)

## 09:47 play-tester, round 1

Played five runs, about 8 minutes: two first-voyage runs and one voting run on the 09:32 build, two left-behind runs on the 09:39 build. No script errors. Pictures are in `scratchpad/review1/`, written as `R/` below.

**Already great, keep it:** the platform and title (`R/frostline-express/p2/p01.jpg`), the sleeper car (`R/frostline-express/p2/pr7.jpg`), the split-flap board, the tunnel clue "A cook's hat." with two lit eyes in the dark (`R/fl2/off/o5.jpg`), and the Gazette (`R/frostline-express/p3/c3.jpg`). This is the best looking game of my five.

1. **The first job is a black screen.** I followed the marker to "Shovel coal to raise steam" and the picture went fully black for about 10 s, with only the HUD left (`R/frostline-express/p2/p02.jpg`, `R/frostline-express/p2/p03.jpg`, clock 0:16 to 0:06). The camera is inside the engine. I saw it in two runs. I missed the coal and did my first task 43 s after entering the game. Fix: in the cab, hold the camera at a fixed point behind the player inside the open rear of the cab, or fade every engine part between camera and head. Then check a player who walks straight at the marker gets the "Shovel" prompt within 10 s.
2. **The next voyage opens with the last voyage's news.** About 5 s after boarding, still at the depot with DEPARTS 0:43, I got "Poison in the pot! It was found in the Dining Car.", "Jory suspects Hollis!" and "Jory subdued Hollis: a TRAITOR! Off to the brig." (`R/frostline-express/p3/n2.jpg`). All of that happened in the voyage before. It reads as if the traitor is already caught. Likely cause, from reading the code and not proven: `src/server/MatchService.luau` sets `lastEventIndex = 0` before the new state is in place, so the old events are sent again. Fix: set it to 0 in the same step that assigns the new `MatchService.state`, and clear banner and toast queues on the client at a new voyage.
3. **The Gazette says untrue things to a left-behind player.** I was left behind before stop 1 and pressed "Next train now". Stops 1 and 2 correctly say "You had been left behind.", but stops 3 and 4 say "You kept your hands in your pockets. You did not vote." and the headline says "Corwin let a habit slip 11 times. You never saw it." (`R/fl2/off/n1.jpg`). I was not on the train, and most of those slips were played out in a blink after I left. Fix: once left behind, every later stop says so, count only slips up to the moment the player left, and use a headline such as "Corwin fooled the crew after you were gone."
4. **"Same crew, next train" ignores the keyboard, but the mouse works.** E and Space did nothing while the Gazette was up (`R/frostline-express/p3/c6.jpg`, `R/frostline-express/p3/n1.jpg`), and the button shows no key cap, while other buttons in the game do. With a mouse click (09:39 build) I stood on the platform 1.2 s later and was in the train at 8.2 s, with a new role, Hunter. That is a good pace. Fix: show an E key cap and bind E, Enter and gamepad A.
5. **Left behind is much better now, one step more.** In the 09:39 build I stood on the caboose with a clear card, "Left behind, not beaten. Who is the traitor? Tap to hang your red lamp.", and a "Next train now" button that opened the Gazette within 3 s (`R/fl2/off/o3.jpg`). So the 311 s wait is gone for a solo player. Still weak: all seven suspects are the same white hat in a coloured dot, and two are green, two red and two blue. Fix: use the toy portraits from the vote card, and number keys 1 to 7. In that run the Tester put me off the train, not a real vote.
6. **The crew stands on top of the player.** Four big heads fill the lower half of the dining car (`R/frostline-express/p3/h5.jpg`), and a cook stands inside my body (`R/frostline-express/p3/o2.jpg`). At the alarm it is fine: 3 to 4 of 8 were near it, not all. Fix: bots keep 5 studs from a human, take separate standing spots per car, and fade when closer than 4 studs to the camera.
7. **Vote card: lines are no longer cut, but it hides the reason.** All eight cards read well, names 25 px and one 21 px line each (`R/frostline-express/p3/h4.jpg`). "1 clue fits" does not say which. Fix: name it, for example "Cook's hat fits".
8. **Broken scenery at the second depot, and overlaps.** After "Same crew, next train" big dark blue blocks float over the platform and a huge dark wedge fills the right third of the picture for the whole 6 s wait (`R/fl2/again/r2.jpg`, `R/fl2/again/r3.jpg`). The train was in a tunnel when I pressed "Next train now", so my guess, not proven, is that tunnel and trees are not cleared. Fix: remove all moving scenery before the depot shows. Also: "Night train arrives safely" runs under the Gazette's close button (`R/fl2/off/n1.jpg`); the Night Merchant's ember counter covers the title board (`R/frostline-express/p2/m2.jpg`). The hearing drops to 31 fps with a 210 ms stall. Footsteps on wood played 328 times in 152 s: only play them within about 25 studs.

Scores: interface 8.5, world 9, fun 6.5. Fixing items 1 and 2 lifts fun most.

## 09:40 lead, final polish list
Great already, do not touch: the title, the carriages, the Gazette, the traitor reveal.
1. The biggest design hole of the whole set: voted off early means watching for 311 s. Give the left-behind player a real part: for example they ride the handcar behind the train as a ghostly signalman, see the train's silhouettes from outside, can throw switches or light one lantern per stop as a hint the crew can read, and may guess the traitor for a bonus. Or offer "Next train now" at once without losing the case file. Whatever you choose: something to do within 10 s, and never a dead wait.
2. Small print on the phone; the job tag covers the distance marker; the Casebook tabs touch the top edge; long habit lines are cut on the vote card.
3. Bots crowd at one alarm: two go, the others keep their own jobs.
4. Two-player run on the final build beyond the depot.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("wood")` inside, "snow" outside, and switch on the door: the wind must slam in when it opens and choke when it shuts.
- **The whistle** is your signature: `tone` chord {0,3,6,9}-ish, chorus 0.5, drive 0.3, a 0.15, hold 1.6, a small upward `to` 1.03, `far`, long wet tail. Heard at departure, at each station and once at the wrong moment.
- **The beast**: never loud first. A low `rumble` under the floor, lamps rattle, the waltz loses its tune, then silence, then the roar with duck 0.8.
- Clickety-clack follows train speed and is the beat of the music; when it slows, the player knows something is wrong.
- **Case file solved**: three stamps on the beat, then the waltz returns in major with `choir`.
- Loops: wind `rec = "amb"`, fire `rec = "amb2"`.

## 07:12 lead: this went from plain to a film, now make it readable
Great and keep: the title, the split-flap station board, the ticket card, the black figure with lit eyes. From `latest/`:
1. `4-moment.jpg`: "A Engineer's hat." is wrong English on the most dramatic frame of the game. Write the article per role ("An engineer's hat."), and add a spec over every role name.
2. Text is small: "Coat Moss, tread Diamond", "NEXT STOP", "Signal/Casebook/Depot", "13 paces", and the task card are about 11 to 14 px at 1080p. Minimum 18, and the current task should be the biggest thing after the board.
3. `3-play.jpg`: the corridor is close to black where the player has to walk. Add wall lamps with warm pools every few metres, so darkness is an event (the tunnel) and not the normal state.
4. `3-play.jpg`: the camera sits so close to the clock and door that they fill a third of the view. Pull the camera in smoothly or fade what stands between.
5. `1-title.jpg`: a second small train icon floats alone in the middle at the bottom. Remove it, or make it the loading marker on a track line.
Then the case file loop (07:05 note).

## 07:05 YOUR LOOP: The case file (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** After 11 minutes of suspicion the Gazette says who the saboteurs were but nothing about what *you* did or missed. Then 20 to 65 s of waiting, and the next crew are strangers: `Match.luau:229` reshuffles the names, so nobody is ever met twice. In a game about reading people, that throws away the skill.

1. **A cast that stays.** Twelve recurring passengers with fixed name, face, coat and manner. Each has **one tell**: a small visible habit (polishes his glasses, hums, stands too close to the boiler) that shows often when they are the saboteur and rarely when they are not. The tell is real and constant. Roles stay fully random; never rig them.
2. **The case file (the signature).** The Gazette opens to a timeline of the journey: the four stops as punched tickets, and at each one what really happened beside what you did. "Stop 2: Ines cut the brake line. You were shovelling with her." "You voted for the cook. Wrong." All of it is already in the match state at `finishVoyage` (`MatchService.luau:517`).
   - Number: **Your nose: 2 of 3 right**, with your best and the next mark. If you were the saboteur: how many stops before anyone suspected you.
   - Next: **Same crew, next train**. When every human has pressed, skip the rest of the wait and the depot clock: moving within 8 s.
3. **The notebook.** A page per passenger, filled only by what you have seen: trains shared, times guilty, and the tell once you have watched it twice. Open it in the depot and at hearings, where it helps.
4. **Coming back.** After the title, the conductor's line with a real count: "Ines and the cook are aboard. You have shared 4 trains." Read `lastPlay` before `Profiles.luau:82` overwrites it.

Also fix: solo shows "1 crew bond bonus" (it prints the multiplier); `Meta.nextGoal` is sent and never shown.
Spec: tell frequency guilty against innocent over 2,000 voyages; nose score with zero votes, all right, all wrong; notebook grows and never resets; the traitor win rate stays inside its current bounds.
(INSPIRATION.md and its README link are mine; leave them.)

## 21:05 title (latest/1-title.jpg)
- **Beautiful. This could be the store page.** Aurora, the engine with its number plate, the platform.
- The lamps are lit but give no light: flat yellow discs. Give each bulb a soft glow and a warm pool on the platform, and let a few snowflakes catch it. The headlamp should throw a visible beam.
- The front lamp post cuts through the right third in dark green. Move it or the camera a little so the station's lit windows show instead.
- "Frostline / Express" has a wide gap between the lines. Tighten it into one lockup, and use a train or star detail in place of the plain gold rule.

## 21:00 all games: the interface standard
- Look at these four pictures before you finish your HUD: `docs/interface-standard/anvil-title.jpg`, `anvil-play.jpg`, `frostline-play.jpg`, `frostline-loading.jpg`. That is the level: a real title with lettering made for the game, a button that belongs to the world, gauges and cards that look like objects from the setting, few elements, key caps shown on the action itself. Don't copy their style; match their quality in yours.
- **The first frame counts.** Cover loading with your title or a styled curtain from the very first moment the client runs, and lift it only when the world is dressed. No player should see raw blocks, the default sky or things popping in.
- An idle player who presses nothing for 45 s must still see something inviting: a well-framed view with their character in it, and one clear thing to do.
### frostline-express
- The enamel board, gauge and ticket card are exactly right. On phone they hold up too.
- The cab interior is still too hot: glowing window frames and orange walls flatten everything. Lower the lamp intensity, let the blue night in through the windows, and keep the firebox as the single hot spot.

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
### frostline-express
- Continue with the 20:45 list, then the HUD.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.

## 20:45 frostline-express (the platform with the aurora is the best single frame so far)
1. The headlight cone is a flat triangle with hard edges in the sky. Use a Beam or a cone that fades to nothing at both the far end and the rim, or drop it for a glow plus falling snow lit in front of the lamp.
2. Exterior oranges are too hot: the bench and suitcases jump out before the train does. Move the bench to dark green slats or walnut and take the cases down about 20% in saturation.
3. Dining car: the layout is terrific, but everything is lit evenly, so it looks like flat colour. Drop ambient, let each table lamp throw a warm pool, cool moonlight at the windows, darken corners. Lamp shades, plates and the pot are pure orange; use cream shades with a warm glow, white china, copper.
4. Goblets and lamp shades are visibly low-poly up close: 14 or more sides for round things near the camera.
5. HUD next: enamel signs, brass gauges and a paper route map, matching the depot sign.
