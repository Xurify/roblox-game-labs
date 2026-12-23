# Doppel Agents

A social-stealth heist for Roblox in the style of a 1960s title sequence. Eight agents hide among the guests of a gala. Everybody looks the same, and some of them are after the same case as you.

A heist lasts up to 6 minutes:

1. **Steal a look.** Walk up to a guest, press `E`, and you are dressed as them. Waiters, guards and patrons get you through their doors.
2. **Lift the intel.** Search writing desks. Nine secrets banked by all agents open the vault, and so does the clock.
3. **Crack the vault** with two secrets on you, and grab the case.
4. **Slip out** before the exit closes. If a rival has the case, stop them.
5. **The unmasking.** The people who stood closest to you take their masks off. Some were only guests. One of them is now your open file.

The eye in the corner is how suspicious you look. The band is the same meter: instruments leave one by one as you are watched.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/doppel-agents/1-title.jpg" alt=""><br>Every guest here looks like you.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/doppel-agents/2-hall.jpg" alt=""><br>The grand hall. Walk up to a guest and steal their look.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/doppel-agents/3-ghosted.jpg" alt=""><br>Ghosted: the guard walked right past you.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/doppel-agents/4-caught-out.jpg" alt=""><br>A rival is caught out. Take the mask before they get away.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/doppel-agents/5-vault.jpg" alt=""><br>Nine secrets open the vault for everyone.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/doppel-agents/6-unmasking.jpg" alt=""><br>The unmasking: who stood beside you all night? One of them was a spy.</td>
</tr>
</table>

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move | WASD | Left stick | Thumbstick |
| Steal, search, crack, slip out | `E` | `X` | The big button |
| Sprint (looks suspicious) | `Shift` | `L3` | Sprint button |
| Gadgets | `1` to `4` | none | Gadget cards |
| Pistol, once you are exposed | `F` | `R2` | Pistol card |
| Dossier (wardrobe, tailor, decoder, agents, missions, trade, shop) | `Tab` or `B` | `Y` | Dossier tab |
| Test bench (Studio only) | `F2` | none | Gear on the left edge |

Stand still for 2.5 s and your agent starts to mingle like a guest.

## Run and check

- Open `build/doppel-agents.rbxl` in Roblox Studio and press **Play (F5)**. Bots fill every empty place.
- For more players use **Test > Clients and Servers**.
- `bash scripts/check.sh` runs format, lint, strict types, build and Lune specs.

## Where things are

- `src/shared/Sim`: pure rules, tested with Lune. `Dossier` is the unmasking, `Chase` the hunt, `SpyBrain` the rivals, `Photo` the photograph.
- `src/server`: `GameService` (the authority), `Director` (orders and guards), `WorldBuilder`, `Store` (DataStore with an in-memory fallback).
- `src/client/Ui`: one file per screen. `src/client/Kit`: paint, motion, screen and sound helpers.
- `NOTES.md`: art direction, the loop, the sound, and what is next.
