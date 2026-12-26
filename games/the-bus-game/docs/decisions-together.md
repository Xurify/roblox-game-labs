# Decisions: everything on one branch

What had to be decided when all branches of the bus came together on `test/bus-all-together` (2026-12-25). Labels as in [`docs/DECISIONS.md`](../../../docs/DECISIONS.md).

## Which trip brings what
Rule of the owner: at most one new thing a trip, trips 1 and 2 calm, and the five sightings of the story and trip 20 stay where they are. The branches together had three new things on trips 3, 8, 11 and 12. The danger, the visitor and the road of a trip come from [`wear.md`](wear.md) and [`story.md`](story.md); they were there before and stay. "New" is what the branches added. `tests/news.spec.luau` holds this table and `Tune` together.

| Trip | Danger, visitor, road (as before) | New from the branches | was on trip |
|---|---|---|---|
| 1 | first fake, fallen tree | nothing | |
| 2 | the Hitchhiker, flat tire | **drawing** | 2 |
| 3 | kid in the costume, the bridge is gone, damp blankets | *story: first thing in the sky* | |
| 4 | the Tapper, gas station, copies | **the switches: seat heating and window motor** | 2 and 4 |
| 5 | fire in the cocoa machine, the boss, big storm | **dirt stays, and so do forgotten things** | 3 |
| 6 | the boat, leaks | *story* | |
| 7 | the engine boils | **bolder fakes, smaller signs on them** | 3 and 6 |
| 8 | the door jams | **the kids' own things and the shelves** | 7, 8 and 14 |
| 9 | headlamps out | *story* | |
| 10 | Nikita, big storm | **two problems that want opposite things** | 7 |
| 11 | the first dive, fish kids | **cold or sick** | 6 |
| 12 | | **fakes without any sign, some with a right card, some that draw** | 11 |
| 13 | **the day in the sun** (`decisions-later.md`), once in a run | *story*: from here on a fish or shark may be a fake, the end of a protection, nothing to learn. Seen from 14 on, which is also the first trip that is deep all the way | 13 |
| 14 | | **things roll down the aisle and fall from the shelves** | 10 and 12 |
| 15 | big storm | **the red button and the bored kid who walks to it** | 8 and 11 |
| 16 | the blimp | **a kid stiff with cold** | 3 |
| 17 | | *story* | |
| 18 | | **the fuse, and a fake at the switches who blows it** | 5 and 12 |
| 19 | | **the wheel lock** | 9 |
| 20 | the second bus | *story* | |
| 17 | the copycat (`decisions-later.md`), then on 29, 34 and so on | | |
| 21 | wet prints | **headlights** | |
| 22 | twists, from 21 on | **a fake says that something is his** | 17 |
| 24 | | **wipers** | |
| 27 | | **the door lock, and who runs after the bus** | |
| 28 | | **the radio** | |

| Decision | Why | How strong | What speaks against it |
|---|---|---|---|
| Things that belong together count as one: heating and window motor are both switches, the bored kid walks to the red button, a fake at the switches blows the fuse | There are twenty new things for thirteen free trips. Each pair is one story for whoever plays | we | trip 8 has the most to understand: big things, a teddy on a lap, the shelf |
| Drawing is the new thing of trip 2, the heating moves to 4 | Drawing has no clock and no loss, so trip 2 stays calm | **Owner** for "calm", we for which one | |
| Problems moved later, not away: frozen kids to 16, cold or sick to 11, the fuse to 18, the lock to 19 | High up in the cold fits a kid that is stiff with cold. Endless trips need something new after trip 10 | Guess | Many players never get that far. If one of these should be seen early, swap it with the shelves or the dirt |
| The Tester panel starts any of them on any trip | the owner has to see them without playing 19 trips | we | |

## Fakes with a right card
The branch with the cards said "every fake has a mistake on its card", the branch with the bolder fakes "from trip 11 on only the behavior tells". Both hold now: up to trip 11 every card of a fake has a mistake. From trip 12 on 4 of 10 have none, never more than one gets on with it a trip, and never twice in a row for the same one. Each of them still plays pranks, looks at the driver, gets bolder, makes a blanket hover and draws a wrong house (**Owner**; the 4 of 10 is a Guess). Specs in `tests/check.spec.luau`.

## The storm on the first trips
| Decision | Why | How strong | What speaks against it |
|---|---|---|---|
| A crew that needs longer than 40 s for its first way out of the storm is still learning. On trips 1 to 5 the next ways out ask it for little more than the first, and it comes out with 60 seconds of lead instead of 20 | Careless simulated crews never finished trip 5: the second way out asked for 15, 33, 50 or 69 jobs, and they manage 14, 29, 45 or 58 in a minute. Making it easier for everybody lifted careful crews to 100 % before it helped a single careless one | measured, `scripts/fair` | Whoever notices could be slow on purpose the first time. It costs more than it brings: a slow way out is 20 s in the dark |
| Nobody is told | "The game goes easy on you" spoils it | we | |
| On trip 20 the crew comes out of the storm with 50 seconds of lead instead of 20 | The second bus takes its time. With a second storm that trip lasted up to 9:50 min | measured | |
| The storm is a little faster for one alone on trips 6 to 10 and a little slower on trips 11 to 15 | Both were outside of what was asked for: 65 % and 35 % finished | measured | |

## Things that clashed without a conflict
| Found | Solved | How strong |
|---|---|---|
| One of the plants a kid leaves behind hung inside the medicine box on the post behind row 4 | The plant moved to the other side of the bus, `BusPlan.KEEPS`; a spec keeps presents out of everything one uses | tested |
| Drawings used the house colors from before the cards came. The door said wine red, the drawing said coral | Every drawing has the color of the house, a spec compares them | tested, pictures |
| Cows and sharks had no hand of their own, no head on a drawing, no favorite present; six kinds hummed like the fox | All thirteen kinds have all of it. The voices are the four recordings there are | tested, pictures |
| Muddy paw prints had a light rim and stood out of the floor | One thin dull layer through which the runner shows | **Owner**, picture |
| `Tune.SIT` was set twice, 2 s and 0.6 s, and the second also counted as courage | 0.6 s to sit down, as it was played, and `SIT_COURAGE` for the courage | **Owner** |
| The radio said to carry sleepy kids to their doors | "walk them to their doors" | **Owner** |
| One player alone could have three problems with a clock at once: three fish bowls, or a fire while two kids want something | The third one waits: a wish is not made, a bowl sinks later, a danger comes up to 6 s later (`Tune.CLOCKS`). With friends nothing changes | **Owner**, tested; `scripts/clocks` measures it |

## Measured on this branch
| What | `main` | here | Limit in `contract.md` (a guess there) |
|---|---|---|---|
| The bus inside and outside | 222 parts, 256,000 triangles | 279 parts, 291,000, with every gift of the stories and four kinds of dirt in it | 180,000 |
| One kid | 28,000 to 30,000 | 22,000 (frog) to 50,000 (goldfish with its bowl) in 15 to 23 parts | 10,000 |
| The heaviest twelve kids that any of 1,800 plans puts on one bus | about 350,000 | 498,000, on average 368,000 | 120,000 |
| Bus, twelve kids, four of the crew | about 710,000 | about 900,000 | 1.2 million for the whole picture |

Both rows for the bus and the kids were above the guess on `main` already. Nothing was made plainer for it: visible quality is never traded, so whoever measures the frame time in Studio has to say whether it matters. The mirror draws the kids a second time.

Moments with nothing to do (`scripts/bored`, a careful pair, quiet stretch left out): everybody but the driver has something to do on 97 % of the road and more. For the driver the longest stretch without anything to steer round is 24 to 34 s, except on the road to the river of trip 3: 54 s, the same as on `main`, because the river has no holes to steer round.

## Balance
60 runs of each crew with `python3 lab/crews.py 60 games/the-bus-game <main>`, 2026-12-25. Close results were run again with other seeds and stayed within 13 points.

| Crew, trips | finished on `main` | joined, before tuning (20 runs) | **now** | lost to the storm now | minutes a trip, `main` → now | coins a trip now |
|---|---|---|---|---|---|---|
| careful x1, 1 to 5 | 100% | 85% | **77%** | 23% | 6.5 → 5.9 | 127 |
| careful x2, 1 to 5 | 100% | 85% | **88%** | 8% | 4.9 → 5.2 | 145 |
| careful x3, 1 to 5 | 100% | 95% | **87%** | 13% | 4.9 → 5.2 | 161 |
| careful x4, 1 to 5 | 100% | 100% | **87%** | 13% | 5.0 → 5.3 | 166 |
| careless x1, 1 to 5 | 100% | 0% | **23%** | 77% | 7.0 → 5.3 | 104 |
| careless x2, 1 to 5 | 65% | 0% | **20%** | 62% | 5.0 → 4.3 | 121 |
| careless x3, 1 to 5 | 100% | 0% | **13%** | 78% | 5.4 → 4.2 | 133 |
| careless x4, 1 to 5 | 98% | 0% | **20%** | 78% | 5.4 → 4.4 | 143 |
| careful x1, 6 to 10 | 60% | 45% | **42%** | 58% | 11.6 → 7.8 | 145 |
| careful x2, 6 to 10 | 100% | 50% | **58%** | 42% | 6.3 → 6.2 | 171 |
| careful x3, 6 to 10 | 100% | 70% | **50%** | 50% | 6.3 → 6.1 | 177 |
| careful x4, 6 to 10 | 100% | 70% | **42%** | 58% | 6.2 → 5.9 | 181 |
| random x2, 1 to 5 | 100% | 50% | **52%** | 48% | 4.9 → 4.7 | 131 |
| careful x2 + idle | 100% | 100% | **95%** | 5% | 5.0 → 5.2 | 160 |
| careful x2 + spoiler | 100% | 50% | **47%** | 53% | 5.1 → 4.9 | 154 |
| solo trip 3 | 100% | 100% | **100%** | 0% | 7.2 → 6.5 | 130 |
| solo trip 5 | 100% | 100% | **98%** | 2% | 7.5 → 7.1 | 149 |
| careful x1, 11 to 15 | 0% | 45% | **65%** | 35% | 14.1 → 9.6 | 174 |
| careful x2, 11 to 15 | 100% | 30% | **57%** | 42% | 6.9 → 6.7 | 178 |
| careful x3, 11 to 15 | 100% | 50% | **65%** | 35% | 6.9 → 6.9 | 186 |
| careful x4, 11 to 15 | 100% | 70% | **82%** | 18% | 6.9 → 7.1 | 198 |
| careful x1, 16 to 20 | 100% | 75% | **50%** | 45% | 10.7 → 9.3 | 181 |
| careful x2, 16 to 20 | 100% | 75% | **72%** | 28% | 6.9 → 6.9 | 198 |
| careful x3, 16 to 20 | 100% | 55% | **67%** | 33% | 6.8 → 6.8 | 201 |
| careful x4, 16 to 20 | 100% | 80% | **83%** | 15% | 6.8 → 7.0 | 212 |

Asked for: careful 75 to 90 % on trips 1 to 5, careless 10 to 25 %, careful 40 to 60 % on trips 6 to 10, at least 35 % later. On `main` a trip 11 to 15 took one player alone over 14 minutes, and none finished the stage.

## 2026-12-25: the yard of the depot is the lobby

Pictures of the real shapes: `docs/pictures/start/yard-*.jpg` (three.js, not Studio). Rules: `Sim/Depot`, `tests/depot.spec.luau`. Server: `server/Lobby`, `tests/lobby.spec.luau`. Places: `shared/DepotPlan`, `tests/yard.spec.luau`.

**Decided by the owner:** the depot in the evening is the lobby and a bus is the group. 1 / 4 over the door. The first one may shut it for friends. It leaves when everybody sits or the one at the wheel drives off, for a server of its own. Alone starts with one press; "With others" is the second button. Strangers never join a trip that is under way.

**Decided by the cloud job:**

| What | Why | How sure | Against it |
|---|---|---|---|
| The first person on an open server who presses Drive plays right there. A stranger on the same server who presses Drive gets a reserved server | one server has one trip. The first press needs no teleport at all | rule in `Depot.way`, spec | the second one waits for a teleport. How long, nobody has measured |
| Whoever is on the server but not on the trip has a small run of their own that never leaves the hall | the title, coat and settings work for them without touching the trip of the others | read in the code | |
| Friends of Roblox and people of the same party (`Player.PartyId`) count the same. When Roblox does not answer, they count as strangers | nobody gets in by mistake | **Guess** that this is the better mistake | a friend can stand outside a shut bus while the service is down |
| Four seconds between the last one sitting down and leaving. One alone never leaves by itself | time to get up again; the one who comes last sees where to sit | **Guess** | |
| The one at the wheel gets the stage screen, with everything somebody of the group has open. Without a choice the furthest | the same screen as on the title | the brief | |
| After a refusal the group stays seated, everybody reads "That did not work. Try again.", and nothing starts by itself | otherwise it would try and fail for ever | spec | |
| `TeleportOptions.ReservedServerId` with a new id each time, not `ReserveServer` | [Roblox calls the old function deprecated](https://create.roblox.com/docs/reference/engine/classes/TeleportService) | page read | |
| What travels with the group is only the number of the trip. The new server checks that somebody on board has it open | a wrong or invented number must not open a stage | spec for the rule in `Depot`, read in the code for the server | |
| On the new server nobody sees a title: picture, coat for new players, then the hall beside the bus | everything was chosen already | spec | |
| Inviting hangs at the board with the town, driving alone at Lou's door. No buttons on the screen | in the yard the mouse turns your head, a button could not be clicked | read in the code | one has to walk there |
| A small plate over the door in the world | the brief asks for it. It is fixed to the bus and does not hover | | the lessons say: no signs hanging in the world |
| Three buses, copied from the real one without its small things and shadow lamps. 11 new bakes for everything else, 45,000 triangles. Made when somebody goes there | who drives alone pays nothing | counted | three more buses in view: the frame rate is not measured |
| In Studio the group starts on the same server | there is no teleport | spec | |

**For the owner, before it goes public:** set the size of a server (Game Settings) to about 12, so that three buses fill up. With 4, as before, the yard is nearly empty.

## Icons on the title's buttons (2026-12-25)

- Asked for by the owner: icons would make the buttons look and feel better.
- Built: a steering wheel, two people, a coat, a map pin and a gear. The icons stand in one column and all words begin on one line; before, two words were in the middle and three on the left.
- They are made of plain round pieces (`src/shared/TitleIcons.luau`), so they are already there in the very first picture and cost no loading time.
- On a phone the three small buttons lie side by side. There the face on "Coat" is left out, because it covered the word.

### 2026-12-25: where the time of a frame goes (trip 4, measured twice)

The hidden Studio never shows more than 60 pictures a second, so only the milliseconds of work count, not its frame rate.

- For about 55 s after the game is ready it still builds in the background: 5 ms a frame for `Kit/Pace` and up to about 4 ms for the interface painters on other cores. Both take a share of the frame (30 % and 20 %), so they shrink when the frame rate rises.
- When all is built the heartbeat drops from about 9 ms to 0.2 ms.
- Built: `scripts/bench_speed/timeline.luau` now also prints how many builders wait, whether they hurry, and their longest turn.
- Not changed (my proposal): a smaller share would give more pictures a second in the first minute, but things would appear later. Looks come first; decide after the first test.
- Open: single frames of 60 to 130 ms in the first 30 s. The builders' longest turn was 5 to 20 ms, so it is not them alone. Another Studio was open on the same PC.

## 25 December: two faults found in the last test runs

- **Hands stayed empty.** In 3 of 8 measured hand-overs (Lou's key and can, June's lamp) nothing was held out for the 8 seconds measured.
  Small things of the stories waited behind the whole landscape, and a shape that failed while the game was loading was never tried again.
  They are built first now, and tried again for half a minute (`Stories/Things.luau`, `carve`). It holds for everything the stories use.
- **The trees in the yard** were brown balls. They are the leafy trees of the hill road now (`Depot/Shapes.luau`).
