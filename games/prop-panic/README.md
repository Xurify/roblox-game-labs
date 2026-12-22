# Prop Panic

Original Roblox hide-and-seek revamp built from code (no asset IDs, toolbox items or external models).

4 props face 1 hunter in a 4-minute round. Props disguise as household objects with one tap, wind 5-second brass Wind-up Keys (each cuts 15 s from the clock and pays coins), and rescue boxed teammates at the Toy Box. The hunter tags props (2 hearts each), pays a whiff penalty for fake swings, and unlocks Heartbeat Radar in the final 60 s.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Build & Check
```bash
export PATH="$HOME/.rokit/bin:$PATH"
bash scripts/check.sh
```
Runs `stylua`, `selene`, strict `luau-lsp`, `rojo build` (`build/prop-panic.rbxl`), and all Lune specs (34/34).

## Open in Roblox Studio
1. Double-click `build/prop-panic.rbxl`.
2. Press **Play (F5)** for solo play (bots fill empty slots automatically within 10 s).
3. Use **Test > Clients and Servers** for 2–4 player testing and live player-to-player skin trading.
4. Use **Device Emulator** to verify touch controls (all action buttons ≥ 64×64 px).
5. Press **F2** (or tap **TEST**) in Studio to open the Tester Panel covering time skips, grants, rare rolls, Lights Out, Heartbeat Radar, bots, progression stages and simulated rejoin.

## Controls
- **Become Prop:** `E`, click/tap an object, or `PROP` button (`ButtonX`)
- **Camera Lock:** `Q` or `LOCK` button (`ButtonB`)
- **Class Ability / Hunter Skill:** `F` or `SKILL` button (`ButtonY`)
- **Wind Key / Rescue / Boxed Rattle:** `R` or `KEY` button (`ButtonR1`)
- **Taunt:** `T` or `TAUNT` button
- **Hunter Tag (soft lock-on):** Click, `F`, `E`, or `TAG!` button (`ButtonX`)
- **Hub Menu (Classes, Gear, Cart & Crates, Trade, Modifiers):** `B` or `HUB` button
- **Studio Tester Panel:** `F2` or `TEST` button (`RunService:IsStudio()` only)

## Systems
- **4 Prop Classes:** Decoy Dropper, Size Shifter, Smoke Dasher, Spring Bouncer
- **2 Hunter Types:** The Collector (melee soft lock-on + shimmer rattle) and The Warden (ranged net + lantern, unlocks Day 4)
- **Maps:** Willow House (Day 0), Moonlit Manor (Day 4), Attic Nook (Tiny Map modifier)
- **Private-Server Modifiers:** Giant Props, 2 Hunters, Tiny Map
- **Retention:** First-minute hub disguises, rookie shield/bracket (rounds 1–5), rare mutations with pity timer (`Golden Teapot` announced server-wide), 2-hour rotating Rummage Cart, 8-hour overnight crates, hourly Lights Out (2× coins/XP), weekly challenges + featured form, escalating hub trophy shelf, cosmetic-only Boutique stubs, and Rummage Bot + live player skin trading.
