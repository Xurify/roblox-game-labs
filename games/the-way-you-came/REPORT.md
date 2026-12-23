# The Way You Came: report on step 1

Chapter 1, endless floors, one player. Written 2026-12-23.

## 1. Open it

- Place: `games/the-way-you-came/build/the-way-you-came.rbxl`. Double-click it, wait for Studio, press Play (F5). Wear headphones.
- Phone: Test > Device, then Play.
- Two players: Test > Clients and Servers. Each gets their own house in this step.

## 2. One-minute test, and one minute more

1. **0 s.** The house at night, from outside. Press any key.
2. **5 s.** You stand in the entrance. Through the doorway and a window you see across the courtyard to a lit room on the other side. That is where the key is.
3. **7 s.** Walk to the doorway and press E at the lamp beside it. It stays on. Do the same with the lamps in the hall.
4. **30 to 50 s.** Follow the hall to the glass room. Press E at the cord: a little lift starts to climb, notch by notch.
5. **60 s after your first step.** A door opens where you came in. Look across the courtyard: it stands in the doorway you lit, the light goes out, and it walks on through the hall you were just in.
6. **70 s.** The lift arrives. Take the key, leave by the other side, go through the red door with the light above it.
7. **100 s.** On the landing stands a model of the floor. Two pegs walk your way again and stop where you were closest, with one line about it. Then climb.

To be caught on purpose: stand still in a hall you walked through, and wait.

F2 (Studio only) jumps to any floor, hands you the key, finishes a floor, lets it catch you, sets the number of lit windows, and leaves and comes back with your save.

## 3. Checked

`bash scripts/check.sh` passes: format, lint, strict types, build, and 51 tests (15, plus 6 run side by side on six batches of floors).

**Without Roblox, in the tests**

| Wanted | Result |
|---|---|
| 3,000 generated floors, each finishable at walking speed with its margin | Yes, all of them |
| Rooms never overlap, the key's room has one way in, there is always a second way round | Yes, on all 3,000 |
| It walks your path within half a stud, with your stops, doors and switches in order | Yes |
| Never more than 45 s without a sign of it, once it is in | Yes, on all 3,000 |
| A climb of 30 floors | Yes |
| On floor 1 a lamp is within reach before 10 s | Yes, about a second's walk from the start |

**In Roblox Studio, played by a script with real key presses**

| Wanted | Result |
|---|---|
| First action within 10 s | 3 s after you are in the house |
| First sign of it within 75 s | 60 s |
| Never more than 45 s without a sign | Longest gap on floor 1: 5 to 10 s |
| Floor 1 in about 2 minutes | 95 s, by a player who knows the way |
| A floor loads within 2 s | Floor 1: 0.6 to 1.2 s. Floor 2: 0.2 to 0.4 s. A great floor 9 once took 2.0 s. In the two-player test, with three Studios open at once: 1.0 and 1.1 s, and 1.9 and 2.1 s in an earlier run |
| No script errors | None on a desktop screen, on a phone screen (iPhone XR), when caught, on a tour of 18 kinds of room, or with two players |
| Two players, each in their own house | Yes. Different houses, 8,000 studs apart, each with only their own one behind them |
| The next doorway can be made out in every room with the lamps off | Yes, in all 18 kinds. Measured on the pictures: the door stands out by 49 to 164 of 255 levels of brightness |
| 60 frames per second | **Not proven.** The game's own work takes 1.0 ms and Roblox's drawing work 6.1 ms in 95 of 100 frames, and 16.7 ms are allowed. The time on the graphics card could not be read, and test windows were held at 15 frames per second |
| No stutter while walking | Nearly. In the last measured minute and a half 8 of 5,213 steps took longer than 25 ms, most of them in the first seconds. The longest took 93 ms, with less than 1 ms of it in the game's scripts. Two other test Studios were running at the time |

## 4. Not done, not proven

- **Whether it is scary.** No test can say. A person has to play it, alone, with headphones. Ask them where they looked back, and whether they wanted one more floor.
- **How it sounds.** Every sound is made in code and plays without errors, but nobody has listened to the mix yet. Loudness, the muffling through walls and the steps behind you need ears.
- **A quick player can miss it.** On floor 1 the lift makes you wait at the window until it comes, up to about 40 seconds. From floor 2 on, someone who finds the key fast is gone before it walks in, and the replay says so. Whether that feels like a win or like nothing happened is a question for a person.
- **60 frames per second on a real screen, and on a real phone.** See the table above. Studio's Stats view shows the number while you play.
- **A gamepad.** The buttons are bound, and nobody has pressed them.
- **A published place.** Furniture and patterns are made with Roblox's mesh and image tools, which the owner has to allow for a published experience. Without them it should fall back to plain blocks and flat colours. I haven't tested that.
- **Saves** were tested in memory only, because Studio has no saved data for a place that isn't published.
- **Left for later steps:** chapters 2 to 5, friends in one house, a director that sets the pace, a shop. A house already belongs to a group with a list of players and a list of the ones behind them.
