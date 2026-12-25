# Roblox Game Labs

Sixteen playable Roblox prototypes and one set of mock-ups, all in `games/`. Everything you see is built from code: no free models, no bought art. The Bus Game and The Way You Came use recorded sounds from Roblox's own library, the others still use the simple sounds built into Roblox. Every game can be played alone: in eleven of them bots fill the empty places, and in The Way You Came your own dolls do.

| Game | In one line | Score |
|---|---|---|
| [The Bus Game](#the-bus-game) | Drive the school bus with friends, get every animal kid home before the storm, catch the fakes | in work |
| [The Way You Came](#the-way-you-came) | Carry somebody out of a dollhouse, past dolls that repeat your every step | new, not scored |
| [Set the Alarm](games/five-more-minutes/README.md) | Whatever you hold in your dream when the alarm rings comes home with you | first version |
| [The Other Family](games/the-other-family/README.md) | Two families in one house who cannot see each other scare each other out | first version |
| [Thimble Town](games/smaller/README.md) | You are shrinking: grab something while you are big and carry it to the tiny town | first version |
| [Don't Touch the Carpet](games/dont-touch-the-carpet/README.md) | A horror game that does not exist yet | mock-ups only |
| [Dodgeblitz Arena](#dodgeblitz-arena) | Dodgeball where a perfect catch is the best attack | 8.9 |
| [Chaos Channel](#chaos-channel) | A 1970s variety show that tries to knock you out | 8.8 |
| [Primal Hunt](#primal-hunt) | Four hunters against one beast that grows | 8.8 |
| [Sandsail Corsairs](#sandsail-corsairs) | Captain a six-legged ship across a comic-book desert | 8.8 |
| [Catalyst Isles](#catalyst-isles) | Six elements that react with each other and the ground | 8.7 |
| [Doppel Agents](#doppel-agents) | Eight spies hide among guests who all look the same | 8.7 |
| [Anvil Brawl](#anvil-brawl) | Forge a ridiculous weapon, then fight with it | 8.5 |
| [Cloudwright](#cloudwright) | Fly a wooden airship and bring the wrecks home | 8.5 |
| [Prop Panic](#prop-panic) | You are a toy. Hold still | 8.5 |
| [Frostline Express](#frostline-express) | Eight people keep a train running. Two of them are lying | 8.3 |
| [Scrap Titans](#scrap-titans) | Rip a part off, bolt it on, fight something bigger | new version, not scored yet |

Scores are out of 10, from independent AI testers on 2026-12-23. They are only a hint: a person has played four of the games so far. Scrap Titans and Catalyst Isles were too busy. The Way You Came and The Bus Game had a long list of faults, and most of the work since then went into that list. The pictures were taken by the test tools during real play. Details: [docs/SCORES.md](docs/SCORES.md).

[Why it works this way](docs/DECISIONS.md) · [Play](#play) · [Where things are](#where-things-are) · [Work on a game](#work-on-a-game)

## The Bus Game

**Drive the school bus with your friends. Get every animal kid home before the storm, and catch the fakes with fake bus cards.**

<img src="games/the-bus-game/docs/pictures/scenes/viaduct.jpg" width="100%" alt="The bus drives home past sheep, and a train crosses the viaduct.">

<p>
<img src="games/the-bus-game/docs/pictures/scenes/cards.jpg" width="32.6%" alt="Kids hold up their bus cards at the school gate.">
<img src="games/the-bus-game/docs/pictures/scenes/home-together.jpg" width="32.6%" alt="A hedgehog kid and a duckling at the door with their parents.">
<img src="games/the-bus-game/docs/pictures/scenes/fake.jpg" width="32.6%" alt="A fake is stopped and pops out of its costume.">
</p>
<p>
<img src="games/the-bus-game/docs/pictures/scenes/tree.jpg" width="32.6%" alt="A fallen tree blocks the road, and the crew gets out.">
<img src="games/the-bus-game/docs/pictures/scenes/benches.jpg" width="32.6%" alt="Kids on the benches with their seatbelts on.">
<img src="games/the-bus-game/docs/pictures/scenes/storm-behind.jpg" width="32.6%" alt="The storm fills the sky behind the bus.">
</p>
<p>
<img src="games/the-bus-game/docs/pictures/scenes/boat-lantern.jpg" width="32.6%" alt="Lantern House at night, seen from the water.">
<img src="games/the-bus-game/docs/pictures/scenes/lantern-house.jpg" width="32.6%" alt="Lantern House, the last stop, lights up as the sky turns dark.">
<img src="games/the-bus-game/docs/pictures/scenes/nikita.jpg" width="32.6%" alt="Nikita in his yellow raincoat, with the crew and the boss behind him.">
</p>
<p>
<img src="games/the-bus-game/docs/pictures/scenes/crew-planks.jpg" width="32.6%" alt="Two of the crew lay planks side by side.">
<img src="games/the-bus-game/docs/pictures/scenes/green-eye.jpg" width="32.6%" alt="At the wheel. A green eye in the mirror shows where a fake sits.">
<img src="games/the-bus-game/docs/pictures/scenes/shift-review.jpg" width="32.6%" alt="The Shift Review: who got home, the fakes and the coins.">
</p>

One to four players share one bus. Somebody drives, somebody pours cocoa and dries blankets, and somebody has to get out when a tree lies on the road. It never ends: every trip is a little harder than the one before.

**What makes it its own:** only the player at the wheel sees the green eye in the mirror, and only for a moment. They have to call out where the fake sits, and a friend has to take it by the hand to the Lost and Found box.

**Next:** two real friends in the same bus. After that, the bus becomes a boat.

[All 40 pictures](games/the-bus-game/README.md#pictures) · [Dangers and how to open it](games/the-bus-game/README.md) · [Why things are the way they are](games/the-bus-game/docs/decisions.md) · [What the first playtest said](games/the-bus-game/docs/playtest-1.md)

## The Way You Came

**Carry somebody out of a dollhouse, past dolls that repeat your every step.**

<img src="docs/pictures/the-way-you-came/2-dolls.jpg" width="100%" alt="A wooden doll in your own clothes walks past you and opens its eyes.">

<p>
<img src="docs/pictures/the-way-you-came/3-find.jpg" width="32.6%" alt="Follow the yarn to the lost person and carry them out.">
<img src="docs/pictures/the-way-you-came/4-crash.jpg" width="32.6%" alt="Two of your dolls ran into each other.">
<img src="docs/pictures/the-way-you-came/5-result.jpg" width="32.6%" alt="After the night you see the whole run from above.">
</p>

You sneak in at night and the house is empty. Fifteen seconds behind you, a wooden doll in your clothes comes in and walks exactly where you walked. Then one more every fifteen seconds. On the way out, the corridors are full of you.

**What makes it its own:** how hard a night gets depends on how you walked in. You can put a mousetrap on your own footprints, or let two of your dolls run into each other. You also need them: the front door only opens when a doll comes in. Up to four friends can be in the same house, and everybody's dolls catch everybody.

**New since the first playtest:** wardrobes to hide in, a gate with two locks, and one line that says what the gate waits for.

**Next:** find out if it is scary. No person has played this version with headphones yet.

[More pictures, controls and code](games/the-way-you-came/README.md) · [Sources and inspiration](games/the-way-you-came/INSPIRATION.md) · [One-minute test](games/the-way-you-came/REPORT.md)

## Dodgeblitz Arena

**Dodgeball where a perfect catch is the best attack.**

<img src="docs/pictures/dodgeblitz-arena/3-perfect.jpg" width="100%" alt="A perfect catch turns the ball hot: throw it straight back.">

<p>
<img src="docs/pictures/dodgeblitz-arena/1-title.jpg" width="32.6%" alt="Step on court.">
<img src="docs/pictures/dodgeblitz-arena/4-rally.jpg" width="32.6%" alt="Three catches in a row. The ball gets faster every time.">
<img src="docs/pictures/dodgeblitz-arena/5-result.jpg" width="32.6%" alt="The result names the player who got you, with one button to call them out.">
</p>

Three against three on a neon court. Throw, curve, fake, or roll up into a ball and let a teammate throw you.

**What makes it its own:** catch at the right moment and the ball turns hot. Throw it straight back and the rally gets faster with every catch. After the round, the player who hit you most is on a poster, with one button to call them out.

**Next idea:** make the rally the whole match.

[More pictures, controls and code](games/dodgeblitz-arena/README.md) · [Sources and inspiration](games/dodgeblitz-arena/INSPIRATION.md) · [60-second test](games/dodgeblitz-arena/REPORT.md)

## Chaos Channel

**A 1970s variety show that tries to knock you out.**

<img src="docs/pictures/chaos-channel/2-cancelled.jpg" width="100%" alt="A knockout, in the show's own words.">

<p>
<img src="docs/pictures/chaos-channel/1-title.jpg" width="32.6%" alt="The studio. Every round is an episode of a 1970s variety show.">
<img src="docs/pictures/chaos-channel/3-giant-size.jpg" width="32.6%" alt="The Show Director spends Chaos on a disaster, or on you. This time you turn giant.">
<img src="docs/pictures/chaos-channel/6-next-time.jpg" width="32.6%" alt="Next time on... You pick a trailer, and the next show really runs that way.">
</p>

Ten contestants fight on a painted TV set that keeps shrinking, with a mallet, a plunger launcher, banana peels and TV dinners. An eleventh player is the Show Director, who sits on the camera crane and pays for disasters.

**What makes it its own:** if you're out, you vote on what happens next. Every episode ends with three trailers. The one you pick is how the next show really runs.

**Next idea:** disasters that throw people together instead of apart.

[More pictures, controls and code](games/chaos-channel/README.md) · [Sources and inspiration](games/chaos-channel/INSPIRATION.md) · [60-second test](games/chaos-channel/REPORT.md)

## Primal Hunt

**Four hunters against one beast that grows.**

<img src="docs/pictures/primal-hunt/5-it-grows.jpg" width="100%" alt="Too late. It comes out bigger.">

<p>
<img src="docs/pictures/primal-hunt/2-lodge.jpg" width="32.6%" alt="The lodge porch. Walk under the skull and the hunt starts.">
<img src="docs/pictures/primal-hunt/3-cage.jpg" width="32.6%" alt="The Snarer's cage closes, and a sky strike marks the ground.">
<img src="docs/pictures/primal-hunt/6-blood-moon.jpg" width="32.6%" alt="The same forest under a Blood Moon, on the hour.">
</p>

Track a beast through a dark forest as the Snarer, Mender, Warden or Striker. You can also be the beast. It eats, wraps itself in a cocoon and comes out bigger.

**What makes it its own:** a beast that gets away is given a name from the wounds you gave it. It comes back with those scars and one open wound. When it finally falls, its head goes up on your lodge wall.

**Next idea:** a cocoon the pack has to find and break in time.

[More pictures, controls and code](games/primal-hunt/README.md) · [Sources and inspiration](games/primal-hunt/INSPIRATION.md) · [60-second test](games/primal-hunt/REPORT.md)

## Sandsail Corsairs

**Captain a six-legged ship across a comic-book desert.**

<img src="docs/pictures/sandsail-corsairs/2-broadside.jpg" width="100%" alt="A raider scout is crippled. Walk over it for double plunder.">

<p>
<img src="docs/pictures/sandsail-corsairs/1-title.jpg" width="32.6%" alt="Raid, haul, get home rich.">
<img src="docs/pictures/sandsail-corsairs/4-tower.jpg" width="32.6%" alt="The signal tower: go home with half, or push on for all of it.">
<img src="docs/pictures/sandsail-corsairs/6-haul.jpg" width="32.6%" alt="Home with last voyage's cargo.">
</p>

Raid derelicts, trade broadsides with rival captains, and get home before your hold is heavier than your luck. At the signal tower you choose: go home with half, or push on for all of it.

**What makes it its own:** if you're sunk, your own ship lies out there on the next voyage with your cargo still in it, and the captain who sank you is camped on top.

**Next idea:** shots that take legs off.

[More pictures, controls and code](games/sandsail-corsairs/README.md) · [Sources and inspiration](games/sandsail-corsairs/INSPIRATION.md) · [60-second test](games/sandsail-corsairs/REPORT.md)

## Catalyst Isles

**Six elements that react with each other and the ground.**

<img src="docs/pictures/catalyst-isles/3-chain.jpg" width="100%" alt="Fire meets toxic gas: Dragonfire, four links long.">

<p>
<img src="docs/pictures/catalyst-isles/1-title.jpg" width="32.6%" alt="The title drifts over the sea towards the island observatory.">
<img src="docs/pictures/catalyst-isles/2-first-throw.jpg" width="32.6%" alt="The first thing you do: burn the green urn under the light.">
<img src="docs/pictures/catalyst-isles/6-bank.jpg" width="32.6%" alt="Walk your shards to a shrine to keep them. The slate shows your longest chain.">
</p>

Throw fire, frost, storm, toxic, wind and stone at rivals, urns and the ground. Water, oil, grass and ice all react, and every link in the chain rings one note higher.

**What makes it its own:** One Spark, a row of courtyards full of urns. You get one throw for each. Break enough and the next court opens. How many can you reach?

**Next idea:** rivals who bait you and break your chains.

[More pictures, controls and code](games/catalyst-isles/README.md) · [Sources and inspiration](games/catalyst-isles/INSPIRATION.md) · [60-second test](games/catalyst-isles/REPORT.md)

## Doppel Agents

**Eight spies hide among guests who all look the same.**

<img src="docs/pictures/doppel-agents/3-ghosted.jpg" width="100%" alt="Ghosted: the guard walked right past you.">

<p>
<img src="docs/pictures/doppel-agents/1-title.jpg" width="32.6%" alt="Every guest here looks like you.">
<img src="docs/pictures/doppel-agents/2-hall.jpg" width="32.6%" alt="The grand hall. Walk up to a guest and steal their look.">
<img src="docs/pictures/doppel-agents/6-unmasking.jpg" width="32.6%" alt="The unmasking: who stood beside you all night? One of them was a spy.">
</p>

A heist in the style of a 1960s title sequence. Steal a guest's look, search the desks, crack the vault and slip out with the case. The eye in the corner shows how suspicious you look, and the band plays along.

**What makes it its own:** the unmasking. After the heist, the guests who stood closest to you take off their masks. One of them may have been a spy all evening.

**Next idea:** accuse somebody you suspect.

[More pictures, controls and code](games/doppel-agents/README.md) · [Sources and inspiration](games/doppel-agents/INSPIRATION.md) · [60-second test](games/doppel-agents/REPORT.md)

## Anvil Brawl

**Forge a ridiculous weapon, then fight with it.**

<img src="docs/pictures/anvil-brawl/3-pit.jpg" width="100%" alt="The Pit: waves of living scrap. Cash out in time or get flattened.">

<p>
<img src="docs/pictures/anvil-brawl/1-title.jpg" width="32.6%" alt="The forge festival on the lip of a volcano. One button lights the forge.">
<img src="docs/pictures/anvil-brawl/2-forge.jpg" width="32.6%" alt="The forge. Snap parts onto the grid and the hammer slams them together.">
<img src="docs/pictures/anvil-brawl/5-colossus.jpg" width="32.6%" alt="The Furnace Colossus. Get out of the pink circle, then hit back.">
</p>

Snap blades, springs, chains, rockets and magnets onto a grid. The hammer slams them into one weapon that really behaves that way. Take it into the Pit, against the Furnace Colossus, or into a duel.

**What makes it its own:** the Big Bell, a strength tester beside the forge. It tells you which part of your weapon made the difference.

**Next idea:** a rival who rebuilds their weapon to counter yours.

[More pictures, controls and code](games/anvil-brawl/README.md) · [Sources and inspiration](games/anvil-brawl/INSPIRATION.md) · [60-second test](games/anvil-brawl/REPORT.md)

## Cloudwright

**Fly a wooden airship and bring the wrecks home.**

<img src="docs/pictures/cloudwright/3-dock.jpg" width="100%" alt="Home with a full hold. Ring the bell to sell.">

<p>
<img src="docs/pictures/cloudwright/2-wreck.jpg" width="32.6%" alt="A wreck with a strongbox. Swing across from your own deck.">
<img src="docs/pictures/cloudwright/4-shipyard.jpg" width="32.6%" alt="The shipyard: every part you fit shows on the ship.">
<img src="docs/pictures/cloudwright/6-pirate.jpg" width="32.6%" alt="A pirate wants your cargo. Race it to the bell.">
</p>

Swing from your deck to a wreck, wrench a strongbox free, haul the cargo home and ring the harbour bell. Then fit a better part and go back for what you flew past.

**What makes it its own:** you leave one lantern on every voyage. It gathers salvage while you're away. And the fuller your hold, the more a pirate wants it.

**Next:** check that you can really shoot the pirate down. So far only outrunning it has been tested.

[More pictures, controls and code](games/cloudwright/README.md) · [Sources and inspiration](games/cloudwright/INSPIRATION.md) · [60-second test](games/cloudwright/REPORT.md)

## Prop Panic

**You are a toy. Hold still.**

<img src="docs/pictures/prop-panic/4-sniff.jpg" width="100%" alt="The Collector leans in and sniffs. Don't sneeze.">

<p>
<img src="docs/pictures/prop-panic/1-title.jpg" width="32.6%" alt="The doll's house at night.">
<img src="docs/pictures/prop-panic/2-teapot.jpg" width="32.6%" alt="You are a toy. Copy something in the room, then hold still.">
<img src="docs/pictures/prop-panic/6-collector.jpg" width="32.6%" alt="Your turn as the Collector: bonk anything that breathes.">
</p>

Four toys hide from one Collector in a doll's house at night. Become a teapot, a clock or a candelabra. Winding brass keys brings morning closer, but it makes you easy to spot.

**What makes it its own:** at the end a photo develops. It shows the moment he was nearest, through his own eyes, with you in it. Your album collects the closest shaves.

**Next idea:** a real choice every time he walks past.

[More pictures, controls and code](games/prop-panic/README.md) · [Sources and inspiration](games/prop-panic/INSPIRATION.md) · [60-second test](games/prop-panic/REPORT.md)

## Frostline Express

**Eight people keep a train running. Two of them are lying.**

<img src="docs/pictures/frostline-express/4-glimpse.jpg" width="100%" alt="Somebody cut the brakes. All you saw was a hunter's hat.">

<p>
<img src="docs/pictures/frostline-express/1-title.jpg" width="32.6%" alt="Number 7, ready to leave under the northern lights.">
<img src="docs/pictures/frostline-express/2-engine.jpg" width="32.6%" alt="Keep the fire burning. No coal, no train.">
<img src="docs/pictures/frostline-express/5-hearing.jpg" width="32.6%" alt="The hearing: who sabotaged the train?">
</p>

Shovel coal, cook, wind the clocks and search the stops for supplies. Someone cuts the brakes, and all you saw was a hat. At the hearing, you vote.

**What makes it its own:** everyone on the crew has habits, and guilty people slip more often. The morning paper then tells you what the saboteurs really did at each stop.

**Next idea:** jobs that take two people, so you have to trust somebody.

[More pictures, controls and code](games/frostline-express/README.md) · [Sources and inspiration](games/frostline-express/INSPIRATION.md) · [60-second test](games/frostline-express/REPORT.md)

## Scrap Titans

**Rip a part off, bolt it on, fight something bigger.**

<img src="docs/pictures/scrap-titans/4-monster.jpg" width="100%" alt="You in the glass cabin of your Mecha, wearing blue, orange and purple parts, against a 30 metre enemy.">

<p>
<img src="docs/pictures/scrap-titans/1-start.jpg" width="49%" alt="The start: you in a small Mecha with one arm, and the first enemy.">
<img src="docs/pictures/scrap-titans/5-old-brass.jpg" width="49%" alt="Old Brass, 42 metres tall, seen from the cockpit.">
</p>

**What you do.** You sit in a small Mecha with one arm. One enemy drops in, bigger than you, with one huge arm. Shoot it off, press `E`, and it is yours: it keeps his colour, fires with your own gun and makes you taller. Then he runs at you, so get out of his way. Five enemies later you are 23 m tall. Win or lose, you keep one part for the next climb.

**What makes it its own.** Your machine is the story of who you beat, and your score is how tall you got. Press `V` to sit in the cockpit, where every part you took lights up on your dashboard.

**Next idea.** Buy a frame with the credits you earned, and fight a friend. See [the plan](games/scrap-titans/docs/vision.md).

This is a new version. The first one was a team fight with so much going on that the first person to play it lost interest.

[More pictures, controls and code](games/scrap-titans/README.md) · [Why it works this way](games/scrap-titans/docs/decisions.md) · [Sources and inspiration](games/scrap-titans/INSPIRATION.md) · [60-second test](games/scrap-titans/REPORT.md)

## Play

1. Build the places: `bash scripts/build-all.sh` in Git Bash. They land in `latest/`, one file per game.
2. Double-click `latest/<game>.rbxl`, then press **Play (F5)** in Roblox Studio.
3. When you close Studio, choose **Don't Save**. The code here is the source, not the place file.

## Where things are

| Folder | What is in it |
|---|---|
| `games/<game>/` | One game: code in `src`, tests in `tests`, sound in `assets`. `README` (what it is), `REPORT` (test route, score, gaps), `INSPIRATION` (sources), `NOTES` (decisions) |
| `games/<game>/docs/` | Art direction, tester feedback and performance hints for that game |
| `kit/` | Shared interface, icon and sound code (`client/Kit`), its demo, and the sound generator (`foundry`) |
| `lab/` | Tools that play the games in a hidden Studio and measure them; play routes in `routes` |
| `template/` | Starting point for a new game |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Why we do things this way, with sources worth reading |
| `docs/design/` | Loops, sound, performance and monetization notes for all games |
| `docs/process/` | Briefs for building, repairing and scoring a game |
| `scripts/` | Build or check every game at once |

[CLAUDE.md](CLAUDE.md) has the build rules. [docs/PROMPTS.md](docs/PROMPTS.md) has the first prompt and the sources of every game.

## Work on a game

- **Check one game:** `bash scripts/check.sh` in its folder: format, lint, types, build, tests.
- **Check all games:** `bash scripts/check-all.sh`.
- **Play-test (Windows, Studio signed in):** `python lab/playtest.py <game>`. Results land in `lab/out/`.
- **New game:** copy `template/` to `games/<name>/`, then replace `__SLUG__` and `__TITLE__` in it.
- **Shared kit:** each game has its own copy in `src/client/Kit`, and some are changed for that game. Compare before you copy a kit file over one.

The tools come from [rokit](https://github.com/rojo-rbx/rokit): rojo, lune, selene, stylua and luau-lsp. The type check also needs the Roblox definitions at `~/.roblox-tools/globalTypes.None.d.luau`.

## History

Each game started in its own repo. All commits are here, with the game's name added to the subject. [docs/commit-map.txt](docs/commit-map.txt) maps the old commit numbers, which the notes still mention, to the ones here.
