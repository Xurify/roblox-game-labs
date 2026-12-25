# The Way You Came: the design that gets built

Decided 2026-12-23. If code and this file disagree, this file wins until somebody measures better.

**One sentence:** Sneak into a giant dollhouse, carry a lost person out, get past the dolls that copy everything you did 15 seconds ago, and decide whether you go back in for one more.

**What makes it new:** the dolls are you. How hard a night is comes from how you walked in. You can trap them on your own footprints, make them crash into each other, and you need them to open the gate. The longer you stay, the more of you there are.

**The loop:** in, out with somebody, and then on the porch: **One more** or **Stop**. The number of the night is how many people you got out.

## 1. Rules (the same on every night, in every setting, for every player)
| Rule | Value |
|---|---|
| Delay | The first doll comes in 15.0 s after you crossed the doorstep, then one more every 15.0 s. Doll k is always exactly k x 15 s behind you |
| What a doll does | Your exact steps, stops and lever pulls. It never looks for you, never leaves the path (only round a hole, up to 2 studs), never copies pickups or traps |
| Front door | Shut and locked. A knock and a red lantern 2.5 s before a doll crosses the step. It opens 1 s before the step, with the doll standing on the porch, and shuts 4 s after it. That is the only moment you can leave: step aside, let the doll in, go out behind it. A cloth tag on the inside counts the seconds until it opens; the gate has one too, for the next doll at the lever |
| Caught | A doll closer than 2.2 studs in front of it, or 1.5 behind its back. The client decides for its own player, the server checks that it is plausible |
| Close pass | Within 4.5 studs without being caught, once per doll and meeting: +3 buttons, in a row +5, +8 |
| Crash | Two dolls of the same owner within 4.5 studs of each other break. So a close pass today is a crash 15 s later on the same spot, once: then there is a hole. Pays +5. At most 3 paid breaks a trip, crashes and traps together |
| Hole | Where two dolls broke, the floor stays open for the rest of the night and breaks nobody again. Every doll goes round it on the same side of it, so two that meet there pass each other: back to the wall, arms out, their faces on each other. Within 5 studs of a hole they only break when they would stand in one another (1.4 studs). Your footprints and the yarn there move to where the dolls walk. A trap makes no hole. You can walk over it |
| Mousetrap | Lies in the house. Touch it to pick it up, press the button to set it on your footprint nearest to 4 studs in front of you, where you can see it. The next doll that steps there breaks and pays +5 like a crash. It never hurts you |
| Lever and gate | A pull opens the gate for 6 s. Every doll pulls again when it gets there. The gate also lifts for a doll whose path goes through it. When nobody has pulled for 17 s, no doll will come any more: then it lifts for whoever stands within 12 studs of it, on both sides. The gate is 8 studs wide, so two fit |
| Speed | 12 studs per second, 10.5 while carrying. No run button |
| Pickups | By touch: person, treasure, buttons, trap |
| Verbs | Walk, look, one button: set the trap, pull the lever, and otherwise dance. Nothing else |
| Dance | 2.4 s, anywhere in the house. Every doll dances again on the same spot |
| Doors inside the house | None that open and shut. Doorways are open arches. The front door and the gate are the only things that move |
| Buttons and treasure | Count only when you say "Stop" on the porch. Caught on the first trip: you lose what you carry, nothing else |
| Caught, solo, first trip | At most 2.4 s, then the same house again from the porch. The house is never rebuilt. Your last run's prints stay as faint chalk |
| Caught, solo, later trip | The same 2.4 s, then the result. The people you got out stay out, the buttons of this night are gone |
| Third catch in one night | One doll fewer at the same time. Say nothing |
| Most dolls at once, solo | First trip: night 1: 2, night 2: 4, night 3: 6, nights 4, 5 and later: 8. Every further trip 2 more, never more than 8. At the limit the unseen doll farthest from you leaves, never the first or newest, so the door keeps its rhythm |

### One more
| Rule | Value |
|---|---|
| Out with the person | Saved for good: the night is won, the gift is yours, the next night is open, the stars are kept. The person runs to the fire |
| The porch | You look in at the open door. The question comes after 1.2 s. While you turn round, the night runs on by 7.5 s in those 1.2 s, then it stands still. Your dolls need that while outside: with less they come back in just when you want to come out (measured, see decisions.md). On screen: "Leah is out!", the buttons you are holding for this night, a big patch "One more" with "+10" and "Caught: lose 18", a smaller patch "Stop". Alone there is no hurry |
| One more | New yarn, another person in another room of the same house. The clock goes on with your first step over the doorstep. It is the same recorded walk: 15 s later your dolls walk out, wait beside the door for 7.5 s and go in again. The front door opens for them, and a knock 2.5 s before says so |
| Stop | The buttons go into the jar, then the result |
| What a person pays | The first 0, then +10, +20, +40, +40 ... |
| New on every trip | 2 more dolls at once (up to 8), 3 paid breaks again, and from night 2 on one more mousetrap on the new way |
| Out of the door without the person, later trip | You are asked again about the same person, and lose nothing. On the first trip the night starts over, as before |
| Leaving the game | From the porch it counts as "Stop". From inside the buttons are gone, the people are not. "Start over" counts the same |
| The number | People out in one night. The result shows it big. "Best 3" from the second finished night on; a new best names the next mark: 4. It stands on the title under the house |
| Night 5 | You carry yourself out. It has no "One more" |
| The crack | Where two dolls of one line are going to break each other, the floor cracks from 6 s before, growing, with a quiet creaking. It bursts when they crash. It closes when the crash will not happen (one was trapped or has left). After a crash the hole stays: dark, and it glows a little while a doll goes past. No text |

## 2. The house of a night
- **One way in and the same way back.** No loops. Side rooms are dead ends with treasure.
- Wide rooms (at least 20 x 20) joined by halls (10 wide) and **narrow pieces** (about 5 wide, 20 long, made of tall furniture on both sides). About a third of the route is narrow, with a wide pocket before and after each. Only one body fits, so you have to look and wait. This stops "keep right and never look".
- Meetings happen at fixed distances counted back from the person: about 15 s x speed / 2 after you leave, then again and again. Use it: a wide room for the first meeting, a narrow piece or a big room for the next ones.
- A courtyard or glass wall lets you see part of your own earlier route, so you see yourself walking there.
- The person's room is at least 20 x 20.
- The last 20 studs before the front door are the entrance hall: wide enough to step aside and let the doll in.
- **Yarn** in the person's colour lies on the floor from the doorstep to the person. That is the only guide.
- Every night has a fixed seed, chosen by a test: "keeps right without looking" is caught in at least 45% of runs from night 2 on, "looks and waits" never, waiting under 4 s in total (gate and front door excepted). The first two are tested for nights 1 to 25, the last for nights 1 to 5.

- **The next person** sits in another room of the same house, never the one just used: a side room or a room of the way, at least 95 studs of yarn from the door, off the old yarn and with nothing standing round the chair. No wall changes. For nights 1 to 25 the rooms of the second and third person are chosen by a test (`scripts/pin.luau`): the careful player gets the second person out in at least 85% and the third in 60 to 95%, whoever never looks does not. And you have to see it: a doll in sight at least one and a half times as long as on the first trip. After that a rule: the further you go, the deeper they sit, with narrow pieces on the way.
- Names and colours are those of the endless nights: Ada, Ethan, Zoe, Lucas, Chloe, Owen, Emma, Eli.

| Night | Person | New | Way in | Treasure |
|---|---|---|---|---|
| 1 | Leah, mint `#7FD6C2` | Your doll, the front door | about 200 studs | 0, 10 loose buttons |
| 2 | Noah, lilac `#B79BE8` | The line, narrow pieces, first mousetrap lying where the first meeting will be | 260 | 1 |
| 3 | Maya, snow `#F2EEE2` | Lever and gate. She sits behind the gate | 225 | 2 |
| 4 | Liam, sky `#7FB6F2` | Dark: lamps are out, you carry a lantern, prints glow. 2 traps | 400 | 3 |
| 5 | You: your own avatar, your own name | Everything | 520 | 3 |
| 6+ | A lost person, eight names, each with a colour of their own | Endless, generated, slowly longer. Every third one is dark: 6, 9, 12 | 300 to 600 | 3 |

**Night 5 ending, about 6 s, no words:** you carry yourself over the doorstep. The camera is outside. They walk to the fire and sit down. In the doorway stands a wooden you, and the door shuts. From then on your own hands are wooden.

## 2b. The lies
The house lies, and every lie is a puzzle ([nights.md](nights.md) has all ten). **The dolls and the footprints never lie: they are always the clue.** A wrong answer costs time, never buttons or the kid. After a while the clue glows. Each one works alone and with a friend.

| Night | Lie | Alone | With a friend |
|---|---|---|---|
| 1 | The little house | A crate stands in the first doorway. It stands in the little house, too. Lift it there, and a giant hand (yours) lifts the big one. No doll comes before that | Anybody can lift it, everybody sees the hand |
| 1 | The other room | Two rooms change paint and furniture while they are out of the picture | The same |
| 2 | The way you came | You go out with Noah and stand in a hall with four front doors. The right one has prints coming in. After a wrong one the right one is another door, and your own prints go out to the wrong one | You see your friend's prints, not your own, and they see yours |
| 3 | The mirrors | Five of you behind five panes. One is 1.5 s late: that pane is open. Dance to see it | That one does what your friend does |

The clue glows after 25 s (45 s with a friend in there). On later trips of night 2 older, paler prints come in from a wrong door as well.

Not built: nights 4 to 10. Nights 4 and 5 are still the old ones, with the ending on night 5.

## 3. Winning changes you
- Each rescued person moves to the fire on the porch (the last five sit there) and gives you one thing to wear: Leah a scarf, Noah a hat, Maya a small lantern on your belt, Liam a pair of paper wings, the fifth wooden hands. **Your dolls wear it too.**
- Buttons fill a jar on the porch. A new paint for your dolls at 60, 160, 320 and 560 buttons (blue-white china, gold, moss, black lacquer). The newest is put on by itself; a round button on the porch changes it.
- People out in one night is the number you beat. It is saved with every person, so being caught never takes it away.
- Three stars per night: get the person out / all treasure (night 1: all buttons) / the third goal: night 1 not caught, 2 break a doll, 3 leave the gate on its second opening or earlier, 4 break three dolls, 5 three close passes in a row. A crash breaks two dolls, a trap one. The third goal is shown before the night starts. Stars earned on a later trip count too, except "not caught" and "gate", which are about the first.

## 4. Friends (2 to 4)
- One server, one porch, one house. Pressing Play while a night is running puts you on the same doorstep with your own line. No lobby, no codes.
- A friend who joins while you have stopped the night starts it again. Nobody stands in a frozen house.
- 4 dolls each for two players, 2 each for three or four. Every doll catches everybody. Prints have the owner's shirt colour under the cream.
- Dolls crash only with dolls of the same owner. Players walk through each other.
- Caught with friends: you drop the person where you stood, anybody can pick them up. After 15 s you come in at the front door again with a new line. The night starts over only if everybody is caught at the same time.
- Everybody wins when the person is out. Carrying, pulling the lever, setting traps can be split.
- Then everybody is put on the porch and sees the same choice. It goes on only if everybody says "One more" within 10 s. One "Stop", or no answer, is a stop. Whoever joins meanwhile is counted as a yes, whoever leaves is not counted. If somebody was asked alone, the 10 s start when a friend joins. Whoever is left alone has no hurry again.
- The buttons are everybody's. The walk of the one who walked out goes on. Whoever was still inside starts a new one: dolls only ever do steps somebody really did.
- Caught with friends stays as it is. If everybody is caught on the second trip or later, the night ends as it does alone.

## 5. Look and interface
The full direction with sizes, colours and motion is in the art report (path in your task). Mock-ups: title.png, hud.png, result.png, phone.png. **Match the mock-ups.** Decisions on top of it:
- No shop, no run button, no marbles, no chandelier. Porch and title are one set.
- Title: "Play" and the settings button. After the first win: a tape "Night 2" with arrows to replay older nights, three star outlines with their goals, the jar.
- Play goes straight to first person on the porch in front of the open door. No loading screen: a short iris or fade.
- On the porch, until you cross the step: the three star goals under the goal tape. When everything the second star asks for is found, a small gold ring (night 1: a button) hangs on the goal tape.
- In the house: goal tape with a face ("Find Leah", after pickup "Get Leah out"), the thread with one bead per doll and a filling bead that is the 15 s clock (each bead has its player's own hair and shirt; the ring of the next one is red for its last 2.5 s), buttons and treasure top right, pause. Close pass tape. Nothing else. No captions unless switched on.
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
Every word in the game: Play, Night 2, Find Leah, Get Leah out, Close!, Crash!, Snap!, Caught!, Again, Leah is out!, All buttons, All treasure, Not caught, Break a doll, Break 3 dolls, Out by the 2nd gate, 3 close in a row, One more, Stop, +10, Caught: lose 18, 2 out, Best 3, Next, Back, Start over, Leave, Sound, Scary, Look speed, Captions, On, Off. The owner hates text that sounds like AI. No mood lines, no jokes, no explanations. If a line is not in this list, it needs a very good reason.

## 7. Sound
Real recordings from creator "ProSoundEffects" in Roblox's library (exception to "no asset IDs", audio only). Never the pitched built-in plastic sounds. What you hear is information: a knock 1.5 s before the front door opens, footsteps within 12 studs also through walls, always from where the doll is. A quiet music box while you walk; when you pick up the person it changes; near a doll it thins out. Breaking dolls sounds great.

## 8. Phones, comfort, performance
Buttons at least 56 px, text at least 18 px on a phone, thumb areas free. Reduced motion respected. No visible quality loss for speed. Parts for prints come from a pool. Everything works with touch, keyboard and mouse, gamepad.
