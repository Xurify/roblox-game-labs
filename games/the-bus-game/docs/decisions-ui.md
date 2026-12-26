# Decisions: the interface

> **24 December 2026:** the owner found the brass, bulbs and enamel cheap. Title, loading page, buttons and labels are flat now; see the last section of [decisions.md](decisions.md). The lines below about brass, enamel, the big sign and stitches are history.

"Measured by us" means a number from one of our own runs in the hidden Studio. "Seen by us" means we compared our own pictures. Everything else is a guess until real people have played.

## The big ones

| What | Why | How sure | Against it |
|---|---|---|---|
| Everything on the screen is a thing from the bus: ticket paper, enamel, brass, felt, luggage tags, the roll, the red cord | docs/look.md. The owner dislikes games that look made by AI, and plain panels with rounded corners are the first thing that gives them away | the owner's words; that it works is a guess | painted pieces take longer to change than plain boxes |
| All pictures are painted by our own code, pixel by pixel, and shared as finished pictures | No uploads allowed, and shapes made of dozens of small boxes looked like plastic and cost more every frame | seen by us | 70 pictures have to be painted at the start |
| The painting is done by four helpers on other processor cores (`Ui/Painter`) | One after the other on the game's own core it took 27 s of computing, so the cord, the settings and the ticket came too late | measured by us, see the table below | a phone with two cores gains less |
| Big words in **Denk One**, small and calm ones in **Josefin Sans Bold** | Ten fonts that come with Roblox on our own signs. Denk One is narrow, so a number can be very big on a ticket. It has round, slightly odd letters like old signwriting, and the signs on the road already use it. Josefin Sans is quiet and stays clear at 22 px | seen by us (`lab/routes-extra/the-bus-game-ui/fonts.luau` paints the comparison) | the 6 and the G of Denk One look a little strange |
| No sentence anywhere, no score list | The owner dislikes texts that sound like AI. A picture is also understood by children who cannot read well | the owner's words | a new player gets no explanation at all, the pictures must be enough |

### The fonts we looked at

| Font | On our signs |
|---|---|
| Denk One | chosen: narrow, warm, drawn by hand, readable from far |
| Oswald | very clear, but looks like a news page |
| Highway Gothic | a real road sign, but cold |
| Luckiest Guy | loud, every second Roblox game uses it |
| Balthazar, Fondamento, Roman Antique | nice old letters, the numbers get too thin on enamel |
| Special Elite | a typewriter: good for a detective, wrong for a warm bus |
| Guru | round and friendly, too wide for "The Bus Game" on the roll |
| Josefin Sans Bold | chosen for small words and keys |

## The pieces

| What | Why | How sure | Against it |
|---|---|---|---|
| One badge only, on the thing itself, at the end of a short string. The key hangs on a brass tag | look.md. Two badges at once make you read instead of look | guess | with two passengers close together the nearer one wins |
| The badge swings when you turn your head, and gives way in the same frame in which you press | You feel that the button did something before the server has answered | guess | |
| The thing gets a warm rim; places without an own model get a little warm light instead | You see what you mean without reading | seen by us | the rim is thin on a bright background |
| Wants are felt patches with big stitches that sew themselves on. They come undone when you helped | look.md. Felt belongs to the passengers, enamel to the bus, so you can tell "somebody wants this" from "you can do this" | seen by us | |
| At the fork a ticket is pinned to each of the two real signs: what you keep, what the next ones pay | The choice is made where you look anyway | guess | on a phone the signs are small, so the tickets keep a smallest size |
| The end is one long ticket. It is printed in three jerks, then the seats are stamped, then your best | A row that is filled in slowly makes you count along | guess | it takes about 3 s, but "Again" works from the first second |
| The name of the game stands on a big sign with small warm bulbs over the windscreen, 10.4 studs wide | At 8.7 studs the name was a tenth of the picture; it has to be the title. The bulbs take turns only when somebody stands outside | seen by us, before and after | it is bigger than a real bus would carry |
| One kind of button in the whole game: coral enamel in a brass frame, cream word. Play and Again look alike | A plain brass plate with a brown word disappeared in the warm picture | seen by us, before and after | look.md says brass; the frame still is |
| The ticket is wide (560 of 900 units high) and everybody you brought gets a stamp of 78 units on their seat | On the first, narrow ticket the passengers were the smallest thing, and they are what you want to show | seen by us, before and after | it covers more of the bus behind it |
| The big round "Best" stamp comes down beside the number, not at the bottom | At the bottom it covered the next mark, the reason to play again | seen by us | with two digits the number gets a little smaller |
| "Again" is the stub, and it tears off | Playing on is the most fun thing on the whole screen | guess | |
| A lost night gets cold paper, and the black passenger sits on the picture of your bus | You laugh or shiver, and you see how it came closer: the black thread goes from row to row | seen by us | |
| A mark shows the next number after your best | The next goal is always in sight and one step away | guess | |
| The photographs show the real passenger, not a drawing | The regular sits for the picture once, then it is a still copy | seen by us | six small stages to draw when you stand next to them |
| A regular gets a photograph on the wall. It leans towards you when you look at it | A collection in the bus, not in a menu | guess | you have to find it yourself |
| The line map has 20 lamps, the open ones shine | How much is still to come, without a word | guess | it stands behind the driver, many will not see it early |
| Price tags hang from a string, the thing itself is a chalk drawing that trembles a little | Chalk says "not here yet" at once. Four lines a second as in a drawn film | guess | |
| What you hold is small, low and at the right, in red knitted gloves with a blue sleeve | Before, the cup covered the passenger | seen by us, before and after | |
| The wool is our own picture, not the engine's cloth | So close to the eye the engine's cloth turned into dark spots, gloves and blanket looked like rags | seen by us | |
| (replaced on 25 December 2026 by a plain window, see look.md, "The menu") The settings are a card with three brass rails: sound, mouse, calm | look.md | guess | not kept between two visits yet, that needs a place in the save |
| "Calm" also follows the setting for less movement in Roblox itself | People who get sick have already set it there | [Roblox: ReducedMotionEnabled](https://create.roblox.com/docs/reference/engine/classes/GuiService#ReducedMotionEnabled) | |

## New words

look.md allows eight. We added four, each on one piece only:

| Word | Where | Why |
|---|---|---|
| Play | brass button on the title and on the settings card | a triangle alone was not clear enough next to so many signs (guess) |
| Sound, Mouse, Calm | settings | three signs with a picture; the word stands beside it because settings are looked for, not discovered |

## Sounds we would like

`Ui/Noise.luau` uses a recording the game already has until `Sound.luau` knows the name on the left.

| Name | Should sound like |
|---|---|
| ui_badge | a small enamel sign knocks against wood once, very quiet |
| ui_press | a finger on enamel, short and dull |
| ui_touch, ui_tick | a fingernail on brass |
| ui_stitch, ui_undo | thread pulled through felt; a seam that opens |
| ui_rope | a cord runs over a small wheel |
| ui_fare | a pin goes into wood, paper moves |
| ui_paid, ui_gold | a paper ticket is handed over; the same with one clear small bell |
| ui_count | one number wheel clicks on |
| ui_machine, ui_print | a crank turns once; paper pushed out in a jerk |
| ui_stamp, ui_best | rubber stamp on paper on wood; the same, twice as heavy |
| ui_done | paper settles |
| ui_ink, ui_eyes | thick ink drops; a breath |
| ui_tear | paper torn along a row of holes, 0.3 s |
| ui_sold | string is cut, a coin |
| ui_roll, ui_rolled | cloth winds; stops with a wooden click |
| ui_card, ui_away | a heavy card swings on two nails; is taken down |
| ui_wiper | one wipe over wet glass |

## 2026-12-25: the choice of a stage is five pictures of one town

Pictures of the real code: `docs/pictures/start/game-*.jpg` (drawn by `scripts/start/look.luau`, not Studio). Rules: `shared/Sim/Stages.luau`, `tests/stages.spec.luau`.

**Decided by the owner:** five tall pictures side by side fill the whole screen, the chosen one is wide; the names and lines; locked ones grey with a lock and "Finish trip 10"; the finished pictures of our own models are what it must look like.

**Decided by the cloud job:**

| What | Why | How sure | Against it |
|---|---|---|---|
| The pictures are packed as a JPEG packs them (blocks, colour at half size) and then with Zstd, as StringValues under `Shared/Pictures`. `Sim/Photo` unpacks them | Zstd alone needs 600 to 780 KB for one picture, this needs about 110 KB. A StringValue holds [at most 200,000 characters](https://create.roblox.com/docs/reference/engine/classes/StringValue) and Base64 and Zstd are [built in](https://create.roblox.com/docs/reference/engine/classes/EncodingService) | measured: 15 pictures, 1.37 million characters; the largest 161,956. Unpacking one takes 10 to 30 ms in Lune, on a phone more | every player downloads about 1 MB once. In a published game "Enable Mesh / Image APIs" has to be on, as for all our painted signs |
| 624 x 768 for a wide one, 208 x 864 narrow, 544 x 512 for a phone, instead of 540 x 660 | with this packing the larger size costs 25 KB more each and is sharper on 1920 x 1080 | seen in pictures | |
| Each finished picture is handed to the engine as opaque content and the editable copy is destroyed | [the editable budget is small, opaque content does not count](https://create.roblox.com/docs/reference/engine/classes/EditableImage) | page read | on a device without memory the evening sky of that stage stays instead of the picture |
| Where a picture comes from is one function, `Ui/Pictures.put`. An uploaded one takes over with one line in `UPLOADED` | the brief | | |
| The painters on other cores unpack them, the open one first, while the title still hangs there. Nobody who has only the first stage pays for it | no waiting when "Stages" is pressed | read in the code | |
| "Drive" on this screen drives. Before, a card only chose the stage and Drive had to be pressed again | the button says Drive | | who only wants to look presses Back |
| A press on a locked one shakes its lock, nothing else | it answers, and there is nothing to read | **Guess** | |
| Smoke, light on the water, bubbles and one cloud are plain frames; nothing blinks. With less movement they are gone and the pictures change without sliding | the brief | seen in pictures | |
| On gamepads the stick, the cross and the shoulder buttons turn the pages | people try all three | **Guess** | |

**The pictures drawn again** (same day, step 4 of `briefs/cloud-story-badges.md`): `scripts/outside/stages`, with the houses, lamps, trees, islands, fish and buses the game builds.

| What | Why | How sure | Against it |
|---|---|---|---|
| The town, the blimp and the islands come out of the game's own code | the first pictures had stand-ins made for the picture: a plain balloon, cones for islands | seen in pictures | the paving, the water and the light are still painted for the picture |
| The headlamps are plain warm discs | their glass has upright lines that looked like teeth from far away | seen in pictures | up close in the game they still have them |
| Reflection at a quarter of the lamp's light, evening sun from the left on every picture | the water had two white suns in it | seen in pictures | |
| Size: 1,367,936 characters, before 1,347,256 | the start stays as fast: 1.5 % more to load, nothing more to unpack | measured by us | |

**Gone:** the five postcards on a line and their eight painted pictures (`StockMore`), so the start paints less.

## 2026-12-25: almost no waiting

The owner: "make sure the game loads almost instantly". Before, the title came after 12.8 to 14.2 s, because the bus, the hall and the first road were carved before anything could be pressed.

**What happens now**
1. `ReplicatedFirst` shows the evening sky in the first frame, with the name and Drive on it. The picture comes in over the sky as soon as it is unpacked.
2. The rest of the game arrives. The real title stands in exactly the same place (`Sim/TitlePlan`) and takes over; Coat, Stages and Settings come in softly.
3. Bus and hall are built behind it. From then on Drive lets you in at once.
4. Then the road. When all of it stands, the picture fades into the real evening in 1.2 s. The bus is in the same spot in both.

**Pieces, counted with `scripts/start/count.luau`** (our code with stand-ins for Roblox, no seconds). One piece is one bake, 100 to 400 ms, four at a time.

| | before | now |
|---|---|---|
| before the title works | 197 pieces, 591,390 triangles | none |
| before Drive lets you in | 197 pieces, 591,390 triangles | 143 pieces, 359,500 triangles; 7 more are copies |
| the road | 47, together with the bus | 44 after it, 3 are copies |

**Decided by the cloud job:**

| What | Why | How sure | Against it |
|---|---|---|---|
| The picture is one drawing of our own bus on an evening road, seen from the camera of the title | the real title takes its place and only the surroundings change | seen in pictures | hills and houses are not the same ones as in the game |
| It lies in `ReplicatedFirst` with everything it needs, 172,000 characters | Roblox sends this [before anything else](https://create.roblox.com/docs/reference/engine/classes/ReplicatedFirst) | page read | seconds are not measured, there is no Studio here |
| Who presses Drive too early: a new player chooses a coat, everybody else reads the number of the trip. The picture comes slowly nearer to the bus | short, useful, and something moves. A coat was a thing nobody new found by themselves | **Guess** | a new player has one more press before the first trip, only when the bus is not ready |
| Bus and hall first, the road after them | the gate opens much later than anybody can walk to the wheel | read in the code | the real evening behind the title comes a little later than before |
| What is equal to the last corner is baked once and copied, during the start (`Kit/Same`) | seats, headlamps and cats were baked two to four times | counted; spec | |
| While the title is up, building takes 17 ms of a frame and not all of it | the buttons have to answer | **Guess** | a slower start by some seconds for who waits |
| Nothing was taken out of the bus or the hall, and no shapes were made simpler | the brief. Small moving things (switches, arms of the box) could wait too, but another job is at work inside the bus | | 143 pieces are still many. Uploaded meshes would end this |

**To measure on a PC:** the line `start-up: title … s, Drive gets you in after … s, before that … pieces` in the output.
**Gone:** the drawn page with the small bus that drove across it (`Moments/Glass`).
