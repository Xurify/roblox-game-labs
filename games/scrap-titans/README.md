# Scrap Titans

**Rip a part off. Bolt it on. Fight something bigger.** Your own Roblox character sits in a small Mecha with one arm. Every foe carries one oversized part. Tear it off, press E, and it is yours: it flies to your empty shoulder, keeps the foe's colour, fires with your own gun, and makes you taller.

Where the idea and the look come from, with links: [INSPIRATION.md](INSPIRATION.md).

The illustrated manual, with every foe, arm, button and size: open [manual/index.html](manual/index.html) with a double-click. It needs no internet.

[![A page of the manual: your avatar, your Mecha and the five foes next to each other on one scale](manual/preview-2.jpg)](manual/index.html)

## The loop: THE CLIMB
0. **You start in your garage, on foot, as yourself.** Your Mecha stands in its bay with the window open. Press E and you run up, jump in, and the window shuts.
1. **One foe drops from the sky.** Never two. He is bigger than you, and one of his arms is far too big for him.
2. **Shoot that arm until it comes off.**
3. **Press E.** It bolts onto you. You are repaired, you grow, and its gun is yours. Lose a part and you shrink; pick it up again with the same key.
4. **The next foe is bigger.** Five in a row: Tinpot 12 m, Fusebox 16 m, Potshot 22 m, Hailstone 30 m, Old Brass 42 m. You start at 9 m.
5. **Keep one part.** Win or lose, you see the Mecha you built, its height and your best. Pick one part to keep. It is on your Mecha when you are back in the garage.

From foe 2 on, a foe without his big arm runs at you. A red strip on the ground shows where. Get out of the way and he stands dizzy for 2.4 seconds and takes double damage.

The only number is your height in metres.

## Two views
- **From outside** (you start here). You sit where a robot would have its head, in a closed glass cabin with a roof and bars, with your own face and clothes. You lean when the Mecha runs and look where you aim. You stay close to your own size while the machine grows around you.
- **From the seat** (press V). Your hands move the sticks, a finger squeezes when you fire, a dash pushes the throttle, and E pulls the big striped lever. The gauges are real: hull, height, and a scope that shows where the foe is. The dashboard starts with an empty slot. Every part you bolt on plugs a module into it, in the colour of the foe who lost it, and that module kicks when its gun fires. Lose the part and the module falls out.

The game remembers which view you chose.

**The other robots in your garage.** Walk up to one and a CLIMB IN button appears. It takes you to the test area in that robot. Your own robot, the one in the bay with your name on the sign, starts a climb.

Leave a climb at any time with G, pressed twice: you are back in the garage, without the parts from that climb. From the garage, H leads to the yard, with the older modes: a build bench, 4 v 4 fights, a Colossus raid, a trader and a smelter.

**The lobby and the test area.** In front of the garage is a square that everybody on the server shares, with chat and the player list. It has a board with the tallest Mecha, a pole that shows how tall every foe is, and two gates to walk through: one to the test area, one to the yard. In the test area (T in the garage) every part of the game is free: switch parts on and off with 1 to 5, all with 6, none with 0. Five targets stand up again when you wreck them, a meter shows your damage per second, and nothing can hurt you. G takes you home.

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/1-start.jpg" alt=""><br>That is you in the seat. You start with one arm, he has a big one.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/2-tear.jpg" alt=""><br>Shoot his arm until it comes off, then press E to pull the lever.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/3-cockpit.jpg" alt=""><br>Press V to sit in the cockpit. Your hands move the sticks, and the gauges are real.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/4-monster.jpg" alt=""><br>Hailstone, 30 m, against a Mecha made of three other machines.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/5-old-brass.jpg" alt=""><br>Old Brass, 42 m. Every part you took has its own light on the dashboard.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/6-keep-one.jpg" alt=""><br>Win or lose, you keep one part for the next climb.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/scrap-titans/7-charge.jpg" alt=""><br>A foe without his big arm runs at you. Get off the red strip.</td>
<td width="50%" valign="top"></td>
</tr>
</table>

Why it works this way, with sources: [docs/decisions.md](docs/decisions.md). Where it is going: [docs/vision.md](docs/vision.md).

## Controls
| | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Move | WASD | left stick | round stick at the bottom left |
| Aim | mouse or arrow keys | right stick | drag anywhere that is not a button |
| Camera closer or further | mouse wheel | | |
| Fire | left mouse or F | right trigger | FIRE |
| Dash | Shift or Space | A or left trigger | DASH |
| Bolt it on | E | X | BOLT ON |
| Switch view (shoulder or cockpit) | V | click the right stick | VIEW |
| In the garage: get in the robot next to you | E | X | CLIMB IN |
| In the garage: test area, yard | T, H | walk through a gate | buttons at the top |
| Back to the garage | G | none yet | GARAGE |
| Parts in the test area | 1 to 6, 0 | none yet | buttons at the side |

In a 4 v 4, E grabs, throws or catches a loose limb instead.

## Code
- `src/shared/Sim/Climb.luau`: every number of the climb, and a fight model that shows how far a rookie, an average and a good player get. `Sim/Graft.luau`: what you wear, turned into blocks. `Graft.Body` is the plain list of blocks a run starts from.
- `src/server/Climb.luau`: runs a climb, one private yard per player. `Mechs.luau`: physics, damage, tearing and growing.
- `src/client/Ui/ClimbHud.luau` and `ClimbEnd.luau`: the fight screen and the KEEP ONE PART screen. `src/client/CameraDrive.luau`: both views.
- `src/client/Mech/Pilot.luau`: your avatar in the seat, or a plain kit figure until it has loaded. `Mech/Cockpit.luau`: the view from the seat. `Mech/CabParts.luau`: every shape of both. `src/shared/Sim/Cab.luau`: the rules behind the gauges, lamps and modules.
- `src/client/Mech`: moulded shells and leg animation drawn over the server's blocks, at any size.
- `src/shared/Sim`: all other rules, with no Roblox globals. `src/server`: the authority for the older modes. `src/client/Sounds.luau`: every sound and its numbers. `src/client/Audio.luau`: engine, birds and music. [docs/sounds.md](docs/sounds.md) lists every recording and who made it.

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
