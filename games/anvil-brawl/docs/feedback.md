# Lead notes (newest first; act on these before new work)

## 09:43 play-tester, round 1
Build of 09:32. Two runs, 145 s each: warm-up, forge, pit waves 1 to 6, cash out, one bell swing, two duels with Rivet, one boss from start to finish. No errors, no warnings. Pictures are in scratchpad/review1/anvil-brawl/ (p1 and p2).

Already great, keep it: "Smash the three dummies" and done 7 s after spawning; the forge bench; the pit with its crowd; the bell tower at dusk (`p1/r5.jpg`); the plaque on chains, clear in 5 s. The loop works: "Again" starts the next duel in 0.3 s, and the bell plaque names your best part, your mistake and the next name to pass.

1. The pit has no danger. I let go of all keys for 40 s during waves 3 to 5, boss wave included, and stood there: 97 health at the start, 92 at the end (`p1/r1.jpg`), waves cleared by the allies. So "Cash out or stay" is not a choice. Fix: allies fight but do not finish more than about half; two foes always go for the player; from wave 4 a player who does nothing should be down within 15 s.
2. The boss warning looks like the floor. The goal says "Leave the red circles" and the whole arena is made of glowing red circles (`p2/b7.jpg`, `p2/b9.jpg`, `p2/b3.jpg`); the real slam mark is an orange dashed disc on top of them. Fix: let the floor seams go dull and dark in boss fights, and make the danger mark the only bright thing: a filled disc that closes in, in one colour used for nothing else.
3. Can you tell everybody apart in the boss fight? You: always (cyan outline and ring). Boss: always. Allies: no. They are small brown gnomes in the boss's own browns with a thin bar (`p2/b1.jpg`, `p2/b3.jpg`), and in `p2/b7.jpg` one stands inside your legs. The teal sash from the lead's list is right; also keep allies 6 studs away from the player.
4. A rookie duel is even, not kind. Walking and swinging without dodging lost both duels to Rivet, 48 to 61 and 48 to 66 health near the end, about 25 s each. The second duel was not easier than the first. Fix: after a loss Rivet waits a little longer before each blow in the next one, until the first win. The damage cap holds: nobody died in one or two blows.
5. The first run claims a record. "Your best yet" appears at wave 2 of the first run, and the first plaque says "New best. It was wave 1" (`p1/r4.jpg`), where wave 1 was only the guided visit. Fix: do not store the guided visit as a run, so the plaque says its own good line, "Your first mark. Now beat it".
6. Things stand in front of the player. `p1/r2.jpg`: an ally against the camera hides the ability buttons. `p2/er.jpg`: a black lantern with a flat yellow face fills the left quarter after a duel. `p2/d3.jpg`: a lamp post stands between you and Rivet. Fix: fade anything within 8 studs of the camera, and move lamps out of the duel ring's edge.
7. Big Bell in normal play: it works, one swing gave 8.3 m and a fair explanation. A full ring did not happen, and with a first hammer it cannot: the slate shows eight more names above me. Two details in `p1/r6.jpg`: the chalk "You" is cut by the rail, and "Swing when the lamp is in the middle" stays up after the swing. Let the lamp stop where you hit it, so the miss can be seen.
8. Frame rate falls when it matters: 40 fps with a 338 ms stall in waves 5 and 6, 39 fps with 192 ms in the boss fight. "Hold Launch" also names a button that only shows a flame icon and Shift (`p1/f1.jpg`): print LAUNCH on it.

## 09:40 lead, final polish list
Great already, do not touch: the forge bench, the Big Bell tower, the pit with its crowd.
1. 3-play: boss, player and allies still melt into one orange-brown cluster in the middle. Fix it by value, not by outlines: darker cool floor under the fighters, boss in near-black iron with one bright furnace mouth, allies with a teal sash, the player in the brightest value, and a camera slightly higher and further back in boss waves.
2. The bell's full toll never rang in a run. Make a first full ring reachable within a session, and check that it fires.
3. Play one rookie duel and confirm the damage cap works.
4. Phone run; two-player run on a quiet moment (the second client failed to join under load).

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("stone")`. Material: struck iron. Every button is a tap on metal, every reward a ringing bar.
- **Great Slam**: charge = `tone` semi -24 gliding `to` 2 with `drive`, plus rising `air`; 200 ms duck; then strikeBig + `rumble` hold 1.2 + a clang chord {-12,0,7,12} with a long `wet` ring.
- **The Big Bell**: one toll the whole arena hears (`far`, group big, duck 0.6): `tone` semis -24, -12, -8.8, -5 (bell partials are not a clean chord), hold 4, r 3, chorus 0.3. The room falls quiet under it.
- Strike chain: `step` climbs with each hit in a combo. `power` from hammer charge, so weak taps really sound weak.
- Work song: put a low `tone` drone and a 3-note men's `choir` answer every 4 bars; intensity 1 when the boss is up.

## 07:24 lead: the pit is hot, now give it a hero
Great and keep: the lava rings, the crowd under striped awnings, "4 in one blow". From `latest/`:
1. `3-play.jpg`: the player, a golem and a crab melt into one orange and brown cluster. Give the player a cool rim light and a ground ring, and enemies a dark outline, so the hero is found at once.
2. "Cash out before you fall" is a rule, not a prompt. Say the stake: "11 coins at risk", and grow the button as the number grows.
3. "4 in one blow" is thin yellow on a busy stand. Stamp it like hammered metal, with a dark plate and one bounce.
4. "Blade at level 2" is about 12 px; minimum 18.
Then the Big Bell (07:05 note).

## 07:05 YOUR LOOP: The Big Bell (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** Building a weapon is the heart of the game, but nothing answers "is this one better?" within seconds. And the Pit, your main mode, ends in a 2.3 s stamp with no wave number and no way back in (`server/Arenas.luau:1023-1052`). `bestWave` is beaten in silence at `:623`.

1. **The Big Bell (the signature).** A fairground strength tester right beside the forge: iron tower, painted rungs, bell on top. Step on the pad, one swing with the weapon in your hand, timed against a swinging hammer lamp. The puck climbs to a height in metres that comes from the weapon's real numbers (mass, reach, speed, element) times how well you timed it. Three seconds, no menu, no cost, no limit.
   - Truth: the plaque names the part that helped most and the one that held you back ("The long haft cost you 1.8 m").
   - Number: metres. Your last swing and your best stay as chalk lines on the tower.
   - Next: the nearest mark above yours always has a name on it: another player on this server if there is one, otherwise a named bot smith. Button at the pad: **Change one part**, which opens the forge on the weak part and drops you back at the pad.
2. **Pit result.** Replace the stamp with an iron plaque: wave reached (big), what flattened you, best wave with the next one lit above it, scrap kept and lost in small type. Button: **Back in the pit** (live within 1 s, fighting within 5 s). Second, quieter: **Ring the bell**.
3. **Duel result.** Keep both fighters in the ring with a running score against that named bot and a **Again** button. Today you are thrown out after 3 s.
4. **Coming back.** You pay offline royalties as a bare total (`Store.luau:113`). Show who: bot smiths by name who rented your design, and their chalk marks on the tower made with your weapon. One line once the title has lifted.

Also fix: the goal line that sticks on "Day 4: Storm Coil" for days 1 to 3.
Spec: same weapon and timing always give the same height; better part means higher; new best; not a best; a mark above always exists.
(INSPIRATION.md and its README link are mine; leave them.)

## 21:05 forge screen (latest/5-menu.jpg)
- Excellent idea and materials: scales, gauges, plank cards, "Forge it". This is the direction. Now make the weapon the star.
- The weapon is small and lost against a busy, over-bright background. Make it about twice as large, light it with a warm key light and a cool rim, and darken and blur everything behind the bench.
- The attach points are thin plain rings that read as debug circles. Make them glowing rivets or sockets that pulse when the held part fits, with a ghost of the part on hover.
- The play HUD is still showing under the screen: objective chip, coins, Forge/Menu buttons and key caps collide with the slot tabs top right and with "Forge it" at the bottom. Hide the whole play HUD while the forge is open.
- Locked cards: show the part's silhouette clearly, not a near-black square with a padlock. The silhouette is what makes a player want level 3.
- Snap on: clang, sparks, a small camera kick, and the gauges swing to the new value. Show the change ("Damage 6 > 9") before the player commits.

## 21:00 all games: the interface standard
- Look at these four pictures before you finish your HUD: `docs/interface-standard/anvil-title.jpg`, `anvil-play.jpg`, `frostline-play.jpg`, `frostline-loading.jpg`. That is the level: a real title with lettering made for the game, a button that belongs to the world, gauges and cards that look like objects from the setting, few elements, key caps shown on the action itself. Don't copy their style; match their quality in yours.
- **The first frame counts.** Cover loading with your title or a styled curtain from the very first moment the client runs, and lift it only when the world is dressed. No player should see raw blocks, the default sky or things popping in.
- An idle player who presses nothing for 45 s must still see something inviting: a well-framed view with their character in it, and one clear thing to do.
### anvil-brawl
- Title and HUD are the best so far. Two fixes: "Blade at level 2" is too small to read, and the camera sits right behind the stuffed dummies so they block the player and the bottom of the frame. The hot orange bloom on the left stall burns out detail; bring it down a little.
- Next: the forge screen and a real fight with several enemies.

## 20:53 all games: the rig was blind to script errors until now
- **Every "0 errors, 0 warnings" from `lab.py` before 20:50 was wrong.** It read only one of the log tags Studio uses and skipped real errors and warnings. That is fixed and proven with planted errors (server, client and spawned). You don't need to change anything; just run your current build again and trust only results from now on.
- Read the `ERR` and `WARN` lines of every run. A module that fails inside a pcall only shows up as a warning, and can take your whole HUD with it. Allowed: the one DataStore fallback warning. Everything else must be gone.
### anvil-brawl
- My 20:49 snapshot of your build: Hud:251, Forge:388, Menus:582 and TesterPanel:74 all failed with "attempt to call a nil value", so there was **no interface at all**. You were rewriting those files at the time, so check your next run first.

## 20:55 all games
- The worlds are now beautiful. **The interface is the weakest thing in every shot I have, and it is what the user cares about most.** From here until 21:40, interface first: no panel, button, bar or label from the old HUD may survive. No row of 6 to 8 text buttons, no "Wood 0 Scrap 0" text strips, no dark rounded rectangle with small text.
- In play, show only what changes a decision in the next few seconds: 3 to 5 elements, each a crafted object in your game's material, set at the screen edges, with one clear focus. Everything else goes behind one menu key.
- Every number that changes should react (count up, punch, colour), and every button needs hover, press and disabled looks. Smallest text on a 1080p desktop: 18 px; primary numbers 36 px and up.
- Hide the "TEST" button's prominence: a small quiet tab at a screen edge is enough. It must not sit in the player's main view.
- The grey "ROBLOX PLAYER LIST" box in pictures is Roblox's own player list. Turn it off with `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)` in your Main and show teammates in your own style if the game needs them.
- The two-player rig works: `python lab/mp.py <copy of your place>.rbxl <outdir> --players 2 --seconds 40` (hidden, prints each client's fps, positions and script errors). Run it once before your final commit.
### anvil-brawl
- Superb setting: basalt columns, lava, the hanging hammer. Keep it.
- The three practice dummies are bare block people. Sculpt them: straw and burlap on an iron post with a painted target, or little brass automatons that wobble and ring when hit.
- The frame is nearly all orange and maroon. Add a cool answer: teal rim light on the hero, mint flames in two lanterns, blue steel on the weapon, so the player and enemies separate from the floor.
- The large floor in front of the player is empty. Scorch marks, inlaid brass rings, chain, scattered rivets.
- I have not seen a fight or the forge screen yet. Those two are the game. Put them in `latest/` as `3-play` and `5-menu` next.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.
