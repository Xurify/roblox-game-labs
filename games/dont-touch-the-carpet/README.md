# Don't Touch the Carpet

Roblox prototype. This folder is the source of truth (a Rojo project); the place file is built from it.

## Play it
1. `bash scripts/check.sh` builds `build/dont-touch-the-carpet.rbxl` and runs every check.
2. Double-click `build/dont-touch-the-carpet.rbxl` to open it in Roblox Studio, then press Play (F5).
3. Multiplayer: Test tab > Clients and Servers. Phone: Test tab > Device emulator.

## Develop
- Tools come from rokit (`~/.rokit/bin`): rojo, lune, selene, stylua, luau-lsp.
- Optional live sync: `rojo serve`, plus the Rojo Studio plugin (`rojo plugin install`).
- `src/shared` maps to ReplicatedStorage.Shared, `src/server` to ServerScriptService.Server, `src/client` to StarterPlayerScripts.Client.
- Pure game logic lives in `src/shared/Sim`; Lune specs in `tests/` cover it.
