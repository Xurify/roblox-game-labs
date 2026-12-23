# Chaos Channel

A 1970s variety show that is trying to knock you out. Ten contestants fight on a painted TV set that keeps
shrinking, armed with a mallet, a plunger launcher, banana peels and TV dinners. An eleventh seat, the
**Show Director**, sits up on the camera crane and spends Chaos on disasters. People who are out join the
audience and vote on what happens next. Every episode ends with a trailer: the room picks one of three
cards, and **the next show really runs that way**.

Everything is built from code and engine primitives: no asset IDs, no free models, no uploads.

Where the idea, the look and the loop come from, with links: [INSPIRATION.md](INSPIRATION.md).

## In pictures

<table>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/chaos-channel/1-title.jpg" alt=""><br>The studio. Every round is an episode of a 1970s variety show.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/chaos-channel/2-cancelled.jpg" alt=""><br>A knockout, in the show's own words.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/chaos-channel/3-giant-size.jpg" alt=""><br>The Show Director spends Chaos on a disaster, or on you. This time you turn giant.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/chaos-channel/4-meteor.jpg" alt=""><br>Meteor Shower: the target on the floor is where it lands.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="../../docs/pictures/chaos-channel/5-wrap.jpg" alt=""><br>That's a wrap. The top three on the podium.</td>
<td width="50%" valign="top"><img src="../../docs/pictures/chaos-channel/6-next-time.jpg" alt=""><br>Next time on... You pick a trailer, and the next show really runs that way.</td>
</tr>
</table>

## Open and Play

1. Double-click `games/chaos-channel/build/chaos-channel.rbxl` to open in Roblox Studio.
2. Press **Play (F5)** for solo play. Bots fill every empty contestant slot and act as the Show Director (`Mx. Volt`) when no human takes the seat.
3. Use **Test > Clients and Servers** (2–4 players) to test multiplayer fights, human Director queuing, audience voting, and player-to-player outfit trading.
4. Use the **Device Emulator** (Studio > Test tab) to verify mobile touch buttons (≥ 56 px) and text legibility.
5. Press **F2** (or tap the hammer tab on the right edge) in Studio to open the Tester drawer and check every H1-H4 retention hook.

## Controls

| Action | Touch | Keyboard and mouse | Gamepad |
| --- | --- | --- | --- |
| Swing the mallet | Mallet button | Left mouse | R2 |
| Fire the plunger launcher | Launcher button | Right mouse or Q | L2 |
| Eat a TV dinner | Dinner button | F | X |
| Drop a banana peel | Peel button | T | Y |
| Make: sharp mallet, launcher, peel, dinner | Tap the gear slot | 1, 2, 3, 4 | none |
| Open the studio menu (between shows) | Menu button | G | Select |
| Vote as the audience | Tap a disaster | Z, X, C | none |
| Pick a trailer card | Tap a card | 1, 2, 3 | none |
| Roll the next show | ROLL IT! | Space | A |

## Architecture

- `src/shared/Config.luau` — all tunables (match pacing, zone schedule, weapons, crafting, Director events & perks, mutations, merchant, workshop, weekly challenges, shop stubs).
- `src/shared/Sim/*` — pure Luau modules (no Roblox globals), covered by Lune specs:
  - `Rng`, `Zone`, `Director`, `DirectorAI`, `BotBrain`, `MatchSim`, `Pacing`, `Economy`, `Progression`, `Mutations`, `Schedule`, `Profile`, `Trade`, `Workshop`, `RateLimit`, `Votes`, `Fall`.
- `src/server/*` — authoritative game server:
  - `Main.server.luau`, `Clock`, `Net` (rate-limited intent validation), `Data` (`pcall`-wrapped DataStore with in-memory fallback), `World` (Green Room hub, Sunset Backlot & Glowshroom Marsh arenas, lighting), `Rig` (block-rig bots, outfits, mutation FX, gear), `Meta` (crates, Prop Cart, Workshop, trading + bot trader Fennel, weekly/daily, Director queue, shop stubs), `Match` (state machine, combat, zone, Director AI, Audience Votes), `Timber` (set walls a mallet knocks over), `Tester` (Studio-only hooks).
- `src/client/*`: presentation only, no authority.
  - `Main.client`, `Hud`, `Controls`, `Panels`, `DirectorView` (camera crane), `Coach` (one hint at a time), `Tester`.
  - `Title`, `Replay`, `Reveal`: the title stage, the instant replay and the wardrobe reveal.
  - `Results`, `NextTime`, `Previously`: the "Next time on..." loop. Its rules are `Sim/Trailer` and `Sim/Record`.
  - `Set/`: the studio, arenas and lighting moods. `Live/`: disasters and bursts. `Cast/`: contestants and name captions.
  - `Lens`: scenery between the camera and your contestant turns see-through.
  - `Sound` over `Kit/Sfx`: every sound is built from synthesised voices and built-in `rbxasset://` samples.
  - `Kit/`: icons, paint, motion, mesh and screen helpers.

## Development Checks

```bash
export PATH="$HOME/.rokit/bin:$PATH"
stylua src tests
bash scripts/check.sh
```

Runs `stylua --check`, `selene`, `rojo sourcemap`, strict `luau-lsp analyze`, `rojo build`, and `lune run tests/run chaos-channel`.
