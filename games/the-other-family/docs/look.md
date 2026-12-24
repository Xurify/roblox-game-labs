# Look, interface and transitions

The owner on 2026-12-23: these games have to be really, really beautiful and well designed, above all the graphics, the interface and the transitions, or players will not stay.

## Seen in the pictures of the plain version
- Walls, cupboards, doors and people are plain blocks of wood. The kitchen is a green and an orange plane.
- The house from outside is a flat brown front on bare earth.
- The end is a good idea in poor light: two seasons in one house. This is the picture to make great.
- White text over the picture, a yellow rectangle, thin rings: could be from any game.

## One idea: one doll's house, two seasons
Little Nightmares grew out of a doll's house you could turn and look into ([Game Developer](https://gamedeveloper.com/design/crafting-the-bizarre-off-kilter-gameworld-of-i-little-nightmares-i-)). Ours is an old storybook house whose front opens on hinges. In it live two families in the same rooms, one in autumn, one in snow.

- **The house:** tall, crooked, much loved. Nothing is at a right angle, door frames lean, stairs bend, the roof sags. Shingles, shutters, a porch, ivy; a tree that holds on to it.
- **Every room has one colour, one pattern and one thing you remember:** kitchen (tiles, copper pans, a green stove), parlour (wallpaper with big birds, piano, fireplace), hall (chequered floor, a grandfather clock with a face), nursery (stars on the ceiling, a rocking horse, blocks), bedroom (a high bed with curtains), study (books up to the roof), attic (trunks, a dress form, one round window). Real furniture with turned legs, cushions, cloths, crumbs, pictures of ancestors.
- **Autumn, your side:** honey, copper, plum. Low sun, then lamps. Leaves blow in under the door.
- **Snow, their side:** ice blue, silver, pine green, one red scarf. Frost on the inside of the panes, breath, snow light on the ceiling.
- **Light:** pools. A candle lights a table and leaves the corner alone. In each room the darkest spot is where something could move. Things you can use catch the light a little: nothing floats, nothing glows like neon.
- **The families:** like good wooden and cloth dolls with real clothes, faces with character, hair, shawls, a grandmother, a boy with a too large hat. They walk with weight. Their lantern swings.
- **A fright** has to look like something: the thing really jumps, dust falls, the candle ducks, all shadows in the room swing round.

## Interface: painted on wood and glass
- **The score is a small wooden picture of the house** at the top: each strong fright lights a window, honey for you, ice blue for them. You read it without counting.
- **Quiet before:** no thin ring. The thing itself: the outline is drawn round it like with a warm brush, and it is closed when it was quiet long enough. Gold when one of them looks. Only one word for what you do, on a small painted wooden tag with the key.
- **Your three nerves** are three candles in the corner; a fright blows one out.
- **The lantern in your hand** is beautiful, and it is the light of your picture.
- **The end:** a double picture frame, carved and gilded, the kind families stand on the piano: left what you did, right what they saw, under it a small brass plate with the number. That is the picture people share. Best and next mark on the plate. `Again` is the key in the front door.

## Transitions
| From, to | What you see |
|---|---|
| Loading to title * | Fog on a window pane, a hand wipes it: there is the house, half in autumn, half in snow. The title is painted on the board over the porch |
| Title to playing * | The front swings open on its hinges like a doll's house. All rooms alive. One movement into your room, down to your eyes, and it closes behind you |
| Into the dark, lantern off | The eye gets used to it over a second: colours go, edges in blue |
| You get a fright | Everything holds for a tenth of a second. The room breathes in. The candles duck. Your lantern falls and rolls |
| Out of the house and back | The door flies open, ten seconds in the leaves, the house from outside, then the door again |
| The end * | The clock strikes. One lamp after the other. The front opens, and **snow and leaves pour through the rooms into each other, room by room, and where they meet stands somebody**. Both families turn their heads. Silence. Somebody lifts a hand |
| To the double picture * | The camera goes to the piano, into the frame, and the two pictures begin to move |
| Again | The key turns, the front closes, the seasons have changed sides |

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
