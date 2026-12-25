# Brief for the cloud job: the start of the game. Stage screen, almost no waiting, the depot as a lobby

Branch `feat/bus-start`. Three parts, in this order; push after each one.

## 1. The stage screen
The owner about the postcards: "We should improve and revamp the look of this screen", and about the first drawing: "a great start, but we can make it much much better". This is the second one. Wanted: `docs/pictures/start/stage-*.jpg` (desktop, all five chosen in turn, and a phone). Source: `scripts/outside/ideas/{town.html,town.luau,town.mjs,views.json,stage.html,stage.mjs}`. Every house, lamp, kid and bus in it is **our own model**.
- Five tall pictures side by side fill the **whole** screen, nothing of the title shines through. One town seen five times: dry, flooded, under water, in the sky, and all four above each other. The chosen one is wide, the bus stands slantwise; the others are narrow, the bus comes straight at you. When a picture is chosen it opens softly, about a third of a second.
- **It must look like these pictures:** real shadows, evening light, haze, reflection. A `ViewportFrame` has no shadows and no haze, so do not build it from five of those. The finished pictures lie in `docs/pictures/start/panels/<stage>-{wide,slim,phone}.jpg` (0 bus, 1 boat, 2 submarine, 3 blimp, 4 all). They are drawings of our own models, not photos and not AI. Without an asset id they can travel in our code: make them small enough (540 x 660 is plenty), pack them, and write them into an `EditableImage` when the game starts. Read `EncodingService` (Zstd) and `EditableImage` in the documentation, mind the limits for memory and for the length of a script, load the open picture first. Keep the place where a picture comes from in **one** small function, so that uploaded pictures can take over with one line if the owner allows that later. Measure size and count; if it cannot work, say why and what you did instead.
- Life without cost: the open picture drifts very slowly; bubbles, light on the water, a cloud as plain frames over it. No blinking. Quiet when motion is turned off.
- Click, touch, arrow keys and gamepad choose; the furthest open stage is chosen at the start.
- Small print over the name: "Trips 6 to 10". The best trip of this crew stands there too, when there is one: "Best: trip 8".
- Locked ones are grey, with a lock and "Finish trip 10".
- Names: Bus, Boat, Submarine, Blimp, All of them. Lines: "The streets are dry. Bring the kids home." / "The streets are flooded. Plug the leaks." / "The houses are under water. Shut every window." / "The houses are in the sky. Keep the burner lit." / "Every trip has a surprise."
- Phone: thumbs, safe edges, letters large enough. Transitions soft and quick, calm when the player has turned motion off.

## 2. Almost no waiting
The owner: "make sure the game loads almost instantly". Measured in our lab: 12.8 to 14.2 s until the title. The time goes into carving and baking hundreds of meshes (100 to 400 ms for each bake, at most 4 open at once, see `decisions.md`, "start-up speed").
- **The title and its buttons work within a second or two.** They stand over a drawn evening picture that looks finished by itself; the real world is built behind it and takes its place softly when it is whole. No bar, no percent, no black screen, no pop of half a town.
- Put what is shown first into `ReplicatedFirst` if that is quicker; read the documentation on loading screens.
- If somebody presses Drive before the bus is ready: go on with something that is worth looking at and short (for example the walk through the depot at the kerb, or the coats), never a frozen screen. Say what you chose.
- Order: what the first minute shows comes first, everything else later. Bake fewer and larger pieces, share what is equal, nothing twice. Go through the start mark by mark (`start-up:` line) and list pieces before and after. Never fewer or poorer things in the final picture.
- You cannot measure seconds without Studio. Count pieces and triangles before the title and before Drive, and leave marks so that we can measure on a PC. Uploading finished meshes is **not** part of this job.

## 3. The depot is the lobby
The owner asked for a lobby as other games have one. **A bus is the group.**
- Players arrive in the evening at the bus depot: a yard with lamps, a few of our buses in a row with doors open and warm light, benches, Lou's workshop door, a board with the town. It is cheap to build (one bus, copied) and small.
- Step into a bus: over its door stands 1 / 4. Whoever is first may shut the door for friends only. Everybody sits down, or the one at the wheel drives off: the group goes to a server of its own (`TeleportService:TeleportAsync` with a reserved server, same place) and comes out in its bus on the title road or the first trip. Stage: chosen by the one at the wheel among what the group has open.
- **Alone, at once:** Drive on the title starts alone with one press, no lobby in between. The second button is "With others".
- Roblox parties and friends stay together. An invite button uses the window of Roblox (`SocialService`).
- Everything that can fail is caught: teleport refused, somebody leaves, server full. Then the group stays in the depot and can try again.
- In Studio and in a place that is not published there is no teleport: there the bus simply starts on the same server, so that everything can be tested. F2 gets buttons for a full bus, a refused teleport and three strangers.
- The rules (who is in which bus, when it leaves, who chooses) are a pure module with specs. A trip that is under way is never joined by strangers, only by friends of somebody on board.

## Rules for this job
Only `games/the-bus-game`. Work solo, no subagents, on Linux without Roblox Studio. Nobody can answer, so decide, and write down what you decided and why. Setup: `bash scripts/cloud-setup.sh the-bus-game` (on `ci/cloud-checks` if missing; do not commit it), `export PATH="$HOME/.rokit/bin:$PATH"`. Start from the newest `origin/test/bus-all-together`; it already holds every feature. Another job may still repair the balance there: fetch and merge it again before you finish. Read first: `CLAUDE.md`, `docs/LESSONS.md`, and from this branch (`docs/bus-checklist`) `docs/CHECKLIST.md`, `docs/vehicles.md`; then `contract.md`, `look.md`, `copy.md`, `what-connects.md`.

More jobs run beside yours (inside of the bus, blimp, endless trips, picture faults). Stay in your own files, make edits in shared ones small, and list the shared files you touched in the pull request.

- `--!strict`; rules in `src/shared/Sim` without Roblox globals; numbers in `Tune`; the server decides and checks every request. Read every Roblox call twice in the documentation, give every lookup a safe answer.
- Desktop first, touch (56 px), keyboard and gamepad all work. On-screen text only the usual short button words, plain, nothing that sounds written by a machine. Captions stay off.
- No asset ids, no AI pictures or sounds. No loss of quality or frame rate.
- **Never:** brass, bulbs, enamel, floating things, paws as decoration, party or Christmas decoration, thin handwriting, scaly or human faces, teeth, loud constant sounds, the word "alien" on screen (it is "fake").
- **The owner loves the outside of the bus and the driver's corner. Do not change them,** except where this brief says so.
- `scripts/check.sh` must pass; only `lint` may fail because selene cannot download its list there, then say so. It now needs more than two minutes: give it time. Do not weaken tests, bots or numbers to get it green. Every new rule gets a spec that you have seen fail without the rule.
- Every new thing gets a button in the tester panel (F2).
- Look at your work without Studio: `scripts/outside` and `scripts/outside/ideas` on this branch draw our real models. Three rounds: look closely, write down what is wrong, repair. Arms joined to shoulders, nothing goes through anything. Pictures into `docs/pictures/<your subject>/`.
- A dated entry in the matching `docs/decisions-*.md`: decided by the owner, decided by you, built.
- Push after every step. Conventional commits that end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Open a DRAFT pull request against `test/bus-all-together` in plain English: what a player sees, pictures, what to look at in Studio with the button that shows it, what is missing and what nobody has seen. The body ends with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`. Merge no pull request. No personal details of the owner anywhere.
