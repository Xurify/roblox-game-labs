# Doppel Agents — Prototype Report

## 1. Place File & How to Open

- **Path:** `C:\Users\Stream\Projects\_Roblox\doppel-agents\build\doppel-agents.rbxl` (105 KB)
- **Solo play:** Double-click `doppel-agents.rbxl` → Roblox Studio opens → press **Play (F5)**.
- **Multiplayer (2–4 players):** Studio **Test > Clients and Servers** → pick 2–4 players → **Start**.
- **Mobile viewport:** Studio **Test > Device Emulator** → choose a phone preset (portrait or landscape).

Expected boot lines in Studio Output:
- `[Doppel Agents] server ready (proto-0.1)`
- `[Doppel Agents] client ready (proto-0.1)`

## 2. 60-Second Test Script

1. **0–5 s (Spawn & drop-in):** Press **Play (F5)**. You drop directly into **The Glasshouse** with no queue, wearing a random guest disguise alongside 64 roaming NPCs and 7 bot spies (8 spies total).
2. **5–10 s (Copy look):** Look right next to your spawn — a guest NPC stands nearby. The `ACT` button reads `COPY GUEST`. Tap `ACT` (or `E`): your character adopts that NPC's exact look/hat and a teal toast confirms `Copied GUEST look (+4 XP)`.
3. **10–25 s (Blend & loiter):** Stop moving for 2.5 s. Your character automatically enters loiter autopilot and walks the same room schedule and pace as NPCs with identical procedural limb animation. Move again to reclaim control.
4. **25–40 s (First intel & Rank 2):** Walk to a glowing green/gold terminal (`INTEL +1` / `INTEL +2`) and tap `ACT` (`E`). Wait 2.5 s for the channel bar under `ACT` to fill. You gain Intel, the vault counter increments, and your guaranteed **First Intel Bonus** pushes you to **Rank 2** with a gold toast (`RANK 2 UNLOCKED: Slate Suit outfit`).
5. **40–50 s (Gadgets vs. Loud):** Tap `DECOY` (`2`) to spawn a fading look-alike clone and drop Heat. Tap `LOUD` (`F`) to see the high-risk contrast: NPCs flee, your disguise drops, your silhouette pings red (`AlwaysOnTop` highlight), and nearby ceiling turrets spin up a red laser telegraph before firing.
6. **50–60 s (Safehouse & Tester):** Press `F2` (or tap the purple `F2` button) to open the Studio Tester Panel. Press `Open Main Vault` or `Trigger Gala Night`, and press `HUB` (`Tab`) to inspect Wardrobe, Tailor (2h rotating stock), Decrypt Rack, Bot Fence Trading, Agents, Weekly Case File, Maps, and Shop stubs.

## 3. Retention Hook Checklist

| Hook | Trigger via Tester Panel / UI | Expected Result |
| --- | --- | --- |
| **H1 — Act in ≤ 10 s** | Spawn (Play F5) | Random guest disguise, NPC guaranteed nearby, `COPY GUEST` ready on `ACT` button immediately. |
| **H1 — Win by minute 2** | Hack first ready terminal | First Intel Bonus awards +140 XP / +100 Cred → Rank 2 unlocked (`Slate Suit outfit`). |
| **H1 — No empty queue** | Spawn / `Remove Bot Spy` / `Spawn Bot Spy` | Lobby spawns straight into running heist; bots fill all 8 spy slots. |
| **H2 — Visible session unlock (~75%)** | `End Heist -> Results` | Results overlay displays Cred, XP, Rank, progress % and next unlock (sim median: **69%**). |
| **H2 — Rare disguise mutations** | `Grant Mutated Outfit` (or copy NPC looks) | Server-wide gold/colored toast announcement (`★ <Name> pulled a <Mutation> <Outfit>!`) + saved to Wardrobe + pity counter tracked. |
| **H3 — Overnight Decrypt Rack** | `Grant Encrypted Drive` → `HUB > Rack` → `Time +1 Day` → `COLLECT` | Drive flips from countdown to `READY TO COLLECT!` and pays Cred (+ outfit chance). |
| **H3 — Rotating Tailor merchant (2 h)** | `HUB > Tailor` → note stock → `Time +1 Hour` × 2 | Countdown wraps and rotating 3 plain + 1 mutated offers refresh deterministically. |
| **H3 — Day 4–6 mechanical layer** | `Jump: Day 4 (Map + Moth)` → `HUB > Maps` / `Agents` | **Meridian Observatory** map and **Agent Moth** (20-stud copy range) unlock. |
| **H4 — Outfit trading** | `HUB > Trade` → `TRADE FENCE` → offer non-starter outfit → `LOCK` → `CONFIRM` | Two-step lock & confirm executes atomic swap against the solo Bot Fence (and supports player-to-player trades). |
| **H4 — Hourly Gala Night** | `Trigger Gala Night` | Golden `★ GALA` badge, warm dusk lighting, **88 NPCs**, active **Gala Bonus Vault**, and 3× mutation chance. |
| **H4 — Weekly Case File** | `HUB > Weekly` → `Time +7 Days` | Shows progress toward Saturday 16:00 UTC reset; advancing 7 days rolls a fresh contract. |
| **Persistence / Rejoin** | `Grant +1000 Cred` → `Simulate Leave & Rejoin` | Saves, clears memory profile, reloads with balance intact (`pcall` DataStore + in-memory fallback). |

## 4. Verification Output & Test Counts

Tail of `bash scripts/check.sh`:
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 4779ms (target < 5000ms)
CHECK PASSED
```

Lune suite (`lune run tests/run doppel-agents`):
```text
  [economy] casual d28 rank 22 cred 2171 bases 14 mutated 11 | heavy d14 rank 32 xp 161126/823076 mutated 20/98 | heavy d28 rank 42 cred 2628
  [economy] casual income/day early 1367 late 1987
  [economy] heavy income/day early 6883 late 7375
  [pacing] end-of-session progress median 0.69, 29/41 sessions in 50-95%
  [signature] crowd tick: 80 agents mean 0.006 ms, p95 0.009 ms
  [signature] npc  pauseFraction=0.40 pauseMean=4.07 pauseP50=3.40 pauseP90=7.40 speedMean=9.65 speedP10=8.43 speedP90=10.97
  [signature] spy  pauseFraction=0.42 pauseMean=4.07 pauseP50=3.50 pauseP90=7.40 speedMean=9.60 speedP10=8.36 speedP90=10.91
  [signature] seed 1337 worst gap 4.8% (pauseFraction)
  [signature] seed 2 worst gap 3.0% (pauseMean)
  [signature] seed 5 worst gap 3.0% (pauseMean)
  [signature] control gaps: stand 152%, sprint 116%
tests: 35 passed, 0 failed
```

Signature targets:
- **80 NPCs ≤ 1 ms/tick:** **0.006 ms mean / 0.009 ms p95** (pass).
- **Spy vs NPC distributions within 10%:** **3.0%–4.8% worst gap across 3 seeds**; naive stand/sprint controls fail at **152% / 116%** (pass).

## 5. Self-Score (1–10)

| Axis | Score | Evidence |
| --- | --- | --- |
| First-minute clarity | 8/10 | Instant drop-in with a nearby guest NPC, dynamic `ACT` prompt, color-coded zone door lintels, and guaranteed Rank 2 on first intel. |
| Game feel | 7/10 | Uniform procedural limb cycle, 0.6 s turret laser telegraph, heat/exposure ping highlights, decoy clones, blackout & Gala lighting shifts. |
| Mobile comfort | 8/10 | Every thumb button ≥ 56 px (`ACT` 138×68, `WALK` 72×60, `LOUD` 62×60, gadgets 64×60), responsive `UISizeConstraint` drawer/results/toast. |
| D1 hook | 8/10 | First intel pushes to Rank 2, session pacing median ends at 69% to next unlock, server-wide mutation announcements with pity timer. |
| D7 hook | 8/10 | 6–12 h Decrypt Rack, 2 h rotating Tailor merchant, Day 4 Observatory + Agent Moth, Bot Fence + P2P trading, weekly Case File & hourly Gala Night. |
| Originality | 8/10 | Original IP, maps, rigs, agents (`Quill`/`Lark`/`Moth`), loiter autopilot crowd-blending model, Gala Night bonus vault, and mutation economy. |

## Top 3 Known Gaps

1. **No live Roblox Studio visual playtest yet:** Roblox Studio was not launched, so stair slope collision, camera framing, mobile Emulator thumb spacing, and Lighting brightness still need a human Play (F5) pass.
2. **No audio SFX:** Intentionally omitted asset IDs to guarantee zero Output load errors and obey the primitives-only rule; adding vetted built-in `rbxasset://` clicks/hums would sharpen feedback further.
3. **Minimal first-run world waypoints:** Terminal beacons glow through the room and the `ACT` button updates dynamically, but an on-screen directional arrow toward the nearest ready terminal / vault / extract would improve sightline onboarding on larger phones.
