# The Bus Game

You and up to three friends run the last bus: fetch odd passengers, look after them on the road, and work out which one never got on.

Roblox prototype. This folder is the source of truth (a Rojo project); the place file is built from it.

## Play it
1. `bash scripts/check.sh` builds `build/the-bus-game.rbxl` and runs every check.
2. Double-click `build/the-bus-game.rbxl` to open it in Roblox Studio, then press Play (F5).
3. Multiplayer: Test tab > Clients and Servers. Phone: Test tab > Device emulator.

## Keys
Walk W A S D, steer A and D at the wheel. E or left click: use what you look at. Q: the cord (brake, then choose who gets off). Gamepad and touch have the same. F2 or the small T button in Studio: the tester.

## Where to read
- `docs/design.md` the plan, `docs/stops.md` the list of stops, `docs/decisions.md` why things are as they are.
- `docs/stop-interface.md` how to build a stop. `docs/messages.md` what server and client say to each other.
- `docs/sounds.md` every recording and where it is from.

## Develop
- `python scripts/fair.py 600` plays 600 nights for each kind of simulated player and prints the fairness table.
- `python lab/playtest.py the-bus-game --routes lab/routes-extra/the-bus-game-night --seconds 400 --out lab/out/night` (from the root of the repository) plays a night with real keys in a hidden Studio and takes pictures.
- `bash lab/routes-extra/the-bus-game-moments/run.sh <name> "leave arrive" 100` films changes of place and fails when the camera jumps. `lab/routes-extra/the-bus-game-ui` paints interface pieces without Studio. `python lab/sound_play.py the-bus-game-sound 210 <name>` draws what can be heard.
- Tools come from rokit (`~/.rokit/bin`): rojo, lune, selene, stylua, luau-lsp.
- Optional live sync: `rojo serve`, plus the Rojo Studio plugin (`rojo plugin install`).
- `src/shared` maps to ReplicatedStorage.Shared, `src/server` to ServerScriptService.Server, `src/client` to StarterPlayerScripts.Client.
- Pure game logic lives in `src/shared/Sim`; Lune specs in `tests/` cover it.
