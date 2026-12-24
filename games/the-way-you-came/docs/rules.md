# The rules in code

`docs/design.md` decides, `src/shared/Contract.luau` is what server and client say, this file says where things are.

| File | Job |
|---|---|
| `Sim/Night.luau` | Makes the house of a night. Nights 1 to 5 and four endless ones are pinned as seed + try in `seeds` |
| `Sim/Run.luau` | Everything that happens in a night: doorstep, dolls, limit, front door, traps, crashes, gate, carrying, stars, friends |
| `Sim/Trips.luau` | "One more": who sits where next, what it pays, where the new mousetrap lies. `pinned` = tested rooms |
| `Sim/Crack.luau` | Where two dolls will break each other in the next 6 s: plays the rule ahead on the recorded walk |
| `Sim/Hole.luau` | Where two dolls broke: the hole, and the way round it. `line.samples` is what somebody walked, `line.path` the same round the holes. Dolls, red prints, touches, traps, cracks and test players all read `path`; server and client make it with the same function |
| `Sim/Bots.luau` | Players for the tests: `right`, `wait`, `clumsy`, `slow`, `bold` (looks on the first trip only) |
| `Sim/Check.luau` | Which steps the server believes |
| `Sim/Profile.luau` | What is saved. Old saves keep only their settings |
| `server/Group.luau` | Up to four people in one house: characters, time, saving, tester commands |

## Tools (from the game's folder)

- `lune run scripts/map out.json 1 2 3 4 5 && python scripts/map.py out.json out.png` draws nights from above. Red rings: where a calm player meets doll 1, 2, 3 ... North is up, so left and right are swapped against the view in the game. `4:17` draws night 4 with seed 17.
- `python scripts/seeds.py 3 1 120` looks for fixed seeds that pass the gates of design section 2. Put the seed and the try into `seeds` in `Night.luau`. **Every change to `grow` in `Night.luau` changes the pinned houses**: run this again. The houses are planned with `PLANNED` seconds of open gate, so `Config.GateOpen` moves no wall.
- `lune run scripts/fare` prints how four kinds of players fare on nights 1 to 5.
- `bash scripts/side.sh <script> "<nights>" [runs] [more]` runs a script for many nights, four at a time.
- `bash scripts/side.sh fill "1 2 3 4 6 7 8 9 10 11 12" 40` is the one to look at first: for every trip who gets out, dolls in the house, the longest quiet stretch, buttons; how long one is in sight, then holes and dolls that got past each other. About a minute.
- `bash scripts/side.sh four "1 2 3 4 6 7 8 9 10 11 12 20" 40` plays the same nights with four players who only know what a person knows: careful, hasty, one who waits a lot, one who only looks behind. It says who gets out, how many dolls are in sight, whether you see one go past a hole, and whether anybody is stuck. About two minutes.
- `bash scripts/rooms.sh 6 20` shows for one night what you would see in every room person 2 could sit in.
- `bash scripts/trips.sh 60` measures "One more" on nights 1 to 12: how often each kind of player gets person 1, 2, 3, 4 out.
- `lune run scripts/places 40 7 2` measures every place where person 2 of night 7 could sit. `bash scripts/side.sh pin "7 8" 40` picks the best for persons 2 and 3 and prints the line for `pinned` in `Sim/Trips.luau`. **Run it again after a change to the houses, to the bots, to `Sim/Hole` or to `Config.Porch`.** All 24 nights took about 40 minutes on a busy PC.
- `bash scripts/side.sh cracks "1 2 3 4 6 7 8 9 10 11 12" 10` compares every crack with the crash that came: how early, how far off.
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
- Gate star (night 3): openings by dolls are counted. In on the first, out on the second.
- A treasure is worth 5 buttons. With friends everybody gets the buttons of all.
- A client that never reports a touch is caught anyway after 0.7 s inside a doll.
- Dolls outside on the porch catch nobody and break nobody.
- The front door opens for a doll of yours that goes out or comes in again. Mostly the rhythm has opened it already.
- A hole has one side on which everybody passes it: the right, or the left when the two that broke there had both kept left. So two that meet are always on its two sides, whoever they are.
- Two dolls that would stand in the same place still break beside a hole: you stood about for 15 s, or two trips fall on the same second. That is what you would see, too.
- A second crash within 2.5 studs of a hole makes no new hole.
- A mousetrap that nobody took jumps aside when the floor breaks under it.
- Which way somebody walks shows only later, so the last 82 steps of `path` are written again each time (`Hole.Late`). No doll is nearer than 7.5 s to the end of the walk.
- "Fastest" (`best`) is the time to the first person. Later persons do not count for it.
- A doll that is about to crash is kept by the limit if another one can go instead, so a crack rarely closes for nothing.
