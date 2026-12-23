# Scrap Titans

Two teams of scrap-built mechs tear each other's arms off, pick them up, and swing them. Every fight ends with one paper diagram that shows which part you lost first, one button that braces it, and one button that sends you straight back at the same rival.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## The loop
1. **Pick a machine** (Scrapper, Longshot or Bruiser). You are in a 5 v 5 with bots in seconds. First to 6 wrecks.
2. **Tear parts off.** Damage is local. Cut a joint and everything past it drops as real debris, and the mech loses that weight, that gun and that leg.
3. **Swing what fell.** A magnet hand pulls a loose limb into your fist (E, or the button). Fire near a foe to club them with it, or press E again to throw it. Rivals do the same with your lost arm: they step back, wind up and throw it at you. Press E as it arrives to catch it, then throw it back while it is still hot for 1.6 times the damage.
4. **Read the wreck.** The server books every point of damage by zone. The page shows what went first and the share it took.
5. **Brace it, rematch.** One yellow button fits a legal part where you broke, then turns into REMATCH with the score between you and that pilot.

Around it: a build bench on a snap grid, an 8-mech Colossus raid, blueprints other players can rent, a trader who changes stock every 2 hours, an overnight smelter, and hourly storms.

## Controls
| | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Move | WASD | left stick | left half of the screen |
| Aim | mouse or arrow keys | right stick | drag on the right half |
| Fire, swing | left mouse or F | right trigger | FIRE |
| Dash | Shift or Space | A or left trigger | DASH |
| Grab, throw or catch a limb | E | X | GRAB, THROW, CATCH |

## Code
- `src/shared/Sim`: pure rules with no Roblox globals, run by the Lune specs. `MechGraph` (what falls off), `Autopsy` (what broke first, what to fit), `Duel` (the fight while you were away), `Economy`, `Matchmaking`, `Brain`, `Calendar` and others.
- `src/server`: the authority. `Mechs` (physics, damage, debris), `Club` (held limbs), `Matches`, `Raids`, `Story` (rivals and the wreck page), `Progression`, `Session`, `Tester`.
- `src/client/Mech`: moulded shells and leg animation drawn over the server's blocks.
- `src/client/Ui`: one file per screen. `src/client/Audio.luau`: every sound recipe and the music. `src/client/Kit`: shared drawing, motion and sound tools.

## Check
```bash
bash scripts/check.sh
```
Format, lint, strict types, build to `build/scrap-titans.rbxl`, then 43 specs.

## Play it
Open `build/scrap-titans.rbxl` in Studio and press Play (F5). F2 opens the Tester Panel. See [REPORT.md](REPORT.md) for a 60-second test.
