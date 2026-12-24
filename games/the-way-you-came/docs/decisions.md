# The Way You Came: why it works this way

**How strong is the reason?** Research (a study measured it), Platform (Roblox or another platform says so), Developer (a maker explains their own choice), Example (another work does it), Owner (Xurify decided it), Measured (we counted it ourselves), Guess (our own idea, nothing proves it yet). A real person playing beats all of them.

## The game as it is now (second design, 2026-12-23)

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| Go in, take a person, get out past your own dolls | You need a reason to walk back along your own way | **Example**: in Escape Tsunami for Brainrots you run out, carry one thing back, and lose only what you carry ([Beebom](https://beebom.com/escape-tsunami-for-brainrots-walkthrough-beginners-guide/)) | Rescuing people is not new: [99 Nights in the Forest](https://www.gosugamers.net/entertainment/news/77777-99-nights-in-the-forest-how-this-endless-roblox-game-had-me-addicted-in-2025) does it | Built |
| A line of dolls, one every 15 s, not one follower a minute behind | With 15 s you see the copying, with 60 s you hardly do | **Example**: Mario's Cosmic Clones copy every move in a row ([MarioWiki](https://www.mariowiki.com/Cosmic_Clone)). The number 15 is a **Guess**, checked with test players in `scripts/fare.luau` | Only avoiding a copy did not take off on Roblox: [Escape Your Past Self Tower](https://obby.wiki/Escape_Your_Past_Self_Tower) had 35 likes and 17 dislikes | Built |
| Dolls that meet break each other, and it pays | The growing line has to be a chance, not only a danger | **Example**: Pac-Man CE DX lets you eat the whole train of ghosts behind you ([Wikipedia](https://en.wikipedia.org/wiki/Pac-Man_Championship_Edition_DX), [Game Informer](https://gameinformer.com/games/pac-man_championship_edition_dx/b/xbox360/archive/2010/11/18/pac-man-sequel-improves-on-perfection)) | Players may not see why two dolls broke | Built |
| The mousetrap lies on your own footprints and never hurts you | You cannot put it in a wrong place | **Example**: a player of a game jam wanted to lure hunters into a trap with footprints and could not get it to work ([itch](https://itch.io/post/10174461)) | | Built, pays like a crash since the review |
| You need the dolls: they pull your lever again and open the front door | Otherwise you would only run away | **Example**: Echoplex needs its Echo to open doors ([PC Gamer](https://www.pcgamer.com/au/echoplex-is-a-creepy-puzzler-that-pits-you-against-a-stalking-doppelganger)) | Its players said "it wasn't entirely clear what was opening the doors" ([Steam reviews](https://steamcommunity.com/app/611060/reviews/?browsefilter=toprated)). Ours: a thread runs from the lever to the gate, a lantern turns red at the door | Built |
| Caught: about two seconds, the same house, no menu | You remember what you did wrong and try at once | **Research, one review**: a review of Celeste's story credits fast respawning for keeping players going ([GDC, PDF](https://media.gdcvault.com/gdc2023/GNR/Will+Farhat+Game+Narrative+Review.pdf)). **Developer**: DOORS says "use each death as a lesson" ([Roblox](https://www.roblox.com/games/6516141723/DOORS)) | | Built, measured in REPORT.md |
| You see your last seconds from above, and the whole run after a win | It explains what happened without a word | **Example**: Cubed3 found Echoplex easy to get lost in, and quick retries kept it manageable ([Cubed3](https://www.cubed3.com/games/reviews/pc/echoplex)) | | Built |
| No long recordings and no waiting | Waiting for your own copy is boring | **Example**: in Talos Principle, long safety margins mean waiting ([Electron Dance](https://www.electrondance.com/i-hate-playing-with-myself/), [Steam forum](https://steamcommunity.com/app/2806640/discussions/0/830459392060095110)) | The front door makes you wait up to 10 s on purpose | Built |
| Every new thing is shown by a place, not by text | People don't read | **Platform**: Roblox says players generally don't like to read instructions ([Roblox](https://create.roblox.com/docs/production/game-design/onboarding-techniques)). **Example**: floor 4 of Cursor\*10 teaches that one cursor is not enough ([Critical-Gaming](https://critical-gaming.squarespace.com/blog/2009/1/4/cursor10-ftw-give-yourself-a-hand.html)), and each world of Braid shows its rule first ([Wikipedia](https://en.wikipedia.org/wiki/Braid_(video_game))) | Nobody has played it without being told yet | Built |
| Friends' dolls catch everybody | Mistakes of your copies are funny together | **Example**: in Quantum League they are "frustrating and hilarious in equal measure" ([PC Gamer](https://www.pcgamer.com/quantum-league-review/)) | Four players with dolls each fill a hall quickly, so there are two dolls each from three players on | Built, tested with two players on the server only |
| The doll turns its head to you when you pass closely | Cheap and creepy | **Example**: Doppel, a Roblox monster that copies you, always faces you ([Japanese Pressure wiki](https://wikiwiki.jp/presjp/Doppel)) | | Built |
| A cloth tag on the shut front door and on the gate counts the seconds until it opens | Otherwise you stand before a locked door and don't know why. A number needs no words | **Owner**, about the first version: "how do you complete it?" The tag itself is a **Guess** | You look at the number instead of listening for the knock | Built, seen in a test play of night 3 |
| The front door opens 1 s before a doll steps in and shuts 4 s after. The knock still comes 2.5 s before | It used to open 2.5 s before, onto an empty porch, and you strolled out before the doll was there. Now it stands on the porch and comes at you, and whoever steps aside gets 4 s instead of 2.5 | **Measured** with test players: somebody 8 studs from the door who starts 0.3 s after it opens is caught on all five nights, before it was none. Somebody who stands 6 studs beside their footprints and leaves 0.8 to 3 s after it opens got out 75 times out of 75, over nights 1 to 25. That it is more exciting is a **Guess** | You wait 1.5 s longer. Whoever stands right at the door still slips out in front of the doll | Built |
| The gate stays open 6 s, not 5 | It was easy to just miss it, and then you stood there for another round | **Measured**: the longest wait of a careful test player at the gate of night 3 fell from 17.6 to 8 s. At 8 s open you could run from the lever to the gate and would not need the doll any more | | Built |
| A trap pays like a crash, and the third star counts broken dolls: a crash is two, a trap is one | Using the trap was a mistake: it paid nothing, and it broke the doll that would have crashed for the star of night 2 | **Measured**: 40 careful runs of night 2 got the star every time without the trap and never with it; now every time both ways. Three crashes on night 4 were never reached in 80 runs. "Break 3 dolls" is reached in 37 to 47% of the wins of slow and clumsy test players, who stay inside longer, and never by one who hurries out | At most 3 breaks a night pay, so nobody has to stay inside to collect | Built |
| Some endless nights have a house we picked | Everybody gets the same house on the same night, so a bad one is bad for everybody | **Measured**: on nights 17, 21 and 23 a careful test player was caught in 2 to 12% of 40 runs, on night 25 one who never looks only in 17%. The new ones: 0% and at least 71%. Nights 6 to 25 are now all tested this way, nights 26 to 45 were tried once and were fine too | Later nights can still have a bad house | Built |
| The last five people sit at the fire, the paints get farther apart (60, 160, 320, 560 buttons), night 6 is dark, and the eight people after night 5 have colours of their own | After night 5 nothing you won could be seen, and all paints were bought by about night 11 | **Measured** for the paints (test players), the rest is a **Guess** | After 560 buttons they are only a number again | Built |
| Never more than eight dolls | More copies are only a mess | **Example**: GRIMLOOP adds an echo every 30 s and reaches 40 by minute 20 ([Steam](https://store.steampowered.com/app/4709620)) | | Built: 2, 4, 6, then 8 at once |

**Is it new?** Partly. A deadly delayed copy that you also need for doors exists: Echoplex did both in first person. We found no game where you break your copies with traps on your own path, and none where your way in becomes the timetable of your way out. That is no proof that none exists. Other games about recording yourself are on the way: [Echoed](https://store.steampowered.com/app/4749380/Echoed/), [Echoes](https://store.steampowered.com/app/5453960), [Echo Shift](https://store.steampowered.com/app/4199420).

## The first version (replaced)

One follower, sixty seconds behind you, endless floors and stairs. Kept because some reasons still count: the double, the house at night, no chase music, real sounds.

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| A long, random psychological horror game that is hard to put down | Asked for | **Owner**, 2026-12-23: "really long and procedurally randomly generated", "genuinely scary, suspenseful, but addicting", "Research what movies do" | | Plan |
| It walks your own route, one minute later | You know it is coming, and from where. That is suspense instead of surprise | **Example**: Hitchcock's bomb under the table: "whenever possible the public must be informed" ([Hitchcock and Truffaut](https://nofilmschool.com/alfred-hitchcock-and-francois-truffaut-explain-surprise-vs-suspense)). The way we do it is a **Guess** | Players who understand it fully may stop being afraid, so every chapter adds one rule | Plan |
| It looks like you | Meeting yourself is an old fear, and Roblox players all have their own figure | **Example**: in [Us](https://en.wikipedia.org/wiki/Us_(2019_film)) a family is attacked by their doubles | A silly outfit can be funny instead of scary | Plan |
| Your lamps go out behind you, one by one | You can see time running out without a clock on the screen | **Guess**. It follows from the first rule | A dark game can be hard to see on a phone | Built |
| We never point at it | You start searching every dark corner yourself | **Developer**: the maker of It Follows planned this in the script; "there are figures in the background that are much easier to miss" ([Den of Geek](https://www.denofgeek.com/movies/it-follows/34247/david-robert-mitchell-interview-it-follows-and-horror)) | Some players will miss it, so the dollhouse shows it afterwards | Plan |
| The house does not add up, and some rooms are far too big | You feel lost without knowing why | **Developer**: Kubrick on The Shining: "The hotel's labyrinthine layout and huge rooms, I believed, would alone provide an eerie enough atmosphere" ([Den of Geek](https://www.denofgeek.com/movies/iconic-set-design-the-shinings-overlook-hotel/)) | Getting lost can also just be annoying. The same page says people disagree on whether the impossible rooms were on purpose | Plan |
| Quiet after a close call | Fear wears off if it never stops | **Developer**: in Alien: Isolation a director watches how threatened you are, and at the peak it "backs off and sends the alien elsewhere". The alien itself is never told where you are ([Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation)) | Ours follows a fixed rule and can't be sent away. Only the house gets quiet | Plan |
| Not as scary as possible, but just scary enough, with a setting | Too much fear is less fun | **Research**: "enjoyment has an inverted-U-shaped relationship with fear", 92 visitors of a haunted house ([Andersen and others, 2020](https://pmc.ncbi.nlm.nih.gov/articles/PMC7734554)) | One haunted house, not a video game | Plan |
| Harsh, scream-like sounds only in the few biggest moments | They work, so they must stay rare | **Research**: horror films had more "noisy screams than expected" in a comparison of 102 films ([Blumstein and others, 2010](https://pmc.ncbi.nlm.nih.gov/articles/PMC3001365/)). Keeping them rare is a **Guess** | It shows what films do, not what works best | Plan |
| One simple rule you can say in a sentence | You are looking for something wrong within a minute | **Example**: in The Exit 8 you turn back when something is off, and need eight correct choices in a row; a critic found it "impossible to not grow paranoid" ([Wikipedia](https://en.wikipedia.org/wiki/The_Exit_8)) | We must not become a spot-the-difference game | Plan |
| No blood, no wounds | More people may play it, and it fits this kind of fear better | **Platform**: Roblox's "Mild" allows mild fear for all ages, "Moderate" allows moderate fear from 9 years ([content maturity](https://create.roblox.com/docs/production/promotion/content-maturity)) | Our label is only known after filling in the questionnaire. "Moderate" is likely | Rule |
| Progress shows as lit windows on the title house | You see it before you read anything | **Example**: Slopwater, see below | | Plan |
| Everything looks like a handmade model | Simple shapes look like a choice, and "nothing here is real" becomes part of the story | **Guess** | Toys can look cute | Plan |

## How chapter 1 plays

Made while building step 1. Almost all of these are guesses: they follow from the one rule, and nobody has played them yet.

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| Your first step on a floor starts the minute | Reading the room, or a slow phone, never costs you time | **Guess** | You can stand still at the start for as long as you like | Built |
| On floor 1 the first lamp hangs beside the doorway out of the entrance | It is the first thing to do, one second after your first step, and nobody has to explain that lamps can be switched on. A minute later it is also the light it walks out of, seen from across the courtyard | **Measured**: before this, the first lamp was behind you in some houses and the next one 50 studs away. That it reads as "it did what I did" is a **Guess** | You can walk past it. Then the doorway stays dark and you see less | Built |
| On floor 1 a little lift has to bring the key. It arrives just after the one behind you has come in | Without it a quick player had left before there was anything to see. Now you stand at the window when it walks through the hall you were just in | **Measured**: the test player, who knows the way, was at the key after 26 seconds. The lift is a **Guess** | That quick player waits about 40 seconds at the window. Somebody who looks around waits less | Built |
| One sentence of help, only once, when you have seen it: "Don't go back the way you came." | The picture explains it, the sentence confirms it | **Guess** | Players who can't read English only have the picture | Built |
| It has your clothes, but it is made of wood, its eyes are painted shut and it has no mouth | In chapter 1 it does not look at you, not even from two metres. Shut eyes make that visible | **Guess** | From far away you can't see the face. A wooden doll can look sweet | Built |
| It presses the same switches as you | A lamp you switched on goes out. A lamp you switched off goes on again | **Guess**, from the first rule | It takes a while to understand | Built |
| It closes a door you opened, once it is through. A shut door in its way opens and shuts again | You can shut doors on purpose and hear where it is | **Guess** | Shutting doors slows you down, and few will think of it | Built |
| You hear it come in, everywhere in the house | You always know when the minute is over | **Guess** | It takes away some doubt | Built |
| The longer you have heard nothing, the further its steps carry. They always come from where it really is | Never more than 45 seconds without a sign, and still no lie | **Measured** in 3,000 simulated floors and in the test plays, see REPORT.md | You can't judge its distance by loudness alone | Built |
| The colours fade when it is near | A warning without a warning sign | **Guess** | Hard to notice in a dark room | Built |
| A clock ticks beside the key | You can find it by ear, so getting lost stays short | **Guess** | It makes the search easier | Built |
| Every door has a pane above it that holds a little moonlight, and the stair door has a lamp that never goes out | Dark, but you always see the next way out | **Guess** | Less dark than horror fans may want. The setting "strong" is darker | Built |
| Running costs nothing | One minute later it runs too, and that is price enough | **Guess** | Players may run all the time | Built |
| The spare time shrinks from 30 seconds on floor 1 to 8 seconds from about floor 20 | Tension without new rules | **Guess**. The generator proves every floor with a walker who never runs | The walker knows the way. A real player doesn't | Built |
| Caught: it stands where you stand and looks you in the face for less than a second. Then the dollhouse. Only this floor is lost, and the next one is new | A fair price, and no blood | **Guess** | Repeating a floor can annoy | Built |
| The landing is safe | You need to breathe before the next floor, see "Quiet after a close call" | **Guess** | You can wait there forever | Built |
| Three settings for the fright. "Gentle" is brighter and quieter and never shows you its face | See "just scary enough" above | **Research**, the same study | Three steps can't fit everybody | Built |
| Sound captions are on from the start | Many people play without sound, and here sound is half the game | **Guess** | They also give away sounds you would have missed | Built |
| All sounds are real recordings by ProSoundEffects, the music is by APMOfficial | The pitched built-in sounds were "so freaking bad", and sounds made by AI feel fake | **Owner**, 2026-12-23. Every number is listed in [sounds.md](sounds.md) | Picked by name and measurement, not by ear | Built |
| A doll steps in bare wood, 7 dB louder than you | You must know at once which steps are yours | **Measured** from the waveforms, see [sounds.md](sounds.md) | Many dolls at once may get busy | Built |
| Finds and stars climb one chord, played by a real music box | Getting things should sound like one tune, never like a list of beeps | **Measured**: the pitch of 35 single notes; six of them make one E major chord | | Built |
| Near a doll the music loses its body and a low pulse gets faster | You feel it before you look round | **Guess** | A phone speaker hardly plays the pulse. There the thin music has to do it | Built |
| The sounds use Roblox's older Sound objects, not the newer AudioPlayer | Our test window mutes and counts these, and walls and distance are worked out in our own code anyway | **Platform**: Roblox prefers AudioPlayer for new work but says "Sound isn't deprecated" (its best practices list, 2026-12-15) | No echo worked out from the real rooms | Built |
| One picture on every floor is a photograph of the room you just left, with you in it, from behind | A quiet wrong detail. Nothing points at it | **Guess**. The idea was in the task for step 1 | Many will walk past it | Built |
| A painting of a hall with somebody at the far end, a little nearer every second floor | The same | **Guess** | The same | Built |
| Left and right arrow turn your head | People on a laptop without a mouse can play | **Guess** | | Built |

## With friends

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| Two to four friends in one house, moved forward from step 3 | Asked for | **Owner**, 2026-12-23: "I also would love to make a multiplayer horror game", and later the same day "it's fine to also go with your original idea so that we can test out a singleplayer experience". So one player first, friends in step 2. **Platform**: Roblox counts "[co-play](https://create.roblox.com/docs/videos/recommended-for-you-algorithm-q-a)" when it recommends games | Company makes people braver, so it may be less scary | Plan |
| One game instead of a second horror game | The rule gets better with every player: now you can't trust your friends either | **Guess** | It has to be good alone and together | Plan |
| It works without talking | Many players can't use voice | **Platform**: voice chat is for "13+ age-verified users in a specific set of countries" and needs a published place ([Roblox](https://create.roblox.com/docs/chat/voice-chat)). Fixed messages are allowed for playing together, not for chatting ([Roblox, March 2026](https://devforum.roblox.com/t/march-26-2026-an-update-on-our-age-check-to-chat-fast-follow-roadmap/4539685)) | Friends who can talk have it easier | Plan |
| If you are caught, you watch the dollhouse and can knock on rooms | Nobody should sit and wait, and your friends can't be sure the knock helps them | **Guess** | A good watcher could make it too easy, so both figures of a friend look the same | Plan |
| We never record voices | Copying a friend's voice would be scary, but it is private | **Guess**. [Mimesis](https://www.dexerto.com/gaming/new-horror-game-uses-ai-to-copy-you-and-your-teammates-movements-and-voices-3200757/) has monsters that copy players' voices | We give up a strong scare | Rule |

## What we learned from Slopwater

[Slopwater (Opus 5.6 Edition)](https://games.tslop.org/slopwater-opus/) is a browser game about a tiny submarine in a dark sea. We read its code on 2026-12-23; we did not copy any of it.

- **Its unease does not come from dying.** The words "death", "damage" and "chase" do not appear in its game code. The sea is full of huge household things: an 18 m door key, a 360 m clothesline, a dining table for 40.
- **One lit window.** The title picture is a giant dark house with one light on. "More windows light up as you find things." That is the progress bar and the goal.
- **Things react to what you don't do.** "When nothing moves, they get up and crawl toward the lit window."
- **You hear it before you see it.** Places are announced by sound captions such as "slow, heavy breathing" or "slow music behind a wall", each with its own range.
- **One odd line per thing, more than 60 of them.** "It's made of stone. The book is about you."
- **Something rare.** An eclipse with creatures that only come up then.
- **What we do differently.** Its sea is one fixed, handmade map, and you can't lose. We need random houses and something that comes after you.

## Dropped

| Idea | Why |
|---|---|
| Switch off every light in the house, then get back to bed | [Lights Off!](https://www.pcgamer.com/this-free-horror-game-is-about-the-sheer-terror-of-turning-off-the-lights-before-bed) already does exactly this, down to closing your eyes in bed |
| The name "After You" | Used by [another psychological horror game](https://www.fandom.com/articles/crossy-road-creator-goes-horror) |
| Hiding in cupboards | Every horror game has it, and here it can't work: it goes where you went |
| A bar that empties while you run | One more thing to look at. The echo of your own running is the price |
| The key simply lying there on floor 1 | The test player had it after 26 seconds and never saw what was coming |
| Glass in the courtyard windows | It mirrored the candles and hid who was walking on the other side |

## What you see when dolls break, and their eyes (2026-12-23, evening)

"Measured" means measured by us in our own test runs. "Guess" means nobody has tested it on players yet.

| Decision | Why |
|---|---|
| A crash is heard in the whole house, all lamps dip, the pieces glow red through the walls, and the beads at the top run into each other and burst | Measured: in five nights with real keys all 7 breaks happened out of sight, 29 to 156 studs away, and the sound only reached 90 to 120. The most original thing in the game went unnoticed. That this makes people try for crashes is a guess |
| Close by, the picture stands still for 0.08 s and the pieces keep their own colours under a thin red edge | Our first version painted everything flat red. In the pictures you could not see that it was wood |
| A red ring round a crash that is far away | In our pictures two dolls 45 studs away behind a wall were a red spot 40 pixels tall. Easy to miss |
| "Snap!" on the same yellow tape when a trap breaks a doll | Measured: a trap broke a doll and the only thing that changed on screen was one bead fewer |
| The result map stops for 0.4 s at each crash | It is the one place where you see how you made it. How long is a guess |
| Shut eyes that open for 0.3 s when a doll notices you | A reviewer found the doll that catches you asleep and blushing, so the one scare was sweet. That open eyes frighten more is a guess |
| The eyes are plain black without any grey, with one white point | The first pair had reflections and two points of light and looked cute in the pictures |
| They open at 6.5 studs, not only at the close pass | The server knows about a close pass only when the doll is already half a stud past its nearest point. By then it is behind your shoulder |
| In the caught moment the house goes dark and the light comes from below | A face lit from below is the oldest trick there is. A guess for this game. Off on the gentle setting |
| Night 1's first doll has its own light | Measured: a test player who never looked round finished night 1 without once seeing a doll |
| Star goals on the porch | Measured: pressing "Next" skipped the title, the only place that showed them. Night 2's goals were first seen on its result, already failed |
| The yarn fades near red prints while you carry somebody | Measured: walking on the yarn both ways was caught at the first meeting in 2 of 2 tries. The line said "walk here" where the red said "do not" |
| The key for the trap sits on the trap in your hand | Measured: it was on screen in 2 of 15 pictures, because the footprint it sat on is below the edge of the picture |
| Beads with your own hair and shirt | A reviewer took the plain faces for progress towards something. That hair makes them read as "yours" is a guess |
| The lantern in dark nights is a third smaller and further out | In the pictures it hung exactly over the footprints you have to read |
| Windows and boards on the back of the house, sleeping wooden faces in the portraits | Both looked unfinished in the pictures. You see the back from nearly every courtyard |

## One more (2026-12-23, night)

After a win the night was over and nothing asked you to stay. Now the door stays open. The plan came with the task, marked **Brief** below; every number says where it comes from.

| Choice | Why | Based on | Against it |
|---|---|---|---|
| The question comes on the porch, in front of the open door, not on a result screen | "Just after the round ends" is where people leave. Here you still see your own dolls in there | **Design rule**: [docs/design/LOOPS.md](../../../docs/design/LOOPS.md) | One more stop before the result |
| The person is safe the moment you are out; only buttons can be lost | Losing somebody you carried out would feel like a cheat. Nothing you own is ever at risk, only this night's buttons | **Brief** | With a full jar the buttons mean less. Then the number has to carry it |
| The number of the night is people out | One number everybody understands, and it is the thing you do | **Brief**. That it makes people go back in is a **Guess**: nobody has played it yet | |
| +10, +20, +40, then always +40 | The risk grows with the dolls, so the pay does too | **Brief**. How it feels is a **Guess** | In our test play 39 buttons were at risk after the first person, so +10 looks small beside it |
| The same recorded walk goes on instead of a new one | That is the game: the longer you stay, the more of you there are. The dolls walk out and in again, so the front hall becomes the busiest place | **Brief** | The first thing on trip 2 is often a doll that comes towards you |
| The night runs on by 7.5 s while you turn round (1.2 s), then it stands still. Always the same 7.5 s, however fast you press | Your dolls have to wait somewhere, and what they do outside must not hang on how fast you read. 7.5 s is half the rhythm of the front door | **Measured by us**, 40 runs each on eleven nights: with 1.5 s somebody who does not look on the second trip got through in all runs on nights 1 and 12 and in more than 9 of 10 on nights 3 and 8. With 7.5 s, in the same rooms, that is none, 4, 6 and 1 of 10. The careful player does not care: 87 to 100% either way | For 1.2 s dolls run through the hall at six times their speed. You are turning round then |
| Your dolls stand beside the door, on another spot after every trip | In front of the door they would stand in your face | **Guess** | |
| The clock starts with your step over the doorstep, not with the press | You can look in as long as you like | **Brief** | |
| The front door opens for a doll that goes out or comes in again, with the same knock 2.5 s before it comes in | Otherwise it would walk through a shut door | **Design rule**: the knock is the promise that a doll comes in | A few more moments to slip out |
| One doll may go out while a new one comes in | Both walk your steps, and you also left while a doll came in | **Measured by us**: our first test player ran out behind the one and into the other, in 16 of 40 runs of night 1. It could not see the doll behind the shut door. When it listens to the knock like a person, it gets out every time | Somebody who does not know the knock will be caught like that once |
| Rooms for person 2 and 3 of nights 1 to 25 are picked by a test | Meetings always fall on the same spots of the yarn, so one room is fair and the next one is not | **Measured by us**: every room of 24 houses, 40 runs each. Looking gets the person out nearly everywhere. Not looking swings between 0 and 100% from room to room. With the rule alone (deeper on every trip) nights 3, 11 and 12 let too many through | Everybody gets the same rooms on the same night |
| Never nearer than 95 studs of yarn | Rooms 61 to 78 studs from the door let nearly everybody through, looking or not | **Measured by us**, before the night ran on by 7.5 s. Not measured again | Small houses have only two to four such rooms, so rooms repeat from person 4 on |
| In night 1 the third person sits at the blind end of a hall | Night 1 has no side rooms, only the library and the ends of its halls | **Measured by us**: careful 100% in both, without looking 2% and 52% | A hall is not a room |
| Two more dolls at once on every trip, never more than 8 | Night 1 gets as full as night 4 by the fourth trip | **Brief** | From night 4 on the limit cannot rise any more |
| Three paid breaks on every trip | Otherwise a crack on trip 3 would lead to a crash that pays nothing | **Brief** | |
| Caught on a later trip ends the night | A second try with everything still in your hand would be no risk | **Brief** | It is the hardest moment to lose somebody. It takes the same 2.4 s, and one press starts again |
| Out of the door without the person on a later trip: the same question again | Starting the night over, as on the first trip, would throw away people who are already safe. Whoever has had enough walks out and stops | **Guess** | You can rest on the porch as often as you like |
| Leaving the game from the porch counts as "Stop", leaving from inside loses the buttons | Closing the game in front of an open question should not cost anything | **Guess** | |
| "Best 3" only from the second finished night on | With one night there is nothing to compare | **Design rule**: "first session stays clean", [docs/design/LOOPS.md](../../../docs/design/LOOPS.md) | |
| Friends: all must press, 10 s, one "Stop" ends it | Nobody is dragged back in | **Brief**. 10 s is a **Guess** | One sleepy friend ends the night |
| A friend who was still inside starts a new walk | Dolls only ever do steps somebody really did. Making up a way out for them would break the one rule | **Guess** | With friends the second trip starts with fewer dolls |
| The crack | The server knows every step the dolls will take, so it can promise a crash. A reason to go somewhere dangerous, and something to watch | **Brief**. **Measured by us**: 708 crashes in 132 nights of test players: 707 had a crack, 5.6 s before on average, at most 0.4 studs off. 740 opened, 5 closed again. The warning was shorter than 5 s in 92 cases, every time with a turn on the porch in between, where the night runs on | A crack that closes for no visible reason would look like a mistake |
| 6 s before, not 15 | About 70 studs of walking: far enough to go and look, too short to forget it | **Brief**, how it feels is a **Guess** | |

| The gate lifts by itself for whoever stands at it when nobody has pulled the lever for 17 s | Whoever stood about for 16 s before the lever made every two dolls break on that spot, for the rest of the night. No doll got to the lever, and alone the gate is 6.4 to 7.8 s of walking away but open for 6 | **Measured by us**, nights 3, 5, 7, 9 and 11: before, shut for 300 s and more, now open after 17 s. The numbers of the careful and the careless player on nights 1 to 12 stayed the same | Somebody could break all dolls on purpose and open the gate alone. It counts as an opening for the star |
| "Start over" on a later trip counts like leaving: from the porch the buttons go into the jar | It threw them away without a word | **Design rule**: the same as leaving | |
| A friend who joins during the question starts the 10 s | Alone there is no hurry, so the friend stood on the porch for as long as the other one liked | **Measured by us** in the rules: 30 s and no end | |
| The pause sheet holds you on the porch before a trip | Sliding over the doorstep behind the sheet would have started the clock | **Guess**, we never saw it happen | |

### The house fills up: holes stay (2026-12-23, evening)

The rule "two dolls that come within 4.5 studs break" stood under "never change by night, setting or player". It is changed now: **where two dolls broke, a hole stays for the rest of the night and breaks nobody again.** Why the old rule could not stay: all dolls walk the same walk, so every two of them broke on the same spot, every 30 s, all night. The second trip had as many dolls as the first, on most nights no doll ever walked out and in again, and "One more" was no risk for somebody who looked. The new rule is still the same on every night, in every setting and for every player, and you can see it: the hole is there. The first crash on a spot is exactly what it was.

| Choice | Why | How strong | What speaks against it |
|---|---|---|---|
| A hole breaks nobody again that night | See above, the table below | **Measured by us**, decided by the lead | A second thing to learn. Whether people understand it without a word, only people can say |
| All dolls go round a hole on the same side of it | Two that meet are then always on its two sides. It needs no agreement between them, and a doll that is alone does it, too, so you have seen it before two meet | **Guess**, seen in our pictures | |
| Back to the wall, chest to the hole, arms out, like on a ledge | You can see it from 28 studs away (picture `docs/pictures/14-past.jpg`), and it can only mean "do not fall in" | **Measured by us** in the pictures | At walking speed it takes less than a second |
| From 20 studs on they look at each other, and go on looking when they are past, eyes shut | It is the longest part (more than 2 s) and says: they saw each other. So nobody takes it for a crash that a bug forgot | **Guess** | |
| Nobody waits | The first idea was that one lets the other by. But a doll is always exactly 15 s behind the next. One that waits is late at every later meeting, and the red prints lie | **Design rule**: section 1 of design.md | |
| Your footprints near a hole move to where the dolls walk now | Red prints that lead through the hole while the doll walks beside it would be a lie, and people plan with them | **Design rule**: red = a doll will be here | They are no longer exactly where you stepped (up to 2 studs) |
| Two that would stand in one another (1.4 studs) still break at a hole | It is what you would see: they walk the same way in the same second, or you stood still for 15 s | **Measured by us**: 0 to 0.2 a night | The rule has an exception |
| The old hole is dark and glows a little while a doll goes past | A bright one looked like a crack that is about to burst | **Measured by us** in the pictures | In a dark house you see it late |
| The yarn goes round the hole, too | It lay straight across it, so the one thing that leads you said there was no hole. It uses the same rule as the dolls (`Hole.bend`) | **Measured by us** in the pictures | Loose buttons still float over a hole |
| The rooms of persons 2 and 3 are picked by what you **see** | See "Full, and you see it" below | **Measured by us** | One more thing the houses have to do at once |
| The gate lifts for whoever stands within 12 studs of it | It was 7. Who waited beside the gate and not in front of it, as the dolls teach you to, stood there for good: 461 s in one simulated night. Has a test | **Measured by us** | The gate stays up a little longer behind you |
| A mousetrap that lies there jumps aside | On night 2 it lies on purpose where the first meeting is, so it lay on the hole | **Measured by us** in the pictures | |

Careful player, 60 runs a night, three people (`bash scripts/side.sh fill "1 2 3 4 6 7 8 9 10 11 12" 60`). Before: 20 runs of the same script on the old rule.

| Night | Dolls on trip 1 / 2 / 3, before | Now | Pairs that get past each other in a night | Quiet for over 20 s on trip 2 / 3, before | Now | Buttons for three people, before | Now |
|---|---|---|---|---|---|---|---|
| 1 | 1.0 / 3.0 / 2.8 | **1.0 / 3.0 / 2.8** | 0.1 | 0% / 0% | 0% / 0% | 63 | 63 |
| 2 | 1.3 / 1.4 / 1.4 | **1.2 / 2.9 / 4.1** | 4.7 | 0% / 0% | 0% / 0% | 72 | 84 |
| 3 | 1.2 / 1.6 / 1.6 | **1.2 / 3.4 / 4.4** | 7.2 | 0% / 0% | 0% / 0% | 76 | 97 |
| 4 | 2.0 / 1.9 / 2.4 | **2.0 / 3.6 / 5.5** | 8.7 | 15% / 20% | 0% / 0% | 98 | 93 |
| 6 | 1.5 / 2.0 / 2.4 | **1.5 / 3.6 / 4.4** | 6.2 | 65% / 15% | 0% / 0% | 91 | 93 |
| 7 | 2.2 / 3.6 / 2.5 | **2.3 / 4.8 / 5.5** | 4.0 | 0% / 0% | 0% / 0% | 85 | 117 |
| 8 | 1.6 / 2.0 / 2.1 | **1.6 / 3.6 / 5.1** | 12.0 | 0% / 0% | 0% / 0% | 92 | 126 |
| 9 | 2.2 / 2.3 / 2.9 | **2.3 / 3.7 / 5.0** | 5.2 | 0% / 0% | 0% / 0% | 89 | 97 |
| 10 | 1.9 / 1.9 / 2.7 | **1.8 / 4.1 / 5.4** | 8.2 | 10% / 100% | 0% / 0% | 86 | 96 |
| 11 | 2.2 / 2.1 / 2.5 | **2.2 / 3.9 / 5.8** | 12.9 | 0% / 100% | 0% / 0% | 88 | 126 |
| 12 | 2.0 / 2.4 / 2.4 | **1.9 / 4.1 / 5.7** | 11.4 | 100% / 100% | 40% / 0% | 92 | 103 |

- **Quiet** = no doll within 12 studs, no pickup, no lever, no touch. The share of runs in which that happens.
- **Buttons**: 85 before, 100 now on average for whoever gets three people out, because more dolls mean more close passes. More people are caught on trip 3 now, so what really lands in the jar stays about the same: 84 before, 88 now. Nothing in the pay was changed.
- **Night 1 does not grow on trip 3.** It is so short that only 9 dolls ever come in. It is the first night, so it stays the gentle one.
- **Going on for ever is a risk now.** Eight people out in one night, careful player, 20 runs: night 1 85% before and 60% now, night 4 30% and 20%, night 8 90% and 20%, night 12 100% and 60%.
- **The crack still tells the truth**: 2447 of 2451 crashes had one, 5.6 s before on average (`bash scripts/side.sh cracks "1 2 3 4 6 7 8 9 10 11 12" 30`). 373 of the 377 shorter warnings had your turn on the porch in between.
- **All rooms of persons 2 and 3 were picked again.** Night 8 needed another one, as expected: with its old room only 40% got the second person out.
- Night 12 has the weakest second trip: 40% of the runs have a quiet stretch over 20 s. The other rooms there let too many people through who never look.
- In two played nights the scripted player saw a doll at a hole four times, always a single one. The moment when two pass each other is rare from where you stand. That is why the single doll has to explain it.

#### Full, and you see it (second pass, same night)

The first pass counted dolls in the house. A second tester with players of their own, who only know what is in front of their eyes, counted dolls **in sight**: on night 1 a doll was in sight for 9% of the first trip and 9% of the second. The house was full, but behind your back. And on night 2 nobody ever saw a doll go past a hole on the second trip, so the rule had no chance to explain itself. No rule was changed for it, only the rooms.

@@TABLE@@

- Careful player of `scripts/four.luau`: sees 100 degrees and 60 studs, not through walls, hears steps within 12 studs. 40 runs a night. "A hole" = runs in which you see a doll go past one from less than 45 studs away.
- Four kinds of players, three people a night: @@FOUR@@
- **Nobody was locked in** after the gate was mended. Whoever stands about for minutes can end up in a dance with their own dolls that repeats every 15 s. It ends as soon as they walk on.

### What you see and hear

| Choice | Why | How strong | What speaks against it |
|---|---|---|---|
| They jump off your back, stand in front of you and wave, then run to the fire | You carried somebody for a minute and never saw their face. It is the reward, so it comes before the question | **Guess** | It takes the 1.2 s in which you could already think about the question |
| The door in the middle stays free. "Stop" left, over the real jar. "One more" right, with the face of whoever is next looking over it | Left is what you have, right is what you could get. The two never stand on top of each other, so nobody presses the wrong one | **Guess**. The first version had both patches on the doorway and hid it | On a phone each thumb has one patch, but the eyes have to go from side to side |
| The house goes dark, lamp by lamp, and a ball of yarn rolls in, then waits | An open door with a light in it does not dare you. The ball is the only thing that moves, and it waits for you | **Guess** | |
| The ball waits where you can still see it through the door | On nights 2 and 3 the way turns off right behind the doorstep. In our pictures the ball was gone round the corner and the scene was empty | **Measured by us** in the pictures of both nights | There it lies close to the door and not deep in the house |
| You hear your dolls in there while the night stands still. Each one you hear is one that is inside | Your dolls are the danger, and you know their steps. How many there are is true, where the sound comes from is brought nearer to the door, otherwise you would hear nothing | **Brief**, the nearer sound is a **Guess** | In the rules they stand still at that moment |
| No camera drive. The picture turns round to the door in 0.7 s, and mouse, thumb and stick work all the time. A free mouse also turns the look a little | "The camera stays yours" | **Brief** | |
| "Stop": the buttons fly into the jar one by one | You see that they are safe now, before a number says so | **Brief** | 1.5 s until the result |
| Something new to wear is shown once, from the garden, after "Stop" | In first person you never see your own scarf | **Guess** | 2.4 s more, on four nights of the game |
| Result: the number big on the cloth, counting up with every person who hops on the table | People out is the number of the night. Stars and buttons are smaller now | **Design rule**: three beats, [docs/design/LOOPS.md](../../../docs/design/LOOPS.md) | |
| A new best: a star on "Best 3", and an empty place with a 4 beside the three people | The next goal is a gap in a row, no sentence needed | **Design rule**: name the next mark at once, same page | |
| Caught on a later trip: a jar with exactly the buttons of this night falls over, the number runs down to 0 | "Show it plainly". The real jar on the porch loses nothing, so it is a second, small one | **Brief** | Somebody could think the big jar is empty now |
| The lost buttons roll up the table and lie flat, under a lamp of their own | In the first version they rolled out of the picture and stood on edge in the dark. You could not see what you lost | **Measured by us** in the pictures | |
| The map: every trip in the colour of its person, pale and thin on the way in, strong on the way out | One long line in one colour cannot be read after two trips | **Brief** | June's white and the pale way in look alike |
| The crack is broken boards with red light from below | Red means a doll is or will be here. The boards stand up and the light reaches the ceiling, so it can be seen from far away. The hole itself is painted, the floor stays whole | **Brief**, the red is our own colour rule | Nobody falls in, however deep it looks |
| Light on walls and ceiling, a soft glow and sparks up to the ceiling, not only boards | From 30 studs away a doll in front of it hid the whole crack in our pictures. Now you see it over its head | **Measured by us** in pictures from 11, 24, 30 and 41 studs | The wall lamps are yellow too. What sets it apart is that it flickers and grows |
| It opens in seven jerks with a creak each | A steady growth is easy to miss from the corner of your eye | **Guess** | |

Fairness, measured by us with `bash scripts/trips.sh 60`: 60 runs for each night and player, nights 1 to 12 without 5, which has no "One more".

| Night | Careful: 2nd person | Careful: 3rd | Late and wobbly: 2nd | 3rd | Never looks: fails the 2nd | Looks on the first trip only: fails the 2nd |
|---|---|---|---|---|---|---|
| 1 | 100% | 98% | 100% | 96% | 100% | 100% |
| 2 | 98% | 85% | 76% | 56% | never gets the 1st out | 100% |
| 3 | 100% | 95% | 91% | 81% | 100% | 83% |
| 4 | 100% | 88% | 95% | 85% | 100% | 100% |
| 6 | 96% | 91% | 86% | 70% | 71% | 98% |
| 7 | 98% | 71% | 91% | 55% | never gets the 1st out | 100% |
| 8 | 98% | 80% | 81% | 58% | 100% | 100% |
| 9 | 95% | 81% | 81% | 61% | never gets the 1st out | 100% |
| 10 | 100% | 90% | 91% | 83% | 100% | 96% |
| 11 | 100% | 95% | 90% | 56% | never gets the 1st out | 88% |
| 12 | 98% | 93% | 91% | 76% | 95% | 90% |

The goals: careful at least 85% for the second and 60 to 95% for the third person, never looks at least 60% failed. They are met on every night but one: on night 1 the third person comes out in 98%. Nobody was ever locked in. These players are machines: they always see the red prints. A person will do worse.

## Close relatives

- [Echo](https://en.wikipedia.org/wiki/Echo_(2017_video_game)) (2017): copies of you learn what you did while the lights were on. The page doesn't mention them walking your exact route.
- [Mimesis](https://www.dexerto.com/gaming/new-horror-game-uses-ai-to-copy-you-and-your-teammates-movements-and-voices-3200757/): its monsters copy the movements and voices of your team, using AI. The article doesn't say how, and mentions no fixed route or delay. It is the closest one to our version with friends.
- When we made the first version we searched for a horror game where the monster repeats your own route with a delay and found none. We later did find one that is close: Echoplex, see the table at the top.

## Not used as a source

Pages we could not open: the Guardian interview about the set of The Shining, two interviews with the maker of It Follows, Thomas Grip's lessons on horror, and an interview with the maker of The Exit 8.
