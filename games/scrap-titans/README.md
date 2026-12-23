# Scrap Titans

**Rip a part off. Bolt it on. Fight something bigger.** You start as a small Mecha with one arm. Every foe carries one oversized part. Tear it off, press E, and it is yours: it flies to your empty shoulder, keeps the foe's colour, fires with your own gun, and makes you taller.

Where the idea and the look come from, with links: [INSPIRATION.md](INSPIRATION.md).

## The loop: THE CLIMB
1. **One foe drops from the sky.** Never two. He is bigger than you, and one of his arms is far too big for him.
2. **Shoot that arm until it comes off.**
3. **Press E.** It bolts onto you. You are repaired, you grow, and its gun is yours. Lose a part and you shrink; pick it up again with the same key.
4. **The next foe is bigger.** Five in a row: Tinpot 12 m, Fusebox 16 m, Potshot 22 m, Hailstone 30 m, Old Brass 42 m. You start at 9 m.
5. **Keep one part.** Win or lose, you see the Mecha you built, its height and your best. Pick one part to keep. That click starts the next climb with it on.

The only number is your height in metres.

Behind the house button on the end screen is the yard, with the older modes: a build bench, 5 v 5 fights, a Colossus raid, a trader and a smelter.

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/1-start.jpg" alt=""><br>You start with one arm. He has a big one.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/2-tear.jpg" alt=""><br>Shoot his arm until it comes off, then press E.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/3-cockpit.jpg" alt=""><br>Press V to look out of the cockpit, with one blue arm and one yellow.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/4-monster.jpg" alt=""><br>Four fights later you are twice as tall and made of other machines.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/5-old-brass.jpg" alt=""><br>Old Brass, 42 m, owns this yard.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/6-keep-one.jpg" alt=""><br>Win or lose, you keep one part for the next climb.</td>
</tr>
</table>

Why it works this way, with sources: [docs/decisions.md](docs/decisions.md). Where it is going: [docs/vision.md](docs/vision.md).

## Controls
| | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Move | WASD | left stick | left half of the screen |
| Aim | mouse or arrow keys | right stick | drag on the right half |
| Fire | left mouse or F | right trigger | FIRE |
| Dash | Shift or Space | A or left trigger | DASH |
| Bolt it on | E | X | BOLT ON |
| Switch view (shoulder or cockpit) | V | click the right stick | VIEW |

In a 5 v 5, E grabs, throws or catches a loose limb instead.

## Code
- `src/shared/Sim/Climb.luau`: every number of the climb, and a fight model that shows how far a rookie, an average and a good player get. `Sim/Graft.luau`: what you wear, turned into blocks. `Graft.Body` is the plain list of blocks a run starts from.
- `src/server/Climb.luau`: runs a climb, one private yard per player. `Mechs.luau`: physics, damage, tearing and growing.
- `src/client/Ui/ClimbHud.luau` and `ClimbEnd.luau`: the fight screen and the KEEP ONE PART screen. `src/client/CameraDrive.luau`: both views.
- `src/client/Mech`: moulded shells and leg animation drawn over the server's blocks, at any size.
- `src/shared/Sim`: all other rules, with no Roblox globals. `src/server`: the authority for the older modes. `src/client/Audio.luau`: every sound recipe and the music.

## Check
```bash
bash scripts/check.sh
```
Format, lint, strict types, build to `build/scrap-titans.rbxl`, then the specs.

Scripted play in a hidden Studio, from the repo root:
```bash
python lab/playtest.py scrap-titans --seconds 260
```

## Play it
Open `build/scrap-titans.rbxl` in Studio and press Play (F5). F2 opens the Tester Panel. See [REPORT.md](REPORT.md) for a 60-second test.
