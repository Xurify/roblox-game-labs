# Lead notes (newest first; act on these before new work)

## 09:44 play-tester, round 1
Build of 09:26, one heist played for 341 s with real keys, then a second run on the 09:36 build to the unmasking and into the next heist (I ended that heist early with the Tester Panel at 81 s), then a full heist on the 09:48 build. No script errors. Pictures are in `scratchpad/review1/doppel-agents/a/`.
**Already great, leave alone:** the cut-paper title and iris wipe, the hotel, the orders card, and GHOSTED (`e14_ghosted.jpg`), the best single moment in my six games. First intel came about 10 s after I got control, the first spotted-then-ghosted by 14 s. That is a superb first minute.

1. **The turret death loop is fixed. Two leftovers.** On the 09:26 build I was knocked out 11 times in 77 s (121 s to 198 s), dying about 2.5 s after each respawn while the eye said UNNOTICED (`p135.jpg`, `p180.jpg`, `p195.jpg`). On the 09:48 build I played a whole heist with 0 knock-outs and won it; the turret only locked on while I was EXPOSED, and "A turret sees you. Get behind something" now says so (scratchpad/review1/doppel-fix/a/p136.jpg).
   Leftover one: it keeps firing after you have won. From "CLEAN AWAY" to the curtain it shot at me 9 more times (health down to 82 in the picture), with a red beam and red edges across the victory (scratchpad/review1/doppel-fix/a/e145_rankup.jpg). Stop all turrets and guards when the phase turns to results. Leftover two: give 3 s of protection after a respawn, so this can never become a loop again (I was not knocked out in the new build, so I have not seen a respawn there).
2. **The way back up or down is not explained.** After the vault opened a second time I was in the Mezzanine Cafe with the marker saying "12 m" through the balcony door, while the vault was one floor below (`stuck242.9.jpg` to `stuck329.6.jpg`). My script found no path, so part of this is mine. A player still needs help: when the goal is on another floor, point the marker at the stairs and write "Downstairs".
3. **Banners cover the orders card.** RANK 2, the rank-up and EXPOSED all land on top of it (`e10_intel.jpg`, `e47_rankup.jpg`, `e118_exposed.jpg`), just when the order changes. Put them in the free band under the eye. The DONE stamp also prints over "The case is yours" (`e119_copy.jpg`): stamp the corner.
4. **Small things at the unmasking.** The curtain and the front page disagree: Bramble 0:10 against longest cover 0:08 in one heist, Vesper 0:13 against 0:15 in the next. Explain it or show one number. "Beat Bramble to it": to what? Write "Beat Bramble to the vault". You stand in an empty room for about a second before the curtain (scratchpad/review1/doppel-late/a/u01.jpg): close it over the hall. Hide "0 You, 0 Bramble" until somebody has a point.
5. **See-through guests smear over the picture.** When the camera is behind a crowd, several ghosted guests stack over the player (`p150.jpg`, `p195.jpg`, `p302.jpg`). Fade guests between camera and player to fully invisible and keep only their shoes or shadow. At 86 s a column hid me completely (`e86_intel.jpg`): pull the camera in.
6. **Small and faint text.** Marker distances ("5 m", "12 m") are about 11 px; make them 20 px on a paper tag. WRONG OUTFIT is a dark stamp on dark. Room signs hide behind the orders card (`p60.jpg`, `p75.jpg`).
7. **Footsteps drown the room.** Other people's shoes played 1,335 times in 341 s, about 4 a second. Play only the 2 nearest people within 25 studs, and louder when one is behind you: then footsteps become the tension you were asked for.
8. **Frame drops** (PC was busy, treat as an upper bound): 299 ms and 30 fps when the vault opens at 87 s, 169 ms and 31 fps at 127 s. Build the vault-open effect before it is needed.

**Loop: it works, and the unmasking is a showpiece.** Curtains, three dark figures, "WHO WAS BESIDE YOU", then the lights and masks one by one: "The gentleman in black, beside you for 0:09, only a guest", then AGENT MAGPIE, then AGENT BRAMBLE (scratchpad/review1/doppel-late/a/u03.jpg, scratchpad/review1/doppel-late/a/u07.jpg). It takes about 6 s. The Midnight Gazette follows with a truth, a number (longest cover 0:08, next mark 0:10) and one button, "E Beat Bramble to it" (scratchpad/review1/doppel-late/a/gazette.jpg). E worked: new hall 1.4 s later, walking 3.7 s after the press, on another map ("Tonight: The Glasshouse", scratchpad/review1/doppel-late/a/again.jpg), and 9 s in "Bramble is here tonight, always a red coat and a fedora". That is the best reason to play again in my six games. Small fixes are in item 4.

**A whole heist won, start to next start (09:48 build, no Tester Panel):** first copy 0.3 s after control, first intel 10 s, GHOSTED 16 s, vault open 108 s, case 120 s, out 139 s. Front page "You walked out with the case, longest cover 0:15, next mark 0:20", Vesper 1 to 0, one button "Beat Vesper again" (scratchpad/review1/doppel-fix/a/gazette.jpg). From the press: new hall in 1.4 s, walking in 3.7 s, "Vesper is here tonight" 9 s after the press (scratchpad/review1/doppel-fix/a/again2.jpg). Escaping with the case while exposed, then GHOSTED at the last second (scratchpad/review1/doppel-fix/a/e137_ghosted.jpg), is the most exciting minute I played today.

**Stairs:** I saw no bot stuck on the stairs in any of three runs. My own walker did hang for 16 s on the frame of the Grand Hall door in the Gallery (scratchpad/review1/doppel-late/a/stuck32.4.jpg, scratchpad/review1/doppel-late/a/stuck43.8.jpg). Part of that is my script, but let the door frames not collide.

## 09:40 lead, final polish list
Great already, do not touch: the title, the ballroom, "Who was beside you", the Gazette. This is one of the best in the set.
1. Play one full heist on the final build after the stair fix, then the rematch. Nobody may stick on the stairs.
2. A rare outfit (Static, Velvet, Ghost) only changes the portrait. Wearing it must show on the figure in the hall, or the reward is a lie.
3. Phone: action icon and title.
4. 3-play is taken against a wall with half the frame empty. Look at the chase camera there: it should show the way out, not the wallpaper.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("room")`, "hall" for the unmasking. Material: paper, typewriter, finger snaps. Grand here means **tension**, not loudness.
- Upright bass: `tone` low, a 0.005, short r, `swing = 0.3`. Vibraphone chords: `tone` with `trem = 5`, hold 6 steps, quiet.
- **Suspicion**: as someone watches you, instruments drop out one by one until only the bass is left, then only your footsteps.
- **The unmasking**: every sound stops, one slow finger snap in the hall, a spotlight clunk, then a big-band chord ({0,3,7,10,14}, drive 0.4, chorus 0.6) as the mask comes off. A wrong accusation gets the same build and a sad slide `to` 0.6.
- Footsteps of others matter: `at` positions, so a player can hear someone behind them.

## 07:24 lead: title and wardrobe are poster quality
Great and keep: the cut-paper title, the starburst wardrobe, the grand hall. From `latest/`:
1. `2-spawn.jpg`: the player is see-through with sparkles right in the middle of the first view, so the first thing I see is a ghost. Fade in within 0.5 s, and keep the player solid unless a wall is behind the camera.
2. `5-menu.jpg` offers "Opera Black" twice with different art. Name the variants.
3. The guests are the game: give the first guest worth copying a clear pose and a light pool, so "Walk up to a guest" has an obvious target.

## 07:12 lead: gorgeous poster look, three things
Great and keep: torn paper frame, the eye, the checkerboard hotel, the orders card. From `latest/3-play.jpg`:
1. The orders card, the guard notice and "HUNTED" all say the same thing in three places. Keep the eye and the card; the notice only appears for new information.
2. The torn black edges eat about 5% on the left and right all the time. Keep them thin in calm play and let them close in when hunted, so the frame itself tells the danger.
3. "Dressed as a guest" at the bottom is the most useful fact of the game, and it is the smallest. Show the outfit as a small paper doll next to the eye.
Then the unmasking loop (07:05 note).

## 07:05 YOUR LOOP: The unmasking (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** Seven of eight spies lose every heist. The Gazette is a lovely page, but it names the thief and drops the thread: "TRY AGAIN" and a button that only closes. In a game about look-alikes, the best secret is never told: who was standing next to you.

1. **The unmasking (the signature).** Before the Gazette, about 5 s: the lights of a paper-cut ballroom come up on three guests you were near tonight, and their masks lift. "The waiter beside you for 14 s was Agent Magpie." "The countess you followed was only a countess." Once a second the server records who was within 10 studs of you while still disguised. Use real data only; fewer than three if there were fewer.
2. **The number.** Longest cover: the longest time you went unnoticed with a rival within 10 studs ("1:42"). Keep the best, stamp it, show the next mark.
3. **The dossier.** The spy who took the case (or took you down) becomes your open file, with a running score and **one true habit**. Give each of the bot agents a fixed character: a favourite kind of disguise, a favourite room, something they do under pressure. The bot really behaves that way, every heist. The file starts with one habit and fills in as you meet them again. This is what the player gets better at.
   - Button: **Take it back from Magpie**. Magpie is on the next heist; when every human has pressed, doors open within 5 s (today 14 s and the button does nothing).
   - Same strength as before. Only what you know changes.
4. **Coming back.** `Store.luau:92` overwrites `lastLogin` unread. After time away, a paper telegram slides under the title: "Magpie is on tonight's guest list. You 1, Magpie 2". No open file, no telegram.

Spec: nearest-guest record with nobody near, one, many; longest cover and best; habits stay fixed per agent and show up in at least 70% of heists; file score; old saves load.
(INSPIRATION.md and its README link are mine; leave them.)

## 06:45 title, foyer, wardrobe
The foyer is gorgeous (wallpaper, checker floor, staircase). The cut-paper style is right. Fix:
- **Title is the weakest screen.** The name is small, split into two scattered bits, and the top half is empty. Make DOPPEL AGENTS fill about 60% of the width as one lockup in cut paper with drop shadows, with the odd-one-out agent breaking into it. Let the line of agents shuffle, and let one glance at the player.
- **Spawn**: I can't see the player's own character in `2-spawn`. Show them, and make it instantly clear who "you" are.
- "Dressed as a guest" is cut off at the edge of its slip.
- **Wardrobe**: one card on a huge empty sheet. Fill it with the locked disguises as silhouettes with how to get each, like a sticker album.
- Milestone shots `3-play` and `4-moment` are missing: I want to see the steal-a-look moment and a chase.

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
### doppel-agents
- The mansion (compass floor, colonnades, coffered ceilings) is a real place now. Lovely.
- Everything is the same overexposed yellow. Saul Bass means few flat colours with hard contrast: bring wall brightness down by about a third, let corners fall to ink blue, push moonlight blue through windows, keep gold for lamps and trim only. Each room should have its own dominant colour (gallery red, server room blue, kitchen green-white, terrace night).
- **Bug:** in `room9_ballroom.jpg` the guest on the left has shoes and hands floating apart from the body. Check every character's joints in motion.
- Black door signs look like default labels. Make them engraved brass or cut-paper plaques.
- HUD: eye-shaped suspicion dial, objective dossier card, two gadgets. Needed next, along with the pointer to the objective.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.
