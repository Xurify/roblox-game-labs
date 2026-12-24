# Notes

Pictures of a game that does not exist yet. Read `docs/idea.md` first, then `docs/look.md` and `docs/decisions.md`.

## Craft words

- **Floor is lava**: the furniture is safe, the floor is not.
- **Telegraph**: you see the bulge coming before it is there.
- **Lure**: you throw something and it goes there.
- **Wake**: the waves behind it show where it was and how fast it is.
- **Silhouette**: you know it by its outline, never by its face.
- **Push your luck**: home with what you have, or deeper for more.
- **Coyote time**: a jump still counts just after the edge. Needed for fair furniture, not built.
- **Pool of light**: a lamp marks what matters, the rest stays dark.
- **Bank**: what is in the lift is yours.
- **Rescue**: friends lift the edge and pull you out.

## What is here

- `src/shared/Sim/Swell.luau`: the shape of the bulge. Pure numbers, tested.
- `src/client/Carpet.luau`: the live carpet. Two meshes: the field and the rim with its tassels.
- `src/client/Weave.luau`: every pattern, painted in code when the scene opens.
- `src/client/Props.luau`, `Hall.luau`, `Lounge.luau`, `Corridor.luau`: furniture and rooms, sculpted in code.
- `src/client/Cast.luau`: posed Roblox figures. `Hud.luau`: the interface. `Scenes.luau`: the eight moments.
- `src/client/Stage.luau`: a clock that can be stopped, for the pictures.

## What to know

- Roblox gives live pictures and live meshes 80 MB together (measured by us). So a scene keeps only the patterns it needs and builds two meshes at a time.
- A surface made in code only takes live pictures, not baked ones. Lamps, curtains and signs can use baked ones.
- The carpet must never go below 0.12 studs, or the floor shows through it.

## Next, if the owner says yes

1. Run the first room on a real phone and read the frame time. If that fails, try bones or a coarser carpet before anything else.
2. One room with jumping, one throw, one bulge that listens. No menu, no money, no floors.
3. Let somebody play it who has not been told anything.
