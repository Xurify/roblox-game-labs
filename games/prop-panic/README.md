# Prop Panic

You are a toy in a doll's house at night. Become a teapot, hold still, and find out afterwards how close he came.

A Roblox hide-and-seek game built from code: no asset IDs, toolbox items or outside models.

Four toys hide from one Collector for up to 4 minutes. One tap turns you into any object in reach. Winding a brass key takes 5 s, brings morning 15 s closer and pays coins; boxed friends can be freed at the toy box. The Collector needs two bonks per toy and loses time on every wrong one.

At the end a photo develops: the Collector's own view at the moment he was nearest, with you in it and the distance in metres. It goes in your album, one page per shape. The big button starts the next round as a shape you have no photo of.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/prop-panic/1-title.jpg" alt=""><br>The doll's house at night.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/prop-panic/2-teapot.jpg" alt=""><br>You are a toy. Copy something in the room, then hold still.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/prop-panic/3-key.jpg" alt=""><br>Winding a brass key brings morning closer, but it takes five seconds.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/prop-panic/4-sniff.jpg" alt=""><br>The Collector leans in and sniffs. Don't sneeze.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/prop-panic/5-candelabra.jpg" alt=""><br>Hiding as a candelabra among candelabras.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/prop-panic/6-collector.jpg" alt=""><br>Your turn as the Collector: bonk anything that breathes.</td>
</tr>
</table>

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

## What is in it
- **Tricks for toys:** Decoy Dropper, Size Shifter, Smoke Dasher, Spring Bouncer.
- **Two Collectors:** the Collector with a mallet, and the Warden with a net and a lantern (from day 4).
- **Three maps:** Willow House, Moonlit Manor (day 4: armour, thrones, harpsichords and casks by candlelight) and Attic Nook (tiny: rafters, round windows, a rocking horse and a telescope).
- **Reasons to come back:** the album of closest shaves, rare forms, crates that take 8 hours, a cart whose stock changes every 2 hours, lights out every hour (double pay), three weekly challenges, a trophy shelf.
- **Gentle start:** the bot Collector forgets sooner and swings slower in your first five rounds.
- **Skins** are for looks. They never show while you hide.
- **Trading** with the Rummage Bot, or with another player who sends you an offer.
