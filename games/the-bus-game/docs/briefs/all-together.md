# Brief: one branch with everything together

Several sessions built parts of `games/the-bus-game` on branches of their own. Put them all on ONE new branch, `test/bus-all-together`, so that the owner can try everything at once before anything is merged. Work solo: no subagents. You are on Linux without Roblox Studio. Nobody can answer while you work: decide, and write down what you decided.

## Setup
`bash scripts/cloud-setup.sh the-bus-game` (comes with `ci/cloud-checks`; read it first), `export PATH="$HOME/.rokit/bin:$PATH"`. `bash games/the-bus-game/scripts/check.sh` must end in CHECK PASSED; only if the step `lint` fails because selene cannot download its list of Roblox names, go on and say so. Read `CLAUDE.md`, `docs/LESSONS.md`, `contract.md`, `messages.md`, the first section of `look.md` on `feat/bus-seat-rows` (how it should feel: the measure for every decision: the bus is the warm, safe place, outside is the storm), and **`CHECKLIST.md`, above all its section "For whoever joins the branches"**. The story is `kyuti-story.md`.

## The branches
Every branch below has an open pull request; read its text first, its section about joining above all. Merge from `main`, in this order. Several contain others, so later merges are smaller than they look.

1. `ci/cloud-checks` (#41), `docs/bus-checklist` (#42)
2. `feat/bus-seat-rows` (#46), then `feat/bus-holding-paws` (#60: contains the difficulty #43, harder ideas #50, control panel #56)
   Then `feat/bus-school-seats` (leather seats; take its `Inside/Benches`).
3. `feat/bus-school-line` (#45), `feat/bus-card-check` (#47)
4. `feat/bus-clean` (#59: contains shelves #54, cosy #52), `feat/bus-drawing-time` (#57)
5. `feat/bus-fish-kids` (#44), `feat/bus-kid-models` (#49), `feat/bus-more-kids` (#53), `feat/bus-keller-family` (#55: contains #51), `feat/bus-elfi` (#58)
6. `feat/bus-stories` (#48)
7. **Last: `feat/bus-kyuti-story`.** It is still being built while you start. Do all the rest first. Fetch again before you balance; take it when its pull request exists. If it does not exist by then, balance and finish without it, say so plainly in the pull request, look once more at the very end, and merge it then if it is there.

No other branches (`explore/*`, `wip/*`, other games). Never push to the branches you merge. Fetch again before each merge.

Merge one at a time with a merge commit. Run check.sh after each one, run independent parts at the same time, and push after each merge. A conflict is solved by understanding what both sides want and keeping both, never by dropping one side.

## What no conflict shows
- Places that one branch moved and another still uses with old numbers (seats, panel, heater, medicine box, card, yard, boxes, shelves, drawing case, cleaning tools, what kids leave behind): everything comes from `BusPlan`.
- Two things in one spot or on one key, two prompts at once, two messages or save fields with one name, one tuning value set twice (`Tune.SIT` is: keep the 0.6 s that count today, remove the dead one).
- No symbols on caps anywhere; the whole cap has the colour of the house, and every personal thing has the house colour and number. This also holds for the shark, cow, cat, mouse, owl and frog kids.
- Nobody sits on a thing: every thing that can lie on a seat answers `blocks`, also the drawing case (steps in `decisions-rules.md` of #59).
- Things that fall from shelves, things that roll down the aisle and the lost pencil are ONE system, `Sim/Loose`. Mess is a second one on purpose.
- Fins and ears stay inside every bowl. Lana is the only land animal with a bowl. The family is called Kyuti. Sisters sit together: one `SISTER` table with both pairs.
- A card can be checked on every kid, also fish, frozen, wandering and story kids and one on its way to the red button. An honest kid never shows a sign of a fake.
- Better fakes: the card branch gives every seated fake a wrong card. From about trip 11 on some fakes have a card that is right and are only told by how they behave or what they draw; this was agreed. Combine both, always with at least one fair sign.
- Every kid can be led by the paw. No frozen kid is carried; no text, bot or test says so. The radio line `rad_tw_04` still says "carry them to their doors": make it "walk them to their doors".
- Every job works alone and goes faster with two (`what-connects.md`), also cleaning and drawing.
- A cosy school bus: no party flags, no hanging lamps, flat round lights, never bare or cold.
- Muddy paw prints are flat, dull mud on the carpet, not raised and shiny: they must read as dirt and never as decoration.
- The quiet stretch is really quiet: no problem, wish, call, drawing request or story step begins in it, and every trip has one.
- All kinds of kids hum, wave, draw, leave things and dirty the bus as the others do.
- NEW things on each trip from 1 to 20: write the table. At most one new thing a trip, trips 1 and 2 calm; spread them out where branches collide. The five sightings of the story (trips 3, 6, 9, 13, 17) and trip 20 stay where they are; move other things.
- Never more than two problems with a clock at once for one player alone.
- Moments with nothing to do outside the quiet stretch, and moments with too much.
- Old saves still load. Hard limits of the contract (triangles, parts) are measured with a full bus of the heaviest kids, and the numbers are in the pull request. Never trade visible quality for them.

Fix what you find in commits of their own, with a spec where a rule is involved. Do not add features and do not weaken tests or bots.

## Balance
`python3 lab/crews.py 60 games/the-bus-game [folder with main]`, crews of different sizes at the same time. Careful crews of every size finish trips 1 to 5 in 75 to 90 %, **careless crews in 10 to 25 % (0 % today on #56 and #60)**, trips 6 to 10 careful in 40 to 60 %, trips 11 to 20 in at least 35 %. If it is too hard, first make the newest problems rarer or milder, the storm last. Do not chase single seeds: repeat close results with other seeds. Write the table before and after.

## Finish
- Update `CHECKLIST.md`: what is on this branch is built and waits to be merged.
- Write `docs/try-everything.md`: a short list in plain English for the owner, with the trips or Tester panel buttons that show each new thing and what should be seen, in an order one can play in about 20 minutes; then what has to be looked at in pictures from Studio.
- Conventional commits ending with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.
- A DRAFT pull request against `main`, titled `test(the-bus-game): everything together`, in plain English: which branches are in it, which are missing, what clashed and how it was solved, the tables, what is still wrong. Pictures as normal Markdown images, checked that they show. The body ends with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
- Do not merge any pull request. No personal details of the owner anywhere. If you cannot push or open a pull request, say so in your final message.
