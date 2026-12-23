# Scrap Titans: why it works this way

The labels (**Research**, **Guess** and so on) are explained in [docs/DECISIONS.md](../../../docs/DECISIONS.md). The plan itself is in [vision.md](vision.md).

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| One enemy at a time instead of team fights | Nobody could follow the fight | **Owner**, 2026-12-23: "there is so much going on". **Measured**: 4 against 4, and 520 sounds a minute | Less spectacle. Team fights stay in the yard | Built. Sounds are down to 196 a minute |
| What you tear off, you wear | In the old game the arm was thrown away and your robot never changed | **Owner**: "Nothing about it makes me still want to play". **Platform**: a game without progression becomes "repetitive, boring, and shallow" ([Roblox](https://create.roblox.com/docs/production/game-design/core-loops)) | None found | Built |
| You start with one arm | The empty shoulder explains the goal without a tutorial | **Guess** | A weak start could feel unfair | Built. The second arm is on after 15 to 33 s in scripted play |
| Your height is your score | You can see it, compare it and take a picture of it | **Guess** | Bigger may just mean easier to hit | Built: 9 m to about 24 m |
| After a run you keep one part, the rest becomes credits | Every run gives you something, even a lost one | **Owner** asked for credits you earn by playing. Keeping one part is a **Guess** | None found | Keeping a part is built, credits are planned |
| You start as your own Roblox character in a garage, and money is tight | You feel how big the Mecha is, and it is yours | **Owner**, 2026-12-23 | It delays the first fight. Roblox says players decide "[within minutes](https://create.roblox.com/docs/production/game-design/onboarding)", so the first visit must be quick | Planned |
| Cockpit view in fights | It makes the machine feel huge | **Owner** suggested it. **Developer**: Lost Planet 3 moved its mech rides to first person to show scale. Producer Andrew Szymanski: "another way to immerse the player like he/she is driving a mech" ([GameWatcher, 2013](https://www.gamewatcher.com/2013-14-08-lost-planet-3-goes-first-person-in-mechs-to-immerse-in-scale)) | You see less of what you built. **Example**: Armored Core 6 has no cockpit view at all; the writer guesses that is because its fights are so fast ([Gamepressure, 2023](https://www.gamepressure.com/newsroom/armored-core-6-is-there-cockpit-view-fpp-explained/z05de2)) | Built. **Measured** with a scripted player in three paired runs: the aim was on the arm 67, 50 and 70% of the time in the cockpit, and 83, 74 and 84% from outside. It turns with the arrow keys, so a mouse may change that. **Changed 2026-12-23:** the cockpit got real controls and light aim help, see [The pilot and the cockpit](#the-pilot-and-the-cockpit) |
| `V` switches between cockpit and outside | People differ, and we don't know yet which one is better here | **Platform**: "Allow players to choose between 1st and 3rd person camera views" ([Xbox guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)) | Two views to keep working | Built. The outside view is the default until a person has tried both. **Added 2026-12-23:** one short hint about V during the second foe, and the game remembers your choice |
| Almost no camera bob or shake in the cockpit | It makes some players feel sick | **Platform**: the same guideline says to avoid camera shake and bobbing, or let players turn them off. It also asks for an adjustable field of view | Less feeling of weight, so sound and the arms must carry it | Bob is limited. A field of view setting is not planned yet and should be |
| Classes differ in where parts can go | You can see the difference before you read anything | **Owner** asked for classes. Splitting them by sockets is a **Guess** | None found | Planned |
| 1 against 1 with a friend, where the loser loses nothing | Losing your things to a friend is no fun | **Owner** asked for duels. **Research**: [connection with others predicts coming back](https://link.springer.com/article/10.1007/s11031-006-9051-8) | Without stakes it could feel empty, so the winner gets a copy of a part | Planned |
| Fuse: two friends become one titan | A reason to bring a friend that other games don't have | **Owner** liked it best. **Platform**: Roblox counts "[co-play](https://create.roblox.com/docs/videos/recommended-for-you-algorithm-q-a)" when it recommends games | Hard to build, and the second player needs enough to do | Planned |
| Robots are called Mecha, the game stays Scrap Titans | "Mecha" is a common word for giant robots, but a game called [Mecha Mayhem](https://www.roblox.com/games/128310806163809/Mecha-Mayhem) already exists on Roblox | **Owner** suggested the word | None found | Built in the climb. Some older yard screens still say "mech" |

## Smaller choices in the climb

| Choice | Why | Based on |
|---|---|---|
| Each part adds more height than the last: about 1.6, 2.2, 2.8, 3.4 and 4 m | Every bolt-on has to feel bigger than the one before | **Measured**: 9 m to 23.9 m in a full climb. That it feels better is a **Guess** |
| The enemies are 12, 16, 22, 30 and 42 m tall, give or take 2% | The first set, 11 to 31 m, did not tower over you | **Measured** from pictures. The exact sizes are a **Guess** |
| Order: rail, lightning, mortar, twin guns, giant rail | Each gun looks and fires differently, and the first is a plain straight shot | **Guess** |
| Only the big arm comes off | The small arm was loot that made you no taller | **Measured**: seen in a run |
| Enemies aim slightly behind you | Moving should be how you avoid getting hit | **Measured**: in an early run 58% of their shots hit |
| An enemy lands where you are looking | He could land behind you | Found in the code, then fixed |
| In the cockpit, a bolt-on swings the camera out for 1.5 s | Otherwise you never see yourself grow | **Guess**, looks right in pictures |
| Things between you and the camera turn to glass | A container filled the screen for 2 s | **Measured** |
| Short rests between sounds, and a hush around a tear and a bolt-on | Those two moments have to stand out | **Measured**: 247 sounds a minute down to 196. Nobody has listened to it yet |
| After a full clear, enemies are 8% taller and 14% tougher | There is always a taller you | **Guess**, tried in a simulation |
| Dropped: shoulder joints and the back part in the cockpit view | They hung in front of the crosshair | **Measured**: seen in pictures |

## The pilot and the cockpit

Added 2026-12-23, after the owner said: "I think we should be able to see the character in their Mecha and also in 1st person it should feel like I am in a Mecha with a bunch of controls."

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| Dropped: your avatar sits in an open seat where a robot has its head | You see yourself in it | The open seat was a **Guess** | **Owner**, 2026-12-23: "The player is supposed to be contained in a big machine robot thingy. [...] There's no proper protection" | Replaced by the closed chest, see the next section |
| The pilot grows a little with the Mecha, from 0.92 to about 1.4 times life size | On a big Mecha the camera is far away, and a life-size pilot becomes hard to find | **Measured**: head and shoulders are 52 px at the start, 44 to 45 px after foe 2 and 37 px after foe 4. Life size would be about 29 px there | The pilot is less honest as a ruler | Built |
| A plain pilot in an orange suit sits there until your avatar has loaded | Nobody should wait for a face | **Measured**: the avatar takes about 1.3 s to load | A quick swap you may notice | Built |
| Foes have no pilot | You can tell at a glance who is a person | **Guess** | Foes could feel less alive | Built |
| The end picture starts on your face and draws back to the whole Mecha | You are the subject, and the height feels bigger after a close-up | **Guess** | It takes 1.7 s. You can click a part before it ends | Built |
| Hands, sticks, throttle and lever move with what you do | It has to feel like you drive it | **Owner**. **Example**: Steel Battalion came with a controller of 44 input points. Critics loved it, but it made little profit ([Wikipedia](https://en.wikipedia.org/wiki/Steel_Battalion)) | A real panel is a hobby for few people, so ours moves by itself and adds no keys | Built |
| The dashboard starts with an empty slot, and every part you bolt on plugs a module into it | The growth you see from outside should also be visible from the seat | **Guess** | Small on a phone | Built. A module has the colour of the foe who lost it, kicks with its gun, and falls out with the part |
| Hull, height and foe distance are gauges, and the HUD card goes away in the cockpit | Saying it twice makes a screen busy | **Owner** on the old game: "there is so much going on". Moving it to gauges is a **Guess** | A dial is slower to read than a number | Built. Three HUD items are left: foe, crosshair, hint |
| The cockpit stays level, and the horizon is always in the window | Fewer people should feel sick | **Research**: "only the earth-fixed horizon was able to significantly reduce visually induced motion sickness" ([Frontiers, 2020](https://www.frontiersin.org/articles/10.3389/frvir.2020.582095/full)). **Platform**: avoid shake and bobbing ([Xbox guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)) | In that study a thing that merely stays still did not help enough. So the frame around you is there for looks, and we don't claim it prevents sickness | Built. No person has tested it |
| The lamps come on one after another in 1.3 s, while you can already move and shoot | Switching a machine on is half the fun | **Example**: every Steel Battalion mission starts that way (same page) | Could bore you the tenth time, so it is short and never makes you wait | Built |
| A nut on a string swings with your steps | One loose thing shows weight without shaking the camera | **Guess** | One more thing that moves | Built |
| Light aim help from the seat, for arrow keys, gamepad and touch | The arm was harder to hold in the crosshair than from outside | **Measured** with a scripted player in three paired runs: aim on the arm 75, 71 and 77% now, 73, 68 and 67% before | A mouse gets no help, so a mouse player has to prove it is not needed | Built. It only slows the turn over the foe's big arm and follows part of its movement |
| Your arms sit further apart in the cockpit | From foe 3 on they covered much of the window | **Measured**: above the dashboard, your own Mecha now takes 8.9 points more of the view at foe 5 than at foe 1. It used to take 12.2 points more | In total the new cockpit covers more than the old one, 34.1% against 22.7% at foe 5, because a dashboard and a frame take room | Built. The middle of the picture stays clear |
| Shoulder guns sit further out and the back gun lower | They hid the pilot | **Measured**: seen in pictures | A slightly wider target | Built |
| A new climb starts in a clean yard | An arm from the last climb lay there with BOLT IT ON over it | **Measured** in normal play: the old build left a piece in 2 of 3 climbs, the new one in none of 5 | None found | Fixed |

Dropped on the way:

| Idea | Why not | Based on |
|---|---|---|
| A smaller pilot | The first version was 45, 39 and 32 px tall at those same moments, too small to recognise late in a climb | **Measured** |
| The yellow rim around the cockpit view | A real frame does the job | Seen in pictures |
| The see-through arm in the cockpit | It hung in front of the window. The empty slot says the same | Seen in pictures |
| Hull dial and height in the lower row | The lower edge of the screen cut them off. They swapped places with the name tag and the lamp | Seen in pictures |
| Aim help for the mouse | A mouse is exact enough, and help you didn't ask for feels wrong in the hand | **Guess** |

## What we learned from similar games

- [Break Apart: Mech Battles](https://allthings.how/roblox-break-apart-mech-battles-how-to-play/) (Roblox): cockpit fights, duels with friends, parts bought with scrap, and a pilot who is thrown out. The guide does not mention wearing enemy parts, growing or fusing.
- [Mecha Mayhem](https://www.roblox.com/games/128310806163809/Mecha-Mayhem) (Roblox, beta): build, customise and pilot giant mechs, against bots, players and waves of monsters. The page showed nobody playing when we looked on 23 December 2026.
- Robocraft, where this game started: see [INSPIRATION.md](../INSPIRATION.md).

## Not used as a source

Pages we could not open, so we don't lean on them: a Softpedia piece on Lost Planet 3, "Of Mechs and Men" on Medium, and a PC Gamer article on why mech games rarely let you leave the cockpit. Worth reading in a browser before we build Eject.

## The closed Mecha, the garage and heavy steps

Added 2026-12-23, after the owner said: "The player is supposed to be contained in a big machine robot thingy", "what happened to the whole garage that you are supposed to start off in? Can I get back to the garage?" and "Does it get heavier the more I put on or?"

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| You sit in the chest, behind a window with bars, and the Mecha has a head again | It has to look like a big machine that protects you | **Owner** asked for the protection. The chest is a **Guess**, chosen from three versions built in the game and compared in pictures | From behind you only see yourself through a small rear window | First version built. The owner has not chosen between the three yet |
| Not chosen: steel doors over the window, and an armoured cage on top | The doors hide you completely. The cage looked like a crane cab, not a robot | **Measured**: seen in pictures | The doors protect best | Removed from the code on 2026-12-23, after the glass wheelhouse was chosen |
| The pilot is drawn at 0.62 of life size at the start | The Mecha then stands more than two and a half times as tall as you | **Guess** | Your face is smaller on the screen | Built. You are the same size on foot, so nothing jumps when you climb in |
| The game starts in the garage, and every climb ends there | You see that the Mecha is yours before you fight in it | **Owner** | One more key before the first fight | Built. E works from anywhere in the garage, so nobody has to walk first |
| The garage is one hall for everybody, inside the ribs of a dead titan | You see your friends and their Mecha in the bays next to yours | **Owner** asked to see other players. The ribs are a **Guess**: the sky lights the hall, and it belongs to this game only | Climbs are still private | Built, with eight bays |
| Empty Mecha stand in some of the free bays | An empty hall feels dead, and they show how big you can get | **Guess** | Somebody could take them for other players, so their signs only show a bay number | Built |
| G, pressed twice, takes you home from a fight | There was no way out | **Owner**. Asking twice is a **Guess**, because the parts of that climb are lost | A key more | Built |
| The bigger the robot, the deeper and longer its steps, the more dust and the more the ground shakes | Size should be felt, also from a foe | **Owner** asked whether you get heavier and then agreed to this | Deep sounds are hard to hear on a phone | Built: pitch 1.17, 0.86 and 0.64 at 9, 15 and 24 m. Nobody has listened to it yet |
| Growing does not slow you down | Growing is the reward | **Guess**, not researched | Weight has no price yet. That comes with the weight limits of the frames | Built |
| No extra shake in the cockpit | Shaking views make some players feel sick | **Platform**: the Xbox guideline above | The steps are weaker from the seat | Built. The arms and the nut on the string move more on a big Mecha, as before |

## The lobby and the test area

Added 2026-12-23, after the owner asked for "a test area, lobby area like typical multiplayer Roblox games have".

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| The square is part of the garage hall, not a separate place | You see other people without a loading screen or an extra step before the first fight | **Guess** | The hall is a bit bigger to draw | Built |
| Gates you walk through, and the same choices as buttons | Gates are easy to understand on foot, keys are faster once you know them | **Guess** | Two ways to do one thing | Built |
| A board with the tallest Mecha, and a pole with the height of every foe | Height is the score of this game, so the square shows it | **Guess** | In Studio the board stays empty until somebody has finished a climb | Built. The saved list has not been tried in a published game |
| Every part is free in the test area, and nothing there is saved | You can try a part before you fight for it | **Owner** asked for a test area. Free parts are a **Guess** | It shows the later parts early | Built |
| The test area is shared | Friends can compare Mecha | **Owner** asked to see other players | None found | Built. **Measured** with two players: each saw the other's Mecha with its parts |

## The look: storybook, and a person who drives

Added 2026-12-23. The owner first agreed to the industrial look with one change: "it should be clear that a human is driving the Mecha. Right now it just seems like a robot." Later that day they sent two pictures of the storybook look and wrote "This art style is so freaking good". Asked which look the game should have, they chose storybook for everything.

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| Storybook for the Mecha, the foes and the valley | It is the look the owner likes best | **Owner** | The other two looks are dropped | Built. The industrial cabin is parked on the branch `feat/scrap-titans-metal-cabin` |
| It must be clear that a human drives | The Mecha read as a robot with a mind of its own | **Owner** | None found | Built, measured below |
| Enemies have faces, you have a person | You see at a glance who is who | **Guess** | The Mecha loses some charm without its little head | Built: no head, no lamps in a pair, no bib that looks like a mouth. The roof has three work lamps and a beacon |
| A glass wheelhouse with a thick roof where the head was | It is the highest part of the body, and you see in from all sides, also from behind | **Owner** asked for a closed cabin earlier. The shape is a **Guess** | More glass looks less armoured than a chest with one window | Built. Four stout posts, a brass rail, a guard rail at the side, nothing in front of the face |
| The person is 0.84 of life size at 9 m, was 0.62, and grows nearly as fast as the machine | From foe 3 on they became too small to see, because the camera moves back | **Measured**: head and shoulders are 45 to 50 px at 9, 13 and 19 m | The machine stands about twice as tall as you on foot, not nearly three times. And you no longer see from the person how much you grew: only the world and the foe show that | Built |
| The seat back ends under the shoulders, warm light behind and in front of you | You stand out from behind, where the player looks from | **Measured**: in the last test run, the normal view shows 78 to 99% of head and shoulders, standing, turning and walking, at 9, 13 and 18.5 m, the last one with all five sockets full. A 24 m Mecha was only calculated, not photographed | An explosion hides you for a moment: an earlier run had one moment at 44%, through smoke | Built |
| The gun on the back stands on the roof, its pack hangs under the window | Beside the head it hid the driver | Seen in pictures | With that gun on, the cabin is no longer the highest point | Built |
| You pull a lever when a part goes on, duck when you are hit, raise a fist after a win | A person does things | **Owner** agreed to the proposal. Which moves is a **Guess** | From behind it is small, and the fist is over in 1.5 s | Built. Many small hits give one duck, not twenty |
| Your name on a plate under the window, front and back | It is your machine | **Guess**, after the names on fighter planes | The pack covers part of the rear plate once the back gun is on | Built, with your display name |
| The machine stands dark and slumped until you sit in it, then the lamps come on one by one | It does nothing without you | **Guess** | None found | Built |
| When you lose, you climb out, jump down and wipe your sleeve | You are never hurt, and every climb ends with the person | **Guess** | The end screen comes 1.3 s later than before, 3.5 s after the last hit | Built |
| Your own Mecha has a thin cream line around it, foes do not | Against green woods a yellow and a blue machine both have many colours | **Owner** asked that your Mecha stands out. The line is a **Guess** | A drawn line is not in the world | Built. It goes away in the cockpit view |
| Old Brass is dark bronze instead of gold | He was nearly the same yellow as you | Seen in pictures | Less gold on the last foe | Built |
| Garage, lobby and test area in stone, wood and sailcloth | They were still grey metal | **Owner** chose storybook for everything | None found | Built |
| A shot starts in the hole of the barrel you see | It started beside the gun | **Measured**: the drawn shot began 1.6 to 9.0 studs from the barrel, the server's up to 16.4. Now 0.0 and at most 1.8 | None found | Built. Drawing and server read one table, `Sim/Muzzle.luau` |
| Trees between you and the camera fade | With your back to the woods a 23 m Mecha had the camera inside a tree for 4 s | **Measured** in a scripted climb | You see that a tree is fading | Built |

## Sound: real recordings

Added 2026-12-23, after the owner wrote: "you should revamp the audio and the sounds of Scrap Titans, it sounds so freaking bad. Create much better sounds".

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| Recordings from Roblox's audio library, by ProSoundEffects and APM Music only | The old sounds were Roblox's plastic footsteps and the volume slider click, bent into shape. No sheet of recordings was ever filled in, so that is what everybody heard | **Owner** wants better sounds and no ElevenLabs. **Measured**: the sheet had id 0 | The game now needs these numbers to load | Built |
| This is an exception to "no asset numbers", for sound only | There is no other way to play a recording | **Owner** asked for much better sounds (quoted above). The orchestrator passed this on as an agreed exception, for audio only | If Roblox ever removes a recording, that take goes quiet | Built. All numbers are in `src/client/Sounds.luau`, the table is [sounds.md](sounds.md) |
| Three or more takes of everything you hear often | The same sample twice in a row sounds like a machine gun | **Guess**, common practice | More to load | Built, checked by a test |
| Chosen by measurement: does it load, when does it hit, how loud, how low | Nobody who built this can listen | **Measured** in a hidden Studio with an AudioAnalyzer | A number does not say whether a sound is nice | Built. **The owner has to listen** |
| Sounds share lanes in a climb: small guns, big guns, hits, steps | With ten guns every shot would be a wall of noise | **Measured**: without lanes that tight there were 411 cues a minute | Some shots are silent | Built |
| Your hits are a hammer on steel, theirs on you a dull dent | You can tell them apart without looking | **Guess** | None found | Built |
| Garage music "Woodland Walks", fight music "Fantastic Race" | The first is described as light, playful, plucked strings. The second grows steadily louder over two minutes, about as long as a climb | **Measured** loudness, and the publisher's own description | Chosen without hearing them | Built, quiet, and it steps back when an arm comes off |
| No sound when the mouse passes over a button | It says nothing | **Guess** | None found | Removed |

## Parked robots and words

Added 2026-12-23, after the owner asked "How do I get in other robots in my garage?" and wrote "A lot of this copy and in game stuff looks like and reads like AI slop and I really hate that".

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| CLIMB IN shows only next to a robot, and puts you in that one | It showed everywhere and always put you in your own | **Owner** | From the far end of the hall you now have to walk | Built |
| A parked robot takes you to the test area, never into a climb | You would start the climb with parts you did not win | Agreed with the orchestrator | You cannot fight in Bulwark until you have built him | Built. The buttons in the test area show what he wears |
| Lines that describe the picture are gone | "RIPPED IT OFF!" when you see and hear the arm come off says nothing | **Owner** | A new player gets less help | Built. In a climb the game now only says which key or what to shoot, until you have done it once |

## The three dullest stretches

Added 2026-12-23. Three full climbs by the scripted player were timed. The longest stretches without anything new were all the same one: his big arm is on your shoulder, and he keeps shooting with the small gun until he falls.

| Stretch, from "arm on" to "he falls" | Seconds in the climbs |
|---|---|
| Foe 5, Old Brass | 24.4 (the other two recordings stopped before he fell) |
| Foe 4, Hailstone | 17.3, 20.1, 24.7 |
| Foe 3, Potshot | 15.9, 20.9, 17.0 |

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| Without his big arm he runs at you, twice per foe from foe 3, once for foe 2 | He becomes dangerous in a new way at the moment he used to become harmless | **Measured** where nothing happens. The charge itself is a **Guess** | One more thing to learn | Built |
| A red strip with arrows shows the path 1.1 s before he moves | You must be able to see it coming | **Guess** | It covers part of the ground | Built |
| Miss, and he is dizzy for 2.4 s and takes double damage | Getting out of the way should pay, not only save you | **Guess** | Fights get a little shorter | Built |
| A hit costs 17% of your hull and can never finish you | A mistake hurts, but a run at you should not end the climb | **Guess**, checked in the fight model: a good player still clears it more than 60% of the time | An empty threat when you are nearly wrecked | Built |
| The dash has a use now | It was a button without a reason | **Guess** | Walking out of the way works too | Built. The key is shown until you have dodged once |
