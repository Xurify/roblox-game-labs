# Signs: what was decided and why

Contract part 7, folder `src/client/Ui`. The entry is `Signs.luau`; what each file does stands in its first lines.

## The rule everything follows
Nothing is an interface box. Every sign is a thing of this bus: the destination roll, enamel plates on strings, felt labels, tin strips, brass tags, a clipboard, photographs, crayon paper, masking tape. A thing comes with weight, swings once and goes away when nobody needs it.

## Decisions
| What | Why |
|---|---|
| The title is the destination roll of the bus and hangs in the real bus | The first thing you see is already the game. No black screen, no menu page |
| New trip: the same roll comes down small for 3.6 s with the number | One object with one meaning: the number of the trip |
| What you can do hangs on a string from the thing itself, key in front of the word | The eye is already there. The second action hangs beside it, smaller and in another colour |
| Red enamel stops somebody, green is a yes, blue is everything else | Three meanings, no legend |
| Next step (blue felt, top right) goes after it was done twice | It teaches and then gets out of the way. `Guide.pick` is pure and tested |
| At most three alarms (red felt), each with a ring that runs out | More than three is noise |
| A wish shows its clock only in its last 60 % | A clock on every head from the start made the bus restless |
| The photograph on card, report and radio is the real figure (`Portrait`) | What stands at the door and what is printed on the card can be compared. A real kid moves in its picture, a fake one does not |
| Until the figure has been made a painted face stands there | No empty frames |
| Marge looks out of the radio | You know who speaks before you read |
| The shift report stands at the left and never takes the mouse | The next trip is prepared while it counts. It goes by itself |
| The drawing slides out from behind the board | The owner's favourite picture (`docs/pictures/new/shift-report.png`) was the measure |
| No uploaded pictures: everything is painted at the start by four actors | Nothing to publish, sharp at every size. What is only there for rare moments is painted when it is needed (`Goods.lazy`) |
| Pause: P, the middle button of the gamepad, or the cog on a phone | Escape belongs to Roblox |

## Sounds these signs ask for
`signs_` + roll, drive, photo, stamp, count, pen, drawing, away, page, board, tick, coat, pick, press, badge, guide, urgent, coin, card, card_away, wish, helped, gave_up, doubt, paw, bubble, radio, tape, tear, storm, lamp, dot, rescue, tag

## Not there, or weak
- `about` (a long explanation for a thing) is not built: the signs on the things say enough so far.
- `horn` has no sign.
- The masking-tape notes exist (`signs:note(cf, id)`), nobody has given them their places yet.
- The log book opens with `signs:book()`; in the bus nothing calls it yet.
- "Leave bus" ends the visit with `Kick`, because Roblox has no other way out. `kit.leave` replaces it.
