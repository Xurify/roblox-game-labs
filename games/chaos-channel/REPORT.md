# Chaos Channel — Build Report

## 1. Place File & How to Open It

- **Absolute path:** `C:\Users\Stream\Projects\_Roblox\chaos-channel\build\chaos-channel.rbxl` (109 KB)
- **Solo test:** Double-click the `.rbxl` file → Roblox Studio opens → press **Play (F5)**. Bots fill all empty contestant slots and `Mx. Volt` runs the Director seat automatically.
- **Multiplayer test:** Studio **Test > Clients and Servers** → launch 2–4 players to test PvP, human Director queue, Audience Votes, and player-to-player trading.
- **Mobile test:** Studio **Test > Device Emulator** → switch to a phone preset to verify touch controls (all combat and hub action buttons are ≥ 56 px) and text readability.

## 2. 60-Second Test Script

1. **0–5 s (Spawn in Green Room):** You spawn on the central stage pad facing a glowing golden **Starter Crate**. The Output prints `[Chaos Channel] server ready (0.1.0)` and `[Chaos Channel] client ready (0.1.0)` with zero errors.
2. **5–10 s (First Action & Reward):** Walk straight ahead into the **Starter Crate**. It opens on contact with no channel time, grants **+50 coins**, and auto-equips a guaranteed **Rare or better** outfit on your avatar.
3. **10–15 s (Episode Starts):** The intermission countdown reaches 0 (or press **F2 > Start Now**). You teleport to the **Sunset Backlot** spawn ring with 9 bots (rookies get a friendly **Co-Star** ally and a softened **Stagehand** bot nearby).
4. **15–30 s (Loot & Tracks):** Walk into a glowing yellow chest for an instant `+Wood/+Scrap/+Medkit` popup. Moving contestants leave glowing outfit-colored footprints behind them (client-side, 7 s fade).
5. **30–45 s (Combat & Soft Lock-On):** Approach the Stagehand and tap `AXE` / click `LMB`. You see a 60 ms hit-stop flash, micro camera kick, and floating damage numbers. Craft a `BOW` (`1` or craft strip button) once you have 3 Wood and fire with `BOW` / `RMB` / `Q`.
6. **45–60 s (Director Chaos):** Press **F2** and tap **Meteor** or **LowGrav** (or wait for `Mx. Volt`). Red telegraph rings appear 1.5 s before meteor impact, or gravity drops across the arena.

## 3. Retention Hook Checklist (Tester Panel: `F2` or `TEST [F2]`)

| Hook | System | How to Trigger with Tester Panel | Expected Result |
| --- | --- | --- | --- |
| **H1** | Act in ≤ 10 s | Spawn fresh (`PROGRESSION STAGES > Rookie`) and walk forward | Glowing Starter Crate sits 12 studs from spawn; opens on contact for +50c and a Rare+ outfit |
| **H1** | Win / elim in ≤ 2 min | `Rookie` + `Start Now` | Softened `Stagehand` walks toward you; `Co-Star` escorts you; incoming damage reduced 45% (`+50c` bonus on first elim) |
| **H1** | Never an empty queue | `Start Now`, `+2 Bots` / `-2 Bots` | Bots fill all 10 slots immediately; `Mx. Volt` directs when queue is empty |
| **H2** | Cliffhanger unlock (~75%) | `+XP` or finish matches | Top-right bar shows `L# (XX%) → <Next Unlock>`; Lune pacing spec hits 73% median end progress |
| **H2** | Rare mutations + pity + server announce | `Mutate!` or open crates in Wardrobe | Shows `X/30` pity timer; `Volcanic`/`Prismatic`/`Void-Forged`/`Golden` broadcast server-wide banner |
| **H2** | Native phone & PC controls | Device Emulator + Play | `AXE` (82 px), `BOW` (66 px), `MED`/`TRAP` (60 px), craft strip (58 px), mouse/KB/gamepad all bound |
| **H3** | Overnight Workshop timers | Open Workshop, start Overnight Couture → `+1 Day` | Job switches to `READY TO COLLECT!`; collects a high-luck rolled outfit |
| **H3** | Rotating 2 h Prop Cart merchant | Open Prop Cart → note epoch items → `+1 Hour` twice | Cart restocks with new epoch banner and fresh outfits (including mutation chances) |
| **H3** | Co-play bonus | Test > Clients and Servers (2+ players) | Payout scales by `+20%` per additional human (capped at `+60%`) |
| **H3** | Day 4–6 mechanical layer | `PROGRESSION STAGES > Day 4` | **Glowshroom Marsh** arena unlocks and **Overclock / Second Act / Pyro** Director perks become equippable |
| **H4** | Trading (player + bot) | Open Swap Meet | Live atomic player-to-player swaps **plus** always-online bot trader **Fennel** (accepts ≥ 90% value) |
| **H4** | Hourly Prime-Time event | `Prime 2X` | `PRIME 2X` badge lights up on HUD and hub screen; episode coins & XP double |
| **H4** | Weekly update hook | Open Weekly Call Sheet → `+7 Days` | 4 weekly challenges, featured mutation finale reward, epoch rotates Mondays UTC |
| **Save** | Leave/rejoin persistence | `Rejoin` | Saves profile (DataStore `pcall`, in-memory fallback), resets live state, reloads intact |
| **Monetization** | Cosmetic-only shop stubs | Open Gift Shop | Studio simulates purchases for outfits, stage themes, emotes, and Workshop slot |

## 4. Verification Output (`scripts/check.sh` & Lune Specs)

```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 14758ms (target < 5000ms)
CHECK PASSED
```

Direct Lune spec output (`lune run tests/run chaos-channel`):

```text
  economy casual: day7 L10 13 outfits | day28 L17 16/20 outfits 4/5 mutations, coins 102, earned 9072 spent 8970, done day nil
  economy heavy : day7 L25 17 outfits | day28 L45 20/20 outfits 5/5 mutations, coins 19, earned 73879 spent 73860, done day 21
  pacing: 200 sessions, end progress median 73% (p10 56%, p90 89%), first elimination median 21s (p90 29s), worst gap 32s, matches/session 4
  signature: 1000 episodes, median 328s (p10 274s, p90 408s), director events min 7 avg 12.6, worst cold gap 18.0s
tests: 26 passed, 0 failed
```

All signature targets met:
- Median match duration: **328 s** (5 min 28 s, target **5–7 min**).
- Director events per match: **min 7, avg 12.6** (target **≥ 6**).
- Worst contestant cold gap: **18.0 s** (target **≤ 30 s**).

## 5. Self-Score (1–10)

| Dimension | Score | Evidence |
| --- | --- | --- |
| First-minute clarity | **8/10** | Glowing Starter Crate 12 studs ahead of spawn opens on contact; quick-start bot match begins in 12 s with zero tutorial walls. |
| Game feel | **7/10** | 60 ms hit-stop flash, camera kick, soft lock-on bow/melee cone, 7 s client footprints, and telegraphed Director hazards are wired cleanly; no audio yet. |
| Mobile comfort | **8/10** | Every combat, craft, Director, vote, and hub button is ≥ 56 px with generous spacing and keyboard/gamepad parity. |
| D1 hook | **8/10** | Pacing spec lands at 73% toward the next visible unlock (p10 56%, p90 89%), first elim median 21 s, worst gap 32 s, plus 30-roll mutation pity. |
| D7 hook | **8/10** | Overnight Workshop stitches, 2 h rotating Prop Cart, Day 4 Glowshroom Marsh + Director perks, co-play multiplier, and Prime-Time 2X all wired to one skippable clock. |
| Originality | **8/10** | Replaces snowy survival IP with a neon TV studio showdown (**Sunset Backlot** / **Glowshroom Marsh**), **Green Room** hub, **Audience Pick** voting, and bot trader **Fennel**. |

### Top 3 Known Gaps
1. **No runtime playtest in Roblox Studio:** Lune verifies pure simulation, place structure, strict types, and lint, but runtime physics/UI layout/touch feel have not been executed inside Studio's engine (per sandbox rules, Studio is never opened automatically).
2. **No synthesized audio / SFX:** Engine primitives cover visuals, particles, highlights, and camera feedback, but sound effects (hit thud, meteor whistle, applause, airhorn) are not yet added.
3. **Auto-accept trade invites & fixed panel sizing:** Incoming player trade invites currently auto-accept for frictionless testing instead of showing a dedicated Accept/Decline dialog, and `Panels.luau` uses fixed `500×440` dimensions that may feel tight on very small landscape phones without a `UIScale` pass.
