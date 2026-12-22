# Prop Panic

You are a toy in a doll's house at night. Become a teapot, hold still, and find out afterwards how close he came.

A Roblox hide-and-seek game built from code: no asset IDs, toolbox items or outside models.

Four toys hide from one Collector for up to 4 minutes. One tap turns you into any object in reach. Winding a brass key takes 5 s, brings morning 15 s closer and pays coins; boxed friends can be freed at the toy box. The Collector needs two bonks per toy and loses time on every wrong one.

At the end a photo develops: the Collector's own view at the moment he was nearest, with you in it and the distance in metres. It goes in your album, one page per shape. The big button starts the next round as a shape you have no photo of.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## Build & Check
```bash
export PATH="$HOME/.rokit/bin:$PATH"
bash scripts/check.sh
```
Runs `stylua`, `selene`, strict `luau-lsp`, `rojo build` (`build/prop-panic.rbxl`), and all Lune specs (43 tests).

## Open in Roblox Studio
1. Double-click `build/prop-panic.rbxl`.
2. Press **Play (F5)** for solo play (bots fill empty slots automatically within 10 s).
3. Use **Test > Clients and Servers** for 2–4 player testing and live player-to-player skin trading.
4. Use **Device Emulator** to verify touch controls (touch buttons only show on touch screens).
5. Press **F2** in Studio to open the Tester Panel covering time skips, grants, rare rolls, Lights Out, Heartbeat Radar, bots, progression stages and simulated rejoin.

## Controls
| Action | Keyboard and mouse | Gamepad |
| :-- | :-- | :-- |
| Become a toy, wind a key, free a friend | `E`, or click the toy | `X` |
| Pick from the toy strip | `1` to `5` | |
| Hold still / let go | `Q` | `B` |
| Your trick | `F` | `Y` |
| Taunt (rattle when boxed) | `T` | `R1` |
| Pinch your nose before a sneeze | `Z` or `Space` | |
| Collector: bonk / rattle the shelves | `E` or click / `F` | `X` / `Y` |
| Book (toys, tricks, shop, trade) | `B` | `Select` |
| Tester Panel, Studio only | `F2` | |

## Systems
- **4 Prop Classes:** Decoy Dropper, Size Shifter, Smoke Dasher, Spring Bouncer
- **2 Hunter Types:** The Collector (melee soft lock-on + shimmer rattle) and The Warden (ranged net + lantern, unlocks Day 4)
- **Maps:** Willow House (Day 0), Moonlit Manor (Day 4), Attic Nook (Tiny Map modifier)
- **Private-Server Modifiers:** Giant Props, 2 Hunters, Tiny Map
- **Retention:** First-minute hub disguises, rookie shield/bracket (rounds 1–5), rare mutations with pity timer (`Golden Teapot` announced server-wide), 2-hour rotating Rummage Cart, 8-hour overnight crates, hourly Lights Out (2× coins/XP), weekly challenges + featured form, escalating hub trophy shelf, cosmetic-only Boutique stubs, and Rummage Bot + live player skin trading.
