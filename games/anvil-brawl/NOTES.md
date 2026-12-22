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
4. **Telegraph**: a filled hot pink disc before a boss slam; a white ring closes on its middle and the blow lands when it gets there. Nothing else in the game is that pink, and the floor seams go dark while a boss is up.
5. **Wind-up / strike / recovery**: three swing phases; damage resolves at strike, cooldown covers recovery.
6. **Knockback curve**: hammer weight → launch speed; springs multiply it, so builds feel different.
7. **Unbanked loot**: run scrap at risk until a checkpoint (every 5 waves) or Bank & Leave.
8. **Pity timer**: guaranteed rare mutation after 20 tempers without one.
9. **The finishing is yours**: allies hurt a golem freely but stop short of the last blow once they have taken about half of the wave (`Combat.allyBlow`).
10. **Rookie bracket**: first 5 duels pit you against bots at 80% budget.
11. **Ghost guide**: translucent target cell + highlighted palette part for the next placement.
12. **Royalty trickle**: scrap paid to the author whenever someone (or a bot) equips their shared blueprint.

## Systems map
- `src/shared/Sim/*`: pure rules (Blueprint, Assembler, Progression, Combat, Rolls, Events, Merchant, BotBrain, Royalty,
  Profile, bell and round results, pacing and economy sims).
- `src/server/*`: Arenas (pit, boss, duel, results), Bell, Fighters, Weapons, Systems, Store, Tester.
- `src/client/*`: Title, Hud, Forge, Menus, Result + RoundEnd (plaques), BigBell, Fx, Sound, Art, Kit (shared, do not edit Sfx or SoundSheet).

## Loop: the Big Bell and the plaques
- **Trigger**: death, cash out, a duel's last blow, a swing at the bell, or coming back after time away.
- **Question**: was it my build or my hands?
- **Truth**: the server's own tally. Pit: what hurt you most and for how much, clamped to health really lost. Duel: whose
  damage and swing time were better. Bell: metres per part and metres lost to timing.
- **Number**: wave reached, bout score, metres. Bests are saved in the profile with defaults for old saves.
- **Next thing**: wave N+1 and its pay, the next bout and its pay, the next name on the slate.
- **Exit**: `E` goes again, the second button leaves. No streaks, no guilt, nothing for sale, bots are called bot smiths.
- Tester panel: Good swing, Late swing, Away 8 h, Fall in pit, Win duel, Lose duel.

## Sound
`src/client/Sound.luau` defines every cue on top of `Kit/Sfx`. Place is stone, material is struck iron.
- Launch charge is a held rising loop; the slam ducks the room before it lands, then rings a chord. Weak charge, weak sound.
- Hits in a combo step up in pitch. A full ring of the bell tolls for the arena and quiets the rest.
- Work song: low drone plus a three-note choir answer every four bars. Intensity 0 hub, 0.55 pit, 1 boss.

## Decisions
- A rookie's first five duel rivals never swing much harder than the player's own weapon (`Arenas.startDuel`).
- The pit hunts you: one foe in wave 1, two in waves 2 and 3, three from wave 4 always go for a player (`Combat.hunters`), and from wave 4 they bite 1.75 times harder. Standing still is a choice you pay for.
- Allies keep about 6 studs from the player and come at a foe from its far side.
- After each lost duel the first rival rests longer between blows (up to 2.2 times), until the first win.
- The guided first visit to the pit (two waves or fewer) is not stored as a best. The first real plaque says "Your first mark. Now beat it".
- The Big Bell's scale was cut so that a good swing with a first-session weapon can ring it: the spec asks for that now.
- Fighters separate by value: you light with a cyan ring, allies dark with a sash, bosses pale. Bodies and lanterns near the lens turn to glass.
- The exit pad no longer ends a duel you are standing in.
- Overkill never shows as damage: the tally is clamped before `TakeDamage`.

## Status
`bash scripts/check.sh` passes with 30 specs. `REPORT.md` has the test script and the measured numbers.
Next: a quiet-machine frame rate check of the boss wave, then tuning of waves 3 to 6 with real players.
