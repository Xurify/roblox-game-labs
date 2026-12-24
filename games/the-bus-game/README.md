# The Bus Game

**Drive the school bus with your friends. Get every animal kid home before the storm, and catch the fakes with fake bus cards.**

<img src="docs/pictures/play/1-title.jpg" width="100%" alt="The title: the bus on a village road in the evening, with its lights on.">

<p>
<img src="docs/pictures/play/2-cards.jpg" width="32.6%" alt="A kid waits at the stop with a bus card. Allow it on, or stop a fake.">
<img src="docs/pictures/play/3-eye.jpg" width="32.6%" alt="At the wheel in the evening. A green eye in the mirror shows where a fake sits.">
<img src="docs/pictures/play/4-tree.jpg" width="32.6%" alt="A tree lies on the road, and somebody has to get out and saw it.">
</p>
<p>
<img src="docs/pictures/play/9-wake.jpg" width="32.6%" alt="A kid fell asleep before its stop. Wake it up.">
<img src="docs/pictures/play/7-hand.jpg" width="32.6%" alt="You walk the kid by the hand to its parents at the front door.">
<img src="docs/pictures/play/8-siblings.jpg" width="32.6%" alt="Two hedgehog siblings get off together at their house.">
</p>
<p>
<img src="docs/pictures/play/10-inside.jpg" width="32.6%" alt="Inside the bus: benches with seatbelts, lamps and the long red rug.">
<img src="docs/pictures/play/5-storm.jpg" width="32.6%" alt="A narrow street in the cold blue mist of the storm.">
<img src="docs/pictures/play/12-review.jpg" width="32.6%" alt="The Shift Review back at the workshop: the kids you got home, coins and a drawing.">
</p>

Every picture comes from a real trip.

1 to 4 players. Playing alone is the same game with the same rules.

> **Status, 24 December 2026.** Trips 1 to 15 can be played from start to finish, alone or with friends: the dry town, the flooded town by boat, then the same town under water. So far only our test player has played trips 11 to 15. The sky (16 to 20) and twists for every trip after that are being built.

## How it plays

1. **Pick up the kids.** They wait with their bus cards until you let them on. If a card is fake, stop them.
2. **Drive.** Kids get cold, thirsty, scared, or start a fight. Somebody has to look after them: cocoa from the kettle, a blanket from the pile, a seat beside them.
3. **Catch the fakes.** They copy a kid that is already on board, or turn into the fire extinguisher. Whoever sits at the wheel sees a green eye in the mirror, but only for a moment. Take its hand and put it in the Lost and Found box.
4. **Get out** when a tree lies on the road, a tyre is flat or the tank is empty.
5. **Race the storm.** In a wave you brake and wave the last kids in from the roadside. A kid that freezes needs the heater. If you are too late, the block of ice goes out of the door before Marge sees it.
6. **Bring them home happy.** A kid asleep at its stop has to be woken and walked by the hand to its parents. Several houses each trip, and brothers and sisters get off together. These are private school kids: what bothered them they tell at the door, and the parents call the school. Make up for it first, with care or with one of the five candies in the jar. After five calls you are out of a job.
7. **Read the shift report** at Lou's, take a break, and buy a part for the bus.

Fear takes your courage. When it is gone you curl up on the floor, and a friend has to pull you up. Alone you can get up by yourself, once a trip.

It never ends. Every trip is a little harder than the one before.

## What is in it

| | |
|---|---|
| Kids | hares, snow foxes, hedgehogs and ducklings, each with parents of the same kind |
| Grown-ups | Marge on the radio, Lou in the workshop, Arthur Cole the boss, and Nikita, a fake with terrible disguises who only wants to be a bus driver |
| Dangers | the hitchhiker, somebody tapping at the window, a kitchen fire, a kid in a costume who steals from the bus |
| Parts to buy | 13, from a bell for 20 coins to a wide door for 360 |

## What comes next

| Trips | |
|---|---|
| 6 to 10 | the bus is a boat |
| 11 to 15 | the bus is a submarine, and the kids are half fish |
| 16 to 20 | playable: the bus unfolds wings, houses hang in the air, and on trip 20 you mend the fakes' own school bus |

## Open it

1. Run `bash scripts/check.sh`. It makes `build/the-bus-game.rbxl`. Double-click that file and Roblox Studio opens it.
2. Press Play (F5). While it loads, a drawn bus drives across the page (about half a minute in Studio), then the title comes.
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
