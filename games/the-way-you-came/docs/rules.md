# The rules in code

`docs/design.md` decides, `src/shared/Contract.luau` is what server and client say, this file says where things are.

| File | Job |
|---|---|
| `Sim/Night.luau` | Makes the house of a night. Nights 1 to 5 and four endless ones are pinned as seed + try in `seeds` |
| `Sim/Run.luau` | Everything that happens in a night: doorstep, dolls, limit, front door, traps, crashes, gate, carrying, stars, friends |
| `Sim/Bots.luau` | Players for the tests: `right`, `wait`, `clumsy`, `slow` |
| `Sim/Check.luau` | Which steps the server believes |
| `Sim/Profile.luau` | What is saved. Old saves keep only their settings |
| `server/Group.luau` | Up to four people in one house: characters, time, saving, tester commands |

## Tools (from the game's folder)

- `lune run scripts/map out.json 1 2 3 4 5 && python scripts/map.py out.json out.png` draws nights from above. Red rings: where a calm player meets doll 1, 2, 3 ... North is up, so left and right are swapped against the view in the game. `4:17` draws night 4 with seed 17.
- `python scripts/seeds.py 3 1 120` looks for fixed seeds that pass the gates of design section 2. Put the seed and the try into `seeds` in `Night.luau`. **Every change to `grow` in `Night.luau` changes the pinned houses**: run this again. The houses are planned with `PLANNED` seconds of open gate, so `Config.GateOpen` moves no wall.
- `lune run scripts/fare` prints how four kinds of players fare on nights 1 to 5.
- `lab/routes/the-way-you-came.luau` plays nights 1 to 3 with real keys, `lab/routes/caught` the awkward moments.

## Choices the design left open

- A narrow piece leaves 3.8 studs free, not 5. At 5, two bodies on their right sides pass 3 studs apart and never touch.
- Leaving through the open front door without the person starts the night over. Nobody can be locked out.
- The front door waits 5 s for friends who are still on the porch.
- A doll that is in sight is never taken out by the limit; it goes as soon as nobody sees it, so for a moment there can be one more.
- A doll stands on the porch 1.2 s before its step, so you see it when the door opens. It counts, can be touched and catches only from the step on.
- Gate star (night 3): openings by dolls are counted. In on the first, out on the second.
- A treasure is worth 5 buttons. With friends everybody gets the buttons of all.
- A client that never reports a touch is caught anyway after 0.7 s inside a doll.
