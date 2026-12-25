# The Bus Game: independent picture and copy review (2026-12-25)

Blind visual review of the 19 open `feat/bus-*` and `fix/bus-*` draft PRs (#44 to #60, #62, #63), plus a check of player-facing text added in those diffs. Skipped #10 and #61 (other games) and #41 to #43 (no visuals).

Method: for each PR with pictures, I extracted the images from `origin/<branch>` and wrote down what I saw before reading the PR title or body. Then I compared those notes against the PR's claims, zoomed in on close-ups, checked cross-PR cohesion, audited added player-facing strings, and re-verified every Must fix finding on zoomed crops.

Most pictures here were rendered outside Roblox Studio, without real lighting, knitted fabric textures, or glass shaders. Any finding that might be a render artefact is marked **[Verify in Studio]**.

## Summary at a glance

| PR | Branch | Own pictures | Visual verdict | Top issue |
|---|---|---:|---|---|
| #44 | `feat/bus-fish-kids` | 0 | Cannot judge (no pictures) | No pictures attached or committed |
| #45 | `feat/bus-school-line` | 5 | Looks good, minor polish | Orphaned fence stubs at frame edges; dark-trip lighting check |
| #46 | `feat/bus-seat-rows` | 5 | Needs fixes (partly superseded by #62) | Crayons poke through seat rail; backpack clips backrest; hedgehog faces wall |
| #47 | `feat/bus-card-check` | 2 | Partial (caps/houses only; no card UI) | Close cap colors (`90`/`35`, `41`/`84`, `58`/`63`); no picture of bus cards |
| #48 | `feat/bus-stories` | 0 | Cannot judge (no pictures) | No pictures attached or committed |
| #49 | `feat/bus-kid-models` | 3 | Needs fixes | Shark cheek fins poke outside glass bowl; duplicate goldfish twins in `all.jpg` |
| #50 | `feat/bus-harder-ideas` | 0 | Cannot judge (no pictures) | No pictures attached or committed |
| #51 | `feat/bus-shark-kids` | 10 | Superseded / needs fixes | Dorsal fin pierces glass and cap; tail clips bag; detached parent arms |
| #52 | `feat/bus-cosy` | 2 | Looks good, minor polish | Scarf and blue ball overlap on pillar; tiny drawings crowded by curtains |
| #53 | `feat/bus-more-kids` | 10 | Looks great (ready after cap merge) | Frog cap is very small between eye bumps; still on old navy symbol caps |
| #54 | `feat/bus-shelves` | 0 (2 inherited) | Cannot judge (no shelf pictures) | Only carries #47's `numbers/` images, nothing showing shelves or items |
| #55 | `feat/bus-keller-family` | 7 | Needs fixes | Broken bowl put-on mid-frames; detached parent arms; wrong 2D portrait for Lana |
| #56 | `feat/bus-control-panel` | 0 | Cannot judge (no pictures) | PR mentions looking at panel renders, but none are in the branch or PR body |
| #57 | `feat/bus-drawing-time` | 16 | Needs fixes | Floating hedgehog in `asks.jpg`; pencil box clips neighbor's bag and face |
| #58 | `feat/bus-elfi` | 9 | Mostly great, two rigging fixes | Walkie-talkie antenna clips Nika's scarf; Josie's arm pops detached at shoulder |
| #59 | `feat/bus-clean` | 4 | Looks good, minor polish | Red/white candy wrapper blends into red/white rug; check flat floor sparkles |
| #60 | `feat/bus-holding-paws` | 0 | Cannot judge (no pictures) | No pictures attached or committed |
| #62 | `feat/bus-school-seats` | 4 | Strong seats, carries #46 seating bugs | Duckling backpack clips leather backrest; hedgehog still rotated into wall |
| #63 | `feat/bus-kyuti-story` | 20 | Needs fixes | Cloned Benno in farm doorway; severed shark mom arm; walkie-talkie clips scarf; broken UFO pilot arms |

## Top 5 fixes across the whole stack

1. **Fix detached adult arms on the shark parents (#51, #55, #63).** In `keller/parents.jpg`, `keller/home.jpg`, and `kyuti/dock-close.jpg`, the shark mother's and father's upper arm cylinders float visibly disconnected from their shoulders, and the mother's hand clips into Bo's cap. Players see these characters up close at the dock and front door, and broken limb joints immediately look unfinished.
2. **Fix Lana's 2D bus-card portrait and bowl put-on animation (#55).** In `keller/faces.jpg` (far right), Lana's portrait shows a dark brown hare in a teal sweater instead of cream-furred Lana in blue overalls (`keller/lana.jpg`), which will trick players into flagging real Lana as a fake. In `keller/putting-on.jpg` (top middle and top right), the glass bowl and yellow scarf flip awkwardly across her face with the cap aimed straight at the camera.
3. **Fix shark cheek fins poking through the glass bowl (#49, #55, #63) and remove the giant fin-through-cap model (#51).** Even after #49's small-fin fix was merged into #55 and #63, the tips of the sharks' left and right cheek fins still pierce outside the glass sphere in `cast/kyuti.jpg`, `keller/sisters.jpg`, and `kyuti/dock-close.jpg`. PR #51 still shows the older huge dorsal fin stabbing straight through the bowl and cap.
4. **Fix clipping and floating poses in Drawing Time (#57) and Seating (#46, #62).** In `drawing-time/asks.jpg`, the hedgehog floats in mid-air off the seat cushion. In `drawing-time/duck.jpg` and `two-share.jpg`, the open pencil box clips directly into the neighboring kid's satchel, cheek, and arm. In `rows/bench.jpg` (#46 and #62), the duckling's backpack clips through the backrest and the window-seat hedgehog sits rotated 90 degrees into the wall.
5. **Fix the duplicated Benno, clipping walkie-talkie, and UFO pilot arms in the Kyuti story (#58, #63).** In `kyuti/farm.jpg`, two identical Bennos appear at once (one outside on the stones, one inside the doorway behind Cow Dad) while the open door edge slices across Cow Mom's face. In `elfi/holds.jpg` and `kyuti/talk-keep.jpg`, the walkie-talkie antenna and top body clip into Nika's yellow scarf and glass bowl. In `kyuti/pilot.jpg`, the alien pilot's left arm is a detached purple wedge sticking out of the saucer floor.

## Cross-PR visual consistency

Looking across all 19 PRs together, the overall craft is surprisingly cohesive. The kids across #49, #53, #55, and #58 look like they belong to the same storybook toy line, and the 15 hand-drawn kid art styles in #46, #52, and #57 give the bus real personality. Four cross-branch clashes need one shared decision before merging:

1. **School caps appear in four conflicting styles.**
   - #47 (`numbers/caps.jpg`) uses flat house-colored berets with trailing back ribbons and no front badge.
   - #49 (`cast/all.jpg`, `cast/bowls.jpg`) and #59 (`clean/filthy-and-clean.jpg`) use flat house-colored berets with no ribbons and no badge.
   - #51, #53, #55, #57, #58, #62, and #63 still show the older dark navy cap with a gold-rimmed front badge.
   - The 2D bus-card portraits diverge further: #51 (`sharks/cards.jpg`) and #53 (`more-kids/cards.jpg`) have a white band on a navy cap, #55 (`keller/faces.jpg`) has an all-blue cap with no band, and #58 (`elfi/cards.jpg`) has a dark red band. All 2D portraits and 3D caps should converge on #47's house-colored caps before release.
2. **House doors mix old symbols and new numbers.**
   - #47 switches doors and mailboxes to bold black house numbers on cream circles.
   - #51 (`sharks/house.jpg`, mitten), #53 (`more-kids/houses.jpg`, bell/cheese/moon/leaf), and #58 (`elfi/farm.jpg`, daisy) still show symbol doors. (#63 `kyuti/dock.jpg` already uses mailbox `31`.)
3. **Three bus seat designs are active at once, and #62's center armrest will collide with #57's props.**
   - #63 (`talk-give.jpg`, `talk-keep.jpg`, `wall.jpg`) still renders the old sideways benches from `main`.
   - #46, #52, #57, and #59 use forward-facing patched teal/green fabric benches with wide flat cushions.
   - #62 upgrades those to ribbed navy leather private-school chairs with a raised armrest between the two seats. Navy leather actually fits the warm wood cabin and red/navy rug very well (better than burgundy, which turns the bus too red), and the stitched leather back pockets fix #46's messy net pockets. When #62 merges with #52, #57, and #59, check that #57's open pencil case, #52's gift cushions, and #59's sticky lollipop do not clip into that new center armrest.
4. **Crude wall photos in #63 clash with the hand-drawn art in #52 and #57.**
   - The kid drawings in #52 (`cosy/drawings.jpg`) and #57 (`drawing-time/every-hand.jpg`) look hand-made and charming. The two keepsake pictures pinned on the cabin wall in #63 (`kyuti/wall.jpg`) look like blocky 3D shapes pasted onto grey rectangles. Redrawing them in the same 2D storybook style will make the whole cabin read as one game.
5. **Unseen shared spaces.**
   - Because #44, #48, #50, #54, #56, and #60 have no pictures of their own features, I could not check whether the control panel (#56), medicine box (#50), overhead shelf items (#54), water pump (#44), or two-player paw-holding (#60) match the cabin's style and clearances.

---

## Detailed review by PR

### PR #44 (`feat/bus-fish-kids`)
- **Pictures:** None committed or linked in the PR body. Cannot judge visuals (fish bowls, water pump, jugs, underwater houses, or fish parents) from this PR alone.
- **Player-facing text:** No new strings added in `Words.luau` (reuses lines from `copy.md`).

### PR #45 (`feat/bus-school-line`)
Looks good overall. The staggered line on the stone walkway reads far better than `before.jpg`, and moving the red bicycle and seesaw out of the old fence cleaned up the yard nicely.

- **Should fix** | `games/the-bus-game/docs/pictures/school/after.jpg`, `after-dark.jpg`, `after-14-kids.jpg` | Far left and far right foreground edges | Two tiny pale wooden picket fence stubs sit stranded at the edges of an empty lawn with huge open gaps beside them. Players see what looks like leftover geometry from the removed iron fence. Either extend a low fence naturally from the side trees or remove the stubs.
- **Should fix [Verify in Studio]** | `games/the-bus-game/docs/pictures/school/after-dark.jpg` | Center stone path and schoolhouse windows | The four lamp globes glow yellow and light the grass, but the kids' faces in the center of the walkway look dim and the schoolhouse windows look flat grey instead of glowing warm orange (unlike `main`'s `scenes/school.jpg`). On a dark trip, players need to read the first three kids' faces and bus cards clearly. Verify in Studio that the lamp point lights reach the kids' faces and that the school windows still light up at dusk.
- **Should fix [Verify in Studio]** | `games/the-bus-game/docs/pictures/school/after-14-kids.jpg` | Back half of the line near the porch steps | With 14 kids at 2.2-stud spacing, the back row packs right up against the porch steps and faces stack behind each other down the camera axis. Check in Studio that the first three kids' cards do not overlap each other from the bus doorway and that stopped kids can walk past without clipping.
- **Nice to have** | `games/the-bus-game/docs/pictures/school/after.jpg`, `after-outside.jpg` | Along both borders of the stone path | The little green grass tufts lining the walkway look sharp and spiky compared to the soft painterly lawn. Also, dropping the brick pillars and acorn arch from `before.jpg` took away some schoolhouse charm; a small school sign or low planting bed on either side of the path entrance would restore warmth without narrowing the 14-stud opening.
- **Player-facing text:** No new player-facing strings.

### PR #46 (`feat/bus-seat-rows`)
Forward-facing rows are a clear readability win over sideways benches, and the concept board `drawings/styles.png` (committed on this branch though unmentioned in the PR body) is charming. Note that PR #62 later replaces these bench meshes.

- **Must fix** | `games/the-bus-game/docs/pictures/rows/bench.jpg`, `front.jpg` | Right-hand blue bench (duckling and hedgehog) | Two clear placement bugs: (1) the duckling's red backpack clips into the blue backrest cushion and its straps cut through its lower belly; (2) the window-seat hedgehog is rotated roughly 90 degrees sideways facing straight into the bus wall, pushing its spines into the backrest and its blue backpack into the duckling's space. The PR says a wishing kid turns head and shoulders toward the nearest player, so turning toward the wall looks inverted and breaks seating posture. Keep the torso facing forward and turn only the head toward the aisle.
- **Must fix** | `games/the-bus-game/docs/pictures/rows/back.jpg` | Bottom-left and bottom-right bench backs | The three colored crayons (red, teal, yellow) inside the rear net pockets poke straight down below the horizontal wooden rail of the seat back. Shorten or raise the crayons so they sit inside the pocket. (Already resolved in PR #62's solid leather pockets.)
- **Should fix** | `games/the-bus-game/docs/pictures/rows/pocket.jpg` | Back of the bench (net pockets, red handle, white spiral) | The white net strings look like stiff flat plastic bars, the white spiral chalk doodle looks like floating bent wire rather than chalk on wood, and the red wool grab handle on the aisle corner has blocky faceted segments. (PR #62 replaces the pockets cleanly.)
- **Render artefact [Verify in Studio]** | `games/the-bus-game/docs/pictures/rows/front.jpg`, `back.jpg` | Ceiling rods and center aisle | Overhead luggage rods poke into empty blue sky (roof omitted) and the aisle rug is flat white (missing rug texture). Both look fine in #52 and #62, still confirm in Studio.
- **Player-facing text:** `drawings/styles.png` captions are clean, natural, and human. No `Words.luau` changes.

### PR #47 (`feat/bus-card-check`)
The bold black house numbers on cream circles in both `numbers/caps.jpg` and `numbers/houses.jpg` are super easy to read even at phone size. However, the PR has **no pictures of the bus card itself, the route strip, or a kid holding a card in a seat**, so I cannot judge the `Check card` UI or pose.

- **Should fix** | `games/the-bus-game/docs/pictures/numbers/caps.jpg` | Pairs `90`/`35`, `41`/`84`, `58`/`63`, `17`/`50`, `24`/`77`, `12`/`3` | Even though the PR's color-distance spec passes in linear space, several cap colors look dangerously close to the naked eye: pale lavender `90` vs `35`, pink `41` vs dusty rose `84`, and medium green `58` vs `63`. Because a fake's card can have a number that belongs to another cap color, players under warm bus lighting or on phone screens will misread lavender-vs-lavender or pink-vs-rose and grab honest kids. Push hues/values further apart or add a secondary pattern/trim cue (stripe, piping) to close pairs.
- **Should fix** | `games/the-bus-game/docs/pictures/numbers/houses.jpg` | Top row, house `58` (2nd from left) and house `35` (4th from left) | House `58` has two awkward long brown diagonal sticks sticking up at 45 degrees from the corners of its green porch canopy against the wall, looking like stray braces or antennae. Also check mailbox placement on `58`, `12`, and `35` (mounted on a thick barrel stump) in Studio so they do not crowd the sidewalk.
- **Nice to have** | `games/the-bus-game/docs/pictures/numbers/caps.jpg` | Bottom-right grey-mauve set | The 17th backpack has a blank cream circle (likely for Nikita or a fallback), and the trailing beige ribbons hang stiffly beneath every cap. Confirm in Studio that the ribbons do not clip into hedgehog spines or backpacks.
- **Player-facing text (Nice to have):** `rad_tw_06` (`"Every kid has the wrong bag. Swap them until the numbers match."`) is 12 words, slightly over the radio cap in `GAME-COPY.md`. Tighter: `"Wrong bags on every kid. Match the numbers."`

### PR #48 (`feat/bus-stories`)
- **Pictures:** None committed or linked in the PR body. Cannot judge Nikita's disguises, Ira and Tessa's props, Mrs. Park's knitting/scarf/umbrella, the trip-20 levers, or Lou's corkboard photos visually.
- **Player-facing text:** Added button labels (`"Send them home"`, `"Let them stay"`, `"Give"`, `"Pull a lever"`) are plain, verb-first, and match `GAME-COPY.md`.

### PR #49 (`feat/bus-kid-models`)
Huge step forward for seated posture (feet sitting in front of coats instead of buried inside them) and the plush styling of the cast is adorable. However, two claims in the PR title and body do not match the pictures yet.

- **Must fix** | `games/the-bus-game/docs/pictures/cast/kyuti.jpg`, `bowls.jpg` (row 1, col 1) | Left and right cheek fins on all three shark kids (Nika, Tavi, Bo) | The tips of both side cheek fins visibly poke outside the outline of the glass fishbowl sphere. This contradicts the owner's rule quoted in the PR body ("Fins are small and stay inside the bowl, for every kid with a bowl"). Tuck the cheek fins slightly further inward or shorten them by ~15% so they clear the inner glass wall cleanly from every angle.
- **Must fix** | `games/the-bus-game/docs/pictures/cast/all.jpg` | Row 2 col 9 and Row 3 col 1 (two orange goldfish); also Row 1 col 5 and col 6 (two brown hares) | Despite the PR title claiming "no two look alike," the two orange goldfish in Row 2 col 9 and Row 3 col 1 are near-identical clones: same orange head, same yellow cap, same yellow scarf, same green-and-white striped sweater with orange hem, same brown backpack, and same red boots. Row 1 col 5 and col 6 (brown hares in maroon caps and orange-striped sweaters) also differ only by a folded ear and tiny bow. Because spotting copied kids is a core fake mechanic, siblings in the same cap color need visibly distinct sweaters, scarves, or fur tones.
- **Should fix** | `games/the-bus-game/docs/pictures/cast/bowls.jpg` | Row 2 col 4 (goldfish back view) and Row 4 col 2 (seahorse side view) | The goldfish's wide feathery tail still crowds/grazes the bottom edge of its brown backpack, and the seahorse's snout comes right up against the inner front glass wall. Give both a bit more clearance so animation bobbing does not clip through the bag or glass.
- **Player-facing text:** No new player-facing strings.

### PR #50 (`feat/bus-harder-ideas`)
- **Pictures:** None committed or linked in the PR body. Cannot judge the fake tells (feeler, paper flap, tail), cold-vs-sick face cues, medicine box/bottle, or frozen clock visually.
- **Player-facing text:** `"Medicine"` and `"Give"` are clean and concise.

### PR #51 (`feat/bus-shark-kids`)
Note: PR #55 supersedes the shark models with the owner's Kyuti decisions from #49. If #51 is still kept open or referenced, these visual issues remain on this branch:

- **Must fix** | `games/the-bus-game/docs/pictures/sharks/family.jpg`, `sides.jpg`, `who.jpg`, `looks.jpg`, `faces.jpg`, `home.jpg`, `far.jpg`, `cards.jpg` | Top of every shark kid's glass bowl and cap | A tall dorsal fin punches straight through the water surface, the glass bowl, and the center of the navy school cap. It looks like a broken mesh collision and conflicts with the owner's 2026-12-25 decision on #49 to keep fins small and inside the bowl.
- **Must fix** | `games/the-bus-game/docs/pictures/sharks/sides.jpg` (cols 3 and 4), `far.jpg` (col 2) | Back of blue shark (tail and backpack, plus back of cap rim) | The vertical shark tail lobe clips straight through the bottom of the green backpack. In `sides.jpg` col 3, a thin stray black polygon line juts backward out of the rear of the cap into empty air.
- **Must fix** | `games/the-bus-game/docs/pictures/sharks/home.jpg` | Shark father's waving right arm and shark mother's bent right arm and left hand | Both parents' upper-arm and forearm cylinders show sharp disconnected gaps at the elbows and shoulders, and the mother's purple hand clips directly into Bo's navy cap.
- **Should fix [Verify in Studio]** | `games/the-bus-game/docs/pictures/sharks/faces.jpg` | 3rd and 4th sharks from left (low and half water) | The lowered water-level ring extends slightly past the curved contour of the glass bowl, reading like a floating translucent ring around the neck/eyes. Check in Studio with real glass transparency.
- **Should fix** | `games/the-bus-game/docs/pictures/sharks/family.jpg`, `looks.jpg` | Blue Nika's mouth | The single tiny white wobbly tooth reads at small size like a stray white dot on her chin rather than a tooth. (Already dropped in #55 per owner decision.)
- **Player-facing text (Should fix):**
  - `f_nika_01` (`"Look, my tooth wobbles. It is my first."`): uncontracted `"It is"` sounds stiff for a child. (Replaced in #55.)
  - `fam_shk_01` (`"In you come, I left the lamp on."`): `"In you come"` reads slightly British; `GAME-COPY.md` targets simple American English (`"Come on in, I left the light on."`).

### PR #52 (`feat/bus-cosy`)
Looks warm, inviting, and genuinely cozy. The 15 x 6 drawing sheet (`cosy/drawings.jpg`) is standout work and makes every family feel alive.

- **Should fix** | `games/the-bus-game/docs/pictures/cosy/inside.jpg` | Row 3, right panel (wooden pillar between windows, below the storm drawing) | A red-and-white hanging scarf/stocking and a round blue ball occupy the same spot on the wall pillar and clip directly into each other. Give each hanging gift its own offset hook or distinct slot height.
- **Should fix** | `games/the-bus-game/docs/pictures/cosy/inside.jpg` | Row 3 left and right panels (drawings pinned between windows) | The kid drawings taped to the narrow pillars between windows are very small, and the pleated curtains press right up against (and nearly cover) their left and right edges. On a phone screen or while walking the aisle, players will barely make out what the kids drew. Either widen the mounting spot slightly (e.g., above the window trim or on the cabin bulkhead) or scale the paper up and pull the open curtains tighter back.
- **Nice to have** | `games/the-bus-game/docs/pictures/cosy/drawings.jpg` | Far-right column, rows 10, 11, and 12 (goldfish, pufferfish, seahorse stickers) | Every land-animal wooden sticker is instantly readable from its ears or beak, but the three fish stickers are plain colored circles with two dots and a smile. Adding tiny side fins, puffer spots, or a curled snout would make them read as fish at a glance.
- **Nice to have [Verify in Studio]** | `games/the-bus-game/docs/pictures/cosy/inside.jpg` | Row 4 right panel (blue bench cushions) | The yellow cloth square and small green plush cushion sit slightly sunk into the seat cushion edge/seam. Check height in Studio once merged with #62's leather seats.
- **Player-facing text:** No new `Words.luau` strings.

### PR #53 (`feat/bus-more-kids`)
This PR looks great. The cats, mice, owls, frogs, their parents, Mrs. Park the owl teacher, the four themed houses, and the cyclops green-eye fake card portraits all fit `the-bus-game`'s storybook craft seamlessly. Ready visually once caps/doors align with #47.

- **Should fix** | `games/the-bus-game/docs/pictures/more-kids/frog.jpg`, `beside-hare-and-fox.jpg`, `actions.jpg` (row 4), `cards.jpg` (5th portrait) | Top of the frog kids' heads | The frog's school cap sits very small and tucked down between its two raised eye bumps. From behind (`beside-hare-and-fox.jpg`, bottom row 2nd from left) or under frost (`actions.jpg`, row 4 col 4), the cap nearly vanishes. Once cap color carries the house-color clue from #47, players may struggle to read a frog's cap color from the aisle. Scale the frog's cap up slightly or perch it a bit higher so the color band stays readable from behind and under snow.
- **Should fix** | `games/the-bus-game/docs/pictures/more-kids/class.jpg` | Row 2 col 5 and Row 4 col 9 | Carries over the two near-identical orange goldfish from #49 (`cast/all.jpg`).
- **Nice to have [Verify in Studio]** | `games/the-bus-game/docs/pictures/more-kids/beside-hare-and-fox.jpg` | Cat and mouse tails | The cat and mouse tails curve gracefully around their backpacks with no clipping, though they reach fairly wide to the side. Check on a two-seater bench in Studio that neighboring tails do not poke into the kid beside them.
- **Cross-PR note:** All 4 houses in `houses.jpg` still use door symbols (bell, cheese, moon, leaf) and all kids/cards still wear old navy symbol caps instead of #47's house numbers and colored caps.
- **Player-facing text:** No new `Words.luau` strings.

### PR #54 (`feat/bus-shelves`)
- **Pictures:** None for shelves. The branch diff only contains #47's inherited `numbers/caps.jpg` and `numbers/houses.jpg`. Cannot judge the kite, swim ring, stuffed backpack, teddy on the lap, shelf wobble, or prompt clearance visually.
- **Player-facing text:** Added prompt strings (`"Take"`, `"Put up"`, `"Give back"`, `"Put it up"`, `"Give it back"`) are short, verb-first, and clear. (Also carries #47's `rad_tw_06`, noted above.)

### PR #55 (`feat/bus-keller-family`)
Lana's folded-ear bunny model inside the empty glass bowl is adorable, and switching to the small dorsal fin inside the bowl fixes #51's worst silhouette break. Several rigging and card bugs still need fixing before merge.

- **Must fix** | `games/the-bus-game/docs/pictures/keller/faces.jpg` | Far-right portrait (Lana) vs `keller/lana.jpg` | Lana's 2D bus-card portrait depicts a **dark brown hare in a teal sweater**, whereas 3D Lana (`lana.jpg`) is a **cream-furred hare in blue denim overalls**. Because players check bus cards to catch wrong-photo fakes, this mismatch will make honest Lana look like a fake on every trip. Repaint Lana's card portrait to match her cream fur, bent ear, and blue overalls (and align all four caps in `faces.jpg` with the game's chosen cap style, since `faces.jpg` uses an all-blue cap with no band).
- **Must fix** | `games/the-bus-game/docs/pictures/keller/putting-on.jpg` | Top-middle and top-right frames (frames 2 and 3 of the 6-frame sequence) | In frame 2, an upside-down bowl and yellow scarf sit on Lana's lap with the cap detached on her chest while her ears stay upright. In frame 3, the bowl assembly flips completely inside-out: the navy cap faces straight at the camera like a shield in front of her torso while the yellow scarf ring floats straight across her eyes. Re-key the lift path so the bowl rises upright above her head and lowers cleanly over her folded ears without passing through her face.
- **Must fix** | `games/the-bus-game/docs/pictures/keller/parents.jpg`, `home.jpg` | Shark mother's and father's arms and shoulders | The shark mother's orange upper arms float completely detached from her shoulders with open background visible in the gaps (`parents.jpg` left, `home.jpg` center-right), her purple hand clips straight into Bo's cap (`home.jpg`), and the father's waving green arm shows a detached elbow seam (`home.jpg`). Connect the shoulder and elbow joints cleanly like the adult models in #53 (`more-kids/grown-ups.jpg`).
- **Must fix** | `games/the-bus-game/docs/pictures/keller/sisters.jpg` | Leftmost and 3rd views (purple shark Nika's cheek fins) | Even after the post-review small-fin merge, Nika's cheek fin tips still poke slightly outside the curved edge of the glass bowl. Pull them slightly inward so they sit cleanly inside the glass.
- **Should fix [Verify in Studio]** | `games/the-bus-game/docs/pictures/keller/sisters.jpg`, `bowl.jpg`, `home.jpg` | Vertical white glare strip on the front of the glass bowls | The curved white specular highlight strip renders as a sharp solid white spike cutting vertically right between Nika's eyes (`sisters.jpg` col 1) and across Lana's right eye (`bowl.jpg` col 1). If this is a physical highlight mesh rather than a render artefact, move it off-center to the upper-left curve of the glass and make it softer/more translucent so it never bisects the kid's face.
- **Player-facing text (Should fix):**
  - `k_lana_01` (`"I am having soup with my sister tonight."`): uncontracted `"I am"` sounds stiff for a child. Fix: `"I'm having soup with my sister tonight."` or `"We're having soup tonight."`
  - `fam_shk_01` (`"In you come, I left the lamp on."`): slightly British; `"Come on in, I left the light on."` is plainer American English.
  - The other new lines (`"Nika snores, but only a little."`, `"Ears in, Lana. Now the cap."`, `"My ears tickle in here."`) sound great and natural.

### PR #56 (`feat/bus-control-panel`)
- **Pictures:** None committed or linked in the PR body. The PR says the builder looked at pictures of the panel's shapes, but none are in the branch, so I cannot judge the panel layout, switch legibility on a phone screen, fuse box placement, or row-heat indicators visually.
- **Player-facing text (Should fix):**
  - `frz_radio_1` (`"A kid is freezing, so heat that row or bring a blanket."`) and `frz_radio_2` (`"A kid is freezing stiff, so heat the row and bring something warm."`): 12 and 13 words each, and both read like tutorial manual sentences ("so X or Y") rather than hurried radio chatter. Fix: `"Kid's freezing back there. Heat the row or grab a blanket."` and `"Freezing stiff back there. Heat the row and bring a blanket."`
  - `mch_buy_fuse4` (`"A fourth lamp on the panel, so four things run at once."`): 12 words, stiff `"so"` clause. Fix: `"Fourth panel lamp. Runs four switches at once."`
  - `act_paw` (`"Take its paw"`): `"its"` feels slightly clinical next to PR #60's `"Take hand"`; `"Hold paw"` or `"Take paw"` is warmer and shorter.
  - `frz_warm_2` (`"My seat smells like toasted socks."`): genuinely funny and kid-like; keep it.

### PR #57 (`feat/bus-drawing-time`)
The concept, progressive drawing frames (`step-by-step.jpg`), cozy reading light (`reading-light.jpg`), and fake-house tell (`house-of-a-fake.jpg`) are genuinely inspired. Before merging, fix the floating/clipping prop placements in the seats.

- **Must fix** | `games/the-bus-game/docs/pictures/drawing-time/asks.jpg` | Center (hedgehog turned toward the foggy window) | The hedgehog's red boots hover completely in mid-air against the orange wall behind/off the seat cushion, with nothing under its feet. (In `asks-you.jpg` the same hedgehog stands properly on the blue seat cushion.) Keep its feet anchored on the cushion while turned toward the glass.
- **Must fix** | `games/the-bus-game/docs/pictures/drawing-time/duck.jpg`, `two-share.jpg` | Center between the two seated kids | The open wooden pencil case clips directly into the neighboring kid: into the fox's red satchel and paw in `duck.jpg`, and wedged into both the fox's white cheek and the hare's arm in `two-share.jpg`. Because #62 also adds a center armrest between the two seats, place the shared pencil box further forward on a small lap tray or angled neatly on the armrest top instead of sinking it into the seat seam.
- **Must fix** | `games/the-bus-game/docs/pictures/drawing-time/draws-close.jpg`, `bump.jpg`, `two-share.jpg` | Sketchpad, pencil, and lap area | The sketchpad hovers cantilevered past the front edge of the seat while its back corner clips into the hedgehog's belly (`draws-close.jpg`) and the fox's orange satchel (`bump.jpg`). In `bump.jpg`, the black pencil shaft passes straight through the fox's collar/chin, and in `draws-close.jpg` the hedgehog's white whiskers clip through its orange sleeve. Pull the sketchpad slightly forward/lower onto the knees and adjust the pencil grip angle so the shaft clears the snout and collar.
- **Should fix** | `games/the-bus-game/docs/pictures/drawing-time/house-of-a-fake.jpg` | Rows 2 (Bates), 6 (Gomez), and 10 (Varga) | For most kids (Nolan, Dunn, Sato, Linden), the fake's overly neat geometry and wrong color jump out right away. For Gomez (row 6, who already draws with a ruler), the honest house (col 1) and fake houses (cols 2 and 3) look almost identical except for a subtle tan-vs-yellow wall tint; Bates (row 2) is also very subtle. Until #47's house numbers appear on the drawn doors, players will struggle to spot a fake Gomez or Bates drawing. Make the fake's wrong color contrast much stronger (e.g., wrong hue family) or give the fake house an uncanny missing/extra detail (like no door or backwards chimney).
- **Should fix** | `games/the-bus-game/docs/pictures/drawing-time/pencil-lost.jpg` | Bottom-left floor beside the white rug edge | The dropped green pencil is tiny (roughly 3% of the frame width) against brown wood planks. On a phone screen in a moving bus, players will miss it completely. Give the rolled pencil a subtle bright glint/outline or bias its landing spot onto the contrasting rug with a slightly larger silhouette.
- **Should fix** | `games/the-bus-game/docs/pictures/drawing-time/hung.jpg` | Window pillars | Just like #52, hung drawings crowd the narrow pillars and overlap the pleated curtains and red star hook.
- **Nice to have** | `games/the-bus-game/docs/pictures/drawing-time/in-your-paws.jpg` | Whole image | Only shows the three isolated items floating on a grey background without player paws, so I could not verify first-person hold framing or whether the open case blocks the player's view.
- **Player-facing text (Should fix):**
  - `k_draw_done_2` (`"This is today."`): reads slightly precious/poetic for a little kid handing over a crayon drawing. Fix: `"I drew the bus."` or `"Look what I drew."`
  - `k_draw_jerk_2` (`"That was the road, not me."`): slight `"X, not Y"` pattern; `"The road bumped my arm."` sounds less rehearsed.
  - Most other lines (`"Oh. That line's longer now."`, `"Oh, that's going on the fridge."`, `"Hold still, I'm drawing you."`) sound warm and natural.

### PR #58 (`feat/bus-elfi`)
One of the strongest character PRs in the stack. Elfi, Josie, Benno, the parents, the red barn farm, the walkie-talkies, and the 12 action poses (`actions.jpg`) look cohesive, expressive, and full of charm. Only two rigging/clipping bugs stand out.

- **Must fix** | `games/the-bus-game/docs/pictures/elfi/holds.jpg` | Far-right figure (Nika holding the walkie-talkie) | The walkie-talkie's red antenna ball pokes straight up through Nika's chunky yellow scarf collar right under her chin. Shift Nika's hold position slightly forward and down so the antenna clears the scarf. (Also check Elfi's ear-hold pose, 3rd from left, where the antenna tip clips slightly behind her red bow/horn.)
- **Must fix** | `games/the-bus-game/docs/pictures/elfi/paws-in-a-curve.jpg` | Center between the two calves (Josie's right arm in green knit) | Josie's green right sleeve looks detached at the shoulder and tilted upward like a floating green cylinder poking out above her backpack strap. Re-anchor the upper-arm pivot to her shoulder seam so it curves down smoothly like Elfi's striped arm on the left.
- **Should fix** | `games/the-bus-game/docs/pictures/elfi/farm.jpg` | Middle panel, left roof slope near the upper ridge | There is a small visible gap/hole in the dark roof shingles near the top-left of the gambrel ridge. Patch the shingle rows so the roof reads solid.
- **Nice to have** | `games/the-bus-game/docs/pictures/elfi/family.jpg` | Cow mother's shoulder seams | Much tighter than the shark parents, though a faint rounded cylinder seam is still visible where her plaid sleeves meet the apron straps.
- **Cross-PR note:** `cards.jpg` draws navy caps with a dark red band (a fourth cap variant across branches), and `farm.jpg` uses a daisy door symbol instead of house number `52`.
- **Player-facing text (Should fix):**
  - `k_elfi_02` (`"I am always right. Ask Josie."`) and `k_josie_05` (`"I am saving this seat for Elfi."`): stiff uncontracted `"I am"` on real kids. Fix: `"I'm always right. Ask Josie."` and `"I'm saving this seat for Elfi."`
  - `k_elfi_05` (`"I waved first. The cloud started it."`): reads like forced quirkiness (`GAME-COPY.md` Rule 11). Replace with something grounded in the ride or farm.

### PR #59 (`feat/bus-clean`)
Clever, cozy cleaning loop and the before/after shot (`filthy-and-clean.jpg`) reads cleanly overall. A couple of contrast and render checks will make spots much easier to see on small screens.

- **Should fix** | `games/the-bus-game/docs/pictures/clean/filthy-and-clean.jpg`, `close.jpg` | Center rug (candy wrapper, crumbs, and upper pawprints) | The red-and-white striped candy wrapper (`close.jpg` bottom-left) camouflages straight into the red-and-cream geometric carpet when seen from standing height (`filthy-and-clean.jpg` mid-aisle). The yellow/cream crumbs (`close.jpg` top-left) also blend into the rug's cream star motifs. Recolor the candy wrapper to a contrasting shiny foil (bright mint, teal, or lavender) and darken the crumbs slightly (e.g., chocolate/toasted brown) so players can spot them at a glance on a phone.
- **Should fix [Verify in Studio]** | `games/the-bus-game/docs/pictures/clean/shine.jpg` | Center aisle rug and right blue cushion | The post-wipe "twinkle" appears as flat translucent white diamond planes lying horizontally on the rug, which looks a bit like paper cutouts in the offline render. Verify in Studio that these are real rising/fading animated sparkles rather than flat floor decals. Also note the duckling in the top-left of `shine.jpg` appears to hover slightly above the green cushion.
- **Nice to have** | `games/the-bus-game/docs/pictures/clean/seat-and-tools.jpg` | Left panel (sticky seat) and right panel (hanging cloth) | The pink melted lollipop on a white stick reads well, though landing directly on top of a red stitched seat patch makes it slightly muddy at first glance. On the right panel, the thin wooden rack holding the cloth sits very close to the doorway trim; verify in Studio that the rack and cloth do not clip the opening door.
- **Player-facing text (Should fix):**
  - `rad_dirty_1` (`"A parent asked if we transport kids or leftovers."`): `"transport"` sounds stiff/bureaucratic for Marge. Fix: `"A parent asked if we drive kids or leftovers."`
  - `rad_dirty_2` (`"Somebody's mom found our floor on her kid's boots."`): slightly overwritten pun. Fix: `"A mom scraped our bus floor off her kid's boots."`
  - `rad_dirty_3` (`"Your bus came up on the phone. Bring a mop."`): `"came up on the phone"` is vague. Fix: `"Got a call about your bus. Grab a mop."`
  - `mch_mop_2` (`"Floor's done, and that was the last time. Mop's by the door."`): 12 words. Fix: `"Cleaned it this time. Next time, mop's by the door."`
  - Kid mess barks (`"Who had cake without me?"`, `"It's empty. I checked."`, `"Not that seat. It's sticky."`) and Lou's `"Huh. So that's what color the floor is."` are spot-on.

### PR #60 (`feat/bus-holding-paws`)
- **Pictures:** None committed or linked in the PR body. Cannot judge two-kid paw-leading, two-player swinging between friends, aisle bench clearance, or hose-holding poses visually.
- **Player-facing text:** No new `Words.luau` lines (note the PR itself flags that `rad_tw_04` still says `"carry them to their doors"`).

### PR #62 (`feat/bus-school-seats`)
The private-school leather seats themselves are a major visual upgrade over #46. Navy leather (`rows/front.jpg`, middle column of `rows/leather.jpg`) fits the cabin palette best (green also works; burgundy blends too much into the red carpet and orange walls). The stitched leather back pockets (`rows/pocket.jpg`) completely fix #46's poking crayons and messy strings, and the `A`/`B`/`C`/`D` row badges and under-seat warm glow read clearly.

- **Must fix** | `games/the-bus-game/docs/pictures/rows/bench.jpg` | Center bench (duckling and hedgehog) | Carries over both seating bugs from #46: the duckling's red backpack clips straight into the ribbed navy leather backrest, its red strap cuts across its lower belly, its body perches without forward legs on the sloped cushion, and the window-seat hedgehog is still turned 90 degrees facing the wall with its spines against the backrest and its backpack turned toward the duckling. Re-seat kids cleanly using #49's legs-forward sitting pose and keep their torso facing forward.
- **Should fix [Verify in Studio]** | `games/the-bus-game/docs/pictures/rows/front.jpg`, `leather.jpg` | Center armrest between seats | Confirm when merging with #52, #57, and #59 that the raised center armrest does not collide with #57's shared pencil case, #52's seat cushions, or two kids holding paws/leaning on each other. Also check that the tiny heating indicator light on the front of the center armrest is actually visible when kids are sitting on the bench (in `bench.jpg`, the duckling's body and the under-seat glow are much easier to read than that tiny armrest light).
- **Player-facing text:** No new player-facing strings.

### PR #63 (`feat/bus-kyuti-story`)
Ambitious, atmospheric story arc with great beats (the hay bale in the UFO tractor beam in `sky2.jpg`, the two walkie-talkies reunited on the barn sill in `sill.jpg`, the shuttered house with the umbrella and lit lantern in `rescue.jpg`/`rescue-lit.jpg`, and wrecked Bus 9 in `wreck-front.jpg`). Several concrete visual bugs and a few melodramatic lines need fixing before merge.

- **Must fix** | `games/the-bus-game/docs/pictures/kyuti/farm.jpg` | Open barn doorway and stepping stones | Two identical yellow-coat calves with band-aids (Benno) appear in the same shot: one standing outside on the stepping stones beside Elfi, and a second cloned Benno standing inside the doorway beside Cow Dad. At the same time, a vertical dark brown board (the open door edge) slices straight down across Cow Mom's face inside the doorway. Exclude any kid who is currently stepping off the bus from spawning as the "little sibling in the doorway," and swing the door inward/outward clear of the parents.
- **Must fix** | `games/the-bus-game/docs/pictures/kyuti/dock-close.jpg`, `dock.jpg` | Right side of the dock (purple shark mother in the water) and left side (Nika) | The shark mother's underwater left arm is completely severed/detached from her shoulder with a wide gap, and her raised right arm also looks disconnected behind the wooden post. On the left, Nika's cheek fin tips still poke slightly outside her glass bowl. Also, the PR body states "Lana goes home in a bowl that says 'Nika'," yet no `"Nika"` label is visible anywhere on Lana's bowl in `dock-close.jpg` (verify if the label is hidden on the back or missing).
- **Must fix** | `games/the-bus-game/docs/pictures/kyuti/talk-keep.jpg`, `talk-give.jpg` | Center (Nika on the green bench) | In `talk-keep.jpg`, the entire top half of the walkie-talkie (antenna, blue dial, and top frame) buries straight inside Nika's yellow scarf and glass bowl. In both `talk-give.jpg` and `talk-keep.jpg`, her glass bowl clips into the stitched purple patch on the backrest behind her, and the visual posture difference between "leaning to give it back" and "leaning to keep it" is subtle from the aisle. Pull the walkie-talkie clear of the scarf, exaggerate the outward hold vs chest-hug pose so players read her lean in one glance, and re-check against #46/#62's forward-facing rows (these shots still use old sideways benches).
- **Must fix** | `games/the-bus-game/docs/pictures/kyuti/pilot.jpg`, `ship.jpg` | Purple alien kid inside the saucer dome | The pilot's left arm (right side of frame) is a broken, pointy purple triangle sticking out of the saucer floor, and its waving right arm rises awkwardly from the flat deck instead of connecting to its shoulder. Give the pilot clean rounded toy arms matching the rest of the cast.
- **Should fix** | `games/the-bus-game/docs/pictures/kyuti/wall.jpg` | Beige cabin wall above the driver's partition | The brown cap floats in mid-air on the wall with no hook or peg, and the two keepsake pictures look like crude flat 3D primitives on grey rectangles, clashing sharply with the hand-drawn kid art in #52 and #57. Add a wooden peg under the cap and redraw the two pictures in the game's 2D crayon/photo style.
- **Should fix** | `games/the-bus-game/docs/pictures/kyuti/tripend.jpg` | Top-right windshield | The right pull-lever (purple handle with UFO sign) is half cut off by the right edge of the frame. Bring both levers slightly closer toward the center of the windshield so both options stay fully visible from the driver's seat on 16:9 and narrow phone screens.
- **Should fix [Verify in Studio]** | `games/the-bus-game/docs/pictures/kyuti/sky1.jpg` | Windshield sky | "Two moons" renders here as two flat white paper circles on blank lavender with no glow, craters, or stars, so it does not read as a sky sighting at first glance. Verify in Studio with the real night sky and lighting.
- **Should fix** | `games/the-bus-game/docs/pictures/kyuti/wreck-front.jpg` | Front-left tire of Bus 9 | The leftmost green cyclops fake sits clipped right into the front rubber tire. Shift it half a stud outward so it sits beside the wheel cleanly.
- **Nice to have** | `games/the-bus-game/docs/pictures/kyuti/rescue-lit.jpg`, `sill.jpg`, `dock-idea.jpg` | Lantern handle, shutter corner, stray concept pic | In `rescue-lit.jpg`, the glowing lantern's top handle sits slightly below the black wall hook instead of resting on it. In `sill.jpg`, a tiny beige sliver of trim pokes through the bottom-left corner of the red shutter. Also `dock-idea.jpg` looks like an outdated concept render (red caps, rowboat clipping behind Lana's head) left in the folder alongside the newer `dock.jpg`.
- **Player-facing text (Should fix):**
  - `ky_nika_09` (`"It's all I have left of us."`): sounds like an adult breakup drama, not an 8-year-old talking about a toy walkie-talkie. Fix: `"It's the only thing she gave me."` or `"She won't even talk to me now."`
  - `ky_nika_08` (`"I'd rather have her than this."`): slightly polished/adult phrasing right next to `ky_nika_09`. Fix: `"I just want my friend back."`
  - `k_josie_07` (`"That is why Benno is gone."`): stiff uncontracted `"That is"`. Fix: `"That's why Benno's gone."`
  - `ky_told_01` (`"Josie? I told you wrong."`): stilted phrasing. Fix: `"Josie? I made it up."` or `"Josie? I lied about Nika."`
  - `ky_lana_09` (`"The chair's for whoever comes next."`): reads a little wistful/writerly for a small kid. Fix: `"Maybe another kid will sit there."`
  - `rad_town_03` (`"Aliens, my caller says. I hung up."`): `"my caller says"` sounds inverted/literary. Fix: `"Caller said aliens. I hung up."`
  - `jun_town_01` / `jun_town_02` (`"Those kids? Moved to the coast, I heard."` / `"Ran off with a circus. Somebody said."`): both lines repeat the exact same inverted ending cadence. Vary one: `"Heard those kids moved to the coast."`
  - `cap_run_32` (`"One year late. Home."`): choppy trailer-caption fragment. Fix: `"Home, a year late."`
  - Note: Marge's, the boss's, and June's skeptical responses (`"Fog. Write down fog."`, `"Raccoons, probably."`, `"You want a receipt for that?"`) and Benno's `"You're late."` land really well.

---

## PRs that could not be judged visually

Six open PRs in scope have **no pictures of their own features** (zero images, or only images inherited from a parent branch):

- **#44 (`feat/bus-fish-kids`):** no pictures of fish bowls, water levels, pump, jugs, or fish parents.
- **#48 (`feat/bus-stories`):** no pictures of Nikita's disguises, Ira/Tessa props, Mrs. Park, trip-20 levers, or corkboard photos.
- **#50 (`feat/bus-harder-ideas`):** no pictures of fake tells (feeler/flap/tail), cold-vs-sick cues, medicine box, or frozen clock.
- **#54 (`feat/bus-shelves`):** only contains #47's inherited `numbers/` images; no pictures of overhead shelf items, lap teddies, or wobbling luggage.
- **#56 (`feat/bus-control-panel`):** no pictures of the control panel, switches, phone layout, or fuse box.
- **#60 (`feat/bus-holding-paws`):** no pictures of leading two sleepers, two friends holding a kid's paws, or holding the fire hose.

In addition, **#47 (`feat/bus-card-check`)** is only partially judgeable: it shows house doors, caps, and backpacks, but has no pictures of the bus card screen, the route strip numbers, or a kid holding up a card in a seat.
