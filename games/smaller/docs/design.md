# Thimble Town

**In one sentence:** you are shrinking; grab something while you are big and carry it to the tiny town behind the wall.

## One evening
1. **Big (156 cm, the first 45 s after you took it).** A living room at night. Four things on the shelf light up; take one. From that moment you shrink. Around you five things can be prepared:
   - **Drawers** and **Ruler**: open the chest as stairs, lay the ruler to the window sill. Together: the way high up.
   - **Wagon** and **Switch**: hang the wagon on the toy train, set the points. Together: a ride.
   - **Biscuit**: crumbs draw the dust animals out of the wall behind the sofa. Alone: the way inside the wall.
   - Also: pet the sleeping cat (it wakes later), or drink the cup (you shrink at once).
2. **Shrinking (45 to 95 s).** Nothing is swapped. The carpet becomes a meadow, the hall a desert of tiles.
3. **Small (6 cm).** Lights show your way. A one-way cat flap closes the hall, so the ways you opened are the only good ones. Dangers: the cat (you hear its bell, it ducks for 1.3 s, a red circle shows where it will land; turn or stop when the circle stands still and it misses), the draught, the robot vacuum.
4. **Caught:** the cat carries the thing to its basket. Go and get it. You lose time, never the evening.
5. **The little door** only lets a thumb through. Whoever stands in it is safe. The town comes running and puts your thing up for good.
6. **End:** what you brought, the number of things in the town, what is new on the shelf, one preparation to keep for next time, **Again**.

Without any preparation you can still slip through the flap behind the cat. That works in about one evening of six.

## The first evenings
In the very first one the wagon is already on the train: one pull of the red lever is a whole way, and it is the ride. The cat ducks longer before it jumps and naps a minute longer after a theft, the door stays open a minute longer. The second evening gets half of that, the third nothing.

## Why again
The town grows by what you carried. Something new stands on the shelf after the 1st, 2nd, 3rd, 4th and 5th thing. The way that brought you home is closed next evening (the wagon, the ruler or the biscuit is not there), unless you kept it. So you need another one every time or two. The heavy clock is slow and needs a good way.

## Together (2 to 4)
One of you stays big up to 55 s longer: whoever pressed Play second, later by lot. The big one can lift the small ones, set them on the chest or at the flap, and pet the cat until it lies down. Friends can come in at any time and still get a whole way down.

## Where things are
| What | File |
|---|---|
| Rules: sizes, body, room, cat, train, evening, town, save | `src/shared/Sim/*` (no Roblox in them) |
| World: one list of solid boxes, for walking and for drawing | `src/shared/Sim/Room.luau` |
| Look: colours, things, people, house, toys, lights, town, air | `src/client/Look, Things, Figure, House, Toys, Trail, TownLook, Air` |
| Screen and words | `src/client/Ui/*`, `Words` ([ui.md](ui.md)) |
| Every change from one state to another | `src/client/Moments/*` |
| Sounds | `src/client/Sound` |
| Putting it together | `src/client/Main.client`, `src/server/Main.server` |

The next builder can replace every look file. `House` must keep `new`, `prepared`, `reset`, `step` and `marks`; the others are described in the first lines of each file.
