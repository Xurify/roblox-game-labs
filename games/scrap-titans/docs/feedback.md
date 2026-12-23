# Lead notes (newest first; act on these before new work)

## 09:44 play-tester, round 1
Played the 09:32 build twice: 86 s (kit pick, a whole match, the autopsy, refit, rematch) and 99 s (title, yard walk, shelf, trader, orders, garage). No script errors. Scores: interface 8.5, world 9, fun 8. The loop works and its claims matched the server.

**Keep, this is already great:** the kit cards (scratchpad/review1/scrap-titans/p1/pk.jpg), the torn-off arm as a club, the hub with the giant behind it (scratchpad/review1/scrap-titans/p2/hub.jpg), and the autopsy (scratchpad/review1/scrap-titans/p1/res1.jpg). "Shield your chest" then "Rematch Static Mako" is the best results screen of my five games: one real weakness, one press to fix it, play again 3.6 s after the press.

1. **The first match has no threat.** I won 6-0 in 38 s of fighting and my lowest armour was 73%. The autopsy says a chest tears off at 70 damage, but nobody came close to doing it to me. Hurts: the shield I bought never felt needed. Fix: let the named rival tear off one of the player's arms (not the chest) around 20 s in, even in match 1, then drop a loose part next to them. That teaches loss and the club in one beat.
2. **Two notices contradict each other.** "COLOSSUS RAMPAGE! Raid rewards +50%!" and "Colossus Rampage ended." are on screen together (scratchpad/review1/scrap-titans/p2/hub.jpg). Fix: when an event ends, remove its start notice, and show one notice at a time in the hub.
3. **The camera hides the fight.** It looks steeply down, so the skyline is gone, and an ally stands between camera and player (scratchpad/review1/scrap-titans/p1/p1.jpg). The "CLUBBED!" banner then covers the top centre where the target is (scratchpad/review1/scrap-titans/p1/swing2.jpg). Fix: lower the camera pitch about 10 degrees, fade any ally within 12 studs of the camera line, and move the banner under the compass at about 60% of its size.
4. **The rival is not named in the rematch.** The button promises Static Mako, but in the fight the target card only says "BULWARK" (scratchpad/review1/scrap-titans/p1/again.jpg). Fix: put the name on the target card and over the mech in the rival's colour, and call it out once at the start.
5. **One autopsy sentence is hard to read.** "70 damage tears it off, then 240" took me several reads (scratchpad/review1/scrap-titans/p1/res1.jpg). The grey frames round removed arms look like leftover boxes, and "5 WRECKS / THE FIRST OF MANY" does not say what to beat. Fix: "Now 70. With a shield 240." with two bars; draw a missing arm as a dashed outline of the arm; "5 wrecks. Beat 5."
6. **Title.** The first big button came at 11.2 s with a busy PC, after a 6.5 s stall while the place was built. The letters show before it, which is good. The pipe frame hides the giant's body and the player's mech behind the logo (scratchpad/review1/scrap-titans/p2/t2.jpg). Fix: build the far yard after the first frame, and lift the logo so the giant's chest and the player's mech stay visible.
7. **Small or unexplained text in the yard.** "RANK" is 13 px, "320 XP to rank 2" 17 px, garage part names 17 px and costs 15 px (scratchpad/review1/scrap-titans/p2/garage.jpg). The week card is 15 empty numbered boxes with no word on how to fill one (scratchpad/review1/scrap-titans/p2/orders.jpg). The fourth rental card is cut by the screen edge, and "RATED 68" covers the mechs' heads (scratchpad/review1/scrap-titans/p2/shelf.jpg). Fix: 18 px minimum, one line under the week card ("Finish an order to stamp a box"), and fit all rental cards inside the frame.
8. **Sound balance.** In 86 s: blaster 224, ping 234, servo 214 plays. Fix: cap ping and servo at about 2 a second and pitch-shift the blaster. The `heavyHit`, `clang`, `lost` and `reward` sounds had 0 plays; I lost no part, but a win and a club hit should be heard.

Scenery: I drove around the yard for about 50 s and never got stuck. The two-player run and the phone stick were not tested by me.

## 09:40 lead, final polish list
Great already, do not touch: the torn-off arm as a club, the autopsy board, the Colossus.
1. The title took over 12 s to appear under load. Show the letters and button at once and let the yard fill in behind them.
2. Yard scenery can catch the player. Collision only on simple hulls, and a gentle push out if a mech has not moved for a second while it is trying to.
3. Phone: the stick partly covers the mech.
4. Two-player run on the final build. Play autopsy, refit, rematch once more.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("metal")` in the yard, "canyon" in the arena. Material: hydraulics and sheet steel.
- **Weight**: every step = `thud` + `rumble` + a servo whine (`tone` gliding `to` 1.3, short) just BEFORE the foot lands. `power` = mech mass.
- **Boot-up**: relays click up the body from feet to head with `step`, a turbine rises for 1.5 s, 200 ms hush, reactor chord {-24,-12,-5,0} drive 0.7 hold 2.
- **Limb comes off**: metal shear (`clang` + `tone` falling `to` 0.4, drive 0.9), 80 ms hit-stop silence, then the part lands a moment later at its real position.
- Mortar and rail: `far` and `wet`, with the report arriving after the flash on distant shots.
- **Rematch**: the rival's horn answers yours. Rock: `tone` power chords {0,7} drive 0.8, `max`/`min` by intensity.

## 07:24 lead: the autopsy works at a glance. Finish it
Great and keep: "YOUR SHOT CRACKED THE CORE", the part-by-part diagram, "SHIELD THE LEFT ARM", the giant wreck in the sunset. From `shots/res/`:
1. `w1.jpg`: the button says shield the LEFT arm, and the biggest number on the page is CHEST 38%, with RIGHT ARM 17% in yellow. A player will not see why the left arm. Either the highlighted number and the button name the same part, or the button says why: "Left arm fell first".
2. Same picture: it mixes the damage you gave (GASKETNOVA14 IS SCRAP) with your own weak spot. Label the diagram "GASKETNOVA14" and show your own mech small next to the button.
3. "+168 SCRAP" and the small captions are pale on pale. Use dark text, 18 px or more. "Rivet Plate armor + Paint tool" is cut at the right edge, and "NEW BEST" covers "6 - 0 THEM".
4. `hub.jpg`: the SCRAPPER name plate and the parts tray are cut off by the bottom of the screen. If that is an animation, let it finish sooner; if not, lift it.
5. Four buttons in a row is one too many. Keep the big one and "Fight again"; "Yard" and "Your mech" become small icons.

## 07:05 YOUR LOOP: Autopsy, refit, rematch (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** The game is earn, build, fight. But the results card shows a new part with only BATTLE AGAIN and YARD, so the easy path is fight, fight, fight in the starter mech. Damage is tracked block by block and the player never learns where they broke.

1. **The autopsy (the signature).** Results opens on your mech as a model-kit diagram, blocks coloured by the damage they really took, the broken limb lying beside it like a part off the sprue. "LEFT LEG TOOK 62%. IT WENT FIRST." On a win: the same drawing of the mech you wrecked, showing the shot that did it.
   - Number: one per match, your best kind of number (wrecks, or biggest limb taken off). Store the best, stamp it, show the next.
2. **One-tap refit.** The main button does the fix, on the spot, through your real blueprint checks: **BRACE THE LEFT LEG** or, if you just won a part, **FIT THE NEW ARM**. The part snaps onto the diagram with the kit sound. If nothing sensible fits, do not offer it.
3. **Rematch.** The button then turns into **REMATCH RIVETQUEEN**: the pilot who wrecked you (`Matches.onDeath`, `Matches.luau:320`), same mech, same strength, across from you, with a running score. That answers the question the refit just asked: did it help? Next autopsy compares: "Left leg: 62% last time, 31% now".
4. **Coming back.** You already have the best welcome card of the eleven. Make it show a fight: if your Sim can honestly play your blueprint against a market author's (a real, seeded result), show the outcome and the hit diagram, with **REFIT**. If it cannot, name who rented your design instead. Never invent a result.

Also fix: mastery promises a paint that is never given (`Progression.luau:432`): give it. The weekly button says SCRAP and pays coins (`Menu.luau:806`). "First win today pays double" shows after you have already won. Ties always go to the player's side: call it a draw.
Spec: damage shares add to 100% and match the hits; the suggested refit is always legal and within budget; rival score; best; no suggestion when none helps.
(INSPIRATION.md and its README link are mine; leave them.)

## 21:00 all games: the interface standard
- Look at these four pictures before you finish your HUD: `docs/interface-standard/anvil-title.jpg`, `anvil-play.jpg`, `frostline-play.jpg`, `frostline-loading.jpg`. That is the level: a real title with lettering made for the game, a button that belongs to the world, gauges and cards that look like objects from the setting, few elements, key caps shown on the action itself. Don't copy their style; match their quality in yours.
- **The first frame counts.** Cover loading with your title or a styled curtain from the very first moment the client runs, and lift it only when the world is dressed. No player should see raw blocks, the default sky or things popping in.
- An idle player who presses nothing for 45 s must still see something inviting: a well-framed view with their character in it, and one clear thing to do.

## 20:53 all games: the rig was blind to script errors until now
- **Every "0 errors, 0 warnings" from `lab.py` before 20:50 was wrong.** It read only one of the log tags Studio uses and skipped real errors and warnings. That is fixed and proven with planted errors (server, client and spawned). You don't need to change anything; just run your current build again and trust only results from now on.
- Read the `ERR` and `WARN` lines of every run. A module that fails inside a pcall only shows up as a warning, and can take your whole HUD with it. Allowed: the one DataStore fallback warning. Everything else must be gone.
### scrap-titans
- `[Sfx] no recipe named stomp` 259 times in 40 s. The recipe exists in Audio.luau now; confirm it is registered before Fx plays it.

## 20:55 all games
- The worlds are now beautiful. **The interface is the weakest thing in every shot I have, and it is what the user cares about most.** From here until 21:40, interface first: no panel, button, bar or label from the old HUD may survive. No row of 6 to 8 text buttons, no "Wood 0 Scrap 0" text strips, no dark rounded rectangle with small text.
- In play, show only what changes a decision in the next few seconds: 3 to 5 elements, each a crafted object in your game's material, set at the screen edges, with one clear focus. Everything else goes behind one menu key.
- Every number that changes should react (count up, punch, colour), and every button needs hover, press and disabled looks. Smallest text on a 1080p desktop: 18 px; primary numbers 36 px and up.
- Hide the "TEST" button's prominence: a small quiet tab at a screen edge is enough. It must not sit in the player's main view.
- The grey "ROBLOX PLAYER LIST" box in pictures is Roblox's own player list. Turn it off with `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)` in your Main and show teammates in your own style if the game needs them.
- The two-player rig works: `python lab/mp.py <copy of your place>.rbxl <outdir> --players 2 --seconds 40` (hidden, prints each client's fps, positions and script errors). Run it once before your final commit.
### scrap-titans
- The mechs and the giant wreck against the sunset are great.
- The brown scrap heaps are smooth lumps that look like chocolate. Break them up: angular facets, plates and girders sticking out, rust and paint colours, rim light on edges.
- The ground is a dark empty brown over half the frame. Oil puddles mirroring the sky, tread tracks, painted arena lines, scattered bolts and light pools from floodlights.
- The player sees the mech's back almost all the time, and it is a plain grid of white boxes. Give it a hero back: reactor vent glow, thrusters, cables, kit number decal, so the chase view is the best view.
- Enemies overlap in one blue clump at spawn. Stagger them, with one clear first target.
- HUD: cockpit paper-doll and target doll next, then the three box-art cards.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.
