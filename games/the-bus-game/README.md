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

> **Not finished.** The new game is being built right now, in seven parts. The pictures show parts that are done but not joined yet. What you can open in this folder today is an older version in a plain stand-in bus.

## How it plays

1. **Pick up the kids** at school and look at their bus cards.
2. **Drive.** Kids get cold, thirsty, scared, or start a fight. Somebody has to look after them.
3. **Catch the aliens.** One has a fake card, one jumps on in the storm. They turn into other kids, or into the fire extinguisher. Whoever sits at the wheel sees a green eye in the mirror, but only for a moment.
4. **Get out** when a tree lies on the road, and saw it up together.
5. **Race the storm** and pull the last kids in from the roadside.
6. **Build your bus.** After every trip you drive into Lou's workshop, buy a part and bolt it on.

It never ends. Every five trips the town floods a bit more, and the bus turns into a boat, then a submarine.

## What is planned

| Trips | |
|---|---|
| 1 to 5 | the dry town, being built now |
| after that | petrol stations, repairs, and a kid in a costume who steals things from the bus |
| 6 to 10 | the bus is a boat |
| 11 to 15 | the bus is a submarine, and the kids are half fish |
| 16 and on | houses in the air, and the aliens' own school bus |

## Open it

1. Run `bash scripts/check.sh`. It makes `build/the-bus-game.rbxl`.
2. Double-click that file. Roblox Studio opens it.
3. Press Play (F5).

To try it with two players: Test tab, Clients and Servers.

## Read more

- [The plan](docs/design.md): what the game is
- [Dangers](docs/dangers.md) and [repairs, petrol, courage](docs/wear.md)
- [Story and stages](docs/story.md)
- [Every word in the game](docs/copy.md)
- [Why things are the way they are](docs/decisions.md), with sources
- [How the seven parts fit together](docs/contract.md), for whoever builds it

`docs/messages.md`, `stops.md` and `stop-interface.md` belong to the older version.

## Develop

- `python scripts/fair.py 600` plays 600 nights for each kind of simulated player and prints the fairness table.
- `python lab/playtest.py the-bus-game --routes lab/routes-extra/the-bus-game-night --seconds 400 --out lab/out/night` (from the root of the repository) plays a night with real keys in a hidden Studio and takes pictures.
- `bash lab/routes-extra/the-bus-game-moments/run.sh <name> "leave arrive" 100` films changes of place and fails when the camera jumps. `lab/routes-extra/the-bus-game-ui` paints interface pieces without Studio. `python lab/sound_play.py the-bus-game-sound 210 <name>` draws what can be heard.
- `bash scripts/demo.sh Plain` shows one part alone in a hidden Studio and takes its pictures (`docs/contract.md`, "Showing one part alone").
- Tools come from rokit (`~/.rokit/bin`): rojo, lune, selene, stylua, luau-lsp.
- Optional live sync: `rojo serve`, plus the Rojo Studio plugin (`rojo plugin install`).
- `src/shared` maps to ReplicatedStorage.Shared, `src/server` to ServerScriptService.Server, `src/client` to StarterPlayerScripts.Client.
- Pure game logic lives in `src/shared/Sim`; Lune specs in `tests/` cover it.
