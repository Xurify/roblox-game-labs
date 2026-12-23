# The Way You Came

A horror game about walking away from yourself. Something walks exactly where you walked, one minute behind you. It takes the same steps, stops where you stopped, opens the doors you opened. A lamp you switched on goes out when it gets there. If it reaches you, the floor is over.

It never cheats. The house might.

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/the-way-you-came/1-title.jpg" alt=""><br>The house at night. One more window lights up for every floor you climb.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/the-way-you-came/5-key-room.jpg" alt=""><br>The key's room. A small lift brings the key up, and you wait at the windows.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/the-way-you-came/2-far-away.jpg" alt=""><br>One minute behind you, in the hall you just walked through.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/the-way-you-came/3-lamp-goes-out.jpg" alt=""><br>Every lamp you switched on goes out when it gets there.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/the-way-you-came/4-close.jpg" alt=""><br>Your hair, your clothes, a wooden face.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/the-way-you-came/6-dollhouse.jpg" alt=""><br>The landing: a model of the floor plays both walks and stops where you were closest.</td>
</tr>
</table>

Where the idea comes from, with links: [INSPIRATION.md](INSPIRATION.md).

## Play

1. Build the place: `rojo build -o build/the-way-you-came.rbxl` (or `bash scripts/check.sh`, which also runs every check).
2. Open `build/the-way-you-came.rbxl` in Roblox Studio and press Play (F5).
3. For a phone screen use Test > Device. For two players use Test > Clients and Servers: each gets their own house.

Wear headphones. The game is made to be heard.

## What you do

Find the key, find the stairs with the light above the door, and don't go back the way you came. A clock ticks beside the key, so you can hear your way to it. Every floor has more than one way round, and every floor is different.

On the landing between two floors stands a model of the floor you just left. Two pegs walk your minute again and stop at the moment you were closest.

## Controls

| | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Walk | WASD | Left stick | Left thumb |
| Look | Mouse, or left and right arrow | Right stick | Drag on the right |
| Run | Shift | L2 or press the left stick | Run button |
| Use | E | X or A | Use button |
| Settings, leave | Tab | Select | The three dots, top right |

Settings: sound captions on or off, and how strong the fright is (gentle, normal, strong). Gentle is brighter, quieter, and cuts to black instead of showing you its face.

## In Studio

F2, or the small T at the top right, opens a tester list: jump to a floor, take the key, finish a floor, get caught, see it through walls, set the lit windows, leave and come back, forget the save. It only exists in Studio.

## Files

- `docs/vision.md`: what the game should become
- `docs/decisions.md`: every choice, where it comes from, and what speaks against it
- `NOTES.md`: how the code is put together
- `REPORT.md`: a one-minute test, what was measured, what is missing
