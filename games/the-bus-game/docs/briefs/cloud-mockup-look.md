# Cloud job: the game gets the smooth look of the mock-ups

Public repository https://github.com/Xurify/roblox-game-labs, only `games/the-bus-game`. You work solo (no subagents) on Linux without Roblox Studio. Nobody can answer: decide, and write the decision down.

**Start.** `git fetch origin`, make branch `feat/bus-mockup-look` from `origin/test/bus-all-together`. Setup: `bash scripts/cloud-setup.sh the-bus-game` from the root of the repository, then `export PATH="$HOME/.rokit/bin:$PATH"`. `bash games/the-bus-game/scripts/check.sh` has to pass before you begin (811 tests) and after every step. Read first: `CLAUDE.md`, and in `games/the-bus-game/docs`: `LESSONS.md`, `look.md` (above all "Mock-up and game", "Plaster, not plastic"), `model-check.md`, `contract.md`.

**What the owner wants** (25 December 2026): the game shall look like the pictures we made of the same models outside Roblox. Look at all six in `docs/pictures/look-target/` first: `corner-target` beside `corner-game`, `bus-target` beside `bus-game`, `kids-target` beside `kids-game`. The targets are drawn by our own code (`scripts/outside`), with the same shapes and colours. So the difference is surface and light, not the models.

**The whole game, not only the bus.** The owner, the same day: "you should fix the whole game. Don't worry about being able to open it in Studio with the Cloud if you are unable. You know more or less how things will look based off other Roblox code." So: every place, figure and thing a player can see, and you choose the finished look yourself from the documentation, the code and the pictures. It does not wait for photographs. The six pictures are the measure for style; the rest of the game follows the same rules. Tick this list in the pull request, with what was changed in each and what was left on purpose:
- [ ] the bus inside, outside, the boat floats, the submarine parts, the balloon, the upgrades, the Other Bus
- [ ] kids, crew, my own arms and paws, grown-ups, Marge, Lou, Arthur, Nikita, Lana and her family, the fakes and what they turn into
- [ ] things to hold and carry: cocoa, blankets, tools, cards, sweets, bags, toys, drawings
- [ ] the depot yard, the workshop and its floors, the gas stations, school, shelters, the dock, each home and stop
- [ ] roads and land: hill, low streets, river, sky, sea, under water, the town, trees, hills, houses, walls, fences, bridges
- [ ] troubles and dangers with their scenes, the storm and its bear, inside the bear, the sunny day
- [ ] title picture, stage screens and pictures in the menus, where they show the same models

**Measured on the driver's corner** (`python scripts/look_measure.py`; not the same moment and view, so read them as a direction):

| | mock-up | game |
|---|---|---|
| grain | 2 | 6 |
| nearly black | 6.4 % | 12.9 % |
| blown out | 0.1 % | 3.5 % |

**What one sees**
1. Every built-in material lays its own photo pattern over our painted colours. `Plaster` makes the cream ceiling and walls look like grey, stained concrete; `Wood` turns the counters into loud yellow veneer; `Fabric` lays a grid over the driver's seat, bags and cloth. The mock-up has none of it: flat painted colour, soft shading, matte.
2. Dark brown goes to black (seat backs, under the dashboard, the frames), yellow and lamps burn out. The mock-up keeps a readable brown in the shadow and never burns out.
3. The dashboard cupboards are grey slabs in the game and mahogany with a thin frame and a round knob in the mock-up. The counters are calm mahogany and warm caramel there, not yellow.
4. Outside the roof and the white of the bus are streaky like bare boards; the mock-up is smooth cream paint. Tree tops shine at the edges. Far houses and hills are flat single colours.

**Build, in this order**
1. **One place that decides the surface.** Today the material is named in dozens of files. Make `src/client/Kit/Surface.luau`: names for what a thing IS (paint, wood, floorboards, cloth, wool, leather, metal, glass, sweet, leaf, stone) and what each is made of. Everything built with `Kit/Mesh`, `Carve` and the bus files asks it. Floorboards, stone, roof tiles keep a pattern; painted wood, walls, ceilings, animals, coats and hats have none.
2. **Smooth and matte, in switchable versions.** You cannot see Roblox, and three guesses were wrong already (smooth plastic: hard white spots; a roughness map alone: new white spots; a full set of maps: the painted colours went white). So build the candidates behind one switch (`Surface.version`, an attribute on ReplicatedStorage, only read in Studio), so that a wrong choice is one word to change. Read the current Roblox documentation for each and link it in `look.md`:
   - A: the plaster of today, the reference;
   - B: the calmest built-in materials (`Rubber`, `Cardboard`, what else the documentation shows as nearly even);
   - C: `SurfaceAppearance` made in code with a colour map that lets the vertex colours through (check what `AlphaMode` `Overlay` with alpha 0 and `TintMask` do), an even relief and roughness near 1. `Road/Skins` shows how, maps of 16 pixels are enough. Keep one shared copy, not one for each part;
   - D: smooth plastic with `EnvironmentSpecularScale` 0 and lamps that make no spot (`SurfaceLight` or more and weaker lamps without shadows).
   You choose the default: the version that the documentation and the evidence above make most likely to be smooth, matte and true to the painted colours in every light. Write down why, how sure you are, and which one comes next if it is wrong. A must never be the default: it is what the owner saw and did not like. If the version you choose can fail while the game runs (memory, a refused picture), it falls back to B by itself.
3. **Light like the mock-up, on by default, with the old light behind the switch.** Inside: more even light from everywhere, weaker lamps, so that dark mahogany stays brown (goal: nearly black under 7 %, blown out under 0.5 %). Look at `Road/Look`, `Moments/Mood` (contrast 0.06), bloom, exposure, `Bus/Inside/init`. Outside the evening stays an evening: shadows and lit windows are liked. Storm, dive and `lost` keep their dark on purpose.
4. **Colours and shapes that differ from the mock-up**, for all versions: dashboard cupboards in mahogany with frame and knob, calm counters, cream roof and white bus without streaks, seat backs a step lighter. Compare with what the drawing code uses.
5. **Everything else on the list above**, place by place, one commit each. Give every place the same three things: surfaces from `Kit/Surface`, shadows that keep their colour, no burnt lamps.
6. **Outside:** tree tops matte, leaves in two or three soft tones, no shine at the edges. Near houses get painted boards, window frames and a tile rhythm in their vertex colours. Far hills get two or three soft tones by height instead of one flat colour. No party decoration, no new triangles beyond 5 % in a scene.
7. **One photo route that decides it all in one run:** `scripts/play/photos/looktarget.luau`. For every version: the driver's corner from the camera of `corner-target`, the bus from the camera of `bus-target`, the kids in a row, the aisle, a street with trees and houses. The same moment, passengers and hour for each, so that only the look differs. File names `<spot>-<version>`. Keep the whole run under about four minutes. A second route, `scripts/play/photos/lookall.luau`, takes one picture of each place on the list in the chosen version.

**8. Then the beauty pass.** The owner: "I want you to make the Roblox game look really really good." The mock-ups are the least it has to reach. When the list is done, go through every place once more as an art director, draw it with `scripts/outside` from where a player really stands, and name its three weakest things before you touch it. Repair those three, look again. What usually makes the difference:
- soft painted shading in the vertex colours: darker where things meet and stand on the ground, a lighter edge on top, a gentle run of colour over large areas. Nothing big in one single flat colour;
- one thing in each place that the eye goes to first, and calm around it. Three main colours a place, one small bright accent;
- depth: something near, the place itself, soft hills behind, each a step paler;
- warm lamps against a cool evening, light that falls out of windows onto the ground;
- a little quiet life: leaves, smoke, a curtain, grass that moves. No glitter;
- clean joins: nothing floats, nothing crosses, nothing flickers, no gap between a thing and the ground.
Most time belongs to what a player sees most: the inside of the bus, the kids' faces and clothes, my own paws, the first street, the depot and the workshop. Put before and after pictures of each place into the pull request.

**Rules.** `--!strict`. Never less visible quality for speed, but no waste: write down how much memory and how many parts each version costs. No asset ids, no uploads, no AI pictures. No change to rules, balance, words or sounds. Do not weaken a test. A spec holds the switch: every name has an answer in every version, and no file outside `Kit/Surface` names `Plaster`, `Fabric` or `Wood` any more (list the exceptions with a reason). Read every Roblox call twice: mistakes only show in Studio. Draw colours and shapes with `scripts/outside`, lay the pictures beside the targets, look yourself, at least three rounds. Last pictures into `docs/pictures/look-target/`.

**Everything happens in the cloud.** The owner does not want this work on their own computer: no Studio run, no long tests there. So before you hand over: merge the newest `origin/test/bus-all-together` into your branch, run the whole `check.sh` on the result and put its last lines into the pull request. Then review your own whole diff once more as a stranger would: Roblox calls that can fail, waits without a limit, parts made in every frame, memory. The photo routes are only prepared, nobody runs them for you.

**Hand over.** After each step a conventional commit ending with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`, and push. At the end a draft pull request into `test/bus-all-together`, its text ending with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`: what is built, how to take the pictures, what is still a guess. Never merge. Never touch another branch or another game. Do not claim that something looks right in Roblox: nobody has seen it yet.
