# Brief for the cloud job: a clean bus, and seats with things on them

Branch `feat/bus-clean` from `feat/bus-shelves`, then merge `feat/bus-cosy` into it (keep both sides). Only `games/the-bus-game`. Work solo, no subagents, on Linux without Roblox Studio; nobody can answer, so decide and write it down. Setup: `bash scripts/cloud-setup.sh the-bus-game` (on `ci/cloud-checks` if missing; do not commit it), `export PATH="$HOME/.rokit/bin:$PATH"`. `scripts/check.sh` must pass; only `lint` may fail because selene cannot download its list, then say so. Read `CLAUDE.md`, `docs/LESSONS.md`, `contract.md`, `look.md`, `copy.md`, `what-connects.md` first.

## What the owner said, 2026-12-25
- "One thing I worry about is if a kid can sit on a seat that has something already on it? Like the pencil box?"
- "at the end of a shift we should clean up messes that were left behind, for the next run otherwise eventually things will get messier and messier and people will start to complain and a messy bus in general should hurt us"

Everything below is our design for it. Numbers are first guesses: measure them.

## What exists
Puddles (`self.mess`, at most 4), mop, broom, gripe "mess", complaint at the door. `Trip.new` starts with no mess, so today it disappears by itself between trips. `openSeats` in `Trip.luau` asks every piece through `blocks` which places are taken; `Sim/Shelf` uses that. Use these, build no second system.

## 1. Nobody sits on a thing
- One rule for everything that can lie on a seat, now and later: the place counts as taken while something lies there. Kids choose another; if none is free, the kid stands beside it, looks at the thing and then at you, and sits down as soon as it is gone. The bus can drive.
- Players: whoever wants to sit there moves the thing first, by the same button. No figure and no thing ever goes through another.
- **The drawing box** (`feat/bus-drawing-time`, built at the same time): it lies on the lap or, if the place beside the kid is free, there. If somebody needs that place, the kid takes the box onto its lap by itself; nobody has to help. Write the small function that branch has to call, and the note for whoever joins the branches.
- A spec tries every kind of thing on every seat with a full bus.

## 2. Mess stays until somebody cleans it
- What is left behind: puddles, crumbs, muddy paw prints from muddy stops, a wrapper, a sticky patch on a seat. It comes from what really happened (spilt cocoa, candy, a stop in the rain, a sick kid), and you can see what it was. Small, soft, readable; not disgusting.
- It stays in the bus from trip to trip and in the save of the run. **At most 8 spots in the whole bus**, so it can never bury a crew.
- What kids gave or hung up, forgotten things on the shelf and drawings are never mess.

## 3. The end of a shift
- In the workshop, after the review: the bus stands there with its lights on, as you left it. Broom, mop and a cloth hang in their places. Everybody can clean, alone it works, together it is fast (`what-connects.md`). A careful pair needs about 20 seconds for a normal trip, one alone about 40.
- It should feel good: a wiped spot shines for a moment, the light in the bus gets a little warmer with the last one, the kids' drawings look down on it. Lou or Marge says one short dry thing. No list, no percent, no score on screen.
- **You may leave it.** Nothing is locked and no timer runs. Then it is there on the next trip.

## 4. What a messy bus does
| Bus | What happens |
|---|---|
| Clean (0 or 1 spots) | Kids get on a little happier and hum sooner |
| Messy (2 to 4) | A kid steps round it and says so. Nobody sits on a sticky seat: wipe it first |
| Filthy (5 to 8) | Kids get on a little less happy, some parents complain at the door, Marge calls once, a few coins less for the trip (at most 15 %). On a trip with the boss he looks at the floor first |
- It never ends a run by itself, never adds a danger, and one clean-up puts everything right at once.
- From trip 3 on. On trips 1 and 2 Lou cleans up and says that it is the last time.

## Rules
`--!strict`; rules in `src/shared/Sim` without Roblox globals; numbers in `Tune`; the server decides. Read every Roblox call twice, give every lookup a safe answer. Touch (56 px), keyboard, gamepad. On-screen text only the usual short button words. No asset ids, no AI pictures or sounds, no loss of quality or frame rate. Small edits in shared files; do not weaken tests or bots. Bots clean honestly, with human times; careful ones always, careless ones sometimes. Compare simulated crews before and after: careful crews stay the same, careless ones feel it a little.

Specs, each checked to fail without its rule: nobody sits on a thing; mess stays over trips and in saves; never more than 8; cleaning clears it; coins never fall by more than 15 %; old and broken saves load. Tester panel: make a mess, filthy bus, clean all, thing on every seat. Draw it without Studio with `scripts/cast` and `scripts/outside` from `docs/bus-checklist`, look at it yourself, three rounds, pictures into `docs/pictures/clean/`. A dated entry in `decisions-rules.md`. Push after every step. Conventional commits ending with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Open a DRAFT pull request against `feat/bus-shelves` in plain English: what a player sees, pictures, the balance table, what to look at in Studio with the button that shows it, what is missing; the body ends with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`. Do not merge pull requests. No personal details of the owner anywhere.
