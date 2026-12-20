# Primal Hunt — Prototype Report

## 1. Place file & how to run it
- **Absolute path:** `C:\Users\Stream\Projects\_Roblox\primal-hunt\build\primal-hunt.rbxl` (109,901 bytes)
- **Solo play:** Double-click `build\primal-hunt.rbxl` to open in Roblox Studio, then press **Play (F5)**. Check Output for `[Primal Hunt] server ready 0.3.0` and `[Primal Hunt] client ready 0.3.0` with zero errors.
- **Multiplayer:** Studio **Test** tab > **Clients and Servers** (2–4+ players). Bots fill every remaining role instantly; joining players drop in mid-match.
- **Phone / mobile:** Studio **Test** tab > **Device Emulator**. Every action button is at least 56 px for thumb play.

## 2. 60-second test script
1. **0–3 s (Spawn in Emberwood Lodge):** You spawn in the timber lodge facing the glowing hearth firepit, Hunt Gate, Trophy Wall, Workshop Benches, and **Practice Target**. A top-left pill shows `Rank 1`, your daily-streak `Bones` toast fires, and the pulsing bottom button counts down `DEPLOYING IN 3s` alongside `STAY IN LODGE`.
2. **3–8 s (Instant action):** Either tap/press **FIRE** (`LMB`/`F`/`R2`) at the Practice Target to see a tracer beam, 60 ms camera kick, and `-18` gold popup, **or** let auto-deploy drop you straight into the Hunt Arena with 3 bot hunters and 1 monster bot.
3. **8–25 s (Track & fight):** Follow the tall amber **Feeding Hotspot** beam and glowing monster footprints across the compact vertical biome (rock perches for jetpack boost). Aim near the monster — the gold soft lock-on diamond snaps on automatically. Hold **FIRE** to damage its blue armor bar; press **JET** (`Shift`/`L2`) for vertical burst; press **AB1** (`Q`/`X`) for your role ability (`Dome`, `Heal`, `Shield`, or `Guard`).
4. **25–40 s (Test Monster & Stage 3 comeback):** Press **F2** (or tap **TEST** top-right) to open the Studio Tester Panel. Tap **Monster S3** — the monster scales up and sprouts 3 glowing cyan weak-point crystals. Lock onto it (`CRYSTAL LOCK`) and break a crystal to trigger a burst ring, announcement, stagger, and bonus damage through armor.
5. **40–52 s (Test hub progression):** Tap **LODGE** top-right to return to Emberwood Lodge. Open **BENCH**, **SHOP**, **WALL**, **TRADE**, and **WEEK** from the bottom dock (all ≥ 56 px). Use **TEST** to grant `+1000 Bones`, `+Volcanic Trophy`, and jump to `Day 4 (Gloomwing)`.
6. **52–60 s (Test Play as Monster & persistence):** In **GEAR**, pick **PLAY MONSTER** + **Gloomwing**, then tap **DEPLOY HUNT** to stalk 4 bot hunters as the winged predator (`CLAW`, `EAT`, `POUNCE`, `SHRIEK`, `VEIL`/`EVOLVE`). Return via **LODGE** and hit **Sim Leave + Rejoin** in **TEST** to confirm your Bones, rank, and trophies reload cleanly.

## 3. Retention hook checklist (H1–H4 via Tester Panel `F2` / `TEST`)

| Hook | System | Tester Panel Trigger | Expected Result |
| --- | --- | --- | --- |
| **H1 (< 60 s)** | First action ≤ 10 s | Spawn fresh (auto) or tap **FIRE** at Practice Target | Tracer, camera kick, `-18` popup; auto-deploy countdown launches hunt in 3 s |
| **H1 (< 60 s)** | Guaranteed win ≤ 2 min | Let auto-deploy land & shoot monster | `First blood` announcement & `Beast marked` micro-win XP credit |
| **H1 (< 60 s)** | Never an empty queue | Tap **+Bot Hunter** / **-Bot Hunter** in match | Bots fill empty slots immediately; squad strip updates live |
| **H2 (Day 1)** | 18 min+ pacing & ~75% unlock bar | Verified by `pacing.spec.luau` (60 sessions) | First action ≤ 3 s, first reward ≤ 1 s, longest gap 29 s, median end progress 74% |
| **H2 (Day 1)** | Rare mutation roll + server callout | Tap **+Volcanic Trophy** | Server-wide amber announcement banner + glowing trophy added to **WALL** |
| **H2 (Day 1)** | Native phone + PC controls | Switch to **Device Emulator** | All buttons ≥ 56 px, soft lock-on reticle works without precise aiming |
| **H3 (Day 7)** | Overnight workshop curing timers | Start a bench in **BENCH** → tap **+1 Hour** / **+1 Day** / **Finish Benches** | Bench flips to `READY! Claim`, physical lodge bench glows green, claiming grants Bones + XP + mutation chance |
| **H3 (Day 7)** | 2-hour rotating merchant | Open **SHOP** → tap **+1 Hour** twice | Merchant countdown ticks & stock rotates deterministically |
| **H3 (Day 7)** | Co-play bonus | Test > Clients and Servers (2+ players) | `Economy.coPlayMult` boosts XP/Bones up to +60% |
| **H3 (Day 7)** | Day 4–6 new mechanical layer | Open **GEAR** (locked) → tap **Day 4 (Gloomwing)** | Gloomwing unlocks with distinct stats, glide pounce, shriek, and veil |
| **H4 (Day 28+)** | Atomic Trophy/Cosmetic Trading | Open **TRADE** → tap **Rank 4 (Trade)** → **SWAP** | Swaps trophy atomically for cosmetic or Glacial Gloomwing Pelt (solo Lodge Trader fallback included) |
| **H4 (Day 28+)** | Hourly world events | Tap **Blood Moon** / **Stampede** / **Chaos Next** | Blood Moon shifts lighting/atmosphere crimson (faster evo, 3× mutation odds); Stampede spawns 10 extra wildlife; Chaos launches 2v8 |
| **H4 (Day 28+)** | Weekly contract + Infusion sink | Open **WEEK** / **WALL** → **+1000 Bones** → **INFUSE 300 B** | 3 weekly tasks + featured mutation tracked; Infusion re-rolls trophy mutations as endless Bones sink |
| **Persistence** | Safe DataStore + in-memory fallback | Tap **Sim Leave + Rejoin (Save/Reset/Load)** | Profile saves, reloads, and pushes toast with zero Studio Output errors |

## 4. `scripts/check.sh` output & test counts

```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 18625ms (target < 5000ms)
CHECK PASSED
=== TEST SUMMARY ===
  economy casual: day14 rank 16 (17 cosmetics left), day28 rank 22, 599 Bones, 7 cosmetics left
  economy heavy: day14 rank 29 (10 cosmetics left), day28 rank 39, 667 Bones, 2 cosmetics left
  pacing: 60 sessions, first action <= 3s, first reward <= 1s, longest gap 29s, median end progress 74%
  signature: 1000 matches, monster win 52.6%, median 407s (p10 310, p90 506), contact<=45s 98.8%
tests: 34 passed, 0 failed
```

Spec files verified: `engine.spec.luau`, `economy.spec.luau`, `pacing.spec.luau`, `place.spec.luau`, `signature.spec.luau`, `systems.spec.luau`.

## 5. Self-score (1–10)
- **First-minute clarity — 8/10:** Emberwood Lodge Practice Target, pulsing 3 s auto-deploy (`STAY IN LODGE`), and glowing Hotspot beams guide players without tutorial walls.
- **Game feel — 7/10:** Soft lock-on reticle, tracer beams, 60 ms camera kick, floating popups, Dome/Orbital ground telegraphs, and Stage 3 crystal shatter bursts all work; no audio yet.
- **Mobile comfort — 8/10:** All buttons ≥ 56 px (combat cluster 64–78 px), soft lock-on removes thumb-aim frustration, and compact HUD avoids covering the center viewport.
- **D1 hook — 9/10:** Pacing spec verifies first action ≤ 3 s, first reward ≤ 1 s, longest gap 29 s, and 74% median progress toward the next unlock after 18 min, plus glowing mutation rolls.
- **D7 hook — 8/10:** Overnight benches, 2 h merchant, daily streaks, Day-4 Gloomwing unlock, and Infusion sink all verify in 28-day economy spec with no inflation or dead content ceiling.
- **Originality — 8/10:** Original IP throughout (Emberwood Lodge, Bones, Snarer/Mender/Warden/Striker, Thornmaw/Gloomwing, Mossbuck/Bristleboar/Skitterwing, Power Beacon).

## Top 3 known gaps
1. **No procedural/built-in audio:** Combat hits, roars, jetpack bursts, and Blood Moon cues are visual only (zero `Sound` instances wired yet).
2. **Rigid bot/monster animation:** Rigs pivot and scale cleanly (with crystal hide/reveal and particle auras), but lack procedural leg walk/wing-flap/attack swing tweens.
3. **Solo Lodge Trader fallback only in UI:** `Trade.execute` supports atomic player-to-player swaps in `src/shared/Sim/Trade.luau`, while the live UI button currently targets the Lodge Trader NPC so solo Studio players can test trading immediately.
