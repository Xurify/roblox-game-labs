# Lead notes (newest first; act on these before new work)

## 09:41 play-tester, round 1
Build of 09:32, 211 s played with mouse and keys, two full matches and most of a third. No errors, no warnings. Pictures are in scratchpad/review1/dodgeblitz-arena/p1/

Already great, keep it: first throw 1.2 s after pressing play, first knock-out 8 s in; the mural, court and crowd; the result poster with its jersey hero; the Versus screen. The loop works: call-out to playing again in 3.4 s and 3.5 s, and every line on both posters matched the server (knock-outs, rally, "got you once, you got them back 6 times").

1. You cannot tell rival from friend in Scramble. In `t15.jpg`, `t19.jpg` and `vs2.jpg` everyone wears the same yellow, you and Zinnia included, while the score chips stay coral and teal. Fix: in Scramble you keep your team colour, everyone else gets one other colour, and the rival you called out gets a mark of her own (crown, name, outline).
2. The hit burst hides the hit. `t08.jpg`: a flat yellow and white star with thin black lines drawn through it fills the bottom left quarter and covers teammates and the ball card; `t01.jpg` and `t02.jpg` hide the player you just hit. Fix: cap it at about a sixth of the screen height, no contour lines, gone in 0.15 s, and let the target's knock-back be the picture.
3. Ball trails are blocky, yes. `t19.jpg`: a folded yellow ribbon with hard corners behind the ball. `t10.jpg`: a flat three-colour cone with hard edges. Fix: width tapering to zero, transparency fading along the length, more segments, a few sparks. I did not get a close-up at the highest heat.
4. The Scramble rule is one line of about 14 px under the clock, half covered by banners (`t15.jpg`). Fix: say it on the Versus screen in big letters ("Everyone for themselves. First to 18"), then keep only the number on the board.
5. Two numbers on the first poster say more than is true yet (`res1.jpg`). "NEW BEST" appears on the very first match, when there is nothing to beat. "NEW GEAR BOX!" sits beside a bar that is not full, so it reads as already won. Fix: no "best" before match 2; write "Gear box: 60 of 100" until it is full. The three icon counts on `res2.jpg` (13, 11, 8) also need a word each; I could match 13 to knock-outs and 11 to catches only by reading the server log.
6. Versus screen details (`vs1.jpg`, `vs2.jpg`): your pips fill from the right, the poster's from the left; a pale diagonal light band cuts across the wall banner; in `vs2.jpg` a big player seen from behind stands in the middle, over the mural.
7. Lock-on and grab brackets sit on the same rival at once (`t05.jpg`), grey over amber. Show one: grab wins when it is possible.
8. Sound: in 209 s `hit` played 196 times and `roar` 109 times, so the crowd never rests and a big moment is no louder than a small one. `catch` played 5 times for 17 catches. Fix: roar only for knock-outs, catches and the last point; a catch sound on every catch. Frame rate held 60 with single stalls of 272 ms (T 85, mid match) and 163 ms (T 52).

## 09:40 lead, final polish list
Great already, do not touch: the title, the mural, the locker shop, the result poster.
1. Touch: hide Roblox's own thumbstick and jump button while the title, the locker or the results are open.
2. The heated ball's trail looks blocky up close; make it a soft tapered ribbon with sparks.
3. Play one full match on the final build: title, throw, catch, RETURNED!, result, call-out, rematch. True numbers all the way.
4. Two-player run (`lab/mp.py`) with zero errors.

## 08:38 YOUR SOUND (user request: "outstanding and grand"). Read docs/design/SOUND.md first
Sfx v2 and SoundSheet are already in your Kit folder. Do this after the milestone you are on, in about 15 minutes.
- `Sfx.place("hall")`: a packed gym. Material: rubber, wood floor, crowd.
- **The crowd is a player**: an `amb` bed of low `choir`/`air` whose volume follows ball speed and players left. It inhales when a hot ball flies at someone and roars on the hit.
- **Perfect catch**: 120 ms of ducked silence, a deep glove smack, then crowd + rising `tone` third. This has to be the best sound in the game.
- Ball whoosh pitch follows real ball speed; each pass in a rally raises `step`, so everyone hears the tension climb.
- **Call them out**: a finger-point stab, the crowd says "ooh" (`choir` gliding `to` 0.8), then only a heartbeat until the throw.
- Buzzer: two `tone`s a semitone apart, drive 0.8, hold 0.9.

## 07:08 lead: this is the bar for the others
Great and keep: the court, TRIPLE!, the locker room, the sticker tabs. From `latest/`:
1. `5-menu.jpg` and `6-extra.jpg`: large red and purple slabs hang in the air behind the panel and the player. Attach them to the wall as posters with a printed graphic, or remove them.
2. The locker grid cuts the third row in half behind the panel edge. Add a soft fade and a scrollbar, or fit whole rows.
3. "NEXT CLUB PROTEGE BADGE" and the shop's small captions are under 18 px at 1080p.
4. `3-play.jpg` says "EMPTY HANDS" while three balls lie across the line; point to the nearest reachable ball with the same yellow marker as the target.
Then "Call them out" (07:05 note).

## 07:05 YOUR LOOP: Call them out (read `docs/design/LOOPS.md` first)
Start when the screen you are on is committed. Finished, specs green and committed by 08:25. It outranks remaining polish items. If time runs short, cut from the bottom of this note, not the top.

**Why.** After a round there are 13 seconds with nothing to press, and round 2 means no more than round 1. "SO CLOSE!" shows even after a blowout, which teaches players not to believe you.

1. **Tell the truth in the headline.** "SO CLOSE!" only for a margin of 2 or less. Otherwise say what happened, with street-court swagger.
2. **Call them out (the signature).** `onKo` (`Match.luau:167`) knows every thrower and victim. Truth on the result: a poster of the player who got you most: "KASS GOT YOU 4 TIMES. 3 FROM YOUR LEFT". The one big button: **CALL OUT KASS**.
   - Next round Kass is on the other team, walks out under a spotlight, and a versus poster slams in: "YOU 1, KASS 2".
   - First to three wins the feud and you keep a sticker of them for your ball. Then the poster asks for a new name.
   - Kass keeps the same skill as before. No secret tuning. If you beat everyone, the poster shows who you hit most: "KASS WANTS A REMATCH".
   - With other real players: any player can be called out; they only get the poster, and nothing changes if they leave.
3. **Shorter wait.** When every human has pressed, start within 4 s.
4. **The number: the run.** Win streak is computed and hidden (`Meta.luau:414`). Show it growing: "3 IN A ROW. BEST 5". When it ends, show the best and the next mark, never a "lost" stamp.
5. **The rally (moment loop).** A catch thrown straight back within 2 s heats the ball: brighter trail, higher whistle, bigger hit. Show the rally count over the ball and keep the longest as a record. If a rally system exists, build on it.
6. **Coming back.** The feud is painted on the court wall: "YOU 2, KASS 1". Daily login counts days up and never resets.

Spec: who got you most, including ties and nobody; feud score across rounds; feud ends at three; streak and best; honest headline by margin.
(INSPIRATION.md and its README link are mine; leave them.)

## 06:45 bigger rivals and callouts
This looks like a real game now. The wall mural, crowd and callouts are the bar. Remaining:
- The "GAME ON!" and "TRIPLE!" banners sit right above the far team while balls are flying. Move them up under the scoreboard, or shrink them to 60% after 0.4 s.
- The instruction strip covers the player's own body ("HOLD, THEN LET GO"). Put it lower, or left of the player.
- In `4-moment` the player is cut off by the bottom edge. Keep at least head to waist in frame on a catch.
- The six portraits beside the score are too small to recognise: about 1.4x larger, with a strong crossed-out state.
- Next priority is feel, not more art: hit-stop, camera punch, ball trail and crowd roar on every knockout. Check that a miss also feels good.

## 21:05 new title, HUD and catch moment
- **One of the best of the eleven.** Flip scoreboard, team portraits, comic strips, crowd, sunset court: keep all of it.
- The title letters drift too far apart and read as "D O D G E" confetti over a busy scoreboard. Tighten them into one lockup about 60% of the width, letters touching or overlapping, and keep the scoreboard out from behind it.
- "CATCH WHEN THE RING CLOSES" still shows while the player holds a ball (4-moment). Show one instruction at a time, tied to the current state, and stop showing it after the player has done it twice.
- The control hint shows twice while holding a ball (centre strip and bottom right). Keep one.
- The far team is tiny. Pull them closer, make the court shorter, or narrow the field of view when aiming, so throws feel aimed at a person. A locked target needs an outline or a bracket.
- A hit has to be the best moment: freeze, comic burst at the impact, ball trail in the team colour, the player knocked back, crowd wave. Send a picture of an actual hit as 4-moment.

## 21:00 all games: the interface standard
- Look at these four pictures before you finish your HUD: `docs/interface-standard/anvil-title.jpg`, `anvil-play.jpg`, `frostline-play.jpg`, `frostline-loading.jpg`. That is the level: a real title with lettering made for the game, a button that belongs to the world, gauges and cards that look like objects from the setting, few elements, key caps shown on the action itself. Don't copy their style; match their quality in yours.
- **The first frame counts.** Cover loading with your title or a styled curtain from the very first moment the client runs, and lift it only when the world is dressed. No player should see raw blocks, the default sky or things popping in.
- An idle player who presses nothing for 45 s must still see something inviting: a well-framed view with their character in it, and one clear thing to do.

## 20:53 all games: the rig was blind to script errors until now
- **Every "0 errors, 0 warnings" from `lab.py` before 20:50 was wrong.** It read only one of the log tags Studio uses and skipped real errors and warnings. That is fixed and proven with planted errors (server, client and spawned). You don't need to change anything; just run your current build again and trust only results from now on.
- Read the `ERR` and `WARN` lines of every run. A module that fails inside a pcall only shows up as a warning, and can take your whole HUD with it. Allowed: the one DataStore fallback warning. Everything else must be gone.
### dodgeblitz-arena
- `[Kit] mesh build failed (Podium): Normal count above limit` (World/Hub.luau:394). The podium falls back to primitives. Fewer segments, or split it into two meshes.

## 20:55 all games
- The worlds are now beautiful. **The interface is the weakest thing in every shot I have, and it is what the user cares about most.** From here until 21:40, interface first: no panel, button, bar or label from the old HUD may survive. No row of 6 to 8 text buttons, no "Wood 0 Scrap 0" text strips, no dark rounded rectangle with small text.
- In play, show only what changes a decision in the next few seconds: 3 to 5 elements, each a crafted object in your game's material, set at the screen edges, with one clear focus. Everything else goes behind one menu key.
- Every number that changes should react (count up, punch, colour), and every button needs hover, press and disabled looks. Smallest text on a 1080p desktop: 18 px; primary numbers 36 px and up.
- Hide the "TEST" button's prominence: a small quiet tab at a screen edge is enough. It must not sit in the player's main view.
- The grey "ROBLOX PLAYER LIST" box in pictures is Roblox's own player list. Turn it off with `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)` in your Main and show teammates in your own style if the game needs them.
- The two-player rig works: `python lab/mp.py <copy of your place>.rbxl <outdir> --players 2 --seconds 40` (hidden, prints each client's fps, positions and script errors). Run it once before your final commit.
### dodgeblitz-arena
- Continue with the 20:45 list, then the HUD.

## 20:45 all games
- **The "Chat '/?' or '/help'" line in the top-left corner** comes from Roblox's old chat, which is the default when the project file says nothing. Add this to the `tree` in `default.project.json` (tested, it removes the line): `"TextChatService": {"$properties": {"ChatVersion": "TextChatService"}}`. Keep `Screen.closeChat()` too.
- Look at every shot as a player would: anything that reads as a raw grey block, a black rectangle, clipped text, a label drawn through the world, or a flat single-colour surface filling a third of the frame is a bug.

## 20:45 dodgeblitz-arena (great colour and signage)
1. Floor and sky are both magenta, so nothing separates. Bring back the coral / teal / off-white balance: pale court, teal shadows, magenta only as an accent.
2. A large black rectangle (the back of a billboard) sits behind NEXT ROUND. Give it a back face or move it.
3. No crowd and no players are visible from spawn. Fill the stands with a simple bouncing crowd and make sure the bots are warming up in view.
4. Balls should be the brightest objects on screen, with trails, squash and a target telegraph.
