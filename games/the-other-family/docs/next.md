# For the next builder: the look

Replace `src/client/Look/` and nothing else. The rules never look at a part, a colour or a light.

| Module | What the rest needs from it |
|---|---|
| `Look/World` | `World.new(season)`, `World.Origin`, `:at(x, z, height)`, `.props[id]`, `:paint(season)`, `:reset(things, moved, season)`, `:wake(id)`, `:step(dt)`, `:print`, `:breath`, `:front(0..1)` opens the front wall like a stage, `:merge(from, 0..1)` lets the other season flow through the house, `World.set(cell, ...)` one room for the replay |
| `Look/Things` | `Things.build(def, parent, foot, season)` gives a prop: `set(on, instant?)`, `pulse()`, `place(CFrame)`, `step(dt)`, `shed(family)` (leaves or snow fall off when the others touched it), `season(1 or 2)`, `middle()`. One builder per model name |
| `Look/Folk` | `Folk.new(name, family, parent)`: `place`, `light`, `jump`, `fade`, `destroy` |
| `Look/Lantern` | `Lantern.new(season, parent, mine?)`: `place`, `on`, `fall`, `destroy`, `.cf` |
| `Look/Season` | `set`, `merge`, `fright(0..1)`, `dark(on)` |
| `Look/Paint` | all colours; `Paint.Rooms[cell]` |

## Where things stand
All sizes and places are in `Sim/House.luau`: cells, openings, things, furniture, boards, windows. Move something there and the walls, the bots and the specs follow. Things that nobody can use may be added freely in `Look/World`, as long as they are flat on a wall or listed in `House.furniture` (then people walk round them). Keep the front of the rooms (small z) low or empty: at the end the front wall opens and tall furniture there shows its back.

## Rules the look must keep
- Rooms stay readable from the door: a thing you can use must stand out, and the lanterns of the others must be the brightest cold (or warm) spots on your side.
- The thing in reach has a cream outline; it turns gold when one of the others looks at it. Do not use gold outlines for anything else.
- Never show the other family before the end. There is nothing to show either: the client does not know where they are.
- Doors turn to glass when they swing into your face (`peek` in Main.client).

## Not good yet
- The whole house is plain blocks. People are block dolls. The lantern in your hand is a plain box.
- `docs/sounds.md`: 30 sounds are new and nobody has listened to them.
- "All of them outside at once" is built and tested, but it never happened in simulated rounds.
- A thread as a trap for finding them (from the plan) is not built. Flour and the bell are.
