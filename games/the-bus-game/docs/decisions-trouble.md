# Decisions: trouble, dangers and storm

**The trips on which things begin are out of date here:** the table that counts is in [`decisions-together.md`](decisions-together.md).

Real trips by the test player in the night of 2026-12-24, all trip 1, alone, in the hidden test Studio at about 7 to 15 frames a second. Five trips: dark lamps, a boiling kettle, twice a flat tyre, a jammed door. **The last one went to its end: door freed, pond crossed on planks, storm wave with the evening in front, back in the workshop, exit code 0, no script error.** To get there the test button put courage back several times, and two lines of the play script had to be corrected on this computer (see the end). The four before did not get to the end: once the time ran out, once the driver ran out of courage (my own test button had taken it), twice I stopped the trip myself. In them tyre, kettle and lamps were repaired without a script error. The Hitchhiker was met in an earlier trip the same night. The Tapper, the fire, all kind answers, the birch and breaking out of the storm have run in the demo scenes only. "Measured by us" means: seen in a picture or a log line of those runs. No person has played it yet, no sound of this part exists yet, and the frame rate on a normal computer or a phone was not measured.

## How it works

| What | Why | How sure | Against it |
|---|---|---|---|
| My things ask the road for their own place (`road:at`) every frame, the models handed to Ride are empty | Ride rolls what it gets by its own rule. When this was built that rule was off by one bus door with the real road; Ride has put it right since (read in the code) | measured by us | two parts know how a place rolls |
| Trouble is built around the standing bus: the tree or the mud starts at the spot where the hands work (0, -37) | Whoever gets out finds the handle in the thing itself | measured by us in two real trips | |
| Two trestles with lanterns that take turns, in front of every trouble | From the wheel mud was not to be seen at all | seen in a trip | |
| Everything is carved when it is needed: tree and mud 420 studs ahead, a repair while the bus still limps, a danger with its sign. In the one queue of `Kit/Mesh` | Only one of two looks is ever made, and nothing for troubles that do not come | in the demo a tree was there within 2 s at 15 frames a second | on a slow phone it may stand there late; not measured |

## Trouble

Every trouble has at least two looks. Which one it is comes from the seed of the plan. For the bus itself it comes from the trip and the leg, because Ride always says seed 1 there. Everybody on a bus sees the same one.

- **Tree.** Somebody lives in it. The saw sinks in with the work, the halves roll apart. How far they roll is counted from their own branches, so the whole bus fits between them also with the wheel turned all the way: in a real trip a branch had come in through the side of the bus.
  - An oak: a lit round window, a smoking chimney, and an owl in a nightcap that moves over each time the saw has come a quarter further.
  - A white birch with golden leaves. It fell the other way, so everything is mirrored. Washing hangs on a line along the trunk, and a squirrel in a nightshirt has saved its walnut lamp.
- **Mud.** Twelve planks, one for each twelfth of the work, so progress is a road and not a bar. Whoever lives there always sits on the newest one.
  - The brook: brown, a boot with a daisy in it, a wheel, and a frog in a rain hat.
  - The duck pond, which has got out of bed: reeds, water lilies, an umbrella that floats on its back, a lifebelt, painted boards off old boats, and a heron in one red rubber boot.

## The bus itself breaks

Four repairs. Each has a beginning, something new about every two seconds, and an end. Why so many small steps: a repair takes 10 to 20 s, and a bar that fills is not a repair. They run by themselves, so Ride needs no change: it calls neither `step` nor `done` for them.

- **Flat tire (`Tyre.luau`).** A rack jack with a lever, the hub cap becomes the dish for the nuts, five nuts come off in the order a mechanic takes. The old wheel lets go of its last air, flies off like a balloon over everybody's heads and falls over a post at the kerb like a ring at the fair. The new wheel hops on, five nuts, the bus comes down, the cap goes on. What it trod on changes: a nail, a fork with a carrot, a pencil.
- **It boils (`Boil.luau`).** The hood opens by itself, a red kettle (or a blue coffee pot) slides out, glowing and whistling. A little fire pump with a beam for two, water runs through the hose in lumps, the dial goes down, the glow goes out, the last steam is a ring, the hood shuts. In the barrel swims a duck or a paper boat.
- **The lamps are dark (`Lamps.luau`).** The bus has its eyelids half shut. In the lamp hangs a branch with a nest, or a kite with its tail. Glass open, black bulb out, new bulb in, two flickers, light.
- **The door is stuck (`Jam.luau`).** Half open, with something in it that is much too big: a school bag, or a swimming ring with a duck's head. One pulls inside, one pushes outside. Every pull moves it a bit, then it pops out over everybody's head into the bus and the door swishes.
- **Where one stands.** Invisible walls in front of kettle, lamps and flat wheel keep everybody at arm's length. In a real trip the test player had stood with its head inside the kettle and seen nothing but black.
- **From outside (`Hurt.luau`).** The bus shows it before anybody gets out: the floor hops once every turn of the flat wheel, steam comes past the windscreen, the headlamps are off under half shut lids, the door hangs half open. `Bus.broken` has to call it: see the patch in the last section.

How sure: every step seen in pictures of the demo scenes on 2026-12-24, with the patch in the build.

## Dangers

| | Sign | Wrong | Right | Room for kindness |
|---|---|---|---|---|
| Hitchhiker | hums, stands far ahead with an umbrella upside down and a sign that names a kid of this bus | one long step onto the roof; until the next stop a face comes down at another window, head first, and knocks; gets off with thanks | lifts the hat, and stands at the other kerb behind the next bend, waving | cocoa |
| Tapper | a hat at the lower edge of the window, then the whole gentleman, knocks with one long finger | leans in over the sill, looks left and right, and sneezes a bus full of snow | lifts his hat, falls behind and bows to every window he passes | a dry blanket |
| Fire | milk boils over | half a second of nothing, then burnt marshmallows through the whole bus | far too much foam, it sets like a cake | the mug |

What a kind answer looks like, seen in pictures of the demo:

- **Tapper, blanket.** A child's blanket, twice as large. He puts it round his shoulders, steps back, lifts his hat and bows, then he falls behind. The next time he comes in it, taps a song in quick time and sways, and notes come off the pane.
- **Hitchhiker, cocoa.** The sign is blank now, the mug sits in the hand that asked for a lift, and it steams. It does not come again behind the bend. The next time it stands in a warm steady light, mug in hand, and the sign says what lies ahead (`warn`).
- **Fire, a mug.** A mug, black with soot, stands in front of the burning machine from the first flame on. Nobody says a word about it. Whoever takes it leaves a puff of steam. The fire goes on.

Hitchhiker and Tapper take the figures of `Folk`. When one is tipped over or hangs from the roof, the figure draws itself through its own `apply`, already carried. Moving its parts afterwards lost its eyes for up to half a second after a sneeze (seen in a picture). The machine's own flames burn inside the copper where nobody sees them (measured by us in a close picture), so Fire has flames of its own.

## Storm

| What | Why | How sure | Against it |
|---|---|---|---|
| Six pieces of cloud wall, 90 studs behind plus 7 for each second of lead | You look back and know how you stand, without a number | measured by us in pictures at 75, 25 and 5 s | |
| Two walls: towers of round heaps from far away, one dark skin with heaps on heaps from near. They change places between 21 and 13 s of lead, and back again only slowly | Three tries. Balls with a rough surface looked like boulders. The skin looked like a cliff from far away, and like the inside of a storm from near. Round heaps with smooth light looked like toys from near, and like evening clouds from far away | measured by us in pictures, one after the other | 13,000 triangles a piece, six pieces shown at a time |
| Toward its two ends the storm front gets lower and stays behind | At the side windows one saw where the rain was cut off | seen in a trip, the repair not looked at from the side | |
| A strip of evening on the horizon in front: gold, coral and plum, torn into bands. The lower lip of the cloud lid is warm | In a real trip the picture from the wheel was grey and green all over at the worst moment: only dark, not beautiful | seen from the wheel in a real trip, before and after | one more transparent picture over a third of the screen |
| The code of the storm takes 0.13 to 0.39 ms a frame, worst 4.4 | The budget is 0.5 | measured by us in the demo at 15 frames a second, code only, not the drawing | the slow frames while things are carved are longer |
| In the wave the front stays open | The strip of evening ahead is where everybody wants to go, and it shows the bridge | design | less dark than a closed sky |
| Caught: the same six pieces close to a ring that turns, with a slow blue glow in the cloud | No new things in memory at the worst moment. Without the glow the side windows were just black | caught and lost in a real trip; the glow and breaking out seen in the demo only | |
| Once in every catch a face looks out of the cloud for three quarters of a second, to the left of the mirror | One player sees it, the others do not believe it | design; its picture seen in the demo on a phone screen | nobody may notice |
| Kids at the kerb stand on an island of lamp light | You must see them early enough to steer | seen in a trip | |
| The bridge: no rain, no wind, drops from the beams, behind it evening | Silence is the reward | measured by us in pictures | |
| Lightning when a lamp in the bus goes out, otherwise every 5 to 9 s, never two at once | A flash means something | guess | flashes: at most 2 in a row, 0.13 s apart |

All of the storm was also looked at on a screen of 844 by 390. Nothing of this part is drawn flat on the screen, so nothing had to change there.

## Names of sounds this part asks for

70 names, read out of the code with a script on 2026-12-24. All of them go through `kit.sound(name, place, volume)`.

- trouble: `trouble_bubble`, `trouble_plank_down`, `trouble_plank_up`, `trouble_saw_a`, `trouble_saw_b`, `trouble_tree_roll`
- tyre: `tyre_away`, `tyre_cap_land`, `tyre_cap_off`, `tyre_cap_up`, `tyre_done`, `tyre_flop`, `tyre_hop`, `tyre_jack`, `tyre_nail`, `tyre_nut_in`, `tyre_nut_off`, `tyre_nut_on`, `tyre_nut_up`, `tyre_on`, `tyre_pump`, `tyre_ring`
- boil: `boil_done`, `boil_hiss`, `boil_open`, `boil_pump`, `boil_ring`, `boil_shut`
- lamps: `lamps_back`, `lamps_branch`, `lamps_done`, `lamps_fail`, `lamps_flicker`, `lamps_kite`, `lamps_new`, `lamps_open`, `lamps_out`, `lamps_shut`
- door: `door_creak`, `door_land`, `door_pop`, `door_squeak`, `door_swish`
- danger: `danger_fire_breath`, `danger_fire_foam`, `danger_fire_hiss`, `danger_fire_mug`, `danger_fire_on`, `danger_fire_pop`, `danger_hitch_again`, `danger_hitch_cocoa`, `danger_hitch_friend`, `danger_hitch_hum`, `danger_hitch_roof`, `danger_hitch_seen`, `danger_hitch_step`, `danger_knock`, `danger_marshmallow`, `danger_tapper_in`, `danger_tapper_oh`, `danger_tapper_sneeze`, `danger_tapper_song`, `danger_tapper_warm`
- storm: `storm_bridge`, `storm_caught_kid`, `storm_closes`, `storm_drip`, `storm_flash`, `storm_tears`, `storm_thunder`

## Found in other parts

| Where | What | How sure |
|---|---|---|
| `Bus/init.luau` | Has no `Bus.broken`, so from outside the bus never looks broken. Patch, before `function Bus.setLantern`: `function Bus.broken(self: Bus, id: string, on: boolean) (require :: any)(script.Parent.Trouble.Hurt).set(self, id, on) end` | in the build of every demo and trip since 02:00 on 2026-12-24, no error |
| `Ride.luau` | Never calls `road:plan(plan)`, so the road does not know where a trouble lies. In a real trip the mud lay on a hump and the cobbles stood through it. Trouble now asks for level ground there by itself (`road:halt`), and in the next trip it lay on the stones. The clean way is one line in Ride before its first `setLeg`: `call(D.road, "plan", plan)` | the fault seen in a real trip, the line not tried |
| `scripts/play/the-bus-game.luau` | The test player looks for the sign `mud_push`, the game shows `plank`. It never laid a plank, and the storm caught the bus. `or "mud_push"` has to be `or "plank"` | with it the test player laid all planks in the next trip |
| `scripts/play/the-bus-game.luau`, door | Ride hangs the two signs of the jammed door at the door itself. The test player looks 2.4 studs behind its own back, sees no sign and stands there until the storm comes. The spot has to be `BusPlan.FIX.door[1] + Vector3.new(-2.6, 4, 0)` | seen in a real trip: one minute without a hand moving. With this spot the next trip went to its end |
| Mirror | The back windows are black when the storm is closer than 15 s | seen in a trip |
| Courage in the wave | In three of the four trips that got to the wave, the driver, alone, ran out of courage in it, twice in the very first trip. In the last one storm took 14 four times, mischief 18 four times, sad kids 20 and 8 | measured by us, but a test player is no person |
| Windows | In the last trip kids opened four windows and none was ever shut again, though the test player stood at "Shut window" for a long time. Either the player or the action is at fault | measured by us in the log, cause not looked for |
| Sounds | Somebody else makes them. Until then all of this is silent | read in the code |

## 2026-12-25: five ideas that make it harder in a fun way

The owner: "I say we do all of it." The aim: losing feels like "our fault, again!", never like bad luck, and never like more buttons. Built on Linux without Studio. **Nobody has seen any of it on a screen**; the rules are measured with simulated crews. The sound of a scare is the whimper that existed, the bottle clinks like the can. Every number not marked otherwise is a **Guess**.

| What | Why | How sure | Against it |
|---|---|---|---|
| **A fake climbs with every mischief** (`Sim/Bold`): lamp, the kid beside it, wheel or door. From trip 3, a step every 12 s, sign 5 s before, 4.5 s at least on its feet | the owner's idea. It is the old mischief with an order in it, no second system | order and signs by the owner; times are a Guess | the old pranks come less often from trip 3 on (a quarter), so fewer windows fly open |
| Its walk to the front is its sign, for everybody to see | nothing on the screen has to tell who it is | read in the code | from the wheel you hardly see row 5 |
| At the wheel it does not drive, it honks and the bus stands | `LESSONS`: nothing important happens by itself. First idea, dropped: it drives in wavy lines | a lesson from a playtest | less wild than it could be |
| In the door it holds the stop up; its time does not run out, the storm goes on | the price is the storm, and that is your fault | spec | alone you have to get up from the wheel |
| The storm wave: with a fake in the door nobody is pulled in | the door is shut | read in the code | hard. It never walks up during a wave, but it may stand there already |
| What it dared stays dared when it gets away | else catching it badly would be a reward | measured: before that nobody ever saw the second step | |
| **Signs by stage** (`Sim/Tells`): feeler, then paper flap and tail, then none | the owner's idea. Shapes, not colours | the owner; the models are a Guess | trips 1 to 5 get a little easier to read |
| Not a green paw, as first written | no way to put a model on a paw without seeing it | | |
| Fish are honest until trip 13 (`Tune.FAKES_FROM`) | they appear on 11 (`feat/bus-fish-kids`); two trips to learn what a bowl does | the owner | on that branch `Plan` still puts some of the masks on fish afterwards: has to ask `Tells.mayBeFake`, too |
| **Cold or sick** (`Sim/Ail`) from trip 6 | the first trip without a new danger in the table of `wear.md` | the owner's idea, the trip is a Guess | |
| A small medicine box, not cocoa or candy | cocoa warms, so it would be odd that it does not help a cold kid | reasoned | one thing more to carry |
| It hangs behind row 4 on the right (`BusPlan.MEDICINE`), blankets are in front | a guess costs a walk through the bus. That is why you look first | reasoned | with seats in rows it needs another place |
| Told by nose drop and breath, or cheeks, cough and paws on the belly | never by colour alone | the owner | not seen on a screen |
| The same patch over both, no plate that says "blanket", half of the words fit both | otherwise the interface gives the answer away | spec | |
| Wrong: 5 s in which nothing helps, mood -0.12, then at least 14 s left | one guess never loses a kid | spec | |
| **Two pairs** (`Sim/Clash`) from trip 7: Tapper and a hot kid, fire and a thirsty kid | `dangers.md`: the best moments are two rules that contradict. By then both dangers were met alone | the owner's idea | a third pair (Lantern Fish and a kid afraid of the dark) was dropped: 3 s of dark are too short for it |
| Behind a shut curtain a window cools nobody, on every trip | it is what makes the pair a pair, and everybody understands it | spec | |
| The kid's wish comes instead of the next one, and both right wins 5 s on the storm | first version: on top of everything. Careful crews then finished 34 % of trips 6 to 10 instead of 44 % (240 runs) | measured | |
| After foam no cocoa for 10 s | so that the mug held under the flames (`Sim/Kind`) is worth finding out | the simulated player alone who knows it solved 60 of 61 pairs, half knowing it 56 of 85 | who does not know it sometimes loses the kid's mood |
| **The frozen kid's clock:** the ring was asked for by Ride, but only the stand-in signs had it. Now the real ones do, 2.3 studs wide and never below 38 px, with a snowflake | no rule changed | read in the code, spec over all signs Ride asks for | the list at the edge showed the time already |

**Bots.** They look at a shivering kid 0.6 s longer and are right as often as they know a rule (92 %, careless 50 %). They notice a feeler half the time and a flap or a tail a quarter of the time, less from the wheel. Whoever has seen one is sure. The mug under the fire is known to half of those who know the rules.

**What the bots do not show:** they find most fakes before the second step (`scripts/bolder`). Only a crew that never looks for fakes meets the walk to the front regularly: alone about once in three trips of the first stage and 1.7 times a trip from trip 11 on.

**One spec stands on the edge:** `sky.spec`, "careful crews of 2 to 4". With eight sets of seeds, its own included, the version before all this fails it in six, by trips a little over 560 s or 14.x floating kids. It was not changed. Of equally good numbers here one was taken with which its own seeds pass (5 s instead of 6 s after a wrong guess).
