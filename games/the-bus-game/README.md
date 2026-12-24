# The Bus Game

**Drive the school bus with your friends. Get every animal kid home before the storm, and catch the aliens with fake bus cards.**

<img src="docs/pictures/new/bus.jpg" width="100%" alt="The school bus: round, yellow and green, with headlamps for eyes.">

<p>
<img src="docs/pictures/new/inside.jpg" width="49.4%" alt="Inside: red curtains, lamps like flowers, a long carpet.">
<img src="docs/pictures/new/street.jpg" width="49.4%" alt="The town in the evening sun, before the storm.">
</p>
<p>
<img src="docs/pictures/new/storm.jpg" width="49.4%" alt="The same town when the storm comes closer.">
<img src="docs/pictures/new/face.jpg" width="49.4%" alt="The bus from the front.">
</p>

1 to 4 players. Playing alone is the same game with the same rules.

> **Status, 24 December 2026.** The dry town, trips 1 to 5, can be played from start to finish. It is not polished yet, and nobody has judged the sounds by ear. The boat is only begun, and the submarine and the sky are plans.

## How it plays

1. **Pick up the kids.** They wait with their bus cards until you let them on. If a card is fake, stop them.
2. **Drive.** Kids get cold, thirsty, scared, or start a fight. Somebody has to look after them: cocoa from the kettle, a blanket from the pile, a seat beside them.
3. **Catch the aliens.** They copy a kid that is already on board, or turn into the fire extinguisher. Whoever sits at the wheel sees a green eye in the mirror, but only for a moment. Grab it and put it in the Lost and Found box.
4. **Get out** when a tree lies on the road, a tyre is flat or the tank is empty.
5. **Race the storm.** In a wave you brake and wave the last kids in from the roadside. A kid that freezes needs the heater. If you are too late, the block of ice goes out of the door before Marge sees it.
6. **Bring them home.** A kid asleep at its stop is carried to its parents.
7. **Read the shift report** at Lou's, take a break, and buy a part for the bus.

Fear takes your courage. When it is gone you curl up on the floor, and a friend has to pull you up. Alone you can get up by yourself, once a trip.

It never ends. Every trip is a little harder than the one before.

## What is in it

| | |
|---|---|
| Kids | hares, snow foxes, hedgehogs and ducklings, each with parents of the same kind |
| Grown-ups | Marge on the radio, Lou in the workshop, Arthur Cole the boss, and Nikita, an alien with terrible disguises who only wants to be a bus driver |
| Dangers | the hitchhiker, somebody tapping at the window, a kitchen fire, a kid in a costume who steals from the bus |
| Parts to buy | 13, from a bell for 20 coins to a wide door for 360 |

## What comes next

| Trips | |
|---|---|
| 6 to 10 | the bus is a boat |
| 11 to 15 | the bus is a submarine, and the kids are half fish |
| 16 and on | houses in the air, and the aliens' own school bus |

## Open it

1. Double-click `latest/the-bus-game.rbxl` at the top of this repository. Roblox Studio opens it. To build it yourself, run `bash scripts/check.sh`; it makes `build/the-bus-game.rbxl`.
2. Press Play (F5). The first picture is a wet windscreen while things are being built, then the title comes.
3. F2, or the small T, opens a list for testing: other trips, dangers, coins, and every sound.

To try it with two players: Test tab, Clients and Servers.

## Read more

- [The plan](docs/design.md): what the game is
- [Dangers](docs/dangers.md) and [repairs, petrol, courage](docs/wear.md)
- [Story and stages](docs/story.md)
- [Every word in the game](docs/copy.md)
- [Why things are the way they are](docs/decisions.md), with sources
- [What the first playtest said](docs/playtest-1.md), and [the sounds](docs/sounds.md)
- [How the seven parts fit together](docs/contract.md), for whoever builds it

`docs/messages.md`, `stops.md` and `stop-interface.md` belong to the older version.

## Develop

- `python scripts/fair.py 600` plays 600 trips for each kind of simulated player and prints the fairness table.
- `bash scripts/play.sh <name> 420 "first = true"` plays a whole trip with real keys in a hidden Studio and takes pictures. `"trips = 1, trip = 4"` plays trip 4.
- `bash scripts/friends.sh 2 310 <new folder>` does it with two players and compares what both of them saw.
- `bash scripts/world.sh` walks against every wall and says where you can get through.
- `bash scripts/demo.sh Folk` shows one part alone and takes its pictures. `SHOW=kinds` shows only the kids.
- Tools come from rokit (`~/.rokit/bin`): rojo, lune, selene, stylua, luau-lsp.
- Optional live sync: `rojo serve`, plus the Rojo Studio plugin (`rojo plugin install`).
- `src/shared` maps to ReplicatedStorage.Shared, `src/server` to ServerScriptService.Server, `src/client` to StarterPlayerScripts.Client.
- Pure game logic lives in `src/shared/Sim`; Lune specs in `tests/` cover it.
