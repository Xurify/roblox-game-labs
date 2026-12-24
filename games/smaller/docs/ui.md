# Interface and transitions: how it is built

Look and rules: [look.md](look.md). This page tells where things are and how to change them.

## Pieces
Every piece is painted in code and is a picture in memory (EditableImage). No Studio is needed to look at them:

`bash lab/art.sh [piece ...]` paints them into `lab/out/art/_page.jpg` in about 5 seconds.

| File in `src/client/Ui` | What |
|---|---|
| `Draw` | the brush: shapes with an edge, paper, ink, cloth, wood, thread, shadow. No Roblox in it |
| `Art` | every piece: label of the matchbox, tags, tape measure, stamps, name tape, pin, needle, match, buttons, bow, postmark, pattern paper, 13 small drawings |
| `Glyphs` | outlines of the letters, so that the title and the postmark are printed with worn ink. Made by `lab/glyphs.py` |
| `Paper` | turns pieces into pictures and hands them out, the two fonts, the colours |
| `Live`, `Spring`, `Thread` | the five states of a piece, springs, strings |
| `Hud`, `Settings` | what is on the screen |

| File in `src/client/Moments` | What |
|---|---|
| `Spots` | **every place the camera rides through, in one file.** If the town or the room is built differently, change this |
| `Rail` | the ride: takes over with place and speed, hands over to the camera behind you without a jump |
| `Moments` | when what happens |
| `Box` | the matchbox of cardboard: title (you look through it into the town) and end (cotton wool, what you brought) |
| `Lamps` | puts out every light in a folder and lights them again from near to far, whoever built them |
| `Hoist`, `Swell` | your thing on threads, the breath of the room while you shrink |
| `Paw` | the cat's paw over the lens: painted fur (`pawPalm`, `pawToe`) on the screen. Real parts looked like plastic so near |
| `Splinters` | broken wood, wool and blowing dust in the wall behind the little door |

## Fonts
Nine of Roblox's own fonts on our own signs: [pictures/fonts.jpg](pictures/fonts.jpg).
- **Denk One** for signs, numbers and the title. It comes from wooden poster type, so it fits a matchbox label; it is narrow, so words fit on tags; and it is the only one of the nine that stays easy to read at 22 px on the woven tape. Grenze Gotisch looks more special but `T` and `P` are hard to read for a child. Luckiest Guy and Fredoka One look like every other Roblox game. Roman Antique, Fondamento, Balthazar are too thin on cloth. Special Elite says "detective".
- **Merriweather Bold** for the few small lines.

## What the look builder must keep
- `TownLook`: `folder`, `show`, `welcome(on, at?)` (with a place: empty hands, the town meets you there, `Spots.Meet`), `place`, `bring`, and the field `flying` with `model`, `from`, `to`, `s0`, `s1`, `t`. `Hoist` holds `flying.t` at 0, moves the model itself on its threads, and lets the town finish at the end (new house, jumping).
- Lights that change their own `Brightness` every frame would fight with `Lamps` for the two seconds in which the town lights up.
- `Things.make`, `Things.tall`, `Things.scale` for the matchbox.

## Proof that nothing jumps
`tests/rides.spec.luau` flies every ride at 240 pictures a second, also hurried, and fails when the speed jumps, the camera spins, tilts or goes through a solid box of `Room`. `ROUTE=ui` with the word `clear` lists what the built world has in the way (log line `THROUGH`).

## Looking at one moment only
`ROUTE=ui bash lab/go.sh ui "title play film" 60`. Words: `title open play hud take swell caught menu door empty late keep again`, with `film` as sheets of twelve pictures and `thumbs` for the layout of a small phone with its buttons (tester panel: Small phone). The log has a line `CAMERA` for each ride: longest step against its neighbours, change of speed, turning, roll.
