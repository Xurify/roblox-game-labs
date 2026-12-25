# Decisions: kids want to draw

The owner's idea of 2026-12-25: kids want to draw, so the crew gives them paper, pencils and whatever else they need. It explains where the drawings on the bus come from. What they asked for is marked **Owner**; the rest was decided while building, nobody was there to ask. **Measured** = by simulated crews (`scripts/pens.luau`) or in pictures made without Studio. **Guess** = nothing backs it yet.

Nothing here has been seen, heard or played in Studio. The pictures are made by the game's own code on Linux (`scripts/outside/drawing.luau`): shape, pose, size and place are right, light and cloth are not.

![close](pictures/drawing-time/draws-close.jpg)

## 2026-12-25: when a kid asks

| What | Why | How sure | Against it |
|---|---|---|---|
| From trip 2 on, at most two kids a trip, a second one in 60 % of trips, never in the first minute, never while a danger, the storm wave, a chase or the lever is on | **Owner**, the 60 % is ours | spec | |
| It asks after 6 calm seconds on the road, in the quiet stretch after 1.5 | The foggy windows of the quiet stretch are where one draws with a finger. Asking is no alarm: no ring, no mood, not counted as open work | Guess | the quiet stretch was meant to have nothing new in it. If it feels like a job there, set `DRAW_LULL` to 99 |
| It breathes on the glass itself when the window is not foggy | Otherwise only the quiet stretch would have it | Guess | |
| It stands up on its seat (since 2026-12-25 on its school bag, and hops much lower: `decisions-folk.md`) and hops, one stroke with each hop, then looks round at you | The sill is one stud above the cap of a seated kid (measured): sitting, it could not reach the glass | seen in pictures | it may look wild. `Sketch.pose`, "asks" |
| It waits 45 s of road; stops do not count | Alone you cannot leave the wheel for long. While the bus stands you can bring the case | Measured: one alone answers about as many as two | |
| Ignored it sits down again, `r.bored = true`, nothing else | **Owner** | spec | nobody uses `bored` yet: see "What the merge has to connect" |
| Only a kid that still rides on after the next stop is asked for | It should have time to finish | spec | |

## The case and the drawing

| What | Why | How sure | Against it |
|---|---|---|---|
| The case stands open on a small shelf on the bare wood behind the driver, between the blankets and the post | Looked for in pictures of the whole inside: the only empty wood that is seen from the whole aisle, four steps from the wheel, where one fetches the blankets anyway | seen in [pictures](pictures/drawing-time/case.jpg), spec for the free place | it is next to the light switch |
| Twelve pencils, each its own part of the model; the one in the kid's paw and the lost one are really missing in the case | **Owner** | seen in pictures | the model of the case is built anew for another gap, about 1,500 triangles |
| 5 to 7 steps of 5 s; a step is a part of the lines, in the order in which the kid draws them. Painted once for each step | **Owner** (5 to 8) | spec | |
| All of it in the 15 approved hands. The same lines as before: without a trip the sheet of all drawings is the same to the byte | **Owner** | Measured | the walls of a drawn house now have the color of the real house, also on the gifts of `feat/bus-cosy`. Before it was the favorite color of the hand |
| Eight things to draw: the bus in this weather with the driver on it, the driver or whoever held still, the friend on its bench, its house, the storm, the whale, the tree and who sawed it, and something nobody believed (a fake in the box). Only what there was on this trip, never the same twice | **Owner**, the choice of things from `look.md`. The tree is new: "the thing the crew just did together" | spec | "my family", "my favorite thing" and "the sea" are not about this trip |
| While it draws it is not scared, cold, hot, thirsty, in a fight or asleep | **Owner**: "it is calm" | spec | floating in the sky, the toilet and a frozen kid still come first: those are about its body |
| It draws on while there is a danger | It is calm. Only asking and small wishes stop | Guess | |

## Small wishes

| What | Why | How sure | Against it |
|---|---|---|---|
| At most one for each picture: a light when its row is dark or the bus dives, holding still when it draws one of us, sharpening or a lost pencil after a bump, else sometimes a lost pencil, or the friend beside it wants to join | **Owner** | spec | |
| Nobody comes for 16 s: it finds another way. Without the pencil it takes its second color, and that stays in the picture | **Owner**: "no timers on screen, no failure" | spec | |
| Holding still has no button: stand within 7 studs for 3 s. The kid measures you with its pencil and says so | A button would make a job of it | Guess | somebody may not understand it. Then it draws on after 16 s |
| A small lamp under each window, lit only for whoever draws. No shadows, 7 studs | The bus had no reading light | seen in [pictures](pictures/drawing-time/reading-light.jpg) | nine more small parts |
| No clock ring around the pencil over the head | **Owner**. All other wishes have one | | |

## The road in the picture

| What | Why | How sure | Against it |
|---|---|---|---|
| A bump, a hard brake, the wheel torn from side to side, or the storm that has the bus: the line under way shoots off and comes back. It is saved with the picture, at most three | **Owner** | spec for every kid in `Town`: with and without it are two different papers | in thick crayon it is less clear than in pencil |
| The kid looks at it for 1.8 s. Six times in ten it makes something of it: a flower, a bird, a snail, a star | **Owner** | seen in [pictures](pictures/drawing-time/step-by-step.jpg) | |
| It costs nothing | **Owner**: "without a punishment" | | |

## The end

| What | Why | How sure | Against it |
|---|---|---|---|
| Take the picture and hang it up where you like: the six places for drawings of `feat/bus-cosy`. When all are taken only that of the oldest | **Owner**; the rule for the oldest is that of `Keepsakes` | spec | |
| It hangs at once and is saved at once, for everybody on board | As the gifts | spec | in the save of a friend it may get another place, when something hangs there already |
| Not taken, the kid gives it to the grown-up in the door, and then leaves no other gift | **Owner** | spec | |
| No picture is ever lost: let go of, it is back with the kid; if that one is home, or the trip ends, it hangs itself up | Guess | spec | |
| The case stays on the bench until somebody takes it back. When somebody sits down there it goes home by itself | Leaving it costs nothing | spec | it jumps, nobody carries it |
| No coins and no courage. The mood of the kid, and half a "comfort" for the drawing of the best worker | With coins it would be a chore | Guess | |

## A fake that draws

From trip 11 on (`DRAW_FAKES`), because `Sim/Tells` on `feat/bus-harder-ideas` says that from there on a fake is known only by how it behaves. It draws without a tremble, straight, more skilled than its family, and always a house: with the color of another house, or, as soon as houses have numbers, the wrong number. One mistake, never both. The game says nothing. An honest kid draws a house, too, now and then, and it is always the one it goes home to today. [First the honest ones, then the fakes](pictures/drawing-time/house-of-a-fake.jpg).
*Against it:* until `feat/bus-card-check` is merged there are no numbers, so all of them are colors.

## What the merge has to connect

- **`feat/bus-card-check`**: nothing to write. `Picture.numberOf` reads `Town.HOMES[home].number`, and `Picture.colorOf` its color. As soon as the numbers are there they stand on every drawn house and fakes get them wrong (spec with numbers put in by hand). The color a kid draws with stays that of its hand.
- **`feat/bus-control-panel`**, `Sim/Loose`: it moves what rolls about, but it is not in this branch. Here the lost pencil rolls by itself on every bump (`rolls` in `Sim/Drawing`, message `draw`, step `pencil`, with `at` and `from` like `roll`). To join them: make the pencil a kind of `Loose` and let `rolls` call it. Nobody stumbles over a pencil here; decide whether that should stay.
- **`feat/bus-control-panel`**, `Sim/Rover`: the bored kid that wants to press the red button. Take one with `r.bored == true` first, and never one with `r.page`.
- **`feat/bus-control-panel`**: the panel stands on the dashboard, the case on the board behind the driver. They do not touch.
- **New wishes on other branches** go through `H.want`, which asks `Drawing.spares`. A new wish that is about the body (sick, dry) belongs into `STRONGER` in `Sim/Drawing`.
- **New kinds of kids** (shark, cow): add them to the end of `KINDS` in `Sim/Picture`. An unknown one is drawn as a hare on a picture of friends.
- **`feat/bus-shelves`**: the case has its own shelf and does not use the ones over the windows.

## Measured

60 runs of each crew, up to four trips each, once with nobody touching the case and once with it: one careful from trip 2: 100 and 100 % finished, two careful 100 and 100 %, two careless 55 and 60 %, two careful from trip 11: 100 and 100 %. 40 runs of one careful from trip 11: 95 and 92 %. That is all within chance. In a trip that is helped 0.6 to 1.3 pictures are drawn, of which a third to 60 % hang in the bus. A trip in which nobody touches the case is the same to the second as with `Config.PART_B.draw = false` (spec).

## Sounds

`Cosy/Scratch`: pencil on paper, 13 studs, about a third as loud as chalk on the board; a finger on glass, a pencil that rolls, paper, the case. All cut from recordings the game has already. They play in a book of their own and are **not** in the measured table of `sounds.md`: nobody has heard or measured them.

## Dropped

- A new kind of wish in the old list of wishes: whoever waits there gives up after 30 s, three of them cost courage, and it would count as open work.
- Asking a kid in the aisle seat: it has no window.
- The case under a bench or on the shelf over the windows: not seen, or out of reach.
