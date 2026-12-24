# Decisions: trouble, dangers and storm

Real trips by the test player on 2026-12-24. Once trip 1 (tree, storm wave with bridge, back to the workshop) went to its end, with exit code 0. After that the code changed again, and trip 1 was played twice more: both times the driver ran out of courage near the end of the wave. The same happened in trip 2 (mud, Hitchhiker, wave). In trip 4 (mud) the storm caught the bus. No script error in any of them. The Tapper, the fire and breaking out of the storm have only run in the demo scenes. "Measured by us" means: seen in a picture or a log line of the hidden test Studio on that day, at about 7 to 15 frames a second. No person has played it yet, no sound of this part exists yet, and the frame rate on a normal computer was not measured.

## How it works

| What | Why | How sure | Against it |
|---|---|---|---|
| My things ask the road for their own place (`road:at`) every frame, the models handed to Ride are empty | Ride rolls what it gets by its own rule, and that rule is off by one bus door with the real road (see the end) | measured by us, see the last section | two parts know how a place rolls |
| Trouble is built around the standing bus: the tree or the mud starts at the spot where the hands work (0, -37) | Whoever gets out finds the handle in the thing itself | measured by us in two real trips | |
| Two trestles with lanterns that take turns, in front of every trouble | From the wheel mud was not to be seen at all | seen in a trip | |
| Everything is carved while the bus is in the workshop or on its first leg, in the one queue of `Kit/Mesh` | No stall when the danger comes | guess, stalls were not counted | a player who drives off at once may see a trouble grow |

## Trouble

- **Tree.** Somebody lives in it: a lit round window, a smoking chimney, and an owl in a nightcap that moves over each time the saw has come a quarter further. The saw sinks in with the work, the halves roll apart. How far they roll is counted from their own branches, so the whole bus fits between them also with the wheel turned all the way: in a real trip a branch had come in through the side of the bus.
- **Mud.** Twelve planks, one for each twelfth of the work, so progress is a road and not a bar. A frog always sits on the newest one. The mud has kept a boot with a daisy in it and a wheel.

## The bus itself breaks

**The flat tire (`tyre`) is drawn and committed: `src/client/Trouble/Tyre.luau`.** It runs by itself, so Ride needs no change.

- **Flat tire.** A rack jack with a lever, the hub cap becomes the dish for the nuts, five nuts come off in the order a mechanic takes. Then the old wheel lets go of its last air and flies off like a balloon, over everybody's heads, and falls over a post at the kerb like a ring at the fair. The new wheel hops on, five nuts, the bus comes down, the cap goes on with a clonk. What it trod on changes: a nail, a fork with a carrot, a pencil. Why: the job takes 10 to 20 s, so every two seconds something else has to happen. How sure: seen in pictures of the demo.

## Dangers

| | Sign | Wrong | Right | Room for kindness |
|---|---|---|---|---|
| Hitchhiker | hums, stands far ahead with an umbrella upside down and a sign that names a kid of this bus | one long step onto the roof; until the next stop a face comes down at another window, head first, and knocks; gets off with thanks | lifts the hat, and stands at the other kerb behind the next bend, waving | `kind(by)`: cocoa |
| Tapper | a hat at the lower edge of the window, then the whole gentleman, knocks with one long finger | leans in over the sill, looks left and right, and sneezes a bus full of snow | lifts his hat, falls behind and bows to every window he passes | `kind(by)`: blanket |
| Fire | milk boils over | half a second of nothing, then burnt marshmallows through the whole bus | far too much foam, it sets like a cake | `kind(by)`: a mug |

The game calls `kind` since the last merge; the three kinder endings have not been seen in a picture. Hitchhiker and Tapper take the figures of `Folk`. When one is tipped over or hangs from the roof, the figure draws itself through its own `apply`, already carried. Moving its parts afterwards lost its eyes for up to half a second after a sneeze (seen in a picture). The machine's own flames burn inside the copper where nobody sees them (measured by us in a close picture), so Fire has flames of its own.

## Storm

| What | Why | How sure | Against it |
|---|---|---|---|
| Six pieces of cloud wall, 90 studs behind plus 7 for each second of lead | You look back and know how you stand, without a number | measured by us in pictures at 75, 25 and 5 s | |
| Two walls: towers of round heaps from far away, one dark skin with heaps on heaps from near. They change places between 21 and 13 s of lead, and back again only slowly | Three tries. Balls with a rough surface looked like boulders. The skin looked like a cliff from far away, and like the inside of a storm from near. Round heaps with smooth light looked like toys from near, and like evening clouds from far away | measured by us in pictures, one after the other | 13,000 triangles a piece, six pieces shown at a time |
| Toward its two ends the storm front gets lower and stays behind | At the side windows one saw where the rain was cut off | seen in a trip, the repair not looked at from the side | |
| The code of the storm takes 0.13 to 0.39 ms a frame, worst 4.4 | The budget is 0.5 | measured by us in the demo at 15 frames a second, code only, not the drawing | the slow frames while things are carved are longer |
| In the wave the front stays open | The strip of evening ahead is where everybody wants to go, and it shows the bridge | design | less dark than a closed sky |
| Caught: the same six pieces close to a ring that turns, with a slow blue glow in the cloud | No new things in memory at the worst moment. Without the glow the side windows were just black | caught and lost in a real trip; the glow and breaking out seen in the demo only | |
| Once in every catch a face looks out of the cloud for three quarters of a second, to the left of the mirror | One player sees it, the others do not believe it | design; its picture seen in the demo on a phone screen | nobody may notice |
| Kids at the kerb stand on an island of lamp light | You must see them early enough to steer | seen in a trip | |
| The bridge: no rain, no wind, drops from the beams, behind it evening | Silence is the reward | measured by us in pictures | |
| Lightning when a lamp in the bus goes out, otherwise every 5 to 9 s, never two at once | A flash means something | guess | flashes: at most 2 in a row, 0.13 s apart |

All of the storm was also looked at on a screen of 844 by 390. Nothing of this part is drawn flat on the screen, so nothing had to change there.

## Names of sounds this part asks for

`trouble_saw_a`, `trouble_saw_b`, `trouble_tree_roll`, `trouble_plank_up`, `trouble_plank_down`, `trouble_bubble`, `danger_hitch_hum`, `danger_hitch_seen`, `danger_hitch_step`, `danger_hitch_roof`, `danger_hitch_again`, `danger_knock`, `danger_tapper_oh`, `danger_tapper_in`, `danger_tapper_sneeze`, `danger_fire_hiss`, `danger_fire_on`, `danger_fire_foam`, `danger_fire_breath`, `danger_fire_pop`, `danger_marshmallow`, `storm_closes`, `storm_tears`, `storm_bridge`, `storm_flash`, `storm_thunder`, `storm_drip`, `storm_caught_kid`, `lamps_fail`, `lamps_back`

## Found in other parts

| Where | What | How sure |
|---|---|---|
| `Ride.luau`, `away(at)` | With the real road, what Ride rolls stands 1.5 studs too high and 16 studs too far back. The road gives the place already on the ground and beside the bus, Ride takes the ground and the door off once more | measured by us: at arrival `road:at` gives (0, 0, -0.23), a thing rolled by Ride has moved by (0, 1.5, 15.77) |
| `Ride.luau`, `setLight` | The light of the road changes in one frame when the wave comes and when it goes. The storm smooths only its own gloom | read in the code, seen in a trip |
| `Ride.luau` | Never tells the road its bumps (`setBumps`). The storm does it for now | read in the code |
| `Ride.luau`, interests | Mud says "push" (`mud_push`), but the work is laying planks (`plank`) | read in the code |
| Mirror | The back windows are black when the storm is closer than 15 s | seen in a trip |
| Courage in the wave | In three of the four trips that got to the wave, the driver, alone, ran out of courage in it, twice in the very first trip. In the last one storm took 14 four times, mischief 18 four times, sad kids 20 and 8 | measured by us, but a test player is no person |
| Windows | In the last trip kids opened four windows and none was ever shut again, though the test player stood at "Shut window" for a long time. Either the player or the action is at fault | measured by us in the log, cause not looked for |
| Sounds | None of the names above exists yet, so all of this is silent | read in the code |
