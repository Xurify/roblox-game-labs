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
| A learned step comes back when it has waited for 25 s | Who comes back after a week has forgotten it, and nobody may stand there without an idea |
| At most three alarms (red felt), each with a ring that runs out | More than three is noise |
| A wish shows its clock only in its last 60 % | A clock on every head from the start made the bus restless |
| The photograph on card, report and radio is the real figure (`Portrait`) | What stands at the door and what is printed on the card can be compared. A real kid moves in its picture, a fake one does not |
| Until the figure has been made a painted face stands there | No empty frames |
| Marge looks out of the radio | You know who speaks before you read |
| The shift report stands at the left and never takes the mouse | The next trip is prepared while it counts. It goes by itself |
| The drawing slides out from behind the board | The owner's favourite picture (`docs/pictures/new/shift-report.png`) was the measure |
| No uploaded pictures: everything is painted at the start by four actors | Nothing to publish, sharp at every size. What is only there for rare moments is painted when it is needed (`Goods.lazy`) |
| Pause: P, the middle button of the gamepad, or the cog on a phone | Escape belongs to Roblox |
| Patches and paws are drawn on the screen while you are in the bus, not as billboards | Seen in the pictures: glass wipes out every see-through thing before it, so a wish before a window had a hole. `AlwaysOnTop` did not show up at all in the pictures of the lab |
| The photographs in the world hang in PlayerGui and are only stuck to their card | A ViewportFrame stays empty in a SurfaceGui that lies in the world (seen: empty cards) |
| Signs for somebody with a face hang to the left of it | They lay over the eyes of the kid |
| Whoever looks at a card from near sees it large | One can compare without a key and without a word |
| The kids' drawings hang on the cupboards at the front, masking tape on box, lever and cocoa | A ray looks for the wall. The back wall was no good: flat to the ray, round to the eye |
| The buttons for thumbs keep the places Hands gives them and get enamel, picture and spring | Hands stays the owner of what they do |
| Who you are: five photographs of the real crew figures, the stripe on them changes at once | `Portrait` takes `Crew/Figure` when that part is there. Tried with the crew branch joined for a moment: it works. Without it the painted faces stay |

## Sounds
Every sign asks for `signs_...`; `Noise.luau` says which recording of the sound part that is. A sound of its own needs only one line there.

## Marks, honestly (against a finished game)
Title 9, card 9, act signs 8, wishes 8, radio 9, shift report 9, run over 8, pause and settings 8, stage cards 8, coat 9 with the crew figures (7 with the painted faces), route strip 8, price tags 8, log book 8.

## Not there, or weak
- `about` (name, state and use of a thing) is not built. The sign on the thing says what it does; two more lines on everything would be a lot of text.
- `horn(seconds)` has no sign.
- Only a fallen tree has a next step in words. Mud, tyre, geese, hole, steam, door and headlamps have no `job_` line in copy.md.
- Settings are forgotten when you leave: nobody saves them.
- "Lost connection" exists, but Roblox shows its own window first.
- Frog, owl, cat and mouse have their painted faces since 25 December 2026 (`Faces.draw`). The frog's cap is half as big, so that it fits between the eyes (fourth number in `Faces.CAP`).
- "Leave bus" ends the visit with `Kick`, because Roblox has no other way out. `kit.leave` replaces it.

## Played
01:26 to 01:32, this branch joined for one run with rules, crew, folk, trouble and water: `play.sh` trip 1, 377 s, one trip finished, exit code 0, no error of ours. Before that five trips on this branch alone. None counted as finished: time ran out in the workshop once, then the simulated driver got stuck in the door frame three times, then it ran out of courage at the last stop. The first had an error in Bus, the fourth the one of the help below, the fifth none.
Found only by playing: the help fell over at every fallen tree and froze all signs until the trouble was gone (now tested with twelve simulated trips); the last word of every radio line lay under the radio; a sign that moves with you started small again at every step.
