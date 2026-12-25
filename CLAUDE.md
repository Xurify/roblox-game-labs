# Roblox Revamps: shared build brief

These rules bind every thread titled `[RBX] …`. Your thread prompt names your game. Its folder is `games/<slug>`; paths like `src/shared` and `build/` below are inside it. [README.md](README.md) shows where everything else is.

## Goal
Build a playable Roblox prototype that turns a failed Steam game's core loop into an original Roblox game designed for retention. The user tests it by opening `build/<slug>.rbxl` in Roblox Studio and pressing Play. Never open Roblox Studio on the user's screen; run it only through the hidden-desktop rig in `lab/`.

## Mindset
- Read [docs/LESSONS.md](docs/LESSONS.md) first: what real playtests taught us. It outranks taste.
- Boil the ocean. Engineering difficulty is never a reason to cut or fake a feature. Vehicle physics, localized damage, reaction chemistry, crowd AI and netcode are all fair game. The source game's design, Roblox starter-kit habits and the research docs are hypotheses, not limits.
- Ambitious but runnable. Make the core loop playable within your first ~15 minutes of work, then iterate. Fix the loop before you build the factory.
- Zero sunk cost. 2-strike rule: if two fixes for the same problem fail, write the constraints you learned in NOTES.md, delete that approach and rebuild it a different way.
- Show, don't describe. Back every claim in your report with a check output, a spec or a file path.
- Work solo: no subagents, no workflows, no parallel agents, unless your prompt gives you a role from [docs/process](docs/process).
- Before coding, write a Craft Vocabulary of 8–12 genre terms in NOTES.md and design with them. Examples: hit-stop, telegraph, coyote time, soft lock-on, pity timer, rubber-banding.

## Sandbox (ready; verify it first)
- In Git Bash, `export PATH="$HOME/.rokit/bin:$PATH"` gives you rojo 7.8.1, lune 0.11.2, selene 0.33.0, stylua 2.7.0 and luau-lsp 1.71.0. Do not install or update toolchains.
- `bash scripts/check.sh` takes about 3 s. It runs:
  - a stylua format check;
  - selene;
  - a strict luau-lsp type check against the Roblox API;
  - a rojo build to `build/<slug>.rbxl`;
  - the Lune tests.
- Run check.sh first, again after each meaningful change, and before you finish. `stylua src tests` formats the code.
- Folder mapping: `src/shared` → ReplicatedStorage.Shared, `src/server` → ServerScriptService.Server, `src/client` → StarterPlayerScripts.Client. Edit `default.project.json` to add more.
- The code is `--!strict` (set in `.luaurc`). Reach instances created at runtime through variables, FindFirstChild or WaitForChild, never through `workspace.Name`.
- Pure logic goes in `src/shared/Sim`: economy, pacing, damage, reactions, matchmaking and AI decisions.
  - Sim modules use no Roblox globals: no game, script, workspace, Instance, task or os.time. Pass time, randomness and dependencies in.
  - Lune specs require Sim modules by relative path (see `tests/pacing.spec.luau`). Roblox code requires them through instance paths.
  - Sim modules never require each other by instance path; inject dependencies instead.
- Lune cannot run engine code, so strict types and Sim specs are your safety net. Treat every luau-lsp error as a bug. Read the Roblox API carefully: runtime errors only appear when the user plays.

## Hard requirements
1. Your scripts raise zero errors in Studio Output in an unpublished local place.
   - Wrap DataStore, MessagingService, MemoryStore, Marketplace, Teleport and Http calls in pcall, with in-memory fallbacks.
   - No infinite yields: give every WaitForChild a timeout.
2. Solo-playable.
   - One person who presses Play (F5) can play the full core loop.
   - Bots fill empty slots within seconds and act as believable allies and opponents.
   - The game also works in Test > Clients and Servers with 2–4 players.
3. Desktop first, for 1600x900 and 1920x1080 with mouse and keyboard.
   - Touch and gamepad controls keep working, with touch buttons of at least 56 px.
   - Hide touch buttons on desktop. Don't spend time polishing phone layouts.
4. Build everything from code and the project file, using engine primitives only:
   - parts and unions you build in code;
   - Terrain fill APIs;
   - materials, Lighting, Atmosphere and Sky properties;
   - ParticleEmitters, Beams, Trails and Highlights;
   - UI made in code.
   - No asset IDs, free models or toolbox items. Built-in `rbxasset://` content is allowed.
5. A Studio-only Tester Panel (`RunService:IsStudio()`), toggled with F2 or an on-screen button, that can:
   - skip time (+1 h, +1 day, +7 days);
   - grant currency and items;
   - trigger every world event;
   - spawn and remove bots;
   - jump to any progression stage;
   - simulate leaving and rejoining (save, reset, load).
   The user must be able to check every retention hook in minutes.
6. The server is authoritative. Clients send intents through RemoteEvents; the server validates rate, cooldown, distance and ownership.
7. Original IP only: no names, maps, characters, audio, UI or text from the source game. Your working title is provisional; rename the game if you find a conflict.
8. At boot, print `[<Title>] server ready <build>` and `[<Title>] client ready <build>`.

## Retention engine (design every system against it)
- **H1, first 60 seconds:**
  - The player acts within 10 s of spawning, without reading anything.
  - A guaranteed win by minute 2.
  - Never an empty queue: a live hub, with bots filling slots instantly.
- **H2, day 1 (target D1 ≥ 30%):**
  - Sessions of 18 min or more.
  - Each session ends with a visible unlock at about 75%.
  - Variable rare rolls, such as mutations like "Volcanic" or "Void-Forged", announced to the whole server.
  - Controls feel native on phone and PC.
- **H3, day 7 (target D7 ≥ 14%):**
  - Overnight timers.
  - A merchant that rotates every 2 h.
  - Co-play bonuses.
  - A new mechanical layer that unlocks on day 4–6.
- **H4, day 28+ (target D28 ≥ 7%):**
  - Player trading, or a flywheel of player-made content (for example blueprints that earn royalties).
  - Hourly world events.
  - A weekly update hook.
- **Traps to avoid:**
  - Tutorial walls.
  - Permanent loss: only unbanked run loot is ever at risk, never a ship, mech or build.
  - Skill cliffs: protect sessions 1–5 with bots, rookie brackets or gear caps.
  - Finite content ceilings.
- **Monetization:** cosmetics, convenience, slots and passes only. Never sell power. Purchases are stubbed in Studio.

## Specs you must add (Lune, in tests/)
- **Pacing:** simulate a new player's first session from the real config.
  - First action ≤ 10 s.
  - First reward ≤ 120 s.
  - Progress toward the next unlock at session end is 65–85%.
  - No dead stretch longer than 45 s.
- **Economy:** simulate 28 days for a casual player (20 min/day) and a heavy player (2 h/day).
  - The casual player still has a next goal on day 28.
  - The heavy player cannot finish all content before day 14.
  - No negative balances and no runaway inflation.
- **Signature mechanic:** your prompt names it and gives its numeric target.
- **Place smoke test:** extend `tests/place.spec.luau` so it confirms the built place contains your scripts and remotes.

## Tests before a PR
- Every bug fix and every new rule, cap, or scheduler gets a spec case. Undo the change briefly, confirm the case fails, then restore it.
- Assert the effect itself (e.g., the gust fired and moved the bus), not just that the crew finished or coins stayed in range.
- Assert that the event happened before asserting what it must not do. No `or` exemptions for the case named in the test title.
- Client logic: move the decision into a pure shared module and test it there. Benchmarks and pictures are evidence, not tests.
- If something truly cannot be tested, name it in the PR body.

## Decisions and sources
- Write down every choice a player would notice: what, why, how strong the reason is, and the link. Your game's choices go in `games/<slug>/docs/decisions.md`; choices for all games go in [docs/DECISIONS.md](docs/DECISIONS.md), which also explains the labels.
- Do it in the same commit as the change. Dropped ideas count too.
- Only cite a page you opened yourself. If nothing backs a choice, label it **Guess**. Note what speaks against it.

## Git
- All games share this one repo. Work on a branch named `type/<slug>-short-topic`; for parallel work, use one worktree per game.
- Commit in small working steps with conventional commit messages, scoped to the game: `fix(<slug>): …`. Commit only your own paths: `git commit -- games/<slug>`.
- Never push or open PRs unless the owner asks. Never touch another game's folder. Changes to `kit/`, `lab/` or `docs/` get their own commit.

## Context
Near 150k tokens, hand off to yourself:
1. Commit.
2. Update NOTES.md with status, decisions and next steps.
3. Continue from NOTES.md.

## Finish gate
Do not stop until all of these hold:
- check.sh passes.
- `build/<slug>.rbxl` exists.
- By your code reading and specs, the full loop is playable solo.
- The Tester Panel covers every retention hook.
- README.md and REPORT.md are written.

If a requirement is truly blocked, say exactly what is blocked and why.

## REPORT.md and your final message
REPORT.md contains:
1. The absolute path to the .rbxl and how to open it:
   - double-click it → Studio → Play (F5);
   - Test > Clients and Servers for multiplayer;
   - the Device Emulator for phone.
2. A 60-second test script: numbered steps, each with what the user should see.
3. A retention hook checklist: each H1–H4 hook, how to trigger it with the Tester Panel, and the expected result.
4. The tail of check.sh output and the test counts.
5. A 1–10 self-score, with one line of evidence each, for:
   - first-minute clarity;
   - game feel;
   - mobile comfort;
   - the D1 hook;
   - the D7 hook;
   - originality.

   Then list the top 3 known gaps.

Your final message is REPORT.md's content, kept short.
