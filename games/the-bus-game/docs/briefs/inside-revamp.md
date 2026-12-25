# Brief for the cloud job: the new inside of the bus, a hatch one can use, a lever one understands

Branch `feat/bus-inside-revamp`. Pictures of what is wanted: `docs/pictures/revamp/`. The owner said yes to all of it on 2026-12-25.

## 1. The passenger part
- Walls: dark wood panels with one thin gold line instead of the plain orange wall. Curtains cream. A small flat round reading light at every window. Soft light along both upper edges, where wall and ceiling meet.
- That light gets a little warmer when all kids are content, slowly, never as a signal that jumps.
- Leather of the seats: **green**, `Color3.fromRGB(46, 112, 92)`, one line in `Inside/Benches.luau`. Check the darker tones and the piping beside it.
- Few real lights: the engine pays for each one. Prefer glowing surfaces and at most a handful of lights without shadows. Count draws, lights and triangles before and after and put them in the pull request.
- The control panel (heating, lights) has to keep working on these lights: a dark row stays dark.
- Everything that hangs or lies there still fits: drawings, gifts, shelves, curtains, drying rack, drawing box, the clamps for the windows.

## 2. The hatch at the back
Today it opens only by itself when a late friend is pulled aboard. Make it something to do.
- **A kid has missed the bus** and runs after it. Turn the wheel (hold), the hatch opens, throw the rope, pull. One alone pulls slowly, two pull fast (`what-connects.md`). Too slow: the kid stays behind, waits at the next stop, a bit sad. It never costs the run.
- About once in three or four trips, from trip 4 on, never together with a danger, a chase, the big storm or a trip under water or in the air. The player starts it; a knock and a call from behind say that it is there.
- Left open: wind and rain come in, the last row gets cold, papers fly. A fake may open it as its mischief.
- **Under water** kids who live there leave through it (fish kids, and Lana with her bowl): the hatch is a lock with two doors (`BusPlan.BACK_LOCK`), a gurgle, bubbles. At a house with a round pocket of air the front door may stay as it is if both would take too much; decide and say so.
- Bots use it with human times. Compare simulated crews before and after: careful crews stay the same.

## 3. The lever beside the driver
The owner: "I have no idea what these controls are, or even what they are used for. The black one especially seems odd."
- Take the black board away. A low wooden chest with a slot, the lever in it, and three small carved toys: bus, boat, submarine. The lever points at the one that is on, a small lamp shines at it. Sketch: `scripts/outside/ideas/lever.luau`, picture `toys-lever.jpg`.
- Leave room for a fourth toy, a blimp. The job "blimp" adds it: give it one table to add a line to.
- Until the water comes for the first time a cloth lies over it. When it is needed, somebody pulls the cloth off, once.

## Rules for this job
Only `games/the-bus-game`. Work solo, no subagents, on Linux without Roblox Studio. Nobody can answer, so decide, and write down what you decided and why. Setup: `bash scripts/cloud-setup.sh the-bus-game` (on `ci/cloud-checks` if missing; do not commit it), `export PATH="$HOME/.rokit/bin:$PATH"`. Start from the newest `origin/test/bus-all-together`; it already holds every feature. Another job may still repair the balance there: fetch and merge it again before you finish. Read first: `CLAUDE.md`, `docs/LESSONS.md`, and from this branch (`docs/bus-checklist`) `docs/CHECKLIST.md`, `docs/vehicles.md`; then `contract.md`, `look.md`, `copy.md`, `what-connects.md`.

Three more jobs run beside yours (inside of the bus, blimp, start of the game, picture faults). Stay in your own files, make edits in shared ones small, and list the shared files you touched in the pull request.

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
