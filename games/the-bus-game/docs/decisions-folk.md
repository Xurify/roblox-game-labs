# Decisions: kids, grown-ups, aliens

"Measured by us" means a lab run or a picture we looked at. "Guess" means nobody has played it yet.

## The night of 2026-12-24

| What | Why | How sure | Against it |
|---|---|---|---|
| A head is kept as numbers (`Shape.Skull`), and mouths, teeth, closed eyes, glasses, moustaches, noses are laid onto it | Every fault the owner marked came from parts placed by eye near a head. Now a mouth cannot hang below a chin, whatever the head looks like | measured by us (pictures from six sides) | a new figure needs its skull first |
| A blink is 0.05 s down, 0.05 s shut, 0.07 s up, with a lid that is always drawn | Lou had no eyes at all in the middle of a blink | measured by us (picture at half and at shut) | |
| The audit turns the figure, not the camera | From behind we photographed the wall, and the light changed from picture to picture | measured by us | |
| Whoever sleeps in your arms lies across them, one arm hanging, one paw at your ear; its school bag is put away | "Heavy" is seen in what hangs. With the bag on its back it lay on a box | measured by us (pictures); the feeling is a guess | the bag is gone for that moment |
| Frozen: blue nose with a frozen drop, icicles on the cap, everything a little blue, no movement at all | Reads from the driver's seat, and nobody is hurt | measured by us (pictures) | |
| The ghost is one sheet that hangs straight down from the ball of the head | The first one was two pieces, and it looked like a cape over a skirt | measured by us (pictures) | when the kid is carried, the sheet lies stiff |
| Ears, beak and feelers push the sheet out | So one can guess who is under it, but never be sure: that is the joke of this kid | guess | |
| The stolen thing sticks out of the pumpkin, the lamp shines through its face | One look must tell what is missing | measured by us (pictures) | |
| The boss's head has its own place in space, the neck only reaches there | "Everything hops except his head" is also how you tell the real one from the alien in his coat (`honest = false`: the head hops along) | measured by us (pictures of the walk); nobody has played it | |
| Nikita copies the bus with rubbish: shopping bags, a cardboard cap, a paper plate to steer with; as an assistant a paper beak on a string | He should be the worst liar in town and try hardest | guess | |
| The bubble at the nose is a third as big when a kid sleeps in somebody's arms, and gone at its mother's cheek | It covered the mother's mouth | measured by us (picture) | |
| In your own arms a sleeper lies 1.75 below and 2.5 in front of the eyes | It fills the lower left of the picture and leaves the middle free for walking | measured by us (picture, 70 degrees) | nobody has walked with it yet |
| A kid that wants to go home has a bag that is a quarter bigger | One look tells that it has packed | measured by us (picture); that players notice it is a guess | |
| Found in the real trip: nobody handed the kids to the mirror, so the driver saw an empty bus | The patch lies in `lab/out/patches-folk` (Ride, Mirror) and was seen working in a trip | measured by us (picture before and after) | the files belong to other parts, so it is not in this branch |
| Costumes `pumpkin`, `robot` and `bus` are drawn as the ghost for now | The ghost is the one on trip 3 that everybody meets | | three more to build |

## The first passengers (before the bus game)

| What | Why | How sure | Against it |
|---|---|---|---|
| Six kinds: moth, hare, lantern head, paper lady, snowman, matchbox man | Each has another outline (feathers, ears, a lamp, a paper hat, a straw hat, a box), so you know them from behind and in the mirror | measured by us (pictures from the front, from behind and from the mirror) | the hare is the most ordinary of the six |
| Odd things in clothes, no humans and no children | The one that gets put off must never look like a person being hurt | guess | some players like people better |
| The lantern man has his face in the flame | It can be scared (flickers) and asleep (sinks) without any eyelids | guess | the face is hard to read from the back row |
| The snowman never asks for a blanket | A cold snowman is wrong, and players would take it for a sign | guess | one kind gives the players less to test |
| Two rare versions each, 1 in 12 and 1 in 60 | Something to spot at a stop. They only look different | guess, both numbers | nobody may notice the 1 in 12 |
| Behaviour first, then one stitched patch with a picture | You see somebody shiver before you read anything, and no words are needed | guess | with ten patches the bus gets busy; show at most three wants at a time |
| The patch is solid felt, not see-through | The first one, see-through, could not be read against the lit wall | measured by us (pictures) | it covers a piece of the window |
| Blanket: a puffed quilt that breathes, or three stiff flat panels | Our first pair looked the same from two metres. A different shape is seen at once, the breathing confirms it | measured by us (pictures) | careful players may not need to wait for the breath |
| Tea in a tall clear glass in a low brass holder | In a cup nobody could see how full it was | measured by us (pictures) | tea glasses are not known everywhere |
| Cup and lamp are held at chest height | On the lap, the seat in front hid them from the mirror | measured by us (pictures) | the blanket still needs a seat back no higher than about 2.5 studs |
| A real one draws on the fogged window with a finger, each kind its own picture | The fog alone was only a white spot. The drawing says somebody is there | guess | the seat's window must be free |
| Fog stays 40 seconds, then dries in 10 | A driver who looked at the road can still see it | guess | with many cups given, old fog can confuse |
| The wrong one's lamp goes out in three pulses | You can see it from the mirror and hear it | measured by us (pictures); the sound has not been judged by ear | |
| Inside the shape: long arms, legs and neck made of night sky with white stitches | Same cloth and thread as everybody else, so it belongs to the storybook, but it was folded up in there. No blood, no teeth | guess, not tested with children | the glowing eyes may be too much for some |
| It keeps its friendly head and its small empty sleeves | The face you were kind to, much too high up, is worse than a new monster | guess | |
| It unfolds in seven jerks like a folding rule | Quiet and slow reads as patient. It never runs or screams | guess | players may want a chase |
| Its bag stays on the seat when it leaves | A small thing to find afterwards | guess | |
| The end: it sits in row 1 and reaches over the driver's seat, then waits | You notice the hands on your seat before you turn around | guess | the driver has to look back or in the mirror |
| All parts are anchored and moved in one call per passenger | No physics and no animation files. Ten passengers cost 0.3 to 0.6 ms of script time per frame on a busy PC | measured by us (400 steps, four runs, 2026-12-23) | that is 7 to 14 % of a frame at 240 frames per second |
| Passengers behind the camera move 60 times a second, far ones 12 times | Nobody can see the difference, and it saves about half | measured by us (0.17 to 0.26 ms) | a camera cut may show one old pose for one frame |
| The copy for a mirror moves 60 times a second and in one call | Before, ten passengers with a copy cost 1.0 to 1.8 ms; now 0.47 ms | measured by us (one run after the change) | a mirror drawn this way has no lamplight or glow of its own |
| Shapes are carved once per kind and version, then copied | The second hare costs almost nothing to make | measured by us (six kinds load in 3.4 to 5.5 s in the lab at 15 frames per second) | it has to happen behind the loading picture |
| Voices are single syllables of recorded animals, at another pitch per kind | Real recordings, small and without words | guess, nobody has listened yet | the hare and the matchbox man may sound alike |
| Eyelids are round around their hinge | Flat ones cut into the tall eyes, and sleepers looked awake from the mirror | measured by us (pictures) | closed eyes bulge a little |

## Tried and dropped

- Roblox's own fabric colour on the creatures: everybody turned brown. They now wear painted cloth.
- A fan and collar strokes on the paper lady: noise from two metres away.
- A blanket lying next to the passenger on the seat: it did not say who refused it.
- A short-necked long one: it looked like a tall man, not like something unfolded.
- The head tipping back like a lid: funny, not unsettling.

## 2026-12-25: the class photo, and the Kyuti family

![All kids](pictures/cast/all.jpg)

- **Seated kids put their feet in front of the coat.** Their legs are shorter than their tummies are round, so feet and boots stuck in the coat. Found by the owner on the first picture of the whole class. `Pose` moves the legs 0.3 forward while seated (`rig.sitOut` to change it for one kind).
- **No two kids look the same.** There were three furs and three coats per kind and rows that repeated, so brothers and sisters were twins and two families shared one duck. Now four and four, and `tests/looks.spec.luau` watches it.
- Bows sit below the cap, glasses follow the head, soles are round, a duck's smile stays at its beak, the cap has a round edge. A fish wears its cap on a lip of thick glass; before, it seemed to hang in the air.
- **The sharks are the Kyuti family** (the owner's name for them; earlier notes say Keller, which is no longer used anywhere): Nika is purple, Tavi blue, Bo grey. Nika and Lana are girls. **No teeth at all**, the owner decided. `Kids/Shark.luau` is the model the owner has seen. It is not in the game yet: the family's own branch connects it.
- **Lana is Nika's sister and a hare.** Cream fur, blue dungarees, one bent ear: the owner picked this look, so `kid_56` has it for good and Dean got a new one. The game does not explain it.

![Nika, Tavi, Bo and Lana Kyuti](pictures/cast/kyuti.jpg)

## 2026-12-25: fins are small and stay inside the bowl
**Decided by the owner:** "The fin should be a small fin and contained within the fish bowl (same should apply for all other creatures like this)." It holds for every kid with a bowl, also for Lana's ears in her bowl of air, and it replaces the tall fin through the cap of `feat/bus-shark-kids`.
The shark's top fin is 0.25 high (was 0.4) and its side fins 0.24 (were 0.34, through the glass). The crest of the goldfish and the crown of the seahorse sit a little lower. `tests/bowl.spec.luau` measures every kid made with `Fins.kid`: at least 0.05 free to the glass and to the cap, also while the fins swing.
![The four fish kids from all sides](pictures/cast/bowls.jpg)
