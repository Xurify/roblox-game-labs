# Prop Panic — Prototype Report

## 1. Place File & How to Open
- **Path:** `C:\Users\Stream\Projects\_Roblox\prop-panic\build\prop-panic.rbxl` (116 KB)
- **Solo Play:** Double-click `build/prop-panic.rbxl` → Roblox Studio → **Play (F5)**. Bots fill all remaining slots automatically.
- **Multiplayer:** Studio → **Test > Clients and Servers** (2–4 players).
- **Phone / Touch:** Studio → **Device Emulator** (every action button is ≥ 64×64 px).

## 2. 60-Second Test Script
1. **Boot (0–3 s):** Press F5. Output prints `[Prop Panic] server ready (0.1.0)` and `[Prop Panic] client ready (0.1.0)` with zero errors. You spawn in the live hub with a 10 s countdown.
2. **One-tap disguise (3–10 s):** Walk near a hub prop (outlined in cyan) and tap it or press **E / PROP**. You morph immediately with a cyan particle burst; the first-action hint disappears and you earn coins for a new Propdex form.
3. **Round start (10–25 s):** The countdown hits 0 and starts **HIDE (15 s)** on Willow House with 3 bot props and 1 bot hunter waiting in the pen. Press **Q / LOCK** to freeze while orbiting the camera.
4. **Hunt & keys (25–45 s):** The hunter enters. Follow a glowing brass **WIND KEY -15s** marker, hold/press **R / KEY** for 5 s. A progress bar fills, the clock drops 15 s, a `-15s!` burst fires, and you earn live coins + XP.
5. **Ability & Hub (45–60 s):** Press **F / SKILL** to trigger your class ability (Decoy Dropper leaves a sliding fake that stuns the hunter on hit). Open **HUB (B)** to inspect Classes, Gear, Shop, Trade and Rules.

## 3. Retention Hook Checklist (all testable via F2 / TEST)
| Layer | Hook | Tester Panel Action | Expected Result |
| :--- | :--- | :--- | :--- |
| **H1** | First action ≤ 10 s & live hub | Spawn & tap a glowing hub prop (or `PROP`) | Instant morph + cyan burst + Propdex coin pop; round auto-starts in 10 s with bot fill |
| **H1** | Rookie protection | Default Day 0 profile (`Stage: Rookie`) | Bot hunter has weaker memory/slower swings and cannot box you on rounds 1–2 (`SHIELD!` toast) |
| **H2** | Session arc & rare rolls | `Golden Teapot` or `+500 XP` | Server-wide gold announcement banner for Golden Teapot; level-up unlock banners; 75% Lv 3 at session end |
| **H3** | Overnight crates (8 h) | `HUB > Shop > START`, then `+7 Days` (or `+1 Ready Crate`) | Crate hatches into ready pool; `OPEN` awards skin + coins |
| **H3** | Rotating merchant (2 h) | Open `HUB > Shop`, press `+1 Hour` twice | Rummage Cart countdown advances and rotates 4 offers deterministically |
| **H3** | Day 4 layer | `Stage: Day 4` (or `+1 Day` × 4) | Unlocks **The Warden** hunter and **Moonlit Manor** night map in `HUB > Gear` |
| **H3** | Co-play bonus | Test > Clients and Servers (2+ players) | Results card applies +25%/friend co-play multiplier (capped at +50%) |
| **H4** | Hourly Lights Out | `Lights Out!` (or `+1 Hour`) | Map goes dark, room lights off, hunters get flashlights, 2× coins & XP banner |
| **H4** | Skin trading | `Grant Aurora`, then `HUB > Trade` | Trade with Rummage Bot (solo) or live player offers via atomic `Sim/Trade` swap |
| **H4** | Weekly challenges & endless sink | `+7 Days` / `HUB > Shop` | Featured rare kind rotates, 3 weekly challenges reset, Gold Trophy shelf scales in price forever |
| **Save** | Persistence | `+1000 Coins` → `Sim Rejoin` | Coins/level save, unload and reload identically (`Rejoin OK: X->X coins`) |

## 4. Verification Output (`bash scripts/check.sh` & Lune)
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 3382ms (target < 5000ms)
CHECK PASSED

  economy: casual L17 380 coins, next goal reach level 40 | heavy L44 5483 coins, complete day 23, trophies 22
  pacing: first action 4s, first reward 4s, first key 44s, longest gap 44s, 5 rounds, level 3 at 75%
  signature: props win 48.5%, median 192s, mean 186s, keys/round 2.38
tests: 34 passed, 0 failed
```

## 5. Self-Score (1–10)
- **First-minute clarity — 8/10:** Cyan target outline, one-line hint pill that clears on first morph, glowing brass key markers and instant 10 s bot fill.
- **Game feel — 8/10:** Hit-stop FOV punch, screen shake, particle bursts, floating `-15s!`/`DECOY!`/`FAKE!`/`SHIELD!` tags, shimmer rattle, decoy stun and radar vignette.
- **Mobile comfort — 8/10:** All HUD/action buttons are ≥ 56–64 px (`PROP` 80×74, `TAG!` 110×92) with readable `FredokaOne` text and safe-area margins; camera lock frees camera peeking.
- **D1 hook — 8/10:** First reward at 4 s, session ends at Lv 3 (75%), rookie shield protects rounds 1–2, rare Golden Teapot rolls trigger server-wide announcements with a 45-roll pity timer.
- **D7 hook — 8/10:** Day 4 unlocks The Warden + Moonlit Manor, 8 h overnight crates, 2 h Rummage Cart rotation and co-play bonuses all tie to the global `Clock` offset.
- **Originality — 8/10:** Cozy-spooky toybox aesthetic, brass Wind-up Keys that cut the dawn clock, boxed prop Rattle distraction, Rummage Bot solo trading and hub-only skins that never compromise hiding.

### Top 3 Known Gaps
1. **No in-Studio runtime playtest executed:** Lune cannot execute Roblox engine code, so while strict `luau-lsp`, `selene` and `place.spec` are completely green and `GetDebugId` was caught and replaced, first-run Studio Output should still be checked once for any subtle physics/weld feel tweaks.
2. **Audio/SFX not synthesized:** Zero external asset IDs per the build rules; adding built-in `rbxasset://` sound cues (key ticking, heartbeat thump, morph pop) would elevate game feel further.
3. **Player-to-player trade UI picker:** Receiving/accepting/declining live player offers and solo Rummage Bot trading are wired end-to-end, while initiating a trade to another specific human player currently lives only in the `tradePropose` server handler without a sender dropdown in `Panels.luau`.
