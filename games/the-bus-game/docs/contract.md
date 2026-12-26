# Contract: what the seven parts agree on

Seven people build at the same time in seven worktrees. This page and four small files are all they share:

| File | What is in it |
|---|---|
| [`src/shared/BusPlan.luau`](../src/shared/BusPlan.luau) | every place and every speed |
| [`src/shared/TripTypes.luau`](../src/shared/TripTypes.luau) | the shape of the plan, the state and the kit, with a comment on every field |
| [`src/shared/Town.luau`](../src/shared/Town.luau) | kids, homes, streets, house colours and numbers |
| [`src/shared/Sample.luau`](../src/shared/Sample.luau) | the first trip written by hand, to build and test with |

`design.md` says what the game is. For numbers, names and messages **this page wins**, and where it and a `.luau` file differ, the file wins. `messages.md`, `stops.md` and `stop-interface.md` describe the old night game and go away with it.
**Nobody changes the shared files alone.** Missing something? Work around it in your own folder and write one line in your report; the joiner adds it for all.

## New since the builders began (2026-12-23, evening)
The seven were stopped after about 20 minutes, so this goes straight into their work. What it means for the game: `wear.md`.
- **Now, in round 1:** courage for each player instead of ten lamps as lives; the same rules for one player as for four; no tricks that only one player sees. Marked **(A)** below. Mostly RULES and CREW, a little KIDS and SIGNS.
- **Right after joining:** petrol station, kid in the costume, breakdowns, kids who walk off. Marked **(B)**. The fields are already in `TripTypes` so that nobody has to change it later. Until then: `fuel` = 100, `missing` = {}, no `exit`.

- **Now, in round 1: the worlds.** How every part of town has to look and feel is in [`worlds.md`](worlds.md); everybody who draws something outside reads it. New is the landscape `LOW`, the sketchy side of town, and an eighth part, WORLDS, that owns the landscapes. RULES sets `leg.land`: from trip 2 on the leg with the danger is `LOW`; when `plan.road` is `pay`, the leg after it too, if it has no river and no storm wave; trip 1 is all `HILL`. A landscape that does not exist yet falls back to `HILL`.
- **Now, in round 1: clear and finished.** [`polish.md`](polish.md) says what we learned from Animal Hospital, picture by picture. Its Part 2 belongs to the parts named there; the pieces for SIGNS stand under "7 SIGNS".
- **Now, in round 1: three things the owner chose on 2026-12-23, late.** (1) What a player sees after a trip is the **shift report** on a clipboard, `pictures/new/shift-report.png`; in code it is still called `ticket`. SIGNS. (2) **The drying rack,** `design.md`: CREW builds it, RULES makes blankets few and damp from trip 3 on, SIGNS nothing new. (3) **Marge is a woman and has a body,** `people.md`: KIDS AND ALIENS builds her beside Lou, PLACES her glass office in the hall, SIGNS her round photograph on the radio.
- **Now, everybody who makes a figure or a thing one can come close to:** [`model-check.md`](model-check.md). The owner found pieces that hover and poke through. Nothing counts as finished before it has passed that list, close up and in movement.
- **Now, small, from [`what-connects.md`](what-connects.md):** CREW: poses for being white with foam, sitting in the Lost and Found box with a hat on, sitting down with a bump when the bus brakes. SIGNS: what is urgent has its ring over its own head (`clock(figure, k?)`), readable from both ends of the bus. **Its other points are (B).**
- **Right after joining (B): the boss and Benno,** `people.md`. Now only: KIDS AND ALIENS may build the heron when everything else of round 1 is at 8 or better.

## Rounds
All parts build round 1 completely, prove it, commit, and only then go on. Never start round 2 with something ugly left in round 1.

| | 1: dry town, trips 1 to 5 | 2: boat, trips 6 to 10 | 3: submarine, trips 11 to 15 |
|---|---|---|---|
| Kids | hare, snow fox, hedgehog, duckling; since 2026-12-25 also mouse, frog, cat, owl, cow | | goldfish, pufferfish, seahorse, shark |
| Aliens | copy, false extinguisher | bag, lunchbox, umbrella, bell | starfish |
| Needs | cold, thirsty, fight, asleep, scared (storm only), toilet (B) | sick | dry |
| Trouble | tree, mud, tyre (B) | geese, steam, door, headlamps | hole |
| Dangers | hitchhiker, tapper, fire; kid in the costume (B) | substitute, otherbus, boots, falsestation | lanternfish, arms, eye, light |
| Places | shelter, school, Lantern House, fam_01, fam_02, fam_09, workshop, petrol station (B) | the other land families, upstairs windows | fam_10 to 12 and 16, roofs, front doors under water |
| Bus | wide bus, 30 s on floats | leaks, stairs, second floor | windows to shut, dive, back lock for fish kids |

Twists are in `Sim/Twists` (which ones) and `Sim/Twist` (what they do). The blimp, trip 20 and the four stories come after that and are not in this contract.

## Where things are
The bus stands still at 0,0,0 and faces -Z. Floor y = 0. **The world moves past it and never tilts or lifts the bus.** Leaning, waves and hops are only drawn (camera, hanging things, loose things). All numbers: `BusPlan`. The important ones:

```
 z -24  front   windscreen, ROUTE strip above it (y 10.9), MIRROR (y 8.6)
 z -21.6        PANEL (x -2.8, y 4.1), the switches on the dashboard; PANEL_STAND (x -0.9, z -18.4) is where one stands for them
 z -19.4        LEVER (x -1.6), radio left of the wheel. CHEST (x -2.2 to -0.4, z -21.6 to -18.9) is the low box it stands in
 z -17.1        DRIVER (x -5.2)                      z -16  DOOR (x 9), step to the ground at x 14
 z -14.7        light switch, log book               z -12.6 broom, cloth and mop
 z -13.2        BLANKETS (x -6.4)
 z -9 ... 17    five rows: a window and a bench for two on each side of the aisle, all look ahead (-Z), two lamps above
 z 13 to 23     STAIRS on the right (row 5 right has no bench), LOST_BOX under them
 z 21.8         cocoa machine (x -6.4), two mugs
 z 23.2         FUSE (x -3.1, y 5.1), the fuse box on the back wall, left of the hatch; PUMP (x 3.4), for the bowls, right of it
 z 23.7         BACK_LOCK, round hatch in the middle, ROPE (x 3, y 5) beside it
```
- **Seats** are numbers 1 to 26 (`BusPlan.SEATS`). Neighbours: 1 and 2, 3 and 4 and so on. 1 to 12 always, 13 to 18 with part `seats` (before that the cushion is folded up against its back), 19 to 26 upstairs with part `floor2`: those still stand along the walls and face the aisle. **The odd number is the window place, the even one the aisle place,** and an empty bench fills up from the window.
- **A bench** is `BusPlan.BENCH`: middle at x ±5.9, 5.2 wide, from 1.35 before to 1.62 behind `ROW_Z`, the back up to `TOP` = 3.35. Do not make a back higher: it would hide kids (`tests/rows.spec.luau`). `BusPlan.benches()` gives the solid boxes for the server and the tests. The aisle is 6.6 wide (`AISLE_X` 3.3), between two rows 3.5 studs are free.
- `BusPlan.stand(at)` is where one stands in the aisle to reach something there. Whatever is spilt between the rows also runs to that place.
- **Rows have letters**, A in front to E at the back (`BusPlan.ROW_NAME`), on the aisle side of each bench and on its switch. House numbers are numbers.
- **Windows** 1 to 5 left, 6 to 10 right, front to back. **Lamps** 1 to 10: 1 and 2 above row 1, odd ones left. A danger puts out the one nearest to it; without a place they go out from the back, 10 first. A row is dark when both of its lamps are out, or the switch is off. Lights you switch off because a danger asks for it (`lanternfish`) cost no courage.
- **Petrol (B):** `FILLER` is the cap on the right side of the bus, `PETROL` the foot of the pump in front of it.
- **Things** stand on `BusPlan.THINGS`. The real extinguisher is 1 (id 101); any other is a fake.
- `BusPlan.way(seat)` is the way on foot from the ground outside to a seat; figures, server and simulated crews all use it. The last but one corner is in the aisle beside the row, the last one is between the rows in front of the place (`WAY_IN`), so somebody on the way to the window passes the knees of a neighbour and never goes through a bench.

**Outside.** Everybody steps on y = -1.5, always. A place lies in `BusPlan.STOP` (x 12 to 230, z -130 to 90) and is built where it stands when the bus is there; the glue rolls it in and out. The 6 studs around STEP_OUT stay empty and flat. Every place puts people on the same spots, so the server never asks a place anything: `CARD_SPOTS`, `LINE_FROM`, `FRONT_DOOR`. Ask `cardSpot(stop, spot)` and `queueSpot(stop, cards, i)`, never the lists: at the school everybody waits in one line (`BusPlan.LINE`), and who leaves it leaves no gap.
**A home:** its front wall is the plane x = 28, the way in lies on z = -16. A tree or phone box for the rescue stands at `CARD_SPOTS[2]`.
**Trouble:** all of it in `BusPlan.TROUBLE` in front of the bus, the two workers at `HANDLES`.
**Storm wave:** kids at x = 15 (`KERB_X`) on the right. A kid can be caught while its z is within 8 of the door and its x, moved by the steering, is at most 14.

**People outside and the moving world.** Only the server's `phase` decides. In `road` the world moves and everybody is inside: the invisible door is shut. In `stop`, `trouble` and `workshop` the world stands and the door is open. It starts to move only after the server has put everybody who is outside inside (`rope`). So nobody ever stands on moving ground, and no place needs moving collision. In the wave the door is open to look at, but the invisible wall in it stays.

**Water.** The bus never changes its height, the town does.

| `water` | town moved by (`SINK`) | surface (`WATER_Y`) | you get off at |
|---|---|---|---|
| dry | 0 | none (puddles by `plan.flood`) | front door |
| boat | -12 | -2.5 | upstairs window, 12 above the front door |
| roofs | -24 | -2.5 | roof hatch, 24 above |
| dive | 0 | 34 | the same front door as in trip 1; only fish kids, through BACK_LOCK |

So a house has three entrances exactly above each other on x = 28, z = -16, and a ledge or jetty from x = 12 to 28 at y = -1.5 when it is sunk. Places with `high = true` in Town are never sunk. The floats reach from y -1.5 down to -3.6. A change takes 6 s (`CHANGE`).

## The trip
The server runs `Sim/Trip`, a pure state machine: `step(dt)` and `act(player, topic, a, b)`. Everything below is decided there. Clients only show and ask.

| Phase | What happens | Ends |
|---|---|---|
| `workshop` | buy, bolt, choose, sit down | all inside and somebody at the wheel; only with strangers also after 90 s |
| `road` | the leg is driven | at its end, or at the trouble |
| `trouble` | bus stands, door open, world still | work done and all inside, or horn |
| `stop` | door open, people get on and off | nothing left to do and all inside, or horn, or `stop.seconds` |
| `caught` | 60 s inside the storm, the bus drives | broken out, or `over` |
| `over` | ticket of the run | somebody presses |

**A petrol station (B)** was built another way: see "Part B, as built".

**A stop, second by second.** 8 s before: `soon`, clients build the place. 5 s before: kids who live there stand up and walk to the door (`up`); who sleeps has to be woken. 0: bus stands, `phase`, door opens in 0.6 s. The kids get off one per second, the family waves. Waiting kids: three on the card spots, each hurries in after 4 s or when waved in, the next one moves up. Nothing left to do: with everybody inside the door shuts after 2 s. The driver may press the horn at any time. If a friend is outside, the door stays open for 3 s, then it shuts, and `rope` tells who runs after the bus. By itself the horn comes 3 s before `stop.seconds` are over.
**Kids left over** on the pavement run in when the horn sounds. Nobody is ever left at the school. **Kids whose street is not on the route today** sleep at Lantern House; that counts as home.

**First trip of somebody new:** `Sample.plan()`, about 3:00, without tree and storm wave: shelter, a duckling pulled in, school, Lantern House where the snow fox has to be walked to its door. One alien. `Sample.show()` is the older, longer one with one of everything, for demos and tests.
**Every other trip** comes out of `Sim/Plan`: a shuffled deck of five orders of stops for each stage, so no two trips of a stage have the same one, and never two stretches of the same kind in a row (measured over 30 trips x 40 seeds, `tests/plan.spec.luau`). Trip 2 begins with the tree and has the first wave. **Trip 3:** one leg has `change = boat` at 0.3 and back to dry at 0.95. Legs never grow above 35 s (the wave leg 60, with a big wave 75). About 5 minutes.
**Lou's presents:** after trip 1 a brighter lamp, after trip 2 the second mug holder: `part {id, step = "on", gift = true}` and `say mch_gift_1/2`.

**How many kids.** School 4 (first trip), then 5, 6, 8, 9 for 1, 2, 3, 4 players; wave 3, 4, 5, 6; rescue 1. One more of each about every five trips. The plan maker keeps at least one free seat at every moment.

### Aliens
Two in every trip. The first has a card and gets on at the shelter or school; its card belongs to the kid of the `rescue` stop. The second gets on in the wave.
1. Stopped at the door: `pop`, own shape, the crew has the card (`cards`), it hops past everybody into the bus and after 3 s turns into something (`change`). Not stopped: it sits down like all others.
2. `mischief` every 25 s, the first 12 s after sitting down: `fight`, `bags`, `window`, `honk`, `spill`. Not during a chase, a trouble or in the 15 s after a stop.
3. `eye` for 2 s after each mischief and otherwise every 12 s, to the one at the wheel only. When the driver gets up, the alien stays as it is for 8 s.
4. Honest tests: cocoa or blanket given to it: `odd` (floats, hovers). `brake`: when the driver goes from full speed to the pedal, or over a bump: `squeak` with its place, for those inside.
5. `grab` right: `plop`, then up to 3 `hop`s of 0.6 s, each followed by 1.2 s of panting in which it can be grabbed within 7 studs. It hops away from the nearest crew member; with somebody on both sides within 9 studs it cannot hop. After the third it sits still. Caught: item `alien` in the hand, `box` at the box. Put down nowhere else; after 20 s it wriggles free.
6. `grab` wrong: that kid's mood -0.3, the grabber holds both paws up and cannot use anything for 3 s (`sticky`). No slime: slime is only ever the sign of a fake.
7. A copy at the home of the one it copies: `twins`, 8 s, both stand at the door. Grabbed right: as above without hops. Time over: both get off and the ticket has the photograph.

### Lead, courage and lamps, start values
They live in one file, `Sim/Tune.luau`. RULES changes them until the targets in design.md are met, and writes the final ones here.

| Lead, seconds (starts at 75, at most 120) | | Courage of each player (A), 0 to 100 | |
|---|---|---|---|
| full speed | +0.35 a second | danger answered wrongly, within 14 studs | -25 |
| pedal held | -0.6 a second | in a dark row | -2 a second |
| nobody at the wheel | 0 | wrong grab, for the grabber | -10 |
| standing | -1 a second (0 in the workshop) | three kids gave up a wish, everybody inside | -10 |
| bump hit | -1 | `caught` | -0.5 a second |
| kid home, rescue, alien boxed | +2, +8, +5 | a mug drunk, 2 s | +30 |
| wrong grab | -3 | sat beside a scared kid | +15 |
| alien at somebody's dinner | -6 | 45 s with nobody unhappy, everybody inside | +10 |
| nozzle left in (B) | -3 | alien boxed, for whoever did it | +5 |
| | | under the roof of a petrol station (B) | +5 a second |
| | | the song, everybody inside, once per leg | +20 |
| | | workshop: `courage` and `top` | 100 |

**At 0 (A):** `curl`. The player rolls at 5 studs a second and may only `point`. A friend holds `up:<user>` for 3 s: back with 50. If nobody holds it after 8 s, the nearest kid that is awake, has mood 0.6 or more and has not helped in this trip walks over (KID_RUN) and pulls for 3 s: back with 40. Then `top` is 20 lower until the workshop, never below 40, and `courage` never goes above it. Everybody curled up and no such kid: `over`, why `courage`. A kid on its way counts as help.
**These rules are the same for 1, 2, 3 and 4 players.** Only numbers in `Tune` may depend on how many play, for example how much a danger costs.
**Lamps (10)** are light: danger answered wrongly -1 (the nearest), relit by hand 3 s, one every 20 s for the whole crew. Never more than two go out in 10 s. No number of dark lamps ends a run.
**Fuel (B):** 100 = 600 s at full speed (27,600 studs), by distance. Counts from trip 4, which begins with 35; a run started at a later stage begins with 60. The rest goes with you into the next trip. Below 25 it blinks. At 0: SLOW is the fastest. Filling: 10 s by itself, +10 a second. `can`: +30.

At 0 the storm has you: `caught`, 60 s. The crew needs so many small jobs done, for 1, 2, 3, 4 players: 10, 20, 31, 45 the first time in a run, 15, 33, 50, 69 the second, 19, 39, 62, 85 the third, then 2 more each time (lamps, windows, frightened kids, bumps missed count one each); then 20 s of lead. Otherwise `over`.

### Needs
A new one every 22, 4.6, 3, 2.2 s for 1, 2, 3, 4 active players (did something in the last 20 s). A kid waits 30 s, then gives up. None starts while nobody is inside, during a chase, or for a kid on its way out; waiting ones stand still while the bus is empty. Fights only when no other big job runs (fight, chase, trouble, danger).

### Blankets, start values
3, 4, 5, 6 of them for 1, 2, 3, 4 active players at the start of a trip, all dry. Taken with `blanket`, only when `rack.dry` is above 0. On a kid for 25 s, or when it gets off: the blanket lies damp on the nearest free seat, else (numbers from 101 on, `BusPlan.damp`) in the aisle beside the bench. Never on anybody. `damp:<seat>` picks it up (item `wet`), `rack` hangs it up: three places, five with `rack5`. Dry after 20 s, 10 with `rackfan`, and back on the pile by itself. A damp one given to a kid does nothing. Trips 1 and 2: never damp. Nobody may ever wait for a blanket longer than 20 s with the rack in use: then the numbers are wrong, not the player. `Loot` `blankets` takes half of them.
What hangs on the rack hides at most a third of the mirror and never the middle; `rackup` hides nothing. Pushing it aside: `rack` with empty paws, for 10 s.

### Pay, start values
Kid home 10, happy +2, rescue 25, alien boxed 8, "pay" road x1.4. A trip pays everybody on board the same. Prices: spare 20, can 20 (B), thermos 25, bread 20, bell 20, paint 80, curtains 160, horns 160, lamps 240, cocoa2 280, seats 320, winch 320, door 360, stairs 700, floor2 1400, rack5 120, rackfan 200, rackup 260, fuse4 220. In the plan all parts use exactly these ids (copy.md has `shop_<id>`).

## What server and client say to each other
Four remotes in `ReplicatedStorage.Remotes`, as now. `TripTypes` has the types.

**Ask** (client to server, `FireServer(topic, a, b)`, at most 40 a second):

| Topic | a, b | |
|---|---|---|
| `ready` | animal, stripe | everything you see first is built. Answer: `state` |
| `crew` | animal, stripe | chosen, only in the workshop |
| `begin` | stage: 1, 6, 11 ... | start a run |
| `wheel` | boolean | sit down, get up |
| `use` | job | a short thing, see jobs |
| `hold` | job, boolean | begin or stop a thing that takes time. The server counts the seconds |
| `point` | Vector3 | a paw in my colour, at most 2 a second |
| `doubt` | rider id | question mark on or off |
| `buy` | part id | |
| `again` | | after `over`: begins at the first trip of the stage the lost trip was in |
| `test` | what, value | Studio only |

**Feel** (client to server, unreliable, 10 a second): `steer` -1 to 1, `slow` boolean, `arms` boolean (stands in the door with open arms).
**Drive** (server to client, unreliable, 15 a second): `{ dist, speed, x, lead }`: studs in this leg, studs a second, -1 to 1 in the lane, seconds.

**Tell** (server to client, `FireClient(topic, data)`). `id` is always a rider. Every change is also in the next `state`.

| Topic | Fields | When |
|---|---|---|
| `state` | `plan: Plan, state: State, you: { coins, parts, animal, stripe, home: { [kid]: number }, log: { DangerId } }` | after `ready`, and to all at the start of a trip |
| `phase` | `phase, leg, since` | every change |
| `soon` | `leg` | 8 s before a stop |
| `door` | `open` | |
| `cards` | `spots: { {id, spot} }` | who stands on which card spot now |
| `board` | `rider: Rider, seat, how: "walk" "wave" "jump" "climb"` | gets on. `jump` = caught in the wave, `climb` = bus had to stop |
| `miss` | `id` | nobody caught it. It runs to its own porch and waves, no harm |
| `up` | `id, asleep` | stands up for the next stop |
| `off` | `id, home, pay, how?` | walks out. `how = "lock"`: under water, out at the back (`Sim/Hatch`) |
| `hatch` | `open, by?, id?` | the round door at the back. `id` = a fake did it. Job: hold `hatch` |
| `late` | `step: "runs" "rope" "in" "left"`, `id, rider?, by?, left?` | a kid has missed the bus. Jobs: `rope`, hold `pull`. `board` comes with `how = "hatch"`. State: `hatch`, `late` |
| `cloth` | `by?, on?` | the cloth over the lever is pulled off (`Sim/Cloth`). State: `cloth` |
| `seat` | `id, seat, over?` | sits somewhere else now. `over` = moved over for somebody: gets up and walks there |
| `want` | `id, want?, with?` | nil = gone, `gave` = true when it gave up |
| `care` | `id, item, by` | the right thing |
| `odd` | `id, item, by` | cocoa and water float, blanket hovers |
| `water` | `id, level` | the bowl of a fish: 3 full, 2 half, 1 nearly empty. Never for a fake |
| `bowl` | `id, on, by?` | a kid that lives under water and is no fish (`Town.airy`: Lana) puts on its bowl of air, 14 s before its door, or takes it off; `by` = the sister beside it who helps. For a copy of it, too. State: `riders[i].bowl` |
| `walkie` | `id, how: "carry" "hands" "ear"?, nika?, play: "crackle" "song"?` | a kid holds the toy walkie-talkie, `how` = nil: away. Only from the tester panel until the story uses it |
| `moods` | `{ [id as text]: 0..1 }` | every 2 s |
| `pop` | `id, by, card: kid` | stopped at the door |
| `mischief` | `what, at: Vector3, with?` | |
| `eye` | `at: Vector3, seconds` | only to the driver |
| `squeak` | `at` | |
| `change` | `id, seat?, rider?, thing?` | it is this now. `rider` = looks like that, `thing` = stands there as that |
| `plop` | `id, at, by` | grabbed rightly |
| `hop` | `id, from, to: Vector3, pant` | |
| `got` | `id, by` | in the hands of |
| `boxed` | `n` | |
| `wrong` | `id, by, sticky` | |
| `twins` | `a, b, seconds` | |
| `carry` | `user, item?` | |
| `mug` | `n, full: 0..1` | |
| `mess` | `id, at, what, seat?` | something lies about now: `water` `cocoa` `paws` `crumbs` `wrapper` `tissue` `sticky` (`Sim/Mess`). `seat`: on that seat. In `state.mess`, with `old` = from an earlier trip |
| `clean` | `id, by, at, last?` | wiped. `last`: that was the last spot |
| `kicked` | `id` | the blanket of this kid is wet through, it has kicked it off |
| `lamp` | `n, on, why: "danger" "hand" "taken"` | |
| `courage` (A) | `{ [user as text]: 0..100 }` | twice a second while somebody's changes |
| `scare` (A) | `user, by: -25, why: "danger" "wrong" "sad"` | a jump down, for face, sound and buttons |
| `brave` (A) | `user, by: 30, why: "mug" "kid" "calm" "box" "song"` | a jump up |
| `curl` (A) | `user, on, by?, kid?` | hood shut, open again. `by` = the friend, `kid` = the id of the kid that did it |
| `help` (A) | `id, user` | this kid is on its way to get somebody up |
| `fuel` (B) | `k: 0..100, on: boolean` | each time it has changed by 1; `on` = the nozzle is in |
| `take` (B) | `id, what: Loot, n?, at: Vector3` | the kid in the costume puts it into its bag |
| `back` (B) | `id, what: Loot, n?, by` | somebody held out a paw |
| `lost` (B) | `what: Loot, n?` | it got off with it. Gone until the run ends |
| `empty` (B) | `id, by` | there was nothing in the bag but sweets |
| `light` | `on` | the switch |
| `window` | `n, open, curtain` | |
| `leak` | `n, open` | |
| `twist` | `ids, cake = { left, tilt, side, done }?, laps = { [rider id as text] = owner id }?, hands = { [user as text] = owner id }, mist, gust = { side, till }?` | the whole state of today's twists, also in `state.twist`. Laps and hands say whose bag it is |
| `shelf` | `list: { Own }, stands: { id }` | all things of the kids and everything on the shelves, whenever something has changed; also in `state.shelf`. `stands` = kids who wait in the aisle because something big lies on their place |
| `shrug` | `id, by` | that thing is not mine |
| `forgot`, `thanks` | `kid, what, keeper` / `id, kid, by` | for the save (`Run`): one of the crew keeps it / it is back |
| `lead` | `by, why` | a jump in the lead, not the slow change |
| `bump` | `k` | hit one |
| `wave` | `on` | the storm wave begins, ends |
| `trouble` | `id, on` | |
| `work` | `job, done: 0..1, by: { user }` | 5 a second while somebody works |
| `danger` | `id, step: "sign" "here" "right" "wrong" "gone", at?, by?` | |
| `log` | `id, by` | a new page in the log book |
| `wreck` | `step: "broken" "mended" "choose" "lever" "chosen" "boards" "flies" "stays" "gone"`, `n`, `by`, `box`, `which`, `k`, `hands`, `need`, `how` | trip 20, the bus of the fakes: `mend:<n>` is held at `BusPlan.MEND[n]`; then everybody holds `fakes:1` (home) or `fakes:2` (stay) for 3 s, `how` = `"home"` or `"stay"`; `box` = how many come out of the Lost & Found box. Nobody drives on before `gone` |
| `blimp` | `on, heat: 0..1, hole, heavy, sacks, what?: "on" "hole" "sewn" "heavy" "sack" "light" "fed" "off", by?, n?` | the balloon (`Sim/Blimp`), whole every time; without `what` only the fire has burnt down a bit. `heavy` = sacks still to throw, `n` = the sack that falls. State: `blimp`, `sacks`. Client: `bus:aloft(state.blimp, state.sacks, what, n)` |
| `mode` | `to: Water, pull: "now" "done"` | `now` = somebody should pull the lever; `done` = it changes, 6 s |
| `caught` | `on, need, done, left` | |
| `horn` | `seconds, by` | 0: only the sound. Above 0: the bus leaves in so many seconds and somebody is still outside |
| `gate` | `seconds` | the bus stands before the shut gate of the garage, it goes up in so many seconds |
| `hurry` | `seconds` | the bus honks by itself in so many seconds |
| `rope` | `user, from, how: "back"` | runs along the bus and comes in at the back (`Crew/Chase`) |
| `wheel` | `user?` | |
| `crew` | `list: { Member }` | somebody came, went, chose |
| `point` | `user, at` | |
| `doubt` | `id, by, on` | |
| `check` | `id, by, on, card?` | somebody looks at the card of this kid, or has stopped. The card comes only with it; `state.checks` has all of them |
| `lull` | `step: "road" "on" "off"`, `leg, bumps, trouble?`, `seconds, panes: { n }` | the quiet stretch (`Sim/Lull`). `road`: said before that leg begins, these are its bumps now. `on`: it begins, these windows are foggy. In `state.lull` |
| `pane` | `n, by` | a foggy window was wiped |
| `hum` | `on, tune, at, who: { {id, beat, late, off} }` | the tune of a happy bus (`Sim/Hum`): `at` in server time, `beat` = when this kid comes in, `late` in seconds, `off` in half tones. In `state.hum` |
| `bye` | `id, kid, by?, gift?: { what, look }, picture?: { look, art }` | just before `off`: whom it waves to, what it gives (`Sim/Keepsakes`). `picture` = what it drew on this trip and gives to the grown-up in the door |
| `draw` | `step, id?, place?, kid?, look?, art?, by?, from?, all` | a kid wants to draw (`Sim/Drawing`). `all` is always the whole state, also in `state.draw`: `case { at: "home" "hand" "seat", user?, seat? }`, `gap` = the pencil that is missing, `pencil { at }` on the floor, `lights { seat }`, `pages { id, kid, seat, step, hush?, n, of, look, art, need?, join?, by? }`. `step`: `asks` `waits` `bored` `case` `starts` `line` `jerk` `need` `solved` `goes` `pencil` `shows` `taken` `back` `hung` `gone` |
| `keeps` | `list: { "place:what:kid:look" }`, a drawing of a trip has `:art` behind it (`Sim/Picture`) | what hangs in the bus, places are `BusPlan.KEEPS`. In `state.keeps` |
| `say` | `line, by: id "radio" "family" "lou" "sign", words?` | ids from copy.md, never text |
| `sit` | `user, n?` | a player sits down on seat `n`, without `n` gets up |
| `gripe` | `id, list: { "cold" "hot" "scared" "fight" "dark" "mess" "ignored" }` | what this kid would tell at home. Empty: it is made up for |
| `candy` | `id, by, left` | one candy from the jar: one thing is forgotten |
| `complain` | `id, home, what` | at its front door, at once: the parent is angry |
| `call` | `n, what?, home?, less?` | the parents called the school: `n` calls on the record. `less`: a trip without one took one off |
| `fine` | `coins` | the third call: taken from the coins of the trip |
| `ticket` | `trip, home: { {id, kid, happy, new?} }, missed: { kid }, lead, coins, photos: { {what, home?, by?} }, best, star: { user, what }, thanks: { [user as text]: what }, remark: { by: "marge" "boss" "trainee", id }` | shift report. `remark` = one line, about something that really happened. Driving into the workshop. `star` = who gets the kids' drawing, `what` = what for: `driver` `blankets` `cocoa` `catcher` `comfort` `fixer` `rescuer` `lamps` `friend` `song` `passenger` (design.md, "The break at Lou's"). There is always at least one photo |
| `over` | `why: "storm" "courage", trip, kids, best, isBest, photos` | |
| `shop` | `list: { {id, price, own, can} }, sheet: id` | in the workshop |
| `part` | `id, step: "bought" "carried" "held" "on", by` | |
| `no` | `job?` | does not work now |

### Jobs: the words for `use` and `hold`
Place and rule belong to the server; the client only shows a badge at the same place (`kit.use(job, at, ...)`).

| Job | How | Where, within |
|---|---|---|
| `wave:<id>`, `stop:<id>` | use | a kid on a card spot, 8 |
| `kid:<id>` | use with blanket, cocoa or (fish only) the jug in hand; hold 2 s scared or fight, 1 s asleep | 5 |
| `check:<id>` | use with empty paws: a kid in its seat holds up its card (`Sim/Check`) | 7 |
| `leave:<id>` | use: stop looking at it | |
| `grab:<id>`, `grab:t<thing id>` | use. A kid in its seat only while you look at its card, or for 4 s right where mischief happened | 7 |
| `box` | use, with the alien in hand | 5 |
| `blanket`, `mop`, `broom`, `rag`, `cork`, `bread`, `plank` | use: take, or put back | 5 |
| `jug` | use: take the jug at `PUMP`, or put it back. Only on trips with fish (`Town.wet`) | 5 |
| `damp:<seat>` | use: pick up the damp blanket from there (`BusPlan.damp`) | 5 |
| `cake` | hold 1.6 s: put the birthday cake straight (twist) | 6 |
| `wipe` | hold 1.2 s: the misty mirror (twist) | 6 |
| `pane:<n>` | hold 1.2 s: a foggy window in the quiet stretch. Pays nothing | 6 |
| `case` | use: take the case with the pencils, from its shelf (`BusPlan.CASE`) or a bench; at the shelf put it back | 5 |
| `draw:<rider>` | use: with the case, or empty when it asks to join: it begins to draw. With the lost pencil: give it back. When it is done: take the picture; with that picture in your paws: give it back | 5 |
| `pencil` | use: pick up the one that rolled away | 4 |
| `sharpen:<rider>` | hold 1.6 s | 5 |
| `reading:<rider>` | use: the small lamp beside its seat | 5 |
| `hang:<place>` | use, with a picture: a free drawing place of `BusPlan.KEEPS`, or that of the oldest when all are taken | 5 |
| `letgo` | use: case, pencil or picture out of your paws, anywhere. Everything finds its way back | |
| `lap:<rider>` | use: take the wrong bag from this lap, or swap it for the one you hold (twist) | 5 |
| `pick:<thing>` | use: take a kid's thing, or a tool from a shelf. With a kid by the paw: that kid has it then (`Sim/Shelf`) | 5 |
| `shelf:<1-9>` | use: put up what you hold: a kid's thing, a blanket or the extinguisher | 5 |
| `own:<rider>` | use: give back the thing you hold (`item` is `own_kite`, `own_teddy` ...) | 5 |
| `rack` | use with a damp blanket: hang it up; with empty paws: push the blankets out of the mirror for 10 s | 5 |
| `ext:<thing id>` | use: take, or put back. The false one wriggles: counts as a right grab | 5 |
| `mug:<n>` | use: put under the tap (3 s by itself), take when full | 5 |
| `fire` | hold 2 s with an extinguisher | 7 |
| `burner` 2.4 s at `BusPlan.BURNER`, `sew` 4 s and `sack` 1.4 s at `BusPlan.HATCH`: only under the balloon | hold | 6 |
| `lamp:<n>` 3 s, `mess:<id>` 1 s with the right one of mop, broom and cloth, else 2.2 s, four times that for what is no fresh puddle; also in the workshop, `leak:<n>` 1 s with cork | hold | 5 |
| `window:<n>`, `curtain:<n>`, `switch`, `bell` | use | 5 |
| `lever` | hold 1 s | 5 |
| `horn` | use, at the wheel, in every phase | once every 0.8 s |
| `work:1`, `work:2` | hold, at the trouble. Alone 20 s, both 10 s | 5 |
| `free:<user>` | use: pull a friend out of the slime | 6 |
| `up:<user>` (A) | hold 3 s: open the hood of somebody who is curled up | 5 |
| `drink` (A) | hold 2 s with a full mug in hand | |
| `sing` (A) | hold 4 s, anywhere inside, once per leg; the kids join in | |
| `bag:<id>` (B) | use: hold out your paw to the kid in the costume | 6 |
| `nozzle` (B) | use: take it, put it in, pull it out | 5 |
| `knock` (B) | use: the toilet door | 5 |
| `can` (B) | hold 6 s at the filler | 5 |
| `part:<id>` | hold: carry, then hold to bolt | 8 |

**Fair for everybody:** two people can `hold` the same job, it goes twice as fast (only twice; `Sim/Both`). A friend with empty paws can also hold `fire` while somebody sprays: the hose. The server uses its own idea of where somebody is, with 3 studs to spare.

## Part B, as built (RULES, 2026-12-24)

Everything here is played by the rules, told by the server, and has a plain stand-in, so it works today and somebody else can make it beautiful. A function a part does not have is skipped. `Config.PART_B` has one switch per piece: `carry thief pranks kind frozen petrol tyre rest boss leaver panel silly lock loose rover paws`. Off = the game is as before. Each piece is one file in `src/shared/Sim`; `Trip` calls its functions (`new leg step hold done use state test`, and a few more) and lends it its own helpers in `H`. Every button is in the Tester panel (F2). Numbers: `Tune`.
"figure" below = what `Folk.new` gives back, "inside" = `Bus/Inside`, "place" = what `Places.new` gives back. Sounds are names for `kit.sound`; moments are names for `kit.moment(name, data)`.

**Holding the key** (`Hands`): every job of the kind `hold` begins as soon as you are close enough while the key is down, also after a "no" from the server, and goes on with the next one of its kind (jack, then wheel; one scared kid, then the next). A sign that shows progress must follow `work {job, done}`, not the key.

### Walk them home, paw in paw (`carry`, in `Trip`; `paws`, `Sim/Paws`)
Nobody is lifted or carried since 2026-12-24; `carry`, `lift`, `arms` and `CARRY_WALK` are only names that stayed. Some kids sleep at their stop: the snow fox at the end of trip 1, one in trip 2, later 20 % at homes and 14 % at Lantern House, at most two. Hold `kid:<id>` for 1 s to nudge one awake, `take:<id>` its paw, walk (12 instead of 16 studs a second), `give` at the front door. The stop lasts 14 s longer for each. After 16 s the grown-up at Lantern House fetches it. +4 coins, +10 courage, drawing `sleep`.
- **Two at once:** at a stop, `take:<id>` with one kid by the paw takes a second one that gets off there, too, on the left. With one paw full `kid:<id>` still nudges a sleeper. `give` gives both, `down` lets go of both.
- **The other paw:** `take:<id>` within 5 studs of whoever leads the kid. Both walk 15. Further apart than 9 studs it slips out. +5 courage for both after 8 studs together, once for each kid, and both get the +10 at the door. When the one who leads lets go, falls or leaves, the friend leads on. Never for a fake.
- **The packed bag** (`stay:<id>`) and **the bored kid** (`paw:<id>`) walk back to their seat on the same paw and sit down by themselves within 5 studs of it. Let go: they go alone.
- When the storm takes the bus, the run ends or the bus is home, every paw is let go.

| Message | Data | Draw |
|---|---|---|
| `lift` | `id, by, side?, over?` | the paw is taken: figure `lead(Pair.by(figure))`, on the right, `side = "left"` on the left; sound `kid_lift`, moment `lift`. `over`: the friend leads on, nothing begins again |
| `paw` | `id, by?` | a friend has the other paw, or lets go of it (no `by`): it walks between the two |
| `swing` | `id, seconds` | it swings between the two (`Sim/Beside.swing`) and giggles. Only on the pavement, the aisle is too narrow |
| `lay` | `id, by, how, seat?, at?, home?` | let go. `door`: it runs to its family, moment `handover`. `seat`: back on the bench. `rain`: outside, awake and cross; `home` = it walks in by itself |
| `stays` | `id` | slept through its stop, goes on to Lantern House |

Icons `carry`, `handover`, `putdown`, `wake`. `Seated.up` = this is its stop, `Seated.arms` = who leads it, `Seated.friend` = who has the other paw, `Seated.side`, `Member.item = "kid"`.

### The kid in the costume (`thief`, `Sim/Thief`)
From trip 3 in every third trip one kid has a costume (`Rider.costume`) and takes one thing: a lamp, an extinguisher, a mug, two blankets or something from the small shelf. From trip 8 on a third of them take nothing. The bag bulges; hold out a paw and it comes back. Let off with it, it sneaks 7 s to the door, then the thing is missing until the run ends. At most three are missing.
| Message | Data | Draw |
|---|---|---|
| `take` | `id, what, n?, at` | `inside:gone(what, n, true)` = a clean patch where it was; figure `bag(what)`; sound of the piece |
| `sneak` | `id, seconds` | on tiptoe to the door |
| `back` | `id, what, n?, by` | `inside:gone(what, n, false)`, figure `bag(nil)` |
| `lost` | `what, n?` | a missing thing stays missing: `state.missing = { {what, n?} }` |
| `empty` | `id, by` | asked, and there was nothing in the bag |
Job `bag:<id>` (`use`, within 6), icon `giveback`. `what`: `lamp extinguisher mug blankets` or a small part.

### Harmless accidents (`pranks`, `Sim/Pranks`)
Never costs courage, never the same one twice within 10 s, the kids giggle (figure `giggle()`).
| Message | Data | Draw |
|---|---|---|
| `foam` | `user, by, seconds = 6` | `crew:foam(seconds)`, mine `paws.foam(seconds)`; sound `prank_foam` |
| `inbox` | `user, by, seconds = 2` | the lid flies open, the friend sits in the Lost and Found box and cannot walk; mine `paws.box(true)`; sound `prank_box` |
| `outbox` | `user` | out again with a hat until the workshop: `crew:hat(true)`, mine `paws.hat(true)`, `Member.hat`; sound `prank_hat` |
| `sat` | `users, seconds = 1.1` | hard brake from above 40: everybody standing in the aisle sits down: `crew:bump()`, `paws.bump()`; not the driver, not who holds a kid or stands in the door with open arms |
Jobs (`use`): `foam:<user>` with an extinguisher within 7, `put:<user>` with empty paws, both of you at the box. Putting out a fire also hits friends within 5. Icons `exting`, `box`. Until the real paws have `foam`, `box` and `hat`, `Plain/Paws` draws them in front of the eyes; a function that exists in `Crew.paws` always wins.

### The kinder answers (`kind`, `Sim/Kind`)
Nobody tells you, only a picture without a word appears. The Tapper and the Hitchhiker remember it until the run ends (`state.friends`), the log book for ever (`you.kinds = { tapper = true }`: the second half of the page).
| What | Job | Then |
|---|---|---|
| a blanket out of the tapped window | `kind:tapper` | the blanket is gone for this trip. Next time he only taps the song for 9 s: +courage, nobody has to do anything |
| a cocoa out of the front door while you pass | `kind:hitchhiker` | next time his sign warns of what lies ahead: `danger.warn = dng_hit_kind_<1-6>` |
| empty paws under the burning machine | `kind:fire` | a burnt cocoa (`carry cocoa`). Any kid loves it: message `kind {id = "burnt", kid}`. The fire still has to be put out |
Message `kind {id, by, n?, at?, kid?}`; `danger` now also has `kind = true` (he is a friend) and `warn`. Danger models: `d:kind(warn?)` is called when he gets something and when he comes back as a friend.

### The small stories (`stories`, `Sim/Stories`, `client/Stories`)
At most one step a trip. The people of a story are no passengers: no seat, no card, no rider id, and no message about them names a passenger.
| Message | Data | Draw |
|---|---|---|
| `story` | `step = "on"`, `id = "trainee" "ira" "park"`, `n` | the step begins: figures come |
| | `step = "ask"`, `what = "visit" "battery" "buttons" "left"` or nil | what can be done now, nil: no longer |
| | `step = "did"`, `how`, `by?` | `ride` `grab` `battery` `buttons` `left` |
| | `step = "done"` | told, saved for everybody on board at once; what stays in the bus is there (`Stories.things`) |
| | `step = "off"`, `done` | the end. `done = false`: it comes again on a later trip |
| | `step = "leaves"`, `step = "guests"` with `n` | Benno gets off; so many of the fakes who stayed ride along |
Jobs (`use`): `story:ride`, `story:grab`, `story:battery`, `story:buttons`. Lines come as `say` with `by = "trainee" "ira" "tessa" "park" "albert" "line" "guest"`. State: `stories = { [id] = steps }`, `story`, `aboard`, `guests`, `fakes`, `trainee`, and `tale` = the step still to come, so that it can be carved. Places: `Stories.spots(BusPlan)`.

### Trips without an end (`Sim/Course`, `Sim/Turns`, `Sim/Hand`, `Sim/Small`, `Sim/Record`; `client/Stories/Small`, `Workshop/Ahead`, `Spots/Nine`, `Bus/Best`)
Why and how: [decisions-endless.md](decisions-endless.md).
- `plan.big` = "storm" "wreck" "ways" "marge" "nine" "boss" or nil, `plan.quiet` = true or nil, `plan.ahead` = five `{ trip, big?, signs }` for the board at the depot. `stop.nine` = the second bus has broken down at this rescue stop.
- `Course.over(trip, Tune)` gives the numbers of a trip: `Tune.LATE` and the quiet trip lie over `Tune`. Whoever needs a number of a trip asks `self.tune`, never `Tune`.
- **Badges** (`Hand.BADGES`, `client/Crew/Badge`): after trips 10, 25, 50 and 100, handed over like a tool with the ids `badge_10` to `badge_100`, kept in `data.given`. `Run` writes `badge` = 0 to 4 into every member of `state.crew` and of `crew`; `Crew:badges(n)` sews them on, `Paws` reads its own from `state.crew`. No coins, no power.
- **Only to one player:** `you.hand` = what is held out to them now, `tell "hand" { id?, took? }`, `use "hand:take"` near `BusPlan.HAND`. Kept in `data.given`.
- `you.record` = `{ best, crew, bus }`: my best trip, the best trip of exactly this crew (0 = alone or never), the best of whoever on board got furthest. **The stage screen needs only `you.record`.** The slip at the end of a run has `best` and `crew`. A crew is kept in `data.crews` as "number:trip", without names or ids.
- `state.marge` = `{ cocoa }` while she rides along; `tell "marge" { step = "on" "count" "cocoa" "off", n?, odd? }`, `use "marge"` with a cocoa. While she is there everything for "radio" is said by "marge".
- New stories `boat` `pigeon` `ticket`, four steps each. A step `at = "hall"` has leg 0 and is told in the workshop. Answers: `story:plank` `story:board` `story:crumbs` `story:punch`.

### Nika's family, the sightings, Greta (`Sim/Kyuti`, `Sim/Cast`, `client/Stories/Kyuti`)
The same `story` messages, `id = "lana" "nika" "greta" "sky" "benno"`. Here the people **do** ride: `Sim/Cast` gives today's passengers their names before the trip starts, and none of them is a fake.
| `step` | Data | Draw |
|---|---|---|
| `on` | `part = "farm"`?, `back`? | `back`: Nika has given it back, so the other scene is played |
| `lean` | `lean, by, how` | she turns the walkie-talkie to you (above 0) or to her scarf (below) |
| `fork` | `road = "farm" "on"`, `wish`, `choice` | the bus takes the turn, or not |
| `part` | `part = "on"` | what follows on the road |
| `off` | `more = true` | the rest is told at the farm |
| `tell` | `to = "marge" "boss" "june"`, `n, by, cocoa`? | somebody has told it |
| `guests` | `benno`? | it is Benno who rides along |
Jobs: `story:clasp tape hang lamp proof drawing give keep tell`. State: `lean`, `choice = "back" "keep"`, `saw`, `benno`, `tale.leg`; `plan.town = { sill, lamp }` for what hangs in the town. `fakes` is now `back` or `ship`; `home` and `stay` are old saves.

### Stiff with cold (`frozen`, `Sim/Frozen`)
From trip 16 (`FROZEN_FROM`) in half of the storm waves; with one or two players only after the last kid at the curb. **It stays in its seat** (since 2026-12-25; before that somebody carried it to the heater, and the heater at the drying rack now only dries blankets). 25 s on the clock. The heating of its row thaws it in 10 s, a blanket or a cocoa (`kid:<id>`) in 10 s, both together in 5. Too late: a block of ice in its seat, which the same warm things thaw in twice the time. Nobody tosses it out any more.
| Message | Data | Draw |
|---|---|---|
| `frozen` | `id, seconds` | figure `frozen(1)`; `signs:ring(figure, seconds)` = a ring over its head that runs out, 2.3 studs and never below 38 px (until 2026-12-25 only the stand-in signs had it), `ring(figure, nil)` = away; want `frozen` = the patch with the snowflake; moment `frozen` |
| `thawing` | `id, k, n` | twice a second while something warms it: `k` 0 to 1, `n` = how many warm things. The figure gets its colour back with `k` |
| `thaw` | `id, by?` or `id, late = true, caught = { id }` | in time: `frozen(0.4)`, after 2 s `frozen(0)`. Late: `sniffle(true)` for it and up to two neighbours |
| `sneeze` | `id` | every 9 to 16 s |
In `state.riders`: `frozen`, `iced`, `thaw`.

### A fake that nobody finds (`bold`, `Sim/Bold`), and what gives it away (`tells`, `Sim/Tells`)
From trip 7 (`BOLD_FROM`) on a fake climbs one step with each mischief, about every 12 s: a lamp, the kid beside it, the front. In a quarter of the cases it is one of the old pranks instead, and trips 1 to 6 only have those. A thing turns into a kid before it walks. In the storm (`caught`) it goes back to its seat.
| Message | Data | Draw |
|---|---|---|
| `bold` | `step = "lamp", n, seconds` | this lamp stutters; then the usual `lamp`. With `off`: somebody caught it, the lamp stays on |
| `bold` | `step = "scare", id?, at, to, seconds` | it whispers to the kid beside it, everybody near looks there; then `want scared`. Without `id` it is a thing |
| `bold` | `step = "front", id, what, way, seconds` | gets up and walks `way` backwards to the `wheel` or the `door` |
| `bold` | `step = "front", id, what, at, on = true` | it is there. `wheel`: nobody can drive. `door`: the door stays shut and a stop does not begin, but its clock waits. `state.bold` is the same table |
| `bold` | `step = "front", id, off = true, seat?` | gone; with `seat` it walks back |
| `slip` | `id, sign, seconds` | a small mistake: `feeler` on trips 1 to 5, `patch` and `tail` in turn on 6 to 10, none later. Never on a kid |
Job: `grab:<id>` as always, within 7 of where it stands. `mischief` has two more words, `lamp` and `scare`.

### Cold or sick (`ail`, `Sim/Ail`)
From trip 11 (`AIL_FROM`) on 4 of 10 kids that shiver are not `cold` but `sick`. Over both hangs the patch `shiver`; in the sentence they say half of them only shiver. In a draught it is always cold. Jobs: `medicine` (take, or put back) within 5 of `BusPlan.MEDICINE`, then `kid:<id>`.
| | You see | Helps |
|---|---|---|
| `cold` | blue nose with a frozen drop, clouds of breath, rubs its arms | blanket |
| `sick` | two red cheeks, no breath, hangs to one side, paws on its belly, coughs | item `medicine` |
| Message | Data | Draw |
|---|---|---|
| `ail` | `id, item, by, seconds = 5` | the wrong thing: it is offended, mood -0.12, nothing helps for 5 s; its own clock waits and has at least 14 s left. A blanket stays in your paws |
| `care` | `id, item = "medicine", by` | it helped |

Seat heating is a third way for a cold one. It does nothing for a sick one, so a kid that still shivers in a warm row is sick.

### The last four switches (`cockpit`, `Sim/Cockpit`, `client/Later/Cockpit`)
Headlights 21, wipers 24, door lock 27, radio 28. `panel.more` = `{ head, wipers, bolt, radio, tired, has = { head, wipers, bolt, radio } }`.
| Job (`use`, PANEL, 4) | Power | What |
|---|---|---|
| `head` | 1 | on or off. Up to two dark, foggy stretches of 11 s a trip: without lights 85 % of the speed, and after 5 s one kid is scared |
| `wipers` | 1, for 6 s | clean the windscreen, then stop by themselves |
| `bolt` | - | the door. Not at a stop, only to open it there. Whoever runs after the bus stays out. At a stop nobody gets on or off until it is open; after 8 s it springs open |
| `radio` | - | one line of weather that is true (`wth_*`), then 30 s of music (moods up to 0.75), then 45 s of rest |

| Message | Data | Draw |
|---|---|---|
| `dim` | `on` | fog and dusk (`Look.murk`), less of it with lights |
| `screen` | `k = 0..1, splash?` | drops on the windscreen, never in the middle before the wheel |
| `runner` | `step = "runs" "in" "out", id = 901, seconds?, shut?` | a fake beside the bus. `in`: `hop` follows, it can be caught at once |
State: `dim`, `screen`, `runner`.

### Loose things on the roof (`roof`, `Sim/Roof`, `client/Later/Roof`)
| `roof` | Data | Draw |
|---|---|---|
| `step = "loose"` | `what = "case" "parcel" "ladder", side = -1 or 1, left = seconds, owner?` | it knocks, the hatch in the ceiling opens |
| `"tied"` | `by` | quiet again |
| `"fell"` | | over the edge |
| `"back"` | | wet beside the door until the bus leaves |
Job (`hold`): `strap` at `BusPlan.HATCH`, two are twice as fast. State: `roof { step = "loose" or "fell", what, side, left, owner }`. `Tester`: `roof` with `case`, `parcel`, `ladder`, `falls`.

### The day in the sun (`Sim/Sunny`, `client/Later/Sun`)
`plan.sunny = true` (trip 13, or 23 for a run that began later). `leg.puddles` = `{ { at = 0 to 1 of the road, x = lanes } }`.
| Message | Data | Draw |
|---|---|---|
| `splash` | `n, k, x, by?` | the bus went through puddle `n`; `k` 0 to 1, how well it was hit |
| `clouds` | `on = true` | the last road: the light goes, the storm is drawn again |
State: `sunny` = true until the clouds come. `Tester`: `splash_now`.

### A fake that copies one of the crew (`copycat`, `Sim/Copycat`, `client/Later/Copycat`)
On trip 17, then on every fifth trip from 29 on (`Course.copycat`). It does what somebody of the crew did ten seconds ago and has no effect on anything. Its id is 900. Found, it becomes a fake like the others (`plop`, `hop`, `got`, `boxed`).
| `copycat` | Data | Draw |
|---|---|---|
| `on` | `id, who, animal, stripe, at` | gets on behind the last one, in the coat of `who`: a figure of `Crew` |
| `at` | `at, job?, item?, seat?, sorry?, wave?` | at most 5 a second: where it is and what it does there |
| `check` | `by, on, card?` | it stands still and holds up a card |
| `none` | `user, by` | a real friend was asked: empty paws |
| `off` | `found?` | gets off and waves; `found`: `plop` follows |
Jobs (`use`): `check:900`, `grab:900`, `leave:900`, and `check:m<user>` for somebody of the crew. State: `copycat { id, who, animal, stripe, at, job, item, seat, looks: { user }, card? }`. `say` has `by = "copycat"`.

### Two problems that want opposite things (`clash`, `Sim/Clash`)
From trip 10 (`CLASH_FROM`) on 7 of 10 Tappers and fires bring a wish of a kid with them, together with their sign. No message of its own: it is a `danger` and a `want`.
| Danger | Wish | Why not both the plain way | The clever answer |
|---|---|---|---|
| Tapper | the kid beside his window is `hot` | he goes when the curtain is shut, and behind a shut curtain a window cools nobody (true on every trip) | the window across the aisle |
| fire | the kid nearest to the machine is `thirsty` | after the foam no cocoa for 10 s, and none while it burns | a full mug taken out during the sign, or `kind:fire`, the burnt one |
The danger ends 14 s (Tapper) or 18 s (fire) after its sign, the kid gives up after 30 s.

### The control panel (`panel` `silly` `lock` `loose` `rover`, in `Sim/Panel` and so on)
New things come one a trip (`Tune.*_FROM`); the table for all of them is in `decisions-together.md`, and `tests/news.spec` holds it: heating and window motor 4, things that roll 14, red button and bored kid 15, fuse and a fake at the switches 18, wheel lock 19. `Sim/Dash` is the layout of the switches and the camera of leaning in; the model (`Inside/Switches`) and the specs both read it. The last row has headlights, wipers, door lock and radio, see below.

| Job | How | Where, within |
|---|---|---|
| `row:<1-5>` | use: heating of row A to E on or off | PANEL, 4, at most every 0.2 s |
| `shut` | use: the motor shuts every open window in 4 s, then rests for 40 s | PANEL, 4 |
| `red` | use | PANEL, 4 |
| `lock` | use, only at the wheel: lock it, or let go | PANEL, 4 |
| `lean:1`, `lean:0` | use: I bend over the switches. Only for the eyes of the others | PANEL, 4 |
| `fuse` | hold 3 s, two of them 1.5 s | FUSE, 5 |
| `pick:<id>`, then `own:<rider>` | use: pick a thing up, give it back to its owner | 4, then 5 |
| `paw:<rider>` | use: take the bored kid by the paw, walk it to its seat | 4 |

| Message | Data | Draw |
|---|---|---|
| `panel` | `rows: { bool }, motor, rest, out, power, used, heat, windows, red, lock` | the whole board after every change. `heat windows red lock` = this switch is there on this trip |
| `fuse` | `out, by?` | all lamps and switches dark, or back. What was on comes back on, the one that was too much does not |
| `care` | `id, item = "heat"` | a cold kid is warm. `item = "own"`: it has its thing back |
| `fiddle` | `id, step: "go" "press" "back", row?, on?` | a fake sneaks to the panel, bent over. A bold one at the wheel or the door sends only `press` |
| `silly` | `what?: "bounce" "tune" "colours" "sneeze", seconds?, by?, id?` | the red button. Without `what`: over now. `id` = a kid pressed it |
| `lock` | `seconds, by?` or `left = 3` | the wheel holds; `left`: three seconds more; `seconds = 0`: over |
| `roll` | `id, what: "lunchbox" "satchel" "mug", owner, at, from?` | lies in the aisle. `sat` with `on = id`: somebody stumbled over it |
| `rolled` | `id` | it is gone from the floor |
| `rover` | `id, step: "go" "reach" "press" "back" "led" "home", seconds?` | the bored kid, upright and slow, a paw out. A fake runs bent over |
| `lean` | `user, on` | the friend bends forward, paw at the switches |

In `state`: `panel`, `leans: { user }`, `fiddler`, `silly { what, seconds }`, `lock { seconds, by }`, `loose: { {id, what, owner, at} }`, `rover { id, step, at }`.
Leaning in is only a camera of one's own: `Panel/Lean` asks `Rig` for it and gives it back when anything in `ENDS` happens (`src/client/Panel/init.luau`).

### The needle and the gas stations (`petrol`, `Sim/Petrol`)
**Not `leg.exit`, as written above: the bus stands in the phase `trouble` with `work.id = "petrol"`.** Trips 1 to 3 full; trip 4 begins with 35; one trip uses 40. From trip 4 two stations a trip, at 0.72 of a leg without a wave. The sign comes 8 s before. Steer right (x above 0.5) for 1 s in the last 4 s. An empty tank coughs along at 18 studs a second and turns in by itself.
| Message | Data | Draw |
|---|---|---|
| `fuel` | `k, on` | `inside:fuel(k, on)` the needle and the red lamp below 25; `station:fill(k / 100, on)` |
| `station` | `step, leg, at` | `sign`: build `Station.new(kit)` and roll it in; `in`; `passed`; `spill` = `station:spill()`, a puddle of all colours, 3 s of lead gone |
| `loo` | `id, seconds` / `knock, by` / `back` | a kid runs into the little house: `station:loo(busy)` |
`Station.new(kit) -> { model, fill, spill, loo, step, destroy }`, a new part, folder `src/client/Station`, stand-in `Plain/Station`. It is built beside the standing bus: pump at `BusPlan.PETROL`, door of the little house at `BusPlan.LOO`, filler at `BusPlan.FILLER`. Jobs (`use`): `nozzle` puts it in and takes it out (it fills by itself in 10 s and spills 6 s later), `knock:<id>`. Under the roof +5 courage a second. Want `toilet` (no word yet).
Not built: two come out of the little house, the station that is not one, the gas can, jetty and air bubble.

### The bus itself breaks (`tyre`, `Sim/Breaks`)
| `id` | From trip | Why | Until it is repaired |
|---|---|---|---|
| `tyre` | 2 | always a nail on trip 2; later the third bump with somebody at the wheel | 60 % speed |
| `boil` | 7 | 60 s at full speed; at 75 % the kettle sings (`kettle {on}`, `inside:kettle(on)`), ease off and it never comes | 60 % speed |
| `lamps` | 9 | a branch, one trip in three | full speed, but dark |
| `door` | 8 | three kids pulled in at more than three quarters of full speed | full speed, the door hangs half open, every 9 s another kid is cold |
Message `broken {id, on}`: `bus:broken(id, on)` (what `Bus.new` gives back) and `inside:broken(id, on)`; `state.broken`. The driver holds the pedal for 1.2 s and the bus stands: phase `trouble`, `work.id` = the same id, `Trouble.new(kit, {id})` lies beside it. Handles: `BusPlan.FIX[id]`. Jobs `hold work:1`, `work:2`: 20 s alone, 10 s for two. Icons: `jack`, from 0.4 on `wheel`; `water_bonnet`; `bulb`; `unjam` (one outside, one inside). Lou repairs whatever is left.
Not built: leaks, the wheel that rolls away or is an alien.

### The break at Lou's (`rest`, `Sim/Rest`)
1.5 s Marge says hello (`mrg_hi_*`), except when Lou has a present. About 7 s + 0.7 s for every photograph: `moves {what = "radio" | "gate" | "box"}`, another one after every trip: `shop:moves(what)`, sounds `radio_crackle`, `gate_knock`, `box_giggle`. 18 s: `ready {}`, `shop:ready()`, the kettle whistles.

### Arthur Cole and Benno (`boss`, `Sim/Boss`)
Trip 5 and every fifth one after it, on a stretch without wave, trouble, danger or station. Figures `heron` (grown) and `trainee`.
| Message | Data | Draw |
|---|---|---|
| `boss` | `step = "warn"` | Marge, 15 s before |
| | `"on", at, trainee` | he gets on. `trainee = true`: Benno stands there in the spare raincoat |
| | `"check", what, ok, at?, to` | he walks to `to`, looks at `at`: `what` = `lamp pud sulk damp`. A tick (+3 coins) or a cross (costs nothing); sounds `boss_tick`, `boss_cross` |
| | `"rattle"`, then `"lid"` or `"open"` | the box rattles; somebody within 6 of it holds the lid, or he looks in and shuts it |
| | `"cocoa", by, seconds = 10` | everything waits |
| | `"who", seconds = 10` | he asks who this is |
| | `"off", ticks, crosses` | |
| `trainee` | `"told", by, seconds = 5` | somebody pointed at him; a cocoa for the boss still stops it |
| | `"driver"` / `"boss"` | decided, once for this crew, saved. `driver`: he fills a mug every 45 s (`"helps", n`). `boss`: his line in crayon |
Jobs (`use`): `boss` with a cocoa within 7, `trainee` = point at him. `ticket.remark` after his visit: `{ by = "boss", id = "rep_boss_*", crayon? = "rep_trainee_*" }`.
**The one at the school** (`Sim/Caller`, a part of the piece `boss`; `Config.PART_B.caller = false` switches it off). `Run` keeps `had` = who has been there in this run and asks `Caller.who(seed, trip, had, tune)`. Never on a big trip or one that brings something new, never at a stop that a story or the boss has taken.
| Message | Data | Draw |
|---|---|---|
| `caller` | `"on", look` | he comes to `Stories.spots.door`. `look`: 1 really him, 2 taped badge, 3 rubber boots, 4 green curl (figure `heron`) |
| | `"ask"` | he has said it: the prompt with two answers |
| | `"did", how = "yes" "no", real, by` | |
| | `"off"` | the bus leaves |
Jobs (`use`): `caller:yes`, `caller:no`. State: `caller = { look, ask, how }`, `callerLook` = the figure to carve beforehand. Lines: `say` with `by = "caller"`.
Not built: grabbing him, aliens that get out of the box when he opens it.

### A kid who has had enough (`leaver`, `Sim/Leaver`)
From trip 2: the same kid forgotten twice stands at the door.
| Message | Data | Draw |
|---|---|---|
| `packs` | `id, on, how?, by?` | on: bag and cap, walks to the door, figure `packed(true)`. off: back to its seat |
| `walker` | `id, step, at?` | `off`: it trudges along the curb at `at` studs of this leg; `in`: hops in; `missed`; `waits`: stands offended at the next stop and gets on |
Job `stay:<id>`: `hold` for 2 s; with empty paws you then have it by the paw and walk it back to its seat. Or `use` with a cocoa. Beside the walker: x above 0.45 and slower than 26. One at a time, nobody is ever lost.

### The kids' own things and the shelves (`shelf`, `Sim/Shelf`, `Sim/Own`)
Big things go up, favourite things stay on the lap. `Own.deal` says who brings what (from the seed), `Shelf` what happens, `Tune.SHELF` holds every number, `BusPlan.SHELVES` the nine places, `BusPlan.shelf(seat)` the nearest one. What you see: `client/Shelf`, what you can do: `client/Shelf/Offers`, the models: `client/Folk/Own` (two meshes for each kind and one number patch for each house).
| From trip | New |
|---|---|
| 3 | what was forgotten in an earlier run lies on a shelf again |
| 7 | one kid with one big thing (`kite` `ring` `pack`). It blocks the place beside it. Later up to 1, 2, 3, 3 of them for 1 to 4 players, none on every fifth trip |
| 8 | favourite things (`teddy` `satchel`): half of the frights do nothing to that kid |
| 12 | wild driving: something wobbles for 1.4 s, then lies in the aisle |
| 14 | a blanket or the extinguisher can be put up. `ext:<id>` works up there as well, and `things[].at` says where it is |
| 17 | once a trip a fake says "mine" about something with another number than the one on his card |

- **A thing is in one place:** `seat`, `lap`, `shelf`, `floor`, `paw`, or `away` with a kid who comes back. One thing on each shelf.
- **Wishes** `shelf` (put it up) and `mine` (that one is mine). Nobody gives them up for good and they never cost courage.
- **No place left:** the kid gets the blocked place and stands in the aisle beside it (`stands`). The bus drives. It sits as soon as the thing is up or another place is free.
- **Wild** is a bump that was hit (hook `bump`), the pedal at full speed (hook `brake`) that stays down until the bus is below 24 within 0.6 s, or steering hard (`Tune.SWERVE`). Never in the storm wave.
- **One system with what rolls down the aisle** (`Sim/Loose`): whatever has fallen lies on the floor of `Loose`, by its rules for the place, for stumbling and for how many at most. `Loose` measures the hard brake and the hard steering, and one jolt does one thing: something on a shelf begins to wobble, or else something rolls. Numbers of things on shelves begin at 1001; `shelf` stands before `loose` in `PIECES`, so `pick:` and `own:` are asked there first.
- **At its stop** a kid waits 12 s for its thing (24 s while somebody carries it), then it goes without. `forgot`: the first of the crew keeps it in the save (`Profile.kept`), so that it never exists twice.
- **The house number counts,** not the name: brothers and sisters may have each other's. Another kid shakes its head (`shrug`). A fake takes everything.
- `H.want(..., "scared")` asks `Shelf.hugs` first. In the storm itself (`caught`) everybody is afraid.

## Who owns what
Only touch your own folders. Edits elsewhere: write the line you need in your report.

| Part | Folders |
|---|---|
| **RULES** | `src/shared/Sim` (except Travel, Glide, Shots, Gearbox), `src/server`, `src/client/Main.client`, `Ride`, `Hands`, `StopKit`, `Tester`, `Plain`, `tests`, `scripts`, `Config` |
| **KIDS AND ALIENS** | `src/client/Folk` |
| **CREW** | `src/client/Crew` (new), `src/client/Bus/Inside`, `Bus/Front`, `Bus/Mirror`, `Moments/Gloves` |
| **PLACES** | `src/client/Places` (new), `src/client/Stops`, `src/client/Road/Depot*` |
| **WORLDS** | `src/client/Road` except `Depot*`, `River`, `Lake`, `Deep`: road, sky, light, weather, the landscapes `Hill`, `Low` |
| **TROUBLE AND STORM** | `src/client/Trouble`, `src/client/Dangers`, `src/client/Storm` (new) |
| **WATER** | `src/client/Bus/init`, `Shell`, `Skin`, `Paints`; `src/client/Water` (new), `Road/River`, `Road/Lake`, `Road/Deep` |
| **SIGNS** | `src/client/Ui`, `Hud`, `HudEnd`, `HudIcons`; `src/shared/Words.luau`, `scripts/words.py` |
| Later, others | `src/client/Moments` (except Gloves), `src/client/Sound*` |

Two seams need care:
- **The bus.** WATER builds the shell: walls, windows with panes, door, roof, floats, stairs, upper floor. CREW builds everything between the walls: benches, lamps, curtains, machine, rack, box, dashboard, mirror. The border is the inner face of the walls, x = ±8.6, y 0 and 12.4. **The bus is 18 wide now and the drawn one is 13**, so both start with that. As soon as `Bus.PLAN = 2` stands in `Bus/init`, the game shows it; until then everybody sees the stand-in, which already has the right size.
- **Living things.** Every figure with a face is made by KIDS AND ALIENS, also families, Lou, Albert Doyle, the Hitchhiker, the Tapper and the Substitute. PLACES and TROUBLE only put them somewhere.

## The parts, one by one
`kit` is `TripTypes.Kit`. `new` and `load` may take time: at most 4 ms a frame, 5 s in all. `step(dt)` comes once a frame. All parts are anchored, without collision, touch and query. Nothing asks the server except through `kit.ask`.
**A stand-in** lives in `src/client/Plain/<Name>.luau` with the same functions. RULES writes them; they are plain blocks that show the same state. `Main` takes the real module when its folder exists, otherwise the stand-in. A function that is missing in the real module is skipped, so an unfinished part never stops the game.

### 1 RULES
The whole game with stand-ins, so that a trip can be played on the first day.
- `Sim/Plan.make(order: { seed, trip, players, parts, reached, road, twist? }) -> (Plan, Secret)`. The same order gives the same plan. Trip 1 for a crew in which somebody is new is the plan of `Sample`.
- `Sim/Trip.new(plan, secret, crew, tune) -> Trip`; `trip:step(dt) -> { {topic, data, to?} }`; `trip:act(user, topic, a, b, at)`; `trip:feel(user, steer, slow, arms)`; `trip:join(user)`, `trip:leave(user)`; `trip:state(user) -> State`.
- Sim modules use no Roblox globals, so they get `BusPlan` handed in; `tests/busplan.spec.luau` shows how a test loads it. `Town` can be required directly.
- `Sim/Crews.luau`: simulated players who only see what a real one would see. They walk, take time to notice, make mistakes. Careful, careless, idle and spoiling ones.
- `server/`: remotes, characters, saving, `Body` (the invisible boxes: add stairs, upper floor and the hole in the roof when `floor2` is there).
- `Main` and `Ride`: turn every Tell into calls of the functions below. Build the `Kit`.
- `Hands`: the old one reads keys directly. Roblox now recommends its Input Action System for keys, gamepad and touch together; use it when you rebuild. New: pedal (S, left trigger, a thumb button), point, stop a kid.
- Character: Roblox's own body, 5.2 high, walk 16, eyes at 4.9; players walk through each other and through kids.
- **Courage (A)** replaces lamps as lives everywhere: `Trip`, `Run`, `Crews`, `Tune`, the tests. `Plan` treats one player like four: same troubles, same dangers, same trips.
- **Proof:** a whole trip 1 and a trip 3 played in the lab from title to workshop and again, alone; two clients with one leaving and coming back in the middle; the table of design.md from `scripts/fair.py`, 300 runs for each number; the tests of `CLAUDE.md` (pacing, 28 days).

### 2 KIDS AND ALIENS
The functions of today's `Folk` stay (`place`, `walk`, `sit`, `want`, `receive`, `mood`, `lean`, `brake`, `wave`, `clear`, `twin`, `step`, `destroy`). New or changed:
- `Folk.new(parent, kind, look, o: { grown: boolean?, home: string?, bowl: boolean? }?)`. The cap has the ribbon of `home`. **Kids are 2.6 high and 1.7 wide; sitting, the head ends about 3.9 above the floor. Grown-ups 5.6.** Set `Folk.PLAN = 2` when that is so; until then the demo kit shows stand-ins. Extra kinds: `alien`, `mole`, `tortoise`, `hound`, `teacher`, `hitchhiker`, `tapper`, `substitute`.
- `f:walk(points, done, speed?)`; `f:sit(at: CFrame, now?)`: faces where `at` looks. `f:up()`; `f:jump(from, to, seconds, done)` into somebody's arms.
- `f:want(want?)`: only the body language. The picture above is by SIGNS. `f:fight(other)`, `f:asleep(on)`, `f:sulk()`.
- `f:bowl(on, by?, now?)`: only a kid made with `bowl = true`. The bowl of a fish, but full of air: ears inside, cap on top. `by` = the figure beside it that helps, `now` = without the movement.
- `f:receive(item, honest)`: honest false = floats, hovers.
- `f:card(model?)`: holds what SIGNS drew in front of the chest, readable from 8 studs.
- `f:become(kind, look, home?)` with a small puff; `f:plop(done)` out of a disguise; `f:hop(to, seconds)`, `f:pant()`, `f:carried(by: () -> CFrame)`, `f:squeak()`.
- `f:help(way: { Vector3 }, done)` (A): climbs down, trots over, pulls a hood open with both paws, trots back. `Folk.new(..., { costume: "ghost" "pumpkin" "robot" "bus" })` and `f:bag(what?)` (B): the pumpkin bag, bulging in the shape of what is in it; a lamp glows through.
- `Folk.thing(what, false?) -> Model` for every ThingKind and Item, foot at the pivot. **The false one is exactly the same model.** `Folk.peek(box: CFrame, n)`: aliens that look out of the box.
- **Stand-in:** round body, two eyes, hat.
- **Proof:** `scripts/demo.sh Folk`: all kinds in a row from the front, from behind and through the mirror size (40 px high); two copies side by side; every need; plop, three hops, box. Twelve at once under 0.8 ms a frame.

### 3 CREW
- `Crew.new(kit, player, animal, stripe) -> c`. Hides Roblox's body, hangs the animal on it: 5.6 high, 3 wide. `c:carry(item?)`, `c:work(job?)`, `c:sit(at?)`, `c:arms(on)`, `c:point(at)`, `c:sticky(seconds)`, `c:fly(from, to, seconds)` (the rope), `c:courage(k, top)` (A: five glowing buttons on the front of the coat, shaking below 40), `c:curl(on)` (A: a round yellow ball with a drawstring, it can roll), `c:step(dt)`, `c:destroy()`. Fades by itself when nearer than 3 studs to the camera.
- `Crew.paws`: `item(item?)`, `work(job?)`, `wheel(steer, slow)`, `arms(on)`, `courage(k, top)` (A: the five small buttons on your sleeve, and below 40 the edge of the hood in the picture), `curl(on)` (A: the picture through the hole of the hood), `step(camera, dt)`. Your own two sleeves and paws, never more than 18 % of the picture. Before 0 the hood covers at most a fifth of it, and only the edges.
- `Crew.rack(kit, at: CFrame, now, done: (animal, stripe) -> ())`: five coats on hooks in the workshop; you put one on.
- `Bus/Inside.new(parent) -> inside`: `lamp(n, k)`, `curtain(n, k)`, `mug(n, k)`, `lever(k)`, `switch(on)`, `fire(k)`, `lid(k, n)`, `benches(open: { number })`, `blankets(n)`, `rack(hang: { number }, damp: { number }, level: { five, fan, up }, aside: boolean)` (over the left benches at z -11 to -8, lower edge of the cloth at y 6.2, never over the aisle; heater below it, steam, drops, swing), `fuel(k)` (B: needle and red lamp, readable from the aisle), `gone(what, n?, on)` (B: the clean patch where something was), `part(id, on)`, `step(dt)`. Five real lights as now, one for each row, as bright as its two lamps.
- `Bus/Mirror`: `show(models)`, `eye(at: Vector3, seconds)`: a green glow on the seat and wall around it, bigger than a head; `paw(at, stripe)`; `pick(screen: Vector2) -> Vector3?`: which seat somebody tapped in the glass. Everybody has the same mirror; only the driver is ever told where an eye is.
- **Stand-in:** a yellow block with a coloured stripe; no paws; the plain bus.
- **Proof:** `scripts/demo.sh Crew`: five animals side by side, walking, carrying each item, sawing, on the rope; two passing in the aisle seen by a third; the mirror at 844 x 390 with an eye in each of ten rows and sides, told apart by somebody who has not seen it.

### 4 PLACES
- `Places.new(kit, stop, plan) -> place`: `model`, `arrived()`, `greet(kids: { kid })` (door opens, family waves), `twins(on)`, `leaving()`, `step(dt)`, `destroy()`. Built for `stop.level`: front door, window or roof hatch, with ledge. `Places.load(list: { Stop })`.
- `Places.workshop(kit) -> shop`: `model`, `gate(k)`, `parts(list)`, `sheet(id)`, `outline(id?)`, `carry(id, by)`, `bolt(id, k)`, `crane(id?)`, `roads(easy, pay)`, `lou`: his figure, `office`: Marge's lit glass office up five steps with a place for her figure at the window (`people.md`). The hall of today's depot is the start. Gates and arch at least 28 wide and 26 high.
- **Petrol station (B):** a lit roof over `PETROL`, one pump, a little toilet house with a door that opens, a bench. The same place dry, on a jetty, and in a bubble of air. Its sign is by SIGNS.
- House number and colour from Town on door and mailbox, 1.7 and 1 stud high, to be read from the door of the bus.
- Not yours: cards, price tags (SIGNS), the kids who wait (glue puts them on the card spots).
- **Stand-in:** a flat piece of ground, a wall with a door in the home's colour.
- **Proof:** `scripts/demo.sh Places`: every place as it is seen from the wheel, from the door, and from the ground looking back at the bus; one house at all four levels.

### 5 WORLDS (the first point) and TROUBLE AND STORM (all others)
- WORLDS: `Road` keeps its functions. New: `road:at(dist, x, y?) -> CFrame`, where that place of the leg is now; `road:carry(model, dist) -> { remove }`, a model that comes along with the road and is in front of the door at `dist`; `road:setSink(y, seconds)`; `road:setLight(k)` 0 golden evening to 1 green-grey. New landscape `HILL`: the small town, golden light, a road 26 wide between the kerbs. It looks for `River`, `Lake`, `Deep` by name. New landscape `LOW` in `Road/Low`. TROUBLE calls `setLight`, `at` and `carry`, and draws nothing of the landscape itself; the wall of cloud, wind and lightning are its own.
- `Trouble.new(kit, trouble) -> t`: `model` for the box, `work(done, by)`, `done()`, `step`, `destroy`. The tree: each pull goes to one side, and two who pull in turn look and sound better, but holding is enough.
- `Dangers.new(kit, danger) -> d`: `sign()`, `here(at)`, `right(by)`, `wrong()`, `gone()`, `step`, `destroy`.
- `Storm.new(kit) -> s`: `lead(seconds)` (sky, wall behind the bus, wind), `wave(k)`, `caught(k)`, `bridge(dist)`, `strike(at)`, `step`. The mirror's back windows are black when the lead is under 15.
- Bumps and puddles are painted on the road at `leg.bumps` and seen 60 studs before.
- **Stand-in:** grey road; a brown log; a dark plane behind the bus.
- **Proof:** `scripts/demo.sh Trouble`, `Dangers`, `Storm`: each trouble alone and with two hands; each danger from sign to gone, right and wrong; the whole wave as a sheet of 12 pictures with the wall seen from the door.

### 6 WATER
- **First of all the shell in the new width**, then `Bus.PLAN = 2`. `bus` keeps its functions; `bus.inside` and `bus.mirror` are CREW's. New: `bus:window(n, k)` pane open, `bus:part(id, k)` (0 to 1 while it is bolted on), `bus:mode(water, k)`: wheels fold, floats swell, funnel; `bus:hatch(k)`.
- `Water.new(kit, bus, road) -> w`: `set(water, seconds)`, `flood(k)` puddles and lines on the walls, `leak(n, on)`, `waves(k)`, `step`. Surface, foam, light on the ceiling, bubbles, dull sound under water. Water never comes inside except as spray.
- `Road/River`, `Lake`, `Deep`: landscapes as in `Road/Types.luau`.
- Stairs, upper floor with glass roof, eight places, bell.
- **Stand-in:** a flat blue plane that moves up.
- **Proof:** `scripts/demo.sh Water`: the change from outside and inside as a sheet of 12 pictures, there and back; the dive past the roofs; the bus from outside in both sizes.

### 7 SIGNS
- `Words.get(id, words?) -> string`: made from `copy.md` by `scripts/words.py`, never typed by hand. Run it again whenever copy.md changes; `check.sh` fails when they differ.
- `Signs.new(kit) -> s`: `card(card) -> Model` (1.6 x 1, photo of the kid, name, number on the colour of its house; `alive` waves), `read(card?)` large while you look at it, `route(plan, state)` on the strip: houses with colour and number, one dot for each kid that is filled when it is home, the cloud; `want(figure, want?)` at 5.5 studs above the floor; `bubble(line, by, words)`; `radio(line)`; `paw(at, stripe)`, `doubt(figure, on)`; `price(item, at)`; `log(pages)`; `caught(left, need, done)`; `ticket(data, done)`; `over(data, done)`; `title(done)`, `stages(reached, done)`; `step(dt)`.
- **New, from `polish.md`:**
  - `guide(state, you)`: works out by itself, from the state alone, what this player should do next (`Ui/Guide.pick(state, you) -> (id, at: Vector3)?`, a pure function with a test), shows it on one enamel plate top right (`job_<what>` in copy.md, at most five words), gives the thing a warm breathing rim, and an arrow at the edge of the picture while it is out of view. Each kind of job only the first two times ever; `you.log` says what somebody has done. Never two at once, never during a chase or a danger.
  - `note(at: CFrame, id)`: masking tape with handwriting, `note_<what>`, in the bus and the workshop.
  - `about(thing, at)`: name, state and use of a thing you look at, `about_<what>`.
  - `why(by, id)`: the small cloth label beside your sleeve when courage changes, `why_<what>`; called on `scare` and `brave`.
  - `urgent(list)`: at most three, top right under the plate, `urg_<what>`, each with a ring that runs out. The same for everybody.
  - `ticket(data, done)` draws the **shift report**: the wooden clipboard of `pictures/new/shift-report.png`, made better, not different. It swings in beside you while you walk, the photographs land 0.7 s apart and are stamped, then the numbers, the one word as a stamp, the handwritten line, the drawing. More than eight kids: smaller photographs in two rows. Say "Shift report", never "ticket", to players. `trip(n)`: the roll winds, for 3 s also large at the top. Nothing of this takes the controls away.
  - `drawing(animal, stripe, what) -> Model`: the kids' crayon drawing of a crew animal doing one of the eleven things in `ticket.star.what`, on squared paper, wobbly, with a sun; it slides out from under the clipboard, and the same model hangs in the bus. `thanks(what)`: the small one for the others. Words `thx_<what>`.
  - An id that is not in copy.md yet: show the id in the demo, list it in your report.
- The badge for what you can do now exists (`Ui/Badge`); `kit.use` leads to it.
- There are **no umbrellas**: what you can lose is seen as buttons on the coats (CREW) and on the route strip.
- **Stand-in:** white paper with the letters of the id.
- **Proof:** `scripts/demo.sh Ui`: every piece at 1600 x 900 and 844 x 390; a card and a wish read from 8 and 20 studs; ticket with 0, 1 and 4 photographs.

## Where transitions and sound come in later
Say when something big happens with `kit.moment(name, data)`. It gives back for how many seconds the camera is busy: wait that long before the next thing starts, but never wait for input. Now it gives 0. Names: `title` `enter` `coat` `wheel` `leave` `arrive` `out` `in` `rope` `plop` `boat` `dive` `rise` `wave` `bridge` `caught` `free` `rescue` `home` `curl` `getup` `petrol` `workshop` `bolt` `ticket` `over` `again` `stage`.
Sounds: `kit.sound("<part>_<what>", at?)` at the moment it should be heard, also when nobody has recorded it. List your names with one line each in your `docs/decisions-<part>.md`. Do not search for recordings.

## Limits
The owner wants 240 frames a second and never less beauty for it. Lines marked * are guesses until RULES has measured a whole trip.

| What | At most |
|---|---|
| Script time of one part, average of a trip * | 0.5 ms a frame; Folk 0.8, Road 1.5 |
| Parts moved by the road * | 900 |
| Draw calls of the picture, without shadows * | 700, of which bus 150, one place 120, storm 60, water 40, signs 60 |
| Triangles in the picture * | 1.2 million; a kid 10,000, a crew animal 14,000, a house 25,000, the bus 180,000 |
| Figures at once | 12 kids + 4 crew + 6 others. The mirror draws the kids a second time |
| Lights with shadows | 3 in all: two in the bus, one outside. No light in a figure except the glow of a lantern |
| What a thing is made of | `of = "wood"` in `Mesh.build`, `Surface.put(part, "wood")` for the rest: names in `Shared/Sim/Surfaces`. Never a patterned `Enum.Material` in a file of your own; `Neon` and `Glass` are free. A lamp that goes on is `"glow"` |
| Open EditableMeshes | 6 in the whole game, in one queue: always `src/client/Kit/Mesh`, never a copy. `build` may return nil: show the stand-in |
| New pictures (EditableImage) | 256 x 256 as a rule, 12 for each part *, closed after use |
| Ready to play | bus, workshop, first shelter, hare, snow fox and duckling. The rest is made on the first roads |

Same kind, same mesh: clone templates, colour with the vertex colours or `Color`. Things that never move are one mesh, not twenty parts.

## Showing one part alone
Write `<Folder>/Demo.luau` with `play(kit)`; example: `Plain/Demo.luau`. Then:
```
bash scripts/demo.sh Folk 90            # 1600 x 900
bash scripts/demo.sh Folk 90 <device>   # phone
```
It builds the game with `workspace.Demo = "Folk"`, starts only your demo with a stand-in bus and the sample trip, and leaves `kit.shot("name")` pictures in `lab/out/demo-Folk/the-bus-game`. Extra tools of the demo kit: `kit.look(from, to)`, `kit.set(function(state) end)`, `kit.asked`, `kit.bus`.
Other Studios run on the same PC: at most two of yours at a time, in the background, and never close one that is not yours.

## Joining
RULES first, then KIDS, SIGNS, PLACES, CREW and WATER together (one bus), TROUBLE. After each: `check.sh`, one trip in the lab, pictures. Then transitions, then sound.
Every part hands over: a commit on its branch `wip/tbg-<part>` (scope `the-bus-game`), green `check.sh`, its demo pictures, `docs/decisions-<part>.md`, and what is not proven.
