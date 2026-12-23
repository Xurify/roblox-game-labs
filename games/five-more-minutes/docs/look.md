# Look, interface and transitions

The owner on 2026-12-23: these games have to be really, really beautiful and well designed, above all the graphics, the interface and the transitions, or players will not stay.

## Seen in the pictures of the plain version
- The dream is smooth white balls on smooth blue ground. Nothing says cloth, nothing says bed. It could be snow.
- The bedroom is an empty box with one bed. The clock looks as if it hangs in front of the camera.
- The row of dark tiles at the bottom and the white numbers could be from any game.
- The figure that tucks you in is a stack of pale blobs. It is neither sweet nor frightening.

## One idea: everything is bedding
You are as small as a button in your own bed. **Every single thing in the dream is made of cloth, wool, thread, feathers or buttons**, and you can see how it was sewn.

- **Ground:** a quilt as wide as a country. Patches of different stuffs (corduroy fields, linen, knitted meadows, velvet valleys), each with its own pattern and thread. Seams are thick, stitched, and serve as paths. The hem of the world has fringe.
- **Hills and mountains:** folds and creases, pillows with piping, buttons sunk deep into them, a zip as a canyon, a sock hanging over an edge, a crumpled sheet as a glacier.
- **Air:** down feathers drift. Mist lies in the folds. The sky is a dark blue bed canopy with stitched stars; in it, tiny and warm, the hole you sank through with your bedside lamp in it: that is the moon. It gets smaller with every layer.
- **Layers:** 1 blue linen and cream, quiet. 2 knitted, violet, wool grass. 3 velvet, dark green, the linings of coats, things on hangers. 4 and deeper: the underside of everything: loose threads, stuffing, old toys, a single red thread. Never just the same land in another colour.
- **Light:** cool moonlight, and **one warm accent: only what you can take home glows like lamplight.**
- **The one who tucks in:** as tall as a house, knitted, heavy, with hands like mittens the size of beds and a night cap that drags over the hills. A kind sleeping face with stitched eyes. It carries a folded blanket. You see its cap over the hill first, then hear it hum. Its hands are what frightens you: slow, careful, unstoppable. Every stitch shows from close by.
- **The things** are a treasure you want: carved well, each one alive in your hands.
- **The bedroom:** a small attic with a sloping roof, a skylight with snow or stars, quilts, books, a chair with clothes, a paper mobile, crooked shelves waiting for your things, warm lamplight, a town outside. It is home: every thing you bring back changes the picture.

## Interface: a sewing box
Cloth labels with woven letters, real buttons with four holes, embroidery, safety pins, a tape.
- **The clock** stands on the bedside table where a hand could reach it. You turn the real hand with your real hand. While you turn, the things you could reach light up: not tiles but **shapes stitched in white thread on the wall and shelves, where they would stand**; the rare ones carry a small label with the odds.
- **Time in the dream:** a small alarm clock on a ribbon in the corner, readable at a glance. In the last 10 seconds it shakes, swells, hammers, and the whole sky swings with it.
- **What you can do:** a woven label sewn to the thing.
- **Home:** the thing takes its place; a label with its name is sewn on. `Best 1:30` on the clock face, the next mark as a red stitch on the dial. Sleep is a button you press like a button.

## Transitions
| From, to | What you see |
|---|---|
| Loading to title * | Closed eyes, lamplight through the lids. They open: your room. The title is stitched into the blanket on the bed |
| Falling asleep * | You pull the blanket over your head. Dark, warm, light through the weave. The weave comes closer, threads become ropes, seams become paths, and you sink slowly on your bed out of the sky onto the hills. No cut anywhere |
| One layer deeper | The seam under you opens. The land folds away like a turned down sheet and the next one rolls out from the horizon |
| Hiding | The fold is drawn over you: you look out through a slit, wool in front of the lens, its shadow passes |
| Tucked in * | The blanket comes from all sides, corner by corner, very gentle, until only your eyes look out. Then your own room, empty hands |
| The alarm * | The whole land is pulled up into one point like a cloth through a ring: into your hands. You sit upright in bed, holding it. A second of silence, then the thing begins to live |

## Rules for the interface and the transitions
- Every sign is a thing from this world, with thickness, edge, surface and a real shadow. No plain rounded rectangles, no grey see-through panels, no dimmed screen with a column of text. Show it on a real thing when it can be read there in half a second; otherwise on the screen in the same materials. Reading wins ([interface types, Game Developer](https://www.gamedeveloper.com/design/user-interface-design-in-video-games)).
- Five states for each piece: coming (about 250 ms, a little overshoot), resting (hardly alive), touched, pressed (answers in the same frame), going (about 150 ms). All can be interrupted without a jump. Each has a small sound.
- One family of letters with character for big words, one calm one for small text; nothing under 22 px at 1600x900. One accent colour per screen. As few words as possible, plain ones.
- No fade to black, no cut. The camera takes over from wherever it is, position and speed. Sound starts 0.1 to 0.2 s before the picture. Controls are never gone for more than 0.4 s, except in the moments marked *, which any key skips. No roll above 3 degrees.

## How we judge
Pictures from real play, transitions as a sheet of 12 frames, next to these:
- `E:\t3-worktrees\roblox-game-labs\carpet-mockups\games\dont-touch-the-carpet\mockups\1-title.jpg` and `5-bell.jpg` (light, one strong idea)
- `E:\t3-worktrees\roblox-game-labs\ngo-road\lab\out\best\nobody-got-on\paper-moon.jpg` and `paper-aisle.jpg` (a place you want to be in)
- `C:\Users\Stream\Projects\roblox-game-labs\docs\pictures\doppel-agents\1-title.jpg`, `dodgeblitz-arena\5-result.jpg`, `cloudwright\4-shipyard.jpg` (interface that belongs to its world)

A picture is good when it holds up beside them.
