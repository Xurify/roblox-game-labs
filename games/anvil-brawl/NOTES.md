# Anvil Brawl: working notes

## Pitch
Snap a weapon together on a 5x6 grid inside a Weight/Power budget, then smash golems, bosses and rival
forgers in physics arenas. Always-on co-op waves with bot allies mean the queue is never empty.

## Why the source failed → our answer
| Failure | Answer |
|---|---|
| PvP only | Wave Pit (solo/co-op, always on), Boss Arena (tiered), Duel Ring (bots fill) |
| Empty queues | Bot allies fill every squad to 3 instantly; duel opponent is a bot after 3 s |
| Hard builder | Tap part → tap glowing socket; ghost guide builds the Rocket Hammer in 4 placements |
| Little visibility | Server-wide mutation shouts, Forge Fever banner, Blueprint Board with royalties |

## Craft Vocabulary
1. **Snap socket**: a grid cell adjacent to the built structure; only sockets glow, so every tap is legal-or-obvious.
2. **Budget bar**: Weight/Power meters that turn red before the player can save an illegal build.
3. **Hit-stop**: 60 ms freeze of the weapon pose + camera kick on a confirmed hit.
4. **Telegraph**: red ground ring 1.1 s before a boss slam; dodge window is the whole ring time.
5. **Wind-up / strike / recovery**: three swing phases; damage resolves at strike, cooldown covers recovery.
6. **Knockback curve**: hammer weight → launch speed; springs multiply it, so builds feel different.
7. **Unbanked loot**: run scrap at risk until a checkpoint (every 5 waves) or Bank & Leave.
8. **Pity timer**: guaranteed rare mutation after 20 tempers without one.
9. **Rubber-banding**: bot allies scale damage down when the human lags behind and up when the squad is losing.
10. **Rookie bracket**: first 5 duels pit you against bots at 80% budget.
11. **Ghost guide**: translucent target cell + highlighted palette part for the next placement.
12. **Royalty trickle**: scrap paid to the author whenever someone (or a bot) equips their shared blueprint.

## Systems map
- `src/shared/Sim/*`: pure logic (Blueprint validator, Assembler, Progression, Combat, Rolls, Events,
  Merchant, BotBrain, Royalty, Profile, Session pacing, Economy sim, Rng).
- `src/server/*`: World build, Data (DataStore + memory fallback), Weapons (physical assembly),
  Arena (waves/boss/duel), Bots, Services (smelter, merchant, events, board), Tester.
- `src/client/*`: HUD, Builder, Menus, FX, Tester panel.

## Status
Complete prototype ready for Studio playtest (`build/anvil-brawl.rbxl`).
- Sim core + 18 Lune specs passing (signature 1,000-blueprint fuzz, pacing, 28-day economy, systems, place smoke).
- Server runtime complete (`World`, `Store`, `Weapons`, `Fighters`, `Arenas`, `Systems`, `Tester`).
- Client runtime complete (`UI`, `Net`, `Fx`, `Hud`, `Forge` with snap-socket glow & ghost guide, tabbed `Menus`, Studio `TesterPanel`, `Input`).
- Verification: `bash scripts/check.sh` passes (format, lint, sourcemap, strict types, build, 18/18 tests) in ~4.0 s.
- See `REPORT.md` for test script, H1–H4 checklist, self-scores, and known gaps.
