# Model check: no weird pieces

The owner, 2026-12-24, about the first Marge, with three red boxes ([picture](pictures/new/marge-faults.png)): a flat white sticker on her nose, a mouth that hangs below her chin, a finger that pokes through the mug. "Make sure to audit the models and fix any weird inconsistencies."
**No figure and no thing you can come close to counts as finished before it has passed this list.** That means kids, grown-ups, crew, aliens, what they carry, everything inside the bus, the parts in Lou's shop.

## How to look
One sheet per model, 1600 x 900 a picture, plain light: front, both sides, three quarters, back, from below, and **three close-ups: face, each hand, whatever it holds.** The same again in the middle of every pose and movement (talking, drinking, sitting, carrying, laughing, asleep), because most faults only show when something moves. Look at full size, not at a small sheet.

## What must be true
1. **Everything sits on something.** Mouth, teeth, brows, whiskers, badge, buttons, bow, patches, straps, glasses: they touch what they belong to and follow its curve, in every pose. Nothing hovers, nothing hangs over an edge into the air or onto the clothes.
2. **The mouth is on the face,** with some chin below it, also when it is open. When somebody drinks, mug and mouth meet.
3. **Nothing pokes through anything:** fingers through mugs, hands through sleeves, ears through caps, glasses into the head, tails through coats, straps through arms, feet through floors, clothes through seats.
4. **Hands hold things.** Fingers go around the handle or the side. A paw has a wrist that meets the sleeve, no gap and no ball stuck on the end.
5. **A shine is light, not a sticker.** On noses, eyes, buttons: soft edge, follows the curve, a bit brighter than what is under it. Never a flat white oval. Better still a glossy material and no painted shine.
6. **Things that belong together are joined:** a bow has loops that meet in the knot, glasses have a bridge and two arms, dungarees have an edge and a strap that ends in a button, a string of beads goes round behind.
7. **Both sides match** unless it is meant, and then it is plain that it is meant.
8. **One hand made it all:** same size of eyes for the same kind, same thickness of outlines, same scale of stitches and knit. A pattern does not swim, stretch or stop in a blur where cloth should end.
9. **Told apart** at 8 studs: a hare is no moth, mother is no father.

## A machine helps
Write one check that runs with the others: for every loose piece of a figure, in rest and in five moments of every movement, the shortest distance to the rest of the figure is below 0.03 studs, and the mouth lies inside the outline of the head seen from the front. It cannot see ugliness, only gaps; the eyes stay yours.

## Found on 2026-12-24 at 00:00, in pictures of the figures
| Who | What | State, 2026-12-24 at night |
|---|---|---|
| Marge | nose shine is a flat white oval; a finger pokes through the rim of the mug; the loops of the bow do not touch the knot; the bus brooch hovers off the cardigan; drinking: mug and mouth do not meet; closed eyes are two bare balls (give them lids with lashes); the beads end in the air beside the ears | done: nose has a soft light, mug held by its handle, bow, brooch, lids with lashes; the edge of the mug lies under her lip |
| Alien | its smile lies on the chest, not on the face | done: the mouth lies on the head |
| Hares, kid and parents | the teeth hang over the collar: mouth too low | done: mouth higher, on the skin |
| Hedgehog kid and father, Marge | the nose shine is a chip stuck on | done: soft light instead of a chip |
| Mrs. Hedgehog | glasses are two rings without a bridge, a violet line hovers above them | done: bridge, arms along the head, no loose line |
| Albert Doyle (mole) | rings of the glasses sink into the head; mouth is a hair; brows float over the lenses | done |
| Lou (tortoise) | brows look like torn paper stuck on the cap; pencil goes through the head; dungarees end in a blur instead of an edge; lids are black slashes | done |
| Mothers | small sausages beside the apron that belong to nothing | done: the bands start under the apron |
| Hare and moth | from the front two white-brown faces with the same eyes: give the moth fur, smaller mouth, other eyes | done: fringe, cheeks and back in tufts, dark eyes, tiny mouth, feelers, a satchel instead of a bag |

## Second look, by Gemini 4 Neon, blind, the same evening
It saw 19 pictures and none of the lists. Of 12 claims cut out and checked, 10 were real, 1 a matter of taste, 1 wrong. It missed the owner's nose shine and mouth, and the hares' teeth. **So the rule from now on: whoever builds looks, then Gemini looks blind, then the lead looks at what both missed; Claude repairs.** New faults, worst first:
| Who | What | State, 2026-12-24 at night |
|---|---|---|
| **Lou** | **when he blinks he has no eyes at all,** only green skin. Lids must come when the eyes go. The same for everybody: a picture in the middle of a blink | done, for everybody: a lid is always drawn. See the pictures "-blink" and "-closed" |
| Marge | from behind there is air between head and collar; a square block of the inner head shows through forehead and nape; the bridge of her glasses is broken in the middle; the pencil goes through her sleeve when she drinks; the cuff on the mug side is an open ring; shines in her eyes differ left and right | done; her neck goes on inside the head now (found again in the third look, from a low camera) |
| Mrs. Park (owl) | her thumb comes out through the cover of the book; a hard seam in the feathers between the eyes; the knit of the cardigan stops on one side | done: the book stands on her wing |
| Alien | a green patch of the head shows through the bottom of the eye; when the lid is half down the white shine lies on top of it; the name tag hovers off the belly and an arm goes through it; cap floats at the back | done |
| Lou | the wrench goes through his paw; one shine of the eye lies on his cheek; pocket of the belt cut by the buckle | done |
| Albert Doyle | a yellow cord goes straight up from the knot and ends in the middle of the chest; fist on top of the lantern instead of round its handle | done |
| Duckling | red corners of the bag straps come through the sailor collar; cuffs are wide rings around thin wrists; the tuft at the back goes through the cap band | done |
| All ducks | two short black dashes beside the beak that touch nothing: join them to the beak or take them away | done: taken away, the smile starts at the beak |
| Hare, hedgehog, moth kids | bag straps start as cut-off tabs at the collar and run over the sleeves, and the bags have no straps at the back; straps of the dungarees stand off in the air | done: whole loops, over the shoulder and under the arm, also behind |
| Hare father, Mrs. Hedgehog | the hinges of the glasses point inward over the eyes | done |
| Hare, moth, Lou | stripes and bibs end in a blur instead of an edge of cloth | done: every colour ends in an edge of its own |

**The pictures that were missing** (sides, back, middle of a blink, mouth wide open, hands) are made now by one command: the show `audit` in `src/client/Folk/Audit.luau`. The set of tonight is in `lab/out/audit2`, one figure large in each picture.

## Third look, the same night, by the one who repaired them
| Who | What | State |
|---|---|---|
| Everybody | half shut, the lids were square blocks | done: round above, flat only where they close |
| Marge | from a low camera there was air between chin and collar; when she drank, the mug covered her nose | done |
| Albert Doyle | a jagged edge in the inner corner of one eye, where the nose pushes through | done: the eyes lie further out |
| Moth | from the side a bald head with one row of tufts | done: fur all round |
| Alien, Nikita | the closed eye is a plain round patch | matter of taste, left |
| Side view, all with big eyes | the eyes stand a little off the head like buttons | left: it is how they are drawn, and from the front it makes the face |

## Fourth look: the full set again (about 300 pictures), and the numbers

| Who | What was wrong | State |
|---|---|---|
| Moth | a corner of the skin showed inside the open mouth, and the mouth touched the nose | done |
| Everybody with an open mouth | a nick in the lip on one side | done |
| Ghost | a tail like a ball between the shoes; stitches behind disappeared in the cloth | done: no tail, higher stitches, a sewn line down the back |
| Kid asleep in its mother's arms | the bubble at its nose covered her mouth | done |
| Nikita with the lunch boxes | a gap under the top box | done |

Triangles (`AUDITED` in the log): a kid 28,000 to 32,000, the ghost 27,000 to 30,000, a parent 26,000 to 42,000 before
the last saving, Marge 47,600, the boss 56,800. The budget in contract.md says 10,000 for a kid, so **we are three times
over it**. The head alone has 7,000. Two savings nobody can see are in (duck's tail 10,240 to 2,560, Marge's beads).
Next, if a weak phone needs it: the undersides of shoes, the iris (2,288), the cap (2,154). Script time is fine:
12 kids with a mirror cost 0.50 to 0.70 ms a frame, the limit is 0.8.
