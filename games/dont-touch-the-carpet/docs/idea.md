# Don't Touch the Carpet

Something big swims under the carpet of an old hotel. Stay on the furniture.

Status: pictures only. There is no game yet. Pictures: `mockups/`. Look: `docs/look.md`. Reasons: `docs/decisions.md`.

## The loop

1. You step out of the lift. The room is one big carpet with furniture on it.
2. You jump from sofa to table to wardrobe and grab what is worth money.
3. The thing feels every touch on the carpet and comes to that spot.
4. You throw something: it goes there, and the other way is free. But what you throw you cannot sell.
5. You bring your things to the lift and choose: home with the money, or one floor deeper.
6. Deeper there is more to find, and the thing is bigger.

## The first room

- A lounge of 96 by 76 studs, the carpet is 76 by 52. The lift is straight ahead, open and bright.
- You start on the sofa. The bulge circles between the furniture, so the first thing you see is why you should not step down.
- The table beside you is one easy jump away. A crown and a candlestick lie on the low table on the left.
- The vase on the pedestal is the first thing to throw. It breaks, the bulge shoots there, and the way to the lift is free.
- Wanted: first jump within 10 seconds, first thing in the lift within 2 minutes. That is a goal, nothing has measured it.

## With friends

- One to four players.
- Whoever is caught is pulled under and becomes a small bulge behind the big one.
- The others run to the edge, lift the carpet together and pull them out.
- Alone nobody can do that. Then you lose what you carry, never what you brought home.

## The bell

Pin a bell on its back and you hear where it is, also through walls. Every bell makes it a little faster.

## What is hard to build

1. **The carpet on a phone.** The carpet in the pictures is too slow for a game as it is: 31,044 triangles, about 18 ms for each new shape on a busy PC. A coarser one took 10 ms and still looked right. Nobody has tried a phone. That is the first thing to test, before any game rule. Numbers: `docs/decisions.md`.
2. **Everybody has to see the same bulge.** The server sends only where the nose is and has been, every player's own machine draws the shape. The idea fits, but it is not built.
3. **Jumping on furniture has to feel good.** Edges, near misses, moving trolleys. If you fall because of a sloppy edge it is unfair, not scary.
4. **New rooms.** Every room needs a way across that works, with one risky short cut. Rooms made by chance need a check that a way exists.
5. **Being pulled out.** The edge of the carpet has to be lifted by several players at once and look right.
6. **Weak phones lose the dark.** With low graphics Roblox drops the shadows and the room turns bright and flat (`mockups/extra-lowest-graphics.jpg`). It needs its own lights for that.
7. **Fear without a face.** You never see it. Sound has to do half of the work, and these pictures have none.

## What would make us drop it

- The carpet does not run smoothly on a normal phone, and a simpler version (fewer corners, or bones instead of live corners) loses the look.
- Test players do not throw anything within the first two minutes without being told. Then the heart of the game is not clear.
- After three rooms people say "I just wait until it is gone". Then it is a waiting game.
- It is only funny or only a jumping game. We want both: laughing with friends, and holding your breath.
- Somebody already has it. One web search on 2026-12-23 found no Roblox game with something under the carpet. The nearest is [DOORS](https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/DoorsRoblox), also a hotel, but there you hide in wardrobes and go through doors. One search is not a proof.
