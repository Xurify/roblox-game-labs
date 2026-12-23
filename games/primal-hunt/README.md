# Primal Hunt

Four hunters, one beast that grows. Built with Rojo from code and engine primitives only. It takes the core loop of an
abandoned hunters-against-a-monster game and gives it its own names, maps, characters, sound and text.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/primal-hunt/1-title.jpg" alt=""><br>The forest is awake.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/primal-hunt/2-lodge.jpg" alt=""><br>The lodge porch. Walk under the skull and the hunt starts.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/primal-hunt/3-cage.jpg" alt=""><br>The Snarer's cage closes, and a sky strike marks the ground.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/primal-hunt/4-cocoon.jpg" alt=""><br>It has eaten enough. Break the cocoon before it finishes.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/primal-hunt/5-it-grows.jpg" alt=""><br>Too late. It comes out bigger.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/primal-hunt/6-blood-moon.jpg" alt=""><br>The same forest under a Blood Moon, on the hour.</td>
</tr>
</table>

## Play it
1. Build (already built at `build/primal-hunt.rbxl`): `bash scripts/check.sh`
2. Double-click `build/primal-hunt.rbxl` to open it in Roblox Studio, then press **Play (F5)**.
3. **Multiplayer**: Test tab > **Clients and Servers** (2-4 players). Bots fill every empty slot at once.
4. **Phone**: Test tab > **Device emulator**.

## The hunt
- You start on the lodge porch, facing the skull gate. Press H, or walk under the skull, and the hunt starts.
- **Four roles**: Snarer (cage), Mender (heal), Warden (shield and sky strike), Striker (heavy damage). Everyone
  carries a harpoon. In Chaos, two beasts meet eight hunters.
- **The beast eats, wraps itself in a cocoon and comes out bigger.** You can also be the beast.
- **The one that got away**: a beast that survives gets a name from the wounds you gave it. The results draw its hide
  with your marks, say how much of it was left and set the next mark. One button hunts it again. It comes back with
  its scars and one open wound that takes 35% more damage. When it falls, its head and hide go up on the lodge wall.

## The lodge
- Tracks and a painted hide by the path show who is still out there.
- Tab opens your records, trophies, workshop, merchant and wardrobe. Overnight work, a merchant that changes every
  2 hours, trading at rank 4, weekly contracts, and a second beast on day 4.
- Blood Moon comes on the hour, Stampede on the half hour.

## Controls
| | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Hunt, or hunt again | H | Y | Hunt button |
| Move, look | WASD, mouse | sticks | thumbstick, drag |
| Shoot, claw | left mouse | R2 | big right button |
| Jump, jetpack | Space | A | Jump button |
| Abilities | Q, E, R, C, right mouse | X, Y, B, L2 | round buttons |
| Lodge | Tab | Select | Lodge button |
| Tester Panel (Studio only) | F2 | | small tab at the edge |

## Develop
- Tools come from rokit (`~/.rokit/bin`): `rojo`, `lune`, `selene`, `stylua`, `luau-lsp`.
- `bash scripts/check.sh` runs format, lint, types, the build and all Lune specs.
- `src/shared/Sim` holds pure rules, `src/server` owns every result, `src/client` draws, plays sound and sends intents.
- [NOTES.md](NOTES.md) holds decisions and a map of the code.
