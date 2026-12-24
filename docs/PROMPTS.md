# Roblox Revamps: build prompts

Each prompt below is the first message of its own `[RBX]` thread (Claude Opus 5.5, high effort, full access). Every thread also follows the shared brief in `CLAUDE.md`, which sets out the sandbox, requirements, retention engine, specs, finish gate and report format. Every prompt opens with the header below, with its own values filled in:

> Build **<Title>**, an original Roblox game that revamps <Steam game>. Folder: `games/<slug>`. Read `CLAUDE.md` first: it is binding. Background research: the <Steam game> sections of `roblox-retention-playbook.md`, `steam-to-roblox-moonshots.md` and `steam-to-roblox-research.md`, wherever they cover it, in `C:\Users\Stream\.t3\scratch\2026-12-16-research-steam-games-that-failed-48c29799\`.

Every prompt closes with: "Do not come back until the CLAUDE.md finish gate is met and your signature spec passes."

---

<!-- inspiration:start -->
## Sources and inspiration

Each game keeps its own `INSPIRATION.md`: the source game with links, what people loved, what held it back, what we kept, what the look borrows from, and the research behind its loop. The shared loop research is in [`docs/design/LOOPS.md`](design/LOOPS.md). The idea hunt began at [Reddit's games page](https://www.reddit.com/games/).

| Game | Started from | Its loop |
|---|---|---|
| [Cloudwright](../games/cloudwright/INSPIRATION.md) | [Worlds Adrift](https://en.wikipedia.org/wiki/Worlds_Adrift) | Lantern trails: Leave one lantern on every voyage. It gathers salvage while you are away, and skippers who pass it add a flame. |
| [Scrap Titans](../games/scrap-titans/INSPIRATION.md) | [Robocraft](https://en.wikipedia.org/wiki/Robocraft) | Autopsy, refit, rematch: See where your mech really broke, fix that with one tap, and fight the same rival to find out if it helped. |
| [Catalyst Isles](../games/catalyst-isles/INSPIRATION.md) | [Spellbreak](https://en.wikipedia.org/wiki/Spellbreak) | One Spark: One throw for each courtyard of urns. Break enough and the next court opens. How many can you reach? |
| [Sandsail Corsairs](../games/sandsail-corsairs/INSPIRATION.md) | [Last Oasis and Marauders](https://store.steampowered.com/app/903950/) | The wreck of your last voyage: Lose your walker and it lies in the sand on your next voyage, with your cargo still in it and the captain who sank you standing guard. |
| [Primal Hunt](../games/primal-hunt/INSPIRATION.md) | [Evolve](https://en.wikipedia.org/wiki/Evolve_(video_game)) | The one that got away: A beast that beats you gets a name, comes back wearing the scars you gave it, and has an empty place waiting on your wall. |
| [Frostline Express](../games/frostline-express/INSPIRATION.md) | [Dread Hunger](https://en.wikipedia.org/wiki/Dread_Hunger) | The case file: At the end you see what the saboteurs really did at each stop, next to what you were doing. The same passengers ride again, each with a tell you can learn. |
| [Prop Panic](../games/prop-panic/INSPIRATION.md) | [Propnight](https://en.wikipedia.org/wiki/Propnight) | The closest shave: A polaroid from the Collector's eyes shows how close he came, and the album has a blank page for every toy you have not hidden as. |
| [Dodgeblitz Arena](../games/dodgeblitz-arena/INSPIRATION.md) | [Knockout City](https://en.wikipedia.org/wiki/Knockout_City) | Call them out: The player who hit you most goes on a poster. Call them out and they walk on across from you next round, first to three. |
| [Chaos Channel](../games/chaos-channel/INSPIRATION.md) | [Darwin Project](https://en.wikipedia.org/wiki/Darwin_Project) | Next time on...: Every episode ends on a trailer for the next one. The audience picks it, and the next show really opens that way. |
| [Anvil Brawl](../games/anvil-brawl/INSPIRATION.md) | [Forge and Fight!](https://store.steampowered.com/app/1066810/) | The Big Bell: A strength tester beside the forge. Swing once, see how high it goes, change one part and swing again. |
| [Doppel Agents](../games/doppel-agents/INSPIRATION.md) | [Deceive Inc.](https://en.wikipedia.org/wiki/Deceive_Inc.) | The unmasking: After the heist, the guests you stood beside take off their masks. The spy who beat you leaves a file with one true habit in it. |

"Why the original failed" in the prompts below is our own reading. The documented reasons, with links, are in the INSPIRATION files.
<!-- inspiration:end -->

---

## 1. [RBX] Worlds Adrift → Cloudwright (`cloudwright`)
**Why the original failed:**
- Slow onboarding.
- Permanent ship loss to griefers.
- Empty servers.
- Expensive persistent-MMO tech.

**Core loop:**
1. Spawn on a starter skiff with a grapple hook, and fly within 60 s.
2. Salvage floating wrecks and islands for parts and cargo.
3. Bank cargo at a sky dock.
4. Upgrade and restyle the ship in the hangar.
5. Push into higher, stormier skies.

**Systems:**
- Walkable moving ships. Players and bots stand, walk and jump on decks while the ship climbs, turns and banks, using ship-local frames. This is the signature tech: solve it properly.
- Modular ships: hull, sails or rotors, engines, cannons and a grapple winch each change handling.
- A Hangar Blueprint that saves on leave.
- Sinking drops only unbanked cargo. Any dock repairs the ship for a small fee.
- Safe starter skies with co-op PvE hunts against sky-whales and leviathans, plus an opt-in Contested Storm Zone for PvP.

**Bots:**
- Crewmates who man cannons and patch hull breaches.
- Rival salvager ships.
- Bazaar traders.

**Retention:**
- Day 4–6 layer: cross the Storm Wall into the Abyssal Isles tier, with new hazards and rarer salvage.
- Hourly Storm Surge.
- Rare salvage mutations, announced to the whole server.
- Player trading at a sky bazaar.

**Signature target (Lune spec):** test the ship-frame math.
- A deck passenger drifts less than 0.5 studs over 10 s while the ship turns at max rate and banks 30°.
- A jump lands within 1 stud of its takeoff point on the deck.

**Monetization stubs:** hangar slots, hull and sail cosmetics, guild docks, an expedition pass.

## 2. [RBX] Robocraft → Scrap Titans (`scrap-titans`)
**Why the original failed:**
- Pay-to-win crates and tiers.
- A confusing economy.
- Disruptive updates.
- Thin matchmaking.

**Core loop:**
1. Pick a starter mech with one tap, and be fighting within 30 s.
2. Earn scrap and blocks.
3. Build and tune your mech on a block grid.
4. Fight again.

**Systems:**
- Block-by-block mechs with localized damage. Shoot off a joint and the disconnected sub-assembly falls away as physics debris. Mass, center of mass, thrust and weapons recompute instantly, based on connectivity to the cockpit.
- A builder with a snap grid, mirror mode and a test range, fully usable on a phone.
- Matchmaking by CPU/Power tier, filled by bots. Power tiers are never pay-locked.
- 8-player PvE Colossus Raids against a giant block boss that sheds parts as you shoot it.
- A Community Blueprint Marketplace: publish a mech, others rent it, and you earn coin royalties. In Studio, bots do the renting, for example "42 players rented your mech overnight".

**Bots:** opponents with sensible mech builds, raid allies and marketplace renters.

**Retention:**
- Day 4–6 layer: logic blocks (timers, sensors) and walker or hover drivetrains.
- An hourly Scrapstorm with double drops.
- Rare block mutations such as "Overclocked".

**Signature target (Lune spec):** after a joint is cut on a 300-block mech:
- the connectivity and mass recompute takes 2 ms or less (benchmarked);
- exactly the disconnected blocks detach.

**Monetization stubs:** blueprint slots, paint jobs, garage bays, a raid pass.

## 3. [RBX] Spellbreak → Catalyst Isles (`catalyst-isles`)
**Why the original failed:**
- A battle royale in a saturated genre.
- A steep skill floor.
- Long queues.
- Nothing to do between matches.

**Core loop:**
1. Drop in with two element gauntlets and fight within 5 s.
2. Chain reactions for kills and loot.
3. Spend shards on mastery and new gauntlets.
4. Run co-op raids.

**Systems:**
- An Elemental Chemistry Engine. Elements (fire, frost, storm, toxic, wind, stone, at minimum) react with each other and with world states (water, oil, grass). Reactions are data-driven. Examples:
  - fire plus a toxic cloud makes a dragonfire blast;
  - wind absorbs fire or lightning into a roaming tornado;
  - frost freezes water into skate paths;
  - Freeze → Shatter → Conduct chains.
- Cross-player combos, with assist credit shared between the players.
- Modes:
  - a drop-in free-for-all in a destructible arena;
  - 1v1, 2v2 and 3v3 ranked;
  - mandatory co-op Elemental Boss Raids, where armor breaks only through reactions.
- Mobile-first aiming: wide AoE cones, ground-targeted zones and soft lock-on. Nothing needs precise aim.
- An archipelago progression map and gauntlet mastery.

**Bots:** duelists and raid allies that set up reactions deliberately.

**Retention:**
- Day 4–6 layer: Awakenings, which add a third element slot.
- Hourly weather bosses.
- Relic trading.
- Rare spell mutations.

**Signature target (Lune spec):**
- A reaction matrix covers every element pair plus world states, with at least 15 reactions, each one tested.
- For any sequence of 6 elements, chain resolution is deterministic and always terminates.

**Monetization stubs:** gauntlet skins, spell trail colors, a raid pass.

## 4. [RBX] Last Oasis + Marauders → Sandsail Corsairs (`sandsail-corsairs`)
**Why the originals failed:**
- PvP dominated by clans.
- Offline raids and wipes.
- Brutal loss.
- Tiny populations.

**Core loop:**
1. Set out on a 12–18 min extraction voyage, solo or with a crew of 2–4, aboard a custom sand-walker or land-sailer crossing a desert sea.
2. Raid derelicts and boss caravans, fight raiders, and board enemies by grapple or breach pod.
3. Extract to your permanent, safe hangar.
4. Upgrade.

**Systems:**
- Walkable moving decks.
- Ship modules: sails, legs, harpoons, cannons.
- Gear-bracketed sectors, with gear caps in rookie sectors.
- Server-authoritative movement and hits.
- Extraction beacons with countdowns.
- Loss is limited to unbanked loot. No offline raids, no wipes, and the hangar is never lost.
- A seasonal leaderboard.

**Bots:** raider crews, caravan escorts, and crewmates for solo players.

**Retention:**
- Day 4–6 layer: deep-desert sectors with sandstorms and a buried-city dungeon.
- An hourly Caravan Convoy.
- Rare loot mutations.
- A crew trading post.

**Signature target (Lune spec):** across 1,000 simulated voyages:
- the median voyage lasts 12–18 min;
- rookies extract 55–75% of the time;
- no voyage ever loses a hangar item.

**Monetization stubs:** hangar bays, sail cosmetics, crew emotes, a voyage pass.

## 5. [RBX] Evolve → Primal Hunt (`primal-hunt`)
**Why the original failed:**
- DLC fragmentation.
- Long, empty matches.
- Endless hunter-vs-monster balance fights.

**Core loop:** 4 hunters (Trapper, Medic, Support, Assault) face 1 monster that evolves from Stage 1 to Stage 3 by eating AI wildlife. Players can play either side, and bots fill every open role.

**Systems:**
- First contact within 45 s, helped by:
  - compact vertical biomes;
  - glowing footprints;
  - startled flocks;
  - Feeding Hotspots.
- Comeback curves:
  - the Stage 1 monster gets fast traversal and stealth bursts;
  - the Stage 3 monster exposes destructible weak-point crystals.
- Wildlife drops buffs that help either side.
- Hunter kit: jetpacks, a dome trap, shields, an orbital strike.
- Monster kit: pounce, breath and burrow, upgraded at each stage.
- A persistent hunting-lodge hub with trophies.
- A 2v8 Chaos Mode.

**Bots:** a full squad of hunters, a monster, and wildlife that flees, herds and fights back.

**Retention:**
- Day 4–6 layer: a second monster species with its own stage tree.
- An hourly Blood Moon, during which stages advance faster.
- Rare monster mutations such as "Volcanic".
- Trophy and cosmetic trading.

**Signature target (Lune spec):** across 1,000 bot-vs-bot matches:
- the monster wins 45–55% of the time;
- the median match lasts 6–9 min;
- first contact comes within 45 s in at least 90% of matches.

**Monetization stubs:** monster skins, hunter cosmetics, trophy displays.

## 6. [RBX] Dread Hunger → Frostline Express (`frostline-express`)
**Why the original failed:**
- Toxic random killing.
- Cheaters.
- A small player base on a premium price.
- 40-minute matches.

**Core loop:** a 10–12 min voyage on a snowbound train through 4 stops, with 90 s of scavenging at each stop.
- A crew of 8, two of whom are secret traitors.
- The crew wins by reaching the last station with the engine running. The traitors win by stopping it.

**Systems:**
- Roles (Engineer, Doctor, Hunter, Cook, Conductor), each with one active ability.
- Coal, food and warmth meters.
- Sabotage: engine, brakes, poisoned food.
- Forensic clues: poison residue, footprints in snow, sabotage alarms.
- A ping wheel ("Suspect X", "Engine sabotaged", "Need coal") so nobody has to type.
- Votes at stations.
- Anti-random-kill rules: killing an innocent disarms you, or tags you as a Mutineer with a bounty.

**Bots:** crew and traitor bots with believable behavior. They do jobs, react to clues, lie when they are traitors and vote on evidence.

**Retention:**
- Day 4–6 layer: a new route with a branching junction and a blizzard.
- An hourly Aurora Night with bonus clues.
- Coat mutations.
- Cosmetic trading.

**Signature target (Lune spec):** across 1,000 simulated games:
- traitors win 40–60% of the time;
- every sabotage leaves at least one discoverable clue;
- the median game lasts 10–12 min.

**Monetization stubs:** coats, lanterns, cabin cosmetics, a season pass.

## 7. [RBX] Propnight → Prop Panic (`prop-panic`)
**Why the original failed:**
- Frustrating killer balance.
- Bugs.
- Matches that dragged.
- Players left after the launch spike.

**Core loop:** 4 props face 1 hunter in a 4-minute round.
- Props complete 5-second mini-objectives. Each one cuts 15 s from the clock and pays coins.
- The hunter must catch every prop before the clock runs out.

**Systems:**
- One tap on the targeted object to "Become Prop", with a camera lock.
- Prop classes: Decoy Dropper, Size Shifter, Smoke Dasher, Spring Bouncer.
- The hunter gets a Heartbeat Radar in the last 60 s.
- Private-server modifiers: Giant Props, 2 Hunters, Tiny Map.
- Maps built in code and packed with objects to disguise as.

**Bots:**
- Bot props choose sensible disguises and move only when unseen.
- A bot hunter checks suspicious props and listens for noise.

**Retention:**
- Day 4–6 layer: a second hunter type and a new map tier.
- An hourly Lights Out event.
- Rare prop forms such as "Golden Teapot".
- Skin trading.

**Signature target (Lune spec):** across 1,000 simulated rounds:
- the props win 45–55% of the time;
- the median round lasts 3–4 min.

**Monetization stubs:** prop skins, hunter cosmetics, emotes.

## 8. [RBX] Knockout City → Dodgeblitz Arena (`dodgeblitz-arena`)
**Why the original failed:**
- The free-to-play switch came too late.
- A thin content pipeline.
- Monetization that didn't fund the servers.

**Core loop:** 3v3 dodgeball brawls in 3-minute rounds, plus an 8-player Chaos free-for-all. Players can:
- throw, catch or parry;
- curve and lob shots;
- dash;
- Ball-Up, turning into a ball a teammate can throw.

**Systems:**
- Auto lock-on targeting.
- Special balls: Bomb, Cage, Gravity, Sniper, Boomerang.
- Client-predicted catches, with a forgiving parry window tuned for 80–150 ms of latency.
- Win-streak auras.
- A rookie bracket filled with bots.

**Bots:** teammates and opponents that pass, catch, fake and Ball-Up.

**Retention:**
- Day 4–6 layer: a ranked unlock and an arena with moving platforms.
- An hourly Ball Frenzy, where only special balls spawn.
- Rare ball mutations.
- A crew system with crew banners.

**Signature target (Lune spec):**
- At 120 ms round-trip time, a catch input 150 ms late still resolves as a catch; one 300 ms late never does.
- Bot-vs-bot rounds end in 3 min ± 30 s.

**Monetization stubs:** ball skins, outfits, crew banners.

## 9. [RBX] Darwin Project → Chaos Channel (`chaos-channel`)
**Why the original failed:**
- A niche survival battle royale.
- A low population.
- A late switch to free-to-play.

**Core loop:** 10 contestants and 1 Show Director in a 5–7 min survival showdown. Action starts within 30 s, thanks to instant loot chests, glowing footprints and a shrinking arena.

**Systems:**
- The Director spends a recharging Chaos Energy budget on global or semi-random events: Low Gravity, Meteor Shower, Sudden Death Zone, Supply Drop, Giant Size.
- Players earn Director priority tokens by playing.
- Eliminated players vote on the next event as spectators.
- Light crafting: bow, axe, traps.

**Bots:** contestants, plus a bot Director whenever no human takes the role.

**Retention:**
- Day 4–6 layer: a new arena biome and Director perks.
- An hourly Prime-Time episode with double rewards.
- Rare outfit mutations.
- Outfit trading.

**Signature target (Lune spec):** across 1,000 simulated matches with a bot Director:
- the median match lasts 5–7 min;
- the Director triggers at least 6 events per match;
- no contestant goes more than 30 s without an encounter.

**Monetization stubs:** outfits, Director stage themes, emotes.

## 10. [RBX] Forge and Fight! → Anvil Brawl (`anvil-brawl`)
**Why the original failed:**
- PvP only.
- Empty queues.
- A builder that was hard to learn.
- Little visibility.

**Core loop:** build a weapon on a snap grid within a Weight/Power budget, then smash things in physics arenas.
- A working rocket hammer takes 45 s to build.
- Arenas: always-on solo and co-op waves, boss battles and PvP.

**Systems:**
- Parts with physical behavior: handles, heads, blades, rockets, springs, chains, magnets.
- Weapons are physics assemblies.
- Blueprint slots.
- Exotic materials with stat mutations.
- Arena waves with bosses.
- Co-op.

**Bots:** wave enemies, bosses and PvP opponents with their own builds.

**Retention:**
- Day 4–6 layer: a new part family and a boss tier.
- An hourly Forge Fever event.
- Blueprint sharing with royalties.

**Signature target (Lune spec):**
- A builder validity checker is consistent across 1,000 random blueprints.
- Every blueprint within budget is buildable and every blueprint over budget is rejected.
- The rocket-hammer preset takes 6 placements or fewer.

**Monetization stubs:** blueprint slots, material skins.

## 11. [RBX] Deceive Inc. → Doppel Agents (`doppel-agents`)
**Why the original failed:**
- A premium price.
- A low player count.
- A steep learning curve.

**Core loop:** 8 spies blend into dense NPC crowds on compact two-floor maps. Each heist lasts 6 minutes:
1. Collect intel.
2. Crack the vault.
3. Extract before a fast countdown runs out.

**Systems:**
- Disguises: copy an NPC's look to get into their zones.
- A suspicion meter.
- Loud weapons trigger high-damage turrets and ping your silhouette.
- Gadgets instead of aiming: tranq dart, tripwire, decoy hologram, EMP.
- NPC crowd AI with schedules.

**Bots:** spy bots that blend in and steal, plus a crowd of 60+ NPCs.

**Retention:**
- Day 4–6 layer: a new map and a new agent.
- An hourly Gala Night with more NPCs and a bonus vault.
- Rare disguise mutations.
- Outfit trading.

**Signature target (Lune spec):**
- Updating 80 NPCs takes 1 ms or less per tick.
- A spy standing still is statistically indistinguishable from NPCs: its speed and pause distributions fall within 10% of theirs.

**Monetization stubs:** agent outfits, gadget skins.

---

## Round 2: distillation prompt (run after the playtests, not launched yet)
> Read REPORT.md and NOTES.md in every `*` game folder, plus my playtest notes: <notes>. Rank the prototypes by playtest evidence and D1/D7 hook strength. For the top pick, harvest only the load-bearing mechanics into a clean production repo:
> - the smallest native code that keeps 80% of the fun;
> - the same specs, re-proven;
> - a launch checklist (publish, DataStore on, analytics events for D1/D7/D28).
>
> List the other prototypes' best mechanics as candidates to transplant.
