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

**The menu is the exception** (the owner, 25 December 2026, about the clipboard with brass knobs and crooked paper: "completely change the way we do settings. I really don't like this", "it's just so gimmicky"). See "The menu" below: there a plain window wins over everything in this section.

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

## The menu
`Ui/Board`. Pause, sound, game, controls and leaving are one window. Drawing: [`pictures/new/menu.html`](pictures/new/menu.html).
- Straight and still: no paper, wood, brass, rope, tilt or sway. It fades in where it stands in about a tenth of a second.
- All pages stand on the left and are one click away. The window does not move when the page changes. It opens on the page one looked at last.
- **It belongs to this game by its colours and letters, not by props.** Cream page, green list and yellow stripe like the bus, coral for the way out, Denk One and Josefin Sans as everywhere else. A plain dark violet window came first; the owner: "The theme of this settings should match our game's feel".
- Sliders show their number in percent. What is on or off is an ordinary switch.
- Six volumes and no more: "Hands" and "Signs" said nothing to a player and are one slider now, "Effects".
- On a phone it has no heading and larger lines. Keys and gamepad work as before.
- A lost connection and a failed save are the same window, small, with a question and two buttons.
**Not seen in Roblox yet.**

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

**The land was too pale** (25 December 2026). The same moment was photographed in four lights from outside, from the seat and in the aisle (`scripts/play/photos/light.luau`).

| Light | What one sees |
|---|---|
| as it was | haze over the hills, hardly a shadow |
| only more colour | nearly the same |
| **clear air, 15 % less light from the sky: chosen** | rich greens, real shadows, lit windows stand out, the inside stays warm and readable |
| even deeper | the inside of the bus is nearly black |

Now: `Road/Hill` density 0.19, haze 0.55, and the hour after the low streets 0.22 and 0.7; `Road/Sky` 0.19 and 0.75. `Moments/Mood` takes no colour back any more, because that faded the land behind the windows too. Low keeps its fog, the fog is its character.

**Plaster, not plastic** (replaced the same evening by "One place for every surface" below; what was tried here still counts) (25 December 2026, the owner: "I wanted to fix the look plastic/glossy light feeling on the models"). In the drawings nothing shines and the light is cream. In the game every shape without a material of its own was `SmoothPlastic`: a hard white spot under every lamp. The same moment was photographed in four materials and two lights (`lab/out/cloth`, `lab/out/soft`):

| Tried | What one sees |
|---|---|
| smooth plastic (before) | white spots on the heron's neck, collars, boots, frames, the frog |
| fabric | the wool pattern swallows the painted colours, dark shapes turn black |
| a whole set of maps (colour, relief, roughness, metal) | the colours painted into the shapes are gone: everything white |
| **plaster: chosen** | all colours stay, soft like clay, no spots |

`Kit/Mesh` now takes plaster for every shape that names no material. Only shapes with `reflectance` keep plastic: eyes, slime, sweets. The lamps went from 255, 212, 158 to 255, 236, 208, and when it is snug from 255, 200, 138 to 255, 222, 180: cream and not orange.

**A roughness map does not make it less like plastic here** (25 December 2026). The guide https://craftpbr.com/guides/roblox-texture names the missing roughness map as the main reason for a plastic look, and `Technology = Future`, bloom, sun rays and colour grading as the rest. What we checked: Future light, bloom and grading are on already, and stone slabs, tiles and wood have painted maps for colour, relief and gloss (`Road/Skins`). Tried on 656 shapes without a map of their own, the same moment with and without a rough map of 0.88 (`SurfaceAppearance` with nothing else in it): hard white spots appeared on the frog, the door and the pole. So it stays as it is. A whole set of maps per surface would work, but pictures from outside have to be uploaded by the owner first.

**Water by day was brown** beside `docs/pictures/scenes/boat-school.jpg`: the evening light took the blue out of it. `Water.DEEP` went from 30, 62, 80 to 30, 64, 114.

The sky stage has been photographed from outside and from the seat (`photos/blimp.luau`), the drowned town from above (`photos/dive.luau`). Still without a fair pair: the submarine under water and the balloon in the air.

**Films for the trailer** (25 December 2026). Roblox records them itself (`CaptureService:StartVideoCaptureAsync`, `P.film` in `scripts/play/photos.luau`): 1920x1024, about 15 pictures a second in a hidden window, smoothed to 30. Copying the window gave empty pictures, single screenshots only 3 a second. Routes in `scripts/play/films`, cut and words in `marketing/cutlist.py`, then `python make_trailer.py`.

## One place for every surface
The owner, 25 December 2026: the game shall look like the mock-ups. Pictures: [`pictures/look-target`](pictures/look-target), `-target` is the goal, `-game` the game before, `-now` and `-before-now` are drawn outside Roblox by our own code. **Nobody has seen any of this in Roblox yet.**

`src/shared/Sim/Surfaces.luau` says what every kind of thing is made of, `src/client/Kit/Surface.luau` puts it on. Shapes ask by name: `b:build({ of = "wood" })`, `Surface.put(part, "cloth")`. `tests/surface.spec.luau` fails when a file names `Plaster`, `Fabric`, `Wood` or another patterned material by itself. Exceptions: `Plain/` (stand-ins that are built only when a real part is missing) and `Sounds/Night` (listens to what the engine calls the floor).

| Version | What | Mark |
|---|---|---|
| A | the plaster of 25 December | reference, never the default |
| B | the calmest built-in materials: `Cardboard`, for brass and tin `Rubber` | takes over by itself when C cannot be made |
| **C** | our own even skin: a see-through colour picture, a level relief, roughness 1 (brass 0.62) | **default** |
| D | `SmoothPlastic`, nothing of the sky given back, no lamp with shadows inside | |

**Change it:** one word, `Surfaces.DEFAULT`. In Studio also the attribute `SurfaceVersion` (A to D) of ReplicatedStorage, while the game runs. `LightVersion` is `soft` or `old`. Players never get another version than the default.

**Why C, and how sure** (about 75 %):
- The try that made everything white had a picture that was *not* see-through. With `AlphaMode.Overlay`, the default, a see-through colour map shows the colour of the part itself ([PBR textures, "Overlay"](https://create.roblox.com/docs/art/modeling/surface-appearance#overlay)). Roblox staff say that this colour underneath is tinted by the vertex colours, and only the picture is not ([forum, 2021](https://devforum.roblox.com/t/surfaceappearence-colormap-does-not-respect-baked-vertex-colors/985602)); in February 2026 somebody showed vertex colours coming through a half see-through map ([forum](https://devforum.roblox.com/t/vertex-coloring-support-for-surfaceappearance/3981469)).
- `TintMask` is no way: it is "not affected by `MeshPart.Color`" (same page).
- **Against it:** the roughness map alone gave white spots here, and we do not know why. C brings all three maps, as the tiles and slabs of `Road/Skins` do. That a wholly see-through map behaves like a half see-through one is not shown anywhere.
- In a ViewportFrame painted colours do not always show ([forum, 2026](https://devforum.roblox.com/t/viewport-issues-with-vertex-color/4433191)), so mirror and portraits take the skin off (`Surface.bare`).

**Read again as a stranger, against the documentation of 26 December 2026: C stays, still about 75 %.**
- For it: Roblox staff call it "cheap to tint the underlying body color by vertex color" ([forum, 2021](https://devforum.roblox.com/t/surfaceappearence-colormap-does-not-respect-baked-vertex-colors/985602)); that is what C relies on. `CreateSurfaceAppearanceAsync` takes the maps we give it, and a map that is left out is simply "not applied" ([reference](https://create.roblox.com/docs/reference/engine/classes/AssetService)), so nothing becomes metal. White in a roughness map is the roughest.
- Against it, and unchanged: nobody shows a wholly see-through map, and one [feature request](https://devforum.roblox.com/t/vertex-coloring-support-for-surfaceappearance/3981469) says vertex colours have "no effect" on a `SurfaceAppearance`; the same person found later that they do come through where the map is see-through.
- [One bug makes Overlay white](https://devforum.roblox.com/t/surfaceappearance-with-local-rbxasset-textures-renders-transparentwhite-when-resamplemode-is-pixelated/5003914): `rbxasset://` pictures with `ResampleMode = Pixelated`. We use neither.
- Read in the diff of pull request 74: every call that can fail lies in a `pcall`, no wait is without a limit (4 s and 6 s), nothing is built in every frame.

**Seen in Roblox on 25 December 2026: C is right.** Photographed in Studio beside A, B and D (`photos/looktarget.luau`): painted colours come through, no pattern, nothing white. B is darker and dirtier.

**The engine forgets the pictures of a skin nobody wears.** After about 35 seconds without a wearer the skin came back as purple or dark metal, in 5 of 5 runs; after 5 seconds never. Tartans, painted at the start and first worn a minute later, showed no lines at all. A map for metalness did not help. What helps: `Kit/Keep` lets one tiny part far above the world wear each skin all the time. With it both cases were right (`Keep.skin`, called wherever a skin is made; a spec holds it). Why the engine does it is not documented anywhere we found.

**If C is wrong, take B**, then D. B has no pattern one sees, but it is a little less matt and, by its picture, about a quarter darker than plaster.

**The built-in materials, measured** in Roblox's own pictures ([list of their maps](https://create.roblox.com/docs/parts/materials#base-materials)), 420 pixels each:

| Material | colour spread | stains | roughness | relief |
|---|---|---|---|---|
| Cardboard | 2.1 % | 0.8 % | 0.67 | 6 |
| Plaster | 2.5 % | 1.3 % | 0.95 | 18 |
| Concrete | 2.7 % | 1.4 % | 0.71 | 7 |
| Rubber | 3.0 % | 0.6 % | 0.58 | 2 |
| Leather | 4.0 % | 1.5 % | 0.46 | 22 |
| Fabric | 6.9 % | 0.7 % | 0.89 | 27 |
| Wood | 11.9 % | 2.1 % | 0.63 | 17 |

**What it costs.** The number of drawn parts is the same in all versions. C: six small pictures of 16 x 16 for the whole game, 6 KB, the tartan and the stripes (1 MB, in every version), and one small object in every mesh that wears it. B and D: nothing. All three save about 3.3 MB of pictures that are no longer painted at the start (brush strokes 1 MB, knit, fur, waxed cloth, threads, leaves).

**Keep a pattern:** floorboards, cobbles, slabs, brick, the grass beside the road, painted pictures (quilt, runner, curtains, drawings). **Lost theirs:** walls, ceilings, counters, coats, hats, fur, seats, tree tops, the white and yellow of the bus.

**Tartans and stripes are no grain** (26 December 2026). `Surface.woven()` guarded both, so the plaid coats of the kids, Marge's skirt and Arthur's dressing gown had gone plain. All places that ask it, and what they are now:

| Off: grain | On: designed for somebody |
|---|---|
| `Art.weave`, `Paints.weave`, `Weave.cloth`, `DepotThings` (threads), `Paints.brush` (strokes), `Animals` (hair), `Coat` (wax), `Carve.dress` (felt, enamel), `Weave.leaves`, `Held` (knit), `Shape.cloth`: knit, cord, leather, fur | `Shape.cloth`: `plaid` and `stripe` |

They are kinds of their own now, `tartan` and `striped`. In C the dark ink lies in the colour map of their own matt skin, see-through between the lines, so one picture does for every coat and nothing wears two skins. That is the half see-through case somebody has shown to work, so it is surer than the rest of C. In B and D, and in the mirror and the portraits, the same drawing is a nearly white picture on the shape. Two drawings, each twice, 256 x 256: 1 MB. `tests/tartan.spec.luau` builds every figure and holds it.

## Light like the mock-up
`src/shared/Sim/SoftLight.luau`, on by default. Dark brown was black for three reasons: violet light in the shadow, contrast added twice (landscape and `Moments/Mood`), and few strong lamps.

| | before | now |
|---|---|---|
| light in the shadow, hill | 96, 86, 116 | 124, 108, 111 |
| contrast, landscape and picture | 0.09 and 0.06 | 0.045 and 0 |
| lamps over the seats | 0.54, 15 studs | 0.44, 18 studs |
| lamp of the driver | orange | cream |
| lamps of places, station, depot | | 18 % weaker, a third closer to cream |
| bloom | 0.34 | 0.2 |

Storm keeps four fifths of its dark, dive and fog all of it. **Guess for the picture `corner-game`** (`scripts/look_guess.py` takes the old contrast off and lifts the shadows as far): nearly black 12.7 % to 6.0 %, blown out 3.5 % to 0 %. It is arithmetic on a picture, not a photograph.

## Colours and shapes, the same evening
Drawn with our own code, at least three rounds each. What was weakest, and what it is now:

| Place | Weakest | Now |
|---|---|---|
| driver's corner | grey slabs of doors, green counter, yellow veneer | mahogany doors with a thin frame and a round knob, caramel top. Honey is a step darker, because no grain takes light away any more |
| aisle | seat backs, wall panels and folded benches nearly black and empty | a step lighter, a lighter rail, one thin gold frame as on the walls |
| trees | single light leaves like crumbs on a dark ball | three soft tones: sun on top, own colour, cool shade (`Kit/Leaf`) |
| far houses and hills | one flat colour each | lines of boards, rows of tiles, window frames, a door; slopes get paler with distance and warmer on top. At most 3 % more triangles in a scene (Shelter), most below 1 % |
| low streets | doors and bricks black | the darkest keep a plum or a brown. The fog stays |
| workshop | grey floor, heavy roof | warm planks, lighter roof boards |
| yard of the depot | a brown bar for a wall | a darker foot and stones that look out |

**Left on purpose:** the title picture and the pictures of the stage screen: they are mock-ups already. Shapes of kids, grown-ups, paws, balloon, storm bear and Lantern Fish: beside the mock-ups only their surface was different.

**Decide it:** `bash scripts/photos.sh looktarget 230 scripts/play/photos/looktarget.luau`, some four minutes: five spots in every version at the same moment. Then `lookall` for one picture of every place.

## The second round, place by place (26 December 2026)
Each place was drawn from where a player really stands, before and after: `docs/pictures/look-target/two-*.jpg`. The light in them is that of the drawing code. **Nobody has seen any of it in Roblox.**

| Place | The three weakest things | Now | Cost |
|---|---|---|---|
| tartans and stripes ([picture](pictures/look-target/two-tartan.jpg)) | gone with the knit | back, see "One place for every surface" | 1 MB |
| depot yard ([picture](pictures/look-target/two-yard.jpg)) | one bare colour for a ground; walls, trees and lamps stand on it without a join; nothing behind the houses | puddles in the colour of the evening sky (the two rows of slabs were taken out on 25 December 2026: in Roblox, where the ground already has its cobbles, they were only dark patches), flagstones and a lamp at Lou's door, smoke from the chimney; grass and ivy at the walls, fallen leaves; two rows of hills | 3 parts, one of them only for the smoke, 1 % more triangles |
| tree crowns, everywhere ([picture](pictures/look-target/two-crowns.jpg)) | dark underneath, where one looks from the road; small leaves in all directions like crumbs | an eighth darker below and no more, in a cool tone; two larger leaves lie on each ball | 1 % fewer triangles |
| low streets ([picture](pictures/look-target/two-low.jpg)) | the foot of the houses nearly black; every window dark; an empty pavement | a lighter foot; six more windows with light; the light of a low window lies on the stones before it | the same |
| hill road, river, sky stage | nothing that disturbs: looked at from the seat and both sides | left as they are, only the crowns changed | |
| school, homes, shelter, rescue, dock ([school](pictures/look-target/two-school.jpg), [rescue](pictures/look-target/two-rescue.jpg)) | the large trees one stands under were nearly black, with yellow crumbs | no single leaves on the underside, and it is an eighth darker than the middle and no more; the houses are good and stay | 1 to 4 % fewer triangles |
| troubles ([picture](pictures/look-target/two-fallen-tree.jpg)): tree, mud, tyre, boil, lamps, door | the crown of the fallen tree was dark, with a fringe of small leaves; the other five are good | clean balls in their own colours | 1 % fewer triangles |
| Other Bus ([picture](pictures/look-target/two-other-bus.jpg)) | a black hole in the shape of a bus | night blue, one sees its rounded body, wheel and mirror before its lamps go on | the same |
| bus with floats, submarine parts, balloon, upgrades | the red and cream beads, periscope, horns and spare wheel are clear from far and near | left as they are | |
| Hitchhiker and Tapper ([picture](pictures/look-target/two-strangers.jpg)) | human faces, white in the eyes, a moustache, a finger like a bone | an old llama aunt and a greyhound gentleman with bead eyes, in the same coats and hats, with the same manners | 8 % and 19 % more triangles in these two figures, below 1 % of a scene |
| crew, Lana and her family, Nikita, Lou, Marge, Benno, Arthur Cole; paws and things in the hand; copycat, roof, sunny day | nothing that disturbs | left as they are, only tartans and stripes came back | |
| dock, deep water, storm, its bear and the inside of it, Lantern Fish | dock and what swims in the deep hold up. Storm, bear and fish are painted pictures, which this drawing tool cannot show | left as they are; judged only by older photographs in `docs/pictures/storm` and `dive` | |

## How we judge
Pictures from real play, not from arranged corners. Transitions as a sheet of 12 frames. Somebody who knows nothing of the game looks at them next to these:
- `E:\t3-worktrees\roblox-game-labs\carpet-mockups\games\dont-touch-the-carpet\mockups\1-title.jpg` and `5-bell.jpg` (light, one strong idea)
- `E:\t3-worktrees\roblox-game-labs\ngo-road\lab\out\best\the-bus-game\paper-moon.jpg` (our own best)
- `C:\Users\Stream\Projects\roblox-game-labs\docs\pictures\doppel-agents\1-title.jpg`, `dodgeblitz-arena\5-result.jpg`, `cloudwright\4-shipyard.jpg` (interface that belongs to its world)

A piece is good when it holds up beside them.

## Before a model is finished
[`model-check.md`](model-check.md): close up, from all sides and in movement. No piece hovers, none pokes through, a shine is light and not a sticker.

## Three things that stood between us and the mock-ups (25 December 2026, evening)
The same moment was photographed in four strengths. All numbers are in `Sim/SoftLight`.

| What | Cause | Now |
|---|---|---|
| yellow was lemon, light wood orange | a strong orange sun (255, 196, 120 at 2.7) and colours pushed up by 14 % on top | the sun has two thirds of its strength and leans to cream; no push. The yellow is mixed warmer (246, 163, 40), light wood is a step darker |
| dark faces | the light from the sky was violet and weak | it leans to a warm grey. Nearly black on the picture of the kids: 16 % before, 3 to 6 % now |
| pink water | it gave back 42 % of the pink sky | 14 %, and the water itself is bluer (34, 96, 128) |

**Paws** (the owner: "what the fuck are my hands?"): long toes and a thumb were bald human hands. Open, a paw is a round back with four plump, paler toes in a row, no thumb, and fur over the cuff. Only a closed paw has a thumb, to hold things.

**The arrow of the mouse** belongs to `client/Cursor.luau` alone. The hidden test Studio always frees the mouse, so look at `MouseIconEnabled` there, never at whether the mouse moves.

**Beams of light.** A `Beam` lays the x of its picture across itself, not along (measured with one red beam alone). Drawn the other way round, one side ends in a hard line and the light looks like a pane of glass. So the picture is only soft at both sides, and `Transparency` decides how it fades along. Every beam needs a picture: without one it is a pane as well (the workshop was). Under water they stay 34 studs or more beside the road, so that hardly any falls through the bus.

**Pink fog after the dive.** Roblox colours far fog with the painted sky and works a new sky in side by side over many frames; our own colour of the air was right all the time. `Look.PLUNGE` lays a thin sea colour over the picture for 80 frames. Stronger than (166, 222, 228) makes the crew green.

**The storm wall** (25 December 2026, late): its shade was a strong violet (66, 57, 114) and its picture small and blurred twice, so close by it was a wall of dark blotches. Now the shade is a greyed mauve (112, 90, 136), the light side rosy (226, 170, 178) as in `pictures/storm/both.jpg`, and `banks.py` builds it of balls that swell out of each other and melt. One surface with bumps on it looked like cliffs, twice. While the bear shows itself the wall goes 42 % towards its shade, so that the bear stands out.

**The ground** (`Sim/Ground`, baked by `Road/Kit/Weave`): grass was a smear of noise, blurred beside crisp kids. Now it is 15,600 blades in tufts, dark at the root and light at the tip, painted once in about a quarter of a second for all lands. Its big patches are weak on purpose: strong ones show how the picture repeats. Slabs have soft worn patches and no pattern.

**The meadow** (`Ground.meadow`, 26 December 2026, [before and after in Roblox](pictures/look-95/12-lawn.jpg)): one calm green without an edge anywhere, and 11,000 short faint blades, each its own way, 80 studs to a repeat. The version before it, from the same day, had only been drawn, never seen in Roblox: three flat tones in patches with torn edges, and long strokes all lying one way. The owner: "The grass is still not fixed." In Roblox the patches had steps like a staircase and looked like camouflage or the shadow of nothing, and the strokes like a blurred photograph. Tufts of five blades were tried in between: from near they looked like the tracks of birds. The green of flat ground is `Ground.LAWN`, beside the road and at every stop, and `Craft` does not dim it as it dims everything else there, or one sees a line where the land of a stop begins. That land also ended in a slope, and the sun stands so low that a few degrees were a dark mound across the lawn: now it goes under the land of the road before it gets steep (`Yard.land`). **Look at ground in Roblox** (`scripts/play/photos/grass.luau`), not only in the drawing tool.

**The hills, 26 December 2026** ([before and after](pictures/look-95/9-hills.jpg), drawn, not yet seen in Roblox). The owner: "fix the other textures? Like the rest of the grass here". The hills, their houses, the fields of the valley, the shore and the hill of the bell tower had no picture at all, because they waited for `Weave.cloth`, which has been empty since the threads went. Now they wear the meadow. On a hill it is laid by the way along the ground, so that a steep side does not pull it long, and turned, so that the strokes lie along the slope: down the slope they looked like rain. The walls of the small houses get their strokes from the same picture. The ball trees there and behind every stop have few large leaves (`Tree.crown`). The hedge round a hill was a pipe and is a row of bushes; the railway hill has none. Cost: one part more for each hill, for its trees.

**The road and the pavement, 26 December 2026** ([before and after](pictures/look-95/10-road.jpg), drawn, not yet seen in Roblox). The owner: "I don't like the way the pavement on the road looks or really the road in general". It had 14 rows of small stones with black gaps, their arcs met in a fold along the middle, and the gutters were nearly black. Now it is one smooth old road (`Ground.lane`, `Road/Kit/Lane`): pale grey, two worn tracks 7 studs from the middle, a darker border, strokes that run the way the bus goes. The hill, the river and the sky streets have it. The old town and the depot yard keep stones, but large and quiet ones (`Ground.setts`). The model was the path in the owner's Sling Critters. The slabs of the pavement were brown and looked like planks: they are pale, broad and nearly one colour.
Three were drawn side by side: brown clay was lost beside fences and walls, large stones everywhere looked like the floor of a bathroom. A few round stones looking out of the road looked like paw prints.

**A brighter evening** ([before and after](pictures/look-95/11-evening.jpg), same day). The owner: "make things look a little much better and the styles more nice". Everything that looks away from the sun got little light, so the evening was brown. On the hill the sky gives (204, 190, 204) instead of (113, 106, 144), the sun 3.4 instead of 2.7, and the greens are fresher. `SoftLight` is untouched, and the storm is as dark as before.

**The drawing tool has the real pictures now** (`scripts/outside/world`): cobbles, slabs, brick and grass lie where the game lays them. Before, the road was a brown smear in every drawing and could be taken for a fault of the game. With `LIGHT` the painted sky of `Road/Heaven` hangs there too.

**The ceiling of the storm** only comes when the storm grabs for the bus. Its edge was hidden by 26 lumps that were black, then flat; without them it is a jagged shelf. The painted wall is enough until then.

## Dark water without a band (26 December 2026)
**Nobody has seen this in Roblox yet.** Before: [the band](pictures/look-95/1-water-band-outside.jpg), [then black](pictures/look-95/1-water-black.jpg).

**Cause.** The sky was never swapped when the Lantern Fish came: it is the same painted sky before and after. But `INK` turned the colour of the air from turquoise to nearly black, and `Look` did that within the first twentieth of the dark. The engine works such a change into its far fog side by side, so for some moments the horizon was black and the rest was not.

**Now.** `Sim/Ink` changes nothing the engine bakes into that fog: not the sky, the colour, density or haze of the air, the sun or its strength. The dark comes only from what counts for the whole picture in the same frame:
- `Lighting.ExposureCompensation` 0.2 to -0.7. It is applied to "the exposure level of the scene prior to the tonemap step" ([Lighting](https://create.roblox.com/docs/reference/engine/classes/Lighting));
- one tint, 120, 156, 163. It is a plain factor for the "RGB channels of pixel colors" ([ColorCorrectionEffect](https://create.roblox.com/docs/reference/engine/classes/ColorCorrectionEffect)). As blue as `PLUNGE` and no bluer, so the crew is not green;
- less light on things and no contrast, because contrast pushes a dark picture to black.

So there is nothing left that could arrive on one side first. That holds without knowing how the engine does it; the [guide to the atmosphere](https://create.roblox.com/docs/environment/atmosphere) does not say where the fog takes its colour from.

| | before | now, calculated |
|---|---|---|
| turquoise of the far water, 0, 122, 146 in the photograph | 0, 0, 0 | about 0, 56, 70 |
| air, sky, sun | changed at once | the same in every one of 100 steps (`tests/ink.spec.luau` runs the real `Look`) |
| inside, lamps off | 20, 26, 42 | about 21, 32, 40 |
| lantern of the fish | 1.25 | up to 1.9 times that, so it stays the brightest |

**Guess:** the curve of the engine is left out of the arithmetic. If it is too dark or too light, turn `Ink.TO.exposure`, never the air. The lamps of the bus are about half as bright in the picture while the fish is there.

## The storm has colours in its shade (26 December 2026)
**Nobody has seen this in Roblox yet.** [Before and after](pictures/look-95/drawn/storm-trees.jpg), drawn.

The trunks in the [photograph](pictures/look-95/2-storm-trees.jpg) measure 9, 6, 5 of 255. The wood was not the cause: grass beside them is 86, 99, 44.

| What darkens in the storm | What it did | Now (`SoftLight.STORM`, `SoftLight.gale`) |
|---|---|---|
| contrast 0.126 | takes 16 of 255 off every dark colour. Dark wood had no more than that | 0.01 |
| light of the sky, 104, 118, 116 | greenish, and brown wood has little green to give back | up to 128, 122, 140: a plum shade |
| light inside, 66, 73, 77 | faces dark | at least 78, 76, 88 |
| sun, exposure, saturation, fog, painted sky | make it a storm | as they were |
| `Moments/Mood` 0.05 to 0.08 contrast for some seconds in a scene | short | as it was |
| `Storm`: `Look.dark` when it grabs for the bus | wanted | as it was |

It counts in all four landscapes and not under water, in the fog or in the hall. In the drawn avenue nearly black fell from 20.3 % of the picture to 0.1 %, and the middle brightness rose from 70 to 83 of 255; the same street in the evening has 142.

**The drawing tool has the real light now.** `LIGHT=evening` or `LIGHT=storm` before `scripts/outside/world` takes sun, sky, exposure, contrast and saturation from the real `Road/Look`. Two factors (0.6 for the sky, 1 for the sun) were fitted to grass and trunks of the photographs; the black posts come out as black as in Roblox. Fog and sky are only two colours picked from the photographs. Pale things in the evening sun are too bright in it.

## Trees have leaves (26 December 2026)
**Nobody has seen this in Roblox yet.** Drawn before and after: [near and far](pictures/look-95/drawn/trees.jpg), [at the stops](pictures/look-95/drawn/trees-places.jpg).

One module makes every trunk and crown: `Kit/Tree`.
- **Crown:** a few large lumps, covered with sprigs of three broad leaves that hang over each other like tiles. All point down and outwards. The three tones of `Kit/Leaf` go by where a leaf looks, and it gets cooler and darker where two lumps meet, so from far one still sees lumps. Neighbouring leaves differ by 4 % at most: more were crumbs.
- **Trunk:** bent, a foot that runs out into roots, a warm side and a plum side, a few strokes as wide as one side of it. The wood is a third lighter. No grain.
- **Limit:** a mesh of leaves keeps under 9,000 triangles (`tests/tree.spec.luau`): the engine refused 14,000.

Tried on the way: leaves that looked inwards (one saw only bare balls with a fringe), and three pointed leaves of the same shape (a hedgehog from near; the middle one is round now).

| Looked at | |
|---|---|
| `Road/Hill/Green`: tree, apple tree, poplar, bush, hedge; `Scenes`: lime, oak; `Street`: the house in the tree | new |
| River and sky stage (they use `Green`), `Sky/Things.shrub` | new |
| `Places/Kit/Yard`: tree, bush, clump, so every home and stop; school oak, rescue tree; station and workshop | new |
| `Depot`: the tree in the yard and the ivy on its walls; ivy on `Kit/Homes`; `Stops/ShelterCarve` | new |
| `Trouble/Tree`: leaves new, its bark with moss was good and stays | half |
| `Low/Things`: the bare tree, only its trunk and limbs, a lighter plum | new |
| trees on the far hills (`Green.knoll`, `Far`, `Valley`, `Yard` behind the houses) | left: more than 80 studs away, one soft ball with three tones |
| `Trouble/Lamps`: the small branch | left, it is a twig |

| Triangles | before | now |
|---|---|---|
| tree, apple tree | 12,432 and 13,712 | 4,362 and 5,538 |
| poplar, bush | 13,146 and 11,256 | 6,000 and 3,304 |
| lime, oak | 8,538 and 14,688 | 8,760 and 8,868 |
| hill, 480 studs into a leg | 2,075,077 in 666 parts | 1,731,247 in 666 parts |
| river | 800,122 | 587,472 |
| sky stage | 882,568 | 925,496 (4.9 % more: the shrubs of the islands) |
| school, rescue, shelter, dock, first home | 2.16 to 2.23 million | 1.81 to 1.88 million |

No pictures, so no memory for them. No scene has more parts than before; a stop has up to two fewer.

## Paint, edges, depth, homes (26 December 2026)
**Nobody has seen this in Roblox yet.** Drawn before and after: [the houses](pictures/look-95/drawn/houses.jpg), [the road near and far, evening and storm](pictures/look-95/drawn/road.jpg).

Beside the goal the game had three things that say "simple Roblox game": every surface one flat colour from edge to edge, houses that are boxes set on a lawn, and a far town of the same house forty times.

| | Now | Where |
|---|---|---|
| **Paint** | `Kit/Brush` goes over everything that is carved: each piece has a lighter, warm upper edge and a darker, cool foot, in corners it has already. Upright walls get up to 8 flat strokes, and some of them a few bricks where the plaster is off. The speckles (`grain`) of the places are gone | hill, low streets, river, sky stage, every stop, workshop, station, houses of the yard |
| **Edges** | roof tiles, foundation stones: soft edges on the side one sees (`Carve.slab`, 20 triangles instead of 64). Lamp posts have eight flat sides, are half as thick again and no longer nearly black | houses, `Homes.lampPost` |
| **Where things meet the ground** | houses stand on field stones and have dressed stones at their corners; trees on roots | `House.wall`, `Kit/Tree` |
| **Depth** | hills behind the gardens 10 to 16 % paler and cooler, the valley 20 %, the town under the clock 30 %; the near keeps full colour | `Green.HAZE` |
| **Homes one knows by their outline** | five shapes far away: gable, tall under a tent roof, long low farm with a lean-to, one with a wing, one with a round tower. The twelve houses of the road had their own shapes already | `Green.cottage` |
| **Life in the near** | two corners in each 24 studs of wall or fence where nobody mows: stones with moss, a fern, three mushrooms. Empty grass between them. Two plants beside each front door | `Green.nook`, `House.door` |

**Tried and thrown away:** strokes spread with the golden ratio in both directions stood on one slanted line; strokes on the far hills cost 16,000 triangles and nobody would have seen them; roof tiles without a back were holes when one stood under the gable.

**Left:** outside of the bus, driver's corner, kids and crew, storm bear, menus and signs, as asked. The cobbles of the road keep their painted picture. The road, pavement and fences only got the paint. A cat on the wall and a letter box were there already.

| Scene | triangles before this day | now | parts |
|---|---|---|---|
| hill at 480 | 2,075,077 | 1,814,633 | 666, the same |
| hill at 900, the avenue | 1,683,168 | 1,609,796 | 629, the same |
| hill at 1200, the mill | 1,864,995 | 1,545,667 | 659, the same |
| low streets | 592,808 | 619,468 (4.5 % more) | 512, the same |
| river | 800,122 | 585,204 | 231, the same |
| sky stage | 882,568 | 924,472 (4.7 % more) | 253, the same |
| depot yard | 1,033,918 | 982,614 | 900, the same |

No new picture, so no memory for one. **The start gets a little slower:** laying the hill takes 5.9 s instead of 4.7 s in the drawing tool, because the brush looks at every piece. It pauses between frames as the carving does. How long it is in Roblox has to be measured.

**Photograph all of it:** `bash scripts/photos.sh look95 235 scripts/play/photos/look95.luau`. The route has never been run.
