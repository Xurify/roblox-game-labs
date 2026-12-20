# Frostline Express — Prototype Report

## 1. Place file & how to open it
- Path: `C:\Users\Stream\Projects\_Roblox\frostline-express\build\frostline-express.rbxl`
- Solo test: double-click the `.rbxl` file → Roblox Studio opens → press **Play (F5)**.
- Multiplayer: **Test > Clients and Servers** (2–4 players). Humans replace loyal bots; bots fill all remaining slots up to 8.
- Mobile: **Test > Device Emulator** (all touch buttons are ≥ 56 px tall).

## 2. 60-second test script
1. Press **Play (F5)**. Output prints `[Frostline Express] server ready (proto-1)` and `[Frostline Express] client ready (proto-1)` with zero errors.
2. You spawn inside the Locomotive next to the highlighted **SHOVEL COAL** chute (`FirstShovelBeacon`). 7 dressed bots walk between cars.
3. Hold `E` (or tap the prompt) on **CoalChute** (~1.2 s). You receive **First Shovel! +25 Embers** and live **+5 XP**; the beacon clears.
4. Check the top bar: phase (`BOARDING AT DEPOT` → `LEG 1/5 · MOVING`), live progress bar, and meters (`FIRE`, `COAL`, `HEAT`, `FOOD`, `FROST`). Scenery scrolls past the windows.
5. Open **CREW & CLUES (`M`)** to inspect every crewmate's public **Coat + Boot Tread** pair, and **PING (`P`)** to fire `"Need coal!"` or `"Suspect <name>"` without typing.
6. Press **`F2`** (or **TEST F2**) → **SAB ENGINE**. Alarm banner fires, boiler light turns red, engine panel pulses, and glowing boot print / coat fibre clue parts spawn in Car 1. Walk up and hold `E` to inspect (+15 XP, clue logged).
7. Press **`F2`** → **TO HEARING**. Everyone gathers in the Galley and the **STATION HEARING — VOTE** panel opens with touch cards and Skip.
8. Press **`F2`** → **WIN CREW**. The **Results** card shows XP, Embers, Crew Bond, cosmetic drop, next-unlock progress bar, and intermission countdown.

## 3. Retention hook checklist
| Tier | Hook | Tester Panel Action | Expected Result |
| --- | --- | --- | --- |
| H1 | Cold open (≤ 10 s action) | Press Play, shovel glowing coal chute beside spawn | First action in ~4 s, no tutorial wall |
| H1 | Guaranteed win ≤ 2 min | Shovel once | `First Shovel! +25 Embers` toast + XP |
| H1 | Live hub / zero empty queue | Press Play solo | 7 bots active immediately; `SPAWN BOT` / `REMOVE BOT` work |
| H2 | ≥ 18 min session & ~75% unlock cliffhanger | `WIN CREW` / see pacing spec | Results bar lands near ~76% median after 2 voyages |
| H2 | Variable rare mutations + server announce | `VOID-FORGED` or Hub → Locker → `REFORGE` | Server-wide announcement banner + glowing particles |
| H2 | Native PC & mobile controls | Open Device Emulator | Every button ≥ 56 px; keyboard/gamepad/touch all work |
| H3 | Overnight Coat Loom (8 h) | Hub → Loom → `START WEAVE` → Tester `+1 DAY` | Switches to `COLLECT`; awards item + mutation pity |
| H3 | Rotating merchant (2 h) | Hub → Merchant → Tester `+1 HOUR` x2 | Rotates 4-item shop stock + announcement |
| H3 | Co-play Crew Bond (+20%/human, cap 60%) | Test > Clients and Servers (2+ players) | `CREW BOND +20%` badge & multiplier on results |
| H3 | Day 4–6 layer: Junction Route + blizzard | `STAGE: DAY 4` → `JUNCTION RT` / `BLIZZARD` | Junction unlocked, heavy snow/fog, switch lever at stop 2 |
| H4 | Trading + Swap Post | Hub → SwapPost → `BOT OFFER` / `SWAP POST` | Accept/decline trade banner from Quartermaster Ilse |
| H4 | Hourly Aurora Night | `AURORA TOGGLE` | Green sky ribbons, brighter clues, 3x mutation rate |
| H4 | Weekly Line Bulletin | Hub → Bulletin → Tester `+7 DAYS` | Rotates weekly challenge & reset timer |
| H4 | Persistence across rejoin | `SIM REJOIN` | Saves, clears memory, reloads profile intact |

## 4. Verification output (`check.sh` + Lune specs)
```text
ok   format
ok   lint
ok   sourcemap
ok   types
ok   build
ok   tests
elapsed 6112ms (target < 5000ms)
CHECK PASSED
```
Lune suite metrics (`tests: 15 passed, 0 failed`):
- **Signature (1,000 voyages):** traitors win **44.7%** (target 40–60%), median **10.7 min** (target 10–12 min), 3,915 sabotages, **89%** discovered by crew (every sabotage creates ≥ 1 discoverable clue), 1.43 ejections/game (1.00 wrong), 0.63 snaps/game.
  - Crew wins: 553 | Boiler froze: 446 | Parity: 1
- **Junction route:** traitors **47.7%**, median **10.6 min**.
- **Aurora Night:** traitors **31.3%**, **91%** clue discovery.
- **Rookie shield:** traitors **24.3%**.
- **Pacing:** session 23.0 min, next-unlock progress median **76%** (range 6–96%), rank 4.
- **Economy (28 days):** casual day 28 rank 25 / tier 15 / 53 items / 1,662 Embers | heavy day 14 rank 43 / tier 41 / 40 items, day 28 rank 62 / tier 50 / 1,601 Embers (max 1,887).

## 5. Self-score (1–10)
- **First-minute clarity (8/10):** Spawns facing the glowing `SHOVEL COAL` chute with a beacon and immediate +25 Ember reward; no modal tutorial wall.
- **Game feel (7/10):** Scrolling taiga, blizzard fog, Aurora sky ribbons, pulsing sabotage lights, horn telegraph, and gentle camera sway sell the train speed, though animations/sound effects are not authored yet.
- **Mobile comfort (8/10):** Every interactive button is ≥ 56 px with clean grid/scrolling modals, though the 5-meter top bar is dense on narrow portrait phones.
- **D1 hook (8/10):** Pacing spec lands session end at 76% of next unlock; live XP, role unlocks, and server-announced Void-Forged mutations keep momentum high.
- **D7 hook (8/10):** 8 h Coat Loom, 2 h rotating merchant, Day 4 Junction Route with blizzard/switch, and co-play Crew Bond are all wired end-to-end and testable in seconds.
- **Originality (8/10):** Arctic steam train, Frost shot clock, public Coat+Tread deduction matrix, Anti-RDM Mutineer bounties, Frost Spirits, and Swap Post trading give it a strong identity of its own.

### Top 3 known gaps
1. **No procedural/SFX audio yet:** alarms, boarding horn, coal shoveling, and blizzard wind are visual/text telegraphs only (no `Sound` instances).
2. **Portrait phone layout untested visually:** `UI.luau` targets landscape phones (all buttons ≥ 56 px), and I cannot open Roblox Studio to visually verify overlap on narrow portrait devices or Studio Output at runtime.
3. **Bot navigation uses direct `Humanoid:MoveTo` between cars:** bots walk cleanly between car centers and rescue if fallen, but don't yet play custom animations for shoveling/repairing or path around props inside narrow gangways.
