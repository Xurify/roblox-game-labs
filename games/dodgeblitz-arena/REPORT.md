# Dodgeblitz Arena — Build Report

## 1. Place File & How to Open It
- **Absolute path:** `C:\Users\Stream\Projects\_Roblox\dodgeblitz-arena\build\dodgeblitz-arena.rbxl`
- **Solo play:** Double-click `build\dodgeblitz-arena.rbxl` → Roblox Studio → press **Play (F5)**.
- **Multiplayer:** **Test > Clients and Servers** (2–4 players).
- **Mobile check:** **Test > Device Emulator** (pick a landscape phone preset; action buttons are ≥ 56 px).

## 2. 60-Second Test Script
1. **0–5 s (Boot):** Press **Play (F5)**. Output prints `[Dodgeblitz Arena] server ready (0.1.0)` and `[Dodgeblitz Arena] client ready (0.1.0)` with zero errors. You spawn in the neon Hub Plaza surrounded by stalls (Bazaar, Vault, Trade, Crews, Locker, Quests) and bot crews.
2. **5–10 s (First action):** Intermission starts at 4 s and drops you into a 3v3 **Warmup** round in **Neon Yard** holding a Dodgeball. The nearest rival bot glows with a gold/red **auto lock-on highlight**. Press **Left-click / `E` / THROW** to curve a shot straight at them.
3. **10–25 s (Core moves):** Press **Q** to cycle `STRAIGHT / CURVE L / CURVE R / LOB`, **LeftShift / DASH** to dodge with blue burst i-frames, **R / FAKE** to bait a bot's catch, **C / BALL UP** to curl into a Cannonball (an empty-handed ally bot scoops and throws you), and **Right-click / `F` / CATCH** when you see `INCOMING!` to trigger a catch or parry.
4. **25–45 s (Specials & win):** Special balls (Fuse Bomb, Snare Cage, Grav Well, Rail Sniper, Boomerang) spawn on neon pads. Rookie bots go easy when your team is behind, so the Warmup ends with **BLUE TEAM WINS!** well before 2 minutes, awarding Sparks, XP, a Lockbox, and progress on the top-left **Next Unlock** bar.
5. **45–60 s (Meta & Tester):** Press **F2** (or tap **TEST (F2)**) to open the Studio Tester Panel and try **Force Frenzy**, **Spawn Mut. Ball**, **Stage: Day 5 → Play Skyway**, and **Leave+Rejoin**.

## 3. Retention Hook Checklist
| Hook | How to trigger (Tester Panel / UI) | Expected result |
| --- | --- | --- |
| **H1: First 60 s** | Fresh Play (F5), or **Stage: Rookie** → **Play Warmup** | Live match starts in ~4 s with 5 bots; player spawns holding a ball with auto lock-on; guaranteed Warmup win before 2 min. |
| **H2: Day 1 (Next Unlock & Session)** | Top-left HUD card; **+500 XP** / **Play 3v3 Yard** | Always-visible progress bar toward next unlock; 18-min sim ends with 65–85% toward the next unlock and 3+ unlocks crossed. |
| **H2: Rare Mutations & Pity** | **Spawn Mut. Ball** or **Grant Mutation** | Server-wide announcement; mutated glowing ball added to Vault (`HUB MENU > VAULT`) with bonus Sparks. Pity guarantees one by spawn 80. |
| **H2: Win-Streak Auras** | **+1 Win Streak** (2, 3, 5, 8) | Particle aura appears on avatar (Spark / Blaze / Storm / Mythic) and updates on top-left HUD line. |
| **H3: Overnight Lockboxes** | **Grant Rare Box** → **HUB MENU > VAULT** → **+1 Hour** | Real-time countdown ticks offline; becomes **READY! OPEN** (or **RUSH** with Sparks before ready). |
| **H3: 2h Rotating Merchant** | **HUB MENU > BAZAAR** → **+1 Hour** (twice) | Server announcement that Bazaar stock refreshed; 4 deterministic offers rotate with 25% discount on slot 1. |
| **H3: Co-play / Crew Bonus** | **HUB MENU > CREWS** → join/create crew (250 S) | Crew tag `[TAG]` + banner on character back; +10% solo crew bonus, +25% squad co-play bonus. |
| **H3: Day 4–6 Layer** | **Stage: Day 4** / **Stage: Day 5** → **Play Skyway** | Ranked toggle unlocks in **LOCKER** (Day 4 + Lv 5); **Skyway** moving `PrismaticConstraint` platforms over void unlock (Day 5). |
| **H4: Player Trading & Bot Bids** | **HUB MENU > TRADE** / **VAULT > SELL BID** | P2P vault/Sparks trade (5% Sparks sink) or instant solo bot bid sale from Vault. |
| **H4: Hourly World Events** | **Force Frenzy** / **Force Surge** / **Clear Event** | Event pill + server announcement; Ball Frenzy spawns only special balls with 2x rewards; Mutation Surge boosts mutation odds ~13x. |
| **H4: Weekly Remix & Goal** | **+7 Days** → **HUB MENU > QUESTS** | Remix rotates weekly (Giant Ball, Low-Grav, Boomerang, Mutation) and weekly catch chest resets. |
| **Persistence (Leave + Rejoin)** | **+500 Sparks** → **Leave+Rejoin** | Profile saves to memory/DataStore (`pcall`), clears local table, reloads Sparks/XP/vault/crew intact. |
| **Monetization Stubs** | **HUB MENU > BAZAAR** → green **R$** button | Unlocks cosmetic only (no power) with `[Studio stub]` toast. |

## 4. `check.sh` & Test Counts
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 3081ms (target < 5000ms)
CHECK PASSED
```
Lune specs (`lune run tests/run dodgeblitz-arena`):
```text
    casual day 28: level 26, 2 items left, next Prestige Star I
    heavy day 28: level 46, done day nil
tests: 38 passed, 0 failed
```
Signature targets verified in `tests/signature.spec.luau`:
- At 120 ms RTT, a catch pressed 150 ms late resolves as a catch (`Catch.simulateNetworked`).
- At 120 ms RTT (and 0–1 s RTT), a catch pressed 300 ms late never catches even with a lying client clock.
- Bot-vs-bot 3v3 (36 seeds) and 8-player Scramble (12 seeds) rounds end in 180 s ± 30 s.
- Warmup rounds (20 seeds) always hand Team A a win in ≤ 120 s.

## 5. Self-Score (1–10)
- **First-minute clarity:** **8/10** — 4 s intermission, player spawns holding a ball with glowing auto lock-on, `INCOMING!` callout, and guaranteed warmup win.
- **Game feel:** **8/10** — Deterministic Bézier ghost balls with trails, 60 ms hit-stop, camera shake, parry return boost, Cannonball curling, and procedural bot animation.
- **Mobile comfort:** **7/10** — Every combat button is ≥ 56 px (Throw 82×82, Catch 78×78) and top HUD bars use `UISizeConstraint`; narrow portrait phones still feel tight.
- **D1 hook:** **9/10** — Always-visible next-unlock bar, 18-min pacing verified (65–85%), rookie bracket protection, streak auras, rare mutations with pity timer.
- **D7 hook:** **8/10** — Timed Lockboxes, 2h rotating Bazaar, Day 4 Ranked + Day 5 Skyway moving-platform arena, crews with custom banners, weekly remixes.
- **Originality:** **8/10** — Original Dodgeblitz IP (Cannonball, Scramble, Fuse Bomb, Snare Cage, Grav Well, Rail Sniper, Boomerang, Sparks, Bazaar, Neon Yard & Skyway).

### Top 3 Known Gaps
1. **No in-Studio live playtest yet:** All checks ran headless (`luau-lsp --strict`, `selene`, `stylua`, `rojo build`, Lune); physics tuning on Skyway moving platforms and real-player camera feel should be checked once in Studio.
2. **Procedural audio not added:** No built-in sound cues (`Sound` instances) yet for throws, perfect catches, parries, fuse ticking, or KOs.
3. **Portrait mobile HUD:** Top-center score bar, top-left unlock card, and top-right menu buttons fit landscape phones comfortably but can crowd on very narrow portrait viewports (< 520 px wide).
