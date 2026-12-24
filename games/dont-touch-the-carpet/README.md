# Don't Touch the Carpet

Pictures of a horror game that does not exist yet, made in the real engine. The finished ones are in `mockups/`. The idea is in `docs/idea.md`.

This folder is the source of truth (a Rojo project); the place file is built from it.

## Look at it
1. `bash scripts/check.sh` builds `build/dont-touch-the-carpet.rbxl` and runs every check.
2. Double-click `build/dont-touch-the-carpet.rbxl` to open it in Roblox Studio, then press Play (F5).
3. Keys 1 to 8 change the scene: title, first room, throw, friends, bell, lift, first room in the other look, the swim-past. A scene needs 3 to 18 seconds to build.
4. You cannot walk or play. The buttons do nothing.

## Make the pictures again
From this folder, in Git Bash:
- `bash lab/run.sh final 300 full` takes all of them into `lab/out/final` at the top of the repo, 2200 by 1237.
- `bash lab/run.sh phone 200 1600x900 dont-touch-the-carpet --device iphone_XR` takes the phone picture.
- `bash lab/run.sh clip 500 full clip`, then `bash lab/clip.sh clip` makes the clip.
- `bash lab/run.sh cost 260 1600x900 cost` measures the carpet.

## Develop
- Tools come from rokit (`~/.rokit/bin`): rojo, lune, selene, stylua, luau-lsp.
- Optional live sync: `rojo serve`, plus the Rojo Studio plugin (`rojo plugin install`).
- `src/shared` maps to ReplicatedStorage.Shared, `src/server` to ServerScriptService.Server, `src/client` to StarterPlayerScripts.Client.
- Pure game logic lives in `src/shared/Sim`; Lune specs in `tests/` cover it.
