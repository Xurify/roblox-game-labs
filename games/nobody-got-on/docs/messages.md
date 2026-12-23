# What server and client say to each other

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
| `lost` | `id` | it took the wheel |
| `end` | `won, people, coins, best, isBest, mark, regular, opened, riders = {{id, kind, version, pay}}, trail = {{t, id, row, side}}, lost?, right, wrong` | right after `home` or `lost`. `trail` = where the ones who never got on sat |
| `no` | | that does not work |

## Order in one night
`night` `profile` … `wheel` `left` (12 s) `soon` `door` `arrived` … `board` … `wheel` `horn` `door` `left` … `sit` `want` `care` `seat` … `fork` `way` … `soon` `arrived` … `way` `door` `home` `end` `profile`, then `again` gives `night`.

## Where the real parts plug in
`src/client/Main.client.luau` takes `src/client/Bus`, `Road`, `Folk` and `Sound` as soon as a module with that name stands there, otherwise `src/client/Plain/<Name>`. Nothing else to change. All are called with a colon. Calls that are not in the first agreement are only made when the method exists:
- Bus: `setSpeed(studs)`, `lean(-1..1)`, `setLantern(here)`, `setMap(open, now)`, `setPaint(hex, name)`, `hang[i]` (places where regulars hang something).
- Road: `setBend(-1..1)`.
- Folk: `receive(item, honest, slow)`: the third value says after how many seconds the sign may be seen. A Folk module that ignores it shows the sign too early, and later nights get too easy. `model` is needed for the mirror and for standing on the road behind the bus.
- Sound: `play(name, volume?)`, `at(name, position, volume?)`, `music(name?)`, `has(name)`.
