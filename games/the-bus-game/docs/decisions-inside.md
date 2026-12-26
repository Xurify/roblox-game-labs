# Decisions: the new inside, the hatch, the lever

## 2026-12-25
Pictures of our own models, drawn outside Studio: [`pictures/inside`](pictures/inside). Nobody has seen any of this in Studio yet.

### Decided by the owner
- Wood panels with one thin gold line, cream curtains, a small flat reading light at every window, soft light along both upper edges that gets warmer when the kids are content, green leather `(46, 112, 92)`.
- The round hatch gets something to do: turn the wheel, open it, throw the rope, pull. Alone slowly, two fast. Too slow costs nothing but a sad kid at the next stop. From trip 4 on, about once in three or four trips.
- The black board goes. A low chest with three toys, room for a fourth, a cloth over it until the water comes.
- The outside of the bus and the driver's corner stay as they are.

### Decided here
| Choice | Why | How strong | Against it |
|---|---|---|---|
| No new real light. The strips and the reading lights are glowing surfaces, and each belongs to the ceiling lamp of its row and side | The engine pays for each light; a dark row has to be dark everywhere, also when the lamp stutters or the red button plays with it | checked by running the code outside Studio: lamps 9 and 10 out, both strips go out with them. 22 lights before and after | they do not light the wall beside them |
| The reading lights sit high on the posts, over the drawings, not beside the window as in the picture | Drawings, stars, plants and scarves hang on those posts already | seen in the picture with all 24 places full | they are small from the front seat |
| The kid that is late is one of the kids of the plan, never one more | The trip has the same kids, seats and pay as without it | tested over 1,120 plans | somebody who counts the line at the school sees one less |
| Only on trips 4 to 10 | "Never on a trip under water or in the air", and from trip 11 on every trip has one of the two | the brief, taken by its word | after trip 10 the rope is never needed again. One number (`HATCH.DEEP`) and the choice of roads would change that |
| A tree or a petrol station may be on that road | Nearly every road has something on it: with neither it came 6 times in 280 trips | counted, `scripts/hatch_plan.luau` | |
| The quiet stretch moves to another road when the two meet | Each trip keeps its quiet stretch | tested | |
| On flooded streets the kid comes in a wash tub | Nobody can run on water | guess that it is funny | |
| Its legs last 22 s, and 2.5 times as long while the bus is slow | Who is alone has to leave the wheel. Then the bus rolls out, and that gives the time | tested; simulated crews need 11 to 17 s | |
| Not in the table of one new thing a trip | The owner put it on trip 4, where the heating is new. It comes as seldom as a danger | the owner's word | now and then a crew meets both on trip 4 |
| "The last row gets cold" and "a fake opens it" mean the last row that is not folded up | Rows D and E are only there when somebody has bought the seats. With row E neither ever happened | measured: 0 times in 480 trips, now 11 times in 240 with careful crews and 8 in 100 with careless ones | |
| The hatch falls shut before a dive and before the bus flies | An open one would be a mistake nobody understands | guess | the only time it moves by itself |
| Under water fish, sharks and Lana swim out through the lock. Who sleeps or is led by the paw goes through the front door, and the pocket of air there stays | Somebody of the crew walks beside those, and the families stand in that pocket. Moving both would have meant new places for all five wet houses | half guess | the swim is the dog paddle of the kids in the sky |
| A copy of a fish takes the lock, too | Else the way out would tell them apart | rule of the game | |
| The lock has room for two and works in about three seconds; when the bus drives off, whoever is left is out at once | The rules do not wait for a picture | guess | with a very quick driver the last one is not seen swimming |
| The lever leans to the toy that is on. The old one went to the end for the boat as well as for the dive | It never showed the right one | read in the code | |
| A fourth toy, the blimp: a small bus under a patched balloon | It came with the merge of `feat/bus-blimp`. One entry in `Toys.LIST` in `Bus/Inside/Toys.luau`; plates, lamps and lean move together | seen in our pictures | four toys are a third smaller than three |
| Whoever takes the lever for the first time pulls the cloth off with the same hold. If nobody does, it slides down when the lever goes by itself | No extra step while the river comes closer | guess | |
| The chest ends 0.45 studs before the place where one stands at the panel | Moving that place changed every simulated walk and tipped three tests that hang on luck | measured | |

### Built, and measured
- Simulated careful crews, 240 trips of numbers 4 to 10, the same seeds without and with the hatch: **237 and 237 finished**, lead at the end 27.5 and 27.3 s, 411 and 412 s a trip. 58 kids missed the bus (1 in 4), all 58 were pulled in. `lune run scripts/hatch careful 2 60 300`.
- Drawn parts 275 to 287, triangles 280,403 to 285,517, lights 22 to 22 (counted outside Studio, before the merge with the newest version). One part more while the cloth lies there, four on trips that dive, 14 for the rope and 19 for rain and paper while they are seen.
- `tests/hatch.spec.luau`; 26 changes to the rules were tried and each made a test fail.
- Two things have no test, only a look: that a glowing strip follows its lamp, and where the toys stand.

### Dropped
A chase on trips from 21 on (every trip there dives); a kid on top of the plan (it needs a seat nobody has); a place of its own for the panel beside the chest.

## Seen in Studio for the first time (2026-12-25)
- The wood was made for the light of our drawings. Under the real warm lamps it was bright orange, so panels, frames and benches are much darker in the code now, and dark brown on the screen as in the drawing the owner liked.
- A closed belt comes out of the cushion beside the hip. Kids sit in front so that their legs hang down, and the belt used to cross the gap from the back in the air. It looked like a sword.
