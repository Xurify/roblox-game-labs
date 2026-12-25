# The Way You Came

Sneak into a giant dollhouse, carry a lost person out, get past the dolls that copy everything you did 15 seconds ago, and decide whether you go back in for one more.

The dolls are you. They wear your clothes and walk your exact steps. How hard a night gets depends on how you walked in.

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="docs/pictures/1-title.jpg" alt=""><br>The house at night, and the most people you ever got out in one night.</td>
<td width="50%" valign="top"><img src="docs/pictures/2-find.jpg" alt=""><br>Follow the yarn to the person. This is Leah.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="docs/pictures/3-doll.jpg" alt=""><br>Your first doll comes in, 15 seconds after you.</td>
<td width="50%" valign="top"><img src="docs/pictures/5-eyes.jpg" alt=""><br>Pass one closely and it opens its eyes.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="docs/pictures/9-crack.jpg" alt=""><br>The floor breaks open where two of your dolls are about to meet.</td>
<td width="50%" valign="top"><img src="docs/pictures/6-crash.jpg" alt=""><br>They break each other. That pays.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="docs/pictures/7-trap.jpg" alt=""><br>A mousetrap goes on your own footprints.</td>
<td width="50%" valign="top"><img src="docs/pictures/10-one-more.jpg" alt=""><br>Out with somebody. Somebody else is still in there.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="docs/pictures/8-caught.jpg" alt=""><br>Caught. Two seconds later you are back on the porch.</td>
<td width="50%" valign="top"><img src="docs/pictures/4-result.jpg" alt=""><br>The whole night from above, every trip in its own colour.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="docs/pictures/11-lost.jpg" alt=""><br>Caught on a later trip: the buttons of tonight are gone, the people stay saved.</td>
<td width="50%" valign="top"><img src="docs/pictures/12-phone.jpg" alt=""><br>The same question on a phone.</td>
</tr>
</table>

## Play

1. Run `bash scripts/check.sh`. It checks everything and builds the place.
2. Open `build/the-way-you-came.rbxl` in Roblox Studio and press Play (F5).
3. For a phone screen use Test > Device. For two to four players use Test > Clients and Servers: everybody is in the same house.

Wear headphones.

## How to play

- Go in and follow the yarn. Walk into the person to pick them up, then walk back to the front door.
- 15 seconds after you went in, your first doll comes in and walks where you walked. Then one more every 15 seconds.
- Red footprints: a doll is about to step there. White footprints: you walked there, so a doll will too.
- The front door is locked. It only opens when a doll comes in. Listen for the knock, step aside, let the doll in, then slip out. You have about four seconds.
- Red light from a crack in the floor: two of your dolls will meet there in a few seconds and break each other. That pays buttons, three times a trip, and so does passing one closely.
- The button dances when there is nothing else to use. Your dolls dance on the same spot later.
- The house lies to you. The dolls and the red footprints never do.
- A mousetrap goes on your own footprints. The next doll that steps there breaks, and that pays too.
- A lever opens the gate for 6 seconds. Your dolls pull it again when they get there, and that is how you get back out.
- Out with somebody: they are safe for good. Now choose. "Stop" puts your buttons into the jar. "One more" sends you back into the same house for the next person, who pays more. Your dolls keep walking, and there are more of them.
- Caught on the first trip: you are back on the porch in about two seconds, and the house is the same. Caught later: the people you saved stay saved, the buttons of this night are gone.
- The number to beat is how many people you get out in one night. Your best stands on the title from the second night on.

Every person you save gives you something to wear. Your dolls wear it too.

## Controls

| | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Walk | WASD | Left stick | Left thumb |
| Look | Mouse, or left and right arrow | Right stick | Drag on the right |
| Set the trap, pull the lever | E | X or A | The round button |
| Dance | Q | Y | The round button |
| One more, Stop | E, Q | A on the button | The buttons |
| Pause and settings | Tab or P | Select | The pause button |

Settings: sound, how scary it is (1 to 3), look speed, captions for sounds. Alone, the pause really stops the night.

## In Studio

F2, or the small T at the top, opens a tester list: go to any night, get the person, the treasure or a trap, bring the next doll, get caught, out with the person and choose, straight to the third trip, two dolls about to crash, fill the jar, get all gifts, leave and come back, forget the save. It only exists in Studio.

## Files

- `docs/design.md`: the rules and the look. It wins every argument
- `docs/rules.md`: where the rules are in the code, and the tools for the houses
- `docs/decisions.md`: every choice, where it comes from, and what speaks against it
- `docs/sounds.md`: every sound with its number
- `NOTES.md`: how the code is put together
- `REPORT.md`: a one-minute test, what was measured, what is missing
- `INSPIRATION.md`: games and films we learned from
