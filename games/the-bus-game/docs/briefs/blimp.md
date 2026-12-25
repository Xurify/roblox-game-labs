# Brief for the cloud job: the blimp takes the place of the wings, and "Again" is fair

Branch `feat/bus-blimp`. Picture: `docs/pictures/revamp/blimp-idea.jpg`, sketch in `scripts/outside/ideas/ships.html` (look for `blimp`). Decided by the owner on 2026-12-25: "yes replace the wings with the blimp, and change Again too".

## 1. The blimp, trips 16 to 20
- One vehicle in the sky. The wings (`Bus/Wings.luau`) go away completely, with everything only they needed. The town in the sky, the kids who float to the ceiling, the fakes who do not, and trip 20 stay as they are.
- The bus hangs under a long balloon. Lou has sewn it from raincoats, curtains and a tablecloth: broad panels in yellow, cream, green and red, seams one can see, two or three patches, rope rings, four soft fins at the back. Round and friendly, clearly a blimp from far away, clearly made by hand. Ropes end at real hooks on the roof; the luggage rack stays.
- It fills when the lever is pulled: from a roll on the roof to a full balloon, in a few seconds, with a lovely moment when the wheels leave the ground. It sways slowly behind the movement of the bus. Under a street that hangs in the air and beside houses it must have room: use `SkyWay` for that, as the wings did (`spread`), and let it duck or fold rather than go through anything.
- **What a crew does, one or two jobs at a time, never all together:**
  - *Burner:* a small stove under a hole in the roof. Hold to feed it. The blimp sinks slowly without it; low means slow, and it costs a little of the lead. It never falls down.
  - *Hole:* a seam opens, it whistles, the bus leans. Climb the ladder or reach through the roof hatch and sew a patch on. Two are fast, one alone can do it.
  - *Too heavy:* now and then a gust pushes down. Throw a sack or a suitcase of sand off the rack; what kids own is never thrown away.
- It is the calm vehicle: quieter than the boat, a view worth looking at. Kids look down at the windows.
- Numbers in `Tune`, bots do it with human times, careful crews of 1 to 4 finish as often as before.

## 2. All four from trip 21 on
Today a trip from 21 on has wheels, boat and submarine; the air never comes back. Let the blimp come too: in turn over the trips, or two or three vehicles in one trip, whatever plays best and stays fair. Not all four in every trip. The lever tells what is next.

## 3. "Again"
Today `again` in `Sim/Run.luau` starts at the trip the run began with. New: **at the first trip of the stage the crew was in when it lost.** Lost on trip 8: again from 6. Lost on trip 3: from 1. "Stages" on the title still offers every stage that is open.

## 4. Known fault in your part
`tests/sky.spec.luau` fails for some seeds: a trip of careful players takes 609 s, 599 s is the measured edge. Find out why such a trip gets so long and repair the cause, not the limit.

Update `docs/vehicles.md`, `story.md`, `README.md` where they speak of wings. The names on the stage screen are made by the job "start": blimp instead of sky.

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
