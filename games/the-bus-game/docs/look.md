# Look, interface and transitions

**The final name, chosen by the owner on 2026-12-23: "The Bus Game".** It stands on the destination roll, the loading picture and the ticket. Folder and branch are named `the-bus-game`.

The owner's words on 2026-12-23: the bus game gets the most work; "the graphics and the UI especially need to be really really nice", "as well as the transitions". Players leave when it does not look beautiful.

## How it should feel: this comes first (the owner, 2026-12-25)
"The feeling inside the bus (and game overall I guess) should give us a nice feeling so that people want to continue and stay playing and they enjoy their experience."

**The bus is the safe, warm place, and outside is the storm.** A school bus without party decoration is not an empty or cold bus. When something is taken out, the warmth stays:
- warm light, wood, soft seats in many colours, patches, plants, cocoa that steams, drawings by the kids, their own things on the shelves;
- the kids are alive and glad to see you: they look, hum, nap, wave from the door;
- a problem that is solved gives the calm back at once: the light, the faces and the sounds show it;
- between two problems there is a moment to look around. Never fill it with another alarm;
- failing is soft: nobody is scolded, one more try is one press away.

Decoration has a reason: a school, a kid or the crew would really put it there. Not wanted: party flags, hanging flower lamps, brass, bulbs, paws everywhere, floating things, loud sounds that repeat. **Where the older text below asks for brass, enamel or bulbs, this section wins.**

**Every drawing shows who drew it** (the owner, 2026-12-25: "The drawings can have a bit different styles as well in the sense that a different kid drew it"). This holds for the drawings that hang in the bus, for those that kids leave behind, and for the picture of a player after a trip. Each kid has its own hand and keeps it, so that after some trips one knows whose it is without a name:
- the line: thick wobbly crayon, thin careful pencil, wide paint with drips, felt pen that runs over the edge;
- the skill: a small kid draws a round head with legs, an older one draws the bus with all its windows;
- the page: tiny in one corner, or so big that it does not fit; two favourite colours, not all; tidy or full of corrections;
- what it loves: its house, its family, the bus, the storm, you. The way it draws a player is its own, too.
**How many:** 15 hands, one for each family in `Town.luau` (brothers and sisters: the same colours, but the younger one draws simpler), and 10 things to draw: my house, my family, the bus, the storm, you, my favourite thing, the sea, the whale, my friend on the seat beside me, something nobody believed. That makes 150, and small differences in each, so no two are alike. Quality first: if time is short, all 15 hands and fewer things to draw. Today there are 4 pictures, all in one style.

**Mock-up of the 15 hands:** [picture](pictures/drawings/styles.png), made by [this page](pictures/drawings/styles.html), whose table `H` holds the settings of each family. The owner loves them and approved all 15 (2026-12-25): build exactly these. Sato was made a bit bigger at his wish: small in a corner, but readable on the wall of the bus.

Built from code out of a few such settings for each kid, still soft and cute, never the same picture twice next to each other. Nothing made with AI pictures.

**Test for every change:** would you like to sit in this bus for ten minutes while it rains outside?
**The 16th drawing hand** (2026-12-25; belongs to "Every drawing shows who drew it" on `feat/bus-seat-rows`, which has the other 15. Nothing is built here):
- **Kyuti** (`fam_16`, sharks): soft grey and coral charcoal, rubbed with a paw, no hard edge anywhere. Everybody in the picture holds hands and smiles very wide, also the bus, the storm and you. The line is thick and smudged, the page is full from side to side because one more always has to fit in. Nika (8) draws whole people with coats and gives everybody the same wide smile. Tavi (6) draws himself half hidden behind somebody. Bo (4) draws round heads with legs, and the line runs off where he fell asleep.

## What is good already: this is the bar
- The paper moon behind the bus, the whale under the causeway, the wading creature, the crooked town.
- The passengers.
- The inside of the bus from the back: curtains, patched seats, warm lamps.

## What is weak, seen in the pictures of real play on 2026-12-23
1. **The end of a night.** A dimmed screen, a flat drawing of the seats, four small lines of text and a red rectangle. The best moment of the game looks like a form.
2. **Signs in front of things.** White circles with small icons, all alike. They could be from any game.
3. **The coin cards at the fork** float in front of the real signs.
4. **What you hold** is far too big and glows. The cup covers the passenger you look after.
5. **The first stop**: flat boards, an empty hill, rain you hardly see. Every player sees this place first.
6. **The depot**: one brick wall, bare windows, no reason to look around.
7. **The front of the bus**: an empty pink ceiling and a jagged green line where the trim is painted too coarsely. The windows in the mirror are flat blue.
8. **Changes of place** are fades to dark.

## The interface is made of things from the bus
A conductor's things: **paper tickets, enamel signs, brass, cloth patches, the destination roll.** Nothing else. No rounded rectangles in plain colours, no grey see-through panels, no dimmed screen with a column of text.

**Where something is shown.** On a real thing in the bus when you can read it in half a second from where you need it. Otherwise on the screen, made of the same materials. In-world signs feel better but are slow and fail when they cannot be read ([interface types, Game Developer](https://www.gamedeveloper.com/design/user-interface-design-in-video-games)); reading wins.

| Material | Used for | How it looks |
|---|---|---|
| Ticket paper | prices, pay, and the paper of the shift report | cream, fibres, punched holes, worn edge, print a hair out of place, a real shadow |
| Enamel | what you can do now, road signs | deep blue or teal, white rim, thick glossy edge, two screws, a chip or two |
| Brass | numbers, buttons you press | engraved, a light that moves over it when it comes in |
| Cloth patch | what a passenger wants | felt picture, sewn on with visible stitches |
| Destination roll | the title, the name of a place | black cloth, cream letters, it winds |

One family of letters with character for big words, one calm one for small text. Nothing under 22 px at 1600x900. One accent colour per screen. Few words, plain ones: the list in design.md stands.

**Every piece has five states:** coming, resting (hardly alive: hangs, sways, breathes), touched, pressed, going. Coming about 250 ms with a little overshoot, going about 150 ms, pressed answers in the same frame. Everything can be interrupted half way without a jump. Every one has a small sound.

### The pieces
- **Title.** The bus in the depot, lamps on. The destination roll over the windscreen winds and stops at the name of the game, big enough to be the title. One brass button.
- **Lead and courage.** Nothing on the screen: the route strip over the windscreen, and five glowing buttons on every raincoat and on your own sleeve (`contract.md`, `wear.md`).
- **What you can do.** One enamel badge that hangs from the thing on a short string, with the key on a brass tag. One at a time: the one you mean. The thing itself gets a warm rim.
- **Wants.** A cloth patch over the head that sews itself on, and comes undone when you helped.
- **Fork.** The prices are tickets pinned to the two real signs.
- **Prices in the depot.** Luggage tags on a string, on a chalk drawing of the thing that could stand there.
- **Pay.** Everybody who gets off hands you a ticket. It flies into the ticket machine, a brass counter turns. A rare one has a golden ticket with "1 in 12".
- **The end of a trip is the shift report** on a wooden clipboard with a brass clip: [sketch](pictures/new/shift-report.png), and `design.md`, "The break at Lou's". What follows is the old night game:
- **The end of a night is one long ticket.** The machine prints it, line by line: `6 home` large, the seats of the bus with a small stamp for everybody you brought, and a black thread that runs from seat to seat: that is where the one who never got on sat. Best and the next mark. A stamp comes down when it is a new best. The stub at the bottom says `Again`: press, it tears off, the doors close, you are driving.
- **Regulars and the line map** are on the wall of the bus: photographs pinned over the windows, an enamel map with 20 lamps. Go close and the picture leans in.
- **Loading.** The wet windscreen in the dark, wipers.

## Transitions
**No fade to black, no cut.** The bus hides every change. The camera keeps its speed from one movement into the next. Sound starts 0.1 to 0.2 s before the picture. Never take the controls away for more than 0.4 s, except in the big ones marked *, and those can be skipped with any key. No roll above 3 degrees, nothing that makes people feel sick; `Hud.calm()` switches the strong ones off.

| From, to | What you see |
|---|---|
| Loading to title * | Rain on a dark windscreen. The headlamps come on, one wipe of the wipers, and there is the depot |
| Title to playing * | One single movement: from the sign along the side of the bus, the door folds open, up the step, into your place |
| To the wheel and back | You sit down: a slide, the hands on the wheel, 0.4 s |
| Leaving | The door folds, the lamps go down one step, the hall doors roll up, the night comes in through every window |
| Landscape to landscape | You drive through something: an arch, a tunnel, a bank of fog, the edge of a page. Never a pop |
| Arriving * | The bus brakes and leans, cups clink. The place appears in the headlamps. It stands, a second of silence, the door folds open and the light of that place falls on the floor |
| Out and in | One step over the threshold: colour, sound and warmth change within half a second |
| Putting somebody off * | Cord, brake, every head turns. It stands up. It walks past you. On the step it unfolds. The door. Small and red in the tail light, then gone |
| Lost * | The lamps go out from the back, row by row, each with a click. In the mirror somebody sits in row 1. The wheel turns by itself. Dark. Then a match: the lamp, the depot, the same night again, all in 3 s |
| Home * | The hall doors, warm light slides through the bus from front to back, everybody gets their bags |
| Ticket to next night | The stub tears, the paper falls out of the picture, the engine is already running |

## Mock-up and game
The owner on 2026-12-25: the mock-ups looked better than the game. Measured at the same place in the aisle: the models were the same, the paint and the light were not. 11.6 % of the picture of the game was blown out, 1.2 % of the mock-up.

| What spoiled it | What it is now |
|---|---|
| Boards stretched over ceiling and walls looked like stains | Smooth cream paint, a little darker than it should look, because the lamps lift it |
| Lamps as flat orange discs, orange light on everything | Nearly white lamps, light of 255, 212, 158, a quarter weaker |
| Wood grain on frames, posts and ribs | Smooth mahogany. Grain only where a hand would feel it: floor, wheel, galley |
| Turquoise sashes and rails beside green leather | One green for leather, sashes and rails |
| Colours pushed up twice, by the landscape and by the inside | Inside the colours are taken back (`Moments/Mood`) |

Rule: a new place is not finished before its picture lies beside its mock-up, from the same spot.

**Still open: the land seen from the seat is too pale** (25 December 2026, not fixed yet). The owner wants the game almost level with the pictures. Measured in the windscreen of the game against `pictures/scenes`, which are photos of the game itself from 24 December. The spots and the camera differ, so the numbers show the direction only.

| Place | Strength of colour, picture and game | Darkest parts, picture and game (0 to 255) |
|---|---|---|
| School | 0.60 and 0.50 | 29 and 72 |
| Street | 0.60 and 0.51 (green 24 % and 0 %) | 34 and 44 |
| Boat | 0.54 and 0.58 | 28 and 23 |

- A likely cause: `Moments/Mood` takes colour back over the whole picture while you are inside (saturation +0.05 became -0.1 in 0be4b64d), so the land behind the glass fades too. The photos were taken from outside.
- To try: saturation in `Mood` near 0, the calm of the inside kept in its lamps and paint, and less haze in the evening light of Hill and Low (`Road/Look`).
- Judge it by photos from the same outside spots as `pictures/scenes`, then from the seat. The inside must stay as calm as its mock-up (blown out parts near 1.2 %).
- Submarine and blimp have no fair pair yet: photograph the submarine under water, and the blimp from outside.

## How we judge
Pictures from real play, not from arranged corners. Transitions as a sheet of 12 frames. Somebody who knows nothing of the game looks at them next to these:
- `E:\t3-worktrees\roblox-game-labs\carpet-mockups\games\dont-touch-the-carpet\mockups\1-title.jpg` and `5-bell.jpg` (light, one strong idea)
- `E:\t3-worktrees\roblox-game-labs\ngo-road\lab\out\best\the-bus-game\paper-moon.jpg` (our own best)
- `C:\Users\Stream\Projects\roblox-game-labs\docs\pictures\doppel-agents\1-title.jpg`, `dodgeblitz-arena\5-result.jpg`, `cloudwright\4-shipyard.jpg` (interface that belongs to its world)

A piece is good when it holds up beside them.

## Before a model is finished
[`model-check.md`](model-check.md): close up, from all sides and in movement. No piece hovers, none pokes through, a shine is light and not a sticker.
