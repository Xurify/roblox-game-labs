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

## Status
Complete and verified. All 6 check.sh stages pass (format, lint, sourcemap, strict types, rojo build, 84/84 Lune tests). Ready for Studio playtesting via `build/catalyst-isles.rbxl`.
