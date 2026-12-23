# Roblox Game Labs

Eleven playable Roblox prototypes, the interface and sound kit they share, and the tools that play-test them.

## Games

| | Game | What it is | Score |
|---|---|---|---|
| <img src="docs/pictures/scrap-titans.jpg" width="220" alt=""> | [Scrap Titans](games/scrap-titans/README.md) | Mechs tear each other's arms off and swing them | 8.9 |
| <img src="docs/pictures/dodgeblitz-arena.jpg" width="220" alt=""> | [Dodgeblitz Arena](games/dodgeblitz-arena/README.md) | Dodgeball brawler with catches, curves and rivals | 8.9 |
| <img src="docs/pictures/chaos-channel.jpg" width="220" alt=""> | [Chaos Channel](games/chaos-channel/README.md) | A 1970s variety show that tries to knock you out | 8.8 |
| <img src="docs/pictures/primal-hunt.jpg" width="220" alt=""> | [Primal Hunt](games/primal-hunt/README.md) | Four hunters, one beast that grows | 8.8 |
| <img src="docs/pictures/sandsail-corsairs.jpg" width="220" alt=""> | [Sandsail Corsairs](games/sandsail-corsairs/README.md) | Captain a six-legged sailing ship across a desert | 8.8 |
| <img src="docs/pictures/catalyst-isles.jpg" width="220" alt=""> | [Catalyst Isles](games/catalyst-isles/README.md) | Elemental gauntlets that react with each other | 8.7 |
| <img src="docs/pictures/doppel-agents.jpg" width="220" alt=""> | [Doppel Agents](games/doppel-agents/README.md) | Spies hide among the guests of a gala | 8.7 |
| <img src="docs/pictures/anvil-brawl.jpg" width="220" alt=""> | [Anvil Brawl](games/anvil-brawl/README.md) | Forge a ridiculous weapon, then fight with it | 8.5 |
| <img src="docs/pictures/cloudwright.jpg" width="220" alt=""> | [Cloudwright](games/cloudwright/README.md) | Fly a wooden airship and salvage wrecks | 8.5 |
| <img src="docs/pictures/prop-panic.jpg" width="220" alt=""> | [Prop Panic](games/prop-panic/README.md) | Toys hide from the Collector in a doll's house | 8.5 |
| <img src="docs/pictures/frostline-express.jpg" width="220" alt=""> | [Frostline Express](games/frostline-express/README.md) | Survive a train ride with two traitors aboard | 8.3 |

Scores are out of 10, from independent AI testers on 2026-12-23, before the last round of fixes. Details: [docs/SCORES.md](docs/SCORES.md).

## Play

1. Build the places: `bash scripts/build-all.sh` in Git Bash. They land in `play/`.
2. Double-click `play/<game>.rbxl`, then press **Play (F5)** in Roblox Studio.
3. When you close Studio, choose **Don't Save**. The code here is the source, not the place file.

## Where things are

| Folder | What is in it |
|---|---|
| `games/<game>/` | One game: code in `src`, tests in `tests`, sound in `assets`. `README` (what it is), `REPORT` (test route, score, gaps), `INSPIRATION` (sources), `NOTES` (decisions) |
| `games/<game>/docs/` | Art direction, tester feedback and performance hints for that game |
| `kit/` | Shared interface, icon and sound code (`client/Kit`), its demo, and the sound generator (`foundry`) |
| `lab/` | Tools that play the games in a hidden Studio and measure them; play routes in `routes` |
| `template/` | Starting point for a new game |
| `docs/design/` | Loops, sound, performance and monetization notes for all games |
| `docs/process/` | Briefs for building, repairing and scoring a game |
| `scripts/` | Build or check every game at once |

[CLAUDE.md](CLAUDE.md) has the build rules. [docs/PROMPTS.md](docs/PROMPTS.md) has the first prompt and the sources of every game.

## Work on a game

- **Check one game:** `bash scripts/check.sh` in its folder: format, lint, types, build, tests.
- **Check all games:** `bash scripts/check-all.sh`.
- **Play-test (Windows, Studio signed in):** `python lab/playtest.py <game>`. Results land in `lab/out/`.
- **New game:** copy `template/` to `games/<name>/`, then replace `__SLUG__` and `__TITLE__` in it.
- **Shared kit:** each game has its own copy in `src/client/Kit`, and some are changed for that game. Compare before you copy a kit file over one.

The tools come from [rokit](https://github.com/rojo-rbx/rokit): rojo, lune, selene, stylua and luau-lsp. The type check also needs the Roblox definitions at `~/.roblox-tools/globalTypes.None.d.luau`.

## History

Each game started in its own repo. All commits are here, with the game's name added to the subject. [docs/commit-map.txt](docs/commit-map.txt) maps the old commit numbers, which the notes still mention, to the ones here.
