# The Bus Game

**In one sentence:** you and your friends drive the school bus: bring every animal kid home before the storm, and find the aliens who sneaked on with a fake bus card.

This is the second plan (2026-12-23, after the owner's new direction). It replaces "the one who never got on". Everybody builds from it. Change a number when you measured that it is wrong, and write that down in `decisions.md`.

> **Newest, 19:00, wins over everything older, also over a task text that says three players: 1 to 4 players, and a wider bus** (see "How many, and how big").
>
> **18:45, for whoever writes the contract:** the owner wants it endless with stages that get harder, "some novel and fun things". The answers are in `story.md` and `dangers.md`: the same town sinks a little more after every storm. It wins over older sentences here. The three paper testers did not know this version. Use what they found: always two aliens in a trip (one with a card, one that jumps on in the storm), stopping one at the door starts the hunt instead of ending it, the mirror only shows the eye for a moment right after mischief, few needs and few troubles at first but great ones, wide floor so that two can pass, short legs, everybody gets out at the school, rates for one, two, three and four players. Umbrellas and lost trips are already gone.

## What the owner asked for
A flawless co-op game for friends, up to four, best with two or three (the owner first asked for as many as Animal Hospital; then: "I feel like 2-3 people for a bus is fine"; then asked again what the maximum should be and whether the bus should be bigger). Animal school kids who have to be home in time. Aliens with fake bus cards who can change into other creatures and things. Trouble on the road that you get out and fix while somebody keeps the kids happy: warm drinks, blankets, fights to break up. A bus that becomes a boat, and a submarine for kids who are half fish. Players who do not look like normal Roblox characters. A bus that grows, up to stairs and a second floor. Storm waves in which you pick up kids who are still outside and race the storm for a minute or two. Some kids live in a shelter home: the hare and the moth at the little bus shelter stay.

## What is new here, and what is not
- Exists already: checking passes at a bus shelter (Last Bus Home), strange passengers on a train you keep running (The Last Train), sorting real from fake patients and treating them (Animal Hospital).
- Ours: **it is about bringing kids home**, not about surviving. **Every fake card belongs to a real kid** who was left standing somewhere: find the alien, read the card, fetch the kid. Aliens change shape **inside** the bus: into a copy of the kid next to them, into the fire extinguisher. **The driver's mirror shows what they are, and only the driver can see it.** The bus goes on land, on water and under water.

## Co-op first: six rules every mechanic has to pass
1. Two can share it, one can still do it, four do not stand in each other's way. **We tune for two players first**, then three, then four, then one.
2. Nobody waits. There is always at least one open job for each player, and never more than about two.
3. Everybody knows something the others do not. The driver sees the mirror and the road, the people in the aisle see faces, whoever is outside sees the bus from there. So you have to talk, or point.
4. A mistake costs the team some seconds and gives it a laugh. It never ends the trip, and nobody can ruin the trip for others.
5. Nobody is ever out of the game. Somebody covered in slime gets pulled out by a friend, or wriggles free alone after 5 s.
6. Friends come and go at any time. Who joins in the middle stands at the next stop in a raincoat and gets on.

### How many, and how big
**1 to 4 players** in one bus. One server is one bus. The number lives in one place in the code (`Config.MAX_PLAYERS`).
- Four because the dangers added a fourth real job. The wheel; the door and outside; the kids; and whatever just climbed aboard. Two and two is the natural split: two in the bus, two outside at the tree.
- Not five or more: one bus has one aisle, one door and one wheel. Nobody would have a job for all of the time.
- **Two or three is still the heart of it.** A trip with two must never feel like the small version. More players bring more to do, never harder single jobs.
- The gate: with four, nobody without a job for more than 8 s in a row, and no more than two at one spot. If the simulated crews or a real test miss it and one repair does not help, the maximum goes back to 3.

**The bus gets wider, not longer.** All three paper tests found the old one too narrow: 13 studs wide with 5.4 free between the seats, and two bears in coats need 8.
- About 18 studs wide and 13 high, benches along both walls facing the aisle, **at least 9 studs free floor**. Length stays about 48: wheel to cocoa is 39 studs, under 3 s, and a longer bus is only more walking.
- Two work spots, front and back: cocoa and blankets not in the same corner, a few blankets and the second extinguisher in front.
- It may be a little larger inside than outside. It is a storybook. Outside it still has to look like a small round bus in a big world, and fit the road.
- Growing later means **up** (the second floor), not longer.
- Four stay readable: a friend closer than 3 studs turns see-through for you, and clicks go through them.

Thrown out because it does not work together: the passenger that only moves when nobody looks (with friends on board somebody always looks), one player's mistake that loses the whole night, putting an innocent passenger off the bus, stops where everybody does the same thing alone (counting at a wall, the pop-up book, the shrinking kitchen: those live on in their own games).

## The crew: who you are
Big, gentle animals in **yellow raincoats** and caps, about twice as tall as the kids: bear, goose, toad, badger, goat. You pick one and the colour of the stripe on your coat; everything you mark or point at has that colour. You play in first person and see your own paws and sleeves; friends see all of you: heavy walk, coat that swings, cap that slips. No powers, only looks.
Point at something (middle mouse, or a button): a big paw in your colour appears there for everybody. You can stick a question mark on somebody you suspect. That is enough to play with strangers who do not talk.

## One trip, 6 to 8 minutes (the first one 4)
1. **School's out.** The bell rings, kids run down the steps. They hold up their bus cards at the door. You look at the card, let them on or stop them, and they sit down. The sky behind the school is already turning dark.
2. **The road**, 40 to 60 s between stops. Somebody drives, the others look after the kids and hunt what does not belong. Something is in the way: out, fix it, back in.
3. **Homes.** Each kid has its own house; the family stands in the door. Let the right ones off. 3 homes on the first trip, up to 6 later.
4. **The storm wave.** Once per trip, later twice.
5. **Last home, workshop, ticket.** What comes out of the machine: how many kids are home, and photographs of what you did not notice.

### One clock: the storm
Above the windscreen hangs the route: a little bus, the houses, and behind the bus a storm cloud that comes closer. Standing still costs, driving well gains. No other timer. When it catches you, you are not dead: you are in it (see below).

### Lead
The distance to that cloud is the clock, shared by everybody. Mistakes cost lead, good work wins some, and what is left goes with you into the next trip. Caught by the storm: one minute to break out together, or the run ends. See `story.md`.

### Many dangers, each with its own rule
The Hitchhiker you never stop for, the Tapper you draw the curtain for, the Substitute for whom everybody has to be silent, the Other Bus you must not wave at, and more in every stage. Mistakes put out the lamps in the bus; ten lamps out and the run is over. The list, the rules and how often: `dangers.md`. They are as important as the kids and the aliens.

## The kids
Small, charming, each kind moves in its own way: hare, moth, hedgehog, duckling, mouse, frog, cat, owl. School bags, caps, lunch boxes. Under water: goldfish, pufferfish, seahorse kids, half fish, half child of the sea, with a bowl of water over the head when they are in the air.
They show what they need with their body and one small picture:

| Need | You do | With two |
|---|---|---|
| cold | blanket | one tucks in, the next is already on the way |
| tired, thirsty | cocoa from the machine | one pours, one carries: twice as fast |
| scared of thunder | sit down beside them for 3 s, or turn on the night light | |
| sick from the bends | paper bag, quickly, otherwise there is something to mop | the driver can take the bends gently |
| two kids fight | step between them and take one by the paw to another seat | one each: over at once |
| asleep at their stop | wake them | |
| fish kid is dry | fill up the bowl | |

Coffee is for the crew: a mug makes you quick for 20 s.
Who sits beside whom matters: cat and mouse quarrel, a hedgehog and a pufferfish do, too. You may put them somewhere else.
A happy kid pays more and is quiet. Unhappy kids make each other unhappy; nothing worse happens to them.

## The aliens
Small, soft, a bit slimy, one big eye, very bad at being a kid. Never gruesome. About one for every six kids.
**At the door:** a fake card has exactly one fault: the picture has other ears than the kid; a home that is not on the route; a stamp that is upside down; a photo that blinks. Later smaller faults. There is never time to look at every card for long. Stopped at the door, it pops back into its own shape and you have its card.
**In the bus** it does mischief about every 25 s: starts a fight, swaps bags, opens a window, drinks the cocoa, honks. When it feels watched it changes:
- into **a copy** of the kid next to it: now there are two of the same hedgehog;
- into **a thing**: there was only one fire extinguisher before.

**How to tell, always honest, at least two signs:** in the driver's mirror it has its one glowing eye. Its cocoa floats up out of the cup. A blanket hovers over it. When the driver brakes hard, real things slide, an alien squeaks and holds on.
**Catching:** point at it and grab. Right: it plops into its shape and runs through the bus, over seats, along the ceiling; everybody after it; it goes into the **Lost and Found** box at the back. Alone it gets tired after 6 s. Wrong: the kid is offended and wants an excuse, 3 s, everybody laughs. No innocent kid is ever put out.
**The card then shows a real kid**, who is waiting somewhere along the way, under a tree or in a telephone box: a new stop on the route, and the best paid one.
**If you never notice:** it gets off at the kid's house. On the ticket you get the photograph: the badger family at dinner, and one of them has one eye. That is the picture people will share.
The aliens in the box are not enemies. Their own school bus broke down in the storm. In the end somebody has to bring them home, too.

## Trouble on the road
The bus stops, the door opens, whoever wants goes out. The storm keeps coming, and the kids do not stop needing things. 15 to 25 s with two, at most 35 s alone.
- **Tree across the road:** a long saw with two handles. Alone it is slower.
- **Flat tyre:** jack up, old wheel off, new one rolls away if nobody holds it.
- **Mud:** push while somebody drives. Alone: planks.
- **Geese on the road:** lead them away with bread.
- **Bridge with a hole:** planks from the roof rack.
- **Steam from the bonnet:** a bucket of water from the pond.

Sometimes a curious kid climbs out as well. Do not leave without it. A crew member who is still outside when the bus drives off is pulled in on a rope, screaming. Nobody can be left behind.

## The storm wave, 60 to 120 s
The radio crackles, the siren of the town starts, the light turns green-grey. All along the road kids stand under trees and umbrellas. **Drive close, open the door, pull them in**, and stay ahead of the wall of cloud. Gusts push the bus, a glow on the road shows where lightning will strike, washing and hay fly past. Jobs for everybody: wheel, door, windows that bang open, frightened kids. At the end the bus shoots into a covered bridge: silence, dripping, everybody breathes. Then you count.
If the wall catches the bus, you have one minute to break out together (`story.md`).

## Wheels, floats, submarine
**The road goes into the lake and does not stop.** Pull the big lever: wheels fold up, floats swell, a funnel pops out of the roof, a kid cheers. Everybody sees it from inside and, for a moment, from outside.
- **Boat:** waves tip the floor, kids and bags slide; plug leaks with corks; follow the lights in the fog. Homes: houses on stilts, a lighthouse, a houseboat.
- **Submarine:** first **all windows have to be shut**, everybody runs. Then it sinks into the green. Lamps, a periscope, leaks that spray, a pump. Homes: a town in shells, a sunken ship with curtains. Fish kids leave through the back lock. Aliens turn into starfish here.
- Later: wings. That is how the aliens get home.

One town, three heights of water: dry, up to the roofs, over the roofs. The first change from wheels to boat happens in the middle of trip 3, for 30 s.

## It never ends
Read `story.md`: trip after trip in the same small town, and after every storm the water stands higher. Stages of five trips: wheels, a boat from trip 6 (a first taste on trip 3), a submarine from trip 11, the same houses each time. Harder and stranger without end, and you can start again from any stage you reached. Boat and submarine are part of the run and cost nothing. People talk in short lines while you work, and small stories run through it. All words are in `copy.md`.

## The workshop: where the bus grows
The owner: "for the bus upgrades we should go to a store". Yes: a real place, no menu. After each trip you **drive the bus into the workshop** at the edge of the town. A mechanic with a voice and moods of their own runs it.
- Parts hang on the walls and stand on the floor in full size, each with a price tag. Walk up and you see it on your bus as a chalk outline.
- Buy it and **put it on yourselves**: carry it, hold it, bolt it. Big parts need two pairs of paws; alone the crane helps. 5 to 10 s, then the bus shakes itself and is different.
- **Small shelf**, for the next trip only, cheap: spare wheel, thermos, bread for the geese, a bell. **Big parts**, for ever: more seats; a wider door; a cocoa machine with two taps; a winch; brighter lamps; paint, curtains, horns; and the largest, in several pieces over several visits: **stairs and a second floor**.
- One new part comes into the shop at every stage, visible before under a sheet.
- The storm waits while you are inside. Nobody has to buy: whoever is ready sits down in the bus, and when all sit, the door opens. With strangers at most 60 s.
- The workshop is also where you choose your animal, look at your photographs, and start a run. When the town floods, it floats.

Everybody pays with their own coins and keeps what they bought. **On the road the bus has the best parts of everybody on board.** Playing with friends is never a loss. A first part is affordable after trip 1, then about every second trip, the second floor after about three evenings.
Never power for real money. No daily limits, no streaks.

## Why again
- The number: how far you got. `Trip 12`, and kids home.
- The photographs of what you missed.
- The next stage: what does the town look like then?
- Every kind of kid you brought home three times gives you a drawing that hangs in the bus. Rare kids, with the odds shown.
- No two trips are the same: kids, cards, aliens, trouble, route.

## The first trip, without a word
Bus in the workshop, engine on, one button. 10 s later you stand at a **small shelter in the rain. A hare and a moth are waiting.** They hold up their cards. They missed the bus, and they live in **Lantern House**, a home for many kids with a light in every window and an old mole at the door. Then one stop at the school with five kids and one very bad fake. One fallen tree. A short storm wave. Lantern House, two more homes, ticket. First job within 10 s, first kid on board within 40 s, first alien caught in at least 80 % of first trips.

## Look
A handmade storybook. A small, warm, lit bus in a big world. It begins in golden evening light and the storm eats the colour, so you see how late it is. Yellow raincoats are the colour of the game. Round shapes, worn edges, stitched and painted surfaces.
On screen: almost nothing. Signs use only the words in `copy.md`. Speech bubbles and the radio follow the rules in `story.md`.

## Measured with simulated crews (1, 2, 3 and 4 players)
- Two careful players: 70 to 80 % of runs that start at trip 1 finish the first stage, 30 to 40 % of runs that start at a stage finish it. One alone, three and four together within 10 points of that.
- Two careless ones: at most 25 % finish the first stage. Nearly everybody gets to trip 3 and floats across the river.
- Open jobs per player: between 0.7 and 2 for 85 % of the time. Nobody without a job for more than 8 s in a row.
- A careful pair finds 70 to 85 % of the aliens, one who grabs at random at most 30 %.
- Trip length 6 to 8 min, first trip 3.5 to 4.5 min.
- Join, leave, and nobody at the wheel at any second: the trip always goes on.
