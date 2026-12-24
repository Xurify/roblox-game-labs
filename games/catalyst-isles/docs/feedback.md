# Lead notes (newest first; act on these before new work)

## 2026-12-23 the owner on One Spark
- A daily thing makes no sense on Roblox, and "what is One Spark?" It has to explain itself, and there has to be something left to do after three throws.
- Built: a row of courts, one throw each, a goal on the wall, until you miss. Reasons in [decisions.md](decisions.md). Everything below about one court a day, three tries and yesterday's court is history.

## 09:45 play-tester, round 1
Build of 09:26, played 106 s in the town with real keys, plus three throws of One Spark (twice), one full duel with a rematch, and the menus. No script errors, no warnings. Pictures are in `scratchpad/review1/catalyst-isles/`.
**Already great, leave alone:** the white Greek town, the mosaic plaza and the glass flasks. First chain burned and "First Spark chest! +60 shards" 4.7 s after I got control, with a superb green burst (`a/c-chain1.jpg`). One Spark is the clearest loop of my six games: throw, a gold line draws the chain, "Half a tile short", then "5 of 12 urns, beat 13 of 24 openings, best possible 12, Throw again (2 left)" (`b/d-slate1.jpg`). The tile-framed menus look finished and match the world (`m/m-isles.jpg`, `m/m-exchange.jpg`).

1. **BLOCKER: the Codex tab is dead to the mouse, and I found out why.** On the 09:48 build, clicks on the middle or top of the tab left the old page open every time (7 of 7), while the lower tabs worked (scratchpad/review1/cat-codex/b/codex1.jpg). Roblox's own chat window lies invisible over the top left of the screen and takes the click: with chat switched off, the same click opened the Codex at once (scratchpad/review1/cat-codex/d/chatoff.jpg). A click near the tab's lower edge also works. `Screen.closeChat()` does not help: `ChatActive` still read true. Fix: `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)` while the menu is open, and on again when it closes; Primal Hunt already does this (`src/client/Ui/Menu.luau` line 164). The page itself is lovely (scratchpad/review1/cat-codex/c/who88.jpg), it just cannot be reached. Chaos Channel, Cloudwright, Doppel Agents and Sandsail also only set `ChatActive`; I did not test their top left corners for this.
2. **The title letters cover the orrery: yes.** Both tile rows sit right on the sphere (`a/t2.jpg`), and while they fly away they cross the first hint (`a/a-land.jpg`). Put the letters in the lower third or left third, orrery clear on the other side, and hold the hint back until the last tile is gone.
3. **Rival name plates pile up: yes.** Ashwyn's plate sat on Ember's when they fought (`a/e-fight1.jpg`). Show the full plate only for the rival you hit last or aim at; others get just a thin health bar. Push plates apart when they are within 60 px.
4. **Unlock cards cover the fight.** "Frostfen Reach is open" lay over the middle of the screen while I had 19 health, on top of a second message about me (`a/e-fight3.jpg`). I was knocked out 7.5 s later. In a fight, use a small chip at the top edge; hold the big card until 3 s without damage, one at a time.
5. **The duel rival does not fight.** My mage stood on one spot the whole match. The clock ran from 1:52 to 0:51 at 0 to 0 and I still had 100 health (scratchpad/review1/catalyst-isles/b2/duel16.jpg to scratchpad/review1/catalyst-isles/b2/duel88.jpg); then I threw flasks from the same spot and won 5 to 0. It feels like a dummy, and 5 to 0 with no danger is not a win. Likely cause, from reading the code: `src/server/Bots.luau` line 238 makes every bot ignore a player in `Bots.sheltered`, and `src/server/Modes.luau` (`teach`, `endLesson`) keeps a newcomer sheltered for up to about 175 s, also inside a duel. Fix: clear the shelter when a duel or a raid starts, and check that the rival then throws within 5 s.
6. **Two endings have no real next step.** The bank card is good ("Your best run yet, 124 shards, best 124, next mark x12", scratchpad/review1/catalyst-isles/a/g-bank1.jpg) but has no button at all. The duel card says "Victory, 5 to 0, 1016 +16" and "Again" (scratchpad/review1/catalyst-isles/b2/result.jpg): no rival name, no true line about how you won, nothing new promised. Fix: bank card gets "One Spark (3 tries)" on E; duel card shows the rival's face, your best chain, and a button like "Fight Ashwyn, rating 1040".
7. **Loose triangles and stains on the ground.** Big flat blue and coral shapes lie around like lost geometry, one always under the player's feet, and dark teal blotches look like dirt (`a/a-land.jpg`, `a/d-after.jpg`, `a/e-fight5.jpg`, `m/t4.jpg`). They are the one thing that makes this world look unfinished. Remove them or set them into the mosaic as proper tiles. Second look problem, the number 1 reads as a capital I: "I24" shards, rank "I", "of I2 urns" (`a/g-bank1.jpg`, `b/d-slate1.jpg`). Use the menu's sans font for every numeral, or a serif with lining figures.
8. **Frame drops and missing sounds.** Heavy moments drop frames (PC was busy, treat as an upper bound): 245 ms at 32 s, 28 fps with 161 ms at 38 to 41 s, 39 fps with 149 ms at 41 to 44 s, all in big chains. Cap live fire and ice pieces, and reuse them. In 106 s with one knockout and one bank, these sounds never played: `dash`, `defeat`, `victory`, `hit`, `heavyHit`, `warn`, `explosion`. Being hit and being knocked out need the strongest sounds in the game. Also small: "+10 to bank", "Frostfen Reach 12%" and the left messages are about 14 to 16 px.

**One Spark, second time (09:47):** same loop, still excellent. Result 1.8 to 4.8 s after the throw, back to aiming 0.4 s after "Throw again", back in the town 0.4 s after "To the isles". Three tries gave 5, 2 and 1 urns.

**Duel:** queue at once, playing in a few seconds. "Again" had me fighting 4.8 s after the press; on the way it drops you in the town for a moment with the "Frostfen Reach is open" card in the middle (scratchpad/review1/catalyst-isles/b2/queue.jpg). Go straight to the arena and show that card on the way out. The arena itself is beautiful.

## 09:40 lead, final polish list
Great already, do not touch: the bay, the flask interface, One Spark, the voyage map.
1. The brown patches on the plaza look like slabs of chocolate and are the ugliest thing on the most beautiful floor in the set. At spawn there are five in view. Make them clearly a substance (glossy dark oil with a rainbow sheen, or low cracked clay with grass, whatever fits what they do), thinner, softer at the edge, and fewer near spawn.
2. Title: the letters cover the orrery, which is the best object in the shot. Move the camera or the letters so both read.
3. Name plates of nearby rivals pile up (2-spawn: three on one line). Fade and shrink with distance, never overlap, only the target gets the full plate.
4. Re-play One Spark, one duel and every menu on the final build; phone run; two-player run.
5. Nine cues never fired in a run: make sure each has a moment and check that they trigger.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("open")`, "stone" in the courtyard. Material: glazed ceramic, small and bright.
- **Chain reactions are your music**: each reaction in a chain plays its element plus a bell note at `step = chain index`, so a five-chain is a rising tune. Chain ends: `Sfx.chord` in key, one chord tone per element used.
- Each element needs its own body: Fire `air` rising + crackle, Frost glassy high notes with `wide`, Storm sharp crack then `rumble`, Stone thud + debris, Toxic bubbling glides, Wind `air` sweeping `to` 1.8.
- **One Spark**: total hush before the throw (`Sfx.duck(0.85, 0.3)`), a single thin tone while the spark flies, then the whole courtyard.
- Loops: sea `rec = "amb"`, wind `rec = "amb2"`.

## 07:12 lead: beautiful island, guide the eye
Great and keep: the white and blue town, the orrery, the two flasks joined by a reaction. From `latest/2-spawn.jpg`:
1. The goal says "Burn the green urn", but in this view the green urn is a dot on the right side, and a large plain white rock fills the lower left. Turn the spawn camera so the first urn is near the centre, 15 to 25 studs away, with a glow and an arrow, and put mosaic steps where the bare rock is.
2. "Frostfen Reach 0%" and "Bursts outward" are about 12 px at 1080p. Minimum 18.
3. The foreground cliffs are flat grey facets next to a richly detailed town. Add the same warm bounce light, a few cracks, grass tufts and a mosaic edge.
Then One Spark (07:05 note).

## 07:05 YOUR LOOP: One Spark (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** The default isle never ends, so there is never a result, a record or an "again". And `PlayerData.luau:68` overwrites `lastSeen` before anyone reads it, so coming back is silent.

1. **One Spark (the signature).** A tiled courtyard next to spawn with about 12 porcelain urns, each painted with the element inside. You get **one throw**. The chain spreads by your real reaction rules and ranges, urn to urn. How many break?
   - The layout is made from the UTC day number, so everyone in the world gets the same courtyard that day. Three counted tries, then free play.
   - Truth: where the chain died. The urn that was just out of reach gets a gold crack and its true distance ("Two tiles short"). Only say it when it is so.
   - Number: urns broken. Because the board is small, your Sim can play **every possible opening** and know the real spread. Show it as a row of small tiles: "Your spark beat 17 of 24 openings. Best possible today: 11". Honest, and it works for one player on an empty server.
   - Next: **Throw again (2 left)**. After the third: **To the isles**, with the day's reaction named so you can use it there.
   - Pick layouts where the best opening is at least twice the median. Reject dull ones in the Sim.
2. **A closing beat for a run.** Banking at a shrine is the natural end. Show a small porcelain slate: longest chain this run, shards banked, your best, the next mark. 3 s, never blocks movement.
3. **Name the one who shattered you.** `Economy.onKO` knows the killer and never says. Put the name and the reaction that did it on the "Mending with gold" screen: that is how players learn the reaction table.
4. **Ranked and raid results** need a real card with won or lost, rating change and **Again** (today you are dropped back in the world after 4 s).
5. **Coming back.** Yesterday's courtyard is drawn on the wall with the best opening marked: "Yesterday: 9 of 12. Best was 11".

Spec: same day gives the same layout; the solver's best is reachable; every layout is solvable; three tries counted; new day resets the board and never punishes a missed one.
(INSPIRATION.md and its README link are mine; leave them.)

## 21:00 after your new HUD (latest/3-play.jpg)
- The tile-and-flask interface is right: two flasks, the reaction they make in the middle, porcelain edges. Keep it and push it.
- **Flasks are your hero element; make them alive.** Liquid level = charge or cooldown, sloshing on throw, bubbles, a cork pop, a flash when ready. The middle plate should show the reaction as flask + flask = result, and punch when it goes off.
- Too small for 1080p: "0% to Frostfen Reach", "Bursts outward", "Rime Wyrm 6:12", and the 0. Minimum 18 px, main numbers 36 px. The bar with "9" is unreadable: what is it? Gold squiggles cover the fill. Give it an icon and a clean fill.
- "A rookie duelist wants..." is cut off and tells the player nothing. Say the act: "Freeze the rookie, then burn them", with the two flask icons.
- The enemy name tag is an unreadable white smear. Bigger dark text on a porcelain chip, or no name at all.
- The fire looks like clay carrots. Make flames glow and move: brighter core, transparent tips, flicker by scaling, embers, light on the floor. A reaction (melt, steam, shatter) must be the most spectacular thing on screen.
- The yellow haze at the screen edges dirties the white and blue. Remove it; clean sunlight and crisp blue shadows sell this place.
- On the title, the armillary sphere fights with the letters. Move the letters to the sky or the sphere below them, and don't let "ISLES" hang half off the top edge while the HUD is already in.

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
### catalyst-isles
- Continue with the 20:45 list. Your latest shot is from 20:33: please refresh `latest/`.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.

## 20:45 catalyst-isles (the orrery and blue-dome city are strong)
1. The plaza floor is a big plain field. Give it a composed inlay (radial mosaic around the orrery, border bands, worn paths to each stall) and raise the close-up texture resolution or drop the texture there; right now it blurs.
2. The bougainvillea reads as pink crystals. Use leafy clusters: many small folded petals over a dark green mass, hanging down walls.
3. The old HUD is still there. Replace all of it, including the "[G]" style key hints and whatever overlaps the player list, with the brass-and-enamel alchemist kit from your direction file.
4. Reactions are the reason to play: make sure the first one happens within 20 seconds and fills the screen with colour.

## 2026-12-22 first human play (the user)
- "Catalyst Isles has potential, but I'm a bit confused. Should I be able to just kill anyone as soon as I get in the game? Like what is all this chaos? Is this typical for Roblox games?"
- Cause: five rivals fighting each other from the first second, a small goal plate, unrelated goals between lesson steps, a bank light too faint to see.
- Built: calm start until the first bank. Waiting for the user's next play.
