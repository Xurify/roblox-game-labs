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
| The very first dream is kinder: it is slower and hears less (0.65), and a sheep stands straight ahead | The first round should end with something in your room | Measured: even one who only runs about brings something home in 80 % or more |
| A second one of a kind makes the first bigger | Shows "twice" without points or money | Guess |
| Caught early shows "0:12 too early" | The true distance, never faked, see [LOOPS.md](../../../docs/design/LOOPS.md) | House rule |
| The best mark stops at 3:00 | First version. After that the collection is the goal | Known gap |
| Hills are one function (`Sim/Land.height`) for picture, feet and server | Everybody stands on the same moving wave without sending any of it | Works in the hidden test window |

## The bus game has the same idea as a one-minute stop
We took nothing from its code. Ours differs: you set the time yourself, the dream gets deeper, and what you bring stays in your room.
