# The rules in code

`docs/design.md` decides, `src/shared/Contract.luau` is what server and client say, this file says where things are.

| File | Job |
|---|---|
| `Sim/Night.luau` | Makes the house of a night. Nights 1 to 5 and four endless ones are pinned as seed + try in `seeds` |
| `Sim/Run.luau` | Everything that happens in a night: doorstep, dolls, limit, front door, traps, crashes, gate, carrying, stars, friends |
| `Sim/Fit.luau` | Puts the wardrobes and the second lock into a finished house. Uses no chance and moves no wall, so the pinned houses stay as they are |
| `Sim/Trips.luau` | "One more": who sits where next, what it pays, where the new mousetrap lies. `pinned` = tested rooms |
| `Sim/Crack.luau` | Where two dolls will break each other in the next 6 s: plays the rule ahead on the recorded walk |
| `Sim/Bots.luau` | Players for the tests: `right`, `wait`, `clumsy`, `slow`, `bold` (looks on the first trip only) |
| `Sim/Check.luau` | Which steps the server believes |
| `Sim/Profile.luau` | What is saved. Old saves keep only their settings |
| `server/Group.luau` | Up to four people in one house: characters, time, saving, tester commands |

## Tools (from the game's folder)

- `lune run scripts/map out.json 1 2 3 4 5 && python scripts/map.py out.json out.png` draws nights from above. Red rings: where a calm player meets doll 1, 2, 3 ... North is up, so left and right are swapped against the view in the game. `4:17` draws night 4 with seed 17.
- `python scripts/seeds.py 3 1 120` looks for fixed seeds that pass the gates of design section 2. Put the seed and the try into `seeds` in `Night.luau`. **Every change to `grow` in `Night.luau` changes the pinned houses**: run this again. The houses are planned with `PLANNED` seconds of open gate, so `Config.GateOpen` moves no wall.
- `lune run scripts/fare` prints how four kinds of players fare on nights 1 to 5.
- `bash scripts/trips.sh 60` measures "One more" on nights 1 to 12: how often each kind of player gets person 1, 2, 3, 4 out.
- `lune run scripts/places 40 7 2` measures every place where person 2 of night 7 could sit. `lune run scripts/pin 40 7` picks the best for persons 2 and 3 and prints the line for `pinned` in `Sim/Trips.luau`. **Run it again after a change to the houses, to the bots or to `Config.Porch`.**
- `lune run scripts/fill` counts the dolls in the house on every trip.
- `lune run scripts/cracks 10` compares every crack with the crash that came: how early, how far off.
- `lune run scripts/hides 1 2 3` prints where wardrobes and locks stand. `lune run scripts/planes` lists faces that lie in the same plane and would flicker, from the real builders. `lune run tests/one hide` runs one spec with times.
- `bash scripts/quick.sh` formats, lints and checks types only.
- `lab/routes/the-way-you-came.luau` plays with real keys: night 1 and night 2 with two people each, then night 2 again, caught on the second trip (`PLAN` at the top), `lab/routes/caught` the awkward moments.

## The states of a night

`run` -> somebody steps out with the person -> `choose` -> "One more" -> `enter` -> first step over the doorstep -> `run`.
`run` -> everybody caught -> `over` -> on the first trip the same house again, on a later one `out`. "Stop" -> `out`.

- On the porch the night runs on by `Config.Porch` (7.5 s) within `Config.Ask` (1.2 s). Then `pausedAt` is set and every clock stands until the first step over the doorstep. `resume` moves every start time by the difference, exactly like the pause button. For somebody who goes in again within 7.5 s that difference is below 0.
- In the recorded walk you stand beside the door for these 7.5 s, another place on every trip (`BESIDE`). Where you really stand is in front of the door, and there a doll would stand in your face.
- Everything a trip earns goes to `run.hold` when somebody is out. What a player carries is `have`. "buttons" tells the sum.

## Choices the design left open

- A narrow piece leaves 3.8 studs free, not 5. At 5, two bodies on their right sides pass 3 studs apart and never touch.
- Leaving through the open front door without the person starts the night over. Nobody can be locked out.
- The front door waits 5 s for friends who are still on the porch.
- A doll that is in sight is never taken out by the limit; it goes as soon as nobody sees it, so for a moment there can be one more.
- A doll stands on the porch 1.2 s before its step, so you see it when the door opens. It counts, can be touched and catches only from the step on.
- A wardrobe counts as a wall in `House.between`: touching, close passes, crashes, cracks, seeing and hearing all follow from that one place.
- With two locks an opening by a double counts only when both are turned. Dolls turn them at the times you did, so if you turned the second in time once, your doubles open the gate every 15 s.
- Gate star (night 3): openings by dolls are counted. In on the first, out on the second.
- A treasure is worth 5 buttons. With friends everybody gets the buttons of all.
- A client that never reports a touch is caught anyway after 0.7 s inside a doll.
- Dolls outside on the porch catch nobody and break nobody.
- The front door opens for a doll of yours that goes out or comes in again. Mostly the rhythm has opened it already.
- "Fastest" (`best`) is the time to the first person. Later persons do not count for it.
- A doll that is about to crash is kept by the limit if another one can go instead, so a crack rarely closes for nothing.
