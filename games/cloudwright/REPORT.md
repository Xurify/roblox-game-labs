# Cloudwright Prototype Report

## 1. Place File & How to Open It
- **Built place:** `C:\Users\Stream\Projects\_Roblox\cloudwright\build\cloudwright.rbxl`
- **Solo play:** Double-click `C:\Users\Stream\Projects\_Roblox\cloudwright\build\cloudwright.rbxl` → Roblox Studio opens → press **Play (F5)**.
- **Multiplayer (2–4 players):** In Roblox Studio, open the **Test** tab → **Clients and Servers** → start a local server with 2–4 clients (standing on another player's deck triggers the co-play +15% bank bonus and crew share).
- **Mobile comfort:** In Roblox Studio, open the **Test** tab → **Device Emulator** and select any phone preset (all controls are ≥ 56 px thumb buttons).

## 2. 60-Second Test Script
1. **0–5 s (Spawn & instant flight):** Press **Play (F5)**. You spawn on your Driftskiff deck beside Haven Spire facing a glowing Starter Wreck 168 studs ahead, with 3 rival salvager ships and a Sky-Whale Pod already flying in Calm Shallows and two welded bot crewmates on your deck. Output prints `[Cloudwright] server ready proto-0.9` and `[Cloudwright] client ready proto-0.9` with zero errors.
2. **5–18 s (Fly & grapple):** Hold `W` (or touch **FWD**) to fly straight toward the Starter Wreck, then press `F` (or tap **Grapple**). A glowing winch beam reels a crate aboard with a camera punch; your top HUD updates `Hold 1/8` and announces the crate material and estimated Gleam.
3. **18–32 s (Walkable moving deck — signature tech):** Press **F2** → click **30° Bank Circle** (or hold `W` + tap `E` **Walk Deck**). Your ship banks 30° in a tight max-rate turn; walk around the deck with `WASD` and jump with `Space` — you carry rigidly with the deck and land right back where you took off while your crewmates stay locked to their deck posts.
4. **32–48 s (Dock & bank):** Press `E` to retake the helm, steer back toward the Haven Spire beacon, and press `B` (**BANK**) once within 70 studs. A green burst fires, Gleam and XP credit with the +10% dock bonus, your **Next Unlock** progress bar jumps forward, and your hull repairs.
5. **48–60 s (Hangar refit):** Press `H` (**Hangar**), upgrade a module (e.g., **Geared Winch** or **Twin Sails**) or click Hull/Sail paint swatches, and click **Save Slot**. Your ship geometry visibly rebuilds in place with the new parts/colors and persists on leave.

## 3. Retention Hook Checklist (H1–H4 via Studio Tester Panel)
Open the Studio-only Tester Panel with **F2** (or click top-left **Tester [F2]**):

| Horizon | Hook | How to Trigger in Tester Panel | Expected Result |
| --- | --- | --- | --- |
| **H1 (0–60 s)** | Act in ≤ 10 s, win by 2 min, live sky | Press Play (F5), fly straight to Starter Wreck, press `F`, return & press `B` | Starter Wreck grappled within ~15 s, banked at Haven Spire; 3 rival bots + 2 crewmates live immediately (`+1/-1 Rival Bot` adjusts population). |
| **H2 (Day 1)** | ~18 min pacing & 75% next-unlock cliffhanger | Bank crates and watch top **Next Unlock** bar (verified by `tests/pacing.spec.luau`: median 74%) | Progress bar shows exact next rank unlock (`Rank 2: Twin Sails, Twin Prop`) and fills smoothly. |
| **H2 (Day 1)** | Rare mutations + server-wide banner + pity timer | Click **Force Next Mutation**, then press `F` on any crate | Colored sparkle grapple beam + server-wide banner (`RARE MUTATION! ... 2x–12x value`). |
| **H2 (Day 1)** | Non-permanent sinking (only unbanked hold at risk) | Grapple 1+ crates, click **Sink Ship Test** | Ship sinks over 5 s, drops only unbanked crates as floating salvage, respawns repaired at Haven Spire for small fee; ship & upgrades stay intact. |
| **H2 (Day 1)** | Breach repair & PvE hunts | Click **Open Breach**, **Whale Pod**, or **Leviathan** | Crewmates walk in ship-local space to patch the breach; Leviathan glows red for 1.5 s telegraph before lunging (half damage below Rank 5); defeated creatures drop Skyglow/Stormglass crates. |
| **H3 (Day 7)** | Overnight Crew Expedition | Open **Charts** tab → **Send 4h** → Tester **+8h Forge** → **Collect!** | Timer completes cleanly and grants Gleam + zone materials. |
| **H3 (Day 7)** | 2-hour Rotating Sky Merchant | Open **Bazaar** tab, note Merchant items → Tester **+2h Merch** | Merchant stock rotates deterministically and announces rotation; buying grants materials/dyes. |
| **H3 (Day 7)** | Daily login streak | Click **+1 Day** | Announces `Day N login streak! +Gleam`. |
| **H3 (Day 7)** | Day 4–6 Abyssal Isles Layer (Storm Charts + Overnight Keel Forge) | Click **+1 Chart** (to 4/4) + **+1k Gleam** + **+50 Mats** → Hangar **Forge Keel (8h)** → Tester **+8h Forge** | Storm Keel turns `READY`; ship now crosses the glowing Storm Wall ring (r = 1700) without being shoved back into Gale Reach. |
| **H3 (Day 7)** | Co-play crew bonus | Test > Clients and Servers (2 clients): Client 2 boards Client 1's deck; Client 1 banks | HUD displays `Co-Play +15%`; Client 1 gets +15% bank payout and Client 2 receives crew share. |
| **H4 (Day 28+)** | Hourly Storm Surge | Click **Storm Surge** (or **+1h**) | Sky lighting shifts stormy indigo-cyan, HUD pill turns blue (`3x Mutations`), crate value ×1.5 and pity shortened. |
| **H4 (Day 28+)** | Sky Bazaar trading & Blueprint royalties | Open **Bazaar** tab: click **Sell 5 Timber** (bot trader buys fair offers within ~18 s) and **Publish Mine** / **Apply (40G)** | Escrowed offers buy/cancel cleanly; applying blueprints restyles the ship and credits +12 Gleam royalties (online or queued offline). |
| **H4 (Day 28+)** | Weekly Charter & Endless Renown | Click **+7 Days** (rolls Weekly Charter); click stage **abyss** or **veteran** → Hangar **Ascend** | New weekly zone/featured 3× mutation charter appears; Renown prestige sink opens and awards +1 Hangar Slot every 5 Renown. |
| **Persistence** | Save, reset & reload on leave/rejoin | Upgrade ship or restyle, then click **Simulate Leave & Rejoin** | Saves profile via `Data.save`, destroys runtime ship/state, reloads from storage, preserves upgrades/blueprints/wallet. |
| **Monetization** | Non-P2W Studio stubs | Open **Shop** tab → unlock **Hangar Slot**, **Aurora Hull Finish**, **Ember Sail Set**, **Guild Sky-Dock**, or **Expedition Pass** | Instant Studio stub unlock applies cosmetics/slots without granting combat power. |

## 4. Check Output & Test Counts
From `bash scripts/check.sh` and `lune run tests/run cloudwright`:
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 2083ms (target < 5000ms)
CHECK PASSED
```
Lune spec summary (**31 passed, 0 failed**):
- **Signature ship-frame spec (`tests/shipframe.spec.luau`):** `max drift 0.000000 studs (turn 62.0 deg/s)` (target < 0.5 studs), `worst jump error 0.4594 studs over 20 jumps` (target < 1.0 stud), `running jump error 0.000 studs` (vs 2.580 without velocity rotation), `remote passenger error 0.000000 studs` (vs 12.35 naive world replication).
- **Pacing spec (`tests/pacing.spec.luau`):** `session-end progress median 0.74` (target 65–85%), first action ≤ 10 s, first reward ≤ 120 s, no dead stretch > 45 s.
- **28-day economy spec (`tests/economy.spec.luau`):** casual player at day 28 is Rank 27 with active next goal (`Rank 28: new hull dye`), heavy player maxes modules on day 19 (cannot finish before day 14) with Renown 17, 82–91% gleam sink absorption, zero negative balances.
- **Systems & place specs (`tests/systems.spec.luau`, `tests/place.spec.luau`):** Bazaar escrow/royalties, WorldClock schedules, BotBrain, Progression gates, and full built `.rbxl` verification of all scripts and remotes.

## 5. Self-Score (1–10) & Top 3 Known Gaps
- **First-minute clarity — 9/10:** Player spawns at the helm facing a beaconed Starter Wreck 168 studs away with zero modal walls, live rival ships, and a pulsing Bank button (`src/server/World.luau`, `src/client/Input.luau`).
- **Game feel — 8/10:** Client-side `ShipPredictor` dead reckoning + `ShipCarry` frame carry keep 30° banked deck walking/jumping smooth, paired with grapple reel beams, cannon tracers, camera FOV punch, hit shake, and Storm Surge atmosphere shifts (`src/client/ShipCarry.luau`, `src/client/Fx.luau`).
- **Mobile comfort — 8/10:** Every action and helm pad button is ≥ 56 px with non-overlapping top HUD / Surge pill placement and 1-tap quick-sell Bazaar buttons so phones never need text input (`src/client/Input.luau`, `src/client/Hud.luau`).
- **D1 hook — 9/10:** Pacing spec proves 74% median next-unlock cliffhanger at 18 min, paired with pity-protected server-announced mutations, modular visual ship rebuilds, and safe non-permanent sinking (`tests/pacing.spec.luau`, `src/server/Main.server.luau`).
- **D7 hook — 9/10:** Overnight Crew Expeditions, 2-hour Rotating Sky Merchant, co-play +15% deck bonus, login streak, and the Day 4–6 Storm Charts + 8-hour Storm Keel forge unlocking the Abyssal Isles (`src/shared/Sim/Progression.luau`, `src/shared/Sim/WorldClock.luau`).
- **Originality — 8/10:** Original sky-salvage IP ("Cloudwright", Gleam/Stormglass/Voidsteel economy, Haven Spire / Windmere Post / Deepreach Anchorage, Sky-Whales & Sky Leviathans) solving Worlds Adrift's walkable-ship and griefing failure modes cleanly.

### Top 3 Known Gaps
1. **No procedural audio/SFX yet:** Visual feedback (beams, bursts, camera punch, banners) is complete, but `Sound` effects (winch clank, cannon boom, storm thunder, bank chime) are not yet synthesized/wired.
2. **Manual cannon aiming uses nearest-target soft lock:** Pressing `X` locks onto the nearest Sky-Whale, Leviathan, or valid Contested Storm Zone ship within 240 studs rather than aiming individual broadside gun turrets with a free cursor reticle.
3. **Guild Sky-Dock stub is entitlement-only:** Unlocking `Guild Sky-Dock` in the Shop records the purchase on the profile and persists across rejoins, but does not yet spawn a separate private guild pier instance in the sky.
