# Decisions

"Guess" = nobody checked. "Measured" = by us, with simulated players or in the hidden test window.

| What | Why | How sure |
|---|---|---|
| Title "Set the Alarm" instead of "Five More Minutes" | [Five More Minutes](https://www.gamezebo.com/news/five-more-minutes-demo/) is an announced card game for Steam, Switch and PlayStation (page opened 2026-12-23). A web search found no game called "Set the Alarm". It is also the first thing you do | Checked once by search, not on Roblox itself |
| You see your own figure from behind, not through its eyes | The landscape is the picture of this game, and you should always see what you carry | Guess |
| Things are carried over the head | First test: held in front, your own back hid them | Seen in our pictures |
| A clock, not a menu. The camera stands in front of it and you turn the hand itself | The bet is the game; the clock is also the "again" button | Guess |
| At home you do not walk about | A round starts two seconds after the last one. Walking to the clock would cost that | Guess. Against it: a sleepover with friends may want walking |
| Steps of 15 s | Every step is a next mark that feels near | Guess |
| New things only every 30 s, old ones go under | Gives a look around, a choice and a scare twice a minute | Guess |
| Half way through a layer something better comes up far away and goes under again | First play in the test window: 23 to 26 s in which nothing happened once you held something. Now there is a "go or stay safe" every 15 s | Measured before and after, see the log in REPORT.md |
| It goes to the place where it last heard you, never knows where you are | Then you can lead it away, and hiding makes sense | Guess |
| Standing still in the open does not save you: within 12 studs it finds you, and it wanders near people | Otherwise the best plan is to stand still with a sock. Simulated: one who only stands comes home in 0 % of 90 s dreams | Measured |
| A fold lasts 10 s and then lies flat | Otherwise you could lie under one for three minutes | Guess, effect measured |
| When a layer comes up, they stand still for 1.8 s and hidden people are safe for 3.3 s | Simulated players were caught at the very moment their fold vanished; that is unfair | Measured |
| When one finds nobody at a fold it walks away | Before, it stood around until the fold was flat: hiding did not work | Measured |
| She walks 9.6 studs a second and only 0.38 faster each layer, not 9 and 0.6 | Starting at 9, no step put both long alarms in range: 0.6 gave 84 % at 1:30 and 32 % at 3:00, 0.58 gave 88 and 37, 0.5 gave 52 at 3:00. Now 80 and 46 | Measured, 100 to 300 dreams each |
| Pillows and figures between the camera and you get thin; the camera itself never jumps in | Third play: at the worst moment the whole screen was her blue back, and beside a pillow the camera sat on your neck | Seen in our pictures |
| Folds are open in front and warm inside | They looked like boulders; a wrong lid in the mesh had shut them | Seen in our pictures |
| On the way up you look down | Looking up there was two seconds of black sky. Looking down the whole land shrinks to a blanket under you | Seen in our pictures |
| A click of the mouse takes, only E lets go | With one button for both, a second click would drop what you just took | Guess |
| The button does only what it said when you pressed it | On a slow line the thing may be gone by then, and you would drop your own instead | Tested |
| Under a fold you creep in all the way by yourself and hold your thing against you | Fifth play: hidden, you stood half beside the blanket with a teapot sticking out | Seen in our pictures |
| After empty hands everything goes quicker (up 2.8 s, down 4.2 s), and E on the way up already counts | From her arms to walking again took 11.5 s, now 9.8 s | Measured in the test window |
| A friend on the way down keeps the dream open | In the test with two players the dream ended under somebody who had just lain down again | Tested |
| The very first dream is kinder: it is slower and hears less (0.6), and a sheep stands straight ahead | The first round should end with something in your room | Measured: even one who only runs about brings something home in 80 % or more |
| A second one of a kind makes the first bigger | Shows "twice" without points or money | Guess |
| Caught early shows "0:12 too early" | The true distance, never faked, see [LOOPS.md](../../../docs/design/LOOPS.md) | House rule |
| The best mark stops at 3:00 | First version. After that the collection is the goal | Known gap |
| Hills are one function (`Sim/Land.height`) for picture, feet and server | Everybody stands on the same moving wave without sending any of it | Works in the hidden test window |
| Letters: Josefin Sans on labels and small text, our own embroidered letters for big words | Twelve of Roblox's fonts on the same label, see pictures/fonts.jpg. Fredoka and Nunito look like any other game; Fondamento, Kalam and Amatic get thin; Grenze Gotisch is hard to read. Josefin has the round o and pointed A of an old name tape and stays clear at 22 px | Seen in our pictures |
| The label with the name is sewn on the front of the blanket on your bed | At the top it hid the outlines on the wall, and those are the next goal | Seen in our pictures |
| Under a fold you look out with your own eyes | Before, you watched the fold from behind. Now there is wool around you, a slit, and one of them walks past it | Seen in our pictures; a guess that it is more fun |
| One layer deeper: the seam under your feet opens and both halves roll away to the sides | A roll from the horizon would run you over and hide the way. This way your feet are free at once | Seen in our pictures |
| Any key hurries the way down and up (0.9 s for the rest), but not the keys you walk with | [look.md](look.md) wants it. Whoever still runs when the bell rings should not miss the best moment by accident | Guess |

## The world (second look, after `look.md`)
| What | Why | How sure |
|---|---|---|
| The land is a quilt cut from 8 stuffs (linen, corduroy, knitting, velvet, calico; below that wadding, the back of knitting, sacking), painted in code, one picture for all | "Everything is bedding, and you can see how it was sewn" (`look.md`) | Seen in our pictures |
| Far cloth wears a smaller copy of the same picture | Pictures made in code have no smaller copies of their own, wool far away flickered. A picture that is baked first was refused by the engine | Measured in the test window |
| A piece of the quilt changes its picture as a whole | Otherwise you see a line across the cloth where sharp becomes soft | Seen in our pictures |
| Each layer has its own cloth, and it rolls out under the big wave | "Never just the same land in another colour" (`look.md`) | Seen in our pictures |
| The sky is the canopy of a bed: hanging cloth with sewn stars and dashed threads | Same place | Seen in our pictures |
| Cool light from the side of the lamp; only what you can take is warm | Same place. From straight above the cloth had no shape | Seen in our pictures |
| She stands 3.6 studs behind the point the rules move | Her hands are where the danger is, so the hands are on that point. The rules did not change | Checked against the catching distance in `Config` |
| 21 studs tall instead of 15, blanket held out in front | "As tall as a house, its hands are what frightens you" | Seen in our pictures, nobody has said whether it frightens |
| Everybody wears a night shirt, a cap and red slippers. Shirt and trousers of the avatar are not shown | Dark avatars were a black hole in the middle of every picture | Guess. Against it: players like to see their own clothes |
| The shirt ends above the knee, the slippers are closed | Longer it hid the feet and you seemed to glide; from behind an open slipper is a bare heel | Seen in our pictures |
| The last sheets rise a little at the horizon | The engine draws a dark line there under every painted sky | Seen in our pictures |
| One of her steps can be heard | You hear where she is before you see her | Guess, nobody has listened |

## One game out of two halves
| What | Why | How sure |
|---|---|---|
| The blanket with the title is sewn from the cloths of the land: corduroy, tufted velvet, knitting, linen with stars | You see at home what you will fall onto. The first one was red gingham and matched nothing below | Seen in our pictures |
| Numbers stand at the rim of the clock, the hand turns inside them | The knob of the hand covered the very number you had chosen | Seen in our pictures |
| All outlines hang between the clock and the curtain, deeper things further right | Six of fifteen were behind the clock, the curtain or the window | Seen in our pictures |
| The title is lit by the lamp alone; at the clock a soft light comes from where you look | Dark round the title, and later a face and a thing in your hands you can see | Seen in our pictures |
| Under a fold your eyes turn to whoever is coming, until you look about yourself | Most folds look at a pillow; then hiding showed nothing | Guess that it helps |
| While the alarm rings the canopy swings and the colours go, but black cloth gets lighter, not darker | "The whole sky swings with it" (`look.md`). Without that the velvet layer was a black hole | Seen in our pictures |
| A zip lies in layers 3 and 4, half open, with another night under it. A sock hangs over the headboard. The hole you sank through is in the canopy and gets smaller with every layer | `look.md`. The zip is only to look at: a real canyon would change the hills and with them every measured number | Seen in our pictures |
| Your own room is not visible a second time, forty times as big, while you sit in the small one | You saw a giant lamp through the window when a friend was still asleep | By reading the code |

## The bus game has the same idea as a one-minute stop
We took nothing from its code. Ours differs: you set the time yourself, the dream gets deeper, and what you bring stays in your room.
