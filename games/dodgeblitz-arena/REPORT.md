# Dodgeblitz Arena — Build Report

## 1. Place File & How to Open It
- **Absolute path:** `C:\Users\Stream\Projects\_Roblox\dodgeblitz-arena\build\dodgeblitz-arena.rbxl`
- **Solo play:** Double-click `build\dodgeblitz-arena.rbxl` → Roblox Studio → press **Play (F5)**.
- **Multiplayer:** **Test > Clients and Servers** (2–4 players).
- **Mobile check:** **Test > Device Emulator** (pick a landscape phone preset; action buttons are ≥ 56 px).

## 2. 60-Second Test Script
1. **Title:** press **Play (F5)**. A coral curtain with the logo covers loading. Press **Space**, click or tap. You are on the court holding a ball, with a warmup round running.
2. **Throw:** hold the left mouse button (or THROW) and let go. The locked rival wears a bracket. A hit freezes for a beat, bursts, and the crowd roars.
3. **Catch:** press **F** (or CATCH) when the ring closes. Throw it straight back within 2 s to start a rally: the count rides over the ball.
4. **Result:** the poster says what happened, who got you most, and your number. Press **Space** on the one big button, for example **CALL OUT JUNO**.
5. **Versus:** your rival walks out, the poster slams in, and you are playing again within 4 s. The feud score is painted on the wall.
6. **Skip the wait:** press **F2** for the Tester Panel. CALL THEM OUT and rally buttons force these cases; TIME has +1 hour, +1 day, +7 days and Rejoin.

## 3. Retention Hook Checklist
| Hook | How to trigger (Tester Panel / UI) | Expected result |
| --- | --- | --- |
| **H1: First 60 s** | Fresh Play (F5), or **Stage: Rookie** → **Play Warmup** | Live match starts in ~4 s with 5 bots; player spawns holding a ball with auto lock-on; guaranteed Warmup win before 2 min. |
| **H2: Day 1 (Next Unlock & Session)** | Top-left HUD card; **+500 XP** / **Play 3v3 Yard** | Always-visible progress bar toward next unlock; 18-min sim ends with 65–85% toward the next unlock and 3+ unlocks crossed. |
| **H2: Rare Mutations & Pity** | **Spawn Mut. Ball** or **Grant Mutation** | Server-wide announcement; mutated glowing ball added to Vault (`HUB MENU > VAULT`) with bonus Sparks. Pity guarantees one by spawn 80. |
| **Loop: Call them out** | Finish a round, or the CALL THEM OUT buttons | Poster names your rival; one press starts the versus round; first to three wins earns a ball sticker. |
| **H2: Win-Streak Auras** | **+1 Win Streak** (2, 3, 5, 8) | Particle aura appears on avatar (Spark / Blaze / Storm / Mythic) and updates on top-left HUD line. |
| **H3: Overnight Lockboxes** | **Grant Rare Box** → **CLUBHOUSE > VAULT** → **+1 Hour** | Real-time countdown ticks offline; becomes **READY! OPEN** (or **RUSH** with Sparks before ready). |
| **H3: 2h Rotating Merchant** | **CLUBHOUSE > BAZAAR** → **+1 Hour** (twice) | Server announcement that Bazaar stock refreshed; 4 deterministic offers rotate with 25% discount on slot 1. |
| **H3: Co-play / Crew Bonus** | **CLUBHOUSE > CREWS** → join/create crew (250 S) | Crew tag `[TAG]` + banner on character back; +10% solo crew bonus, +25% squad co-play bonus. |
| **H3: Day 4–6 Layer** | **Stage: Day 4** / **Stage: Day 5** → **Play Skyway** | Ranked toggle unlocks in **LOCKER** (Day 4 + Lv 5); **Skyway** moving `PrismaticConstraint` platforms over void unlock (Day 5). |
| **H4: Player Trading & Bot Bids** | **CLUBHOUSE > TRADE** / **VAULT > SELL BID** | P2P vault/Sparks trade (5% Sparks sink) or instant solo bot bid sale from Vault. |
| **H4: Hourly World Events** | **Force Frenzy** / **Force Surge** / **Clear Event** | Event pill + server announcement; Ball Frenzy spawns only special balls with 2x rewards; Mutation Surge boosts mutation odds ~13x. |
| **H4: Weekly Remix & Goal** | **+7 Days** → **CLUBHOUSE > QUESTS** | Remix rotates weekly (Giant Ball, Low-Grav, Boomerang, Mutation) and weekly catch chest resets. |
| **Persistence (Leave + Rejoin)** | **+500 Sparks** → **Leave+Rejoin** | Profile saves to memory/DataStore (`pcall`), clears local table, reloads Sparks/XP/vault/crew intact. |
| **Monetization Stubs** | **CLUBHOUSE > BAZAAR** → green **R$** button | Unlocks cosmetic only (no power) with `[Studio stub]` toast. |

## 4. `check.sh` & Test Counts
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 10286ms (target < 5000ms; the machine was shared)
CHECK PASSED
```
Lune specs (`lune run tests/run dodgeblitz-arena`):
```text
    casual day 28: level 26, 2 items left, next Prestige Star I
    heavy day 28: level 46, done day nil
tests: 47 passed, 0 failed
```
Signature targets verified in `tests/signature.spec.luau`:
- At 120 ms RTT, a catch pressed 150 ms late resolves as a catch (`Catch.simulateNetworked`).
- At 120 ms RTT (and 0–1 s RTT), a catch pressed 300 ms late never catches even with a lying client clock.
- Bot-vs-bot 3v3 (36 seeds) and 8-player Scramble (12 seeds) rounds end in 180 s ± 30 s.
- Warmup rounds (20 seeds) always hand Team A a win in ≤ 120 s.

`tests/place.spec.luau` was narrowed: the lead's `Sfx` script may hold the bare `rbxassetid://` prefix. Any real asset id still fails, and the sound sheet must stay at 0.

Measured in the Studio rig (real input, one player and bots):
- Two full rounds played with real key and mouse input (240 s, 97 throws, 56 fps, no script errors). The results screen matched the server each time: 6-0 with 5 KOs, then 20-14 with 14 KOs.
- First throw 1.4 to 1.7 s after pressing start. From pressing Space on the results screen to playing again: 3.4 to 3.5 s.
- 27 different sound cues fired in a 48 s round, 60 to 61 fps.
- Later desktop and iPhone XR runs had no script errors and showed the rally count, results and versus card. With about ten Studios sharing the machine they ran at 24 to 26 fps in play, and the first throw came 3.4 to 3.8 s after play started.
- The phone run showed the coach strip covering the throw button. It was moved, and a second phone run showed it clear of the buttons.

## 5. Self-Score (1–10)

Independent tester, 2026-12-23: **8.9 / 10**, given before the last round of fixes. The table below is the builder's own view.
- **First-minute clarity: 8.** First throw 1.4 to 1.7 s after pressing start; one instruction on screen at a time.
- **Game feel: 8.** Hit-stop, bursts, heated rallies and a crowd that reacts; the close-up trail still looks blocky.
- **Mobile comfort: 6.** Buttons are at least 56 px, but no human has played it on a phone.
- **D1 hook: 8.** The feud gives round two a reason; 18-minute pacing holds in the spec.
- **D7 hook: 7.** Boxes, a 2 h merchant and day 4 to 5 unlocks, checked in specs only.
- **Originality: 8.** Its own look, moves and feud loop.

### Top 3 Known Gaps
1. **Nobody has listened to the sound.** The play log shows the cues firing; the mix is unjudged.
2. **A whole feud was not played by hand.** Two rounds were won with real input; the third win and the sticker were only covered by specs and the Tester.
3. **Phone and multiplayer need people.** The phone run used simulated input, not thumbs. The Roblox thumbstick and jump button still show behind the results poster. Two players were not tested on the last code.
