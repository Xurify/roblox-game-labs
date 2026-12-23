# Set the Alarm

You set the alarm, fall asleep, and whatever you hold when it rings comes home with you. One to four players. The whole round is playable; the world has its finished look, the new interface and transitions are made in a second worktree and are not in yet. [REPORT.md](REPORT.md) says what works, [docs/design.md](docs/design.md) has the rules, [NOTES.md](NOTES.md) is for whoever builds on.

Roblox prototype. This folder is the source of truth (a Rojo project); the place file is built from it.

## Play it
1. `bash scripts/check.sh` builds `build/five-more-minutes.rbxl` and runs every check.
2. Double-click `build/five-more-minutes.rbxl` to open it in Roblox Studio, then press Play (F5).
3. Multiplayer: Test tab > Clients and Servers. Phone: Test tab > Device emulator.

## Develop
- Tools come from rokit (`~/.rokit/bin`): rojo, lune, selene, stylua, luau-lsp.
- Optional live sync: `rojo serve`, plus the Rojo Studio plugin (`rojo plugin install`).
- `src/shared` maps to ReplicatedStorage.Shared, `src/server` to ServerScriptService.Server, `src/client` to StarterPlayerScripts.Client.
- `lune run scripts/odds 300` plays 300 dreams with each simulated player and prints how often they come home; `scripts/sweep` tries other numbers, `scripts/early` shows when they are caught.
- `scripts/lab` holds the robots for the hidden test window (NOTES.md).
- Pure game logic lives in `src/shared/Sim`; Lune specs in `tests/` cover it.
