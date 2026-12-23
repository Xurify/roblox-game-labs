# Pre-roll ad check of the 11 games (2026-12-23)

**Status: fixed in the first six games of the table (later on 2026-12-23).** The table shows how they were before.
`src/server/Arrival.luau` turns `Player.Presence` into a "Here" attribute; round starts, roles, lesson clocks and titles wait for it.
Tested in Studio with a simulated 25 s ad (alone) and a 32 s ad for the second of two players: nobody entered play early,
no script errors, normal joins still work. Not yet tested with Roblox's own "Show Preroll Ad" switch or on a phone.
Cloudwright (optional) was left alone.
All six are merged into their feature branches; chaos-channel (67f3b4d) was tested again after the merge.

Roblox plays the ad while the game loads behind it. `Player.Presence` stays `Loading` until the ad ends, then becomes
`Connected` once. Ads start with some mobile players; games that need join changes get them from 2027-02-15.
- Announcement: https://devforum.roblox.com/t/pre-roll-ads-a-new-way-to-earn-on-roblox/5032249
- Property: https://create.roblox.com/docs/reference/engine/classes/Player#Presence

| Game | Result | Why |
|---|---|---|
| chaos-channel | FIX | `Match.start` puts everyone with a character in the show. The first one starts 11 s after the client finishes building |
| dodgeblitz-arena | FIX | The title sends "ready" by itself after 11 s, the server stops waiting at 14 s, and `startRound` marks everyone ready |
| prop-panic | FIX | The lobby starts a round after 10 s and gives everyone a role. The opened curtain does not hold it |
| doppel-agents | FIX | A joining player is placed straight into the running heist. Bots go easier only in the first 3 heists |
| frostline-express | FIX | A joining player replaces a working bot at once. Sheltered mid-voyage, but a veteran still loading when the next voyage starts is not |
| catalyst-isles | SMALL FIX | A 45 s ward protects arrivals, but the 150 s lesson clock runs during the ad and the ward can end |
| cloudwright | OPTIONAL | Safe berth, but the first leviathan leap is timed 125 s from joining and arrival messages can be missed |
| anvil-brawl | OK | Waits in the hub until the player enters a fight |
| primal-hunt | OK | Waits in the lodge until somebody starts a hunt |
| sandsail-corsairs | OK | Waits docked until the player sets sail |
| scrap-titans | OK | Waits at the starter pick or in the hub |

## Fix
1. Server: treat a player as present only when `Presence == Enum.PlayerPresence.Connected`.
2. Leave players who are not present out of round starts, roles and live placement. Bots keep the seat.
3. Never hold a round for others because one player is still watching an ad.
4. Start lesson clocks, wards and automatic title exits at `Connected`, not at join.
5. No advantage while waiting: not targetable, but also not scoring.

## Test
In Studio's Player Emulator turn on "Show Preroll Ad", then join alone, and join as a second player during a live round.
