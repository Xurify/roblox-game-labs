# Lead notes (newest first; act on these before new work)

## 09:46 play-tester, round 1

Played the 09:25 build as a new player: 130 s, no script errors. Key pressed on the title, in the hunt 0.8 s later, first hit at 1.2 s, first blood 3.2 s, beast evolved at 24 s, **hunt won at 1:30**, "Hunt again" pressed, **in the next hunt 0.3 s later against a different beast** (Thornmaw, then Gloomwing).

**Already great, keep:** the paper-forest title (scratchpad/review1/primal-hunt/a/00-title.jpg). The results page: the hide with my real claw marks and the circled weak spot (scratchpad/review1/primal-hunt/a/22-results1.jpg) is the best end screen in this batch. The loop works when you win. I did not see a lost hunt, so "% left" and the scars are untested by me.

1. **Melee camera ends on the back of my own head.** With the beast underfoot or burrowed the camera sits 3.7 to 4.2 studs away and looks straight down: no beast on screen while my health drops (scratchpad/review1/primal-hunt/a/16-camclose.jpg, scratchpad/review1/primal-hunt/a/17-t60.jpg, scratchpad/review1/primal-hunt/a/18-t75.jpg, scratchpad/review1/primal-hunt/a/19-camhidden.jpg). At other times the wolf mask fills a quarter of the picture (scratchpad/review1/primal-hunt/a/04-camclose.jpg). My driver aims at the beast, as a player would. Fix: never let the camera come closer than about 9 studs in a fight, clamp the downward look to about 35 degrees, fade the player's own model when it is nearer than 6 studs, and when the beast is under you pull back and up instead of tilting down.
2. **The cage slam floods the lower third of the screen with flat solid yellow**, over the HUD and the player (scratchpad/review1/primal-hunt/a/02-t5.jpg). It is the first big moment (5 s in) and looks like a broken layer. Fix: keep the burst as a ring on the ground, or cap it at about 35% opacity for under 0.2 s and draw it behind the HUD.
3. **The evolution moment crops its star.** The cocoon is a dark lump (scratchpad/review1/primal-hunt/a/07-cocoon.jpg) and at the burst the head leaves the top of the picture (scratchpad/review1/primal-hunt/a/08-burst.jpg, scratchpad/review1/primal-hunt/a/09-t30.jpg). Fix: frame on the beast's full bounding box plus 20% headroom, camera lower and farther back, with a bright rim light behind the cocoon so its outline reads.
4. **Results page: my own hunter is cut in half** at top left behind the hide (scratchpad/review1/primal-hunt/a/21-dead.jpg, scratchpad/review1/primal-hunt/a/22-results1.jpg), and the two lines that matter most ("You dealt 49% of the pack's damage", "Next mark: under 1:15") are about 14 to 16 px. Fix: move the hunter fully into view or hide it, and set "Next mark: under 1:15" at 28 px or more as the one number to beat. The bone "83" and the bar beside it have no label.
5. **"Hunt again" does not say what is next.** The next beast really is different, but the button hides it. Fix: "Hunt Gloomwing" with its silhouette; make the tiny Lodge button at least 56 px tall.
6. **The second hunt opens facing a huge stump** (scratchpad/review1/primal-hunt/a/24-again.jpg, scratchpad/review1/primal-hunt/a/26-again2.jpg). Fix: choose a spawn heading with 60 clear studs ahead, pointed at the beast's trail.
7. **Frame rate.** 47 to 51 fps for the first 15 s (one 190 ms stall), then 32 fps with 269 and 234 ms stalls at 106 to 113 s, just as the next hunt is built. The PC was busy with other test runs, so treat the numbers as an upper bound. Fix: build the next forest and beast while the results page is up, spread over frames. The old freeze after the evolution is **gone**: no stall there, worst 120 ms.
8. **Silent moments.** These sounds never played: hit, heavyHit, reward, stamp, open, hover, rally, down. A results page with no stamp or reward sound feels flat. Footfalls played 400 times in 130 s; halve them or lower the pack's.

Asked about: **the camera did not wedge against a giant trunk** in this run. The fight is also quite dark; a little more moon rim light on the beast would help.

**Menus (second run, all six pages opened):** the stitched hides, bone buttons and paint strokes are finished and fit the game; keep them (scratchpad/review1/primal-hunt/m/04-menu.jpg, 05-Merchant.jpg, 05-Wardrobe.jpg). Two small fixes:
- The Hunt page says the Striker has a "Heavy cannon", but the Striker holds a fast rifle and the **Warden** holds the cannon (04-menu.jpg; text in `src/shared/Config.luau` line 120). Write "Fast rifle and a personal shield".
- Page subtitles ("Pick a mask, or wear the beast", "New goods every two hours") are about 14 px and get lost under the big titles. Make them 20 px.

## 09:40 lead, final polish list
Great already, do not touch: the lodge, the hide menu, the beast, Scar-Snout's card.
1. Camera: it wedges against giant trunks and gets far too close in melee. Fade or push past trunks, keep a minimum distance, widen the view a little when the beast is near.
2. After an evolution one run froze for about 40 s. Find what is built in that moment and spread it over frames or build it in advance.
3. Win a hunt on the final build and check the winning card and what comes next.
4. Phone and two-player run. Bring REPORT.md up to date.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("canyon")`. Material: skin drums, wood, bone.
- **The beast's voice**: four layers. `voice` pitched far down, `rumble` hold 1.5, `tone` semi -28 with drive 0.9 and `trem = 18` (the growl), and `air`. Gliding down `to` 0.6. `power` = distance and evolution stage, `far`, duck 0.7. Birds burst out one second later on the side it came from.
- **Evolution**: heartbeat that speeds up for the whole cocoon, cracks, 300 ms of nothing, then bigRoar + `Sfx.impact` + drums.
- **Blood Moon**: `choir` {0,1,7}, a 3, hold 8, `wide = 25`; the forest bed goes silent, no crickets.
- Drums follow the hunt: one hand drum far away, a full circle when it is close (intensity).
- Songs: hunt `track = "main"`, moon `track = "alt"`. Forest loop `rec = "amb"`.

## 07:24 lead: stunning, and the evolution camera is inside a rock
Great and keep: the painted beast health bar, the lodge porch with the skull in the mist, the hide on a stitched frame, "Hunt again". From your own `p3/` pictures:
1. `06-cocoon.jpg` is almost fully black and `09-burst3.jpg` ("It grows") shows only rock faces: the camera sits inside terrain in the biggest moment of the game. Raycast from the beast to the wanted camera spot, pull in to the hit minus 2 studs, try 8 angles and take the clearest, and never start the shot with less than 60% of the beast in view. Light the beast from inside the cocoon.
2. `13-results1.jpg`: "slain" is a lone lowercase word under the headline. Say what happened: "Thornmaw fell after 4:12". The reward rows float without a surface; put them on the hide or on a dark brush stroke.
3. "Next: Trading Post", "Stampede in 12:08", "The gate 39 m" and "Unlocked: Chaos Mode votes" are under 18 px at 1080p.
4. "Magma" under "It grows" is a bare label. Give the new power in words: "It breathes fire now".
Then the one that got away (07:05 note). The hide is already the perfect place for its scars.

## 07:05 YOUR LOOP: The one that got away (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** About half of all hunts are lost, and that is exactly where the game says least: no name, no "it had 12% left", no way to go after it. It waits 8.3 s and drops you in the yard. A hunting story is always about the one that got away.

1. **Give the beast a name when it beats you (the signature).** From what you did to it: "Split-Ear", "Three-Toes", "Old Ember-Back". The results screen becomes a hide drawing of the beast with your wounds painted where you really hit it.
   - Truth: "It walked away with 12% left. Most of your shots hit the shoulder plates." Only the real numbers.
   - Number: the closest you have come to this one, and the fastest kill once you have one. Stamp a best, then show the next.
   - Next: **Hunt Split-Ear again**. The button works after 2 s and goes straight in. Drop the 8.3 s wait.
2. **It comes back marked.** Same species, same mutation, same strength, wearing the scars you gave it, and the worst scar is a weak point you can see from the start. That is what your last hunt bought you. Only that beast changes; no other beast is ever affected and nothing is ranked.
   - Running score on the way in: "Split-Ear 2, the lodge 0".
3. **The empty place on the wall.** An unfilled plaque with its outline and name hangs in the lodge. When you win, its head goes up with the scars and "after 3 hunts". If you give up on it, it stays there quietly.
4. **When you play the monster** and get away, show the same drawing from the other side: "They are calling you Split-Ear".
5. **Coming back.** Fresh tracks lead from your gate to the forest, and one line after the title: "Split-Ear was seen by the river". Today's toast fires while the title film is still playing, so nobody sees it.

Also fix: the friend bonus never pays (`friends = 0` at `MatchHost.luau:326`): check real friends in a pcall, or stop advertising it. The daily row counts up and never resets.
Spec: naming is stable and never repeats while a beast is open; scars match damage; same stats on return; win closes the file; monster win rate stays inside its bounds.
(INSPIRATION.md and its README link are mine; leave them.)

## 21:00 all games: the interface standard
- Look at these four pictures before you finish your HUD: `docs/interface-standard/anvil-title.jpg`, `anvil-play.jpg`, `frostline-play.jpg`, `frostline-loading.jpg`. That is the level: a real title with lettering made for the game, a button that belongs to the world, gauges and cards that look like objects from the setting, few elements, key caps shown on the action itself. Don't copy their style; match their quality in yours.
- **The first frame counts.** Cover loading with your title or a styled curtain from the very first moment the client runs, and lift it only when the world is dressed. No player should see raw blocks, the default sky or things popping in.
- An idle player who presses nothing for 45 s must still see something inviting: a well-framed view with their character in it, and one clear thing to do.
### primal-hunt
- In my 20:52 build the client needed 11 s to be ready. Until then the player sees a bare slab under the default sky, and afterwards a dark cabin interior from inside with no character and no interface for 45 s (`buttons=0 texts=0`). Perhaps you were mid-edit; run an idle 45 s test and look at every frame.
- Your title shot with the skull arch is stunning. Make it the first thing seen, from frame one. Start the player on the porch facing the arch (as in `2-spawn`), not facing the cabin wall.
- Remove the debug prints ("GND ...", "hunters ...").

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
### primal-hunt
- Continue with the 20:45 list, then the HUD.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.

## 20:45 primal-hunt (the skull gate with moon and lanterns is a poster)
1. The pillar at the left foreground is a raw grey wood box. Dress it (lashed trunk, bone, rope) or move it out of the spawn frame.
2. The frame edges are close to black. Lift the shadows a little (cool blue ambient) so a player can read where to walk, and keep a lit path from spawn to the first prey.
3. Prey and threats must pop from this dark scene: rim light, eye glow, or a warm pool of light where they stand.
4. HUD next: carved bone, leather and ember, not dark translucent rectangles.
