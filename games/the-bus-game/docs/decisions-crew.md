# Decisions: the crew and the room between the walls

"Measured" means a run in the hidden Studio or a picture we looked at. "Guess" means nobody has played it yet.

| What | Why | How sure | Against it |
|---|---|---|---|
| Five animals with one coat: bear, goose, toad, badger, goat | The yellow coat says "crew", the head says who. Told apart from the front, from behind (patch, tail, ears) and as a ball | measured (pictures) | the bear and the badger are close in the dark |
| The colour of the stripe is on chest, cuffs, collar and boots | From across the bus you see the cuffs first, because the paws are at work | measured (pictures) | six colours; cream is weak on yellow |
| Movement comes from springs and a two-bone arm, not from animation files | Every job can start from every pose, and a walk can be cut short by a mug | measured (no errors in a trip) | |
| Own sleeves are drawn at 0.6 of the distance | The same picture, but they hardly ever go through a door leaf | measured (pictures) | shadows on them are a little too small |
| At the wheel the shoulders stay at the seat | First they hung on the camera: when the driver looked aside an arm crossed the whole picture | measured (pictures before; the picture after is in the report) | |
| Paws go to the wheel only when the eyes are at the seat | The server left the driver standing in the aisle from the second time on (its invisible seat moves along), and the sleeves lay across the cab with nobody in them | measured (three trips; with the patch for `server/Trip.luau` the driver sits, two runs) | without that patch you still drive from the aisle |
| The mirror fills in the moment somebody looks up | It took up to an eighth of a second and showed an empty bus | measured before (picture), not after | |
| Whoever looks back to the kids sees no paws on the wheel | They came into the picture from behind | guess | |
| Friends behind you move 25 times a second | Only the mirror sees them, and it has 24 pictures a second. Five animals cost 0.5 ms a frame in the lab, the room 0.2 ms (before: 1.2 and 0.4) | measured (demo, two runs) | 0.7 ms together, over the 0.5 ms of the contract; a trip has at most three friends |
| The back of the driver's chair fades nearer than 3.7 studs | Standing up and turning round, red cloth filled half of the picture | guess that this was the "red bench" | somebody may see it fade |
| Five buttons on the left sleeve | Courage without a number, always in the picture, also with full paws | guess | small on a phone |
| Below 40 the hem of the hood comes in from the edges; at 0 you look through its hole | Never more than the edges, so you can still play | measured (pictures) | |
| Blankets on the rack are knitted, one colour for each stitch, each with its own pattern (paw, fish, heart, house, star) | Painted corner by corner the pattern was a blur | measured (pictures) | |
| The rack hides only the upper left corner of the mirror | Contract: at most a third, never the middle | measured (pictures at both sizes) | |
| The mirror is a stage of its own, all five rows equally far apart | In a true mirror rows 3 to 5 are one heap | measured: covers 8.8 % at 1896 x 832 and 10.4 % at 749 x 389 | it is not a true mirror; nobody noticed so far |
| In the glass the eye is larger than a head and throws green light on its neighbours | The place must be clear in one second on a phone | measured by us only (pictures at 844 wide) | nobody who does not know the answer has looked yet |
| A lamp is a glass flower with a small bulb in it | One bright colour everywhere became a yellow blot when you stood below it | measured (pictures) | |
| Coats on hooks in the workshop, a toy of each animal below them, your own place empty with a tin of paint | You choose by seeing, not by a menu. The tin changes the stripe of all coats at once | works in the real hall (measured: walked there, took the badger's coat, had badger paws); that people find it is a guess | it hangs in the last corner of the hall, far from the parts wall; it comes up to 40 s after the start in our slow lab |
| One runner in the aisle, laid over the plain one of the shell | Both lay in each other and cut their patterns to pieces | measured (pictures) | the runner of the shell is still under it and costs a few triangles |
| Spilt cocoa is a shiny puddle with small paw prints leading away | It was a flat brown disc | measured in the demo; the game shows it once Ride calls `inside:mess` | |
| Stand-ins of the tester panel are put on the floor | They climbed to whatever they reached for and walked in the air | measured (pictures of the real game before and after) | |
| Mug and mouth meet, both paws round the mug | The owner's model check: "when somebody drinks, mug and mouth meet" | measured (pictures of all five) | |
| No white spot on a nose, no elbow patches, no loose feathers | They looked like stickers and holes | measured (pictures) | |
| When the bus hits something, friends in the aisle sit down on the floor | Funny, costs nobody anything | guess | |

## Sounds this part would like
`coat_on` (rubber rustle), `paint_brush` (one wet stroke), `hood_pop` (the hood is pulled open), `bump_sit` (soft thud), `drip_hiss` (a drop on
the heater). Until they exist `take_blanket` is used for the coat and the others are silent.

## 25 December: my own arms and paws, made anew

**Decided by the user:** "A lot of the hand related positions, gestures, and movements are pretty bad, especially when I am in 1st person and I
am driving. The default stance is horrible." Left before, right now: `pictures/paws/before-after.jpg`.

**Built (the details are my proposal):**
- **Standing:** both forearms come up out of the lower corners and the backs of the paws look at the eye. Before, one saw two flat paws from
  the side. They breathe, swing with the steps and now and then move a little.
- **The paws themselves** are new for all five animals: one round back, three plump toes, a thumb that starts at the wrist. The fur is cloth-like,
  so a lamp makes no wet shine on it.
- **Sleeves** go on until they are out of the picture. No elbow and no end of a sleeve shows any more.
- **Driving:** each paw holds one place on the rim and goes along with it. Where an arm cannot go any further it lets go, swings over and takes
  hold again, one paw at a time. After a curve they go back to ten to two, on a long straight the right one rests lower down. They follow the
  wheel in the picture, not the key: before, paws and wheel drifted apart for a moment.
- **From the seat:** the right paw presses the horn and reaches for what one uses there. Before, it stayed on the wheel.
- **Gestures** let go more softly (0.32 to 0.36 s instead of 0.2 to 0.24 s). Wiping lies flat on the cloth.

To look at it without Studio, 60 moments in about 10 seconds: `scripts/outside/paws.luau`, then `paws.mjs`.

## Weak, and known
- An animal has 20,000 to 28,000 triangles, the contract says 14,000. The heads (3,100 to 9,000) and the jacket (4,700) carry the drawing,
  so thinning them would show. Three friends and their copies in the mirror are about 140,000 of the 1.2 million.
- The first friend appears about 55 s after the start in the lab at 15 frames a second, because all pieces wait in one line. Not measured on a
  normal computer.
- Nobody but us has looked for the alien's eye in the mirror, and two real players have not been in one bus yet.
- `inside:mess`, `c:point` and `Paws.point` wait for three lines in Ride.
- The newest rules ask for things this part does not answer yet: `inside:gone(what, n, taken)`, `inside:fuel(k, on)`, `inside:broken(id, on)`,
  `inside:kettle(on)`, and on your own paws `Paws.box(on)`, `Paws.hat(on)`, `Paws.foam(seconds)`, `Paws.bump()`. Nothing breaks, you just do
  not see them.
- Cabin gives the mirror its people (kids, friends, blankets). A second caller of `bus:setMirror` would throw the friends out again and again.
- Seen once in a real trip: five or more came on board, the driver looked up, and the mirror showed them without the room behind them. Ten
  seconds later the room was there. Probably the engine draws the stage anew when many pieces arrive at once. Not solved.

## 2026-12-25: badges for the sleeve

![The four badges, on the crew and on my own paws; drawn outside Studio](pictures/badges/sleeve.jpg)

| What | Why | How strong | Against it |
|---|---|---|---|
| Four sewn cloth badges: after trip 10 the boat, 25 the blimp, 50 the submarine, 100 the bear. The bus itself is on three of them | the owner asked for badges at these trips, each with its own picture. The boat is what one has just learned on trip 10, the blimp on trip 20; the bear is the last thing one gets to know | **Owner** for the trips and the cloth, we for which picture | whoever begins at trip 21 gets the boat, too: one after the other, in one break |
| Lou, Marge or Arthur Cole holds it out in the hall, like every tool. One line, one press, sewn on | the hand-over exists, takes two seconds and has no window. Who drives off has it all the same | tested | on trip 11 it comes before two tools |
| All that one has are worn: the newest on the lower left sleeve, the older ones on the other three | the newest is where one looks: on one's own left arm | measured by us (pictures) | four badges is the most that fits |
| On my own paws it sits over the edge of the cuff | with the arms down only the cuff is in the picture | measured by us (pictures) | a friend sees it a bit higher |
| No coins, no power, no Roblox badge | the brief. Real Roblox badges need the owner's account | **Owner** | |

## 26 December: five ways to hold empty paws, not decided yet
The owner: "The paws feel so odd", and asked for five to choose from. `STANCES` in `Crew/Paws` holds them, F2, "My paws" switches between them in the running game, and `scripts/play/photos/stances.luau` photographs them. The game still starts with the old one until the owner has chosen.
![Now and the five others, standing and walking, in Roblox](pictures/paws/stances.jpg)
