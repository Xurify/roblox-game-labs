# Brief for the cloud job: trips without an end

Branch `feat/bus-endless`. The owner showed how another game does it (work shifts without a last one, a character who opens each new tool in the first shifts, one big event every five shifts, small stories that begin and end at certain shifts) and wrote: "I kinda like this concept that they do. How can we use and learn from this for our game?" We take the build of it, nothing of its content. Push after every part.

First look at what is there: trips already have no last one; one new thing a trip (`decisions-together.md`); the big storm and the boss on every fifth trip; surprises from trip 21 (`Sim/Twists.luau`); `data.best`. **Write a table of trips 1 to 60 as they are now** into your decisions entry, so that the holes can be seen. Repair those, do not build a second system beside it.

## 1. Something to look forward to, for ever
- **Every fifth trip is the big one, also on 25, 30, 35 and so on.** After 20 they take turns: the big storm with every vehicle in one trip; Marge rides along; the inspection by the boss; the second bus has broken down and its kids come over to us. Use what exists; at most one of these may be really new, and say which one.
- The crew sees it coming: on the board at the depot stand the next five trips as small signs, the big one larger. No text beyond a word or two.
- Between two big ones there is always a quiet trip, so that it goes up and down instead of only up.

## 2. Harder, but never only faster
- From trip 21 it gets harder in small steps that a crew can feel and learn: more to see through, less time, two things at once. It levels off where a very good crew of four still wins about half the trips. Nothing becomes unreadable, no crowd of effects.
- Bots prove it: trips 21, 30, 40, 60 for one player and for four; careless, normal, very good. Put the numbers into a table.

## 3. A person gives you each new thing
- Every tool or place that opens on trips 1 to 20 is handed over by somebody who belongs to it: Lou from the workshop the pump and the patches, June from the petrol station the thermos, Marge the list, the boss the stamp, and so on. Choose by who fits. They stand at the door, hold the thing out, you take it. One short line at most, under five seconds, it never stops the game, and it never comes twice for the same player.
- Never a window with an explanation.

## 4. Stories with a beginning and an end
- One table for all stories: from trip, to trip, who, what the last scene is. Nika's family stays the main one and ends by about trip 20. After that small ones of three to five trips follow, one at a time, made of people we already have, each with a last small scene and one thing that stays in the bus or at the depot. When all are told they do not start again; other small moments take their place.
- Write three of them completely (warm, dry, a little funny; nobody dies, nobody is saved by magic). Several players on different trips: the furthest one on board counts, nobody misses the end.

## 5. The record
- Best trip of the player and of this crew: on the slip at the end of a run, and offered to the stage screen as one value (the job "start" shows it). A small painted number on the bus for every ten trips. No list of the day, no daily tasks, nothing that punishes staying away.

F2 needs: go to trip 25, 30, 40, 60; start each big trip; hand over each thing; start and end each story.

## Rules for this job
Only `games/the-bus-game`. Work solo, no subagents, on Linux without Roblox Studio. Nobody can answer, so decide, and write down what you decided and why. Setup: `bash scripts/cloud-setup.sh the-bus-game` (on `ci/cloud-checks` if missing; do not commit it), `export PATH="$HOME/.rokit/bin:$PATH"`. Start from the newest `origin/test/bus-all-together`; it already holds every feature. Another job may still repair the balance there: fetch and merge it again before you finish. Read first: `CLAUDE.md`, `docs/LESSONS.md`, and from this branch (`docs/bus-checklist`) `docs/CHECKLIST.md`, `docs/vehicles.md`, `kyuti-story.md`; then `contract.md`, `look.md`, `copy.md`, `what-connects.md`.

More jobs run beside yours (inside of the bus, blimp with the plan of trips 16 on, start of the game with the stage screen, picture faults). Stay in your own files, make edits in shared ones small, and list the shared files you touched in the pull request.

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
