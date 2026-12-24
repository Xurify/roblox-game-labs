# How to build a stop

> **The old night game.** Places of The Bus Game follow [`contract.md`](contract.md), part 4.

A stop is three files with the same name. The game finds them by that name; there is no list to edit.

| File | What it does | Returns |
|---|---|---|
| `src/shared/Sim/Stops/<Id>.luau` | the pure rule and all numbers. No Roblox globals, so tests can play it | `Rule` |
| `src/server/Stops/<Id>.luau` | small: listens to players, asks the rule, says who comes along | `{ new = (host, plan) -> ServerPart }` |
| `src/client/Stops/<Id>.luau` | what you see and hear | `{ new = (kit, plan) -> ClientPart }` |

All types with a comment on every field: [`src/shared/StopTypes.luau`](../src/shared/StopTypes.luau). Complete small example: the three files named **Shelter**.
Bigger stops may have more files; name them `<Id>Something.luau` next to the first and require them by path (they are skipped because they return no `new` or no `number`). Put a spec in `tests/stop-<id>.spec.luau`.

## Where
- The bus stands at the origin and faces -Z. Floor y = 0, ground y = **-1.5**. The door is on the right side (+X). You step out at `BusPlan.STEP_OUT` = (12, -1.5, -16).
- **Your free area is `BusPlan.STOP`: x 10 to 230, z -130 to 90, y -60 to 140.** That is 220 x 220 studs. Everything people can walk on is in there.
- Nothing at x < 10, not even a branch: that is road and bus. Pure scenery without collision may stand out to x 420.
- `BusPlan.CLEAR` = 6 studs around STEP_OUT stay flat and empty. Everybody gets on and off there.
- The road builder's landscape is cleared inside the area while a stop is there, and stays everywhere else.
- Flat invisible floor at y = -1.5 is there for you. With `ownGround = true` in the rule you build all ground yourself (it must meet y = -1.5 at STEP_OUT). Who falls below y = -80 is put back at the door.

## When
1. About 8 s before the bus arrives every client gets the plan and calls `new(kit, plan)`. Build in slices: `task.wait()` after about 4 ms of work, `new` may take up to 5 s.
2. Build it **where it stands when the bus is there**. The game itself rolls `kit.place` in with the road for the last seconds, and out again. So nothing in it may be welded to something outside, and nothing in it should move by itself before `arrived()`. All parts Anchored.
3. `arrived()`: the bus stands, the door opens, `now()` starts at 0.
4. People go out, do your thing, and come back. For every passenger won the server part calls `host.bring(i, from)`. The game walks the figure to its seat.
5. The bus leaves when somebody takes the wheel and everybody is in (or 6 s after the first horn), or when `seconds` are over. The horn sounds 10 s before the end. Who is still outside then is put into the bus. Call `host.done()` when nothing is left to fetch: the bus calls people in.
6. `leaving()`, the place rolls away for about 4 s, then `kit.place` is destroyed and `destroy()` is called.

## Who comes along
- `host.guests` are the `order.most` passengers (1 to 3) this stop may give. You decide how many are won and how. `guest = { kind, seed, version }`.
- `kit.figure(i, cframe)` puts guest i in the world, sitting on that cframe (feet about 2 studs lower), looking along its -Z. You may call `figure:walk(points, done)`, `figure:mood(k)`, `figure:lean(x)` on it (with a colon). The newest `walk` counts, so you may call it again and again to let somebody follow. The passengers are slow (4 to 6 studs/s, you walk 14): `kit.pace(i, 13)` makes one hurry. After `host.bring(i)` your `hear("aboard", i)` is called: from then on leave it alone.
- You never have to show a guest before it is won: without a figure the game makes one at `from`.
- Never fewer than one guest for somebody who tried at all. A failed stop costs passengers, never the night.
- The wrong one has nothing to do with stops. Do not hint at it.

## Talking
- `kit.ask(what, data)` goes to `ask(player, what, data)` on the server; at most 20 a second for each player.
- `host.tell(what, data)` goes to `hear(what, data)` on every client, `host.tell(what, data, player)` to one.
- The game itself says two words: `hear("aboard", i)` when guest i was brought, and `hear("state", data)`, see next line.
- `state()` on the server is sent as `hear("state", data)` to somebody who joins in the middle. Without it they see the plan as new.
- Times: `host.now()` and `kit.now()` are the same clock.
- The server never trusts a position in `data`. Use `host.near(player, spot, range)`.

## Hands and camera
- `kit.use(at, range, icon, act)`: works with E, gamepad X and a thumb button. Icons live in `src/client/HudIcons.luau`; use an existing name, or tell the joiner what you need: come, take, pull, push, turn, look, throw, open.
- First person is normal. `kit.view("third")` for a place that has to be seen from outside. It goes back by itself in the bus.
- `kit.hold(true)` stops the feet, not the head.
- No text on the screen. A stop explains itself by what it looks like.

## Difficulty
`order.hard` runs from 0 (first time ever: nobody can fail) to 1. `order.players` is 1 to 4. A stop must be winnable alone at every `hard`; with four it may ask for more hands, never for more waiting.
Measure in your spec with a simulated player: at `hard = 0` they bring everybody back in at most 40 s, at `hard = 1` in at most 85 s.

## Try it
In Studio: F2, then the name of the stop. In a lab route:
```lua
game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20):WaitForChild("Ask", 20):FireServer("test", "stop", { id = "Shelter", hard = 0.5, most = 3 })
```
`hard` and `most` can be left out. `FireServer("test", "leave")` ends it. Two seconds after the command the bus stands there and the door is open.
