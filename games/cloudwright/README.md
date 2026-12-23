# Cloudwright

You captain a small wooden airship over a sea of clouds. Swing from your deck to a wreck, wrench a strongbox free, haul the cargo home and ring the harbour bell. Then fit a better part and go back for what you flew past.

Everything is built in code from engine primitives and built-in `rbxasset://` files. There are no asset IDs, uploads or free models.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/cloudwright/1-title.jpg" alt=""><br>Cast off from Haven Spire.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/cloudwright/2-wreck.jpg" alt=""><br>A wreck with a strongbox. Swing across from your own deck.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/cloudwright/3-dock.jpg" alt=""><br>Home with a full hold. Ring the bell to sell.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/cloudwright/4-shipyard.jpg" alt=""><br>The shipyard: every part you fit shows on the ship.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/cloudwright/5-lantern.jpg" alt=""><br>Leave one lantern on every voyage. It gathers salvage while you are away.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/cloudwright/6-pirate.jpg" alt=""><br>A pirate wants your cargo. Race it to the bell.</td>
</tr>
</table>

## Play it
1. Run `bash scripts/check.sh`. It writes `build/cloudwright.rbxl`.
2. Double-click that file to open it in Roblox Studio, then press **Play (F5)**.
3. Several players: Test tab, **Clients and Servers**, 2 to 4 players.
4. Phone: Test tab, **Device Emulator**.
5. Tester Panel (Studio only): press **F2**, or click the small tab on the left edge.

## Controls
| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Fly | `W` `S` throttle, `A` `D` steer | Left stick | Left pad |
| Climb, dive | `Space` or `Q`, `Z` or `Shift` | `A`, `B` | Arrows |
| Swing to a strongbox, wrench, swing home | `G`, then `F`, `Space` or click | `R1`, then `X` or `A` | Swing, then tap |
| Haul a crate | `F` or click | `X` | Grapple |
| Sell at a dock | `B` | D-pad up | Bell |
| Leave or take in your lantern | `L` | `L1` | Light |
| Fire | `X` | `R2` | Fire |
| Patch the hull | `P` | D-pad left | Patch |
| Walk the deck, take the helm | `E` | `Y` | Walk |
| Harbour desk: shipyard, chart, market, logbook, paints | `H` | D-pad down | Wheel button |
| Press the red button on a page | `Enter` | `A` | Tap |

## Where things are
- `src/shared/Config.luau`: every number.
- `src/shared/Sim`: pure rules, tested in Lune. `Swing`, `Lantern` and `Voyage` are the newest.
- `src/server`: the authority. `Lights` keeps lanterns, `Rounds` keeps voyages, `Ships`, `Bots`, `Creatures` and `World` run the sky.
- `src/client`: `Title`, `Swing`, `Lanterns`, `Leap`, `Sounds`, `Env`, `Scenery`, `ShipArt` and `Fleet`. Screens are in `src/client/ui`.
- `src/client/Kit`: shared drawing, motion and sound tools.
- `tests`: 48 specs, including one that opens the built place.
