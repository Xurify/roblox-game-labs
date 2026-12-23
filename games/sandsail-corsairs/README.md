# Sandsail Corsairs

You captain a six-legged sailing ship that walks across a comic-book desert. Raid derelicts, trade broadsides with rival captains, and get home before the hold gets heavier than your luck. If they sink you, your own ship lies out there on the next voyage with your cargo still in it.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/sandsail-corsairs/1-title.jpg" alt=""><br>Raid, haul, get home rich.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/sandsail-corsairs/2-broadside.jpg" alt=""><br>A raider scout is crippled. Walk over it for double plunder.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/sandsail-corsairs/3-saffron-jack.jpg" alt=""><br>Saffron Jack, camped on your old wreck.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/sandsail-corsairs/4-tower.jpg" alt=""><br>The signal tower: go home with half, or push on for all of it.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/sandsail-corsairs/5-shipyard.jpg" alt=""><br>The shipyard. Sails, legs, guns, hull, harpoon and hold.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/sandsail-corsairs/6-haul.jpg" alt=""><br>Home with last voyage's cargo.</td>
</tr>
</table>

## The loop
1. **Set sail.** One button on the title, one press on `F`.
2. **Raid.** The compass strip shows wrecks, crates and raiders with real distances.
3. **Signal tower at 5:00 and 9:00.** Go home now with half the hold, or push on for all of it. You have 14 seconds.
4. **Home, or shipwrecked.** The last page shows what happened, one number, and one button that starts a specific next voyage.
5. **Your wreck stays.** Sunk cargo lies in your own folded hull. The chalkboard in the harbour maps it. The captain who sank you is camped on it, and the score between you is kept.

You never lose the ship, its upgrades or anything in the hangar. Only cargo on deck is at risk. Nothing for sale gives power.

## Structure
- `src/shared/Config.luau`: every tunable.
- `src/shared/Sim/*`: pure rules with no Roblox globals. Lune runs the same code the server runs. `Wreck.luau` owns the wreck, the captain scores, the best haul and the next mark.
- `src/server/Systems/*`: server authority. Clients send intents; the server checks rate, cooldown, distance and ownership.
- `src/client/Look/*`: the world. Meshes are built in code at boot (`Kit/Mesh`), inked and coloured by `Look/Ink`.
- `src/client/Ui/*`: title, harbour, voyage HUD, last page, and the Captain's Log with its screens.
- `src/client/Audio.luau`: every sound recipe, on top of `Kit/Sfx.luau`.
- `tests/`: 34 Lune specs.

## Controls
| Action | Touch | Keyboard and mouse | Gamepad |
| --- | --- | --- | --- |
| Set sail / next voyage | The button | `F` | `Y` in port, `A` on the last page |
| Steer | Cross, bottom left | `WASD` or arrows | Left stick |
| Look | Drag | Drag | Right stick |
| Broadside | Fire button | Click, `F` or `Space` | `R2` |
| Slash (on deck) | Slash button | Click or `Q` | `X` |
| Haul crates in | Haul button | `E` | `A` |
| Swing across to a raider | Swing button | `G` | `L2` |
| Breach pod (renown 3) | Breach button | `B` | Action button |
| Take or leave the helm | Helm button | `R` | `Y` |
| Autopilot | Autopilot plate | `H` | Autopilot plate |
| Tower: go home / push on | The two buttons | `1` / `2` | D-pad left / right |
| Captain's Log | Log button | `Tab` | `Select` |
| Tester Panel (Studio only) | `TEST` tab, right edge | `F2` | |

## Build and check
```bash
export PATH="$HOME/.rokit/bin:$PATH"
stylua src tests
bash scripts/check.sh
```
This writes `build/sandsail-corsairs.rbxl`. Open it in Roblox Studio and press Play (F5). [REPORT.md](REPORT.md) has the test script and known gaps.
