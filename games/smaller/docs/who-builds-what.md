# Who builds what (from the lead, 2026-12-23, 17:25)

This is newer than your prompt. Where they differ, this page wins. The owner said today: these games have to look really, really beautiful, "the graphics and the UI especially need to be really really nice", "as well as the transitions".

**Rules builder:** nothing here is for you. Finish your part.

**Look builder:** your part is now THE WORLD only, following `look.md` (it wins on everything you see and hear).
- Yours: places, light, air, weather, figures and how they move, things, hands and what they hold, the sounds of the world.
- Not yours: the screen code (Hud, Ui, title, result, camera moments). Another builder makes the interface and every transition in a worktree of its own afterwards. Keep what is there working, do not polish it.
- Commit after every finished piece, so that others can take over from any commit.
- Begin with ONE picture, the most important place of the game, and get that next to the reference pictures at the end of `look.md` before you spread out. Look at your pictures at full size.
- Use `export LAB_STUDIOS=6` instead of 3. The PC has room again.
- One copy of `Kit/Mesh.luau` for the whole game: the engine allows about eight open EditableMeshes, and figures come out without a body with only a warning.

**You may copy from here into your own folder (never edit there):**
- `E:\t3-worktrees\roblox-game-labs\closed-cockpit\games\scrap-titans\src\client\Kit\Craft.luau` (rounded, painted sculpts), `Scene\Valley.luau` (trees, grass, hills, clouds, water)
- `E:\t3-worktrees\roblox-game-labs\carpet-mockups\games\dont-touch-the-carpet\src\client\Weave.luau` (painted pictures: wood, brass, velvet, woven patterns, lettering), `Props.luau` (sofas, armchairs, lamps, tables, cupboards, chandelier), `Hall.luau`, `Looks.luau` (light)
- `E:\t3-worktrees\roblox-game-labs\the-way-you-came\games\the-way-you-came\src\client\House\Carve.luau` (furniture, curtains, books, plants), `Figure.luau` (knitted dolls)
- `E:\t3-worktrees\roblox-game-labs\ngo-folk\games\nobody-got-on\src\client\Folk\Carve.luau` and `Kinds` (charming creatures, cloth, fur, eyes)
- `E:\t3-worktrees\roblox-game-labs\ngo-road\games\nobody-got-on\src\client\Road\Town.luau` (crooked houses), `Weather.luau`; `Kit/Paint.luau` (pictures made in code)

**Tester:** stop after reading this and report that the interface is still missing. The lead starts the test again when it is in.
