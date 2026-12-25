# Decisions: the story of Nika's family

"Measured by us" means simulated crews or a picture drawn outside Studio on 2026-12-25. "Guess" means nobody has played it yet. The story itself was decided by the owner: `kyuti-story.md`.

| What | Why | How sure | Against it |
|---|---|---|---|
| The story renames today's passengers and houses; it adds nobody | Fakes, stops, times and the number of kids stay the same, so a trip is as hard as before | tested; measured by us: old and new crews need the same time within noise, alone from trip 11 about 0.3 min more | Lana wants other things than the fish kid she replaces |
| Kids of a road step may sleep over at a friend's house | Else most trips have no room for a step, and the story would take far too long | measured by us | the player may ask why Nika gets off somewhere else |
| The dock is on the way of about two of three early trips, always on trip 1 | Everybody meets the family on the first evening, and the evenings still differ | guess | |
| The place beside Nika stays free until she has been heard | You have to be able to sit down next to her | guess | one seat less on that road |
| What she leans to is only shown by how she holds the walkie-talkie | No menu, no meter | measured by us (picture); that players notice is a guess | |
| When the crew has said the same thing four times more often, the driver does not change her mind | She decides, not the driver | guess | a driver may feel ignored; she says it once |
| At the fork the farm is the left turn, held about a third of a second after she has spoken | The same hand as every other turn | guess | |
| The storm song never comes on the evening after the fork | It needs a night in between | guess | |
| On every fifth trip nobody has anything to tell | A story on every trip is a duty | guess | |
| Lone bots leave the wheel for a story only in the story simulations | Else the length of simulated solo trips would say nothing | measured by us | |
| The ship has a round glass, a pilot with a bus cap, no big black eyes | Kind and plain to see, as the owner decided | measured by us (pictures) | |
| Greta asks for a sketch, not a photograph | Photographs belong to Liz in Animal Hospital | from `kyuti-story.md` | |
| From trip 21 a step may wait for the lever on its road and play after it | Nearly every quiet road has a lever there | measured by us | |

## 2026-12-25: the two pictures on the wall

| What | Why | How strong |
|---|---|---|
| The pictures of Lana and Greta are drawn by `Cosy/Draw` like all other drawings of the kids, on the same paper, with two pins. The same sheet lies on the lap and hangs on the wall | They were carved blocks on grey. "Every drawing shows who drew it" | **Owner** (`look.md`), we for the scene |
| Lana draws with the hand of the Kyutis from `test/bus-all-together`: chalk on sea blue. `look.md` describes another one, soft grey and coral charcoal | One hand for one family. It came with the merge, and the pale house color shows on dark paper only | we. If the charcoal is wanted: `HANDS.fam_16` in `Cosy/Draw`, one place |
| The empty chair stays in the family picture | It is the point of the scene | story |

[Before and after](pictures/faults/wall.jpg)

## 2026-12-25: the story clean-up

Decided by the owner in [`decisions-storm.md`](decisions-storm.md): Benno takes the place of the alien with the worst disguise, the fish kid's story goes, one thread at a time, the storm is a bear and brings nobody.

| What | Why | How strong | Against it |
|---|---|---|---|
| Benno is a calf under every disguise, with his own patch and plaster (`Folk/Grown/Trainee`). He was a green jelly before | "The alien with the worst disguise becomes Benno" | **Owner**; the look: measured by us ([picture](pictures/badges/benno-disguises.jpg)) | the other fakes are still green under theirs, so he is the odd one out |
| Nobody says his name before trip 20. The report calls him "Trainee" | nothing explains the story to the player | **Owner** | some will only see it on a second run |
| He is never on the bus with Elfi or Josie, nor on a trip to the farm | they would know him. And whoever notices has found something out | Guess | on some trips the helper is missing |
| On trip 20 he is with the others, then he is brought home, then he helps again, but never while he sits on a seat | there is only one of him | tested | |
| The boss asks on trip 10, or on 15 when nobody has met him. It was trip 40 at the latest | after trip 20 there is nothing left to ask | tested | with one visit before it instead of three |
| Lana's five steps begin on trips 2, 3, 5, 7 and 8; Elfi's talks on 10, 11, 12, the fork on 13. Elfi says nothing about the walkie-talkie before trip 10 | one thread at a time, both in time | **Owner** for the order, simulated careers for the numbers | half of the crews hear Lana's last step before 10, the others after Elfi's |
| When Elfi's next step has no room on a trip, up to five other trips of the same number are drawn (`Run.DRAWS`) | without it half of the crews heard the end after trip 20, when Benno is at home already | measured by us: 100 of 100 careers by trip 19 | the roads of these trips are picked a little: kids who get off together after school |
| After trip 20: what was missed, then Greta, then the small stories. Every other trip belongs to the next in line | a crew that cannot do one step would wait for ever: found with a simulated crew of one | tested | |
| Greta's three requests come after trip 20 | she would be a third thread before it. Her class photo now shows kids the crew has met | Guess | she no longer prepares trip 20 |
| Old saves keep what was decided about "Nikita" | nobody loses anything | tested | |

**Where the old version was told, and what stands there now**

| Place | Before | Now |
|---|---|---|
| `Words`, `copy.md` | "Hi, I am Nikita ...", "From Nikita", 9 lines of the fish kid, his photo | no name, "Trainee"; the 9 lines, the photo and both names are gone. Rory is still a kid of the Varga family |
| `Folk/Grown/Alien` | the jelly in five disguises, with paper teeth and white paper eyes | `Folk/Grown/Trainee`: Benno, no teeth, buttons for eyes |
| `Sim/Stories`, `Small`, `Boss`, `Tune`, `Profile`, `Run`, `Ride`, sounds, Tester | `nikita`, an empty place for `rory` | `trainee`, no place |
| Photo at Lou's | green head | Benno's fur and ears |
| `story.md`, `people.md`, `design.md`, `worlds.md`, `kyuti-story.md`, `what-connects.md`, `decisions-endless.md`, `try-everything.md`, `README.md` | the aliens' own broken bus, Nikita, the fish kid | the second bus, Benno, three small stories |
| `manual/` | "whose own school bus broke down in the storm", Nikita with his picture | that half sentence is gone; "The trainee" with a new picture |
| Radio, notebook, posters | searched: nothing about fakes from the storm | unchanged |

## 2026-12-25: the false boss

`Sim/Caller`, `client/Stories/Caller`, `tests/caller.spec.luau`, [picture](pictures/badges/false-boss.jpg). Lines and signs: [`people.md`](people.md).

| What | Why | How strong | Against it |
|---|---|---|---|
| He stands at the school beside the line, he does not call | you can look at him: tape, rubber boots or a green curl. A voice alone shows nothing | the brief left both open; Guess | at the school there is a lot to do already |
| On another trip of the same run it is really him | otherwise "Not the boss" would always be right | tested | two visits instead of one |
| Saying yes to the false one costs a wet floor or a lamp; saying no brings 6 coins from the real one | "loses a little time", "a small thank-you" | **Owner**; the 6 is a Guess | |
| Saying no to the real one costs nothing but his dignity | nobody is punished for looking closely | Guess | |
| Never on a big trip, nor on 14, 16, 18, 19 and 22 | those bring something new of their own | tested | |

## 2026-12-25: is it harder now?

No. Careful crews of 1 to 4 players, 100 runs for each size and stage, same seeds. "Now" is the story, the false boss and the badges alone, without the other branches.

| Trips | Finished before | Finished now | Minutes a trip before | Now |
|---|---|---|---|---|
| 6 to 10 | 61.3 % | 62.0 % | 7.02 | 7.03 |
| 11 to 15 | 75.8 % | 74.8 % | 7.89 | 7.84 |
| 16 to 20 | 82.0 % | 81.5 % | 8.08 | 8.02 |
| all | 73.0 % | 72.8 % | 7.67 | 7.64 |

40 runs for each size said 76 % and 69 % for the same trips. That was luck: a difference below 10 points needs more than 40 runs.
Trips 1 to 5 have only those 40 runs: careful crews 82 to 88 % before and 82 to 90 % now, careless ones 12 to 20 % and 22 to 30 %. All four careless crews moved up; nobody has measured whether that is luck, too.
