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

## 2026-12-25: house numbers instead of symbols, and Check card
The owner did not understand the small symbols on the caps. Number, colour and `Check card` were agreed with the owner step by step and tried in a playable mock-up. What stands under "we" was decided while building, nobody was there to ask.

| What | Why | Based on | Against it |
|---|---|---|---|
| Every home has one number (1 or 2 digits, none twice, not in the order of the trip) and one colour. The whole cap has the colour, ribbon and ball stay light. Door, mailbox, card, school bag and route strip show number and colour | A number needs no legend. The symbols had to be learned | **Owner** | |
| The sixteen colours were searched by a program: two houses that can meet in one trip are at least 0.09 apart in OKLab, also for eyes without one kind of cone (Machado 2009, full strength) | Colour is a quick sign for everybody, the number is always there as well | **Measured**, `tests/houses.spec.luau` | Some houses lost their old colour: the hares are wine red, not red. Whether they look soft and like a storybook is decided in Studio |
| Houses of the same kind of animal may be closer in colour (24 and 77, 8 and 50, 58 and 84, 35 and 12) | They are never in one trip | we, spec | |
| The number on the door is 1.7 studs high, on the mailbox 1. Lantern House got a mailbox and a door in its colour | To be read from the door of the bus. Seen in pictures made outside Studio | we | The mailbox is a third larger than before |
| The things around a house (carrots, apples, the star over the ducks' door) stay | They are scenery and no sign for a home any more | we | the star was the old symbol of that house |
| The card shows photo, name, one line (the family) and the number. Stop, trip stamp and symbol are gone | Photo, name, number is what you compare. The one line stays because the nonsense of a fake card needs a place in which an honest card has something, too | **Owner**, the line: we | |
| Every fake in a seat has a mistake on its card: photo, colour or number, by the seed. One trip never has only one kind. Honest cards never have a mistake | So a right card always means a real kid, and a look is never for nothing | **Owner** for the kinds, we for "every" | Whoever checks everybody finds everybody. It costs time instead of luck. **From trip 12 on no longer true, see the next line** |
| From trip 12 on some fakes (4 in 10, at most one gets on with it, never twice in a row for the same one) have a card that is right | After eleven trips the look at the card is a habit. Then what a kid does counts again: pranks, the look at the driver, a blanket that hovers, humming late, a wrong house in a drawing. Every one of them still shows at least one of these | **Owner** | Whoever trusts the card alone lets one through. The first eleven trips teach the card, so it comes as a surprise once |
| The fake with the stolen card keeps it, with the waving photo and the nonsense. The house on it is by the seed the one of its cap, another one, or none | Its card leads to the kid under the tree, so the photo has to be that kid | we | |
| "No house has this number": a number that is nowhere in town, on the colour of the cap | If the colour were wrong as well it would be two mistakes | we | |
| A fake that changes into a copy later has a new card with another mistake | Of two alike, a look at both cards says which one | we | |
| `Check card` is the first key on a kid that wants nothing, `Lead` the second. A wish comes first, then `Check card` is the second | Looking is what you do most | **Owner** | `Lead` moved from the first key to the second |
| Grab works only 0.7 s after the card came up | The same key begins to look and grabs. Pressing twice must not hurt a real kid | we, spec | |
| A look is not possible while the kid sleeps, floats, is frozen, stands at its door or wears the costume | It has no paw free, or is not in its seat | we | |
| Right where mischief has just happened (that seat and the one beside it) everybody can be grabbed at once for 4 s, honest or not | "Making mischief" is to be grabbed directly, and offering it only on the fake would tell who it was | **Owner** for the rule, we for the way | Between two neighbours it is a guess |
| The clients get the card of a kid from the storm only when somebody looks at it | It used to be in the plan of the trip, where a changed client could read it | we, spec | the cards at the doors are still in the plan, they are held up for all to see |
| The photo and the painted faces wear the cap of the house where the kid stays today | A friend for the night had the cap of its own family on the photo: an honest kid with a mistake | we, found while building | |
| Bots look before they grab instead of trying a blanket. A careful one also looks now and then without a reason | They have to, a grab needs a look now | **Measured**: 20 runs each, before and after | |

Where a symbol stood for a home, all found with `rg`: the caps (`Folk/Dress`), school bags (`Folk/Dress`, twist "bags"), doors and hanging signs (`Places/Kit/Marks`), bus card near and far (`Ui/Card`), route strip (`Ui/Route`), the enamel button `Set.mark`, its pictures (`Ui/Marks`, `Ui/Stock`), the picture of the twist on the workshop door (`Places/Workshop/Board`), the plain stand-ins (`Plain/Signs`, `Plain/Folk`), one radio line (`rad_tw_06`), two texts of the manual. The ticket, the review and the "kids" gauge had only the ribbon on a painted cap: the whole cap has the colour now. Seats, price tags, tutorial, guide, jobs, settings and log book had none.
`Town.HOMES[...].mark` is still there, but only as the name of the way a house is built. Nobody sees it.

Pictures made outside Studio: [houses from the bus door](pictures/numbers/houses.jpg), [caps and bags](pictures/numbers/caps.jpg).
Not seen in Studio yet: the pose of the kid with its card, the card on the screen, the strip, light and cloth.

## 2026-12-25: colours of the houses, now that all of them ride

With cats, mice, owls and frogs (and the Kyutis and the Buckleys after them) every pair of houses can meet on one trip. Sixteen pairs were closer than the 0.09 that `tests/houses.spec.luau` asks for the worst kind of eye, for example fam_01 and fam_05 with 0.076. **What:** fifteen colours moved a little (most by less than 0.035 in OKLab, about two shades), found by a program that keeps every pair of two different kinds of animals at 0.092 or more, the ink readable, and everything else as near as possible to where it was. Orange of Lantern House, the pale blue of the Kyutis and the dark red of the Buckleys did not move. **Why, strong:** measured by the spec. **Against it:** two caps are violet and two are pink-violet now; in pictures they are still told apart by lightness.

## 2026-12-25: colors one can tell apart, and mailboxes

**What:** fourteen of the eighteen house colors are new. The orange of Lantern House, the pale blue of the Kyutis (31, `C4F4FA`) and the dark red of the Buckleys did not move, and the orange of 12 hardly. **Why, measured:** the closest pairs were 35/84, 41/84, 58/63 and 41/90 with 0.094 to 0.109 in OKLab by day and only 0.074 to 0.092 under the warm lamps. `scripts/colours.py` looked for a set in which every pair is far apart by day, under the lamps and for people without one kind of cone, with every color as near as possible to the old one; the best of seven runs was taken. Now: 0.135 by day, 0.119 under the lamps, 0.089 for the weakest eye (it was 0.083). `tests/houses.spec.luau` holds it. [Before and after](pictures/faults/colours.png). **Against it:** 90 is sky blue and no longer lilac, 63 is a quiet grey green, 17 a dark petrol. The first crayon of every family (`HANDS` in `Cosy/Draw`) went along, `tests/cosy.spec.luau` asks for that. Whether they are as soft as the old ones is decided in Studio.

**Mailboxes, real and not on the list:** the four fish families live behind borrowed walls, and their mailbox showed the number of the house the walls come from: 84 at 46, 35 at 72, 50 at 29. Now their own ([picture](pictures/faults/doors.jpg)), and the mailbox at the dock is pale blue like the caps, not purple.

**The painted cap** has the shape of the real one: wide and soft, cream ribbon, a ball, no peak. No symbol was left anywhere.
