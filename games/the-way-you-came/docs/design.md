# The Way You Came: the design that gets built

Decided 2026-12-23. If code and this file disagree, this file wins until somebody measures better.

**One sentence:** Sneak into a giant dollhouse, carry a lost person out, and get past the dolls that copy everything you did 15 seconds ago.

**What makes it new:** the dolls are you. How hard a night is comes from how you walked in. You can trap them on your own footprints, make them crash into each other, and you need them to open the gate.

## 1. Rules (never change by night, setting or player)
| Rule | Value |
|---|---|
| Delay | The first doll comes in 15.0 s after you crossed the doorstep, then one more every 15.0 s. Doll k is always exactly k x 15 s behind you |
| What a doll does | Your exact steps, stops and lever pulls. It never looks for you, never leaves the path, never copies pickups or traps |
| Front door | Shut and locked. A knock and a red lantern 2.5 s before a doll crosses the step. It opens 1 s before the step, with the doll standing on the porch, and shuts 4 s after it. That is the only moment you can leave: step aside, let the doll in, go out behind it. A cloth tag on the inside counts the seconds until it opens; the gate has one too, for the next doll at the lever |
| Caught | A doll closer than 2.2 studs in front of it, or 1.5 behind its back. The client decides for its own player, the server checks that it is plausible |
| Close pass | Within 4.5 studs without being caught, once per doll and meeting: +3 buttons, in a row +5, +8 |
| Crash | Two dolls of the same owner within 4.5 studs of each other break. So a close pass today is a crash 15 s later on the same spot. Pays +5. At most 3 paid breaks a night, crashes and traps together |
| Mousetrap | Lies in the house. Touch it to pick it up, press the button to set it on your footprint nearest to 4 studs in front of you, where you can see it. The next doll that steps there breaks and pays +5 like a crash. It never hurts you |
| Lever and gate | A pull opens the gate for 6 s. Every doll pulls again when it gets there. The gate also lifts for a doll whose path goes through it. The gate is 8 studs wide, so two fit |
| Speed | 12 studs per second, 10.5 while carrying. No run button |
| Pickups | By touch: person, treasure, buttons, trap |
| Verbs | Walk, look, one button (set the trap or pull the lever). Nothing else |
| Doors inside the house | None that open and shut. Doorways are open arches. The front door and the gate are the only things that move |
| Buttons and treasure | Count only when you get out with the person. Caught: you lose what you carry, nothing else |
| Caught, solo | At most 2.4 s, then the same house again from the porch. The house is never rebuilt. Your last run's prints stay as faint chalk |
| Third catch in one night | One doll fewer at the same time. Say nothing |
| Most dolls at once, solo | Night 1: 2. Night 2: 4. Night 3: 6. Nights 4, 5 and later: 8. At the limit the unseen doll farthest from you leaves, never the first or newest, so the door keeps its rhythm |

## 2. The house of a night
- **One way in and the same way back.** No loops. Side rooms are dead ends with treasure.
- Wide rooms (at least 20 x 20) joined by halls (10 wide) and **narrow pieces** (about 5 wide, 20 long, made of tall furniture on both sides). About a third of the route is narrow, with a wide pocket before and after each. Only one body fits, so you have to look and wait. This stops "keep right and never look".
- Meetings happen at fixed distances counted back from the person: about 15 s x speed / 2 after you leave, then again and again. Use it: a wide room for the first meeting, a narrow piece or a big room for the next ones.
- A courtyard or glass wall lets you see part of your own earlier route, so you see yourself walking there.
- The person's room is at least 20 x 20.
- The last 20 studs before the front door are the entrance hall: wide enough to step aside and let the doll in.
- **Yarn** in the person's colour lies on the floor from the doorstep to the person. That is the only guide.
- Every night has a fixed seed, chosen by a test: "keeps right without looking" is caught in at least 45% of runs from night 2 on, "looks and waits" never, waiting under 4 s in total (gate and front door excepted). The first two are tested for nights 1 to 25, the last for nights 1 to 5.

| Night | Person | New | Way in | Treasure |
|---|---|---|---|---|
| 1 | Nell, mint `#7FD6C2` | Your doll, the front door | about 200 studs | 0, 10 loose buttons |
| 2 | Otis, lilac `#B79BE8` | The line, narrow pieces, first mousetrap lying where the first meeting will be | 260 | 1 |
| 3 | June, snow `#F2EEE2` | Lever and gate. She sits behind the gate | 225 | 2 |
| 4 | Pip, sky `#7FB6F2` | Dark: lamps are out, you carry a lantern, prints glow. 2 traps | 400 | 3 |
| 5 | You: your own avatar, your own name | Everything | 520 | 3 |
| 6+ | A lost person, eight names, each with a colour of their own | Endless, generated, slowly longer. Every third one is dark: 6, 9, 12 | 300 to 600 | 3 |

**Night 5 ending, about 6 s, no words:** you carry yourself over the doorstep. The camera is outside. They walk to the fire and sit down. In the doorway stands a wooden you, and the door shuts. From then on your own hands are wooden.

## 3. Winning changes you
- Each rescued person moves to the fire on the porch (the last five sit there) and gives you one thing to wear: Nell a scarf, Otis a hat, June a small lantern on your belt, Pip a pair of paper wings, the fifth wooden hands. **Your dolls wear it too.**
- Buttons fill a jar on the porch. A new paint for your dolls at 60, 160, 320 and 560 buttons (blue-white china, gold, moss, black lacquer). The newest is put on by itself; a round button on the porch changes it.
- Three stars per night: get the person out / all treasure (night 1: all buttons) / the third goal: night 1 not caught, 2 break a doll, 3 leave the gate on its second opening or earlier, 4 break three dolls, 5 three close passes in a row. A crash breaks two dolls, a trap one. The third goal is shown before the night starts.

## 4. Friends (2 to 4)
- One server, one porch, one house. Pressing Play while a night is running puts you on the same doorstep with your own line. No lobby, no codes.
- 4 dolls each for two players, 2 each for three or four. Every doll catches everybody. Prints have the owner's shirt colour under the cream.
- Dolls crash only with dolls of the same owner. Players walk through each other.
- Caught with friends: you drop the person where you stood, anybody can pick them up. After 15 s you come in at the front door again with a new line. The night starts over only if everybody is caught at the same time.
- Everybody wins when the person is out. Carrying, pulling the lever, setting traps can be split.

## 5. Look and interface
The full direction with sizes, colours and motion is in the art report (path in your task). Mock-ups: title.png, hud.png, result.png, phone.png. **Match the mock-ups.** Decisions on top of it:
- No shop, no run button, no marbles, no chandelier. Porch and title are one set.
- Title: "Play" and the settings button. After the first win: a tape "Night 2" with arrows to replay older nights, three star outlines with their goals, the jar.
- Play goes straight to first person on the porch in front of the open door. No loading screen: a short iris or fade.
- On the porch, until you cross the step: the three star goals under the goal tape. When everything the second star asks for is found, a small gold ring (night 1: a button) hangs on the goal tape.
- In the house: goal tape with a face ("Find Nell", after pickup "Get Nell out"), the thread with one bead per doll and a filling bead that is the 15 s clock (each bead has its player's own hair and shirt; the ring of the next one is red for its last 2.5 s), buttons and treasure top right, pause. Close pass tape. Nothing else. No captions unless switched on.
- Colour law: gold = take, use, go. Red = a doll is or will be here. Cream = you walked here. Nothing else may be red or gold.
- Prints light up red 3 s ahead of a doll (about 36 studs of walking), brightest at its feet.
- Dolls have a big brass wind-up key in the back, turning.
- A doll's eyes are carved shut. Within 6.5 studs and in plain sight, again at the close pass, and in the caught moment they are open for 0.3 s: black glass, head turned to you. In the caught moment the house also goes dark for that time and one light comes from below (not on the gentle setting). Nothing explains it.
- Two dolls break, or one in a trap: heard in the whole house, every lamp dips for 0.25 s, the pieces glow red through the walls for 1 s with a red ring round the spot, the beads run into each other and burst. Close by the picture stands still for 0.08 s, then splinters, limbs and a rolling head, and a small kick. The map after the night shows the same burst and holds for 0.4 s.
- The first doll of night 1 walks in its own warm light for its first 10 s inside.
- On the way back the yarn fades within about 4 studs of red prints.
- You carry the person on your back: knitted arms round your neck and mittens at the bottom of the screen. They squeeze and shiver when a doll is close.
- Caught: its face for 0.5 s, view from above 1.6 s showing your last 6 s, red tape "Caught!", gold patch "Again". Any press skips.
- Result: the whole run from above in 8 s as running stitches, stars, buttons, "Next".
- Pause really stops the night when you are alone.

## 6. Words
Every word in the game: Play, Night 2, Find Nell, Get Nell out, Close!, Crash!, Snap!, Caught!, Again, Nell is out!, All buttons, All treasure, Not caught, Break a doll, Break 3 dolls, Out by the 2nd gate, 3 close in a row, Next, Back, Start over, Leave, Sound, Scary, Look speed, Captions, On, Off. The owner hates text that sounds like AI. No mood lines, no jokes, no explanations. If a line is not in this list, it needs a very good reason.

## 7. Sound
Real recordings from creator "ProSoundEffects" in Roblox's library (exception to "no asset IDs", audio only). Never the pitched built-in plastic sounds. What you hear is information: a knock 1.5 s before the front door opens, footsteps within 12 studs also through walls, always from where the doll is. A quiet music box while you walk; when you pick up the person it changes; near a doll it thins out. Breaking dolls sounds great.

## 8. Phones, comfort, performance
Buttons at least 56 px, text at least 18 px on a phone, thumb areas free. Reduced motion respected. No visible quality loss for speed. Parts for prints come from a pool. Everything works with touch, keyboard and mouse, gamepad.
