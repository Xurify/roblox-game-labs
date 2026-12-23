# Lead notes (newest first; act on these before new work)

## 09:41 play-tester, round 1

Played the 09:25 build: 163 s, no script errors. Sailing 6 s after the title was ready, first raider sunk about 72 s later. I used the Tester Panel only to reach the late screens (signal tower, being sunk, last seconds), then fought and docked for real.

**Already great, keep:** the comic cut-out title (scratchpad/review1/sandsail-corsairs/a/t1.jpg). **The loop works and is the best in this batch:** "SHIPWRECKED, the guns of Saffron Jack took the left legs, SAIL BACK FOR 420" (scratchpad/review1/sandsail-corsairs/a/w1.jpg), sailing again 0.6 s after the press, wreck smoke on the horizon, Jack waiting, "MINE AGAIN!" 21 s later (scratchpad/review1/sandsail-corsairs/a/r1.jpg), then "HOME WITH THE HAUL! 479, next mark 500: 21 to go" (scratchpad/review1/sandsail-corsairs/a/l4.jpg). The GO HOME / PUSH ON offer shows honest numbers (scratchpad/review1/sandsail-corsairs/a/o1.jpg).

1. **Big stalls each time a page or voyage is built.** 110 to 123 s: 16 to 41 fps with stalls of 400 to 779 ms (wreck page, then the next voyage and port). 157 to 161 s: 597 ms (docking and the haul page). 144 to 149 s: 262 ms (signal tower ring). One 139 ms at 44 s while only cruising. Title: 9 to 34 fps for the first 16 s. The PC was busy, so treat these as an upper bound. Fix: keep the port built and hidden instead of rebuilding it, and spread wreck, rival and tower creation over frames while the page is up.
2. **The middle distance is empty after the start.** Spawn is fine (wreck and arches, scratchpad/review1/sandsail-corsairs/a/n00.jpg), but cruising and after the fight it is bare dunes with a few far rocks (scratchpad/review1/sandsail-corsairs/a/n08.jpg, scratchpad/review1/sandsail-corsairs/a/n10.jpg, scratchpad/review1/sandsail-corsairs/a/n16.jpg). Fix: always keep one landmark 150 to 300 studs ahead in the sailing direction: a half-buried hull, a bone arch, a beacon with a flag, a dust trail from a far ship.
3. **The signal tower stands right in front of the ship while you hold the ring** (scratchpad/review1/sandsail-corsairs/a/l1.jpg, scratchpad/review1/sandsail-corsairs/a/l2.jpg), so the ship and the ring are hidden at the tensest moment. Fix: offset the ring to one side of the tower, or swing the camera so the tower is behind the ship.
4. **Victory burst covers the victory.** "MINE AGAIN!" sits on top of its own toast and the ship (scratchpad/review1/sandsail-corsairs/a/r1.jpg). Fix: put the burst in the upper third and hold the toast back until it has left.
5. **Compass strip.** Skull, crate and wreck icons land on each other (scratchpad/review1/sandsail-corsairs/a/b1.jpg, scratchpad/review1/sandsail-corsairs/a/b_02.jpg), and cargo is pinned at the far left edge. Fix: push icons apart by at least 40 px, let the most important one (your wreck) win, and drop pinned ones to half size.
6. **Duel clutter.** The SAFFRON JACK plate slides under the duel card (scratchpad/review1/sandsail-corsairs/a/b_02.jpg), and "Nothing in reach" pops up mid-fight. Fix: hide the world plate while the duel card is up, and never show the reach toast in a duel. The wreck also reads "420" cargo beside "420 m" while the compass says 430; one of them looks wrong.
7. **Small text and menu details.** "Renown 1, +35 XP, Next: Refinery Furnace" is about 14 px purple, and the Autopilot tag is tiny. This is the only progress line on the page. Fix: 20 px or more, dark ink on cream. The HOME! wipe also has blurry corners (scratchpad/review1/sandsail-corsairs/a/l3.jpg). In the menus: every relic uses the same bottle picture (Dune Pearl, Gilded Compass, Scarab Idol, Old Sail Pin, scratchpad/review1/sandsail-corsairs/m2/m5_trading.jpg), so draw one per relic; buttons you cannot use are dark ink on dull purple ("2,307" in scratchpad/review1/sandsail-corsairs/m2/m4_merchant.jpg, "Collect cores" in scratchpad/review1/sandsail-corsairs/m2/m6_refinery.jpg), so use the pale cream style of "Needs Renown 4"; the display font's "a" reads like "o" ("Sail Loft" looks like "Soil Loft", scratchpad/review1/sandsail-corsairs/m2/m9_shop.jpg), so keep it for big titles and set item names in the round body font; and "Harbour shop (free in Studio)" should lose its test note.
8. **The leg sound tires you.** It played 456 times in 163 s, about 3 per second, plus 68 heavier ones. Fix: one creak and thud per full stride, with 3 or more pitch changes, quieter at cruise. Never heard: crate, coin, reward, rope, sail, storm_wall. Picking up cargo and getting paid need sound first.

Uncertain: in scratchpad/review1/sandsail-corsairs/a/o1.jpg the ship looks torn apart (sail above the hull, a leg in the air). It came right after a Tester Panel teleport, so check before fixing.

**Menus, seen in a second run:** all nine pages open and are finished (Captain's Log, Where to?, Shipyard, Drifting Merchant, Trading Post, Refinery, Wanted, Crew Hall, Sail Loft; pictures scratchpad/review1/sandsail-corsairs/m2/m1_log.jpg to m9_shop.jpg). They look like pages from one comic book and are among the best menus I saw tonight. Keep the style.

## 09:40 lead, final polish list
Great already, do not touch: the walking ship, the comic lettering, the Captain's Log, the wreck card.
1. Stalls of 130 to 244 ms at about 12 to 15 s, 39 to 45 s and 60 to 75 s on a quiet machine; the other games hold 60. Probably terrain or props being built in one go, or many parts unanchoring in a wreck. Measure, spread the work over frames, measure again.
2. The desert is empty between your ship and the horizon at spawn and after a fight (2-spawn). Within 60 to 250 m on every heading there should be something to steer for: ribs of a giant skeleton, a leaning signal mast with flags, an oasis, a half-buried hull, a caravan walking by, dust devils. Reuse what exists; vary scale.
3. Ordinary raiders share one hull. Three silhouettes: skiff, broad hauler, tall three-master.
4. Phone: "MINE AGAIN!" is overlapped by the cargo note. Play the wreck loop once more on the final build.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("canyon")`, "hall" inside the buried city. Material: bronze, canvas, sand.
- **Your ship is a giant**: each leg = `thud` low + `rumble` 0.4 s + sand hiss, left and right in turn, tempo by speed. A player should know their ship with closed eyes.
- **The storm**: `air` and `rumble` grow for a full minute; a low `choir` {0,1,5} arrives with the wall; inside it the world gets muffled (duck 0.4 on world).
- **Broadside**: guns one after another 90 ms apart, never one sound; echo from the dunes (`wet`, `far`).
- **The wreck of your last voyage**: your own ship theme, slow, on one lonely `tone`, louder as you get near. Raising it: the full theme with `choir`.
- Surf guitar: `tone` drive 0.6, trem 7, a 0.003. Wind loop `rec = "amb"`.

## 07:08 lead: comic log is superb, its own title is unreadable
Great and keep: the comic-panel log, the walking ship, the nutcracker captain. From `latest/`:
1. `5-menu.jpg`: the "Captain's Log" plate is dark ink on dark ink; the letters merge into one blot. Same outlined face as the panel labels: cream letters, dark outline, no second dark stroke. Check every place that uses this style.
2. `1-title.jpg`: the title has no button and no ship. Put the walking ship on the dune ridge, striding, and one clear "SET SAIL" plate. Anyone should know what to press in 2 seconds.
3. `4-moment.jpg`: three stacked cream slips on the right plus one at the bottom compete with the fight. At most two slips at once, and never repeat what the bottom prompt says.
4. Ten or more minutes on the "to way home" clock with nothing between is long; see the 07:05 note for the earlier way to stop.

## 07:05 YOUR LOOP: The wreck of your last voyage (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**0. Two things to put right first.**
- The stamp says "HALF THE HOLD LOST" when all of it is lost (`Haul.luau:225`, `Hangar.settle`). Never lie about a loss.
- There is no good way to stop. The first chance to bank is at 13.5 minutes, and turning back counts as a wreck (`Voyages.luau:876`), so anyone with five minutes loses everything. Make **turning back** keep half the hold (then the stamp is true), and from about minute 5 let a signal tower offer an honest choice in one panel: "Go home with 420 now, or push on: the big caravan is 2 minutes out". Keep the voyage specs green; adjust numbers in the Sim.

**Why the loop.** A third of rookie voyages end in a wreck, and then the game offers nothing: no cause, no salvage, nobody to blame.

1. **Your wreck stays (the signature).** Lose your walker and on your *next* voyage it is out there: your hull, your colours, legs folded in the sand, a thin smoke line on the horizon, with the cargo you lost still in it. It waits for one voyage; sink again and the new wreck replaces it.
   - Truth: a comic panel of what did it: "Minute 11. Capt. Mire's harpoons took the left legs."
   - Number: this haul against your best haul (`bestHaul` is stored and shown nowhere), then the next mark.
   - Next: **Sail back for 640 of cargo, 900 m north-east**. It launches with the compass set.
2. **Someone is standing on it.** Your six captains sit on the board with scores that never move and are never met. Now the one who sank you is waiting by your wreck, by name, with a running score ("Mire 2, you 1"). Same strength as any raider of that size. Their place on the board does not change because of you.
3. **The last seconds.** The 50 s hold at the beacon needs a finish: drums, the ring closing panel by panel, a full-page "HOME!" on the last beat.
4. **Coming back.** The harbour board has a chalk drawing of where your wreck lies and what is in it. Read `lastSeen` first, and speak after the title, not behind it. Days ashore count up and never reset.

Also fix: "walkers felled" is always 0 (`Bounty.luau:119` reads the wrong field); "Seven in a row pays a Mirage Charm" is never paid: pay it or remove the line.
Spec: wreck holds exactly what was lost; collected once; replaced by a newer one; gone after one voyage; turning back keeps half; best haul; rookie extraction stays inside its bounds.
(INSPIRATION.md and its README link are mine; leave them.)

## 06:45 title, deck, voyage, log
The ink-outlined world and the comic-panel log are superb. Fix:
- **Title**: no ship on it. The walking ship is the whole hook: put it striding across the dunes, big, in front of the sun, legs moving. Dune outlines are jagged and the dune colours end in hard vertical cuts (left edge, and at about 75% across). The lettering can be twice as large.
- **Log header is unreadable**: black outline on dark letters over red. Cream letters, ink shadow, like the other tags.
- **Compass strip** is a long empty box. Shorter, with real landmarks, raiders and the way home on it.
- **Broadside moment (`4-moment`)**: the target is off screen, so the best moment has no picture. Swing the camera to the side being fired, show both ships, then big ink-burst hits and a sinking.
- The helm instruction appears as a toast at the same time as the fire instruction. One at a time.
- The sail loft picture reads as a bucket. Show a real sail.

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
### sandsail-corsairs
- Outstanding. The ink lines, walking ships and the crowned head are the most original look of the set.
- The interface has not caught up: bottom bar of 8 text buttons, dark translucent strips and an emoji on SET SAIL. Cream comic panels with hand-inked borders, as in your direction file. SET SAIL should be the best button in the game.
- Foreground sand and deck are large flat areas. A few ink hatch ripples, footprints, shadow shapes with hatching.
- Sailing must look as good as the port: dust plumes at each leg, sail snap, the ship leaning, THOOM lettering on cannon hits. Show me `3-play` and `4-moment` from a voyage.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.
