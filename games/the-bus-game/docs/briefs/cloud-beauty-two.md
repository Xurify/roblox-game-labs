# Cloud job: tartans back, and the places the first look job did not reach

Public repository https://github.com/Xurify/roblox-game-labs, only `games/the-bus-game`. You work solo (no subagents) on Linux without Roblox Studio. Nobody can answer: decide, and write the decision down.

**Start.** `git fetch origin`, make branch `feat/bus-beauty-two` from the newest `origin/feat/bus-mockup-look` (pull request 74; if that is merged already, from `origin/test/bus-all-together`). Setup: `bash scripts/cloud-setup.sh the-bus-game` from the root of the repository, then `export PATH="$HOME/.rokit/bin:$PATH"`. Read `CLAUDE.md`, `docs/briefs/cloud-mockup-look.md` (its rules hold here too, above all part 8 and "Rules"), `docs/look.md` from "One place for every surface", `docs/LESSONS.md`. Then look at the pictures in `docs/pictures/look-target/`.

**The owner** (25 December 2026): "I want you to make the Roblox game look really really good", and "fix the whole game". Dislikes: glossy blobs, blotchy or noisy surfaces, floating things, empty covers, too much wood, party decoration, Christmas look, uncanny or human faces, teeth, white in the eyes. Loves: handmade things with character, the outside of the bus, calm warm light.

## 1. Tartans and patterns that belong to a character
The first job switched off everything `Surface.woven()` guards. That was right for knit and cloth grain, wrong for patterns someone designed: the plaid coats of the kids, Marge's skirt, Arthur's dressing gown, and whatever else you find behind the 13 places that ask it (`git grep -n "woven()" src`). Go through all of them and split: grain stays off, design comes back, as flat clean painted colour without threads or relief, matte like the rest. It has to work together with skin C (`Kit/Surface`), which is itself a `SurfaceAppearance`: a shape cannot wear two. Vertex colours on a shape with enough points, or the pattern as the colour map of its own matte skin, whichever stays sharp at the distance a player sees it from. A spec holds it: each figure that is designed with a tartan has one in versions B, C and D.

## 2. Places nobody looked at
Draw each with `scripts/outside` from where a player really stands, write down its three weakest things, repair them, draw again:
- [ ] the depot yard first: it is where everyone begins, and it is bare ground with things spread on it. Ground with life (worn tracks to the gate, grass at the edges, puddle, stones), one thing the eye goes to, something near and something far
- [ ] the first street and the low streets: the last pictures changed little
- [ ] the dock and the sea by day and evening, the drowned town and under water
- [ ] each home at its stop, school, shelters, gas stations
- [ ] the bus with floats, with submarine parts, with balloon, every upgrade, the Other Bus
- [ ] Lana and her family, Nikita, the crew, every fake and what it turns into
- [ ] every trouble and danger, the storm and its bear, inside the bear, the sunny day
- [ ] tree crowns, still dark underneath
- [ ] things in the hand and the kids' own things
Order by how long a player looks at it. A place that is good already: say so and leave it. The outside of the bus and the driver's corner are liked: no new design there.

## 3. Two safety checks on the first job
- Version C is about 75 % sure. Read `Kit/Surface.luau` as a stranger, look for anything that would make it white, black or shiny in Roblox, and check it against the current documentation. If you find a real reason against C, change the default to B and write why.
- Everything Roblox-specific in the diff of pull request 74: calls that can fail, waits without a limit, work in every frame.

**Rules.** As in the first brief: `--!strict`, no asset ids, no uploads, no AI pictures, no change to rules, balance, words or sounds, no weaker test, at most 5 % more triangles in a scene, write down memory and parts. Everything in the cloud, nothing for the owner's computer.

**Hand over.** One commit for each place, conventional, ending with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`; push after each. Before the end merge the newest `origin/test/bus-all-together`, run the whole `check.sh` on the result and put its last lines into a draft pull request into `test/bus-all-together`, with before and after pictures of every place (files in `docs/pictures/look-target/`), what was left on purpose and what is still a guess. Its text ends with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`. Never merge, never touch another branch or another game. Do not claim that something looks right in Roblox: nobody has seen it yet.
