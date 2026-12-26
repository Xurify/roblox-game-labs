# Checklist

Checked line by line on 2026-12-25 against the code of `feat/bus-story-badges`, and once more after all branches were joined on `test/bus-all-together`. None of it is in `main` yet.
- [x] built, and a spec holds its rule. The names after the line are the proof: `trip` = `tests/trip.spec.luau`. It does not say that somebody has seen it in Studio or likes it
- [ ] not built, or built without a proof. The line says which

## 1. A trip, start to end
- [x] Title, five crew animals, start again from trip 1, 6, 11, 16 or 21. `start`, `stages`, `endless`
- [x] Let kids on: card with photo, Allow or Stop. `check`, `trip`
- [x] Drive: wheel, horn, lanes, petrol, two roads to choose from after a trip. `trip`, `strange`
- [x] Bring kids to their door, wake the ones who sleep and lead them by the hand, families at the door. `trip`, `dropoffs`, `family`
- [x] The storm behind you as the clock, the storm minute when it catches you. `trip`, `clocks`
- [x] Shift review, kids' drawings of you, break at Lou's, shop, next trip. `trip`, `profile`
- [x] Save: coins, parts, log book, drawings, highest trip. `profile`, `vault`
- [x] 1 to 4 players with the same rules, joining in the middle, leaving. `coop`, `fuzz`
- [x] School yard: open, with the kids in a line up the path. `line`
- [x] Seats in rows that face forward, like a real bus. `rows`
- [x] House number and house colour on card, cap, door and mailbox; no more symbols on caps. `houses`

## 2. The trips
- [x] 1 to 5: road, first float at 3, big storm at 5. `plan`, `difficulty`
- [x] 6 to 10: boat, leaks, fog. `deep`, `coop`
- [x] 11 to 15: boat and submarine. `deep`
- [x] 16 to 20: the blimp (it replaced the wings), floating kids, the second bus at 20. `blimp`, `sky`
- [x] 21 and on: nine twists, two at once from 30. `twists`, `endless`
- [x] The day in the sun once per run, trip 13: puddles to splash in, nothing that goes wrong. `sunny`

## 3. What the kids need
- [x] Cold, hot, thirsty, scared, fighting, asleep, sick from bends, toilet, blankets that need drying. `trip`, `ail`
- [x] The frozen kid with 25 s on the clock. `panel`, `guide`
- [x] Candy jar, complaints, calls from parents, fines, being fired. `candy`, `calls`
- [x] The kid in the costume who steals. `plan`, `trip`
- [x] Fish kids with bowls that need water. `fish`, `bowl`
- [x] A clean bus: mess stays until somebody cleans it, cleaning up at the end of a shift, a messy bus hurts a little; nobody ever sits on a thing (`feat/bus-clean`, `docs/briefs/clean-bus.md`). `clean`
- [x] Kids want to draw: paper, colored pencils, a missing color, bumps that show in the picture (`feat/bus-drawing-time`). `drawing`
  - The idea as a picture: `docs/pictures/drawing-time/idea.jpg` (our models, not Studio)
- [x] Shivering means cold or sick: look before you help. `ail`

## 4. Fakes
- [x] False cards, copies of kids on board, things that give them away, hunt, Lost and Found box. `plan`, `check`, `reach`
- [x] "Check card" on the bus, then Grab or Leave. `check`
- [x] The longer a fake rides, the worse it gets: lamps, scared kids, the wheel. `bold`
- [x] Better fakes on later trips. `check`, `bold`
- [x] A fake that copies one of the crew, from trip 17. `copycat`

## 5. Dangers
- [x] Hitchhiker, Tapper, fire in the cocoa machine, Lantern Fish, arms around the hull. `trip`, `deep`
- [x] A kinder second answer for the Hitchhiker, the Tapper and the fire. `trip`
- [x] Two problems that want opposite things, such as heat and the Tapper at one window. `clash`
- [x] The Substitute, a teacher who wants silence. `strange`
- [x] The Other Bus. `strange`
- [x] Wet footprints with nobody in them. `strange`
- [x] The petrol station that is none. `strange`
- [x] The Big Eye. `strange`
- [x] The lighthouse that is not one. `strange`

## 6. The bus and repairs
- [x] Tree, mud, tyre, steam, jammed things, leaks, lamps, puddles, one extinguisher with a charge. `trip`, `both`
- [x] Parts that change the bus, paints, the drying rack, second floor. `trip`, `kinds`
- [x] Harmless accidents between friends: foam, hats, sitting down when somebody brakes. `trip`

- [x] Control panel beside the wheel: heating for each row of seats (rows A to E), all windows shut with one button. `panel`, `dash`
- [x] The view leans in to the panel instead of opening a separate screen; road, kids and friends stay in sight. `dash`, `lean`
- [x] Power for three things at once; a fourth blows the fuse, and the fuse box is at the back. A fourth place in the shop. `panel`
- [x] The red button without a label. `panel`
- [x] A frozen kid is thawed on its seat with heating and a blanket, not led to a heater. `panel`, `trip`
- [x] Lock the wheel for ten seconds on a straight road and run back to help. `panel`
- [x] Things that roll down the aisle when somebody drives wildly. `panel`
- [x] A bored kid who walks to the front to press the red button. `panel`
- [x] Lead two kids at once, or one kid between two friends. `paws`, `pair`
- [x] Every longer job works alone and goes about twice as fast with two. `both`
- [ ] A plain ceiling: flat round lights, no flags, wooden shelves over the windows. **Built, but no spec looks at the ceiling**; the shelves have theirs: `shelf`
- [x] The shelves are used: things go up, come down, fall in wild driving. `shelf`
- [x] Lights, wipers, door lock and radio on the panel. `cockpit`
- [x] Loose things on the roof, from trip 7: one alone ties them down, two in half the time. `roof`

## 7. People and story
- [x] Marge, Lou, June, Arthur Cole the boss who rides along. `trip`
- [x] Benno in his bad disguises: the boss asks about him, cover for him or point at him, and what follows. `stories`, `trip`
- [x] Benno's visits before that, so that the decision means something. `stories`
- [x] One story at a time: Lana to about trip 10, Elfi and the walkie-talkie to 19, all of them at 20. `stories`
- [x] Ira and Tessa from Lantern House (story 2). `stories`
- [x] Mrs. Park, who forgets something every time (story 3). `stories`
- Gone: the story of the fish kid who has never seen land. Lana has that place (`decisions-story.md`)
- [x] Seated kids no longer stick in their coats, no two kids look alike (`feat/bus-kid-models`, #49). `faults`, `looks`
- [x] The Kyuti family: Nika, Tavi and Bo are sharks, their sister Lana is a hare (`feat/bus-keller-family`; it contains `feat/bus-shark-kids` and `feat/bus-kid-models`). `shark`
- [x] **The story of the game: Nika's family and the kids nobody came for (`docs/kyuti-story.md`). The owner said yes on 2026-12-25.** `kyuti`, `cow`, `stories`
  - [x] Elfi, Josie and Benno Buckley, cows, and their parents (`feat/bus-elfi`). `cow`
  - [x] The dock, Lana's five favors, Nika, Elfi and the walkie-talkie with the crew's advice, the aliens only the crew believes in, Greta's notebook, the new trip 20 (`feat/bus-kyuti-story`). `kyuti`, `stories`
- [x] Cats, mice, owls and frogs have models and ride. `kinds`
- [x] Who is who, with pictures (`docs/cast/index.html`)
- [ ] The guide for players. **Begun** in `manual/`, to be finished when the game is polished
- [x] Trip 20: the crew decides whether the fakes go home or stay. It was: they always fly home. `stories`, `sky`
- [x] The false boss. `caller`

All words of the stories are written (`copy.md`, section 10).

## 7b. A nice feeling (the owner, 2026-12-25: yes to all four)
- [x] When every kid is content they hum together, tails and feet move, the light gets a little warmer. `cosy`
- [x] Kids you bring home leave something small in the bus, and it stays. `cosy`
- [x] One quiet stretch on every trip. `cosy`
- [x] The goodbye: the kid turns round at the door and waves, a window lights up. `cosy`

## 8. How hard it is
- [x] Trips 4 and 5 can be lost again. (PR #43). `difficulty`
- [ ] **Not reached.** Nobody has nothing to do for longer than 15 s from trip 3 on. Holds for everybody but the driver, whose longest stretch is 24 to 34 s, and 54 s on the river of trip 3 (`scripts/bored`)
- [x] The five ideas of 2026-12-25 (sections 3, 4 and 5). `check`, `bold`, `clash`, `drawing`, `ail`

## 9. Before it goes public
- [ ] One branch with everything together, to test before anything is merged: `test/bus-all-together`, PR #66. **All branches are joined there; nobody has played it to the end in Studio.** What to try: [`try-everything.md`](try-everything.md)
- [ ] Pictures from Studio of that branch. **Not complete.** Still missing: the driver's seat, the rows, the school yard
- [x] Settings, keyboard, mouse, touch, gamepad, a calmer camera. `ready`, `lean`, `dash`
- [ ] The owner plays trips 1 to 20 once and says what is wrong
- [ ] Four real players on one real server
- [x] Badges at trips 10, 25, 50 and 100. `badges`
- [ ] Icon, pictures, age questions, name: the owner
- [ ] Decide whether to say that AI helped with the words: the owner
- [ ] The illustrated manual. **Begun**, `manual/index.html`

## For whoever joins the branches
(Joined on `test/bus-all-together`; how each point was solved is in [`decisions-together.md`](decisions-together.md).)
- **Nobody sits on a thing.** Whatever can lie on a seat (big things, the drawing box, bags, blankets, a forgotten mug) answers `blocks` in `openSeats`. If somebody needs the place beside a drawing kid, the kid takes the box onto its lap by itself.
- Fins and ears stay inside every bowl: `tests/bowl.spec.luau` of `feat/bus-kid-models` has to run over all kinds. The cap has no gap above its band (same branch).
- Rolling things begin on trip 10 and the bored kid on trip 11 (`feat/bus-control-panel`, read 2026-12-25). Check that shelves, the teddy, drawing and mess do not begin on the same trips: one new thing per trip.
- Sisters sit together: `SISTER` in `Sim/Trip` is on `feat/bus-keller-family` (Nika, Lana) and on `feat/bus-elfi` (Elfi, Josie). Keep one table with both pairs.
- The lost pencil of `feat/bus-drawing-time` uses `Sim/Loose` of `feat/bus-control-panel`; the bored kid that nobody gave the drawing case is the one that walks to the red button.
- With `feat/bus-card-check` the Buckley farm gets `number = 52`, and drawn houses show their numbers.
- Careless crews finish trips 1 to 5 in 0 % of the runs on `feat/bus-control-panel`. The goal is 10 to 25 %, with careful crews at 75 to 90 %.
- Mess and loose things are two systems on purpose: loose things belong to somebody and go back, mess is wiped away.
- The family is called Kyuti everywhere, never Keller.
- Lana's folded ears have room in her bowl since 2026-12-25 (`feat/bus-keller-family`, 52393f77), measured by `tests/bowl.spec.luau`. Keep that test when joining.
- The seats are those of a private school (the owner, 2026-12-25): `feat/bus-school-seats` replaces `Inside/Benches` with leather chairs and adds a light in the arm to the heating glow. Take its version of `Benches.luau`; keep what others added to `Switches.luau`.

## Revamp of the bus (2026-12-25)
Pictures: `docs/pictures/revamp/`. Drawn, not built.
- **The owner loves the outside of the bus and the driver's corner as they are** (yellow, cream and green, the scalloped hem, chalk drawings, the plaster; blankets, frog, cactus, toy bus). Do not change them.
- **The owner said "whatever makes sense" (2026-12-25) to building the revamp with green seats, the hatch and the toy lever.** They are built right after the combined version. The blimp: **"yes I want a blimp"** (the owner, 2026-12-25). It comes after the revamp. The vehicles are explained in `vehicles.md`.
- *My proposal, accepted:* wood panels with a thin gold line instead of the plain orange wall, cream curtains, a small flat reading light at every window, warm light along the edge of the ceiling that gets warmer when all kids are content, green leather instead of navy.
- **The owner:** the round hatch at the back needs something to do. Today it only opens by itself when a late friend is pulled aboard; nobody can use it. *My proposal:* turn the wheel, open it, throw the rope to a kid who missed the bus. One alone pulls slowly, two pull fast. Fish kids leave through it under water, as `design.md` planned. Left open, wind and rain come in; a fake may open it.
- **The owner does not understand the lever beside the driver, above all the black board.** It switches between driving, boat and submarine. *My proposal:* no board; a low wooden chest with three toys (bus, boat, submarine), the lever points at the one that is on. Until the water comes for the first time a cloth lies over it.
- **The owner asked about the other ships and about a blimp.** *Built:* boat (floats, trips 6 to 10), submarine (seals round the windows, periscope, two screws, fins, trips 11 to 15), wings made of ladders, umbrellas and raincoats (trips 16 to 20). It is always the same bus, so a revamp of the inside shows in all of them. *Not built:* a blimp; no file of the game mentions one. The hot-air balloon in the valley is only scenery.
- *My proposal, only the details are open:* the blimp comes after the wings, from trip 21 on: Lou sews it from raincoats and curtains, the bus hangs under it. Jobs for a crew: feed the burner, let gas out, patch a hole, throw luggage off to rise. Slow and quiet, a place for the kids to look down. Pictures: `blimp-idea.jpg`, `submarine-inside-idea.jpg` (ideas), `submarine-now.jpg` and `submarine-back-now.jpg` (our model as built, the sea around it only drawn).
- **Decided by the owner (2026-12-25): the blimp replaces the wings** on trips 16 to 20. Boat and submarine stay. The sky town, the floating kids and trip 20 stay. From trip 21 on all four come in turn. This replaces the idea of a blimp only from trip 21 on.
- **Decided by the owner (2026-12-25): "Again" starts at the stage the crew was in when it lost,** not at the trip the run began with. Lost on trip 8: again from trip 6. (`Run.act`, topic `again`.)
- **The owner was confused by the flood as "the story".** The game is about bringing kids home, on every trip and in every vehicle. The rising water is only the reason why the way home changes. Say it in this order in the guide and in the game.

## The start of the game (2026-12-25)
Pictures: `docs/pictures/start/`. The stage screen is a drawing with our real bus model, not built.
- **The owner:** "We should improve and revamp the look of this screen", the choice of stages. *My proposal:* five tall pictures fill the whole screen, one town seen five times: dry, flooded, under water, in the sky, all of them. The chosen one opens wide with one plain line and Drive. Locked ones are grey, with a lock and what to finish. The bus in them is our own model, so nothing has to be uploaded.
- **The owner:** "make sure the game loads almost instantly". Measured before in the lab: 12.8 to 14.2 s until the title is ready. The time goes into carving and baking hundreds of meshes at every start. *My plan:* (1) title and buttons at once over a drawn picture, the world is built behind it; (2) only what the first minute shows is built first; (3) look into uploading finished meshes once (`AssetService:CreateAssetAsync` makes a Mesh asset from an EditableMesh), so that nobody carves them again. That needs the owner's account and yes, and it would change the rule "no asset ids".
- **The owner:** the cat on the wall "looks so weird". Rebuilt on `fix/bus-wall-cat`: one smooth body, large round head, no neck, soft ears, dark eyes.
- **The owner asked whether we need a lobby like Animal Hospital.** Roblox gives servers, invites, chat and the transport between servers. The place itself, the groups and sending a group off are ours to build. We have none: today up to four people whom Roblox puts on one server share one bus. *Accepted by the owner ("Sure. Just get this all to the finish line"):* the bus depot, evening, a row of buses with their doors open. A bus is the group: step in, 2 of 4 shows over the door, sit down and it drives off to a server of its own.

## Picture review, to fix after the combined version (2026-12-25)
From [PR #64](https://github.com/Xurify/roblox-game-labs/pull/64), `docs/reviews/2026-12-25-picture-review.md` on its branch. Several pictures were drawn outside Studio or on branches before the merge, so look at each one in the combined version first. `faults`, `bowl`, `portraits`, `houses` and `looks` measure most of them; the look itself is still open.
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Shark parents: upper arms look detached from the shoulders; the mother's hand goes into Bo's cap
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Lana's card portrait shows a brown hare, she is cream with blue overalls. An honest kid would look like a fake
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Lana puts on her bowl: bowl and scarf turn over in front of her face
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Cheek fins of the sharks reach through the glass (the owner: fins stay inside the bowl)
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Two goldfish look nearly the same, two brown hares as well
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Drawing time: floating hedgehog, pencil box goes into the neighbour. Also check it against the new armrest
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Seats: duckling's bag goes through the backrest, hedgehog at the window faces the wall
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Benno stands twice at the farm; the walkie-talkie goes into Nika's scarf; the pilot's arm
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Cap colours that are hard to tell apart: 90/35, 41/84, 58/63
- [ ] *repaired on `fix/bus-picture-faults`, not seen in Studio:* Caps on all kids and cards, and house numbers on all doors, in the one new style

## To the finish line (2026-12-25)
**The owner:** "Just get this all to the finish line without having to constantly ask me. Let me know when things are ready to test finally". So: decide, write it down, go on, and speak up when there is a version to play. Still not without a yes: merging into `main`, publishing, anything on the owner's Roblox account.
Four jobs at the same time, briefs in `docs/briefs/`: `inside-revamp`, `blimp`, `start`, `picture-faults`. Then joined into `test/bus-all-together`, played in the hidden Studio, copied to PLAY.

## Stage screen and endless trips (2026-12-25, 8:40)
**Decided by the owner:** the first drawing of the stage screen is "a great start, but we can make it much much better". On endless shifts in another game: "I kinda like this concept that they do. How can we use and learn from this for our game?"

![Stage screen, second drawing](pictures/start/stage-bus.jpg)
![All of them](pictures/start/stage-all.jpg)

**My proposal, being built** (`briefs/start.md`, `briefs/endless.md`):
- [x] Five pictures of our own town made of our own models: evening light, shadows, reflection. Narrow: the bus comes at you; chosen: it turns and the picture opens. `stages`
- [x] Big trip on every fifth trip for ever (25, 30, 35 ...), taking turns; the next five trips on the board at the depot. `endless`
- [x] Quiet trips between big ones; harder in steps that level off. `endless`
- [x] A person hands over each new tool, no window with text. `endless`
- [x] Stories have a first and a last trip. Nika's family to about 20, then small ones of 3 to 5 trips. `endless`, `stories`
- [x] Best trip on the slip at the end and on the stage screen; a painted number on the bus every ten trips. `endless`, `stages`

Built and tested by simulated crews, not seen in Studio: [decisions-endless.md](decisions-endless.md).

**Already there:** no last trip, one new thing a trip, big storm on every fifth trip, surprises from 21.
**Storm (the owner, 2026-12-25: "Let's do with 1"):**
- [x] The storm is a cloud bear that shows itself bit by bit: weather first, the bear on every fifth trip, inside it at 20. Story and reveal: yes from the owner. Built: [decisions-storm.md](decisions-storm.md). `bear`; the inside at 20 (`client/Storm/Within`) has no spec

**Not taken over:** only more and denser trouble for ever, and starting from the first shift again each time (we have stages).

## Robux, after the first test (2026-12-25)
**Decided by the owner:** a plan now, building later. All four looks go on the list. "Nobody can pay to get up again" no longer holds; Animal Hospital sells it too. It should tie in with the endless trips. Whole plan with prices: [`robux.md`](robux.md).

- [ ] Coats and caps, for good or for one evening
- [ ] Bus looks: paint, horn, dashboard toys
- [ ] Private yard for friends
- [ ] Supporter pass

**My proposal, waiting for the first test:**
- [ ] Up again, help a friend up, everybody up. The free ways stay
- [ ] Keep going, when the storm has caught the bus. Best trip counts only without it
- [ ] Some looks can only be earned, one every ten trips
