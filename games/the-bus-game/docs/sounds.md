# The Bus Game audio

## Listening in Studio

Play the game, press F2 or tap T, then choose **Sound / Listen**. Pick a group and a cue to replay it, or use **Play group**. **Play all** runs a short preview of every name in under five minutes at normal frame rates. Use the name in gold to report a problem. A single selection gives the full short effect or up to 12 seconds of a bed. The desk solos the recording before room effects and distance. Stop, Close and F2 restore the game. The minus and plus buttons change the selected group's local volume. Press the percentage to reset it to full.

A person still needs to judge the weight of the engine, whether the tyre and roof feel like different surfaces, which voices get annoying, whether the thunder leaves room for Marge and whether seams or abrupt endings are audible. Compare a closed and open door, then step outside. Check built-in phone speakers as well as headphones.

## Mix and scope

Engine, Weather, Hands, Voices, Signs and Music have independent local gain attributes. Sound controls the master. Pause settings currently expose Sound, Music and Kid voices. See the proposed settings patch at the end for the four extra sliders. No music track ships. The singing action uses recorded, wordless crowd responses. The danger bed is weather and electrical hum. Homecoming is a short group exhale with the sound of a stamp.

Two microphones on a 1934 car provide the idle and rear exhaust. The gearbox, engine load, road speed, bends and bumps control the other layers. Camera position, open windows and the door control the cabin and outside filters. The storm draws up behind the bus before a wave. Radio calls and danger signals push the beds down. A limiter at -2 dB protects the output. At most 24 short voices play at once. Long beds crossfade between two players under equal-power curves. No generated tones, missing-asset clicks or fallback music.

### Mix plan (active programme loudness targets)

Measured over full Trip 1 and Trip 6 runs against ITU-R BS.1770 K-weighted active loudness at the **quiet-by-default** master setting (`Volume_sound = 0.50`, `Mix.Volume = 1.375`). Title (0–15 s) and first minute (0–60 s) stay calm via a smooth opening envelope (`0.35` on title, `0.48 → 1.0` over the first 65 s); storm waves and alarms bypass it. Every active category stays within **±2 LU** of its target, and 4x-oversampled **true peak stays below -1.0 dBTP** everywhere (`AudioLimiter.MaxLevel = -3.0 dBFS`).

| Category | Target (LUFS) | Tolerance | What belongs here |
|---|---:|---:|---|
| Storm wave | -24.0 | ±2 LU | `storm`, `howl`, `storm_*`, `thunder_*`, `transformer`, `burner` |
| Alerts | -27.0 | ±2 LU | `danger_*`, `break_*`, `lamp_out`, `lamps_fail`, `lamps_out_*`, `lever_ready`, `kettle_*`, `arrive_silence`, `radio_crackle`, `siren`, `reveal`, `lost`, `mischief_*` |
| Alien | -29.0 | ±2 LU | `alien_*`, `box_giggle`, `take_alien` |
| Kids | -31.0 | ±2 LU | `folk/*`, `kid_*`, `folk_*`, `walla`, `playground`, `song`, `all_breathe` |
| Engine | -32.5 | ±2 LU | `motor`, `diesel`, `exhaust`, `wheels`, `cobbles`, `rattle`, `windows`, `engine_*`, `bus_*`, `gear`, `arrive_brake`, `hiss`, `bump`, `suspension`, `body_creak`, `to_boat`, `to_wheels`, `to_dive`, `to_surface`, `sub_creak`, `to_blimp`, `from_blimp` |
| Rain & water | -34.0 | ±2 LU | `rainroof`, `rainground`, `timber`, `wind`, `gusts`, `fields`, `crickets`, `river`, `hull`, `underwater`, `water_*`, `drip`, `low_drip`, `bridge_in`, `hall`, `fire`, `neon`, `doves` |
| Crew & hands | -35.0 | ±2 LU | `step_*`, `take_*`, `put_back`, `mug_*`, `mess_*`, `tyre_*`, `boil_*`, `lamps_*`, `door_*`, `trouble_*`, `places_*`, `rack_*`, `prank_*`, `thief_*`, `boss_*`, `say_*`, etc. |
| UI & signs | -38.0 | ±2 LU | `badge_*`, `card_*`, `coin`, `counter_*`, `patch_*`, `roll_*`, `signs_*`, `stamp*`, `tag`, `ticket*`, `ui_*`, `shop_*`, `clock_tick`, `no` |

## Checks

Run `bash scripts/demo.sh Sounds 360` in the game directory for the isolated AudioAnalyzer pass. Run `bash scripts/play.sh sound-trip 460 'first = true'` for the normal trip. The general lab counter reports only one recipe book. Use the separate `lab/sound_play.py` probe for the AudioPlayer mix, starts, active beds and frame cost. The coverage test reads the cue register below, actual recipes, kit and sign calls, contract Part B, the trouble list, water, state transitions, character variants and dialogue names.

### What the meters found

The hidden Studio loaded all 276 distinct recordings. The current list uses 275 of them. The spare wiper recording belongs to a legacy recipe without a current call. All 497 registered cues produced signal and spectrum. No sampled peak reached full scale. Highest isolated peak was -7.3 dBFS. The 26 loop tests each crossed a join and stayed above the silence threshold. These checks cannot rule out an audible click or judge the mix by ear.

- **Start time.** Median 16.8 ms, worst 49.3 ms. All first observations were within 50 ms. No retries were required. Heartbeat polling, the audio renderer, decoding, attack envelopes and frame stalls all contribute to the measured time.
- **Level.** I flagged solo RMS more than 15 dB above or below its group median, a screening tolerance chosen to distinguish quiet details from warnings. Group medians in dBFS were Beds -31.2, Engine -30.6, Weather -30.5, Hands -31.9, Voices -34.4, Signs -34.5. No cue fell outside this range.
- **Source attack.** I measured 1,935 indexed versions. The latest attack was 50 ms at 5% of the strongest 2 ms RMS window. The count over 50 ms was 0. This relative measure can be long when a later layer is much louder than the first.

**Reading a row.** RMS and peak are the highest Studio readings in dBFS before distance, room, master and limiter. Start shows milliseconds from dispatch to peak above 0.0001, then one isolated retry for a miss. Spectrum shows the strongest observed bin (one-based) / bin count and linear magnitude. Attack is the slowest estimate among the indexed cut variants in the offline 24 kHz render, in ms. It is separate from the live measurement. A dash means the test does not apply.

For a loop the join column gives live crossfades, lowest observed live RMS in dBFS after 350 ms, largest 100 ms level change in dB across the offline join, and the sample jump ratio. The lab compares the largest sample jump near the join with the recording's 99.9th percentile and flags a ratio over 2, or a level outside the source range by more than 1.5 dB. For Studio I prepared the silent cursor 650 ms before the overlap, allowed 320 ms for decoding with volume and speed at zero, then timed dispatch. In normal play each idle loop keeps one player at rest on a random cut. Its second player prepares only in the 320 ms before the crossfade. Starting before assets load can still delay or drop sound. The offline check uses the full source cut. One live pass samples one variation per name, without attempting every random combination.

The three cues of the flying bus, `to_blimp`, `from_blimp` and `wreck_flies`, were added and measured the same way on 24 December 2026. They use only recordings that were already in the list. `to_blimp` and `from_blimp` were called `to_wings` and `from_wings` until 25 December 2026; they still sound the same. The totals above are from the pass before them.

### Driving and listening checks

In a hidden Studio run on the build before the new repair contacts, trip two returned to the workshop after 376 seconds. It included the Hitchhiker, a wave and a covered bridge. The probe logged 1,515 short starts across 168 distinct names. It observed up to 17 active beds and 24 short players. No recording failed to load. No playing loop stalled across four consecutive quarter-second samples. The highest sampled output peak was -3.8 dBFS with the limiter set to -2 dB. Sound.step took 0.307 ms on average and 4.160 ms at most across 300 frames. This measures Luau work, excluding the native mixer. The hidden renderer was slow and the run does not establish device performance.

The monitor flagged 32 instances of a stopped player retaining a gain below 0.002. The kit now clears the outgoing gain at every join. The new repair contacts replace the periodic wrench effect with one wrench seating and individual jack, nut and hubcap contacts.

A second instrumented trip after the repair update took 421 seconds and ended in the workshop. It triggered all 16 tyre cues, including eight jack strokes, five nuts in each direction and one wrench seating. Across 1,659 starts and 188 distinct names, no unlisted sound, missing recording, stalled loop, limiter hit or script error was recorded. The monitor saw a -3.5 dBFS peak, 17 beds and 24 short voices at most. Over 300 frames the sound step averaged 0.132 ms and reached 0.748 ms. Two hedgehogs asked on the same frame. The kit now enforces the existing 850 ms gap for requests of the same kind regardless of distance. A targeted Studio check admitted one of two simultaneous requests, then admitted another after 940 ms. The full trip preceded that final cooldown change.

The standard first-trip command above exited 0. It returned to the workshop in 224 seconds with no script errors. Studio warned about movement before the character existed. The general probe flagged occlusion, framing, small or cut text, stalls and low frame rate. The trip confirms completion with sound enabled. Overall visuals and device performance still need review.

**Tester.** The full list advanced through all 497 names in 272.8 seconds. It skipped no entries and returned the game feed to full level. The preview monitor saw 496 signals. It missed one brief `drip` while the live game also triggered a drop. This led to two changes. The desk now prevents muted events from competing for short players, and a soft splash follows the drop. After the change, a full Weather run advanced through all 47 entries in 40.5 seconds with no missed signal or skipped name. Six additional direct selections of the drop all registered signal. Closing the panel restored the game feed. The other groups were measured individually in the final analyzer pass.

**Timing under load.** The original `tyre_pump` was 15.7 dB below the group median. After the gain and filter adjustment it started in 16.0 ms in isolation. Two sets of four starts under game load measured -45.3 to -41.0 dBFS RMS. All eight first signal readings missed 50 ms, ranging from 54.2 to 112.6 ms. In two trials the first poll already had signal but arrived late. In two others the analyzer still showed silence after 50 ms. These results do not establish end-to-end latency on player devices.


## Cue register

The seven cues of the dive (`to_dive`, `to_surface`, `sub_creak`, `danger_lantern*`) were measured alone on 2026-12-24 with `SHOW=danger_lantern,sub_creak,to_dive,to_surface bash scripts/demo.sh Sounds 60`. Their attack column is an upper bound, taken from the rows above that use the same recordings.

The cues of the six later dangers (`danger_sub_*`, `danger_other_*`, `danger_boots_*`, `danger_station*`, `danger_eye*`, `danger_light*`) were measured the same way on 2026-12-25, with the same upper bound for the attack. Four of them begin late on purpose or softly (`danger_sub_nod`, `danger_station_lick`, `danger_eye_off`, `danger_light`): none of them answers a key. `danger_light` was measured again after it was made louder.

One row per cue. Includes sign names and dispatch targets, dynamic item and dialogue names, automatic beds and passenger variants. The folk/ prefix distinguishes the separate passenger book. The 497 rows include 326 bus events, 38 UI aliases, 107 passenger variants and 26 continuous loops. Of the 471 short cues, 395 combine multiple cuts and 76 use one cut. No cue is synthesized or left silent. Names may share a mix. Actor requests such as a scared hare resolve to a voice variation before playback. Future dangers outside the current trip rotation do not count as calls.

| Cue | Group | When | Intended feel | Recordings in order | State | RMS / peak | Start / retry ms | Spectrum | Attack ms | Join | Check |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `arrive_brake` | Engine | Final 2.2 seconds before a stop | slow deceleration | brakesqueak, bench, brakesqueak, windowshake | layered | -31.6 / -20.0 | 16.9 / - | 2/128 @ 0.023915 | 50 | - | pass |
| `arrive_silence` | Engine | First quiet second standing still | room for the door to open | relay, relay | layered | -42.1 / -22.4 | 31.3 / - | 2/128 @ 0.002336 | 20 | - | pass |
| `body_creak` | Engine | Bus leans into a turn | timber under torsion | creak, bench | layered | -37.4 / -22.0 | 15.8 / - | 3/128 @ 0.016456 | 10 | - | pass |
| `break_boil` | Engine | Ride / break boil | steam escapes through a valve | steam, ratchet | layered | -33.4 / -22.3 | 16.6 / - | 5/128 @ 0.012786 | 18 | - | pass |
| `break_door` | Engine | Ride / break door | a sticking hinge | doorclunk, chain, creak | layered | -25.7 / -11.2 | 16.2 / - | 3/128 @ 0.035252 | 32 | - | pass |
| `break_lamps` | Engine | Ride / break lamps | a failing circuit | crackwood, cups, breaker | layered | -27.6 / -13.0 | 16.3 / - | 7/128 @ 0.019631 | 24 | - | pass |
| `break_tyre` | Engine | Ride / break tyre | one side drops | tyredrop, pressure, thud, windowshake | layered | -23.7 / -14.3 | 16.5 / - | 2/128 @ 0.031302 | 20 | - | pass |
| `bump` | Engine | Ride / bump | mass and inertia | thud, windowshake, bench, cups | layered | -25.4 / -11.9 | 29.7 / - | 1/128 @ 0.094444 | 4 | - | pass |
| `bus_dip` | Engine | Springs compress | mass and inertia | spring, bench, windowshake | layered | -33.8 / -18.6 | 33.0 / - | 1/128 @ 0.026827 | 16 | - | pass |
| `bus_door_open` | Engine | Ride / bus door open | air pressure releasing | doorclunk, doorair, doorclunk | layered | -29.2 / -18.5 | 29.6 / - | 8/128 @ 0.015677 | 26 | - | pass |
| `bus_door_shut` | Engine | Ride / bus door shut | a seal closing around the seats | doorhiss, doorslam | layered | -29.6 / -19.9 | 16.4 / - | 2/128 @ 0.013591 | 26 | - | pass |
| `bus_down` | Engine | Bus lands | mass and inertia | windowboom, bench, cups, airbrake | layered | -22.8 / -8.9 | 20.4 / - | 1/128 @ 0.106112 | 2 | - | pass |
| `bus_horn` | Engine | Driver sounds the horn | recognisable from the yard | horn, oldhorn, windowshake | layered | -29.1 / -19.4 | 16.0 / - | 5/128 @ 0.024677 | 12 | - | pass |
| `cobbles` | Engine | Hill road under the back axle | roughness through the floor | cobbles | loop | -34.2 / -24.7 | 16.9 / - | 2/128 @ 0.018606 | - | 1 / -40.9 / 3.7 / 0.4 | pass |
| `diesel` | Engine | Pulling under load or accelerating | strain below the bonnet | diesel | loop | -34.1 / -27.3 | 16.9 / - | 1/128 @ 0.026517 | - | 1 / -47.3 / 3.7 / 0.3 | pass |
| `engine_cough` | Engine | Cold start in the workshop | a reluctant start | cough, catch | layered | -25.3 / -16.7 | 15.7 / - | 2/128 @ 0.051688 | 8 | - | pass |
| `engine_off` | Engine | Driver leaves the parked bus | a last shudder | cough, keys | layered | -28.9 / -19.2 | 14.5 / - | 1/128 @ 0.059344 | 12 | - | pass |
| `engine_rev` | Engine | Lever moves into drive | mass and inertia | lever, airbrake | layered | -33.9 / -26.5 | 18.0 / - | 10/128 @ 0.010374 | 0 | - | pass |
| `engine_start` | Engine | Starter turns over | a heavy flywheel catching | turnkey, ignition, catch | layered | -29.0 / -15.9 | 16.6 / - | 8/128 @ 0.013264 | 46 | - | pass |
| `exhaust` | Engine | At the tailpipe while running | a soft uneven pulse at the rear | exhaust | loop | -24.9 / -18.7 | 16.9 / - | 1/128 @ 0.084865 | - | 1 / -38.0 / 4.3 / 0.6 | pass |
| `gear` | Engine | Gearbox shifts up | clutch release on a shift | gearshift, lever | layered | -34.1 / -22.1 | 16.8 / - | 3/128 @ 0.016715 | 10 | - | pass |
| `hiss` | Engine | Bus comes to rest | the bus settling | airbrake, bench | layered | -32.3 / -19.4 | 17.1 / - | 1/128 @ 0.014123 | 22 | - | pass |
| `kettle_off` | Engine | Ride / kettle off | mass and inertia | airbrake | single | -38.5 / -29.1 | 17.1 / - | 84/128 @ 0.003098 | 16 | - | pass |
| `kettle_on` | Engine | Ride / kettle on | mass and inertia | relay, steam | layered | -40.7 / -25.5 | 34.7 / - | 6/128 @ 0.005634 | 34 | - | pass |
| `kettle_ready` | Engine | Ride / kettle ready | steam announcing cocoa | steam | single | -37.2 / -27.0 | 31.9 / - | 8/128 @ 0.009256 | 38 | - | pass |
| `lever_ready` | Engine | Ride / lever ready | resistance under the paw | deskbell, deskbell | layered | -36.3 / -23.7 | 16.3 / - | 98/128 @ 0.011298 | 8 | - | pass |
| `motor` | Engine | Under the bonnet while running | steady idle under load | motor | loop | -37.0 / -25.9 | 17.0 / - | 1/128 @ 0.016142 | - | 1 / -42.5 / 2.7 / 0.5 | pass |
| `rattle` | Engine | Cabin over bumps and bends | a worn chassis | rattle | loop | -31.8 / -22.2 | 17.0 / - | 1/128 @ 0.033787 | - | 1 / -54.9 / 6.3 / 0.1 | pass |
| `suspension` | Engine | After a strong shake or bend | springs settling | tyredrop, spring, windowshake | layered | -33.6 / -25.9 | 17.3 / - | 1/128 @ 0.025765 | 16 | - | pass |
| `to_boat` | Engine | Moments / to boat | mass and inertia | lever, splashbig, rubber, airbrake, rubber, ratchet, rubber, pop, steam, chorus | layered | -22.4 / -8.8 | 16.3 / - | 3/128 @ 0.048927 | 4 | - | pass |
| `to_wheels` | Engine | Moments / to wheels | mass and inertia | lever, airbrake, rubber, ratchet, splashbig, thud, bench | layered | -24.4 / -8.2 | 33.5 / - | 2/128 @ 0.022139 | 4 | - | pass |
| `to_dive` | Engine | Moments / to dive | the lake closes over the roof | lever, airbrake, bubbles, splashbig, bubbles, creak, bubbles | layered | -26.9 / -13.3 | 8.9 / - | 3/128 @ 0.021964 | 20 | - | pass |
| `to_surface` | Engine | Moments / to surface | the first air again | lever, airbrake, bubbles, rubber, splashbig, slosh | layered | -27.8 / -12.4 | 16.9 / - | 10/128 @ 0.016253 | 20 | - | pass |
| `sub_creak` | Engine | Night / under water | the lake leans on the hull | creak, bench | layered | -35.0 / -22.3 | 17.4 / - | 4/128 @ 0.016444 | 2 | - | pass |
| `from_blimp` | Engine | Moments / from blimp | mass and inertia | lever, cloth, ratchet, hinge, airbrake, thud, bench | layered | -27.1 / -10.4 | 16.7 / - | 2/128 @ 0.024554 | 4 | - | pass |
| `to_blimp` | Engine | Moments / to blimp | mass and inertia | lever, ratchet, hinge, cloth, sheetwind, ratchet, creak, whoosh, chorus | layered | -27.2 / -13.4 | 14.4 / - | 2/128 @ 0.040862 | 4 | - | pass |
| `wheels` | Engine | Road speed with the wheels down | speed without a whine | wheels | loop | -26.5 / -16.8 | 14.1 / - | 1/128 @ 0.075308 | - | 1 / -33.4 / 1.9 / 0.5 | pass |
| `windows` | Engine | Loose glass at speed and in storms | glass held loosely | windows | loop | -31.7 / -22.1 | 14.1 / - | 2/128 @ 0.018119 | - | 1 / -62.8 / 25.4 / 0.1 | pass |
| `bridge_in` | Weather | Entering cover | instant shelter | whoosh, windowboom, drip, drip | layered | -24.4 / -16.8 | 32.4 / - | 2/128 @ 0.044973 | 12 | - | pass |
| `burner` | Weather | Fire aboard the bus | close, urgent crackles | burner | loop | -31.2 / -11.1 | 14.1 / - | 1/128 @ 0.017941 | - | 1 / -52.4 / 8.4 / 0.1 | pass |
| `crickets` | Weather | Evening on the hills | still evening | crickets | loop | -46.2 / -34.6 | 14.1 / - | 15/128 @ 0.004615 | - | 1 / -55.3 / 1.8 / 0.8 | pass |
| `doves` | Weather | Drawing up at Lantern House | a quiet welcome | doves | loop | -28.9 / -19.0 | 14.1 / - | 12/128 @ 0.031455 | - | 1 / -54.6 / 4.5 / 0.2 | pass |
| `drip` | Weather | A drop hits the floor in the hall or under cover | distance and shelter | drip, spatter | layered | -36.9 / -24.2 | 16.8 / - | 9/128 @ 0.009248 | 12 | - | pass |
| `fields` | Weather | Quiet open country | leaves in a light breeze | fields | loop | -28.4 / -12.1 | 31.7 / - | 4/128 @ 0.016097 | - | 1 / -47.0 / 2.4 / 0.1 | pass |
| `fire` | Weather | Workshop stove as Lou waves | a warm stove | fire | loop | -33.9 / -10.9 | 31.7 / - | 1/128 @ 0.012900 | - | 1 / -54.4 / 7.5 / 0.1 | pass |
| `gusts` | Weather | Wind along the road | air over the roof | gusts | loop | -26.1 / -15.4 | 31.7 / - | 2/128 @ 0.049741 | - | 1 / -43.1 / 5.7 / 0.5 | pass |
| `hall` | Weather | In the workshop or under cover | air in a tall room | hall | loop | -26.0 / -19.0 | 31.7 / - | 1/128 @ 0.083683 | - | 1 / -41.0 / 5.0 / 0.6 | pass |
| `hall_bang` | Weather | Drive / hall bang | distance and shelter | shutter, bang | layered | -32.9 / -25.1 | 16.3 / - | 2/128 @ 0.023999 | 10 | - | pass |
| `howl` | Weather | Storm closing on the roof | wind forcing its way in | howl | loop | -25.3 / -17.4 | 31.7 / - | 1/128 @ 0.090270 | - | 1 / -45.4 / 6.6 / 0.9 | pass |
| `hull` | Weather | Water against the floating bus | water against pontoons | hull | loop | -22.3 / -20.3 | 18.6 / - | 1/128 @ 0.080436 | - | 1 / -50.7 / 4.0 / 0.4 | pass |
| `low_arch` | Weather | Road / low arch | passing in the mist | spring, bench, windowshake | layered | -32.9 / -20.5 | 14.7 / - | 1/128 @ 0.016039 | 16 | - | pass |
| `low_curtain` | Weather | Road / low curtain | passing in the mist | rings, cloth | layered | -31.1 / -16.9 | 32.4 / - | 1/128 @ 0.018064 | 2 | - | pass |
| `low_drip` | Weather | Water in the mist | small movement in the mist | drip, spatter | layered | -36.6 / -28.5 | 16.6 / - | 6/128 @ 0.014661 | 12 | - | pass |
| `low_hat` | Weather | Road / low hat | passing in the mist | hat, pop, giggle | layered | -28.9 / -19.2 | 17.2 / - | 1/128 @ 0.019749 | 4 | - | pass |
| `low_lamp` | Weather | Road / low lamp | passing in the mist | screw, relay, cup | layered | -30.7 / -16.3 | 15.5 / - | 10/128 @ 0.004925 | 24 | - | pass |
| `low_phone` | Weather | Road / low phone | passing in the mist | telephone, telephone | layered | -42.9 / -31.6 | 15.6 / - | 4/128 @ 0.006096 | 8 | - | pass |
| `low_pickup` | Weather | Road / low pickup | passing in the mist | clack, static | layered | -34.1 / -19.2 | 17.0 / - | 2/128 @ 0.013829 | 8 | - | pass |
| `low_swing` | Weather | Road / low swing | passing in the mist | swing | single | -39.9 / -26.5 | 33.5 / - | 3/128 @ 0.004496 | 2 | - | pass |
| `neon` | Weather | Petrol pump during a fuel stop | a lonely lit pump | neon | loop | -36.7 / -27.0 | 18.7 / - | 3/128 @ 0.015799 | - | 1 / -40.9 / 0.6 / 0.5 | pass |
| `rainground` | Weather | Rain outside the door | exposed to open rain | rainground | loop | -24.7 / -7.3 | 18.7 / - | 1/128 @ 0.028676 | - | 1 / -36.7 / 4.2 / 0.5 | pass |
| `rainroof` | Weather | Rain heard in the cabin | safe under timber | rainroof | loop | -29.8 / -14.5 | 18.7 / - | 3/128 @ 0.027300 | - | 1 / -55.9 / 17.1 / 0.2 | pass |
| `river` | Weather | Near water on the route | a broad current | river | loop | -31.2 / -19.8 | 18.7 / - | 3/128 @ 0.021218 | - | 1 / -38.7 / 3.2 / 0.6 | pass |
| `siren` | Weather | Moments / siren | warning from far away | warning, siren | layered | -37.5 / -28.8 | 16.5 / - | 10/128 @ 0.011705 | 2 | - | pass |
| `storm` | Weather | Low lead or wave ahead | something gaining from behind | storm | loop | -27.9 / -18.3 | 16.6 / - | 1/128 @ 0.053118 | - | 1 / -50.0 / 9.9 / 0.0 | pass |
| `storm_bridge` | Weather | Reaching the covered bridge | a receding echo | creak, drip | layered | -35.6 / -23.5 | 16.8 / - | 5/128 @ 0.016077 | 46 | - | pass |
| `storm_carry` | Weather | Moments / storm carry | wind lifting the whole bus | whoosh, giggle | layered | -23.4 / -16.3 | 34.5 / - | 2/128 @ 0.057336 | 16 | - | pass |
| `storm_caught_kid` | Weather | Storm / storm caught kid | alarm at the window | cloth, splash, gasp | layered | -29.8 / -16.4 | 15.8 / - | 4/128 @ 0.016759 | 12 | - | pass |
| `storm_closes` | Weather | Storm / storm closes | pressure from all sides | boom, windowshake | layered | -21.1 / -15.0 | 32.3 / - | 1/128 @ 0.170931 | 2 | - | pass |
| `storm_drip` | Weather | Water falling from the bridge | space beneath a tall roof | spatter, drip | layered | -36.3 / -25.8 | 33.1 / - | 9/128 @ 0.011465 | 18 | - | pass |
| `storm_flash` | Weather | When lightning flashes | a split in the sky | crackwood | single | -28.3 / -18.7 | 33.6 / - | 9/128 @ 0.019015 | 38 | - | pass |
| `storm_free` | Weather | Breaking free of the storm | a breath of relief | whoosh, airbrake, chorus | layered | -26.9 / -20.8 | 16.3 / - | 1/128 @ 0.055386 | 10 | - | pass |
| `storm_hand` | Weather | Hand presses against a window | sticky glass | pane, squish | layered | -25.9 / -19.2 | 49.3 / - | 1/128 @ 0.064015 | 30 | - | pass |
| `storm_hit` | Weather | Storm strikes the bodywork | weight against the windows | thunder, windowboom, windowshake, gasp | layered | -20.3 / -14.0 | 33.1 / - | 1/128 @ 0.155055 | 16 | - | pass |
| `storm_letgo` | Weather | Hand releases the glass | rubber losing suction | pane, rubber, pop | layered | -30.4 / -23.9 | 17.4 / - | 1/128 @ 0.029130 | 14 | - | pass |
| `storm_tears` | Weather | Storm / storm tears | a sudden loss of grip | sheetwind, tear | layered | -28.9 / -20.5 | 32.8 / - | 1/128 @ 0.024370 | 0 | - | pass |
| `storm_thunder` | Weather | After the flash, at its position | pressure building | crackwood, thunder, windowshake | layered | -25.3 / -16.1 | 15.8 / - | 1/128 @ 0.059972 | 0 | - | pass |
| `thunder_far` | Weather | Storm still behind the bus | mass behind the bus | boom | single | -22.7 / -16.4 | 17.1 / - | 2/128 @ 0.051550 | 0 | - | pass |
| `thunder_near` | Weather | Weather over 70 percent | a broad crack overhead | thunder | single | -24.0 / -16.6 | 33.2 / - | 1/128 @ 0.079793 | 0 | - | pass |
| `timber` | Weather | Rain striking wood above | dry shelter above the seats | timber | loop | -35.3 / -23.4 | 16.6 / - | 4/128 @ 0.010846 | - | 1 / -41.2 / 5.5 / 0.8 | pass |
| `transformer` | Weather | Hitchhiker at the radio | interference near the radio | transformer | loop | -27.9 / -19.4 | 16.6 / - | 1/128 @ 0.056508 | - | 1 / -35.6 / 1.4 / 1.0 | pass |
| `water_float` | Weather | Water / water float | weight leaving the wheels | slosh, bubbles, rubber, pop | layered | -33.2 / -19.5 | 16.0 / - | 1/128 @ 0.017575 | 20 | - | pass |
| `water_ford` | Weather | Water / water ford | tyres pushing through spray | splashbig, splashbig | layered | -23.2 / -7.5 | 20.5 / - | 5/128 @ 0.016068 | 48 | - | pass |
| `water_lap` | Weather | Water / water lap | small waves beside the bus | slosh, bubbles | layered | -32.5 / -21.9 | 16.5 / - | 4/128 @ 0.020176 | 38 | - | pass |
| `water_puddle` | Weather | Water / water puddle | a short splash | splashbig, puddle | layered | -34.3 / -18.5 | 16.3 / - | 19/128 @ 0.003064 | 2 | - | pass |
| `underwater` | Weather | Bus dives beneath the surface | deep submerged hull resonance | underwater | loop | -34.0 / -22.0 | 18.0 / - | 1/128 @ 0.025000 | - | 1 / -56.0 / 11.8 / 0.1 | pass |
| `wind` | Weather | Moving through open country | air through a crack | wind | loop | -36.4 / -29.6 | 16.6 / - | 3/128 @ 0.013179 | - | 1 / -55.3 / 7.3 / 0.1 | pass |
| `blanket_off` | Hands | Ride / blanket off | weight in the paws | blanket, slosh | layered | -36.5 / -23.9 | 32.3 / - | 4/128 @ 0.009979 | 18 | - | pass |
| `bowl_fill` | Hands | Ride / water, the layers of water_lap in the cabin | water runs into the bowl of a fish | slosh, bubbles | layered | -32.5 / -21.9 | 16.5 / - | 4/128 @ 0.020176 | 38 | - | pass |
| `boil_done` | Hands | The engine cools down | a final breath of pressure | slosh, pressure, dribble | layered | -37.1 / -23.1 | 16.4 / - | 4/128 @ 0.013015 | 38 | - | pass |
| `boil_hiss` | Hands | Steam escapes the radiator | air and droplets under pressure | pressure, spatter | layered | -42.9 / -31.5 | 16.2 / - | 14/128 @ 0.004010 | 4 | - | pass |
| `boil_open` | Hands | Radiator hatch swings open | the seal breaks | hasp, hinge, pressure | layered | -37.2 / -25.7 | 16.2 / - | 3/128 @ 0.007580 | 24 | - | pass |
| `boil_pump` | Hands | Water pump changes direction | the plunger bites and water moves | lever, slosh, spring | layered | -39.1 / -24.5 | 16.3 / - | 3/128 @ 0.001379 | 2 | - | pass |
| `boil_ring` | Hands | Last puff from the whistle | a small airy release | pop, steam | layered | -35.6 / -26.3 | 15.5 / - | 3/128 @ 0.016027 | 32 | - | pass |
| `boil_shut` | Hands | Radiator hatch closes | a latch against steel | doorclunk, hasp | layered | -34.6 / -24.5 | 31.3 / - | 6/128 @ 0.011761 | 34 | - | pass |
| `clink` | Hands | Moments / clink | weight in the paws | cups, cup | layered | -34.8 / -19.0 | 15.3 / - | 5/128 @ 0.006830 | 14 | - | pass |
| `coffee` | Hands | Moments / coffee | weight in the paws | clack, pour, cup, spoon | layered | -29.5 / -12.9 | 32.5 / - | 9/128 @ 0.030119 | 12 | - | pass |
| `curl` | Hands | Ride / curl | weight in the paws | zip, fall, blanket | layered | -26.6 / -17.8 | 16.5 / - | 2/128 @ 0.030262 | 4 | - | pass |
| `curtain` | Hands | Ride / curtain | weight in the paws | rings, cloth | layered | -31.5 / -16.9 | 33.5 / - | 1/128 @ 0.029077 | 2 | - | pass |
| `danger_fire` | Hands | Ride / danger fire | early warning | match, ticks | layered | -32.4 / -16.0 | 17.0 / - | 6/128 @ 0.004141 | 20 | - | pass |
| `danger_fire_breath` | Hands | Dangers / danger fire breath | early warning | whoosh, crackwood | layered | -33.5 / -25.3 | 16.1 / - | 2/128 @ 0.011661 | 10 | - | pass |
| `danger_fire_foam` | Hands | Dangers / danger fire foam | a sudden blanket of foam | foam, pressure | layered | -31.8 / -22.1 | 17.2 / - | 20/128 @ 0.008626 | 12 | - | pass |
| `danger_fire_hiss` | Hands | Dangers / danger fire hiss | escaping pressure | pressure, relay | layered | -31.6 / -13.3 | 20.5 / - | 2/128 @ 0.022957 | 18 | - | pass |
| `danger_fire_mug` | Hands | Mug disappears in a puff of steam | warmth against enamel | cup, pressure, spatter | layered | -32.3 / -16.5 | 16.0 / - | 11/128 @ 0.004215 | 24 | - | pass |
| `danger_fire_on` | Hands | Dangers / danger fire on | early warning | match, whoosh, crackwood | layered | -30.3 / -12.0 | 32.2 / - | 6/128 @ 0.026075 | 20 | - | pass |
| `danger_fire_pop` | Hands | Dangers / danger fire pop | early warning | crackwood | single | -38.7 / -28.1 | 15.7 / - | 38/128 @ 0.006893 | 18 | - | pass |
| `danger_friend` | Hands | Ride / danger friend | early warning | breath, coo | layered | -34.8 / -23.5 | 16.9 / - | 9/128 @ 0.008867 | 18 | - | pass |
| `danger_hitch_again` | Hands | Dangers / danger hitch again | early warning | static, alienbuzz, growl, static | layered | -33.7 / -24.4 | 34.6 / - | 3/128 @ 0.017012 | 0 | - | pass |
| `danger_hitch_cocoa` | Hands | Hitchhiker accepts cocoa | a sip and an exhale | cup, sip, sigh | layered | -35.6 / -21.3 | 33.1 / - | 29/128 @ 0.009193 | 28 | - | pass |
| `danger_hitch_friend` | Hands | The hitchhiker leaves as a friend | a distant relieved answer | breathy, purr | layered | -31.9 / -23.0 | 16.3 / - | 2/128 @ 0.029564 | 2 | - | pass |
| `danger_hitch_hum` | Hands | Interference from the hitchhiker | uncertain radio reception | static, growl, static | layered | -33.8 / -24.4 | 33.0 / - | 3/128 @ 0.017042 | 0 | - | pass |
| `danger_hitch_roof` | Hands | Dangers / danger hitch roof | early warning | windowboom, windowshake, foot | layered | -25.2 / -14.6 | 15.6 / - | 1/128 @ 0.105686 | 2 | - | pass |
| `danger_hitch_seen` | Hands | Dangers / danger hitch seen | early warning | warning, windowshake, static | layered | -29.5 / -24.5 | 33.2 / - | 2/128 @ 0.035832 | 0 | - | pass |
| `danger_hitch_step` | Hands | Dangers / danger hitch step | a foot directly overhead | puddle, giant | layered | -27.0 / -12.2 | 20.4 / - | 2/128 @ 0.040810 | 2 | - | pass |
| `danger_hitchhiker` | Hands | Ride / danger hitchhiker | early warning | sheetwind, deskbell | layered | -29.5 / -24.5 | 33.3 / - | 2/128 @ 0.035832 | 0 | - | pass |
| `danger_kind` | Hands | Ride / danger kind | early warning | purr, coo | layered | -36.4 / -22.5 | 15.9 / - | 9/128 @ 0.009470 | 8 | - | pass |
| `danger_knock` | Hands | Finger meets the glass | a finger outside the window | glasstap, knock, pane | layered | -26.2 / -19.7 | 15.2 / - | 2/128 @ 0.060357 | 34 | - | pass |
| `danger_sub_in` | Hands | Substitute / here | a puff of chalk, a small bell: class | whoosh, deskbell | layered | -36.8 / -25.9 | 9.6 / - | 1/128 @ 0.012807 | 30 | - | pass |
| `danger_sub_step` | Hands | Substitute / walks | sensible shoes, slowly | foot | single | -28.0 / -16.3 | 16.5 / - | 3/128 @ 0.008461 | 30 | - | pass |
| `danger_sub_nod` | Hands | Substitute / right | content, turns a page | coo, paper | layered | -37.9 / -23.7 | 100.2 / - | 10/128 @ 0.008966 | 30 | - | late |
| `danger_sub_turn` | Hands | Substitute / wrong | the neck turns round | creak, coo | layered | -31.4 / -14.9 | 17.1 / - | 2/128 @ 0.010296 | 30 | - | pass |
| `danger_sub_out` | Hands | Substitute / leaves | a cloud of chalk | whoosh | single | -34.7 / -33.6 | 16.9 / - | 1/128 @ 0.022729 | 30 | - | pass |
| `danger_other_on` | Hands | Other Bus / wrong | it stays | giant | single | -23.0 / -17.5 | 15.9 / - | 1/128 @ 0.134197 | 30 | - | pass |
| `danger_other_off` | Hands | Other Bus / right | its lights go on, it turns away | relay, whoosh | layered | -30.2 / -16.7 | 15.8 / - | 13/128 @ 0.005199 | 30 | - | pass |
| `danger_boots_step` | Hands | Wet prints / one more | one wet step | puddle, squish | layered | -31.2 / -15.2 | 16.5 / - | 2/128 @ 0.004581 | 30 | - | pass |
| `danger_boots_off` | Hands | Wet prints / right | it hops off and is out | pop, doorclunk | layered | -31.9 / -22.6 | 15.8 / - | 3/128 @ 0.027584 | 30 | - | pass |
| `danger_boots_sit` | Hands | Wet prints / wrong | a cushion sinks, a cold draught | leather, sheetwind | layered | -30.5 / -20.2 | 15.6 / - | 2/128 @ 0.031716 | 30 | - | pass |
| `danger_falsestation` | Hands | Wrong station / sign | its bell, too low | pumpbell, relay | layered | -35.6 / -21.1 | 17.3 / - | 40/128 @ 0.008118 | 30 | - | pass |
| `danger_station_off` | Hands | Wrong station / right | one lamp after the other | relay, relay, relay | layered | -31.7 / -14.2 | 16.7 / - | 1/128 @ 0.003739 | 30 | - | pass |
| `danger_station_lick` | Hands | Wrong station / wrong | once across the glass | squish, windowshake | layered | -27.7 / -15.4 | 101.1 / - | 1/128 @ 0.071544 | 30 | - | late |
| `danger_eye` | Hands | Big Eye / sign | very large, very calm | giant, bubbles | layered | -26.8 / -22.4 | 9.7 / - | 1/128 @ 0.080168 | 30 | - | pass |
| `danger_eye_look` | Hands | Big Eye / wrong | it leans against the glass | creak, boom | layered | -28.4 / -22.4 | 9.8 / - | 1/128 @ 0.057441 | 30 | - | pass |
| `danger_eye_off` | Hands | Big Eye / right | it sinks away | slosh | single | -31.0 / -21.5 | 100.7 / - | 4/128 @ 0.028164 | 30 | - | late |
| `danger_light_right` | Hands | Two lights / right | the real one greets | handbell, handbell | layered | -27.0 / -17.8 | 10.1 / - | 35/128 @ 0.038412 | 30 | - | pass |
| `danger_light_scrape` | Hands | Two lights / wrong | stone along the hull | chain, thud | layered | -29.8 / -26.3 | 17.1 / - | 1/128 @ 0.039020 | 30 | - | pass |
| `danger_light` | Hands | Two lights / sign | a foghorn, far off | siren | single | -35.6 / -29.6 | 307.0 / - | 3/128 @ 0.014364 | 30 | - | late |
| `danger_otherbus` | Hands | Other Bus / sign | a low horn, then air brakes | oldhorn, airbrake | layered | -32.6 / -23.0 | 23.3 / - | 4/128 @ 0.020727 | 30 | - | pass |
| `danger_substitute` | Hands | Substitute / sign | a key turns, a door, chatter | turnkey, doorclunk, chatter | layered | -29.4 / -21.0 | 60.5 / - | 6/128 @ 0.029062 | 30 | - | late |
| `danger_boots` | Hands | Wet prints / sign | two heavy wet steps, a creak | foot, puddle, foot, creak | layered | -26.3 / -15.4 | 23.4 / - | 2/128 @ 0.025357 | 30 | - | pass |
| `wipers` | Engine | Panel / wipers | one stroke over the wet glass and back | wiper, cloth | layered | -21.5 / -17.2 | 75.0 / - | 1/128 @ 0.137034 | 30 | - | late |
| `danger_lantern` | Hands | Lantern Fish / sign | something very big, far away | boom, creak | layered | -24.7 / -19.2 | 16.7 / - | 1/128 @ 0.093627 | 0 | - | pass |
| `danger_lantern_near` | Hands | Lantern Fish / here | it comes to look | bubbles, boom | layered | -27.5 / -21.5 | 17.5 / - | 1/128 @ 0.036440 | 20 | - | pass |
| `danger_lantern_by` | Hands | Lantern Fish / dark | it passes | bubbles, slosh | layered | -31.2 / -21.5 | 23.9 / - | 3/128 @ 0.022178 | 20 | - | pass |
| `danger_lantern_gulp` | Hands | Lantern Fish / takes a lamp | soft and round, no bite | thud, pop, bubbles | layered | -23.3 / -16.6 | 16.7 / - | 2/128 @ 0.051285 | 20 | - | pass |
| `danger_marshmallow` | Hands | Dangers / danger marshmallow | early warning | pop, squish | layered | -29.3 / -18.2 | 17.2 / - | 1/128 @ 0.014059 | 24 | - | pass |
| `danger_right` | Hands | Ride / danger right | early warning | sigh | single | -34.2 / -24.0 | 15.8 / - | 1/128 @ 0.029848 | 0 | - | pass |
| `danger_tapper` | Hands | Ride / danger tapper | early warning | glasstap, glasstap, glasstap | layered | -23.8 / -15.9 | 17.4 / - | 1/128 @ 0.075203 | 32 | - | pass |
| `danger_tapper_in` | Hands | Dangers / danger tapper in | a visitor too close | pane, whoosh, gasp | layered | -23.5 / -16.4 | 16.3 / - | 1/128 @ 0.015183 | 22 | - | pass |
| `danger_tapper_oh` | Hands | Dangers / danger tapper oh | early warning | breath, coo, cloth | layered | -31.1 / -20.1 | 33.7 / - | 5/128 @ 0.018389 | 18 | - | pass |
| `danger_tapper_sneeze` | Hands | Dangers / danger tapper sneeze | early warning | sneeze, pane, sniff | layered | -38.5 / -30.2 | 16.3 / - | 4/128 @ 0.008082 | 10 | - | pass |
| `danger_tapper_song` | Hands | The warm Tapper touches glass | one gentle knuckle tap | glasstap, knock | layered | -35.4 / -27.9 | 33.8 / - | 1/128 @ 0.023988 | 36 | - | pass |
| `danger_tapper_warm` | Hands | The Tapper wraps up | cloth around a small creature | blanket, purr | layered | -37.0 / -24.3 | 16.5 / - | 4/128 @ 0.014491 | 22 | - | pass |
| `danger_wrong` | Hands | Ride / danger wrong | early warning | windowboom, gasp, cups | layered | -23.9 / -14.3 | 16.4 / - | 1/128 @ 0.061744 | 2 | - | pass |
| `door_creak` | Hands | A schoolbag strains in the door | leather pulling at a seam | leather, creak | layered | -33.8 / -24.2 | 17.2 / - | 1/128 @ 0.037113 | 0 | - | pass |
| `door_land` | Hands | Schoolbag hits the floor | a heavy bag with loose buckles | thud, leather, keys | layered | -30.3 / -23.0 | 16.3 / - | 1/128 @ 0.046999 | 4 | - | pass |
| `door_pop` | Hands | The jam releases | sudden loss of resistance | pop, rubber, doorhiss | layered | -31.2 / -19.7 | 15.6 / - | 2/128 @ 0.006240 | 18 | - | pass |
| `door_squeak` | Hands | A swimming ring compresses | rubber stretching under pressure | bench, rubber | layered | -35.1 / -20.6 | 16.7 / - | 2/128 @ 0.018009 | 8 | - | pass |
| `door_swish` | Hands | The freed door swings | air and sliding metal | doorhiss, doorair | layered | -39.7 / -30.1 | 15.6 / - | 10/128 @ 0.007605 | 26 | - | pass |
| `gate_knock` | Hands | Ride / gate knock | weight in the paws | knock | single | -21.6 / -14.5 | 16.2 / - | 1/128 @ 0.061723 | 42 | - | pass |
| `getup` | Hands | Ride / getup | weight in the paws | zip, sigh | layered | -33.3 / -22.8 | 29.8 / - | 1/128 @ 0.013039 | 0 | - | pass |
| `knock` | Hands | Ride / knock | weight in the paws | knock | single | -24.1 / -17.1 | 15.3 / - | 1/128 @ 0.073162 | 32 | - | pass |
| `lamp_on` | Hands | Ride / lamp on | the latch closing | screw, relay, cup | layered | -37.0 / -15.4 | 33.1 / - | 24/128 @ 0.004394 | 24 | - | pass |
| `lamp_out` | Hands | Ride / lamp out | a failing light | breaker, cup | layered | -27.4 / -13.6 | 31.4 / - | 1/128 @ 0.029485 | 10 | - | pass |
| `lamps_back` | Hands | Trouble / lamps back | weight in the paws | screw, relay, cup | layered | -30.2 / -13.5 | 17.0 / - | 1/128 @ 0.005284 | 24 | - | pass |
| `lamps_branch` | Hands | A branch comes free of the lamp | a dry snap followed by leaves | crackwood, leaves | layered | -35.4 / -27.0 | 16.6 / - | 7/128 @ 0.004156 | 24 | - | pass |
| `lamps_done` | Hands | Both lamps light steadily | the switch holds | breaker, zap, pane | layered | -34.1 / -20.3 | 33.8 / - | 1/128 @ 0.009080 | 10 | - | pass |
| `lamps_fail` | Hands | Trouble / lamps fail | weight in the paws | breaker, relay | layered | -30.2 / -14.4 | 33.1 / - | 2/128 @ 0.055770 | 10 | - | pass |
| `lamps_flicker` | Hands | Replacement bulb flickers | brief electrical contact | relay, zap, relay | layered | -38.0 / -22.0 | 15.8 / - | 13/128 @ 0.004151 | 30 | - | pass |
| `lamps_kite` | Hands | Kite comes free of the lamp | thin paper taking wind | paper, sheetwind | layered | -37.4 / -20.8 | 17.2 / - | 1/128 @ 0.005669 | 14 | - | pass |
| `lamps_new` | Hands | Fresh bulb lifts from the crate | fragile glass beside wood | glasstap, paper, pane | layered | -35.5 / -25.3 | 17.0 / - | 1/128 @ 0.021695 | 24 | - | pass |
| `lamps_open` | Hands | Lamp housing opens | the metal keeper lifts | hasp, hinge | layered | -38.4 / -27.3 | 16.7 / - | 9/128 @ 0.006123 | 18 | - | pass |
| `lamps_out` | Hands | Old bulb twists out | glass brushing the socket | screw, glasstap | layered | -36.6 / -21.4 | 33.4 / - | 3/128 @ 0.007147 | 2 | - | pass |
| `lamps_shut` | Hands | Lamp housing snaps shut | two small catches | clack, hasp | layered | -29.8 / -16.3 | 32.3 / - | 3/128 @ 0.013032 | 10 | - | pass |
| `lou_in` | Hands | Moments / lou in | weight in the paws | airbrake, bench | layered | -29.2 / -16.7 | 34.5 / - | 2/128 @ 0.023103 | 26 | - | pass |
| `mess_clean` | Hands | Last stroke removes a spill | weight in the paws | mop, slosh | layered | -33.7 / -19.2 | 16.4 / - | 12/128 @ 0.025234 | 10 | - | pass |
| `mess_spill` | Hands | New spill on the floor | weight in the paws | splash, cup | layered | -28.9 / -13.1 | 17.3 / - | 1/128 @ 0.030887 | 2 | - | pass |
| `mischief_bags` | Hands | Ride / mischief bags | a small giveaway | leather, whoosh, leather | layered | -29.9 / -20.2 | 16.4 / - | 2/128 @ 0.011544 | 0 | - | pass |
| `mischief_fight` | Hands | Ride / mischief fight | a small giveaway | pat, coo, pat, coo | layered | -26.0 / -18.9 | 16.8 / - | 2/128 @ 0.038800 | 36 | - | pass |
| `mischief_honk` | Hands | Ride / mischief honk | a small giveaway | horn, horn | layered | -33.1 / -27.4 | 33.4 / - | 11/128 @ 0.014884 | 4 | - | pass |
| `mischief_spill` | Hands | Ride / mischief spill | a small giveaway | cups, splash | layered | -28.0 / -11.7 | 16.6 / - | 12/128 @ 0.020640 | 14 | - | pass |
| `mischief_window` | Hands | Ride / mischief window | a small giveaway | windowboom | single | -22.7 / -14.4 | 16.9 / - | 2/128 @ 0.059623 | 2 | - | pass |
| `mug_fill` | Hands | Cocoa starts filling a mug | liquid against enamel | clack, pour | layered | -28.5 / -14.6 | 17.3 / - | 9/128 @ 0.016906 | 12 | - | pass |
| `mug_full` | Hands | Mug reaches capacity | a short clink at the rim | spoon, cup | layered | -35.8 / -19.5 | 16.7 / - | 14/128 @ 0.015421 | 20 | - | pass |
| `no` | Hands | Ride / no | weight in the paws | cloth, enamel | layered | -32.7 / -25.0 | 16.8 / - | 2/128 @ 0.022959 | 16 | - | pass |
| `nozzle_in` | Hands | Ride / nozzle in | weight in the paws | nozzle, slosh | layered | -34.3 / -18.3 | 33.7 / - | 4/128 @ 0.015777 | 26 | - | pass |
| `nozzle_out` | Hands | Ride / nozzle out | weight in the paws | nozzle | single | -26.3 / -17.0 | 32.3 / - | 5/128 @ 0.011515 | 20 | - | pass |
| `places_bolt` | Hands | Places / places bolt | life beyond the bus | ratchet | single | -29.5 / -14.7 | 16.3 / - | 47/128 @ 0.002210 | 8 | - | pass |
| `places_chalk` | Hands | Places / places chalk | life beyond the bus | crayon | single | -30.4 / -18.7 | 17.1 / - | 7/128 @ 0.015958 | 8 | - | pass |
| `places_cord` | Hands | Places / places cord | life beyond the bus | pullchain | single | -30.3 / -20.0 | 33.5 / - | 9/128 @ 0.010455 | 24 | - | pass |
| `places_crane_off` | Hands | Places / places crane off | life beyond the bus | ratchet, thud | layered | -31.1 / -21.4 | 15.5 / - | 2/128 @ 0.011810 | 14 | - | pass |
| `places_crane_on` | Hands | Places / places crane on | life beyond the bus | relay, ratchet | layered | -31.7 / -16.5 | 15.2 / - | 22/128 @ 0.012130 | 34 | - | pass |
| `places_door_open` | Hands | Places / places door open | life beyond the bus | clack, creak | layered | -26.6 / -11.3 | 15.9 / - | 3/128 @ 0.032365 | 12 | - | pass |
| `places_door_shut` | Hands | Places / places door shut | life beyond the bus | creak, thud | layered | -29.1 / -18.6 | 16.5 / - | 1/128 @ 0.032315 | 34 | - | pass |
| `places_gate_open` | Hands | Places / places gate open | life beyond the bus | chain, bough, halldoor, bang | layered | -24.0 / -15.2 | 33.1 / - | 1/128 @ 0.054195 | 44 | - | pass |
| `places_gate_shut` | Hands | Places / places gate shut | life beyond the bus | bough, bang | layered | -21.5 / -14.0 | 17.2 / - | 1/128 @ 0.105243 | 12 | - | pass |
| `places_glass_tap` | Hands | Places / places glass tap | life beyond the bus | glasstap, glasstap, glasstap | layered | -25.2 / -16.3 | 16.1 / - | 3/128 @ 0.016340 | 32 | - | pass |
| `places_hatch_chain` | Hands | Places / places hatch chain | life beyond the bus | chain, chain, ratchet | layered | -32.6 / -21.5 | 17.5 / - | 43/128 @ 0.017123 | 20 | - | pass |
| `places_hatch_thud` | Hands | Places / places hatch thud | life beyond the bus | bang, thud | layered | -21.0 / -14.8 | 16.6 / - | 1/128 @ 0.093930 | 6 | - | pass |
| `places_huh` | Hands | Places / places huh | life beyond the bus | breathy, coo | layered | -35.0 / -22.7 | 17.1 / - | 7/128 @ 0.010928 | 8 | - | pass |
| `places_kettle` | Hands | Places / places kettle | life beyond the bus | steam | single | -35.6 / -25.4 | 33.2 / - | 8/128 @ 0.012973 | 38 | - | pass |
| `places_part_lift` | Hands | Places / places part lift | life beyond the bus | chain, creak | layered | -31.8 / -18.7 | 16.8 / - | 4/128 @ 0.014499 | 20 | - | pass |
| `places_part_on` | Hands | Places / places part on | life beyond the bus | thud, ratchet | layered | -28.2 / -21.3 | 16.9 / - | 1/128 @ 0.047370 | 4 | - | pass |
| `places_school_bell` | Hands | Places / places school bell | life beyond the bus | handbell | single | -26.1 / -16.7 | 15.6 / - | 50/128 @ 0.042247 | 14 | - | pass |
| `point` | Hands | Ride / point | weight in the paws | pop, pat | layered | -32.0 / -22.6 | 16.6 / - | 4/128 @ 0.013486 | 30 | - | pass |
| `prank_box` | Hands | A friend gets stuck in the box | a lid snapping shut | hinge, thud, hasp, giggle | layered | -24.8 / -19.1 | 16.2 / - | 1/128 @ 0.088768 | 10 | - | pass |
| `prank_foam` | Hands | Ride / prank foam | surprise without a scare | foam, giggle | layered | -32.0 / -25.1 | 20.6 / - | 15/128 @ 0.012556 | 12 | - | pass |
| `prank_hat` | Hands | Ride / prank hat | surprise without a scare | hat, pop, giggle | layered | -30.6 / -20.4 | 17.5 / - | 1/128 @ 0.019749 | 4 | - | pass |
| `prank_sat` | Hands | Ride / prank sat | surprise without a scare | fall, bench, giggle | layered | -26.9 / -11.9 | 16.3 / - | 5/128 @ 0.041724 | 14 | - | pass |
| `put_back` | Hands | Ride / put back | weight in the paws | thud, cloth | layered | -34.0 / -26.1 | 34.1 / - | 1/128 @ 0.023359 | 2 | - | pass |
| `rack_aside` | Hands | Ride / rack aside | cloth on a hook | rings | single | -30.0 / -17.9 | 15.4 / - | 1/128 @ 0.034486 | 2 | - | pass |
| `rack_dry` | Hands | Ride / rack dry | fabric off a warm rack | cloth, pullchain | layered | -35.8 / -28.4 | 16.9 / - | 3/128 @ 0.012577 | 12 | - | pass |
| `rack_hang` | Hands | Ride / rack hang | a damp weight on a hook | rings, blanket, drip | layered | -31.3 / -25.7 | 16.6 / - | 2/128 @ 0.017371 | 2 | - | pass |
| `radio_crackle` | Hands | Ride / radio crackle | weight in the paws | static, static | layered | -39.2 / -30.7 | 16.1 / - | 13/128 @ 0.005592 | 28 | - | pass |
| `ratchet` | Hands | Wrench seats before the first nut | resistance and release | ratchet | single | -32.1 / -16.8 | 16.0 / - | 69/128 @ 0.008927 | 8 | - | pass |
| `rope` | Hands | Ride / rope | weight in the paws | whoosh, rope, giggle, fall | layered | -26.9 / -18.3 | 14.6 / - | 2/128 @ 0.039123 | 6 | - | pass |
| `station_in` | Hands | Ride / station in | weight in the paws | pumpbell, zap, pumpbell | layered | -31.1 / -21.7 | 16.5 / - | 66/128 @ 0.017699 | 28 | - | pass |
| `station_out` | Hands | Ride / station out | weight in the paws | pumpbell | single | -36.9 / -26.4 | 17.5 / - | 62/128 @ 0.010562 | 30 | - | pass |
| `station_spill` | Hands | Ride / station spill | weight in the paws | splashbig, gasp | layered | -31.9 / -14.5 | 16.6 / - | 6/128 @ 0.005991 | 30 | - | pass |
| `step_dirt` | Hands | A boot lands on soft ground | rubber sole on the surface | dirt, foot | layered | -38.1 / -27.7 | 15.8 / - | 7/128 @ 0.003377 | 2 | - | pass |
| `step_grass` | Hands | A boot lands on the verge | rubber sole on the surface | leaves, foot | layered | -40.8 / -28.7 | 16.4 / - | 1/128 @ 0.003843 | 2 | - | pass |
| `step_in` | Hands | Moments / step in | rubber sole on the surface | plank, creak | layered | -33.5 / -20.8 | 16.5 / - | 6/128 @ 0.003182 | 2 | - | pass |
| `step_out` | Hands | Moments / step out | rubber sole on the surface | plank, puddle | layered | -31.4 / -16.8 | 33.4 / - | 2/128 @ 0.009343 | 2 | - | pass |
| `step_stone` | Hands | A boot lands in a paved yard | rubber sole on the surface | foot, dirt | layered | -36.2 / -25.4 | 16.9 / - | 1/128 @ 0.004832 | 2 | - | pass |
| `step_tin` | Hands | A boot lands on the bus roof | rubber sole on the surface | enamel, foot | layered | -34.1 / -23.6 | 16.3 / - | 2/128 @ 0.015247 | 2 | - | pass |
| `step_wet` | Hands | A boot lands on stone after rain | rubber sole on the surface | foot, puddle | layered | -39.2 / -24.4 | 34.0 / - | 2/128 @ 0.006533 | 2 | - | pass |
| `step_wood` | Hands | A boot lands inside on planks | rubber sole on the surface | foot, plank, creak | layered | -35.8 / -22.4 | 16.9 / - | 1/128 @ 0.006562 | 2 | - | pass |
| `take_alien` | Hands | Ride / take alien | a material in the paw | squish, chatter | layered | -29.2 / -14.0 | 16.3 / - | 2/128 @ 0.030864 | 6 | - | pass |
| `take_bag` | Hands | Ride / take bag, same cue as take_blanket | a soft bundle | blanket, cloth | layered | -31.9 / -27.1 | 15.5 / - | 1/128 @ 0.035266 | 18 | - | pass |
| `take_rag` | Hands | Ride / take the cloth, same cue as take_blanket | a soft bundle | blanket, cloth | layered | -31.9 / -27.1 | 15.5 / - | 1/128 @ 0.035266 | 18 | - | pass |
| `take_blanket` | Hands | Crew / take blanket | a soft bundle | blanket, cloth | layered | -31.9 / -27.1 | 15.5 / - | 1/128 @ 0.035266 | 18 | - | pass |
| `take_bread` | Hands | Ride / take bread | a material in the paw | paper | single | -36.3 / -17.6 | 33.4 / - | 9/128 @ 0.006473 | 14 | - | pass |
| `take_broom` | Hands | Ride / take broom | a wooden shaft and bristles | plank, swing | layered | -33.3 / -18.6 | 16.5 / - | 4/128 @ 0.002105 | 0 | - | pass |
| `take_can` | Hands | Ride / take can | an awkward metal load | nozzle, slosh | layered | -32.1 / -23.7 | 16.4 / - | 4/128 @ 0.009825 | 26 | - | pass |
| `take_candy` | Hands | Ride / take candy | a wrapped sweet from the jar | paper | single | -38.3 / -19.6 | 33.4 / - | 9/128 @ 0.006473 | 14 | - | pass |
| `take_cocoa` | Hands | Ride / take cocoa | an enamel rim | cup, spoon | layered | -28.8 / -13.3 | 17.3 / - | 11/128 @ 0.005954 | 24 | - | pass |
| `take_cork` | Hands | Ride / take cork | a material in the paw | pop | single | -30.6 / -25.5 | 33.2 / - | 5/128 @ 0.016953 | 22 | - | pass |
| `take_extinguisher` | Hands | Ride / take extinguisher | a material in the paw | nozzle, chain | layered | -34.2 / -23.1 | 16.9 / - | 4/128 @ 0.014910 | 20 | - | pass |
| `take_kid` | Hands | Ride / take kid | a material in the paw | blanket | single | -33.2 / -21.1 | 33.7 / - | 3/128 @ 0.013878 | 22 | - | pass |
| `take_medicine` | Hands | Ride / take medicine, same cue as take_can | the bottle from the medicine box | nozzle, slosh | layered | -32.1 / -23.7 | 16.4 / - | 4/128 @ 0.009825 | 26 | - | pass |
| `take_mop` | Hands | Ride / take mop | a material in the paw | plank, mop | layered | -35.1 / -21.7 | 16.1 / - | 6/128 @ 0.000654 | 0 | - | pass |
| `take_nozzle` | Hands | Ride / take nozzle | a material in the paw | nozzle, slosh | layered | -27.1 / -18.7 | 15.2 / - | 3/128 @ 0.054186 | 26 | - | pass |
| `take_part` | Hands | Ride / take part | an uneven load | chain, thud | layered | -34.6 / -26.8 | 16.7 / - | 2/128 @ 0.015647 | 20 | - | pass |
| `take_plank` | Hands | Ride / take plank | a material in the paw | plank, thud | layered | -28.2 / -15.8 | 16.6 / - | 4/128 @ 0.004016 | 2 | - | pass |
| `take_water` | Hands | Ride / take water, same cue as take_can | the jug for the bowls of the fish | nozzle, slosh | layered | -32.1 / -23.7 | 16.4 / - | 4/128 @ 0.009825 | 26 | - | pass |
| `take_wet` | Hands | Ride / take wet | a material in the paw | blanket, slosh | layered | -32.4 / -22.3 | 16.1 / - | 2/128 @ 0.020184 | 22 | - | pass |
| `tank_full` | Hands | Ride / tank full | weight in the paws | pumpbell, clack | layered | -26.7 / -15.7 | 31.8 / - | 2/128 @ 0.043095 | 24 | - | pass |
| `trouble_bubble` | Hands | Trouble / trouble bubble | effort and progress | pop, squish | layered | -29.5 / -21.3 | 16.9 / - | 3/128 @ 0.011015 | 30 | - | pass |
| `trouble_done` | Hands | Ride / trouble done | effort and progress | thud, chorus | layered | -26.2 / -22.0 | 16.3 / - | 1/128 @ 0.079790 | 4 | - | pass |
| `trouble_plank_down` | Hands | Trouble / trouble plank down | effort and progress | plank, puddle | layered | -27.4 / -14.9 | 16.3 / - | 10/128 @ 0.001599 | 2 | - | pass |
| `trouble_plank_up` | Hands | Trouble / trouble plank up | effort and progress | plank, creak | layered | -30.6 / -18.0 | 34.2 / - | 5/128 @ 0.003169 | 2 | - | pass |
| `trouble_saw_a` | Hands | Trouble / trouble saw a | teeth biting wood | saw, creak | layered | -30.5 / -20.2 | 16.4 / - | 1/128 @ 0.027199 | 16 | - | pass |
| `trouble_saw_b` | Hands | Trouble / trouble saw b | a return stroke | saw, crackwood | layered | -32.2 / -23.3 | 16.1 / - | 1/128 @ 0.013919 | 26 | - | pass |
| `trouble_tree_roll` | Hands | Trouble / trouble tree roll | heavy timber rolling away | crackwood, bough, giant | layered | -24.6 / -14.0 | 16.5 / - | 1/128 @ 0.063101 | 34 | - | pass |
| `tyre_away` | Hands | Old tyre leaves the axle | weight rolling free | tyredrop, whoosh, rubber | layered | -32.5 / -18.6 | 16.6 / - | 2/128 @ 0.013430 | 20 | - | pass |
| `tyre_cap_land` | Hands | Hubcap lands face up | a hollow dish settling | lid, enamel, enamel | layered | -31.7 / -20.0 | 33.0 / - | 6/128 @ 0.012906 | 2 | - | pass |
| `tyre_cap_off` | Hands | Hubcap comes off the wheel | thin metal breaks free | hasp, lid | layered | -35.4 / -27.1 | 16.6 / - | 8/128 @ 0.008149 | 18 | - | pass |
| `tyre_cap_up` | Hands | Hubcap lifts from the ground | a rim tipping upright | enamel, lid | layered | -31.6 / -23.0 | 16.4 / - | 4/128 @ 0.009788 | 2 | - | pass |
| `tyre_done` | Hands | Hubcap clips back into place | a firm final seat | doorclunk, lid, spring | layered | -35.8 / -26.4 | 16.0 / - | 7/128 @ 0.008946 | 28 | - | pass |
| `tyre_flop` | Hands | Old tyre falls flat | a heavy soft landing | tyredrop, thud, pressure | layered | -28.0 / -21.1 | 16.6 / - | 2/128 @ 0.009312 | 20 | - | pass |
| `tyre_hop` | Hands | Spare bounces off its stand | a small upward rebound | tyredrop, spring | layered | -33.1 / -22.7 | 16.3 / - | 3/128 @ 0.042830 | 14 | - | pass |
| `tyre_jack` | Hands | Jack takes the axle weight | steel under tension | gearshift, ratchet, spring | layered | -30.1 / -21.6 | 32.1 / - | 2/128 @ 0.030792 | 12 | - | pass |
| `tyre_nail` | Hands | Nail falls to the road | a tiny sharp bounce | coin, keys | layered | -38.5 / -22.9 | 33.3 / - | 27/128 @ 0.010404 | 0 | - | pass |
| `tyre_nut_in` | Hands | A nut drops into the hubcap | a small hard ping | enamel, coin | layered | -32.4 / -20.4 | 17.3 / - | 4/128 @ 0.014452 | 0 | - | pass |
| `tyre_nut_off` | Hands | Wheel nut comes loose | a last turn under load | ratchet, screw | layered | -40.2 / -25.0 | 16.4 / - | 74/128 @ 0.001606 | 8 | - | pass |
| `tyre_nut_on` | Hands | Nut tightens on the wheel | a short stop against steel | ratchet, clack | layered | -30.7 / -19.5 | 17.1 / - | 3/128 @ 0.011466 | 10 | - | pass |
| `tyre_nut_up` | Hands | A nut lifts from the dish | metal sliding over metal | keys, enamel | layered | -36.3 / -24.7 | 16.6 / - | 3/128 @ 0.007882 | 8 | - | pass |
| `tyre_on` | Hands | Spare seats on the hub | a heavy close fit | thud, tyredrop, chain | layered | -30.2 / -18.4 | 16.4 / - | 4/128 @ 0.036904 | 4 | - | pass |
| `tyre_pump` | Hands | Jack handle reverses | a short hydraulic stroke | ratchet, doorhiss | layered | -41.6 / -27.8 | 16.0 / - | 16/128 @ 0.000966 | 10 | - | pass |
| `tyre_ring` | Hands | Old tyre spins around a post | rubber under sideways load | tyredrop, rubber, leather | layered | -33.1 / -19.0 | 16.5 / - | 3/128 @ 0.004841 | 18 | - | pass |
| `window_open` | Hands | Ride / window open | the seal breaks | windowboom, whoosh | layered | -28.6 / -20.3 | 15.9 / - | 1/128 @ 0.077954 | 2 | - | pass |
| `window_shut` | Hands | Ride / window shut | the seal catches | windowshake, thud | layered | -27.4 / -20.8 | 17.5 / - | 1/128 @ 0.036136 | 10 | - | pass |
| `wreck_flies` | Hands | Places / wreck flies | life beyond the bus | cough, bubbles, windup, whoosh, chorus, oldhorn | layered | -26.3 / -14.8 | 11.6 / - | 2/128 @ 0.029086 | 8 | - | pass |
| `alien_box` | Voices | Alien lands in Lost and Found | a wet landing behind wood | hasp, hinge, thud, chatter | layered | -27.4 / -18.6 | 16.2 / - | 1/128 @ 0.042948 | 24 | - | pass |
| `alien_change` | Voices | Ride / alien change | wet and elastic | whoosh, alienbuzz, pop, chatter | layered | -31.1 / -18.5 | 16.9 / - | 3/128 @ 0.044485 | 10 | - | pass |
| `alien_got` | Voices | Ride / alien got | wet and elastic | squish, alienbuzz, chatter | layered | -26.0 / -12.0 | 32.2 / - | 2/128 @ 0.027253 | 8 | - | pass |
| `alien_hop` | Voices | Ride / alien hop | wet and elastic | dribble, squish, bench | layered | -31.8 / -16.4 | 16.4 / - | 2/128 @ 0.013504 | 8 | - | pass |
| `alien_odd` | Voices | Ride / alien odd | wet and elastic | chatter, windup | layered | -29.3 / -14.3 | 16.0 / - | 1/128 @ 0.038202 | 10 | - | pass |
| `alien_plop` | Voices | Ride / alien plop | wet and elastic | pop, squish, chatter | layered | -27.5 / -16.9 | 32.1 / - | 2/128 @ 0.047203 | 40 | - | pass |
| `alien_squeak` | Voices | Ride / alien squeak | wet and elastic | chatter, squish | layered | -26.5 / -16.4 | 16.6 / - | 3/128 @ 0.029202 | 0 | - | pass |
| `all_breathe` | Voices | Moments / all breathe | warm and close | sigh, sigh | layered | -32.3 / -22.0 | 14.7 / - | 2/128 @ 0.017989 | 0 | - | pass |
| `boss_cross` | Voices | Ride / boss cross | dry and formal | crayon, crayon | layered | -26.9 / -15.2 | 16.6 / - | 1/128 @ 0.020076 | 10 | - | pass |
| `boss_on` | Voices | Ride / boss on | dry and formal | plank, plank, leather, clack | layered | -29.2 / -14.9 | 16.9 / - | 2/128 @ 0.016020 | 2 | - | pass |
| `boss_tick` | Voices | Ride / boss tick | dry and formal | crayon, cup | layered | -28.3 / -16.4 | 15.2 / - | 15/128 @ 0.006465 | 6 | - | pass |
| `box_giggle` | Voices | Ride / box giggle | warm and close | chatter, chatter, lid | layered | -25.3 / -15.9 | 16.3 / - | 3/128 @ 0.043774 | 2 | - | pass |
| `brave_box` | Voices | Ride / brave box | reassurance | lid | single | -35.6 / -27.0 | 15.8 / - | 6/128 @ 0.005435 | 2 | - | pass |
| `brave_calm` | Voices | Ride / brave calm | reassurance | breath | single | -32.0 / -22.9 | 33.5 / - | 5/128 @ 0.021069 | 12 | - | pass |
| `brave_kid` | Voices | Ride / brave kid | reassurance | purr, coo | layered | -39.7 / -29.6 | 17.5 / - | 4/128 @ 0.006930 | 6 | - | pass |
| `brave_mug` | Voices | Ride / brave mug | reassurance | sigh | single | -34.1 / -24.0 | 16.6 / - | 1/128 @ 0.011937 | 0 | - | pass |
| `brave_song` | Voices | Ride / brave song | reassurance | giggle | single | -36.4 / -28.1 | 16.3 / - | 6/128 @ 0.009673 | 12 | - | pass |
| `crew_scare` | Voices | Ride / crew scare | warm and close | gasp | single | -33.7 / -24.8 | 16.1 / - | 6/128 @ 0.012184 | 0 | - | pass |
| `folk/afraid_alien` | Voices | Alien is frightened | a sudden intake of breath | say, say, snow | layered | -37.9 / -25.2 | 16.5 / - | 15/128 @ 0.009123 | 20 | - | pass |
| `folk/afraid_duckling` | Voices | Duckling is frightened | a sudden intake of breath | mouse, mouse, wing | layered | -33.1 / -19.7 | 16.4 / - | 10/128 @ 0.022386 | 16 | - | pass |
| `folk/afraid_hare` | Voices | Hare is frightened | a sudden intake of breath | pig, pig, rub | layered | -35.4 / -26.4 | 15.9 / - | 10/128 @ 0.014425 | 2 | - | pass |
| `folk/afraid_hedgehog` | Voices | Hedgehog is frightened | a sudden intake of breath | pig, pig, rub | layered | -37.0 / -26.8 | 17.5 / - | 12/128 @ 0.014647 | 2 | - | pass |
| `folk/afraid_lantern` | Voices | Lantern is frightened | a sudden intake of breath | say, say, squeak | layered | -37.3 / -23.3 | 33.5 / - | 9/128 @ 0.008124 | 32 | - | pass |
| `folk/afraid_matchbox` | Voices | Matchbox is frightened | a sudden intake of breath | mouse, mouse, ticks | layered | -36.2 / -26.0 | 16.5 / - | 13/128 @ 0.011707 | 4 | - | pass |
| `folk/afraid_fox` | Voices | Snow fox is frightened | a sudden intake of breath | say, say, rub | layered | -36.8 / -24.6 | 33.1 / - | 11/128 @ 0.009005 | 26 | - | pass |
| `folk/afraid_paper` | Voices | Paper is frightened | a sudden intake of breath | say, say, paper | layered | -35.0 / -22.2 | 17.5 / - | 15/128 @ 0.007087 | 24 | - | pass |
| `folk/afraid_snowman` | Voices | Snowman is frightened | a sudden intake of breath | say, say, snow | layered | -34.6 / -23.4 | 33.5 / - | 6/128 @ 0.014055 | 34 | - | pass |
| `folk/ahh_alien` | Voices | Alien relaxes | small sigh of relief | breath, say | layered | -35.3 / -23.5 | 16.3 / - | 9/128 @ 0.008904 | 16 | - | pass |
| `folk/ahh_duckling` | Voices | Duckling relaxes | small sigh of relief | breath, mouse | layered | -33.3 / -23.1 | 16.4 / - | 5/128 @ 0.020915 | 32 | - | pass |
| `folk/ahh_hare` | Voices | Hare relaxes | small sigh of relief | breath, pig | layered | -33.1 / -23.4 | 16.5 / - | 1/128 @ 0.015200 | 22 | - | pass |
| `folk/ahh_hedgehog` | Voices | Hedgehog relaxes | small sigh of relief | breath, pig | layered | -33.4 / -23.4 | 16.5 / - | 8/128 @ 0.015594 | 18 | - | pass |
| `folk/ahh_lantern` | Voices | Lantern relaxes | small sigh of relief | breath, say | layered | -33.7 / -23.1 | 34.2 / - | 5/128 @ 0.015646 | 22 | - | pass |
| `folk/ahh_matchbox` | Voices | Matchbox relaxes | small sigh of relief | breath, mouse | layered | -32.5 / -22.0 | 32.2 / - | 6/128 @ 0.021145 | 26 | - | pass |
| `folk/ahh_fox` | Voices | Snow fox relaxes | small sigh of relief | breath, say | layered | -31.8 / -22.0 | 33.6 / - | 5/128 @ 0.018245 | 16 | - | pass |
| `folk/ahh_paper` | Voices | Paper relaxes | small sigh of relief | breath, say | layered | -33.8 / -23.1 | 17.0 / - | 8/128 @ 0.009773 | 16 | - | pass |
| `folk/ahh_snowman` | Voices | Snowman relaxes | small sigh of relief | breath, say | layered | -33.3 / -23.1 | 16.4 / - | 5/128 @ 0.020915 | 32 | - | pass |
| `folk/ask_alien` | Voices | Alien asks for help | persistent without shouting | say, say, snow | layered | -35.8 / -23.8 | 15.9 / - | 1/128 @ 0.010939 | 16 | - | pass |
| `folk/ask_duckling` | Voices | Duckling asks for help | persistent without shouting | mouse, mouse, wing | layered | -31.6 / -20.5 | 34.1 / - | 12/128 @ 0.015087 | 16 | - | pass |
| `folk/ask_hare` | Voices | Hare asks for help | persistent without shouting | pig, pig, rub | layered | -32.2 / -26.6 | 17.1 / - | 14/128 @ 0.022104 | 2 | - | pass |
| `folk/ask_hedgehog` | Voices | Hedgehog asks for help | persistent without shouting | pig, pig, rub | layered | -34.6 / -26.9 | 17.3 / - | 14/128 @ 0.018002 | 6 | - | pass |
| `folk/ask_lantern` | Voices | Lantern asks for help | persistent without shouting | say, say, squeak | layered | -34.5 / -23.6 | 15.4 / - | 12/128 @ 0.013478 | 28 | - | pass |
| `folk/ask_matchbox` | Voices | Matchbox asks for help | persistent without shouting | mouse, mouse, ticks | layered | -32.4 / -21.9 | 16.4 / - | 18/128 @ 0.002393 | 4 | - | pass |
| `folk/ask_fox` | Voices | Snow fox asks for help | persistent without shouting | say, say, rub | layered | -35.3 / -23.0 | 17.6 / - | 20/128 @ 0.007554 | 24 | - | pass |
| `folk/ask_paper` | Voices | Paper asks for help | persistent without shouting | say, say, paper | layered | -35.6 / -23.0 | 17.5 / - | 28/128 @ 0.006949 | 20 | - | pass |
| `folk/ask_snowman` | Voices | Snowman asks for help | persistent without shouting | say, say, snow | layered | -33.4 / -21.4 | 16.7 / - | 6/128 @ 0.011437 | 34 | - | pass |
| `folk/blanket` | Voices | A blanket covers a passenger | cloth settling over shoulders | cloth, rub | layered | -34.7 / -23.8 | 16.4 / - | 3/128 @ 0.014865 | 18 | - | pass |
| `folk/bye_alien` | Voices | Alien says goodbye | an affectionate farewell | say, say, say, snow | layered | -35.6 / -25.1 | 33.3 / - | 1/128 @ 0.012161 | 14 | - | pass |
| `folk/bye_duckling` | Voices | Duckling says goodbye | an affectionate farewell | mouse, mouse, mouse, wing | layered | -31.9 / -17.8 | 15.3 / - | 17/128 @ 0.023026 | 16 | - | pass |
| `folk/bye_hare` | Voices | Hare says goodbye | an affectionate farewell | pig, pig, pig, rub | layered | -33.6 / -27.0 | 34.4 / - | 13/128 @ 0.016893 | 10 | - | pass |
| `folk/bye_hedgehog` | Voices | Hedgehog says goodbye | an affectionate farewell | pig, pig, pig, rub | layered | -35.5 / -27.8 | 16.2 / - | 19/128 @ 0.014377 | 0 | - | pass |
| `folk/bye_lantern` | Voices | Lantern says goodbye | an affectionate farewell | say, say, say, squeak | layered | -35.4 / -23.4 | 31.8 / - | 12/128 @ 0.010691 | 26 | - | pass |
| `folk/bye_matchbox` | Voices | Matchbox says goodbye | an affectionate farewell | mouse, mouse, mouse, ticks | layered | -32.8 / -22.2 | 33.4 / - | 17/128 @ 0.014529 | 4 | - | pass |
| `folk/bye_fox` | Voices | Snow fox says goodbye | an affectionate farewell | say, say, say, rub | layered | -33.9 / -21.4 | 16.9 / - | 16/128 @ 0.009388 | 20 | - | pass |
| `folk/bye_paper` | Voices | Paper says goodbye | an affectionate farewell | say, say, say, paper | layered | -37.3 / -22.7 | 15.8 / - | 22/128 @ 0.007176 | 18 | - | pass |
| `folk/bye_snowman` | Voices | Snowman says goodbye | an affectionate farewell | say, say, say, snow | layered | -33.4 / -21.5 | 17.0 / - | 8/128 @ 0.013573 | 34 | - | pass |
| `folk/cold_alien` | Voices | Alien shivers | breath catching in the cold | breath, say, say, say, say, say, snow | layered | -32.5 / -23.4 | 17.3 / - | 5/128 @ 0.018909 | 14 | - | pass |
| `folk/cold_duckling` | Voices | Duckling shivers | breath catching in the cold | breath, mouse, mouse, mouse, mouse, mouse, wing | layered | -33.5 / -19.2 | 16.9 / - | 6/128 @ 0.017479 | 12 | - | pass |
| `folk/cold_hare` | Voices | Hare shivers | breath catching in the cold | breath, pig, pig, pig, pig, pig, rub | layered | -33.0 / -23.5 | 16.3 / - | 5/128 @ 0.018823 | 8 | - | pass |
| `folk/cold_hedgehog` | Voices | Hedgehog shivers | breath catching in the cold | breath, pig, pig, pig, pig, pig, rub | layered | -34.2 / -24.2 | 16.4 / - | 6/128 @ 0.016307 | 10 | - | pass |
| `folk/cold_lantern` | Voices | Lantern shivers | breath catching in the cold | breath, say, say, say, say, say, squeak | layered | -32.7 / -22.4 | 16.6 / - | 5/128 @ 0.018320 | 20 | - | pass |
| `folk/cold_matchbox` | Voices | Matchbox shivers | breath catching in the cold | breath, mouse, mouse, mouse, mouse, mouse, ticks | layered | -33.8 / -23.9 | 33.7 / - | 18/128 @ 0.020108 | 4 | - | pass |
| `folk/cold_fox` | Voices | Snow fox shivers | breath catching in the cold | breath, say, say, say, say, say, rub | layered | -33.5 / -21.2 | 32.3 / - | 6/128 @ 0.016322 | 18 | - | pass |
| `folk/cold_paper` | Voices | Paper shivers | breath catching in the cold | breath, say, say, say, say, say, paper | layered | -32.6 / -18.7 | 16.4 / - | 5/128 @ 0.018645 | 16 | - | pass |
| `folk/cold_snowman` | Voices | Snowman shivers | breath catching in the cold | breath, say, say, say, say, say, snow | layered | -32.3 / -20.9 | 15.8 / - | 5/128 @ 0.020213 | 18 | - | pass |
| `folk/cough_alien` | Voices | Alien coughs | a short interruption | cough, snow | layered | -34.4 / -22.1 | 17.4 / - | 5/128 @ 0.024455 | 14 | - | pass |
| `folk/cough_duckling` | Voices | Duckling coughs | a short interruption | cough, wing | layered | -33.2 / -21.0 | 15.4 / - | 4/128 @ 0.026136 | 16 | - | pass |
| `folk/cough_hare` | Voices | Hare coughs | a short interruption | cough, rub | layered | -34.0 / -24.5 | 17.2 / - | 4/128 @ 0.017462 | 16 | - | pass |
| `folk/cough_hedgehog` | Voices | Hedgehog coughs | a short interruption | cough, rub | layered | -30.0 / -22.7 | 16.3 / - | 4/128 @ 0.020483 | 16 | - | pass |
| `folk/cough_lantern` | Voices | Lantern coughs | a short interruption | cough, squeak | layered | -29.4 / -22.7 | 17.0 / - | 5/128 @ 0.038180 | 18 | - | pass |
| `folk/cough_matchbox` | Voices | Matchbox coughs | a short interruption | cough, ticks | layered | -33.5 / -22.0 | 16.4 / - | 4/128 @ 0.025992 | 6 | - | pass |
| `folk/cough_fox` | Voices | Snow fox coughs | a short interruption | cough, rub | layered | -34.3 / -22.1 | 17.5 / - | 5/128 @ 0.023894 | 16 | - | pass |
| `folk/cough_paper` | Voices | Paper coughs | a short interruption | cough, paper | layered | -34.6 / -25.1 | 31.6 / - | 5/128 @ 0.018284 | 14 | - | pass |
| `folk/cough_snowman` | Voices | Snowman coughs | a short interruption | cough, snow | layered | -33.4 / -24.9 | 16.6 / - | 4/128 @ 0.019552 | 18 | - | pass |
| `folk/glass` | Voices | Glass contact | a tap beside the seat | glass, glass | layered | -35.3 / -21.1 | 17.0 / - | 4/128 @ 0.028797 | 36 | - | pass |
| `folk/hum_alien` | Voices | Alien hums | contented company | breath, say, say, say | layered | -39.1 / -25.2 | 32.3 / - | 7/128 @ 0.006658 | 16 | - | pass |
| `folk/hum_duckling` | Voices | Duckling hums | contented company | mouse, mouse, mouse | layered | -38.6 / -28.7 | 29.8 / - | 13/128 @ 0.018341 | 30 | - | pass |
| `folk/hum_hare` | Voices | Hare hums | contented company | pig, pig, pig | layered | -39.0 / -34.5 | 33.0 / - | 11/128 @ 0.010680 | 28 | - | pass |
| `folk/hum_hedgehog` | Voices | Hedgehog hums | contented company | pig, pig, pig | layered | -41.7 / -35.0 | 16.8 / - | 15/128 @ 0.008920 | 18 | - | pass |
| `folk/hum_lantern` | Voices | Lantern hums | contented company | squeak, say, say, say | layered | -40.4 / -26.5 | 15.4 / - | 9/128 @ 0.005824 | 30 | - | pass |
| `folk/hum_matchbox` | Voices | Matchbox hums | contented company | mouse, mouse, mouse | layered | -40.0 / -29.4 | 16.5 / - | 23/128 @ 0.011568 | 22 | - | pass |
| `folk/hum_fox` | Voices | Snow fox hums | contented company | cloth, say, say, say | layered | -42.5 / -32.1 | 25.2 / - | 1/128 @ 0.008338 | 28 | - | pass |
| `folk/hum_paper` | Voices | Paper hums | contented company | paper, say, say, say | layered | -38.4 / -25.8 | 16.7 / - | 31/128 @ 0.003063 | 22 | - | pass |
| `folk/hum_snowman` | Voices | Snowman hums | contented company | snow, say, say, say | layered | -37.9 / -25.4 | 16.7 / - | 1/128 @ 0.011512 | 40 | - | pass |
| `folk/lamp` | Voices | A lamp comes on | a small catch engages | switch, bulb | layered | -35.6 / -16.2 | 32.3 / - | 25/128 @ 0.013797 | 38 | - | pass |
| `folk/lampout` | Voices | A lamp goes out | light cut short | switch, bulb, bulb, switch | layered | -33.0 / -16.1 | 15.7 / - | 37/128 @ 0.011707 | 38 | - | pass |
| `folk/longstep` | Voices | A long stride | something pacing above | cloth, joint, floor | layered | -31.0 / -23.9 | 31.8 / - | 1/128 @ 0.036643 | 28 | - | pass |
| `folk/sip` | Voices | Passenger drinks cocoa | a small mouthful | sip | single | -33.1 / -17.8 | 33.4 / - | 5/128 @ 0.012942 | 10 | - | pass |
| `folk/sit_alien` | Voices | Alien sits down | a small weight on the seat | cloth, snow | layered | -33.8 / -27.0 | 33.8 / - | 1/128 @ 0.018965 | 18 | - | pass |
| `folk/sit_duckling` | Voices | Duckling sits down | a small weight on the seat | cloth, wing | layered | -34.8 / -17.4 | 16.4 / - | 2/128 @ 0.006645 | 18 | - | pass |
| `folk/sit_hare` | Voices | Hare sits down | a small weight on the seat | cloth, rub | layered | -36.9 / -26.8 | 17.3 / - | 2/128 @ 0.011154 | 18 | - | pass |
| `folk/sit_hedgehog` | Voices | Hedgehog sits down | a small weight on the seat | cloth, rub | layered | -33.7 / -25.9 | 16.3 / - | 1/128 @ 0.018723 | 18 | - | pass |
| `folk/sit_lantern` | Voices | Lantern sits down | a small weight on the seat | cloth, squeak | layered | -34.8 / -28.4 | 16.0 / - | 2/128 @ 0.006645 | 18 | - | pass |
| `folk/sit_matchbox` | Voices | Matchbox sits down | a small weight on the seat | cloth, ticks | layered | -35.7 / -24.9 | 15.6 / - | 11/128 @ 0.017893 | 18 | - | pass |
| `folk/sit_fox` | Voices | Snow fox sits down | a small weight on the seat | cloth, rub | layered | -37.0 / -25.7 | 33.8 / - | 3/128 @ 0.010221 | 18 | - | pass |
| `folk/sit_paper` | Voices | Paper sits down | a small weight on the seat | cloth, paper | layered | -34.8 / -16.6 | 33.7 / - | 2/128 @ 0.006645 | 18 | - | pass |
| `folk/sit_snowman` | Voices | Snowman sits down | a small weight on the seat | cloth, snow | layered | -36.5 / -26.1 | 31.4 / - | 1/128 @ 0.026329 | 18 | - | pass |
| `folk/sleep_alien` | Voices | Alien dozes | quiet slow breathing | breath | single | -31.8 / -21.5 | 17.1 / - | 7/128 @ 0.024994 | 20 | - | pass |
| `folk/sleep_duckling` | Voices | Duckling dozes | quiet slow breathing | breath | single | -31.7 / -21.5 | 16.3 / - | 4/128 @ 0.017813 | 40 | - | pass |
| `folk/sleep_hare` | Voices | Hare dozes | quiet slow breathing | breath | single | -31.8 / -21.5 | 17.2 / - | 1/128 @ 0.025936 | 30 | - | pass |
| `folk/sleep_hedgehog` | Voices | Hedgehog dozes | quiet slow breathing | breath | single | -31.2 / -21.9 | 16.3 / - | 1/128 @ 0.016936 | 22 | - | pass |
| `folk/sleep_lantern` | Voices | Lantern dozes | quiet slow breathing | breath | single | -31.0 / -21.5 | 17.6 / - | 4/128 @ 0.029038 | 28 | - | pass |
| `folk/sleep_matchbox` | Voices | Matchbox dozes | quiet slow breathing | breath | single | -29.3 / -20.4 | 17.5 / - | 4/128 @ 0.035793 | 22 | - | pass |
| `folk/sleep_fox` | Voices | Snow fox dozes | quiet slow breathing | breath | single | -29.7 / -20.4 | 25.0 / - | 5/128 @ 0.031534 | 26 | - | pass |
| `folk/sleep_paper` | Voices | Paper dozes | quiet slow breathing | breath | single | -31.5 / -21.9 | 16.5 / - | 7/128 @ 0.027191 | 20 | - | pass |
| `folk/sleep_snowman` | Voices | Snowman dozes | quiet slow breathing | breath | single | -29.3 / -20.4 | 15.4 / - | 3/128 @ 0.037478 | 46 | - | pass |
| `folk/stand` | Voices | A passenger gets up | cloth sliding off a seat | floor, stretch | layered | -32.5 / -21.3 | 34.5 / - | 5/128 @ 0.021611 | 28 | - | pass |
| `folk/step_alien` | Voices | Alien takes a step | a light tread beside the crew | snow | single | -39.2 / -28.9 | 33.8 / - | 3/128 @ 0.008446 | 34 | - | pass |
| `folk/step_duckling` | Voices | Duckling takes a step | a light tread beside the crew | wing | single | -43.4 / -24.6 | 17.0 / - | 27/128 @ 0.002999 | 16 | - | pass |
| `folk/step_hare` | Voices | Hare takes a step | a light tread beside the crew | rub | single | -41.2 / -32.5 | 16.7 / - | 2/128 @ 0.006597 | 0 | - | pass |
| `folk/step_hedgehog` | Voices | Hedgehog takes a step | a light tread beside the crew | rub | single | -45.1 / -32.2 | 33.9 / - | 6/128 @ 0.003784 | 0 | - | pass |
| `folk/step_lantern` | Voices | Lantern takes a step | a light tread beside the crew | squeak | single | -42.4 / -32.4 | 16.6 / - | 10/128 @ 0.004691 | 24 | - | pass |
| `folk/step_matchbox` | Voices | Matchbox takes a step | a light tread beside the crew | ticks | single | -43.0 / -30.1 | 33.7 / - | 15/128 @ 0.004425 | 4 | - | pass |
| `folk/step_fox` | Voices | Snow fox takes a step | a light tread beside the crew | rub | single | -41.2 / -32.5 | 32.4 / - | 2/128 @ 0.006597 | 0 | - | pass |
| `folk/step_paper` | Voices | Paper takes a step | a light tread beside the crew | paper | single | -41.5 / -20.2 | 33.7 / - | 6/128 @ 0.005800 | 32 | - | pass |
| `folk/step_snowman` | Voices | Snowman takes a step | a light tread beside the crew | snow | single | -37.5 / -27.0 | 33.7 / - | 1/128 @ 0.009772 | 34 | - | pass |
| `folk/thanks_alien` | Voices | Alien receives help | a grateful answer | say, say, snow | layered | -38.6 / -22.7 | 16.4 / - | 1/128 @ 0.013108 | 14 | - | pass |
| `folk/thanks_duckling` | Voices | Duckling receives help | a grateful answer | mouse, mouse, wing | layered | -34.7 / -17.8 | 31.7 / - | 15/128 @ 0.007905 | 16 | - | pass |
| `folk/thanks_hare` | Voices | Hare receives help | a grateful answer | pig, pig, rub | layered | -34.6 / -26.1 | 16.1 / - | 14/128 @ 0.016194 | 10 | - | pass |
| `folk/thanks_hedgehog` | Voices | Hedgehog receives help | a grateful answer | pig, pig, rub | layered | -36.0 / -26.5 | 17.1 / - | 18/128 @ 0.013606 | 0 | - | pass |
| `folk/thanks_lantern` | Voices | Lantern receives help | a grateful answer | say, say, squeak | layered | -35.0 / -22.6 | 15.8 / - | 10/128 @ 0.013777 | 26 | - | pass |
| `folk/thanks_matchbox` | Voices | Matchbox receives help | a grateful answer | mouse, mouse, ticks | layered | -35.2 / -23.0 | 15.9 / - | 25/128 @ 0.002076 | 4 | - | pass |
| `folk/thanks_fox` | Voices | Snow fox receives help | a grateful answer | say, say, rub | layered | -36.5 / -22.0 | 16.2 / - | 15/128 @ 0.011185 | 20 | - | pass |
| `folk/thanks_paper` | Voices | Paper receives help | a grateful answer | say, say, paper | layered | -35.1 / -22.6 | 16.6 / - | 20/128 @ 0.011161 | 16 | - | pass |
| `folk/thanks_snowman` | Voices | Snowman receives help | a grateful answer | say, say, snow | layered | -34.5 / -22.3 | 16.7 / - | 9/128 @ 0.012719 | 34 | - | pass |
| `folk/unfold` | Voices | A fold opens | a soft paper edge | joint, stretch | layered | -29.2 / -14.3 | 17.2 / - | 4/128 @ 0.038294 | 36 | - | pass |
| `folk_giggle` | Voices | Folk / folk giggle | a physical reaction | giggle | single | -36.7 / -27.6 | 16.3 / - | 18/128 @ 0.014532 | 12 | - | pass |
| `folk_knock` | Voices | Folk / folk knock | a polite interruption | glasstap, pane | layered | -23.2 / -14.4 | 16.3 / - | 3/128 @ 0.020423 | 34 | - | pass |
| `folk_plop` | Voices | Folk / folk plop | a physical reaction | pop, squish | layered | -25.9 / -15.0 | 16.7 / - | 2/128 @ 0.094642 | 38 | - | pass |
| `folk_puff` | Voices | Folk / folk puff | a physical reaction | whoosh, pop | layered | -32.6 / -20.9 | 16.3 / - | 4/128 @ 0.026712 | 10 | - | pass |
| `folk_sigh` | Voices | Folk / folk sigh | a physical reaction | sigh | single | -34.0 / -23.7 | 16.6 / - | 1/128 @ 0.016198 | 0 | - | pass |
| `folk_sneeze` | Voices | Folk / folk sneeze | a physical reaction | sneeze, cloth | layered | -38.4 / -28.9 | 16.2 / - | 2/128 @ 0.013519 | 16 | - | pass |
| `folk_splat` | Voices | Folk / folk splat | a physical reaction | squish, fall | layered | -30.7 / -15.9 | 16.1 / - | 1/128 @ 0.030211 | 12 | - | pass |
| `kid_ask` | Voices | Drive / kid ask | small and near | breath, coo | layered | -40.6 / -28.7 | 17.4 / - | 1/128 @ 0.005494 | 8 | - | pass |
| `kid_belt` | Voices | Ride / a seatbelt closes | a strap, then a small click | cloth, hasp | layered | -38.4 / -29.7 | 17.0 / - | 4/128 @ 0.007006 | 10 | - | pass |
| `kid_board` | Voices | Ride / kid board | small and near | plank, plank, leather | layered | -35.3 / -19.9 | 33.6 / - | 2/128 @ 0.001334 | 0 | - | pass |
| `kid_care` | Voices | Ride / kid care | small and near | cloth, coo | layered | -35.0 / -25.1 | 16.8 / - | 2/128 @ 0.004937 | 10 | - | pass |
| `kid_frozen` | Voices | Ride / kid frozen | small and near | cups, ticks, ticks | layered | -32.1 / -15.2 | 15.4 / - | 24/128 @ 0.005594 | 8 | - | pass |
| `kid_give` | Voices | Ride / kid give | small and near | blanket, coo | layered | -34.7 / -23.3 | 16.1 / - | 3/128 @ 0.016497 | 22 | - | pass |
| `kid_help` | Voices | Ride / kid help | small and near | plank, plank, plank | layered | -35.5 / -19.7 | 17.1 / - | 6/128 @ 0.001602 | 0 | - | pass |
| `kid_home` | Voices | Passenger reaches the front door | relief at the doorstep | chorus, stampdown | layered | -27.6 / -21.5 | 32.9 / - | 2/128 @ 0.048208 | 6 | - | pass |
| `kid_hum` | Voices | Drive / kid hum | small and near | breathy, purr | layered | -40.2 / -30.6 | 16.4 / - | 4/128 @ 0.008451 | 2 | - | pass |
| `kid_in` | Voices | Ride / kid in | small and near | fall, coo | layered | -30.8 / -20.5 | 16.2 / - | 1/128 @ 0.027384 | 10 | - | pass |
| `kid_kerb` | Voices | Ride / kid kerb | small and near | foot, coo, cup | layered | -33.1 / -17.6 | 17.3 / - | 30/128 @ 0.019726 | 0 | - | pass |
| `kid_lay` | Voices | Ride / kid lay | small and near | blanket, bench | layered | -33.0 / -17.9 | 15.8 / - | 4/128 @ 0.010143 | 18 | - | pass |
| `kid_lift` | Voices | Ride / kid lift | small and near | blanket, sigh | layered | -31.1 / -24.8 | 15.4 / - | 1/128 @ 0.022693 | 22 | - | pass |
| `kid_miss` | Voices | Ride / kid miss | small and near | gasp, whoosh | layered | -30.3 / -20.4 | 33.4 / - | 7/128 @ 0.034425 | 0 | - | pass |
| `kid_missed` | Voices | Ride / kid missed | small and near | sigh | single | -31.7 / -21.4 | 16.2 / - | 1/128 @ 0.035490 | 0 | - | pass |
| `kid_murmur` | Voices | Drive / kid murmur | small and near | purr, baby, coo | layered | -43.7 / -33.2 | 33.9 / - | 4/128 @ 0.005229 | 6 | - | pass |
| `kid_off` | Voices | Ride / kid off | small and near | plank, plank, coo | layered | -35.7 / -21.0 | 17.0 / - | 9/128 @ 0.005090 | 0 | - | pass |
| `kid_packs` | Voices | Ride / kid packs | small and near | zip, leather, coo | layered | -31.2 / -20.8 | 16.4 / - | 1/128 @ 0.024754 | 0 | - | pass |
| `kid_shiver` | Voices | Drive / kid shiver | small and near | breath, cloth | layered | -34.4 / -23.6 | 15.6 / - | 3/128 @ 0.016079 | 10 | - | pass |
| `kid_sneeze` | Voices | Ride / kid sneeze | small and near | sneeze, sniff | layered | -38.8 / -28.8 | 16.8 / - | 15/128 @ 0.007755 | 10 | - | pass |
| `kid_sniff` | Voices | Passenger has a blocked nose | a wet little nose | sniff, cloth | layered | -41.1 / -26.8 | 15.3 / - | 2/128 @ 0.007275 | 8 | - | pass |
| `kid_snore` | Voices | Drive / kid snore | asleep against the window | snore, purr | layered | -42.1 / -34.1 | 16.5 / - | 3/128 @ 0.005956 | 0 | - | pass |
| `kid_squabble` | Voices | Drive / kid squabble | small and near | cloth, coo, baby | layered | -34.7 / -28.7 | 16.7 / - | 2/128 @ 0.007751 | 10 | - | pass |
| `kid_unbelt` | Voices | Ride / a seatbelt opens | a click, then the strap | hasp, cloth | layered | -38.6 / -29.1 | 21.4 / - | 3/128 @ 0.015643 | 12 | - | pass |
| `kid_warm` | Voices | Ride / kid warm | small and near | sigh | single | -33.7 / -23.3 | 31.7 / - | 1/128 @ 0.020585 | 0 | - | pass |
| `kid_wet` | Voices | Ride / kid wet | small and near | slosh, gasp | layered | -29.2 / -18.0 | 17.1 / - | 5/128 @ 0.031935 | 30 | - | pass |
| `kid_whimper` | Voices | Drive / kid whimper | small and near | coo, snivel | layered | -43.3 / -33.4 | 33.4 / - | 12/128 @ 0.005306 | 14 | - | pass |
| `kid_wrong` | Voices | Ride / kid wrong | small and near | sniff, coo, pat, squish | layered | -28.6 / -18.9 | 15.7 / - | 2/128 @ 0.033469 | 18 | - | pass |
| `kid_yawn` | Voices | Drowsy passenger yawns | sleepy and close | breath, breathy, sigh | layered | -34.9 / -25.7 | 16.4 / - | 5/128 @ 0.015216 | 12 | - | pass |
| `marge_cord` | Voices | Folk / marge cord | warm and close | pullchain, relay | layered | -32.3 / -16.4 | 16.4 / - | 9/128 @ 0.009532 | 26 | - | pass |
| `marge_glass` | Voices | Folk / marge glass | warm and close | glasstap, glasstap | layered | -26.6 / -18.1 | 16.6 / - | 1/128 @ 0.049997 | 32 | - | pass |
| `me_scare` | Voices | Ride / me scare | warm and close | gasp, windowboom | layered | -29.9 / -20.3 | 16.2 / - | 1/128 @ 0.040617 | 0 | - | pass |
| `trainee_helps` | Voices | Ride / trainee helps | warm and close | clack, splash, chatter | layered | -26.7 / -15.0 | 16.7 / - | 2/128 @ 0.029141 | 10 | - | pass |
| `playground` | Voices | Drawing up at the school | a crowd just beyond the gate | playground | loop | -34.3 / -25.4 | 16.6 / - | 10/128 @ 0.015054 | - | 1 / -49.2 / 5.0 / 0.4 | pass |
| `say_a` | Voices | Ride / say a | a wordless reply | chatter | single | -28.7 / -18.7 | 32.3 / - | 3/128 @ 0.026589 | 0 | - | pass |
| `say_acc` | Voices | Ride / say acc | a wordless reply | giggle | single | -35.8 / -27.3 | 15.2 / - | 9/128 @ 0.012333 | 12 | - | pass |
| `say_aft` | Voices | Ride / say aft | a wordless reply | breathy, coo, coo | layered | -35.0 / -23.8 | 16.7 / - | 9/128 @ 0.010053 | 4 | - | pass |
| `say_hnd` | Voices | Ride / say hnd | a wordless reply | breathy, coo, coo | layered | -35.0 / -23.8 | 16.7 / - | 9/128 @ 0.010053 | 4 | - | pass |
| `say_boss` | Voices | Ride / say boss | a wordless reply | paper, coo, crayon | layered | -36.2 / -23.6 | 17.2 / - | 14/128 @ 0.009045 | 18 | - | pass |
| `say_badge` | Voices | Ride / say badge | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -27.1 | 30.0 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_qui` | Voices | Ride / say qui | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -27.1 | 30.0 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_bolt` | Voices | Ride / say bolt | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -27.1 | 30.0 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_brk` | Voices | Ride / say brk | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -27.1 | 30.0 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_cpy` | Voices | Ride / say cpy | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -27.1 | 30.0 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_dng` | Voices | Ride / say dng | a wordless reply | static, coo, coo, coo, static | layered | -37.2 / -26.4 | 14.9 / - | 7/128 @ 0.009526 | 28 | - | pass |
| `say_f` | Voices | Ride / say f, same cue as kid_ask | a wordless reply | breath, coo | layered | -40.6 / -28.7 | 17.4 / - | 1/128 @ 0.005494 | 8 | - | pass |
| `say_fam` | Voices | Ride / say fam | a wordless reply | purr, baby, coo | layered | -43.9 / -32.8 | 31.7 / - | 5/128 @ 0.008809 | 6 | - | pass |
| `say_frz` | Voices | Ride / say frz | a wordless reply | breath, cloth | layered | -34.9 / -25.1 | 33.1 / - | 1/128 @ 0.008401 | 10 | - | pass |
| `say_k` | Voices | Ride / say k | a wordless reply | breath, coo | layered | -37.6 / -26.5 | 16.8 / - | 6/128 @ 0.007065 | 8 | - | pass |
| `say_mch` | Voices | Ride / say mch | a wordless reply | breathy, coo, coo | layered | -37.0 / -25.6 | 17.7 / - | 6/128 @ 0.007592 | 4 | - | pass |
| `say_mrg` | Voices | Ride / say mrg | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -27.5 | 16.7 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_roof` | Voices | Ride / say roof | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -27.1 | 30.0 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_rad` | Voices | Ride / say rad | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -26.0 | 33.3 / - | 8/128 @ 0.008318 | 28 | - | pass |
| `say_slp` | Voices | Ride / say slp | a wordless reply | breathy, purr | layered | -40.9 / -32.0 | 16.4 / - | 3/128 @ 0.005509 | 2 | - | pass |
| `song` | Voices | Everyone responds together | company on a long ride | chorus, chorus, baby | layered | -40.7 / -30.1 | 33.2 / - | 9/128 @ 0.007425 | 0 | - | pass |
| `thief_back` | Voices | Ride / thief back | warm and close | zip | single | -33.6 / -22.5 | 15.5 / - | 4/128 @ 0.010268 | 0 | - | pass |
| `thief_gone` | Voices | Ride / thief gone | warm and close | zip, sigh | layered | -32.8 / -22.6 | 16.2 / - | 1/128 @ 0.018580 | 2 | - | pass |
| `thief_take` | Voices | Ride / thief take | warm and close | pullchain, zip | layered | -34.9 / -23.6 | 16.3 / - | 9/128 @ 0.006161 | 24 | - | pass |
| `walla` | Voices | Two or more awake passengers | many small passengers | walla | loop | -40.7 / -27.5 | 16.1 / - | 8/128 @ 0.005268 | - | 1 / -54.2 / 5.1 / 0.4 | pass |
| `badge_in` | Signs | Ui / badge in | readable through motion | chain, enamel | layered | -36.6 / -22.2 | 15.6 / - | 4/128 @ 0.015299 | 50 | - | pass |
| `badge_press` | Signs | Ui / badge press | a definite catch | enamel, knob | layered | -26.5 / -17.0 | 16.4 / - | 4/128 @ 0.018088 | 2 | - | pass |
| `badge_touch` | Signs | Ui / badge touch | readable through motion | knob | single | -41.9 / -27.5 | 16.1 / - | 29/128 @ 0.005771 | 16 | - | pass |
| `card_away` | Signs | Ui / card away | paper sliding out of view | cloth, chain | layered | -38.7 / -31.0 | 17.0 / - | 3/128 @ 0.008988 | 12 | - | pass |
| `card_up` | Signs | Ui / card up | a card lifted from a stack | chain, thud | layered | -36.5 / -30.2 | 33.5 / - | 2/128 @ 0.021980 | 32 | - | pass |
| `clock_tick` | Signs | Ride / clock tick | readable through motion | relay | single | -33.6 / -17.4 | 17.2 / - | 8/128 @ 0.003862 | 22 | - | pass |
| `coin` | Signs | Ui / coin | metal striking metal | clack, coin | layered | -28.4 / -17.5 | 16.3 / - | 2/128 @ 0.037413 | 8 | - | pass |
| `counter_stop` | Signs | Ui / counter stop | readable through motion | register | single | -29.6 / -20.3 | 17.4 / - | 2/128 @ 0.019005 | 0 | - | pass |
| `counter_turn` | Signs | Ui / counter turn | a single increment | knob | single | -36.4 / -18.7 | 16.5 / - | 28/128 @ 0.001026 | 16 | - | pass |
| `ink` | Signs | Ui / ink | readable through motion | drip, cloth | layered | -33.5 / -28.0 | 33.7 / - | 4/128 @ 0.015740 | 26 | - | pass |
| `map_lamp` | Signs | Ui / map lamp | a positive switch | pullchain, relay | layered | -34.7 / -22.1 | 33.1 / - | 1/128 @ 0.009396 | 24 | - | pass |
| `over` | Signs | Ride / over | readable through motion | paper | single | -33.3 / -13.9 | 16.8 / - | 16/128 @ 0.008609 | 14 | - | pass |
| `paper_rise` | Signs | Ui / paper rise | readable through motion | paper, paper | layered | -36.1 / -20.6 | 16.3 / - | 9/128 @ 0.007622 | 22 | - | pass |
| `patch_sew` | Signs | Ui / patch sew | thread through cloth | cloth, stitch, stitch, stitch, stitch | layered | -31.6 / -23.4 | 17.2 / - | 1/128 @ 0.027249 | 12 | - | pass |
| `patch_undo` | Signs | Ui / patch undo | readable through motion | stitch, stitch, stitch, cloth | layered | -31.7 / -23.2 | 16.6 / - | 2/128 @ 0.024388 | 24 | - | pass |
| `photo` | Signs | Ui / photo | shutter and print | paper, thud | layered | -34.9 / -18.9 | 16.2 / - | 1/128 @ 0.011030 | 14 | - | pass |
| `roll_stop` | Signs | Ui / roll stop | a mechanical stop | thud, knob | layered | -32.2 / -24.4 | 16.7 / - | 2/128 @ 0.027370 | 4 | - | pass |
| `roll_turn` | Signs | Ui / roll turn | readable through motion | clack, cloth | layered | -33.4 / -23.3 | 16.8 / - | 2/128 @ 0.013196 | 6 | - | pass |
| `sad` | Signs | Ui / sad | readable through motion | doorbell | single | -39.8 / -33.5 | 33.2 / - | 6/128 @ 0.009264 | 30 | - | pass |
| `shop_buy` | Signs | Ride / shop buy | readable through motion | coin, register | layered | -29.8 / -18.6 | 32.8 / - | 2/128 @ 0.028550 | 2 | - | pass |
| `shop_on` | Signs | Ride / shop on | readable through motion | ratchet, thud | layered | -27.4 / -18.4 | 33.6 / - | 2/128 @ 0.054866 | 10 | - | pass |
| `signs_away` | Signs | Sign away via ticket_tear | a rough paper edge | tear | single | -37.7 / -29.4 | 17.0 / - | 23/128 @ 0.007040 | 26 | - | pass |
| `signs_badge` | Signs | Sign badge via badge_in | a physical response to the control | chain, enamel | layered | -38.8 / -25.4 | 33.2 / - | 3/128 @ 0.006759 | 50 | - | pass |
| `signs_board` | Signs | Sign board via roll_stop | a mechanical stop | thud, knob | layered | -32.2 / -24.4 | 17.1 / - | 2/128 @ 0.027375 | 4 | - | pass |
| `signs_bubble` | Signs | Sign bubble via tag | a physical response to the control | paper, stitch | layered | -40.6 / -21.5 | 16.8 / - | 31/128 @ 0.003585 | 14 | - | pass |
| `signs_card` | Signs | Sign card via card_up | a card lifted from a stack | chain, thud | layered | -37.5 / -33.2 | 16.5 / - | 1/128 @ 0.011748 | 32 | - | pass |
| `signs_card_away` | Signs | Sign card away via card_away | paper sliding out of view | cloth, chain | layered | -38.2 / -32.9 | 16.1 / - | 2/128 @ 0.003436 | 12 | - | pass |
| `signs_coat` | Signs | Sign coat via patch_sew | thread through cloth | cloth, stitch, stitch, stitch, stitch | layered | -33.6 / -21.3 | 16.8 / - | 3/128 @ 0.016170 | 12 | - | pass |
| `signs_coin` | Signs | Sign coin via coin | metal striking metal | clack, coin | layered | -30.8 / -15.3 | 33.1 / - | 2/128 @ 0.020098 | 8 | - | pass |
| `signs_count` | Signs | Sign count via counter_turn | a single increment | knob | single | -38.4 / -20.6 | 16.7 / - | 28/128 @ 0.000821 | 16 | - | pass |
| `signs_dot` | Signs | Sign dot via counter_stop | a physical response to the control | register | single | -29.9 / -21.9 | 16.6 / - | 2/128 @ 0.023375 | 0 | - | pass |
| `signs_doubt` | Signs | Sign doubt via tag | a physical response to the control | paper, stitch | layered | -38.1 / -21.6 | 16.7 / - | 9/128 @ 0.004199 | 14 | - | pass |
| `signs_drawing` | Signs | Sign drawing via paper_rise | a physical response to the control | paper, paper | layered | -33.7 / -19.7 | 17.6 / - | 14/128 @ 0.005039 | 22 | - | pass |
| `signs_drive` | Signs | Sign drive via badge_press | a definite catch | enamel, knob | layered | -27.2 / -14.9 | 33.8 / - | 4/128 @ 0.022771 | 2 | - | pass |
| `signs_gave_up` | Signs | Sign gave up via sad | a physical response to the control | doorbell | single | -39.8 / -33.5 | 33.3 / - | 6/128 @ 0.009264 | 30 | - | pass |
| `signs_guide` | Signs | Sign guide via patch_sew | thread through cloth | cloth, stitch, stitch, stitch, stitch | layered | -33.5 / -23.4 | 32.6 / - | 1/128 @ 0.021799 | 12 | - | pass |
| `signs_helped` | Signs | Sign helped via patch_undo | a physical response to the control | stitch, stitch, stitch, cloth | layered | -32.7 / -23.2 | 17.3 / - | 2/128 @ 0.013265 | 24 | - | pass |
| `signs_lamp` | Signs | Sign lamp via map_lamp | a positive switch | pullchain, relay | layered | -34.8 / -22.6 | 16.7 / - | 9/128 @ 0.006162 | 24 | - | pass |
| `signs_page` | Signs | Sign page via paper_rise | a physical response to the control | paper, paper | layered | -37.5 / -20.3 | 34.3 / - | 20/128 @ 0.009508 | 22 | - | pass |
| `signs_paw` | Signs | Sign paw via badge_press | a definite catch | enamel, knob | layered | -26.6 / -14.5 | 16.7 / - | 3/128 @ 0.015774 | 2 | - | pass |
| `signs_pen` | Signs | Sign pen via ink | a physical response to the control | drip, cloth | layered | -33.0 / -26.9 | 17.1 / - | 4/128 @ 0.018796 | 26 | - | pass |
| `signs_photo` | Signs | Sign photo via photo | shutter and print | paper, thud | layered | -38.6 / -21.6 | 32.8 / - | 3/128 @ 0.010232 | 14 | - | pass |
| `signs_pick` | Signs | Sign pick via badge_touch | a physical response to the control | knob | single | -37.8 / -23.4 | 33.5 / - | 29/128 @ 0.009233 | 16 | - | pass |
| `signs_press` | Signs | Sign press via badge_press | a definite catch | enamel, knob | layered | -26.9 / -15.7 | 34.0 / - | 9/128 @ 0.009500 | 2 | - | pass |
| `signs_radio` | Signs | Sign radio via map_lamp | a positive switch | pullchain, relay | layered | -36.8 / -24.5 | 33.1 / - | 9/128 @ 0.004929 | 24 | - | pass |
| `signs_rescue` | Signs | Sign rescue via stamp_best | a firm final mark | thud, giant, clack, enamel | layered | -23.2 / -17.4 | 16.1 / - | 1/128 @ 0.119772 | 4 | - | pass |
| `signs_roll` | Signs | Sign roll via roll_turn | a physical response to the control | clack, cloth | layered | -34.7 / -21.1 | 16.6 / - | 4/128 @ 0.016720 | 6 | - | pass |
| `signs_stamp` | Signs | Sign stamp via stamp | a physical response to the control | thud, clack | layered | -24.3 / -18.6 | 33.0 / - | 2/128 @ 0.068474 | 4 | - | pass |
| `signs_storm` | Signs | Sign storm via map_lamp | a positive switch | pullchain, relay | layered | -34.6 / -21.2 | 15.6 / - | 9/128 @ 0.008712 | 24 | - | pass |
| `signs_tag` | Signs | Sign tag via tag | a physical response to the control | paper, stitch | layered | -38.6 / -19.5 | 15.6 / - | 31/128 @ 0.004546 | 14 | - | pass |
| `signs_tape` | Signs | Sign tape via counter_turn | a single increment | knob | single | -45.6 / -27.8 | 27.0 / - | 40/128 @ 0.003549 | 16 | - | pass |
| `signs_tear` | Signs | Sign tear via ticket_tear | a rough paper edge | tear | single | -33.4 / -21.6 | 17.3 / - | 53/128 @ 0.008055 | 26 | - | pass |
| `signs_tick` | Signs | Sign tick via tag | a physical response to the control | paper, stitch | layered | -40.7 / -23.5 | 16.5 / - | 9/128 @ 0.004792 | 14 | - | pass |
| `signs_urgent` | Signs | Sign urgent via map_lamp | a positive switch | pullchain, relay | layered | -31.8 / -19.1 | 16.6 / - | 1/128 @ 0.013155 | 24 | - | pass |
| `signs_wish` | Signs | Sign wish via patch_sew | thread through cloth | cloth, stitch, stitch, stitch, stitch | layered | -35.9 / -23.1 | 16.1 / - | 4/128 @ 0.008322 | 12 | - | pass |
| `stamp` | Signs | Ui / stamp | readable through motion | thud, clack | layered | -25.9 / -16.9 | 16.7 / - | 1/128 @ 0.063137 | 4 | - | pass |
| `stamp_best` | Signs | Ui / stamp best | a firm final mark | thud, giant, clack, enamel | layered | -23.1 / -14.5 | 16.4 / - | 2/128 @ 0.049169 | 4 | - | pass |
| `tag` | Signs | Ui / tag | readable through motion | paper, stitch | layered | -35.7 / -20.5 | 33.0 / - | 1/128 @ 0.009461 | 14 | - | pass |
| `ticket` | Signs | Ride / ticket | readable through motion | swing, chain, clack | layered | -29.8 / -17.4 | 16.1 / - | 4/128 @ 0.014617 | 12 | - | pass |
| `ticket_tear` | Signs | Ui / ticket tear | a rough paper edge | tear | single | -31.7 / -23.4 | 16.2 / - | 23/128 @ 0.014080 | 26 | - | pass |
| `ui_away` | Signs | Ui / ui away | tactile feedback | cloth, chain | layered | -38.7 / -31.0 | 33.2 / - | 3/128 @ 0.008988 | 12 | - | pass |
| `ui_badge` | Signs | Ui / ui badge | tactile feedback | chain, enamel | layered | -35.1 / -21.7 | 16.8 / - | 4/128 @ 0.015650 | 50 | - | pass |
| `ui_best` | Signs | Ui / ui best | tactile feedback | thud, giant, clack, enamel | layered | -21.1 / -16.5 | 17.3 / - | 3/128 @ 0.012788 | 4 | - | pass |
| `ui_card` | Signs | Ui / ui card | tactile feedback | chain, thud | layered | -36.5 / -29.8 | 15.8 / - | 3/128 @ 0.002933 | 32 | - | pass |
| `ui_count` | Signs | Ui / ui count | tactile feedback | knob | single | -36.4 / -18.7 | 33.2 / - | 40/128 @ 0.010140 | 16 | - | pass |
| `ui_done` | Signs | Ui / ui done | tactile feedback | paper, cloth | layered | -38.8 / -20.5 | 16.6 / - | 2/128 @ 0.010673 | 16 | - | pass |
| `ui_eyes` | Signs | Ui / ui eyes | tactile feedback | breath | single | -35.3 / -25.5 | 33.8 / - | 5/128 @ 0.022456 | 18 | - | pass |
| `ui_fare` | Signs | Ui / ui fare | tactile feedback | paper, stitch | layered | -37.2 / -22.5 | 16.4 / - | 9/128 @ 0.004964 | 14 | - | pass |
| `ui_gold` | Signs | Ui / ui gold | tactile feedback | paper, doorbell | layered | -34.5 / -20.2 | 32.6 / - | 9/128 @ 0.014880 | 14 | - | pass |
| `ui_ink` | Signs | Ui / ui ink | tactile feedback | drip, cloth | layered | -35.1 / -26.2 | 16.5 / - | 5/128 @ 0.024494 | 26 | - | pass |
| `ui_machine` | Signs | Ui / ui machine | tactile feedback | crank, clack | layered | -29.6 / -19.7 | 17.2 / - | 2/128 @ 0.025580 | 0 | - | pass |
| `ui_paid` | Signs | Ui / ui paid | tactile feedback | paper | single | -34.9 / -19.2 | 16.1 / - | 9/128 @ 0.007198 | 14 | - | pass |
| `ui_press` | Signs | Button press via badge_press | a definite catch | enamel, knob | layered | -26.6 / -14.5 | 15.7 / - | 2/128 @ 0.006951 | 2 | - | pass |
| `ui_print` | Signs | Ui / ui print | tactile feedback | clack, paperfeed | layered | -26.5 / -14.0 | 17.0 / - | 3/128 @ 0.019065 | 8 | - | pass |
| `ui_roll` | Signs | Ui / ui roll | tactile feedback | clack, cloth | layered | -33.4 / -18.5 | 33.2 / - | 3/128 @ 0.007765 | 6 | - | pass |
| `ui_rolled` | Signs | Ui / ui rolled | tactile feedback | thud, knob | layered | -34.2 / -21.3 | 17.0 / - | 1/128 @ 0.020948 | 4 | - | pass |
| `ui_rope` | Signs | Ui / ui rope | tactile feedback | chain, cloth, pullchain | layered | -36.1 / -27.7 | 16.9 / - | 2/128 @ 0.005487 | 14 | - | pass |
| `ui_sold` | Signs | Ui / ui sold | tactile feedback | scissors, paper, coin | layered | -33.7 / -18.3 | 17.1 / - | 4/128 @ 0.014732 | 6 | - | pass |
| `ui_stamp` | Signs | Ui / ui stamp | tactile feedback | thud, clack | layered | -26.0 / -18.3 | 33.1 / - | 2/128 @ 0.045745 | 4 | - | pass |
| `ui_stitch` | Signs | Ui / ui stitch | tactile feedback | stitch, cloth | layered | -37.4 / -22.1 | 27.2 / - | 9/128 @ 0.008492 | 22 | - | pass |
| `ui_tear` | Signs | Button tear via ticket_tear | a rough paper edge | tear | single | -31.5 / -19.7 | 18.1 / - | 53/128 @ 0.010069 | 26 | - | pass |
| `ui_tick` | Signs | Button tick via tag | a physical response to the control | paper, stitch | layered | -37.5 / -18.4 | 17.5 / - | 31/128 @ 0.005121 | 14 | - | pass |
| `ui_touch` | Signs | Button touch via badge_touch | a physical response to the control | knob | single | -41.9 / -27.5 | 28.4 / - | 29/128 @ 0.005771 | 16 | - | pass |
| `ui_undo` | Signs | Ui / ui undo | tactile feedback | stitch, stitch, stitch, cloth | layered | -33.2 / -23.4 | 16.2 / - | 2/128 @ 0.032297 | 24 | - | pass |

## Recordings

Roblox Creator Store metadata checked on 2026-12-24. Each asset is published, free, by verified ProSoundEffects (7462895450). Duration from AudioPlayer in the hidden local place. Cuts in seconds. Folk shares the desk but has its own cut names. Library gain normalizes a cut by its loudest weighted 80 ms, a loop by its full weighted RMS.

| Use | ID | Recording | Maker | Length (s) | Source interval (s) |
|---|---|---|---|---:|---|
| bus/airbrake | [9114659986](https://create.roblox.com/store/asset/9114659986) | Greyhound Bus Air Brakes Hiss 5 | ProSoundEffects | 4.092 | 2.013 to 2.930 |
| bus/airbrake | [9114659843](https://create.roblox.com/store/asset/9114659843) | Greyhound Bus Air Brakes Hiss 1 | ProSoundEffects | 4.027 | 0.893 to 1.960 |
| bus/airbrake | [9114660025](https://create.roblox.com/store/asset/9114660025) | Greyhound Bus Air Brakes Hiss 3 | ProSoundEffects | 4.442 | 0.860 to 1.810 |
| bus/airbrake | [9114660025](https://create.roblox.com/store/asset/9114660025) | Greyhound Bus Air Brakes Hiss 3 | ProSoundEffects | 4.442 | 3.173 to 4.020 |
| bus/baby | [9113230884](https://create.roblox.com/store/asset/9113230884) | Baby Babble Cu Breathes Coos Efforts 1 | ProSoundEffects | 14.227 | 0.273 to 0.900 |
| bus/baby | [9113230884](https://create.roblox.com/store/asset/9113230884) | Baby Babble Cu Breathes Coos Efforts 1 | ProSoundEffects | 14.227 | 1.020 to 1.820 |
| bus/baby | [9113230884](https://create.roblox.com/store/asset/9113230884) | Baby Babble Cu Breathes Coos Efforts 1 | ProSoundEffects | 14.227 | 6.760 to 7.220 |
| bus/baby | [9113230884](https://create.roblox.com/store/asset/9113230884) | Baby Babble Cu Breathes Coos Efforts 1 | ProSoundEffects | 14.227 | 7.760 to 8.060 |
| bus/bang | [9113135451](https://create.roblox.com/store/asset/9113135451) | Apartment Bumps 1 | ProSoundEffects | 10.272 | 2.720 to 3.620 |
| bus/bang | [9113135451](https://create.roblox.com/store/asset/9113135451) | Apartment Bumps 1 | ProSoundEffects | 10.272 | 7.038 to 7.730 |
| bus/bench | [9113805011](https://create.roblox.com/store/asset/9113805011) | Church Pews Creaking Seats Benches 3 | ProSoundEffects | 7.213 | 4.000 to 4.900 |
| bus/bench | [9113805118](https://create.roblox.com/store/asset/9113805118) | Church Pews Creaking Seats Benches 8 | ProSoundEffects | 2.406 | 1.973 to 2.350 |
| bus/bench | [9113805068](https://create.roblox.com/store/asset/9113805068) | Church Pews Creaking Seats Benches 7 | ProSoundEffects | 4.513 | 2.713 to 3.700 |
| bus/blanket | [9113455017](https://create.roblox.com/store/asset/9113455017) | Blanket Handle 2 | ProSoundEffects | 2.411 | 0.480 to 1.330 |
| bus/blanket | [9117373366](https://create.roblox.com/store/asset/9117373366) | Pillow Blanket 1 | ProSoundEffects | 1.867 | 0.598 to 0.960 |
| bus/boom | [9120018172](https://create.roblox.com/store/asset/9120018172) | Thunder Distant Boom Thud Rapid Hits 20 | ProSoundEffects | 4.526 | 0.340 to 3.040 |
| bus/bough | [9125407481](https://create.roblox.com/store/asset/9125407481) | Bow Stretches Wood Creaking Ripping Tearing  | ProSoundEffects | 1.142 | 0.210 to 0.960 |
| bus/bough | [9125407169](https://create.roblox.com/store/asset/9125407169) | Bow Stretches Wood Creaking Ripping Tearing  | ProSoundEffects | 1.448 | 0.400 to 1.160 |
| bus/bough | [9125405369](https://create.roblox.com/store/asset/9125405369) | Bow Stretches Wood Creaking Ripping Tearing  | ProSoundEffects | 1.498 | 0.220 to 1.240 |
| bus/bough | [9125406760](https://create.roblox.com/store/asset/9125406760) | Bow Stretches Wood Creaking Ripping Tearing  | ProSoundEffects | 1.274 | 0.200 to 0.840 |
| bus/bough | [9120261928](https://create.roblox.com/store/asset/9120261928) | Tree Creak 1 | ProSoundEffects | 19.787 | 2.310 to 2.520 |
| bus/brakesqueak | [9114659986](https://create.roblox.com/store/asset/9114659986) | Greyhound Bus Air Brakes Hiss 5 | ProSoundEffects | 4.092 | 0.670 to 0.870 |
| bus/brakesqueak | [9114660025](https://create.roblox.com/store/asset/9114660025) | Greyhound Bus Air Brakes Hiss 3 | ProSoundEffects | 4.442 | 0.280 to 0.460 |
| bus/brakesqueak | [9114659834](https://create.roblox.com/store/asset/9114659834) | Greyhound Bus Air Brakes Hiss 2 | ProSoundEffects | 3.181 | 0.220 to 0.500 |
| bus/breaker | [9119716802](https://create.roblox.com/store/asset/9119716802) | Switch Circuit Breaker Clicks 2 | ProSoundEffects | 1.115 | 0.298 to 0.620 |
| bus/breath | [9113586280](https://create.roblox.com/store/asset/9113586280) | Breath Exhale 20 | ProSoundEffects | 2.229 | 0.020 to 0.340 |
| bus/breath | [9113586144](https://create.roblox.com/store/asset/9113586144) | Breath Exhale 17 | ProSoundEffects | 3.264 | 0.083 to 0.600 |
| bus/breathy | [9116453396](https://create.roblox.com/store/asset/9116453396) | Male Reaction 1 | ProSoundEffects | 1.393 | 0.032 to 1.094 |
| bus/catch | [9125657723](https://create.roblox.com/store/asset/9125657723) | Mercedes- Benz 280 Sl Failed Starts Engine S | ProSoundEffects | 3.642 | 0.933 to 2.960 |
| bus/catch | [9125657802](https://create.roblox.com/store/asset/9125657802) | Mercedes- Benz 280 Sl Failed Starts Engine S | ProSoundEffects | 3.232 | 1.563 to 3.020 |
| bus/chain | [9113760225](https://create.roblox.com/store/asset/9113760225) | Chain Movement 3 | ProSoundEffects | 1.172 | 0.660 to 0.900 |
| bus/chain | [9113760351](https://create.roblox.com/store/asset/9113760351) | Chain Movement 5 | ProSoundEffects | 1.657 | 0.020 to 0.370 |
| bus/chain | [9113760343](https://create.roblox.com/store/asset/9113760343) | Chain Movement 6 | ProSoundEffects | 1.749 | 0.040 to 0.490 |
| bus/chatter | [9125959246](https://create.roblox.com/store/asset/9125959246) | Slowed Bubbles Bursts Of Thick Liquid Moveme | ProSoundEffects | 5.749 | 0.050 to 0.440 |
| bus/chatter | [9125959246](https://create.roblox.com/store/asset/9125959246) | Slowed Bubbles Bursts Of Thick Liquid Moveme | ProSoundEffects | 5.749 | 1.920 to 2.340 |
| bus/chatter | [9125959246](https://create.roblox.com/store/asset/9125959246) | Slowed Bubbles Bursts Of Thick Liquid Moveme | ProSoundEffects | 5.749 | 3.610 to 4.070 |
| bus/chorus | [9113785968](https://create.roblox.com/store/asset/9113785968) | Childrens Voices 4 | ProSoundEffects | 6.304 | 0.913 to 2.830 |
| bus/chorus | [9113786019](https://create.roblox.com/store/asset/9113786019) | Childrens Voices 5 | ProSoundEffects | 4.395 | 1.198 to 2.600 |
| bus/clack | [9113042661](https://create.roblox.com/store/asset/9113042661) | Adding Machine 1 | ProSoundEffects | 3.253 | 0.660 to 0.960 |
| bus/clack | [9113042661](https://create.roblox.com/store/asset/9113042661) | Adding Machine 1 | ProSoundEffects | 3.253 | 1.200 to 1.500 |
| bus/clack | [9113042661](https://create.roblox.com/store/asset/9113042661) | Adding Machine 1 | ProSoundEffects | 3.253 | 1.648 to 1.980 |
| bus/clack | [9113042661](https://create.roblox.com/store/asset/9113042661) | Adding Machine 1 | ProSoundEffects | 3.253 | 2.130 to 2.450 |
| bus/cloth | [9113819586](https://create.roblox.com/store/asset/9113819586) | Cloth Flap 11 | ProSoundEffects | 0.537 | 0.030 to 0.300 |
| bus/cloth | [9113820124](https://create.roblox.com/store/asset/9113820124) | Cloth Flap 20 | ProSoundEffects | 0.613 | 0.030 to 0.320 |
| bus/cloth | [9113819689](https://create.roblox.com/store/asset/9113819689) | Cloth Flap 12 | ProSoundEffects | 0.594 | 0.040 to 0.320 |
| bus/cloth | [9113819607](https://create.roblox.com/store/asset/9113819607) | Cloth Flap 9 | ProSoundEffects | 0.515 | 0.030 to 0.280 |
| bus/coin | [9113849011](https://create.roblox.com/store/asset/9113849011) | Coins Drop Wood Table Hits Brass Gear 6 | ProSoundEffects | 1.390 | 0.000 to 0.400 |
| bus/coin | [9113848943](https://create.roblox.com/store/asset/9113848943) | Coins Drop Wood Table Hits Brass Gear 4 | ProSoundEffects | 0.959 | 0.000 to 0.420 |
| bus/coin | [9113848780](https://create.roblox.com/store/asset/9113848780) | Coins Drop Wood Table Hits Brass Gear 1 | ProSoundEffects | 0.887 | 0.000 to 0.380 |
| bus/coin | [9113848878](https://create.roblox.com/store/asset/9113848878) | Coins Drop Wood Table Hits Brass Gear 2 | ProSoundEffects | 1.948 | 0.000 to 0.420 |
| bus/coo | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 0.774 to 0.920 |
| bus/coo | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 2.180 to 2.420 |
| bus/coo | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 3.740 to 4.000 |
| bus/coo | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 4.774 to 4.940 |
| bus/coo | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 5.450 to 5.680 |
| bus/coo | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 6.360 to 6.640 |
| bus/cough | [9125657802](https://create.roblox.com/store/asset/9125657802) | Mercedes- Benz 280 Sl Failed Starts Engine S | ProSoundEffects | 3.232 | 0.308 to 1.130 |
| bus/crackwood | [9120258937](https://create.roblox.com/store/asset/9120258937) | Tree Branches Breaking Snapping Cracking 2 | ProSoundEffects | 3.701 | 0.923 to 1.120 |
| bus/crackwood | [9120258937](https://create.roblox.com/store/asset/9120258937) | Tree Branches Breaking Snapping Cracking 2 | ProSoundEffects | 3.701 | 2.260 to 2.580 |
| bus/crackwood | [9120259141](https://create.roblox.com/store/asset/9120259141) | Tree Branches Breaking Snapping Cracking 6 | ProSoundEffects | 3.339 | 1.060 to 1.560 |
| bus/crank | [9113042942](https://create.roblox.com/store/asset/9113042942) | Adding Machine 6 | ProSoundEffects | 5.259 | 0.270 to 0.580 |
| bus/crank | [9113042914](https://create.roblox.com/store/asset/9113042914) | Adding Machine 5 | ProSoundEffects | 2.933 | 0.530 to 0.800 |
| bus/crayon | [9113781512](https://create.roblox.com/store/asset/9113781512) | Chalkboard 8 | ProSoundEffects | 3.103 | 0.000 to 0.160 |
| bus/crayon | [9113781512](https://create.roblox.com/store/asset/9113781512) | Chalkboard 8 | ProSoundEffects | 3.103 | 0.320 to 0.470 |
| bus/crayon | [9113781512](https://create.roblox.com/store/asset/9113781512) | Chalkboard 8 | ProSoundEffects | 3.103 | 1.080 to 1.220 |
| bus/crayon | [9113781512](https://create.roblox.com/store/asset/9113781512) | Chalkboard 8 | ProSoundEffects | 3.103 | 1.880 to 2.040 |
| bus/crayon | [9113781693](https://create.roblox.com/store/asset/9113781693) | Chalkboard 12 | ProSoundEffects | 2.015 | 0.000 to 0.180 |
| bus/creak | [9114496277](https://create.roblox.com/store/asset/9114496277) | Floor Creaks Short Med Wood Creaks 24 | ProSoundEffects | 3.955 | 0.338 to 0.720 |
| bus/creak | [9114496277](https://create.roblox.com/store/asset/9114496277) | Floor Creaks Short Med Wood Creaks 24 | ProSoundEffects | 3.955 | 1.300 to 1.650 |
| bus/creak | [9114493757](https://create.roblox.com/store/asset/9114493757) | Floor Creaks Short Med Wood Creaks 2 | ProSoundEffects | 5.130 | 0.138 to 1.100 |
| bus/creak | [9114493757](https://create.roblox.com/store/asset/9114493757) | Floor Creaks Short Med Wood Creaks 2 | ProSoundEffects | 5.130 | 2.298 to 2.550 |
| bus/creak | [9114494715](https://create.roblox.com/store/asset/9114494715) | Floor Creaks Short Med Wood Creaks 1 | ProSoundEffects | 4.892 | 0.300 to 1.250 |
| bus/creak | [9114494715](https://create.roblox.com/store/asset/9114494715) | Floor Creaks Short Med Wood Creaks 1 | ProSoundEffects | 4.892 | 1.853 to 2.100 |
| bus/cup | [9119923655](https://create.roblox.com/store/asset/9119923655) | Tea Cup Impacts 9 | ProSoundEffects | 0.533 | 0.000 to 0.300 |
| bus/cup | [9119938301](https://create.roblox.com/store/asset/9119938301) | Tea Cup Impacts 17 | ProSoundEffects | 0.811 | 0.000 to 0.220 |
| bus/cup | [9119937528](https://create.roblox.com/store/asset/9119937528) | Tea Cup Impacts 19 | ProSoundEffects | 3.392 | 0.500 to 0.780 |
| bus/cup | [9119937528](https://create.roblox.com/store/asset/9119937528) | Tea Cup Impacts 19 | ProSoundEffects | 3.392 | 0.710 to 1.070 |
| bus/cup | [9119937528](https://create.roblox.com/store/asset/9119937528) | Tea Cup Impacts 19 | ProSoundEffects | 3.392 | 1.700 to 1.940 |
| bus/cup | [9119937528](https://create.roblox.com/store/asset/9119937528) | Tea Cup Impacts 19 | ProSoundEffects | 3.392 | 1.930 to 2.210 |
| bus/cups | [9114118481](https://create.roblox.com/store/asset/9114118481) | Dishes Shaking 4 | ProSoundEffects | 3.360 | 0.250 to 1.450 |
| bus/cups | [9114118480](https://create.roblox.com/store/asset/9114118480) | Dishes Shaking 3 | ProSoundEffects | 4.160 | 0.623 to 1.650 |
| bus/cups | [9114118300](https://create.roblox.com/store/asset/9114118300) | Dishes Shaking 6 | ProSoundEffects | 4.565 | 1.428 to 2.700 |
| bus/cups | [9114118069](https://create.roblox.com/store/asset/9114118069) | Dishes Shaking 5 | ProSoundEffects | 2.933 | 0.423 to 1.680 |
| bus/deskbell | [9114058586](https://create.roblox.com/store/asset/9114058586) | Desk Bell Counter Service 7 | ProSoundEffects | 4.772 | 0.193 to 2.330 |
| bus/dirt | [9118687058](https://create.roblox.com/store/asset/9118687058) | Rocks Dirt Impacts In Ground 35 | ProSoundEffects | 0.286 | 0.000 to 0.200 |
| bus/dirt | [9118688017](https://create.roblox.com/store/asset/9118688017) | Rocks Dirt Impacts In Ground 46 | ProSoundEffects | 0.522 | 0.000 to 0.200 |
| bus/dirt | [9118686201](https://create.roblox.com/store/asset/9118686201) | Rocks Dirt Impacts In Ground 23 | ProSoundEffects | 0.459 | 0.020 to 0.200 |
| bus/doorair | [9114661790](https://create.roblox.com/store/asset/9114661790) | Greyhound Bus Sliding Doors Open Close 3 | ProSoundEffects | 4.960 | 1.738 to 3.050 |
| bus/doorbell | [9119642644](https://create.roblox.com/store/asset/9119642644) | Store Entry Bell 1 | ProSoundEffects | 5.195 | 0.000 to 2.800 |
| bus/doorclunk | [9114661760](https://create.roblox.com/store/asset/9114661760) | Greyhound Bus Sliding Doors Open Close 1 | ProSoundEffects | 6.405 | 1.448 to 1.850 |
| bus/doorclunk | [9114661764](https://create.roblox.com/store/asset/9114661764) | Greyhound Bus Sliding Doors Open Close 2 | ProSoundEffects | 7.308 | 1.620 to 2.020 |
| bus/doorclunk | [9114661760](https://create.roblox.com/store/asset/9114661760) | Greyhound Bus Sliding Doors Open Close 1 | ProSoundEffects | 6.405 | 0.220 to 0.520 |
| bus/doorclunk | [9114661764](https://create.roblox.com/store/asset/9114661764) | Greyhound Bus Sliding Doors Open Close 2 | ProSoundEffects | 7.308 | 0.320 to 0.620 |
| bus/doorhiss | [9114661760](https://create.roblox.com/store/asset/9114661760) | Greyhound Bus Sliding Doors Open Close 1 | ProSoundEffects | 6.405 | 3.478 to 3.900 |
| bus/doorhiss | [9114661764](https://create.roblox.com/store/asset/9114661764) | Greyhound Bus Sliding Doors Open Close 2 | ProSoundEffects | 7.308 | 4.620 to 5.120 |
| bus/doorslam | [9114661760](https://create.roblox.com/store/asset/9114661760) | Greyhound Bus Sliding Doors Open Close 1 | ProSoundEffects | 6.405 | 5.153 to 6.000 |
| bus/doorslam | [9114661764](https://create.roblox.com/store/asset/9114661764) | Greyhound Bus Sliding Doors Open Close 2 | ProSoundEffects | 7.308 | 6.473 to 7.220 |
| bus/doorslam | [9114660515](https://create.roblox.com/store/asset/9114660515) | Greyhound Bus Door Open Close 1 | ProSoundEffects | 4.088 | 2.250 to 2.950 |
| bus/dribble | [9114175929](https://create.roblox.com/store/asset/9114175929) | Drip Plop Series Of Dribbles 5 | ProSoundEffects | 0.536 | 0.000 to 0.220 |
| bus/dribble | [9114176192](https://create.roblox.com/store/asset/9114176192) | Drip Plop Series Of Dribbles 10 | ProSoundEffects | 0.753 | 0.000 to 0.190 |
| bus/drip | [9126190246](https://create.roblox.com/store/asset/9126190246) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 2.667 | 0.156 to 0.384 |
| bus/drip | [9126190246](https://create.roblox.com/store/asset/9126190246) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 2.667 | 0.794 to 0.985 |
| bus/drip | [9126190246](https://create.roblox.com/store/asset/9126190246) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 2.667 | 1.532 to 1.723 |
| bus/drip | [9126190246](https://create.roblox.com/store/asset/9126190246) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 2.667 | 1.811 to 1.969 |
| bus/drip | [9126190246](https://create.roblox.com/store/asset/9126190246) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 2.667 | 2.068 to 2.277 |
| bus/drip | [9114176192](https://create.roblox.com/store/asset/9114176192) | Drip Plop Series Of Dribbles 10 | ProSoundEffects | 0.753 | 0.000 to 0.214 |
| bus/enamel | [9114313981](https://create.roblox.com/store/asset/9114313981) | Enamel Hit 15 | ProSoundEffects | 0.351 | 0.000 to 0.300 |
| bus/enamel | [9114313819](https://create.roblox.com/store/asset/9114313819) | Enamel Hit 12 | ProSoundEffects | 0.839 | 0.000 to 0.300 |
| bus/enamel | [9114314116](https://create.roblox.com/store/asset/9114314116) | Enamel Hit 20 | ProSoundEffects | 0.580 | 0.000 to 0.300 |
| bus/enamel | [9114313577](https://create.roblox.com/store/asset/9114313577) | Enamel Hit 6 | ProSoundEffects | 0.954 | 0.000 to 0.300 |
| bus/enamel | [9114313121](https://create.roblox.com/store/asset/9114313121) | Enamel Hit 3 | ProSoundEffects | 0.889 | 0.000 to 0.300 |
| bus/enamel | [9114313107](https://create.roblox.com/store/asset/9114313107) | Enamel Hit 1 | ProSoundEffects | 0.890 | 0.000 to 0.300 |
| bus/fall | [9113480917](https://create.roblox.com/store/asset/9113480917) | Body Fall Thud 1 | ProSoundEffects | 0.375 | 0.108 to 0.373 |
| bus/fall | [9113480915](https://create.roblox.com/store/asset/9113480915) | Body Fall Thud 2 | ProSoundEffects | 1.081 | 0.060 to 0.560 |
| bus/foam | [9114437277](https://create.roblox.com/store/asset/9114437277) | Fire Extinguisher 2 | ProSoundEffects | 1.857 | 0.000 to 1.700 |
| bus/foam | [9114437231](https://create.roblox.com/store/asset/9114437231) | Fire Extinguisher 1 | ProSoundEffects | 0.990 | 0.000 to 0.900 |
| bus/foot | [9114523345](https://create.roblox.com/store/asset/9114523345) | Foot Stomp 3 | ProSoundEffects | 0.448 | 0.000 to 0.300 |
| bus/foot | [9114523358](https://create.roblox.com/store/asset/9114523358) | Foot Stomp 4 | ProSoundEffects | 0.465 | 0.000 to 0.300 |
| bus/foot | [9114523161](https://create.roblox.com/store/asset/9114523161) | Foot Stomp 1 | ProSoundEffects | 0.453 | 0.000 to 0.300 |
| bus/foot | [9114523351](https://create.roblox.com/store/asset/9114523351) | Foot Stomp 2 | ProSoundEffects | 0.455 | 0.000 to 0.300 |
| bus/foot | [9114523636](https://create.roblox.com/store/asset/9114523636) | Foot Stomp 5 | ProSoundEffects | 0.467 | 0.000 to 0.300 |
| bus/gasp | [9114013031](https://create.roblox.com/store/asset/9114013031) | Crowd Reaction 1 | ProSoundEffects | 4.576 | 0.460 to 1.760 |
| bus/gearshift | [9116498925](https://create.roblox.com/store/asset/9116498925) | Mercedes- Benz 280 Sl Gear Shift Movement 9 | ProSoundEffects | 1.114 | 0.235 to 0.670 |
| bus/gearshift | [9116499192](https://create.roblox.com/store/asset/9116499192) | Mercedes- Benz 280 Sl Gear Shift Movement 13 | ProSoundEffects | 0.682 | 0.134 to 0.487 |
| bus/gearshift | [9114564801](https://create.roblox.com/store/asset/9114564801) | Gearshift 2 | ProSoundEffects | 8.203 | 1.889 to 2.210 |
| bus/giant | [9114080709](https://create.roblox.com/store/asset/9114080709) | Dinosaur Footsteps Boomy Thumps 16 | ProSoundEffects | 2.024 | 0.000 to 1.600 |
| bus/giggle | [9113785260](https://create.roblox.com/store/asset/9113785260) | Child Laughs 2 | ProSoundEffects | 0.935 | 0.060 to 0.510 |
| bus/giggle | [9113785343](https://create.roblox.com/store/asset/9113785343) | Child Laughs 3 | ProSoundEffects | 1.029 | 0.020 to 0.620 |
| bus/giggle | [9113785147](https://create.roblox.com/store/asset/9113785147) | Child Laughs 1 | ProSoundEffects | 1.151 | 0.080 to 0.530 |
| bus/glasstap | [9119919230](https://create.roblox.com/store/asset/9119919230) | Tap On Glass Window 10 | ProSoundEffects | 2.272 | 0.360 to 0.520 |
| bus/glasstap | [9119919230](https://create.roblox.com/store/asset/9119919230) | Tap On Glass Window 10 | ProSoundEffects | 2.272 | 0.720 to 0.980 |
| bus/glasstap | [9119919230](https://create.roblox.com/store/asset/9119919230) | Tap On Glass Window 10 | ProSoundEffects | 2.272 | 1.420 to 1.580 |
| bus/growl | [9113907064](https://create.roblox.com/store/asset/9113907064) | Contrabass Clarinet Simulated Whale Sounds 3 | ProSoundEffects | 6.618 | 0.200 to 1.150 |
| bus/halldoor | [9119208088](https://create.roblox.com/store/asset/9119208088) | Sliding Metal Door 1 | ProSoundEffects | 7.861 | 0.862 to 5.750 |
| bus/handbell | [9113584433](https://create.roblox.com/store/asset/9113584433) | Brass Hand Bell 1 | ProSoundEffects | 9.483 | 0.000 to 3.120 |
| bus/handbell | [9113583408](https://create.roblox.com/store/asset/9113583408) | Brass Bell Various Rings Long Decays 1 | ProSoundEffects | 5.677 | 0.260 to 2.960 |
| bus/hasp | [9116725218](https://create.roblox.com/store/asset/9116725218) | Metal Latches 17 | ProSoundEffects | 2.005 | 0.018 to 0.648 |
| bus/hasp | [9116728376](https://create.roblox.com/store/asset/9116728376) | Metal Latches 2 | ProSoundEffects | 1.395 | 0.000 to 0.550 |
| bus/hat | [9114785340](https://create.roblox.com/store/asset/9114785340) | Hat Take Off 2 | ProSoundEffects | 1.870 | 0.353 to 0.520 |
| bus/hinge | [9120881979](https://create.roblox.com/store/asset/9120881979) | Wood Groan Creak Opening Wood Chest Coffin 9 | ProSoundEffects | 0.821 | 0.109 to 0.740 |
| bus/hinge | [9120881682](https://create.roblox.com/store/asset/9120881682) | Wood Groan Creak Opening Wood Chest Coffin 5 | ProSoundEffects | 1.070 | 0.063 to 0.621 |
| bus/horn | [9114661361](https://create.roblox.com/store/asset/9114661361) | Greyhound Bus Horn Honks Short Long 2 | ProSoundEffects | 1.438 | 0.108 to 1.180 |
| bus/horn | [9114661388](https://create.roblox.com/store/asset/9114661388) | Greyhound Bus Horn Honks Short Long 4 | ProSoundEffects | 1.835 | 0.040 to 1.190 |
| bus/ignition | [9112994669](https://create.roblox.com/store/asset/9112994669) | 1988 Lincoln Town Car 1 | ProSoundEffects | 2.336 | 0.212 to 1.646 |
| bus/keys | [9116170262](https://create.roblox.com/store/asset/9116170262) | Keys Grab Set Down 3 | ProSoundEffects | 1.559 | 0.000 to 0.400 |
| bus/keys | [9116174828](https://create.roblox.com/store/asset/9116174828) | Keys Grab Set Down 24 | ProSoundEffects | 0.938 | 0.000 to 0.500 |
| bus/knob | [9118728147](https://create.roblox.com/store/asset/9118728147) | Rotary Switch 9 | ProSoundEffects | 1.082 | 0.000 to 0.160 |
| bus/knock | [9120918417](https://create.roblox.com/store/asset/9120918417) | Wood Knock Knocking On Wooden Door Hits 3 | ProSoundEffects | 1.565 | 0.200 to 1.020 |
| bus/knock | [9120918534](https://create.roblox.com/store/asset/9120918534) | Wood Knock Knocking On Wooden Door Hits 6 | ProSoundEffects | 1.499 | 0.000 to 0.900 |
| bus/leather | [9116254990](https://create.roblox.com/store/asset/9116254990) | Leather Chair 8 | ProSoundEffects | 1.989 | 0.328 to 1.100 |
| bus/leaves | [9116258239](https://create.roblox.com/store/asset/9116258239) | Leaves Slide 1 | ProSoundEffects | 21.077 | 2.100 to 2.400 |
| bus/leaves | [9116258239](https://create.roblox.com/store/asset/9116258239) | Leaves Slide 1 | ProSoundEffects | 21.077 | 5.100 to 5.400 |
| bus/leaves | [9116258239](https://create.roblox.com/store/asset/9116258239) | Leaves Slide 1 | ProSoundEffects | 21.077 | 8.300 to 8.600 |
| bus/lever | [9119727134](https://create.roblox.com/store/asset/9119727134) | Switch Impact On Flip Up Large Metal 2 | ProSoundEffects | 0.443 | 0.038 to 0.360 |
| bus/lid | [9125782643](https://create.roblox.com/store/asset/9125782643) | Pot Clank Put Down Metal Lid On Pot Handle 1 | ProSoundEffects | 1.046 | 0.000 to 0.300 |
| bus/match | [9120930142](https://create.roblox.com/store/asset/9120930142) | Wood Matches 2 | ProSoundEffects | 9.521 | 4.620 to 6.220 |
| bus/match | [9120930155](https://create.roblox.com/store/asset/9120930155) | Wood Matches 1 | ProSoundEffects | 8.614 | 3.320 to 4.920 |
| bus/match | [9120930393](https://create.roblox.com/store/asset/9120930393) | Wood Matches 5 | ProSoundEffects | 10.273 | 6.240 to 7.840 |
| bus/mop | [9120645853](https://create.roblox.com/store/asset/9120645853) | Wet Mop Back Forth Movement On Floor 5 | ProSoundEffects | 2.272 | 1.403 to 1.720 |
| bus/mop | [9120645864](https://create.roblox.com/store/asset/9120645864) | Wet Mop Back Forth Movement On Floor 6 | ProSoundEffects | 2.325 | 1.443 to 1.760 |
| bus/nozzle | [9114557224](https://create.roblox.com/store/asset/9114557224) | Gas Pump Nozzle 1 | ProSoundEffects | 1.823 | 0.060 to 0.460 |
| bus/nozzle | [9114557235](https://create.roblox.com/store/asset/9114557235) | Gas Pump Nozzle 2 | ProSoundEffects | 2.112 | 0.953 to 1.340 |
| bus/nozzle | [9117966484](https://create.roblox.com/store/asset/9117966484) | Pumping Gas Taking Handle Distant Traffic 1 | ProSoundEffects | 4.011 | 0.980 to 1.400 |
| bus/oldhorn | [9112917962](https://create.roblox.com/store/asset/9112917962) | 1934 Rolls- Royce 1 | ProSoundEffects | 2.272 | 0.443 to 0.840 |
| bus/oldhorn | [9112917962](https://create.roblox.com/store/asset/9112917962) | 1934 Rolls- Royce 1 | ProSoundEffects | 2.272 | 1.046 to 1.479 |
| bus/oldhorn | [9112918045](https://create.roblox.com/store/asset/9112918045) | 1934 Rolls- Royce 2 | ProSoundEffects | 3.680 | 1.135 to 1.499 |
| bus/pane | [9114594406](https://create.roblox.com/store/asset/9114594406) | Glass Bump 4 | ProSoundEffects | 3.915 | 0.600 to 1.450 |
| bus/paper | [9125722074](https://create.roblox.com/store/asset/9125722074) | Paper Movement Cu Handling Grabs Flips Wavin | ProSoundEffects | 1.401 | 0.400 to 0.820 |
| bus/paper | [9118106802](https://create.roblox.com/store/asset/9118106802) | Record Sleeve Pulled Out Back In 9 | ProSoundEffects | 0.898 | 0.130 to 0.290 |
| bus/paper | [9116471880](https://create.roblox.com/store/asset/9116471880) | Map Movement 1 | ProSoundEffects | 7.733 | 2.550 to 2.950 |
| bus/paper | [9116471880](https://create.roblox.com/store/asset/9116471880) | Map Movement 1 | ProSoundEffects | 7.733 | 3.900 to 4.250 |
| bus/paper | [9116471880](https://create.roblox.com/store/asset/9116471880) | Map Movement 1 | ProSoundEffects | 7.733 | 5.450 to 5.850 |
| bus/paperfeed | [9113042431](https://create.roblox.com/store/asset/9113042431) | Adding Machine 1 | ProSoundEffects | 1.145 | 0.000 to 1.050 |
| bus/paperfeed | [9113042467](https://create.roblox.com/store/asset/9113042467) | Adding Machine 2 | ProSoundEffects | 1.377 | 0.000 to 1.100 |
| bus/pat | [9119313203](https://create.roblox.com/store/asset/9119313203) | Snowballs Hit Leather Coat Back 5 | ProSoundEffects | 0.882 | 0.180 to 0.340 |
| bus/pat | [9119312904](https://create.roblox.com/store/asset/9119312904) | Snowballs Hit Leather Coat Back 3 | ProSoundEffects | 1.174 | 0.320 to 0.460 |
| bus/pat | [9120271740](https://create.roblox.com/store/asset/9120271740) | Truck Seat Impacts 2 | ProSoundEffects | 0.632 | 0.000 to 0.170 |
| bus/pat | [9120271740](https://create.roblox.com/store/asset/9120271740) | Truck Seat Impacts 2 | ProSoundEffects | 0.632 | 0.280 to 0.410 |
| bus/plank | [9120910993](https://create.roblox.com/store/asset/9120910993) | Wood Impacts 1X2 Planks Hitting Floor 12 | ProSoundEffects | 0.518 | 0.000 to 0.300 |
| bus/plank | [9120910010](https://create.roblox.com/store/asset/9120910010) | Wood Impacts 1X2 Planks Hitting Floor 3 | ProSoundEffects | 0.518 | 0.000 to 0.300 |
| bus/plank | [9120910658](https://create.roblox.com/store/asset/9120910658) | Wood Impacts 1X2 Planks Hitting Floor 7 | ProSoundEffects | 0.525 | 0.000 to 0.300 |
| bus/plank | [9120911163](https://create.roblox.com/store/asset/9120911163) | Wood Impacts 1X2 Planks Hitting Floor 15 | ProSoundEffects | 0.535 | 0.000 to 0.300 |
| bus/pop | [9117848644](https://create.roblox.com/store/asset/9117848644) | Pops Mouth Popping Multiple Versions 7 | ProSoundEffects | 0.808 | 0.120 to 0.280 |
| bus/pop | [9117847793](https://create.roblox.com/store/asset/9117847793) | Pops Mouth Popping Multiple Versions 1 | ProSoundEffects | 0.807 | 0.140 to 0.280 |
| bus/pop | [9113856861](https://create.roblox.com/store/asset/9113856861) | Comic Expulsions Small Pops Tube Blows Wet 6 | ProSoundEffects | 1.057 | 0.000 to 0.200 |
| bus/pour | [9117866003](https://create.roblox.com/store/asset/9117866003) | Pour Tea From Pot Into Cup Liquid 5 | ProSoundEffects | 3.851 | 1.453 to 2.700 |
| bus/pour | [9117865590](https://create.roblox.com/store/asset/9117865590) | Pour Tea From Pot Into Cup Liquid 3 | ProSoundEffects | 5.333 | 0.900 to 2.500 |
| bus/pressure | [9116495722](https://create.roblox.com/store/asset/9116495722) | Medium Pressure Air Release 2 | ProSoundEffects | 4.875 | 0.018 to 1.530 |
| bus/puddle | [9117942768](https://create.roblox.com/store/asset/9117942768) | Puddle Impact Small Footsteps 1 | ProSoundEffects | 1.243 | 0.000 to 0.220 |
| bus/puddle | [9117944976](https://create.roblox.com/store/asset/9117944976) | Puddle Splash 2 | ProSoundEffects | 2.320 | 0.000 to 0.220 |
| bus/pullchain | [9116216027](https://create.roblox.com/store/asset/9116216027) | Lamp Switch Pull Chain Slow Fast Pulls 15 | ProSoundEffects | 0.686 | 0.130 to 0.610 |
| bus/pullchain | [9116215782](https://create.roblox.com/store/asset/9116215782) | Lamp Switch Pull Chain Slow Fast Pulls 12 | ProSoundEffects | 0.953 | 0.120 to 0.620 |
| bus/pullchain | [9116215322](https://create.roblox.com/store/asset/9116215322) | Lamp Switch Pull Chain Slow Fast Pulls 7 | ProSoundEffects | 1.146 | 0.338 to 1.030 |
| bus/pumpbell | [9114556826](https://create.roblox.com/store/asset/9114556826) | Gas Pump Bell Cu Metallic Dinging Muted 1 | ProSoundEffects | 1.821 | 0.220 to 1.120 |
| bus/purr | [9113984526](https://create.roblox.com/store/asset/9113984526) | Creature Purring 5 | ProSoundEffects | 1.181 | 0.045 to 0.872 |
| bus/purr | [9113984654](https://create.roblox.com/store/asset/9113984654) | Creature Purring 7 | ProSoundEffects | 0.861 | 0.000 to 0.450 |
| bus/ratchet | [9118047756](https://create.roblox.com/store/asset/9118047756) | Ratchet Wrench Gear Winding 2 | ProSoundEffects | 4.722 | 0.060 to 0.660 |
| bus/ratchet | [9118047756](https://create.roblox.com/store/asset/9118047756) | Ratchet Wrench Gear Winding 2 | ProSoundEffects | 4.722 | 1.200 to 1.800 |
| bus/ratchet | [9118046636](https://create.roblox.com/store/asset/9118046636) | Ratchet Wrench Gear Winding 5 | ProSoundEffects | 0.631 | 0.000 to 0.380 |
| bus/register | [9113042942](https://create.roblox.com/store/asset/9113042942) | Adding Machine 6 | ProSoundEffects | 5.259 | 0.520 to 2.320 |
| bus/register | [9113042914](https://create.roblox.com/store/asset/9113042914) | Adding Machine 5 | ProSoundEffects | 2.933 | 0.660 to 2.320 |
| bus/relay | [9119717286](https://create.roblox.com/store/asset/9119717286) | Switch Circuit Breaker Clicks 9 | ProSoundEffects | 0.731 | 0.000 to 0.250 |
| bus/relay | [9119717089](https://create.roblox.com/store/asset/9119717089) | Switch Circuit Breaker Clicks 7 | ProSoundEffects | 0.806 | 0.130 to 0.410 |
| bus/relay | [9119716840](https://create.roblox.com/store/asset/9119716840) | Switch Circuit Breaker Clicks 4 | ProSoundEffects | 1.299 | 0.240 to 0.520 |
| bus/rings | [9114018076](https://create.roblox.com/store/asset/9114018076) | Curtain Rings 5 | ProSoundEffects | 1.795 | 0.000 to 0.660 |
| bus/rings | [9114018137](https://create.roblox.com/store/asset/9114018137) | Curtain Rings 6 | ProSoundEffects | 2.107 | 0.000 to 0.920 |
| bus/rope | [9118722583](https://create.roblox.com/store/asset/9118722583) | Rope Zuzz Moving Through Pulley System 1 | ProSoundEffects | 8.577 | 3.380 to 4.380 |
| bus/rope | [9118722583](https://create.roblox.com/store/asset/9118722583) | Rope Zuzz Moving Through Pulley System 1 | ProSoundEffects | 8.577 | 6.700 to 7.700 |
| bus/rubber | [9118743840](https://create.roblox.com/store/asset/9118743840) | Rubber Stretch 1 | ProSoundEffects | 11.179 | 2.340 to 3.340 |
| bus/rubber | [9118743840](https://create.roblox.com/store/asset/9118743840) | Rubber Stretch 1 | ProSoundEffects | 11.179 | 7.000 to 7.900 |
| bus/rubber | [9118743840](https://create.roblox.com/store/asset/9118743840) | Rubber Stretch 1 | ProSoundEffects | 11.179 | 9.300 to 10.020 |
| bus/saw | [9114770027](https://create.roblox.com/store/asset/9114770027) | Handsaw Cuts Wood Cu Back Forth Cutting 1 | ProSoundEffects | 8.604 | 1.580 to 2.160 |
| bus/saw | [9114770027](https://create.roblox.com/store/asset/9114770027) | Handsaw Cuts Wood Cu Back Forth Cutting 1 | ProSoundEffects | 8.604 | 2.780 to 3.380 |
| bus/saw | [9114770027](https://create.roblox.com/store/asset/9114770027) | Handsaw Cuts Wood Cu Back Forth Cutting 1 | ProSoundEffects | 8.604 | 4.260 to 4.840 |
| bus/saw | [9114770027](https://create.roblox.com/store/asset/9114770027) | Handsaw Cuts Wood Cu Back Forth Cutting 1 | ProSoundEffects | 8.604 | 5.760 to 6.380 |
| bus/scissors | [9118827069](https://create.roblox.com/store/asset/9118827069) | Scissors Snap 2 | ProSoundEffects | 0.978 | 0.460 to 0.560 |
| bus/screw | [9118854335](https://create.roblox.com/store/asset/9118854335) | Screw Cap Twisting Bottle Cap 1 | ProSoundEffects | 3.003 | 0.420 to 0.760 |
| bus/screw | [9118854335](https://create.roblox.com/store/asset/9118854335) | Screw Cap Twisting Bottle Cap 1 | ProSoundEffects | 3.003 | 2.388 to 2.800 |
| bus/sheetwind | [9120771434](https://create.roblox.com/store/asset/9120771434) | Wing Flaps 23 | ProSoundEffects | 2.368 | 0.123 to 1.350 |
| bus/shutter | [9120795716](https://create.roblox.com/store/asset/9120795716) | Wood Bang Bang On Wood Box Hollow 30 | ProSoundEffects | 1.344 | 0.124 to 1.000 |
| bus/shutter | [9119126848](https://create.roblox.com/store/asset/9119126848) | Shutter Bangs Rattle Shaking Wood Hits 8 | ProSoundEffects | 1.290 | 0.000 to 0.610 |
| bus/sigh | [9114554782](https://create.roblox.com/store/asset/9114554782) | Gasp Deep Inhale And Exhale 2 | ProSoundEffects | 2.293 | 0.463 to 1.780 |
| bus/sip | [9119956310](https://create.roblox.com/store/asset/9119956310) | Tea Sip 4 | ProSoundEffects | 1.502 | 0.508 to 0.940 |
| bus/sip | [9119956311](https://create.roblox.com/store/asset/9119956311) | Tea Sip 3 | ProSoundEffects | 2.400 | 0.893 to 1.700 |
| bus/siren | [9125718896](https://create.roblox.com/store/asset/9125718896) | Old Siren Pitch Slowly Ascending Descending  | ProSoundEffects | 39.048 | 0.358 to 9.100 |
| bus/slosh | [9119481268](https://create.roblox.com/store/asset/9119481268) | Splashes Small Wet Sloshes Drips 13 | ProSoundEffects | 0.938 | 0.000 to 0.700 |
| bus/slosh | [9117947974](https://create.roblox.com/store/asset/9117947974) | Puddle Stomps Small Water Splashes 18 | ProSoundEffects | 0.361 | 0.020 to 0.359 |
| bus/sneeze | [9119304618](https://create.roblox.com/store/asset/9119304618) | Sneezing Comical 3 | ProSoundEffects | 2.069 | 0.060 to 1.010 |
| bus/sneeze | [9119304769](https://create.roblox.com/store/asset/9119304769) | Sneezing Comical 6 | ProSoundEffects | 2.283 | 0.260 to 0.860 |
| bus/sniff | [9119308485](https://create.roblox.com/store/asset/9119308485) | Sniffs Snorts Cu Sniffling Short Inhales 13 | ProSoundEffects | 1.173 | 0.271 to 0.845 |
| bus/sniff | [9119307841](https://create.roblox.com/store/asset/9119307841) | Sniffs Snorts Cu Sniffling Short Inhales 9 | ProSoundEffects | 1.216 | 0.366 to 0.740 |
| bus/snivel | [9113580039](https://create.roblox.com/store/asset/9113580039) | Boy Snivel Whimper 3 | ProSoundEffects | 1.468 | 0.185 to 0.737 |
| bus/snore | [9113862735](https://create.roblox.com/store/asset/9113862735) | Comic Snoring Male Vocals Steady Pace 5 | ProSoundEffects | 8.306 | 3.468 to 5.380 |
| bus/spatter | [9126181980](https://create.roblox.com/store/asset/9126181980) | Water Drip Distant Single Splattering Drops  | ProSoundEffects | 0.646 | 0.021 to 0.362 |
| bus/spatter | [9126179016](https://create.roblox.com/store/asset/9126179016) | Water Drip Distant Single Splattering Drops  | ProSoundEffects | 0.780 | 0.231 to 0.557 |
| bus/splash | [9117944976](https://create.roblox.com/store/asset/9117944976) | Puddle Splash 2 | ProSoundEffects | 2.320 | 0.000 to 0.600 |
| bus/splashbig | [9117942473](https://create.roblox.com/store/asset/9117942473) | Puddle Impact Big Puddle Splash Footsteps 20 | ProSoundEffects | 2.371 | 0.000 to 0.900 |
| bus/splashbig | [9117940443](https://create.roblox.com/store/asset/9117940443) | Puddle Impact Big Puddle Splash Footsteps 4 | ProSoundEffects | 2.321 | 0.000 to 1.100 |
| bus/splashbig | [9117947034](https://create.roblox.com/store/asset/9117947034) | Puddle Stomps Small Water Splashes 9 | ProSoundEffects | 1.237 | 0.100 to 1.000 |
| bus/splashbig | [9117948597](https://create.roblox.com/store/asset/9117948597) | Puddle Stomps Small Water Splashes 25 | ProSoundEffects | 1.792 | 0.080 to 1.030 |
| bus/spoon | [9119945608](https://create.roblox.com/store/asset/9119945608) | Tea Cup Spoon 6 | ProSoundEffects | 3.829 | 0.280 to 0.830 |
| bus/spoon | [9119945608](https://create.roblox.com/store/asset/9119945608) | Tea Cup Spoon 6 | ProSoundEffects | 3.829 | 2.583 to 3.450 |
| bus/spring | [9119683186](https://create.roblox.com/store/asset/9119683186) | Suspension Squeaks 2 | ProSoundEffects | 12.491 | 11.378 to 11.840 |
| bus/spring | [9119683186](https://create.roblox.com/store/asset/9119683186) | Suspension Squeaks 2 | ProSoundEffects | 12.491 | 8.602 to 9.130 |
| bus/spring | [9119683186](https://create.roblox.com/store/asset/9119683186) | Suspension Squeaks 2 | ProSoundEffects | 12.491 | 9.992 to 10.480 |
| bus/squish | [9113536416](https://create.roblox.com/store/asset/9113536416) | Body Wiggle 1 | ProSoundEffects | 14.293 | 0.800 to 1.600 |
| bus/squish | [9113536416](https://create.roblox.com/store/asset/9113536416) | Body Wiggle 1 | ProSoundEffects | 14.293 | 1.808 to 2.560 |
| bus/squish | [9113536416](https://create.roblox.com/store/asset/9113536416) | Body Wiggle 1 | ProSoundEffects | 14.293 | 3.260 to 3.740 |
| bus/squish | [9113536416](https://create.roblox.com/store/asset/9113536416) | Body Wiggle 1 | ProSoundEffects | 14.293 | 7.780 to 8.180 |
| bus/stampdown | [9114773735](https://create.roblox.com/store/asset/9114773735) | Hands Table 1 | ProSoundEffects | 1.112 | 0.000 to 0.350 |
| bus/stampdown | [9120798134](https://create.roblox.com/store/asset/9120798134) | Wood Bench Hits 2 | ProSoundEffects | 0.598 | 0.000 to 0.350 |
| bus/static | [9118027586](https://create.roblox.com/store/asset/9118027586) | Radio Static 9 | ProSoundEffects | 0.687 | 0.180 to 0.520 |
| bus/steam | [9119628055](https://create.roblox.com/store/asset/9119628055) | Steam Whistle 1 | ProSoundEffects | 4.245 | 0.320 to 2.920 |
| bus/stitch | [9126029570](https://create.roblox.com/store/asset/9126029570) | Switch Small Push Button Sewing Machine Clic | ProSoundEffects | 1.749 | 0.060 to 0.200 |
| bus/stitch | [9126029710](https://create.roblox.com/store/asset/9126029710) | Switch Small Push Button Sewing Machine Clic | ProSoundEffects | 2.469 | 0.968 to 1.060 |
| bus/stitch | [9126029710](https://create.roblox.com/store/asset/9126029710) | Switch Small Push Button Sewing Machine Clic | ProSoundEffects | 2.469 | 1.218 to 1.300 |
| bus/swing | [9118709226](https://create.roblox.com/store/asset/9118709226) | Rope 1 | ProSoundEffects | 1.867 | 0.040 to 1.000 |
| bus/tear | [9125724621](https://create.roblox.com/store/asset/9125724621) | Paper Tear Fast Harsh Rip Rustling Movement  | ProSoundEffects | 1.031 | 0.050 to 0.600 |
| bus/tear | [9125724895](https://create.roblox.com/store/asset/9125724895) | Paper Tear Fast Harsh Rip Rustling Movement  | ProSoundEffects | 2.379 | 0.163 to 0.920 |
| bus/telephone | [9117304268](https://create.roblox.com/store/asset/9117304268) | Phone Ring 1920S Hand Crank Rattly Buzz 1 | ProSoundEffects | 6.016 | 0.078 to 1.480 |
| bus/thud | [9114773735](https://create.roblox.com/store/asset/9114773735) | Hands Table 1 | ProSoundEffects | 1.112 | 0.000 to 0.350 |
| bus/thud | [9120798134](https://create.roblox.com/store/asset/9120798134) | Wood Bench Hits 2 | ProSoundEffects | 0.598 | 0.000 to 0.350 |
| bus/thunder | [9120016037](https://create.roblox.com/store/asset/9120016037) | Thunder Cracks Big Rumbling Blasts Booming 1 | ProSoundEffects | 8.783 | 0.440 to 3.840 |
| bus/thunder | [9120016241](https://create.roblox.com/store/asset/9120016241) | Thunder Cracks Big Rumbling Blasts Booming 4 | ProSoundEffects | 11.766 | 0.400 to 3.400 |
| bus/ticks | [9113958302](https://create.roblox.com/store/asset/9113958302) | Crab Feet Comic 1 | ProSoundEffects | 1.456 | 0.600 to 1.100 |
| bus/turnkey | [9116176570](https://create.roblox.com/store/asset/9116176570) | Keys Insert Into Ignition 2 | ProSoundEffects | 2.707 | 0.000 to 0.420 |
| bus/turnkey | [9116176570](https://create.roblox.com/store/asset/9116176570) | Keys Insert Into Ignition 2 | ProSoundEffects | 2.707 | 0.307 to 0.737 |
| bus/tyredrop | [9120066669](https://create.roblox.com/store/asset/9120066669) | Tire Drop Bounce 2 | ProSoundEffects | 2.077 | 0.070 to 0.302 |
| bus/tyredrop | [9120066669](https://create.roblox.com/store/asset/9120066669) | Tire Drop Bounce 2 | ProSoundEffects | 2.077 | 0.520 to 0.710 |
| bus/warning | [9119162409](https://create.roblox.com/store/asset/9119162409) | Siren Blat 2 | ProSoundEffects | 1.292 | 0.000 to 0.685 |
| bus/whoosh | [9126229255](https://create.roblox.com/store/asset/9126229255) | Whoosh By Fast Airy Swooshing Whipping Thuds | ProSoundEffects | 1.019 | 0.093 to 0.490 |
| bus/whoosh | [9120972321](https://create.roblox.com/store/asset/9120972321) | Wood Whoosh Slicing Air Quick Swings 4 | ProSoundEffects | 0.561 | 0.063 to 0.300 |
| bus/windowboom | [9120761249](https://create.roblox.com/store/asset/9120761249) | Window Rattle 11 | ProSoundEffects | 2.624 | 0.183 to 1.350 |
| bus/windowshake | [9120766393](https://create.roblox.com/store/asset/9120766393) | Window Rattle 23 | ProSoundEffects | 11.605 | 0.560 to 1.060 |
| bus/windowshake | [9120762268](https://create.roblox.com/store/asset/9120762268) | Window Rattle 14 | ProSoundEffects | 2.304 | 0.423 to 0.780 |
| bus/windowshake | [9120762268](https://create.roblox.com/store/asset/9120762268) | Window Rattle 14 | ProSoundEffects | 2.304 | 0.988 to 1.750 |
| bus/windup | [9117044099](https://create.roblox.com/store/asset/9117044099) | Music Box Winding Up 4 | ProSoundEffects | 1.557 | 0.320 to 0.940 |
| bus/windup | [9117044349](https://create.roblox.com/store/asset/9117044349) | Music Box Winding Up 5 | ProSoundEffects | 1.216 | 0.050 to 1.000 |
| bus/wiper | [9112906343](https://create.roblox.com/store/asset/9112906343) | Windshield Wipers 1 | ProSoundEffects | 27.009 | 5.000 to 6.000 |
| bus/zap | [9117072474](https://create.roblox.com/store/asset/9117072474) | Neon Zaps Some Metallic Buzz 1 | ProSoundEffects | 5.195 | 0.846 to 1.104 |
| bus/zap | [9117072474](https://create.roblox.com/store/asset/9117072474) | Neon Zaps Some Metallic Buzz 1 | ProSoundEffects | 5.195 | 1.305 to 1.695 |
| bus/zip | [9121003784](https://create.roblox.com/store/asset/9121003784) | Zipper Fly On Jeans Various Speeds 7 | ProSoundEffects | 1.116 | 0.108 to 0.360 |
| bus/zip | [9113259885](https://create.roblox.com/store/asset/9113259885) | Bag Zipper 7 | ProSoundEffects | 1.611 | 0.058 to 0.450 |
| bed/burner | [9112780438](https://create.roblox.com/store/asset/9112780438) | Fireplace Constant Burning Flame 2 | ProSoundEffects | 36.011 | 16.500 to 25.500 |
| bed/cobbles | [9112886518](https://create.roblox.com/store/asset/9112886518) | Tires Cobblestones 2 | ProSoundEffects | 33.998 | 7.500 to 23.000 |
| bed/crickets | [9112764558](https://create.roblox.com/store/asset/9112764558) | Crickets Night 2 | ProSoundEffects | 36.011 | 0.500 to 35.981 |
| bed/diesel | [9112735582](https://create.roblox.com/store/asset/9112735582) | 1982 Diesel Dump Truck 2 | ProSoundEffects | 33.057 | 15.500 to 28.500 |
| bed/doves | [9113444270](https://create.roblox.com/store/asset/9113444270) | Birds Doves Coo Fly By Wing Flaps Squeaks 2 | ProSoundEffects | 14.852 | 5.500 to 11.000 |
| bed/exhaust | [9112919458](https://create.roblox.com/store/asset/9112919458) | 1934 Rolls- Royce 1 | ProSoundEffects | 46.016 | 1.500 to 34.500 |
| bed/fields | [9116258071](https://create.roblox.com/store/asset/9116258071) | Leaves Rustle Wind Blowing Through Trees 1 | ProSoundEffects | 75.773 | 0.500 to 74.000 |
| bed/fire | [9112780462](https://create.roblox.com/store/asset/9112780462) | Fireplace Constant Burning Flame 4 | ProSoundEffects | 42.752 | 1.500 to 39.500 |
| bed/gusts | [9114057104](https://create.roblox.com/store/asset/9114057104) | Desert Wind Whistley Light Gusts 1 | ProSoundEffects | 37.383 | 7.500 to 29.000 |
| bed/hall | [9125446543](https://create.roblox.com/store/asset/9125446543) | Command Room Tone Deep Air Conditioning Hum | ProSoundEffects | 18.016 | 1.500 to 8.500 |
| bed/howl | [9113286969](https://create.roblox.com/store/asset/9113286969) | Barstow Wind Light Blustery Low Howl 2 | ProSoundEffects | 37.020 | 12.500 to 28.500 |
| bed/hull | [9119646118](https://create.roblox.com/store/asset/9119646118) | Stream Babble 1 | ProSoundEffects | 27.019 | 3.500 to 16.000 |
| bed/motor | [9112919271](https://create.roblox.com/store/asset/9112919271) | 1934 Rolls- Royce 1 | ProSoundEffects | 46.016 | 2.000 to 44.000 |
| bed/neon | [9112823813](https://create.roblox.com/store/asset/9112823813) | Light Bulb Buzz 2 | ProSoundEffects | 49.398 | 1.000 to 46.000 |
| bed/playground | [9112811007](https://create.roblox.com/store/asset/9112811007) | Kids Walla 2 | ProSoundEffects | 44.827 | 3.500 to 24.000 |
| bed/rainground | [9112877184](https://create.roblox.com/store/asset/9112877184) | Splatty Rain 2 | ProSoundEffects | 48.122 | 6.500 to 29.500 |
| bed/rainroof | [9118033647](https://create.roblox.com/store/asset/9118033647) | Rain On Vehicle Roof Interior 1 | ProSoundEffects | 67.321 | 13.500 to 29.500 |
| bed/rattle | [9112889536](https://create.roblox.com/store/asset/9112889536) | Truck Rattles 1 | ProSoundEffects | 41.010 | 13.500 to 38.500 |
| bed/river | [9119646667](https://create.roblox.com/store/asset/9119646667) | Stream Flow 1 | ProSoundEffects | 46.016 | 2.500 to 28.500 |
| bed/storm | [9126099976](https://create.roblox.com/store/asset/9126099976) | Thunder Constant Huge Hissing Strikes Cracki | ProSoundEffects | 46.388 | 18.500 to 38.500 |
| bed/timber | [9112853563](https://create.roblox.com/store/asset/9112853563) | Rain Heavy Rainfall Grass Wooden Roof 2 | ProSoundEffects | 63.872 | 4.500 to 34.000 |
| bed/transformer | [9112889082](https://create.roblox.com/store/asset/9112889082) | Transformer Hum 1 | ProSoundEffects | 36.010 | 1.000 to 31.990 |
| bed/walla | [9112811182](https://create.roblox.com/store/asset/9112811182) | Kids Walla 2 | ProSoundEffects | 53.125 | 24.500 to 44.000 |
| bed/wheels | [9112886486](https://create.roblox.com/store/asset/9112886486) | Tire Constant 2 | ProSoundEffects | 32.059 | 0.500 to 32.000 |
| bed/wind | [9113203785](https://create.roblox.com/store/asset/9113203785) | Attic Wind Whistley Cold Hollow 1 | ProSoundEffects | 94.162 | 34.500 to 87.000 |
| bed/windows | [9120766393](https://create.roblox.com/store/asset/9120766393) | Window Rattle 23 | ProSoundEffects | 11.605 | 6.500 to 9.500 |
| folk/breath | [9113585730](https://create.roblox.com/store/asset/9113585730) | Breath Exhale 11 | ProSoundEffects | 2.144 | 0.080 to 0.480 |
| folk/breath | [9113586280](https://create.roblox.com/store/asset/9113586280) | Breath Exhale 20 | ProSoundEffects | 2.229 | 0.020 to 0.340 |
| folk/breath | [9113586144](https://create.roblox.com/store/asset/9113586144) | Breath Exhale 17 | ProSoundEffects | 3.264 | 0.040 to 0.600 |
| folk/bulb | [9116266633](https://create.roblox.com/store/asset/9116266633) | Light Bulb Buzz 3 | ProSoundEffects | 3.083 | 0.200 to 2.400 |
| folk/cloth | [9113820125](https://create.roblox.com/store/asset/9113820125) | Cloth Flap 19 | ProSoundEffects | 0.646 | 0.030 to 0.210 |
| folk/cloth | [9125714280](https://create.roblox.com/store/asset/9125714280) | Ninja Robe Swish Cloth Flaps Various Version | ProSoundEffects | 1.493 | 0.100 to 0.460 |
| folk/cloth | [9119032988](https://create.roblox.com/store/asset/9119032988) | Shake Fabric 1 | ProSoundEffects | 3.573 | 0.640 to 1.220 |
| folk/cough | [9113948416](https://create.roblox.com/store/asset/9113948416) | Cough Dry 3 | ProSoundEffects | 1.109 | 0.130 to 0.590 |
| folk/cough | [9113948283](https://create.roblox.com/store/asset/9113948283) | Cough Dry 1 | ProSoundEffects | 1.952 | 0.110 to 0.510 |
| folk/cough | [9113948417](https://create.roblox.com/store/asset/9113948417) | Cough Human Male Reflex 1 | ProSoundEffects | 1.405 | 0.000 to 0.300 |
| folk/cough | [9116449574](https://create.roblox.com/store/asset/9116449574) | Male Coughing Light Intermittent 9 | ProSoundEffects | 0.943 | 0.000 to 0.300 |
| folk/floor | [9114493393](https://create.roblox.com/store/asset/9114493393) | Floor Creaks 2 | ProSoundEffects | 1.707 | 0.000 to 0.440 |
| folk/floor | [9114493571](https://create.roblox.com/store/asset/9114493571) | Floor Creaks 5 | ProSoundEffects | 3.189 | 1.180 to 1.480 |
| folk/glass | [9114596112](https://create.roblox.com/store/asset/9114596112) | Glass Clinks 11 | ProSoundEffects | 0.466 | 0.120 to 0.320 |
| folk/glass | [9119927635](https://create.roblox.com/store/asset/9119927635) | Tea Cup Impacts 2 | ProSoundEffects | 0.534 | 0.000 to 0.200 |
| folk/glass | [9114596533](https://create.roblox.com/store/asset/9114596533) | Glass Clinks 19 | ProSoundEffects | 1.456 | 0.940 to 1.140 |
| folk/joint | [9113930906](https://create.roblox.com/store/asset/9113930906) | Cordless Phone Pick Up Set Down On Wood 14 | ProSoundEffects | 1.002 | 0.420 to 0.760 |
| folk/joint | [9114810557](https://create.roblox.com/store/asset/9114810557) | Hobby Horse 1 | ProSoundEffects | 1.476 | 0.270 to 0.710 |
| folk/joint | [9117613062](https://create.roblox.com/store/asset/9117613062) | Plastic Ratchet Robot Arm Element 12 | ProSoundEffects | 1.429 | 0.230 to 0.630 |
| folk/mouse | [9117006438](https://create.roblox.com/store/asset/9117006438) | Mouse Vocal 3 | ProSoundEffects | 0.517 | 0.000 to 0.120 |
| folk/mouse | [9117012092](https://create.roblox.com/store/asset/9117012092) | Mouse Vocal 3 | ProSoundEffects | 0.675 | 0.030 to 0.310 |
| folk/mouse | [9117012092](https://create.roblox.com/store/asset/9117012092) | Mouse Vocal 3 | ProSoundEffects | 0.675 | 0.400 to 0.500 |
| folk/mouse | [9117009309](https://create.roblox.com/store/asset/9117009309) | Mouse Vocal 33 | ProSoundEffects | 0.559 | 0.000 to 0.100 |
| folk/mouse | [9117007098](https://create.roblox.com/store/asset/9117007098) | Mouse Vocal 9 | ProSoundEffects | 0.788 | 0.000 to 0.100 |
| folk/mouse | [9117008870](https://create.roblox.com/store/asset/9117008870) | Mouse Vocal 28 | ProSoundEffects | 1.248 | 0.000 to 0.460 |
| folk/paper | [9126143504](https://create.roblox.com/store/asset/9126143504) | Typing Paper Flutter Single Sheet Passing By | ProSoundEffects | 0.960 | 0.220 to 0.560 |
| folk/paper | [9126143514](https://create.roblox.com/store/asset/9126143514) | Typing Paper Flutter Single Sheet Passing By | ProSoundEffects | 1.344 | 0.520 to 0.700 |
| folk/paper | [9126143266](https://create.roblox.com/store/asset/9126143266) | Typing Paper Flutter Single Sheet Passing By | ProSoundEffects | 1.088 | 0.240 to 0.620 |
| folk/paper | [9120300243](https://create.roblox.com/store/asset/9120300243) | Typing Paper Flutter Short Fast Movements 2 | ProSoundEffects | 3.296 | 0.420 to 1.080 |
| folk/pig | [9114684818](https://create.roblox.com/store/asset/9114684818) | Guinea Pig 5 | ProSoundEffects | 2.976 | 0.360 to 0.780 |
| folk/pig | [9114684818](https://create.roblox.com/store/asset/9114684818) | Guinea Pig 5 | ProSoundEffects | 2.976 | 1.020 to 1.500 |
| folk/pig | [9114684783](https://create.roblox.com/store/asset/9114684783) | Guinea Pig 4 | ProSoundEffects | 3.349 | 0.160 to 0.700 |
| folk/pig | [9114684783](https://create.roblox.com/store/asset/9114684783) | Guinea Pig 4 | ProSoundEffects | 3.349 | 0.900 to 1.460 |
| folk/pig | [9114684783](https://create.roblox.com/store/asset/9114684783) | Guinea Pig 4 | ProSoundEffects | 3.349 | 2.580 to 2.940 |
| folk/rub | [9113824230](https://create.roblox.com/store/asset/9113824230) | Cloth Movement 24 | ProSoundEffects | 0.939 | 0.220 to 0.720 |
| folk/rub | [9119032988](https://create.roblox.com/store/asset/9119032988) | Shake Fabric 1 | ProSoundEffects | 3.573 | 0.640 to 1.220 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 0.760 to 0.920 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 1.200 to 1.360 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 2.180 to 2.420 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 3.740 to 4.000 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 4.360 to 4.520 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 4.760 to 4.940 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 5.440 to 5.700 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 6.360 to 6.660 |
| folk/say | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 20.181 | 6.880 to 7.020 |
| folk/sip | [9119956292](https://create.roblox.com/store/asset/9119956292) | Tea Sip 2 | ProSoundEffects | 1.446 | 0.100 to 0.900 |
| folk/sip | [9119956310](https://create.roblox.com/store/asset/9119956310) | Tea Sip 4 | ProSoundEffects | 1.502 | 0.280 to 0.940 |
| folk/sip | [9119956311](https://create.roblox.com/store/asset/9119956311) | Tea Sip 3 | ProSoundEffects | 2.400 | 0.800 to 1.700 |
| folk/snow | [9125965076](https://create.roblox.com/store/asset/9125965076) | Snow Impact Big Hits Semi- Deep Stomping Jum | ProSoundEffects | 1.172 | 0.500 to 0.680 |
| folk/snow | [9125965499](https://create.roblox.com/store/asset/9125965499) | Snow Impact Big Hits Semi- Deep Stomping Jum | ProSoundEffects | 1.476 | 0.880 to 1.260 |
| folk/snow | [9125965499](https://create.roblox.com/store/asset/9125965499) | Snow Impact Big Hits Semi- Deep Stomping Jum | ProSoundEffects | 1.476 | 0.160 to 0.460 |
| folk/squeak | [9116208296](https://create.roblox.com/store/asset/9116208296) | Lamp Squeak Metal Movement Constant 2 | ProSoundEffects | 5.731 | 0.320 to 0.520 |
| folk/squeak | [9116208296](https://create.roblox.com/store/asset/9116208296) | Lamp Squeak Metal Movement Constant 2 | ProSoundEffects | 5.731 | 5.080 to 5.280 |
| folk/squeak | [9116208296](https://create.roblox.com/store/asset/9116208296) | Lamp Squeak Metal Movement Constant 2 | ProSoundEffects | 5.731 | 1.020 to 1.420 |
| folk/stretch | [9125407239](https://create.roblox.com/store/asset/9125407239) | Bow Stretches Wood Creaking Ripping Tearing  | ProSoundEffects | 1.117 | 0.100 to 0.900 |
| folk/stretch | [9125407481](https://create.roblox.com/store/asset/9125407481) | Bow Stretches Wood Creaking Ripping Tearing  | ProSoundEffects | 1.142 | 0.080 to 0.980 |
| folk/stretch | [9125405163](https://create.roblox.com/store/asset/9125405163) | Bow Stretches Wood Creaking Ripping Tearing  | ProSoundEffects | 0.751 | 0.060 to 0.660 |
| folk/stretch | [9125406749](https://create.roblox.com/store/asset/9125406749) | Bow Stretches Wood Creaking Ripping Tearing  | ProSoundEffects | 0.793 | 0.080 to 0.580 |
| folk/switch | [9116214073](https://create.roblox.com/store/asset/9116214073) | Lamp Switch Luxo Lamp Twist Clicks 8 | ProSoundEffects | 1.214 | 0.240 to 0.360 |
| folk/switch | [9116214302](https://create.roblox.com/store/asset/9116214302) | Lamp Switch Luxo Lamp Twist Clicks 11 | ProSoundEffects | 0.733 | 0.180 to 0.320 |
| folk/ticks | [9113958302](https://create.roblox.com/store/asset/9113958302) | Crab Feet Comic 1 | ProSoundEffects | 1.456 | 0.100 to 0.550 |
| folk/ticks | [9113958302](https://create.roblox.com/store/asset/9113958302) | Crab Feet Comic 1 | ProSoundEffects | 1.456 | 0.600 to 1.100 |
| folk/wing | [9113979716](https://create.roblox.com/store/asset/9113979716) | Creature Mix Big Flying Insects 12 | ProSoundEffects | 0.870 | 0.020 to 0.580 |

| bus/alienbuzz | [9118199541](https://create.roblox.com/store/asset/9118199541) | Robot Cat Electronic Hissing Bursts 3 | ProSoundEffects | 2.784 | 0.450 to 1.100 |
| bus/alienbuzz | [9118199541](https://create.roblox.com/store/asset/9118199541) | Robot Cat Electronic Hissing Bursts 3 | ProSoundEffects | 2.784 | 1.530 to 2.130 |
| bus/alienbuzz | [9118199536](https://create.roblox.com/store/asset/9118199536) | Robot Cat Electronic Hissing Bursts 2 | ProSoundEffects | 2.517 | 0.950 to 1.430 |
| bus/alienbuzz | [9118199536](https://create.roblox.com/store/asset/9118199536) | Robot Cat Electronic Hissing Bursts 2 | ProSoundEffects | 2.517 | 1.790 to 2.240 |
| bus/bubbles | [9120348233](https://create.roblox.com/store/asset/9120348233) | Underwater Movement 1001 | ProSoundEffects | 4.384 | 0.690 to 0.920 |
| bus/bubbles | [9120348233](https://create.roblox.com/store/asset/9120348233) | Underwater Movement 1001 | ProSoundEffects | 4.384 | 1.010 to 1.280 |
| bus/static | [9118026602](https://create.roblox.com/store/asset/9118026602) | Radio Static 1 | ProSoundEffects | 2.688 | 0.050 to 0.470 |
| bus/static | [9118026930](https://create.roblox.com/store/asset/9118026930) | Radio Static 5 | ProSoundEffects | 1.362 | 0.110 to 0.530 |
| bus/growl | [9113972744](https://create.roblox.com/store/asset/9113972744) | Creature Growls Lion 20 | ProSoundEffects | 3.906 | 0.910 to 1.520 |
| bed/underwater | [9112889917](https://create.roblox.com/store/asset/9112889917) | Underwater Ambience 1 | ProSoundEffects | 59.445 | 5.000 to 27.000 |

## Proposed player settings patch

Outside sound ownership. Save the diff as player-settings.diff and run `git apply --unidiff-zero player-settings.diff` from the repository root to expose all groups on a second sheet. This patch has only been checked for applicability.

```diff
--- a/games/the-bus-game/src/shared/Words.luau
+++ b/games/the-bus-game/src/shared/Words.luau
@@ -193,0 +194,4 @@
+	set_engine = "Engine",
+	set_weather = "Weather",
+	set_hands = "Hands",
+	set_signs = "Signs",
--- a/games/the-bus-game/src/client/Ui/Board.luau
+++ b/games/the-bus-game/src/client/Ui/Board.luau
@@ -25,0 +26,3 @@
+for _, group in { "engine", "weather", "hands", "signs" } do
+	Board.values[group] = 1
+end
@@ -213,3 +216,3 @@
-	rail(b, 222, "sound", Words.get("set_sound"))
-	rail(b, 284, "music", Words.get("set_music"))
-	rail(b, 346, "voices", Words.get("set_voices"))
+	line(b, 266, Words.get("set_sound"), function()
+		Board.show("audio")
+	end)
@@ -219,0 +223,8 @@
+end
+function PAGE.audio(d, b)
+	for i, group in { "sound", "engine", "weather", "hands", "voices", "signs", "music" } do
+		rail(b, 214 + (i - 1) * 62, group, Words.get("set_" .. group))
+	end
+	Desk.first(Desk.plate(d.frame, Words.get("set_close"), 330, 712, 270, 88, function()
+		Board.show("settings")
+	end, "Q"))
@@ -262,0 +274 @@
+TITLE.audio = "set_sound"
```
