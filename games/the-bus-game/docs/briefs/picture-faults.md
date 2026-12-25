# Brief for the cloud job: faults one can see

Branch `fix/bus-picture-faults`. The list is "Picture review, to fix after the combined version" in `docs/CHECKLIST.md`; the full report is `docs/reviews/2026-12-25-picture-review.md` on `docs/bus-picture-review`. The pictures there came from single branches. **Draw every point again from the combined version first,** close and from several sides, and say for each: gone, was only the drawing, or real and repaired.

Most important:
1. **Lana's portrait on her card** shows a brown hare in a teal jumper. She is cream with a bent ear and blue overalls. Then check **every** kid: portrait on the card against the model, colour of fur, cap and clothes, ears. A wrong portrait makes an honest kid look like a fake. A spec should hold this for all kids, also later ones.
2. **Lana puts on her bowl:** it turns over in front of her face. It has to rise upright over her head and come down over the folded ears.
3. Shark kids: cheek fins stay inside the glass from every side ("fins are small and contained inside the bowl", the owner). The same for all kids with a bowl, also when they move.
4. Shark parents, cow parents, the pilot of the ship, Josie: arms joined at the shoulder in every pose; hands not in caps.
5. No two kids look alike, except the real twins: two goldfish and two brown hares do.
6. Drawing time and seats: nobody floats, no pencil box, bag, tail or cushion goes through a neighbour, the backrest or the **new armrest** of the leather seats. Kids at the window do not turn to the wall.
7. Benno stands at the farm once. The walkie-talkie stays out of scarf and bowl.
8. Caps in the one new style (whole cap in the colour of the house, no symbol) and house numbers on every door and card. Pairs of colours that are hard to tell apart: 90/35, 41/84, 58/63. Kyuti is no. 31, pale blue C4F4FA. Check all pairs in warm light and for people who see colours differently.
9. The two photos on the wall of the bus from Nika's story look like blocks on grey: draw them as the kids draw.
10. The cat on the wall was rebuilt on `fix/bus-wall-cat`: merge that branch. Check the one with the paper crown in the dark part of town.

Repair causes: one place that decides, not one patch for each kid. Before and after pictures side by side in `docs/pictures/faults/`.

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
