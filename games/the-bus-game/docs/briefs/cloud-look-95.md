# Cloud job: from 90 to 95 %, the three flaws one still sees

Public repository https://github.com/Xurify/roblox-game-labs, only `games/the-bus-game`. Work solo, on Linux, without Roblox Studio. Nobody can answer: decide, and write the decision down.

**Start.** `git fetch origin`, `git switch feat/bus-look-95` (this brief is on it). Setup from the root: `bash scripts/cloud-setup.sh the-bus-game`, then `export PATH="$HOME/.rokit/bin:$PATH"`. Read `CLAUDE.md`, `docs/look.md` (all of it: it says what was tried and failed), `docs/LESSONS.md`. Look at the six pictures in `docs/pictures/look-95/`: they are real photographs from Roblox, taken on 25 December 2026, and at the goal in `docs/pictures/look-target/*-target.jpg`.

**The owner** wants the game to look 95 % as good as the mock-ups. Dislikes: glossy blobs, blotchy or noisy surfaces, floating things, too much wood, party or Christmas look, uncanny faces. Loves handmade things, the outside of the bus and the driver's corner: do not touch those two.

Exactly three flaws, in this order. Finish one before the next.

## 1. The water breaks in two when the Lantern Fish comes
`1-water-band-*.jpg`: half the water is still turquoise while a hard black band stands in the middle, for some moments. `1-water-black.jpg`: afterwards all water is pure black, the hill and the plants stand in nothing.
- Cause we know: Roblox colours far fog from the painted sky and works a new sky in side by side over many frames (`Road/Look.luau`: `DEEP`, `INK`, `PLUNGE`; `Dangers/LanternFish.luau` calls `Look.under(Look.wet, ink)`).
- Wanted: no band at any moment, on the way into the dark and on the way out. Find a way that does not depend on the sky being swapped at that time (for example fewer steps of the sky, a fog near enough that the sky is not seen, one sky for wet and dark). Say why your way must work, with the documentation, and measure what can be measured with a spec.
- Wanted: deep dark blue-green, never pure black. One still sees the outline of the hill, plants and the bus, and the fish with its lantern stays the brightest thing. The game rule (lights off, windows shut) must stay as readable as now.
- Do not make the crew green: the note on `PLUNGE` in `docs/look.md` says where that begins.

## 2. In the storm the trees by the road are black posts
`2-storm-trees*.jpg`: trunks nearly black and straight, crowns nearly black underneath. In the mock-ups the darkest wood is still plum or brown.
- Trunks: lighter in the shade, a cool plum side and a warmer side, a foot that widens into roots, a slight bend, a few broad flat strokes of bark. No noise, no grain.
- Look for every place that darkens in the storm (`Sim/SoftLight`, `Road/Look`, `Moments/Mood`, `Storm`) before you change a colour: the cause may be the light and not the wood. The storm must still feel dark and the kids' faces stay readable.

## 3. Trees close to the road are balls that shine
`3-street.jpg`: from near, the yellow poplar is a heap of large smooth balls. It is the nearest thing to the camera on many roads.
- Crowns that read as leaves from 8 studs and as one soft shape from 80: an uneven edge of leaf clusters, three soft tones (`Kit/Leaf`), matt. Earlier faults: single light leaves look like crumbs, dark underside, leaves pointing in all directions like a thistle.
- All kinds of tree, all lands (`Road/Hill/Green`, `Places/Kit/Yard`, `Depot/Ground`, `Trouble/Tree`, and whatever else you find with `git grep`). List what you checked.

## How to judge
Draw with `scripts/outside` from where a player stands (near, middle, far), in evening light and in the storm, before and after, at least three rounds for 2 and 3. Lay each beside its goal. Water and fog cannot be drawn there: say so and do not guess a picture.

Write a route `scripts/play/photos/look95.luau` that photographs all three in Studio in less than four minutes: the way into the dark every half second, the dark, the way out, the storm among trees, a tree at 8 and at 80 studs. Do not run it: that needs Studio. Useful: `P.ask("meet", "lanternfish")`, then `task.wait(4); P.aboard(true); P.drive(60)`; `P.ask("lead", 0.1)` for the storm.

**Rules.** `--!strict`, no asset ids, no uploads, no AI pictures, no change to rules, balance, words or sounds, no weaker test, at most 5 % more triangles in a scene and no more parts per tree. Write down triangles and memory before and after. Update `docs/look.md` in the same commit as each change.

**Hand over.** One commit for each flaw, conventional, ending with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`; push after each, only to `feat/bus-look-95`. At the end merge the newest `origin/test/bus-all-together`, run the whole `bash scripts/check.sh` and open a **draft** pull request into `test/bus-all-together` with before and after pictures, the last lines of the check, and what is still a guess. Its text ends with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`. Never merge, never touch another branch or game. Do not claim that anything looks right in Roblox: nobody has seen it yet.
