# Lead notes (newest first; act on these before new work)

## 09:45 play-tester, round 1

Played 164 s with real clicks and keys on the 09:25 build: title, a full show to 4th place, the wrap, and the start of episode 2. No script errors. Pictures are in scratchpad/review1/chaos-channel/a/.

**Already great, keep it:** the title stage; the stripe wipe into play; "CANCELLED!" on a first knockout 3.7 s after going live (ko1.jpg); the wrap itself (t2.jpg), with podium, "Sable is booked. You 0, Sable 1", three different trailers and one huge ROLL IT!. 60 fps for almost the whole show.

1. **ROLL IT! took 22.4 s to start a show.** I pressed it 9.6 s after the results and the next match began 22.4 s after the press (t3.jpg, n1.jpg). The button is a vote, not a start. Hurts: this is the one moment the loop is won or lost, and the button looks broken. Fix: when every human has pressed, cut the countdown to 2 s and run the stripe wipe; until then stamp the button "ROLLING IN 3".
2. **The prize reveal covers the whole wrap.** The COWPOKE card (WEAR IT / KEEP IT) opened 0.8 s after the results and hid REPLAY, "Sable got you, 3 health left", 4TH and the trailers for about 8 to 10 s (r1.jpg to r4.jpg, t0.jpg, t1.jpg). A click on ROLL IT! under it was swallowed. Hurts: the best beats (who got you, the number, what's next) play unseen. Fix: order them. 3 s "who got you", then the place stamp, then the prize as a small card beside the trailers. Never full screen while the vote is open.
3. **After you are out there is nothing to watch.** I went out at 1:38 and stood on the lot facing empty tan floor and one gift box (aud1.jpg, aud2.jpg) while the last contestants fought. Fix: turn the camera to a giant studio screen or a roaming "camera 2" on the player who knocked you out, with the trailers below it.
4. **Props and people fill the front of the picture in fights.** A crate hides the player's legs (s2.jpg), Sable and a car's surfboard cover the hotbar and the player (s6.jpg), a crate fills the corner (s7.jpg). Fix: fade any prop or contestant between the camera and the player to 70% see-through, and pull the camera up 2 studs in melee.
5. **The opening swarm stacks on you.** STAGEHAND and a rival spawn inside arm's reach, name tags overlapping (onair.jpg, n2.jpg). Fix: keep the Stagehand alone within 25 studs for the first 6 s; hide a tag when another is within 60 px of it.
6. **Small and unlabelled things on the wrap** (t2.jpg): the coin breakdown and "Unlocks at level 4" are about 14 to 16 px; the third reward icon is just "1" with no word; "RARE" on the prize shows no odds. Fix: 18 px minimum, name the token, print "RARE, 1 in N".
7. **Silent moments** in this run: hover, press, open, reward, coin, tap, crate poof and error never played. Buttons and coins need their tick. Launcher (165), plop (186) and clap (92) in 164 s are the busiest; lower distant ones.
8. **One hitch in play:** 319 ms at 1:30 with no event on the log in that second; next worst in the match was 94 ms.

**Your three questions:**
- GO ON AIR: one real click worked in 5 of 5 separate runs on the 09:25 build. I could not reproduce the miss.
- Camera behind a set flat: not seen in the live fight. The knockout replay view was half blocked by a tan set piece on the left (scratchpad/review1/chaos-channel/m/banner7.jpg).
- On Air banner over a menu: no. The TV menu drops away by itself when the show starts (m/banner1.jpg).

**Menus:** I opened every channel of the TV menu. All are finished, on theme and readable; the wooden set with a dial that turns per channel is the best menu frame of my six games (m/m_wardrobe.jpg). Leave it alone.
**Worth a check:** in that run the trailer said "Filmed on location at Sunset Backlot" (m/banner2.jpg) but the live show was in the night mushroom arena (m/banner3.jpg). I had used tester jumps, so this may be my doing.

## 09:40 lead, final polish list
Great already, do not touch: the title arch, the TV menu, the episode cards.
1. GO ON AIR was missed by 2 of 4 real clicks. Find out why (button not yet active, an overlay on top, an intro still running) and make the first click always count: if something is still loading, the button reacts at once and the show starts as soon as it can.
2. ROLL IT! to playing took 7 to 8 s. Aim for under 4 s; hide what is left behind the curtain or a short "on air in 3, 2, 1".
3. Camera: never behind a set flat or a wall in a fight. Pull in or fade the flat.
4. The On Air banner must not cover an open menu. The second show must not open facing scenery.
5. Silent cues: coin, reward, tap, hover, open.
6. The weapon slots at the bottom are dull grey boxes next to the rest of the interface. Give them the same cream card, stripe and colour as the name plate.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("hall")`: a TV studio with an audience. Material: brass and applause.
- **Brass section**: `tone`, drive 0.5, chorus 0.6, a 0.02, chord {0,4,7,10}. Three stings: round starts (up), someone falls (down, `to` 0.7), winner (long, with `choir`).
- **The audience reacts**: applause = many jittered `clap`s plus `air`; it swells with near misses and dies when nothing happens. A gasp (`choir`, short, a 0.05, `to` 1.2) on a last-second save.
- **Modifier reveal / Next time on**: snare roll that speeds up for 1.2 s, 200 ms silence, then sting. The trailer gets its own low voice-of-doom `choir`.
- Funk: bass voice with `hold = 1`, `swing = 0.25`, brass stabs only above intensity 0.6.

## 07:08 lead: strongest identity, tidy the reveal and the director
Great and keep: the title stage, the TV wardrobe, the desert set, CANCELLED!. From `latest/`:
1. `6-extra.jpg`: the empty white pill under the figure reads as a text box that failed to load. Make it a round stage plinth in perspective, or remove it.
2. Same shot: the tag says COMMON over "VOID-FORGED". A mutation is the rare part, so the tag must show it: "COMMON costume, VOID-FORGED, 1 in N", with N from the real table. The figure also needs the void look (dark, violet rim, particles); now it looks like the plain one.
3. `4-moment.jpg`: director card names collide ("METEOR SHOWERSUDDEN DEATH"). Two lines per name or wider cards.
4. `5-menu.jpg`: the wardrobe shows about 6 of 20 costumes with a large empty red area on the right. Fill the row: 5 columns.
Then the dead-air cuts and the trailer loop (07:05 note).

## 07:05 YOUR LOOP: Next time on... (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** From elimination to the next show can take about 65 s with one vote to cast. The person who knocked you out is announced (`Match.luau:402`) and forgotten. TV solved this problem: cliffhangers.

1. **Cut the dead air first.** When the last human is out, wrap within 12 s (today up to 40). On the results screen a **Roll it!** button; when every human has pressed it the next show starts within 5 s.
2. **Next time on... (the signature).** The results screen ends with a trailer: three cards for the next episode, each a real combination your game can run (arena + opening disaster + one house rule, such as "low gravity from minute 2"). Eliminated players vote while they wait, the rest during results. The winning card plays as a 3 s teaser with the announcer's caption, and the next show really opens that way.
3. **The grudge.** Truth: a freeze card of your exit: who, with what, how far from safety. That contestant is booked on the next show with a small tag and a running score ("You 0, Dusty 1"). Same strength as before; only the caption changes.
4. **The number.** Best place and best knockouts are not stored at all. Store them, stamp a new best, then show the next mark ("Best: 4th. Podium next").
5. **Coming back: Previously on...** On joining after time away, a 4 s cold open in your title style with up to three captions from *your* last episode: your place, who knocked you out, your best moment. Skippable, once, and never on a first visit.

Also show the itemised pay you already send (`Match.luau:1165`) in small type.
Spec: the three cards always differ and never repeat the show just played; a tie in votes resolves; rival score adds up; first visit has no "previously".
(INSPIRATION.md and its README link are mine; leave them.)

## 06:45 new wardrobe, director desk and prize reveal
The TV-cabinet wardrobe is excellent: keep it. Fix, in this order:
- **Arena (`4-moment`)**: I can't find a single contestant. Too many same-size mushrooms, and the lighting-rig cables cross the whole picture. Cut the mushrooms by about half, vary their size, keep clear lanes, take the rig out of the camera's way, and give contestants a bright rim or a ground ring so they read from the director view.
- **Director desk**: "METEOR SHOWER" and "SUDDEN DEATH" run into each other. The icons are nearly invisible behind a big number nobody can decode ("31"). Icon large and bright, name on two lines, cost clear, cooldown as a wipe over the card. Dim only the cards the player can't afford.
- **Prize reveal**: a "Void-Forged" pull is labelled COMMON and sits on dull brown rays, so the rarest moment looks like the plainest. Colour the rays, the label and the costume by the mutation, dim the studio, then hit it with light and confetti.
- Wardrobe: the grid leaves an empty column on the right, the progress bar is an unlabelled black slab, and the antenna crosses the toast.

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
### chaos-channel
- The rainbow stage with marquee signs and crowd is excellent.
- The studio floor is a big blank white shape. Give it painted camera marks, tape crosses, cable runs, a glossy reflection of the arch, pools of spotlight.
- On the backlot, sand and hills are single flat colours. Add painted set seams, tyre tracks, prop shadows, a visible studio edge with lights and scaffolding, so it reads as a film set and not an unfinished map.
- Actor names float as large outlined text. Use small lower-third tags in your broadcast style, fading with distance.
- HUD: build the channel bug, LIVE light, viewer count and lower third now. The seven coloured squares must go.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.
