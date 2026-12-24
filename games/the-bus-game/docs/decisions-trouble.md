# Decisions: trouble, dangers and storm

"Measured by us" means: seen in a picture or a log line of the hidden test Studio on 2026-12-24, at about 7 to 15 frames a second. Nobody has played it yet, no sound of this part exists yet, and the frame rate was not measured.

## How it works

| What | Why | How sure | Against it |
|---|---|---|---|
| My things ask the road for their own place (`road:at`) every frame, the models handed to Ride are empty | Ride rolls what it gets by its own rule, and that rule is off by one bus door with the real road (see the end) | see the last section | two parts know how a place rolls |
| Trouble is built around the standing bus: the tree or the mud starts at the spot where the hands work (0, -37) | Whoever gets out finds the handle in the thing itself | measured by us for mud in a real trip, for the tree only in the demo | |
| Two trestles with taking-turns lanterns in front of every trouble | From the wheel mud was not to be seen at all | seen in the demo | |
| Everything is carved while the bus is in the workshop or on its first leg, in the one queue of `Kit/Mesh` | No stall when the danger comes | guess, stalls were not counted | a player who drives off at once may see a trouble grow |

## Trouble

- **Tree.** Somebody lives in it: a lit round window, a smoking chimney, and an owl in a nightcap that moves over each time the saw has come a quarter further. The saw sinks in with the work, the halves roll apart.
- **Mud.** Twelve planks, one for each twelfth of the work, so progress is a road and not a bar. A frog always sits on the newest one. The mud has kept a boot with a daisy in it and a wheel.

## Dangers

| | Sign | Wrong | Right | Room for kindness |
|---|---|---|---|---|
| Hitchhiker | hums, stands far ahead with an umbrella upside down and a sign that names a kid of this bus | one long step onto the roof; until the next stop a face comes down at another window, head first, and knocks; gets off with thanks | lifts the hat, and stands at the other kerb behind the next bend, waving | `kind(by)`: cocoa. Nobody calls it yet |
| Tapper | a hat at the lower edge of the window, then the whole gentleman, knocks with one long finger | leans in over the sill, looks left and right, and sneezes a bus full of snow | lifts his hat, falls behind and bows to every window he passes | `kind(by)`: blanket. Nobody calls it yet |
| Fire | milk boils over | half a second of nothing, then burnt marshmallows through the whole bus | far too much foam, it sets like a cake | `kind(by)`: a mug. Nobody calls it yet |

Hitchhiker and Tapper take the figures of `Folk`. The machine's own flames burn inside the copper where nobody sees them (measured by us in a close picture), so Fire has flames of its own.

## Storm

| What | Why | How sure | Against it |
|---|---|---|---|
| Six pieces of cloud wall, 90 studs behind plus 7 for each second of lead | You look back and know how you stand, without a number | measured by us in pictures at 75, 25 and 5 s | |
| The wall is one skin with heaps on heaps | The first one was made of balls and looked like boulders | measured by us, before and after | 13,700 triangles a piece, 82,000 in all, in six draw calls |
| In the wave the front stays open | The strip of evening ahead is where everybody wants to go, and it shows the bridge | design | less dark than a closed sky |
| Caught: the same six pieces close to a ring that turns | No new things in memory at the worst moment | seen in the demo, not in a trip | |
| Once in every catch a face looks out of the cloud for three quarters of a second | One player sees it, the others do not believe it | design | nobody may notice |
| Kids at the kerb stand on an island of lamp light | You must see them early enough to steer | seen in the demo | |
| The bridge: no rain, no wind, drops from the beams, behind it evening | Silence is the reward | measured by us in pictures | |
| Lightning when a lamp in the bus goes out, otherwise every 5 to 9 s, never two at once | A flash means something | guess | flashes: at most 2 in a row, 0.13 s apart |

## Names of sounds this part asks for

`trouble_saw_a`, `trouble_saw_b`, `trouble_tree_roll`, `trouble_plank_up`, `trouble_plank_down`, `trouble_bubble`, `danger_hitch_hum`, `danger_hitch_seen`, `danger_hitch_step`, `danger_hitch_roof`, `danger_hitch_again`, `danger_knock`, `danger_tapper_oh`, `danger_tapper_in`, `danger_tapper_sneeze`, `danger_fire_hiss`, `danger_fire_on`, `danger_fire_foam`, `danger_fire_breath`, `danger_fire_pop`, `danger_marshmallow`, `storm_closes`, `storm_tears`, `storm_bridge`, `storm_flash`, `storm_thunder`, `storm_drip`, `storm_caught_kid`, `lamps_fail`, `lamps_back`
