# Catalyst Isles — working notes

## Pitch
Element-gauntlet battlegrounds on a floating archipelago. You drop into a live arena with two
gauntlets and fight in 5 s. Spells do little alone; the damage lives in **reactions** between
elements, auras and the ground (water, oil, grass). Shards from fights buy mastery and new
gauntlets; co-op boss raids only break armor through reactions.

## Craft vocabulary (design terms used below)
1. **Aura** — the element a target currently carries; the next element reacts with it.
2. **Primer / detonator** — the spell that lays an aura vs. the spell that cashes it in.
3. **Telegraph** — ground ring that fills before a boss slam lands (1.2 s read window).
4. **Soft lock-on** — nearest enemy in a 70° forward cone within range is auto-targeted.
5. **Hit-stop** — 60 ms freeze + camera shake on reactions, scaled by reaction power.
6. **Assist credit** — every player whose aura fed a reaction shares the kill and shards.
7. **Pity timer** — mutation rolls guarantee a hit after N dry rolls.
8. **Rookie bracket** — first 5 ranked matches use soft bots (slower casts, less HP).
9. **Rubber-banding** — bots ease off a player on a losing streak (aggression scales down).
10. **Armor gate** — raid boss armor only drops to reactions; raw damage does 10 %.
11. **Overnight timer** — forge infusions (8 h) that pay out on next login.
12. **Rotation** — merchant restocks every 2 h from a deterministic seed.

## Architecture
- `src/shared/Sim/ReactionData.luau` — data-only reaction matrix (60 reactions across elements × auras × surfaces).
- `src/shared/Sim/Chemistry.luau` — deterministic chain resolver; data injected.
- Other Sim modules: Progression, Session (pacing/economy sim), Merchant, Mutations, BotBrain,
  Matchmaking, Trading, Schedule (hourly/weekly), Raid, Profile.
- Server: `World`, `Combat`, `Bots`, `Modes` (FFA / ranked / raid / trial / hourly weather boss),
  `Economy`, `PlayerData`, `Clock`, `Net`, `Tester`, `Main.server.luau`.
- Client: `Theme`, `FX`, `Controls`, `HUD`, `Panels`, `TesterPanel` (F2, Studio-only), `Main.client.luau`.

## Termination argument for chains
Each `(reaction id, target)` pair fires at most once per resolution; only reactions enqueue
follow-ups; reactions × targets is finite → the queue drains. Depth cap 6 and step cap 96
are a safety net, and the spec asserts they are never hit for all 6^6 = 46,656 sequences.

## Art direction
- **World:** porcelain islands over a bright sea. Everything is glazed ceramic, tile or gold. The landmark is the
  gold and cobalt orrery on its dome; the white town with blue domes sits behind the arena.
- **Palette:** porcelain `F6F1E6`, cobalt `1F4FA8`, sea `2CB5B8`, bougainvillea `E5438A`, gold `D9A441`, ink `14233F`.
  Elements: fire `FF6A3D`, frost `8FE3FF`, storm `FFE066`, toxic `9BE04A`, wind `C7F5E3`, stone `C99A6B`.
- **Type:** Balthazar for names and big numbers, Nunito for everything read quickly. Nothing under 18 px at 1080p,
  main numbers 36 px and up.
- **Interface:** two flasks joined by the reaction they make. Menus are one glazed slab with tiles slipped under its
  edge. Results are porcelain slates. Being shattered is mended with gold.
- **Motion:** things land, ring and settle. Titles are laid tile by tile. The curtain lifts only on a dressed island.
- **Sound** (`src/client/Audio.luau`, built on `Kit/Sfx`): each element has its own body; every link of a chain climbs
  one step of the scale; the end of a chain is a chord. One Spark holds its breath before the throw.

## The two loops
- **One Spark** (`Sim/Spark.luau`, server and client `OneSpark.luau`): a row of courts, one throw each. Below is how it runs.
- **The isles:** burn the green urn, chain rivals off the cliff, bank at a shrine, read the slate, go again.

## One Spark: a row of courts
- **Loop:** walk in (or press Again) → goal on the wall, "Break 5" → one throw → the chain → goal reached: the next court rises
  → goal missed: the best throw as a pale ghost, the court you reached, "Again". Truth: the ghost. Number: the court. Next: Again.
- **Goals** (`Spark.Stages`): each line says the goal and how many of the 24 throws may reach it. `Spark.court` rolls boards until
  one fits (about 10, never more than 1,500), so a goal is always reachable. After the last line it stays at "Break 12".
- **Tuning:** `tests/spark.spec.luau` plays a random and a thoughtful thrower. `SPARK_FULL=1 lune run tests/run catalyst-isles`
  checks all 40,000 courts instead of 8,000.
- **Rows:** the server rolls a seed. Everyone who starts gets the newest row, and only somebody who has already played it opens
  another (`Spark.nextRow`). A run lives in server memory: walking out and back keeps it, leaving the game does not.
- **Friends:** the player attribute `SparkRun` ("seed:court") says where somebody is. It feeds the tag over their hat and the
  board you see after your own miss (`watch` in the client).
- **Pay:** `Config.Rewards.SparkCourtShards` for each new court, `SparkHourShards` an hour at most. No co-play or relic bonus.
- **Saves:** `spark = { top, runs, paid, since }`. The names from the daily court (`best`, `courts`, `day`) are never read again.
- Sizes: Roblox stops text at 100, so the goal on the wall sits in a frame with a UIScale.

## The Catalyst (both flasks at once)
- `Sim/Catalyst.luau` counts reactions (0.25 s apart at least, rivals at half rate); numbers in `Config.Catalyst`.
- Server: `Combat.pour`, `runPours`, `land`. It pulls for the last 0.3 s, then hits, throws and runs the real chemistry of
  both elements. A pour never fills the dish that made it (`pouring`). Cast remote, slot 0.
- Client: `FX` "pour" and "grand", `Scenery.impact` for the bleached frame, `HUD.grand` owns the callout for 1.6 s.
- Rivals in matches pour at you with a pink circle, and step out of yours (`Bots.warn`). Rookie matches never get one.
- A driver filled the dish in about 19 s of steady fighting in a duel.

## Decisions worth keeping
- The first urns (the Kettle) ignore rivals until the newcomer has thrown. They stand 25 studs ahead of the landing.
- `Modes.toWorld` watches for eight seconds and undoes a jump to the world's origin: under load the engine can drop a fresh character on its default
  spawn after ours.
- Sea arches were tried twice and read as boulders. They are gone.
- Notes that arrive while a menu is open sit in its header, never on its tabs.

## Decisions from the last polish round
- **Title:** the letters stand clear of the orrery, and the first goal waits until the last tile is gone.
- **Plates:** full plate only for the rival you aim at or hit last; the rest get a thin bar, and plates push apart.
- **Ground:** inlay strips, rings and star rays are laid from small cut tiles (`Scenery.inlay`). No big flat triangles. Puddles are bright turquoise.
- **Pale floor, bright magic:** plaza inlay, mosaic and floor textures use washed-out glazes, so only spells and puddles are
  saturated. Oil is a gold film, burning ground is live coals with flames, puddles differ in size and turn. The plaza has 7 oil tiles, down from 16 (`World.baseSurface`).
- **Figures:** the display serif draws 1 like a capital I, so `Theme.figures` swaps any display label with a digit to the bold sans. `Theme.measure` follows the same rule.
- **Ceremonies:** a chip while you fight, the big card after 3 s without damage, one at a time, never inside a duel or raid.
- **Bank card:** one gold button, "One Spark" until you have had a run there this visit, else "Sail on" (E, or D-pad up). A smaller bank a moment later does not replace the card.
- **Calm start** (`Modes.lessonTick`, from the first human play: "what is all this chaos?"): steps 1 to 5, ends with the first bank or after `CALM_SECONDS`. `Combat.sheltered` blocks damage from passing rivals and other players, both ways. First visit: `Config.Bots.FirstVisitRivals`. Lesson lines use the big goal plate and nothing may replace them.
- **Lab pictures leave out AlwaysOnTop billboards** (marker sign, damage numbers). They do show in the game.
- **Newcomer shelter** counts only in the town (`mode == "battle"`). It used to make duel rivals ignore new players.
- **Again** after a solo duel goes straight to the next arena (`Modes.request`, `queue_ranked` on a finished match). With another person in the match it goes through the queue.
- **Roblox chat** lies invisible over the top left and eats mouse clicks. `Screen.chat(false)` while a menu or One Spark is open, on again (and folded) after.
- **Phone menus:** the page shrinks to the slab through `bodyScale`, a UIScale inside `page`. Redraw must never destroy it. The tabs start below Roblox's round buttons.
- **Hourly boss** waits while everyone in the town is still in the first lesson (`bossWelcome`). Someone who never knocks anyone out still meets it after 210 s.
- **Touch dock** sits 50 px up so Roblox's jump button stays free.
- **Load:** ground covers and debris chips are parked and reused; at most about 44 flame tongues and 48 chips live at once.

## Status / next
Playable and checked by drivers on the hidden rig; see REPORT.md for measured numbers. Not checked yet, or weak:
1. Hearing the mix. The rig counts sounds, it cannot judge them.
2. The sounds for dash, hop, hover, forge, vortex, voyage and a won or lost duel have not been triggered by a driver. Mutation, thunder, match start and warnings have.
   Pictures land late on a slow device: always go through `Theme.image` and `Theme.setGlyph`, which drop an answer the label no longer wants.
3. The fights on a phone and with two players. One Spark has had both (iPhone XR profile, two clients).
4. Arena columns and some paving are plainer than the town.
5. How far real people get in One Spark. If most first runs end at court 3, make `Spark.Stages` lines 3 to 5 easier.
6. Below about 20 frames a second the corks of the flasks in a fight fly off and hang in the air (`Flask.step`, the spring is too stiff for a long frame). One Spark passes a shorter step and is not affected.
