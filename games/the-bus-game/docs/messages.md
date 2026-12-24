# What server and client say to each other

> **The old night game.** The Bus Game is built against [`contract.md`](contract.md). This page goes away together with `server/Trip.luau` and `client/Ride.luau`.

Four remotes in `ReplicatedStorage.Remotes`. The server decides everything; `src/server/Trip.luau` sends, `src/client/Ride.luau` hears.

## Ask (client to server): `FireServer(topic, a, b)`, at most 40 a second

| Topic | a, b | Meaning |
|---|---|---|
| `ready` | | the bus is built on this screen. Until then the figure is held and nothing is accepted. Answer: `night`, `profile`, and `arrived` when a stop is open |
| `wheel` | true / false | sit down at the wheel / get up. At the depot it starts the night. At a stop it sounds the horn and leaves |
| `take` | "tea" "blanket" "lamp" | take one, or put it back when it is already in the hand |
| `give` | rider id | hand it over |
| `cord` | | brake, or drive on |
| `off` | rider id | this one gets off (only after the cord) |
| `roof` | | up or down the ladder |
| `stop` | what, data | a word for the open stop (`kit.ask`) |
| `buy` | part id | at the depot, only the host (the player who has been here longest) |
| `again` | | after the end: the next night, or the same one again when it was lost |
| `test` | what, value | Studio only, see the tester |

## Feel (client to server, unreliable, 10 a second): `FireServer(steer, cameraCFrame, tanHalfWidth, tanHalfHeight)`
Steering -1 to 1, and what this player's picture shows. The server takes the camera's place only when it is within 7 studs of that player's own head, limits the angles, and forgets it after 0.7 s. From this it knows which seats and whether the mirror can be seen.

## Drive (server to client, unreliable, 15 a second): `{ dist, speed, x, hold, picking }`
`dist` seconds of road driven, `speed` 0 to 1, `x` place in the lane (1 = edge, 1.4 = as far as it goes), `hold` seconds the bus still holds its lane alone, `picking` how long the wheel is held to one side at the fork (0.6 = chosen).

## Tell (server to client): `FireClient(topic, data)`

`rider` = `{ id, kind, seed, version, row, side, want?, mood }`. It never says who is wrong. `leg` = `{ kind, seed, length, dist, ending }`, ending "stop", "fork" or "depot".

| Topic | Fields | When |
|---|---|---|
| `night` | `phase, night, stops, leg, x, driver?, riders, people = {{id, item?}}, stop?, since?, bus` | a night begins, or to somebody who just joined: everything there is |
| `profile` | `data` (Sim/Profile.Data), `sale` = the next two parts | after `night`, after buying, after the end |
| `bus` | `regulars = {kind}, parts = {[id]=true}, paint, open, stop?` | the bus itself changed. The same table is `bus` in `night` |
| `bought` | `id` | |
| `people` | `n` | somebody came or went |
| `wheel` | `who?` | who sits at the wheel, nil = nobody |
| `carry` | `who, item?, spilt?` | what somebody holds now |
| `left` | `leg`, `soon?` (tester) | the door is shut, the bus drives off from the depot or a stop |
| `soon` | `id, order, guests, left` | 8 s before a stop: build it |
| `arrived` | `id, at` (server time), `seconds` | it stands, the door opens |
| `stop` | `what, data` | from the open stop's server part (`host.tell`) |
| `board` | rider + `guest?, from?` | a passenger comes along: walks from `from` to the seat. Without `from`: sits there at once |
| `done` | | nothing more to fetch here |
| `horn` | `seconds` | the bus leaves in so many seconds |
| `honk` | | somebody wants to leave with nobody on board |
| `door` | `open` | |
| `sit` | rider + `dark` | somebody sits there who did not get on. Looks like everybody else. `dark`: the light blinked for it |
| `seat` | `id, row, side` | sits somewhere else now. Nobody can see it at that moment |
| `want` | `id, want?` | wants "cold", "thirst", "dark"; nil = gave up |
| `care` | `id, item, honest, slow, by, mood` | got the right thing. `slow` seconds later you can see whether it helps |
| `moods` | `{ [id as text] = 0..1 }` | once a second |
| `rattle` | | the bus lets go of its lane in 3 s |
| `bump` | | beside the road |
| `blink` | | the light goes out for a moment |
| `near` | | somebody sits in row 1 who should not |
| `fork` | `home, next, can` | the bus stands at the fork: coins you have now, coins for each new passenger, may you go on |
| `way` | `way, leg` | "next" or "depot" was chosen |
| `cord` | `on, who?` | stands on the road, door open / drives on |
| `off` | `id, right, seconds` | this one walks out. `right`: it was the wrong one |
| `home` | | at the depot |
| `lost` | `id` | it took the wheel. Comes before `wheel`, so the driver still knows that they drove |
| `end` | `won, people, coins, best, isBest, mark, regular, opened, riders = {{id, kind, version, pay}}, trail = {{t, id, row, side}}, lost?, right, wrong` | right after `home` or `lost`. `trail` = where the ones who never got on sat |
| `no` | | that does not work |

## Order in one night
`night` `profile` … `wheel` `left` (12 s) `soon` `door` `arrived` … `board` … `wheel` `horn` `door` `left` … `sit` `want` `care` `seat` … `fork` `way` … `soon` `arrived` … `way` `door` `home` `end` `profile`, then `again` gives `night`.

## Where the real parts plug in
`src/client/Main.client.luau` (`pick`) takes `src/client/Bus`, `Road` and `Folk` as soon as a module with that name stands there (a file or a folder with `init.luau`), otherwise `src/client/Plain/<Name>`. Nothing else to change. Behind the title only what you see first is made: the bus, `road:load({ "TOWN" })`, `Road.depot()`. Then, while the player walks to the wheel, `road:load({ "SEA" })` and `Folk.load()`. `Road.slice` and `Heaven.budget` are turned up behind the title and down again afterwards. How long each step took stands in the player attribute `Loaded`. Other landscapes and rare passengers carve themselves when they are needed.

### Putting the parts together
We tried this with the bus, the road and the passengers as they were on 2026-12-23, in a copy: a whole night 1 ran.
1. Copy `Bus`, `Road`, `Folk` to `src/client`, the stops to `src/client/Stops`, `src/server/Stops` and `src/shared/Sim/Stops`. A stop is found by its file name; its `number` says when it opens on the line map (`Profile.OPEN`).
2. **One mesh kit for all.** The engine allows eight open EditableMeshes at a time and every copy of `Kit/Mesh.luau` has its own queue of six. Two copies carving at once run into the limit and passengers come out without a body, with only a warning. So replace every copy by one line that returns `src/client/Kit/Mesh.luau`, for example in `Folk/Kit/Mesh.luau`: `return (require :: any)(script.Parent.Parent.Parent.Kit.Mesh)`.
3. The real passengers walk 4 to 6 studs/s and put every `walk` behind the one before. `StopKit` changes that for guests at a stop (the newest one counts), and `kit.pace(i, 13)` makes one hurry. Whoever is still outside when the bus drives off is put on the step.
4. What you hold comes from `Folk/Things.luau` when it is there (`Hands.real`, set in Main). The blanket in the hand is still our own.
5. When the road has a real fork (`setFork`), the driver gets no signs on the screen, only the coins and the key.
6. `Plain/Depot.luau` and `Plain/Parts.luau` stay: Depot is only used without `Road.depot()`, Parts builds the things you can buy.

Seen with the parts of the others and not ours to change (newest look: 2026-12-23, road `b47e83d`, passengers `adc5d69`):
- `Folk.receive(item, honest)` ignores the third value `slow`, see below.
- The mirror stays bright when all lamps are out, although `Mirror.lamp` darkens the colours of its copies. Why was not looked into; the losing scene would gain most from it.
- The mirror shows the curtains even when they are not bought: its copy does not know `setPart`.
- A thirsty passenger coughs twice every 3 s. In one minute of play one of them coughed 13 times.
- `Road.depot()` builds a second depot when the first one has no parent. We park it in ReplicatedStorage, never at `nil`.

What `src/client/Ride.luau` calls. Everything in the second column is only called when the method exists:

| Part | Always | When it exists |
|---|---|---|
| Bus | `new(parent)`, `step(dt)`, `hang[i]` | `setDoor`, `setLamp(row, k)` (row 0 = driver), `setSteer`, `setSpeed(studs a second)`, `lean(-1..1)`, `ringCord()`, `fogWindow(row, side, k)`, `setMirror(models)`, `setLantern(here)`, `setMap(open, now)`, `setPaint(hex)`, `setPart(name, on)` |
| Road | `new(parent)`, `setLeg(kind, seed, studs)`, `setTravel(studs, speed)`, `setSway(x)`, `step(dt)` | `load()`, `setFork(true)` right after `setLeg` for a leg that ends at a fork, `take("L" or "R")` (L = Next stop), `bump(1)`, `drop(model, gone)`, `pull`, `Road.depot()` |
| Folk | `new(parent, kind, seed, version)`, `place`, `walk(points, done)`, `sit(seat, now)`, `want`, `receive(item, honest, slow)`, `clear`, `mood`, `leave(style, done)`, `step(dt)`, `destroy`, `model` | `load()`, `board(row, side, done)`, `take(driver)` |
| Sound | `play(name, volume?)`, `at(name, position, volume?)`, `music("depot", "road", "stop" or nil)` | `has(name)` |

- The rules count the road in seconds, the road wants studs. `Ride.luau` turns one into the other (46 studs a second, softly braking over the last 5 s), so a leg starts at 0 and ends exactly at its length.
- **`receive` has a third value, `slow`**: only so many seconds after the cup is in the hand may you see whether it helps (1.5 s in night 1, up to 6 s late in a long night). A Folk that ignores it shows the sign too early, and long nights get easier than we measured.
- Steering left (-1, key A) at the fork is Next stop, right (+1, key D) is Depot. The signs must stand on those sides.
- `setPart` gets the names of `Profile.PARTS`: stove, red, radio, lights, green, flags, plants, plum, curtains, gold. What the bus does not know is built by `Plain/Parts.luau`. The bus of the road builder has "curtains", "plant" and "bunting" itself; they stay hidden until curtains, plants and flags are bought. Its mirror still shows the curtains then.
