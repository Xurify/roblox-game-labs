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

## The loop, in one paragraph
Trigger: the whistle, one lit thing (your job's marker) and a voyage that starts without you. Question, asked on every leg: who did that, and will the others believe me? Truth: the conductor's lantern swings green or red over the person who was put off, and the Evening Edition prints who it was, which habit gave them away and how often you caught it. Number: "You caught it 4 of 14". Next thing: one unlock with a bar, one button, Same crew, next train (5 s depot). Exit: the paper is a real end, and nothing nags after it.

- **Habits** (`Sim/CaseFile.luau`): every traitor has one habit they let slip while working. The casebook logs what you saw, never what it means. This is the skill that grows over voyages.
- **The glimpse**: at each sabotage the lamps die and you see one true thing about the culprit (a hat, a coat) in the match light. Honest information, always partial.

## Art direction
- **One sentence**: a toy night train of mahogany, brass and velvet, warm inside, blue and enormous outside.
- **Light**: amber 0.3 to 0.5 brightness inside, cold blue moon outside. Only three things may glow: lamps, fire, the thing you must do now. Red belongs to sabotage and the traitor.
- **Shapes**: every mesh is written in `src/client/Art/` with `Kit/Mesh`. Rounded, thick, slightly too big. Crew are round-headed toys whose hat is the role and whose coat is the identity.
- **Interface is railway stationery**: enamel station plate, split-flap clock, tickets, luggage tags, passport, casebook paper, ballots, a newspaper. Serif for voices and names, condensed grotesque for facts, flaps only for the station and the clock. No plain rounded panels. Key names live in key-caps, never in sentences.
- **Motion**: paper falls, turns and lands with a stamp; doors slide; nothing fades in without a reason. Stamps, tickets and headline land on the beat of the waltz.
- **Left behind is a part, not a bench**: whoever loses the vote still sees every passenger and the car they are in, and hangs one red lamp a leg on a suspect. The whole train sees it and the bots lean that way (`LampNudge`). A true lamp pays 30 rank points in the paper. When no human is left aboard, `Next train now` plays the rest out at once with a true case file.
- **Signature moment**: the lantern verdict (`Scenes.leftBehind`): whistle, a held breath, then the lamp turns green or red.

## Sound
`src/client/UI/Sounds.luau` on `Kit/Sfx`. Families: brass, steam, oak, paper, felt. Do not edit `Kit/Sfx` or `Kit/SoundSheet`.
- The wheels keep time (92 bpm) and the waltz rides on them. Mood 0 calm, 1 watchful, 2 the tune drops out, 3 one low note.
- Before a scare there are 0.33 s of silence. The whistle has three meanings: short (attention), long (moving or leaving), wrong (diminished chord, sabotage).
- Verdict: `guilty` and `innocent` are different chords, so the answer is heard before it is read.
- `Sfx.report()` in a rig driver lists what played and what never played.

## Traps we hit
- The Roblox chat window swallowed clicks in the top left corner; it is hidden while a sheet is open.
- `Mesh:blob` takes radii, not diameters. The old tunnel mouth put rock through the dining car.
- The title must exist before a driver presses Space, so wait for its button first.

## Status
- Playable end to end by a driver through real clicks and keys: one full voyage of 5 legs, 4 hearings and 4 votes ended after 717 s with the Evening Edition and a rematch 1.3 s later.
- Lamps and station signs share the platform edge. Seen from the spawn camera a lamp must sit nearer than its sign or well past it, or the post crosses the name.
- An empty Locker or Swap post shows a rack of waiting pigeonholes and one button to the Loom, never a blank page.
- The firebox is fenced off (World.buildCab): a player who walks backwards into it used to put the camera inside the engine mesh, and a prompt never shows off screen.
- Bots keep 5 studs from a player and off each other's spots (MatchService `roomFor`): a crowded bot takes the next free spot of its carriage from Layout.Spots, never a made-up point, so it cannot end up inside furniture.
- `lastEventIndex = 0` must be set in the same step as the new state. Profiles.load can yield, and the old voyage's news leaked into the next one.
- The marker (`Hud.wayTo`) leads through the car door. "Outside" starts at the wall, not at the platform: a player leaning on the train stands 1 stud off it, and once got sent through the wall.
- `Cine.keep` turns a pinned view right round once the player has stayed inside a 1.2 stud circle for 0.35 s. Speed is useless for this test, a body pressed on a wall jitters. The turn must be finished once begun.
- `Match.remove` is the only way off the crew. It records the leg and the habit counts at that moment, and `CaseFile` reads that, never the ballots, to know what the reader was aboard for.
- `Crew.step` only moves the drawing: a figure is drawn up to 6 studs from its body near you, and fades within 7.5 studs of the lens. Server distances still use the real body.
- Portraits are built one every 0.05 s: seven in one frame stalled the hearing.
- Next: author work animations for more jobs, tune the leg length with real players, record how often people read the habit line, more station silhouettes.
