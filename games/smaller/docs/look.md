# Look, interface and transitions

The owner on 2026-12-23: these games have to be really, really beautiful and well designed, above all the graphics, the interface and the transitions, or players will not stay.

## Seen in the pictures of the plain version
- The room is a red box with a few blocks in it. Large bare walls, a bare floor. The tree is stacked green discs.
- When you are small the place does not become larger, only emptier. Nothing shows that you are 6 cm tall.
- The tiny town, the reason to play, is three toy houses on an empty yard in the dark. It has to be the most beautiful place in the game.
- The result is a dark panel with a large `0`. The first thing the game says to a new player is that they have nothing.

## One idea: the same room, first cosy, then a country
- **The room when you are big:** a winter evening. Fire, a tall lit tree, a knitted blanket over an armchair, a cat asleep, a toy train on its round, books, slippers, a tea tray, snow at the window. Everything old, round, repaired, loved. Low warm light and long shadows. You want to stay.
- **The same room when you are small:** nothing is swapped, you come closer. Wood grain is a dry river bed. The rug is a meadow of loops you wade through. Crumbs are boulders, a dropped button a pond, a pencil a fallen tree. Under the sofa lies a cave with dust animals and one shaft of light. The lights of the tree are coloured moons. **Air makes size:** the farther a thing, the bluer and paler, as with mountains; near things blur a little; dust is large and slow and drifts in the light. The fire is a sunset behind the armchair.
- **Things that seemed soft get a voice:** clock, cat, fire, floorboards, deeper and wider the smaller you are.
- **The tiny town behind the wall:** a narrow, high street between the beams, lit by one string of warm lights from wall to wall. Houses of matchboxes, thimbles, tins, books, a cotton reel tower, a teacup as a fountain, postage stamps as posters, clothes pegs as fences, a watch as the town clock, buttons as paving, washing on a thread. Windows glow. Smoke. A small crowd in odd hats made of acorns and bottle tops. Layer behind layer, up to a dark beam with a nail like a tower. Even the empty first town has to make you say oh. Every thing you bring gets a place that was waiting for it: the lamp lights the square, the snow globe is the mountain, the music box is the theatre.
- **The hero:** a small person with a red jumper and a cap is good. Make them charming from behind: walk, run, look up, carry with effort, hair and scarf that move.

## Interface: out of the sewing drawer
Paper tape measure, luggage tags on string, stamps, matchbox labels, buttons.
- **How big you are:** a paper tape measure runs down the side of the picture with a small pin at your height. It really slides. No number in a pill.
- **What you can prepare:** a tag tied to the thing with string, with a small drawing. When it is done the string is a bow.
- **What you carry** is seen in your hands, nowhere else.
- **The end is a matchbox:** it slides open, inside, on cotton wool, lies what you brought, with a stamp and the name of the town. Nothing brought: the townspeople still wave, and you get the matchbox of what is new on the shelf. Never a large zero.
- **Keep one thing prepared:** two tags, you tie one.

## Transitions
| From, to | What you see |
|---|---|
| Loading to title * | A match is struck, and by its light you see a matchbox: the title is its label. The box slides open and inside is the lit town |
| Title to playing * | From the town out through the little door, along the floor, and up, up, until you stand in the room as a big person |
| Taking the thing | Warm glow, a deep breath, and the first centimetre: the ceiling moves away |
| Shrinking | Never a jump. Every 20 seconds or so a swell: a low note, the room pulls back, new detail grows out of the floor |
| Caught by the cat | A paw closes over the lens, fur, purring, dark, then light between the toes |
| Through the little door * | Splinters, dark, a draught, dust; then the string of lights, one after the other, and the town looks up |
| The end * | Your thing is pulled up with threads and tackle, stands, everybody is still, and it starts to shine |
| Again * | **One single movement backwards:** out of the town, through the wall, over the floor, past the cat, until the whole room fits in the picture and you are big again in front of the shelf |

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
