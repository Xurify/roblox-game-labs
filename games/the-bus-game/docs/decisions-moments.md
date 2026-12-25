# Decisions: the transitions

"Measured by us" means: seen in a picture or a number from the hidden test Studio on 2026-12-23. That Studio runs at 5 to 15 frames a second while other builders use the PC, so nothing here proves 240 FPS, and nobody has heard the sounds in time with the pictures.

## How it works

| What | Why | How sure | Against it |
|---|---|---|---|
| One camera for the whole game (`Moments/Rig`). What you see is your own head or a line through the world, plus what is left of the picture before it. That rest keeps its speed and runs out like a heavy door with a damper | Every change can start and stop at any time without a jump. Nobody has to think about what was on the screen before | measured by us: a check looks at every frame of every film and fails above 75 studs a second; a test in `tests/moments.spec.luau` breaks every line off every 0.35 s at 15, 60 and 240 pictures a second | the last few centimetres take a little longer than you would guess |
| Roblox's own camera keeps running all the time | Mouse, thumb and gamepad keep working during every change, and there is nothing to give back at the end | measured by us with keys, a guess for gamepad and touch | we have to write our picture over the one of Roblox in every frame |
| A moment is a list: a line for the camera, things that happen at a time, an end (`Moments.play`) | Eleven changes with one engine. When one is skipped, everything that must happen happens at once | measured by us | |
| The server only counts seconds. `Sim/Travel` turns them into metres: a heavy start, a soft brake, 0.9 s of standing before the door opens | The bus has weight, and nobody has more or less time because of a picture | tested: it never rolls backwards, never jerks and ends exactly where the rules end | the last 0.9 s of each road are spent standing |
| The light of the picture (warm, cold, dark) is six numbers that run after their goal (`Moments/Mood`) | A blink in the middle of a dark night in the middle of an arrival still works | guess | |

## What you see

| What | Why | How sure | Against it |
|---|---|---|---|
| Loading is the wet windscreen at night. Two lamps come on behind the rain, one stroke of the wiper, and there is the hall | You wait anyway; this way the wait belongs to the bus | measured by us in pictures | the wiper moves for 0.8 s. On a slow computer you see it in few steps |
| Title to play is one line of 5.4 s: over the sign, along the side, the door folds open, up the step, to your place. Any key skips it | The bus is the best thing we have, so you see it from outside once | measured by us in pictures | the second time it is long. That is why any key ends it |
| The gate of the hall is a roller door with a night painted on it. Behind it the landscape is put up | It hides the building, and it is a picture to look at while you wait | measured by us | somebody who runs to the wheel at once waits behind it |
| You get into the driver's seat around its side, not through its back | The straight way showed the inside of the seat for two frames | measured by us in pictures | 0.7 s instead of 0.4 |
| Two knitted gloves on the wheel | You see that you are the one who drives | measured by us in pictures | they cover a part of the dials |
| Four tunnels: a brick town gate, a rock with a small lighthouse, a book of paper arches, a quilt over hoops. In the middle of each the landscapes change places | A gate tells you where you are going. In fog alone you saw nothing for four seconds | measured by us in pictures | each costs about as much to carve as a large house |
| A tunnel gets longer, by one lamp at a time, until the next landscape is ready | A slow computer never shows an empty world | measured by us once | |
| At a stop the light of that place falls through the door. Its colour is taken from the lamps that stand there | Every stop has its own light on the floor without anybody setting it | measured by us in pictures | a place with no lamps gives blue moonlight |
| Whoever you put off walks past you and unfolds outside on the step, higher than the door. Then the bus drives and you look back at it in the red light, small, and gone | Until the last step nobody knows whether it was the right one | guess | 7.5 s instead of 6.5. With 8.5 s two of our fairness tests failed |
| A lost night: five clicks from the back to the front, dark, a match | It is the end of a night and the beginning of the next in 4.2 s. No text in between | guess | the script asks for three seconds, we need 4.2 |
| Out of the door the picture gets cold and clear, inside warm and close, in 0.45 s, with a short blink of the eye | You feel the door without a sound | guess | |
| Somebody who asked their computer for less movement gets short, straight ways, a quarter of the nodding and leaning | Movement of the picture that your body does not feel makes some people sick | guess, checked in the code only | |

## Tried and dropped

| What | Why |
|---|---|
| Changing the landscape in a bank of fog | You saw nothing, and it looked like a fault |
| A camera that is moved by tweens | Two tweens after each other stop in between, and breaking one off jumps |
| The one who never got on unfolds in its seat | You then know the answer 6 s too early |

## 2026-12-25: a bus one likes to stay in

The owner said yes to four things: the kids hum, the bus remembers, one quiet stretch, a goodbye. How they look and sound was decided here. Nothing of it was seen or heard in Studio yet: the pictures ([inside](pictures/cosy/inside.jpg), [drawings](pictures/cosy/drawings.jpg)) and the sound were computed from the real code on Linux.

| What | Why | How sure | Against it |
|---|---|---|---|
| One tune of about 20 s in four variations, five notes of one scale (pentatonic). One kid begins, the next comes in every four beats | With these notes nothing can clash, not even when somebody is late. Coming in one by one tells you that it spreads | guess | whoever plays for hours knows it by heart. At most three a trip, at least 90 s apart (45 in the quiet stretch) |
| The voices are short pieces of recordings the kids already use, played faster or slower to the note | No new asset ids. Each kind keeps the voice one knows | pitch measured by us: at most 16 hundredths of a half tone off | cut recordings may sound like a toy organ. This must be heard in Studio first |
| One voice for each kind, five at most, about 4 dB under the engine | A full bus would be a choir | level measured by us, taste a guess | with a loud room around you, you may not hear it. It must be missing nobody |
| It follows the music volume as well as the main volume; nothing is shown | It is music, so whoever turns music off means this too | guess | |
| A fake is 0.17 to 0.29 s late, or 0.7 to 1.1 half tones beside the note | Fair and small. It can be heard, but the game never depends on it | guess | somebody with no ear for it gets nothing. That is why it is never the only sign |
| Tail, ears, feet and a sway follow the same beat as the sound; a third of it with calmer movement switched on | You see it with the sound off | guess | |
| The light goes from 255/190/118 to 255/174/92 and 14 % brighter, over a few seconds | You feel it more than you see it. No new lamps | guess | may be too little to notice |
| Six kinds of things in 24 places on the ribs, the window sills and the backs of the benches | They hang where a real bus has wood. The spec checks that none covers a window, a seat or the aisle | measured by us in pictures and in the spec | the drawings that hung there before are mostly hidden by the ribs. We left those alone |
| Each family has its own hand for drawing, each kind a badge and a favourite gift: the hedgehog a cushion, the hare a scarf | So one can say "that is from the hedgehog" | the 15 hands with the settings the owner approved ([mock-up](pictures/drawings/styles.png)), gifts a guess | a small drawing is only read from about 6 studs away. Six of the ten things to draw exist. The little extras of the mock-up (the moon, the bubbles, the flame, written words) are not in |
| The gift flies from its paws to whoever brought it, 0.55 s, and is gone. On the next trip it hangs there | No list, no text, a small surprise later | guess | somebody may think it is lost |
| In the quiet stretch the rain is about half, the light outside a little darker, up to three windows are foggy | The lights of the town are seen better. Wiping is something to do with the hands | guess | foggy windows may look like a task |
| A kid leans on whoever sits next to it, always, not only in the quiet stretch | It would be odd if it only did it at certain times | guess | |
| At the door: turn round, wave 1.3 s, 0.9 s more with a gift, then in. 0.9 s after the bus leaves one dark window of the house goes on | It says "I am in my room" without a word | guess | the driver looks at the road and rarely sees it. The others do. Homes without a fitting window at the front have none |

**Dropped:** a new "happy" sign over the bus (the owner wants no signs); a tune from a synthesiser (Roblox has no tone of its own that sounds like a throat); kids humming at the stop (they need their mouths for saying goodbye).
## 2026-12-25: the small stories, and the lever on trip 20

Nobody has seen any of this in Studio yet: it was built without one. "Tested" means by a spec or by simulated crews.

| What | Why | How sure | Against it |
|---|---|---|---|
| A step counts only when it was told to the end or answered. Whatever interrupts it (danger, repair, storm, boss, the bus leaves) ends it, and it comes again | "Nothing is ever lost" (`story.md`) | tested | somebody who always ignores Nikita at the door meets him with the same words again |
| One trip in five has no step, and trip 20 and the trip on which the boss asks have only their own decision | A story on every trip becomes a duty | the share is a guess; tested that 25 trips are enough for all steps, for 120 seeds and in real simulated trips with one and with two | |
| The boss asks about Nikita only after three visits, at the latest on trip 20 | Before, he asked on trip 10 about somebody nobody had met | tested | who starts at trip 6 decides later than before |
| A crew is as far in a story as the one of them who is furthest, and what is told is saved for all of them at once | It belongs to the crew, and a lost run takes nothing away | tested | a new friend can come in at step 4 |
| The decision about Nikita is loaded from the save. Until now it was saved but never read, so he was forgotten with every new server | Fault found while building | tested | |
| Who has already decided about Nikita with another crew keeps that | Your own choice should not change because you rode along once | guess | |
| The people of the stories are no passengers. They stand in the free floor in front or beside the last row, like the boss | No seat, no card and no rider number, so a story can never tell who is a fake, and the simulated crews drive exactly as before | tested | kids who stand while others sit |
| On a trip with Ira and Tessa every passenger of that name is another kid of the same kind | Two Iras would look like a fake. The alternative, no story on such trips, would have left about one trip in five | tested | |
| Nikita is let on or caught with the same two buttons as every card, at the door. Caught, he walks into the box himself; he does not count there | Choices are things you do. A caught Nikita that pays coins would make catching the right answer | guess | the number on the box does not go up |
| Ira and Tessa tell their steps on the short calm road to the next street, not on a long one | From trip 6 on every long road has something on it | measured with 150 plans a trip | about 12 s for all of it |
| At Lantern House a step may come although the road before it had a danger or a repair | It is over when the bus stands. Else step 4 would hardly ever come after trip 3 | tested | |
| The driver may give Ira the battery from the wheel | Alone the bus would have to stop for it | guess | |
| While a line of a story is on the screen, "I'm on" lines of whoever gets on are left out for 2.6 s, for real kids and fakes alike | Only one bubble fits, and the last one wins | guess | |
| Mrs. Park is the figure that stands at the school gate anyway: she comes to the door and goes back | Two of her would be a riddle | guess | |
| Her measuring tape, buttons and knitting make room for the finished scarf and the umbrella | They were for the scarf | guess | |
| Photographs hang on the cork board at Lou's, with the captions of `copy.md` | It is the only place in the game made for them | guess | small, and only there |
| Trip 20: everybody holds the same lever for 3 s. Not waited for: who has done nothing for 25 s. After 45 s the lever with more paws counts, with none they fly home | One who is away must not hold up three others | tested | two against two ends as flying home |
| Both ends pay the same coins, the same lead and the same courage | "Both are good, neither pays more" | tested | |
| Simulated friends pull along with whoever has a paw on a lever, else they send them home | They must not decide for a person | tested | |
| Fakes who stayed ride on every second trip, in their own green shape, holding their real card, never dressed up as a kid | A fake that hunts you is always somebody else or on the run. Whoever stands still and shows a card is a friend | guess | on trips with the cake or with stairs there is no room, so they stay away |

Dropped: story kids as real passengers (it changed who gets a seat, and the names gave a fake away); a story step on the last road home (a third of it is the lever); a carried battery (one more thing in the paw for two seconds).
Not built: Nikita and his blanket in front of the mirror (`st1_17`), his salute at every stop as a line (`st1_18`), him among the fakes at trip 20, the photographs that go by before trip 21, and that he comes back with the boss only two visits later instead of on the next one. Rory has his place in `Stories.LIST` and in the save, without steps.
