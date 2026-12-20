# Frostline Express: working notes

## Craft Vocabulary (design with these)
- **Telegraph**: every phase change and sabotage is announced before it bites (horn 10 s before departure, alarm siren on engine sabotage, brake hiss).
- **Hard evidence vs soft read**: clues (tread print, coat fibre, alarm log) are hard evidence; pings and accusations are soft reads. Bots weight them differently.
- **Witness radius**: a sabotage or Cold Snap only succeeds with no crew within 20 studs. Crowding a station is a real defence.
- **Sabotage window**: traitors get a cooldown per sabotage; crew get a repair window before the boiler freezes.
- **Freeze meter (shot clock)**: a stalled engine fills it; full = traitors win. Running engine drains it. Gives every sabotage a timer the crew can see.
- **Parity win**: traitors also win when active crew <= active traitors.
- **Red herring / frame**: traitor bots ping "Suspect X" against innocents whose tread matches a public clue.
- **Bounty / Mutineer tag**: anti-random-kill. Knock out an innocent and you are disarmed and tagged; anyone who stops a Mutineer earns the bounty.
- **Pity timer**: coat mutation rolls guarantee one mutation after N dry rolls.
- **Rubber-banding**: rookie voyages (first 2) give traitor bots longer cooldowns; rookies are never traitors.
- **Cold open**: the player spawns beside a glowing coal pile with a prompt. First action needs no reading.
- **Session cliffhanger**: rank XP curve puts session end at ~75% of the next unlock.

## Design summary
- Voyage: Depot (12 s boarding) -> 5 travel legs with 4 stops (90 s scavenge + 20 s station hearing each) -> Terminus. Median 10-12 min.
- 8 crew, 2 traitors. Bots fill all empty slots; humans replace crew bots on join (never mid-voyage traitors).
- Shared meters: Coal (engine fuel + stove fuel), Food, Warmth, Freeze. Engine runs iff coal > 0 and not sabotaged.
- Sabotage: Engine (stops train), Brakes (35% speed), Poison (food store poisons next meal: warmth crash + sickness).
- Clues: every sabotage logs an Alarm (public) and drops a forensic clue: Tread print (footprints in snow) or Coat fibre (residue). Each crew member has a public (tread, coat) pair, unique per voyage, so two clues identify a culprit; one clue narrows to 2.
- Roles: Engineer (fast repair), Doctor (revive + diagnose poison: reveals fibre), Hunter (bonus meat; Track reveals footprints older), Cook (cook meals, purge poison), Conductor (double vote weight at hearings + reads the alarm log for tread).
- Anti-RDM: Strike (3 hits KO). KO an innocent => Mutineer tag + disarmed 120 s + bounty; victim revives in 10 s. KO a traitor => brig. Traitor Cold Snap is the only real removal (victim becomes a Spirit: can ping, cannot work or vote).
- Retention meta: Embers + rank XP, role unlocks by rank, Coat Loom (8 h overnight weave), 2 h merchant, coat mutations with server announce + pity, cosmetic trading (player-player + Swap Post bot), hourly Aurora Night (bonus clue + x3 mutation), weekly Line Bulletin (weekly challenge + modifier), Junction Route with blizzard (unlocks on account day 4 and 6 voyages), co-play Crew Bond bonus (+20% per extra human, cap +60%).
- Monetization stubs: coats, lanterns, cabin cosmetics, season pass (premium track cosmetic only).

## Status
- Sim layer, meta layer, server services (`World`, `Rigs`, `Profiles`, `MetaService`, `MatchService`, `TesterService`), client (`Scenery`, `UI`, `Main`), and smoke specs all built and passing `bash scripts/check.sh`.
- 15/15 Lune specs pass: traitors 44.7%, median 10.7 min, 89% clue discovery, pacing median 76% next-unlock progress, 28-day economy balanced.
- `build/frostline-express.rbxl` generated and verified; `README.md` and `REPORT.md` written.
- Next optional polish (if revisiting): procedural/built-in audio cues (horn/alarm/wind), visual check in Roblox Studio Device Emulator, and richer bot task animations.
