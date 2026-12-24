# The Bus Game audio

## Listening in Studio

Play the game, press F2 or tap T, then choose **Sound / Listen**. Pick a group and a cue to replay it, or use **Play group**. **Play all** runs a short preview of every name in under five minutes at normal frame rates. Use the name in gold to report a problem. A single selection gives the full short effect or up to 12 seconds of a bed. The desk solos the recording before room effects and distance. Stop, Close and F2 restore the game. The minus and plus buttons change the selected group's local volume. Press the percentage to reset it to full.

A person still needs to judge the weight of the engine, whether the tyre and roof feel like different surfaces, which voices get annoying, whether the thunder leaves room for Marge and whether seams or abrupt endings are audible. Compare a closed and open door, then step outside. Check built-in phone speakers as well as headphones.

## Mix and scope

Engine, Weather, Hands, Voices, Signs and Music have independent local gain attributes. Sound controls the master. Pause settings currently expose Sound, Music and Kid voices. See the proposed settings patch at the end for the four extra sliders. No music track ships. The singing action uses recorded, wordless crowd responses. The danger bed is weather and electrical hum. Homecoming is a short group exhale with the sound of a stamp.

Two microphones on a 1934 car provide the idle and rear exhaust. The gearbox, engine load, road speed, bends and bumps control the other layers. Camera position, open windows and the door control the cabin and outside filters. The storm draws up behind the bus before a wave. Radio calls and danger signals push the beds down. A limiter at -2 dB protects the output. At most 24 short voices play at once. Long beds crossfade between two players under equal-power curves. No generated tones, missing-asset clicks or fallback music.

## Checks

Run `bash scripts/demo.sh Sounds 360` in the game directory for the isolated AudioAnalyzer pass. Run `bash scripts/play.sh sound-trip 460 'first = true'` for the normal trip. The general lab counter reports only one recipe book. Use the separate `lab/sound_play.py` probe for the AudioPlayer mix, starts, active beds and frame cost. The coverage test reads the cue register below, actual recipes, kit and sign calls, contract Part B, the trouble list, water, state transitions, character variants and dialogue names.

### What the meters found

**Pending retest.** Studio rows below are from the last full pass, before the drip tail and jack pump trim changed. Both rows need fresh Studio readings.

The hidden Studio loaded all 276 distinct recordings. All 497 registered cues produced signal and spectrum. No sampled peak reached full scale. Highest isolated peak was -7.3 dBFS. The 26 loop tests each crossed a join and stayed above the silence threshold. These checks cannot rule out an audible click or judge the mix by ear.

- **Start time.** Median 16.8 ms, worst 35.1 ms. All first observations were within 50 ms. No retries were required. Heartbeat polling, the audio renderer, decoding, attack envelopes and frame stalls all contribute to the measured time.
- **Level.** I flagged solo RMS more than 15 dB above or below its group median, a screening tolerance chosen to distinguish quiet details from warnings. Group medians in dBFS were Beds -31.2, Engine -29.4, Weather -31.1, Hands -31.8, Voices -34.0, Signs -34.2. Check by ear for `tyre_pump`.
- **Source attack.** I measured 1,935 indexed versions. The latest attack was 50 ms at 5% of the strongest 2 ms RMS window. The count over 50 ms was 0. This relative measure can be long when a later layer is much louder than the first.

**Reading a row.** RMS and peak are the highest Studio readings in dBFS before distance, room, master and limiter. Start shows milliseconds from dispatch to peak above 0.0001, then one isolated retry for a miss. Spectrum shows the strongest observed bin (one-based) / bin count and linear magnitude. Attack is the slowest estimate among the indexed cut variants in the offline 24 kHz render, in ms. It is separate from the live measurement. A dash means the test does not apply.

For a loop the join column gives live crossfades, lowest observed live RMS in dBFS after 350 ms, largest 100 ms level change in dB across the offline join, and the sample jump ratio. The lab compares the largest sample jump near the join with the recording's 99.9th percentile and flags a ratio over 2, or a level outside the source range by more than 1.5 dB. For Studio I prepared the silent cursor 650 ms before the overlap, allowed 320 ms for decoding with volume and speed at zero, then timed dispatch. In normal play each idle loop keeps one player at rest on a random cut. Its second player prepares only in the 320 ms before the crossfade. Starting before assets load can still delay or drop sound. The offline check uses the full source cut. One live pass samples one variation per name, without attempting every random combination.

### Driving and listening checks

In a hidden Studio run on the build before the new repair contacts, trip two returned to the workshop after 376 seconds. It included the Hitchhiker, a wave and a covered bridge. The probe logged 1,515 short starts across 168 distinct names. It observed up to 17 active beds and 24 short players. No recording failed to load. No live loop stalled across four consecutive quarter-second samples. The highest sampled output peak was -3.8 dBFS with the limiter set to -2 dB. Sound.step took 0.307 ms on average and 4.160 ms at most across 300 frames. This measures Luau work, excluding the native mixer. The hidden renderer was slow and the run does not establish device performance.

That run flagged residual gains below 0.002 on 32 already stopped players. The kit now clears the outgoing gain at every join. The new repair contacts replace the periodic wrench effect with one wrench seating and individual jack, nut and hubcap contacts.

The standard first-trip command above exited 0. It returned to the workshop in 224 seconds with no script errors. Studio warned about movement before the character existed. The general probe flagged occlusion, framing, small or cut text, stalls and low frame rate. These results establish completion with sound enabled, not overall visual or performance quality.

**Tester.** The full list advanced through all 497 names in 272.8 seconds. It skipped no entries and returned the game feed to full level. The preview monitor saw 496 signals. It missed one brief `drip` while the live game also triggered a drop. This led to two changes. The desk now prevents muted events from competing for short players, and a soft splash follows the drop. The original `tyre_pump` was 15.7 dB below the group median. After a gain and filter adjustment, four probes in the running game measured -45.3 to -41.0 dBFS RMS, with first signal at 54.2 to 102.4 ms. These four observations missed 50 ms under load. The isolated analyzer pass and in-game timings measure different conditions.


## Cue register

One row per cue. Includes sign names and dispatch targets, dynamic item and dialogue names, automatic beds and passenger variants. The folk/ prefix distinguishes the separate passenger book. The 497 rows include 326 bus events, 38 UI aliases, 107 passenger variants and 26 continuous loops. Of the 471 short cues, 395 layer recordings and 76 use one cut. No cue is synthesized or left silent. Names may share a mix. Actor requests such as a scared hare resolve to a voice variation before playback. Future dangers outside the current trip rotation do not count as calls.

| Cue | Group | When | Intended feel | Recordings in order | State | RMS / peak | Start / retry ms | Spectrum | Attack ms | Join | Check |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `arrive_brake` | Engine | Final 2.2 seconds before a stop | slow deceleration | brakesqueak, bench, brakesqueak, windowshake | layered | -31.8 / -20.0 | 16.2 / - | 2/128 @ 0.015564 | 50 | - | pass |
| `arrive_silence` | Engine | First quiet second standing still | room for the door to open | relay, relay | layered | -42.9 / -25.0 | 16.3 / - | 2/128 @ 0.000884 | 20 | - | pass |
| `body_creak` | Engine | Bus leans into a turn | timber under torsion | creak, bench | layered | -36.1 / -21.9 | 15.6 / - | 1/128 @ 0.007118 | 10 | - | pass |
| `break_boil` | Engine | Ride / break boil | steam escapes through a valve | steam, ratchet | layered | -33.4 / -22.3 | 27.3 / - | 5/128 @ 0.012786 | 18 | - | pass |
| `break_door` | Engine | Ride / break door | a sticking hinge | doorclunk, chain, creak | layered | -26.4 / -15.2 | 16.1 / - | 3/128 @ 0.030736 | 32 | - | pass |
| `break_lamps` | Engine | Ride / break lamps | a failing circuit | crackwood, cups, breaker | layered | -28.7 / -12.4 | 17.1 / - | 15/128 @ 0.007375 | 24 | - | pass |
| `break_tyre` | Engine | Ride / break tyre | one side drops | tyredrop, pressure, thud, windowshake | layered | -26.0 / -12.2 | 16.9 / - | 4/128 @ 0.075453 | 20 | - | pass |
| `bump` | Engine | Ride / bump | mass and inertia | thud, windowshake, bench, cups | layered | -26.1 / -11.4 | 16.8 / - | 1/128 @ 0.048939 | 4 | - | pass |
| `bus_dip` | Engine | Springs compress | mass and inertia | spring, bench, windowshake | layered | -27.7 / -20.5 | 17.9 / - | 1/128 @ 0.071840 | 16 | - | pass |
| `bus_door_open` | Engine | Ride / bus door open | air pressure releasing | doorclunk, doorair, doorclunk | layered | -27.9 / -16.8 | 16.7 / - | 8/128 @ 0.012982 | 26 | - | pass |
| `bus_door_shut` | Engine | Ride / bus door shut | a seal closing around the seats | doorhiss, doorslam | layered | -29.6 / -19.9 | 34.2 / - | 2/128 @ 0.013591 | 26 | - | pass |
| `bus_down` | Engine | Bus lands | mass and inertia | windowboom, bench, cups, airbrake | layered | -22.5 / -9.6 | 33.0 / - | 1/128 @ 0.106112 | 2 | - | pass |
| `bus_horn` | Engine | Driver sounds the horn | recognisable from the yard | horn, oldhorn, windowshake | layered | -29.1 / -19.6 | 15.8 / - | 1/128 @ 0.047095 | 12 | - | pass |
| `cobbles` | Engine | Hill road under the back axle | roughness through the floor | cobbles | loop | -34.2 / -24.6 | 34.0 / - | 2/128 @ 0.018571 | - | 1 / -40.8 / 3.7 / 0.4 | pass |
| `diesel` | Engine | Pulling under load or accelerating | strain below the bonnet | diesel | loop | -34.3 / -27.2 | 34.0 / - | 1/128 @ 0.026876 | - | 1 / -47.4 / 3.7 / 0.3 | pass |
| `engine_cough` | Engine | Cold start in the workshop | a reluctant start | cough, catch | layered | -25.3 / -16.7 | 33.2 / - | 2/128 @ 0.051688 | 8 | - | pass |
| `engine_off` | Engine | Driver leaves the parked bus | a last shudder | cough, keys | layered | -28.9 / -19.2 | 31.6 / - | 1/128 @ 0.059344 | 12 | - | pass |
| `engine_rev` | Engine | Lever moves into drive | mass and inertia | lever, airbrake | layered | -33.9 / -26.5 | 21.4 / - | 10/128 @ 0.010374 | 0 | - | pass |
| `engine_start` | Engine | Starter turns over | a heavy flywheel catching | turnkey, ignition, catch | layered | -29.0 / -15.7 | 15.9 / - | 8/128 @ 0.012608 | 46 | - | pass |
| `exhaust` | Engine | At the tailpipe while running | a soft uneven pulse at the rear | exhaust | loop | -24.9 / -18.7 | 34.0 / - | 1/128 @ 0.093406 | - | 1 / -38.1 / 4.3 / 0.6 | pass |
| `gear` | Engine | Gearbox shifts up | clutch release on a shift | gearshift, lever | layered | -34.1 / -22.1 | 28.8 / - | 3/128 @ 0.016715 | 10 | - | pass |
| `hiss` | Engine | Bus comes to rest | the bus settling | airbrake, bench | layered | -34.2 / -17.9 | 16.9 / - | 6/128 @ 0.011060 | 22 | - | pass |
| `kettle_off` | Engine | Ride / kettle off | mass and inertia | airbrake | single | -38.3 / -30.2 | 16.3 / - | 6/128 @ 0.004794 | 16 | - | pass |
| `kettle_on` | Engine | Ride / kettle on | mass and inertia | relay, steam | layered | -42.2 / -21.6 | 17.1 / - | 1/128 @ 0.004233 | 34 | - | pass |
| `kettle_ready` | Engine | Ride / kettle ready | steam announcing cocoa | steam | single | -37.0 / -27.0 | 32.5 / - | 8/128 @ 0.011242 | 38 | - | pass |
| `lever_ready` | Engine | Ride / lever ready | resistance under the paw | deskbell, deskbell | layered | -36.3 / -23.7 | 27.0 / - | 98/128 @ 0.011298 | 8 | - | pass |
| `motor` | Engine | Under the bonnet while running | steady idle under load | motor | loop | -37.0 / -25.9 | 34.0 / - | 1/128 @ 0.016037 | - | 1 / -42.6 / 2.7 / 0.5 | pass |
| `rattle` | Engine | Cabin over bumps and bends | a worn chassis | rattle | loop | -31.8 / -22.2 | 34.0 / - | 1/128 @ 0.033797 | - | 1 / -54.9 / 6.3 / 0.1 | pass |
| `suspension` | Engine | After a strong shake or bend | springs settling | tyredrop, spring, windowshake | layered | -33.6 / -24.2 | 16.0 / - | 1/128 @ 0.025765 | 16 | - | pass |
| `to_boat` | Engine | Moments / to boat | mass and inertia | lever, splashbig, rubber, airbrake, rubber, ratchet, rubber, pop, steam, chorus | layered | -22.9 / -13.5 | 16.1 / - | 4/128 @ 0.025682 | 4 | - | pass |
| `to_wheels` | Engine | Moments / to wheels | mass and inertia | lever, airbrake, rubber, ratchet, splashbig, thud, bench | layered | -24.7 / -12.5 | 16.2 / - | 1/128 @ 0.076062 | 4 | - | pass |
| `wheels` | Engine | Road speed with the wheels down | speed without a whine | wheels | loop | -26.5 / -16.8 | 15.9 / - | 1/128 @ 0.075304 | - | 1 / -33.4 / 1.9 / 0.5 | pass |
| `windows` | Engine | Loose glass at speed and in storms | glass held loosely | windows | loop | -31.7 / -22.1 | 15.9 / - | 2/128 @ 0.018157 | - | 1 / -62.8 / 25.4 / 0.1 | pass |
| `bridge_in` | Weather | Entering cover | instant shelter | whoosh, windowboom, drip, drip | layered | -26.3 / -18.1 | 16.9 / - | 1/128 @ 0.068540 | 12 | - | pass |
| `burner` | Weather | Fire aboard the bus | close, urgent crackles | burner | loop | -31.2 / -11.1 | 16.0 / - | 1/128 @ 0.017925 | - | 1 / -52.4 / 8.4 / 0.1 | pass |
| `crickets` | Weather | Evening on the hills | still evening | crickets | loop | -46.2 / -34.6 | 16.0 / - | 15/128 @ 0.004616 | - | 1 / -55.3 / 1.8 / 0.8 | pass |
| `doves` | Weather | Drawing up at Lantern House | a quiet welcome | doves | loop | -28.8 / -19.0 | 16.0 / - | 12/128 @ 0.031520 | - | 1 / -54.5 / 4.5 / 0.2 | pass |
| `drip` | Weather | A drop hits the floor in the hall or under cover | distance and shelter | drip, spatter | layered | -34.1 / -28.4 | 16.4 / - | 6/128 @ 0.022649 | 12 | - | pass |
| `fields` | Weather | Quiet open country | leaves in a light breeze | fields | loop | -28.4 / -12.1 | 16.1 / - | 2/128 @ 0.016075 | - | 1 / -47.0 / 2.4 / 0.1 | pass |
| `fire` | Weather | Workshop stove as Lou waves | a warm stove | fire | loop | -33.9 / -10.3 | 16.1 / - | 1/128 @ 0.012899 | - | 1 / -54.5 / 7.5 / 0.1 | pass |
| `gusts` | Weather | Wind along the road | air over the roof | gusts | loop | -26.1 / -15.4 | 16.2 / - | 2/128 @ 0.049794 | - | 1 / -43.1 / 5.7 / 0.5 | pass |
| `hall` | Weather | In the workshop or under cover | air in a tall room | hall | loop | -25.9 / -19.0 | 16.2 / - | 1/128 @ 0.083752 | - | 1 / -41.0 / 5.0 / 0.6 | pass |
| `hall_bang` | Weather | Drive / hall bang | distance and shelter | shutter, bang | layered | -32.6 / -25.0 | 15.9 / - | 2/128 @ 0.023999 | 10 | - | pass |
| `howl` | Weather | Storm closing on the roof | wind forcing its way in | howl | loop | -25.4 / -17.8 | 16.2 / - | 1/128 @ 0.089287 | - | 1 / -45.4 / 6.6 / 0.9 | pass |
| `hull` | Weather | Water against the floating bus | water against pontoons | hull | loop | -22.3 / -20.4 | 16.9 / - | 1/128 @ 0.080412 | - | 1 / -50.7 / 4.0 / 0.4 | pass |
| `low_arch` | Weather | Road / low arch | passing in the mist | spring, bench, windowshake | layered | -32.9 / -20.0 | 31.8 / - | 2/128 @ 0.011897 | 16 | - | pass |
| `low_curtain` | Weather | Road / low curtain | passing in the mist | rings, cloth | layered | -31.5 / -16.9 | 33.4 / - | 2/128 @ 0.023052 | 2 | - | pass |
| `low_drip` | Weather | Water in the mist | small movement in the mist | drip, spatter | layered | -36.6 / -28.5 | 16.0 / - | 6/128 @ 0.014661 | 12 | - | pass |
| `low_hat` | Weather | Road / low hat | passing in the mist | hat, pop, giggle | layered | -30.6 / -20.4 | 16.2 / - | 1/128 @ 0.019749 | 4 | - | pass |
| `low_lamp` | Weather | Road / low lamp | passing in the mist | screw, relay, cup | layered | -30.1 / -15.2 | 16.8 / - | 9/128 @ 0.008512 | 24 | - | pass |
| `low_phone` | Weather | Road / low phone | passing in the mist | telephone, telephone | layered | -42.9 / -31.6 | 33.2 / - | 4/128 @ 0.006096 | 8 | - | pass |
| `low_pickup` | Weather | Road / low pickup | passing in the mist | clack, static | layered | -34.3 / -21.0 | 16.8 / - | 12/128 @ 0.015533 | 8 | - | pass |
| `low_swing` | Weather | Road / low swing | passing in the mist | swing | single | -39.9 / -26.5 | 16.8 / - | 12/128 @ 0.007608 | 2 | - | pass |
| `neon` | Weather | Petrol pump during a fuel stop | a lonely lit pump | neon | loop | -36.7 / -27.0 | 33.2 / - | 3/128 @ 0.015803 | - | 1 / -40.9 / 0.6 / 0.5 | pass |
| `rainground` | Weather | Rain outside the door | exposed to open rain | rainground | loop | -24.7 / -7.3 | 33.2 / - | 1/128 @ 0.028677 | - | 1 / -36.7 / 4.2 / 0.5 | pass |
| `rainroof` | Weather | Rain heard in the cabin | safe under timber | rainroof | loop | -29.8 / -14.5 | 33.3 / - | 3/128 @ 0.027254 | - | 1 / -55.9 / 17.1 / 0.2 | pass |
| `river` | Weather | Near water on the route | a broad current | river | loop | -31.2 / -19.8 | 33.3 / - | 3/128 @ 0.021189 | - | 1 / -38.7 / 3.2 / 0.6 | pass |
| `siren` | Weather | Moments / siren | warning from far away | warning, siren | layered | -37.5 / -28.2 | 16.3 / - | 4/128 @ 0.009157 | 2 | - | pass |
| `storm` | Weather | Low lead or wave ahead | something gaining from behind | storm | loop | -27.9 / -18.3 | 16.7 / - | 1/128 @ 0.053088 | - | 1 / -50.0 / 9.9 / 0.0 | pass |
| `storm_bridge` | Weather | Reaching the covered bridge | a receding echo | creak, drip | layered | -33.0 / -21.2 | 33.3 / - | 2/128 @ 0.019005 | 46 | - | pass |
| `storm_carry` | Weather | Moments / storm carry | wind lifting the whole bus | whoosh, giggle | layered | -27.6 / -26.7 | 16.9 / - | 1/128 @ 0.059593 | 16 | - | pass |
| `storm_caught_kid` | Weather | Storm / storm caught kid | alarm at the window | cloth, splash, gasp | layered | -27.4 / -16.3 | 15.5 / - | 1/128 @ 0.043902 | 12 | - | pass |
| `storm_closes` | Weather | Storm / storm closes | pressure from all sides | boom, windowshake | layered | -21.1 / -15.0 | 16.8 / - | 1/128 @ 0.170931 | 2 | - | pass |
| `storm_drip` | Weather | Water falling from the bridge | space beneath a tall roof | spatter, drip | layered | -37.5 / -24.2 | 14.1 / - | 15/128 @ 0.006922 | 18 | - | pass |
| `storm_flash` | Weather | When lightning flashes | a split in the sky | crackwood | single | -32.1 / -23.4 | 33.9 / - | 7/128 @ 0.004411 | 38 | - | pass |
| `storm_free` | Weather | Breaking free of the storm | a breath of relief | whoosh, airbrake, chorus | layered | -24.0 / -16.3 | 27.0 / - | 2/128 @ 0.071783 | 10 | - | pass |
| `storm_hand` | Weather | Hand presses against a window | sticky glass | pane, squish | layered | -25.9 / -19.2 | 34.0 / - | 1/128 @ 0.063877 | 30 | - | pass |
| `storm_hit` | Weather | Storm strikes the bodywork | weight against the windows | thunder, windowboom, windowshake, gasp | layered | -21.8 / -11.2 | 15.7 / - | 1/128 @ 0.080205 | 16 | - | pass |
| `storm_letgo` | Weather | Hand releases the glass | rubber losing suction | pane, rubber, pop | layered | -29.2 / -20.3 | 16.1 / - | 3/128 @ 0.018437 | 14 | - | pass |
| `storm_tears` | Weather | Storm / storm tears | a sudden loss of grip | sheetwind, tear | layered | -28.9 / -20.5 | 32.5 / - | 1/128 @ 0.024370 | 0 | - | pass |
| `storm_thunder` | Weather | After the flash, at its position | pressure building | thunder | single | -25.3 / -16.1 | 33.4 / - | 1/128 @ 0.059972 | 0 | - | pass |
| `thunder_far` | Weather | Storm still behind the bus | mass behind the bus | boom | single | -22.7 / -16.4 | 16.3 / - | 2/128 @ 0.051550 | 0 | - | pass |
| `thunder_near` | Weather | Weather over 70 percent | a broad crack overhead | thunder | single | -24.0 / -16.6 | 32.2 / - | 1/128 @ 0.079793 | 0 | - | pass |
| `timber` | Weather | Rain striking wood above | dry shelter above the seats | timber | loop | -35.3 / -23.4 | 16.7 / - | 1/128 @ 0.014693 | - | 1 / -41.2 / 5.5 / 0.8 | pass |
| `transformer` | Weather | Hitchhiker at the radio | interference near the radio | transformer | loop | -27.9 / -19.4 | 16.7 / - | 1/128 @ 0.056506 | - | 1 / -35.7 / 1.4 / 1.0 | pass |
| `water_float` | Weather | Water / water float | weight leaving the wheels | slosh, rubber, pop | layered | -32.9 / -21.3 | 31.7 / - | 2/128 @ 0.040735 | 20 | - | pass |
| `water_ford` | Weather | Water / water ford | tyres pushing through spray | splashbig, splashbig | layered | -22.7 / -9.0 | 33.1 / - | 17/128 @ 0.014605 | 48 | - | pass |
| `water_lap` | Weather | Water / water lap | small waves beside the bus | slosh | single | -35.6 / -22.7 | 16.2 / - | 4/128 @ 0.017711 | 38 | - | pass |
| `water_puddle` | Weather | Water / water puddle | a short splash | splashbig, puddle | layered | -32.3 / -16.8 | 17.1 / - | 2/128 @ 0.003086 | 2 | - | pass |
| `wind` | Weather | Moving through open country | air through a crack | wind | loop | -36.4 / -29.6 | 16.7 / - | 3/128 @ 0.013164 | - | 1 / -55.2 / 7.3 / 0.1 | pass |
| `blanket_off` | Hands | Ride / blanket off | weight in the paws | blanket, slosh | layered | -33.0 / -25.9 | 33.3 / - | 2/128 @ 0.017880 | 18 | - | pass |
| `boil_done` | Hands | The engine cools down | a final breath of pressure | slosh, pressure, dribble | layered | -33.1 / -22.1 | 34.2 / - | 4/128 @ 0.017886 | 38 | - | pass |
| `boil_hiss` | Hands | Steam escapes the radiator | air and droplets under pressure | pressure, spatter | layered | -42.3 / -31.9 | 32.4 / - | 9/128 @ 0.005810 | 4 | - | pass |
| `boil_open` | Hands | Radiator hatch swings open | the seal breaks | hasp, hinge, pressure | layered | -36.1 / -24.9 | 32.1 / - | 2/128 @ 0.016965 | 24 | - | pass |
| `boil_pump` | Hands | Water pump changes direction | the plunger bites and water moves | lever, slosh, spring | layered | -34.4 / -23.6 | 17.0 / - | 5/128 @ 0.017864 | 2 | - | pass |
| `boil_ring` | Hands | Last puff from the whistle | a small airy release | pop, steam | layered | -35.9 / -25.2 | 33.2 / - | 3/128 @ 0.008050 | 32 | - | pass |
| `boil_shut` | Hands | Radiator hatch closes | a latch against steel | doorclunk, hasp | layered | -33.3 / -22.4 | 16.4 / - | 4/128 @ 0.011426 | 34 | - | pass |
| `clink` | Hands | Moments / clink | weight in the paws | cups, cup | layered | -33.0 / -16.8 | 15.6 / - | 35/128 @ 0.007777 | 14 | - | pass |
| `coffee` | Hands | Moments / coffee | weight in the paws | clack, pour, cup, spoon | layered | -29.5 / -12.9 | 17.0 / - | 9/128 @ 0.030119 | 12 | - | pass |
| `curl` | Hands | Ride / curl | weight in the paws | zip, fall, blanket | layered | -26.6 / -18.0 | 16.0 / - | 2/128 @ 0.017190 | 4 | - | pass |
| `curtain` | Hands | Ride / curtain | weight in the paws | rings, cloth | layered | -31.5 / -16.9 | 17.5 / - | 1/128 @ 0.029077 | 2 | - | pass |
| `danger_fire` | Hands | Ride / danger fire | early warning | match, ticks | layered | -32.4 / -16.0 | 16.3 / - | 10/128 @ 0.012866 | 20 | - | pass |
| `danger_fire_breath` | Hands | Dangers / danger fire breath | early warning | whoosh, crackwood | layered | -35.9 / -29.0 | 31.8 / - | 2/128 @ 0.011482 | 10 | - | pass |
| `danger_fire_foam` | Hands | Dangers / danger fire foam | a sudden blanket of foam | foam, pressure | layered | -32.6 / -21.8 | 17.0 / - | 15/128 @ 0.010045 | 12 | - | pass |
| `danger_fire_hiss` | Hands | Dangers / danger fire hiss | escaping pressure | pressure, relay | layered | -31.8 / -18.0 | 33.1 / - | 22/128 @ 0.010542 | 18 | - | pass |
| `danger_fire_mug` | Hands | Mug disappears in a puff of steam | warmth against enamel | cup, pressure, spatter | layered | -34.4 / -22.3 | 15.0 / - | 34/128 @ 0.016541 | 24 | - | pass |
| `danger_fire_on` | Hands | Dangers / danger fire on | early warning | match, ticks | layered | -30.9 / -16.4 | 16.7 / - | 9/128 @ 0.022675 | 20 | - | pass |
| `danger_fire_pop` | Hands | Dangers / danger fire pop | early warning | crackwood | single | -38.3 / -31.2 | 16.5 / - | 1/128 @ 0.008676 | 18 | - | pass |
| `danger_friend` | Hands | Ride / danger friend | early warning | breath, coo | layered | -36.6 / -26.1 | 16.8 / - | 5/128 @ 0.009995 | 18 | - | pass |
| `danger_hitch_again` | Hands | Dangers / danger hitch again | early warning | static, growl, static | layered | -33.7 / -24.4 | 17.0 / - | 3/128 @ 0.017503 | 0 | - | pass |
| `danger_hitch_cocoa` | Hands | Hitchhiker accepts cocoa | a sip and an exhale | cup, sip, sigh | layered | -35.5 / -21.3 | 17.9 / - | 29/128 @ 0.010856 | 28 | - | pass |
| `danger_hitch_friend` | Hands | The hitchhiker leaves as a friend | a distant relieved answer | breathy, purr | layered | -31.9 / -24.1 | 16.8 / - | 2/128 @ 0.029743 | 2 | - | pass |
| `danger_hitch_hum` | Hands | Interference from the hitchhiker | uncertain radio reception | static, growl, static | layered | -34.0 / -23.9 | 15.6 / - | 2/128 @ 0.023449 | 0 | - | pass |
| `danger_hitch_roof` | Hands | Dangers / danger hitch roof | early warning | windowboom, windowshake, foot | layered | -25.2 / -14.4 | 31.5 / - | 1/128 @ 0.105686 | 2 | - | pass |
| `danger_hitch_seen` | Hands | Dangers / danger hitch seen | early warning | sheetwind, deskbell | layered | -29.5 / -24.5 | 15.8 / - | 2/128 @ 0.035832 | 0 | - | pass |
| `danger_hitch_step` | Hands | Dangers / danger hitch step | a foot directly overhead | puddle, giant | layered | -26.8 / -15.4 | 32.9 / - | 1/128 @ 0.024810 | 2 | - | pass |
| `danger_hitchhiker` | Hands | Ride / danger hitchhiker | early warning | sheetwind, deskbell | layered | -29.5 / -24.5 | 32.3 / - | 2/128 @ 0.035832 | 0 | - | pass |
| `danger_kind` | Hands | Ride / danger kind | early warning | purr, coo | layered | -36.2 / -24.2 | 32.6 / - | 9/128 @ 0.008787 | 8 | - | pass |
| `danger_knock` | Hands | Finger meets the glass | a finger outside the window | glasstap, knock, pane | layered | -25.6 / -18.8 | 16.8 / - | 2/128 @ 0.070345 | 34 | - | pass |
| `danger_marshmallow` | Hands | Dangers / danger marshmallow | early warning | pop, squish | layered | -30.4 / -25.3 | 16.3 / - | 2/128 @ 0.004751 | 24 | - | pass |
| `danger_right` | Hands | Ride / danger right | early warning | sigh | single | -34.2 / -24.0 | 15.6 / - | 1/128 @ 0.029848 | 0 | - | pass |
| `danger_tapper` | Hands | Ride / danger tapper | early warning | glasstap, glasstap, glasstap | layered | -23.6 / -16.8 | 16.1 / - | 2/128 @ 0.048991 | 32 | - | pass |
| `danger_tapper_in` | Hands | Dangers / danger tapper in | a visitor too close | pane, whoosh, gasp | layered | -23.5 / -15.3 | 14.7 / - | 1/128 @ 0.012540 | 22 | - | pass |
| `danger_tapper_oh` | Hands | Dangers / danger tapper oh | early warning | breath, coo, cloth | layered | -28.7 / -18.5 | 16.7 / - | 1/128 @ 0.043552 | 18 | - | pass |
| `danger_tapper_sneeze` | Hands | Dangers / danger tapper sneeze | early warning | sneeze, sniff | layered | -38.5 / -30.9 | 16.7 / - | 4/128 @ 0.008082 | 10 | - | pass |
| `danger_tapper_song` | Hands | The warm Tapper touches glass | one gentle knuckle tap | glasstap, knock | layered | -34.3 / -28.2 | 16.9 / - | 2/128 @ 0.012721 | 36 | - | pass |
| `danger_tapper_warm` | Hands | The Tapper wraps up | cloth around a small creature | blanket, purr | layered | -33.3 / -28.5 | 16.7 / - | 1/128 @ 0.011585 | 22 | - | pass |
| `danger_wrong` | Hands | Ride / danger wrong | early warning | windowboom, gasp, cups | layered | -23.9 / -15.1 | 16.3 / - | 1/128 @ 0.061744 | 2 | - | pass |
| `door_creak` | Hands | A schoolbag strains in the door | leather pulling at a seam | leather, creak | layered | -33.8 / -22.9 | 16.7 / - | 1/128 @ 0.037090 | 0 | - | pass |
| `door_land` | Hands | Schoolbag hits the floor | a heavy bag with loose buckles | thud, leather, keys | layered | -31.2 / -25.9 | 32.5 / - | 1/128 @ 0.033576 | 4 | - | pass |
| `door_pop` | Hands | The jam releases | sudden loss of resistance | pop, rubber, doorhiss | layered | -32.4 / -23.6 | 31.8 / - | 3/128 @ 0.035817 | 18 | - | pass |
| `door_squeak` | Hands | A swimming ring compresses | rubber stretching under pressure | bench, rubber | layered | -35.1 / -20.6 | 32.6 / - | 2/128 @ 0.018009 | 8 | - | pass |
| `door_swish` | Hands | The freed door swings | air and sliding metal | doorhiss, doorair | layered | -39.7 / -30.1 | 32.2 / - | 10/128 @ 0.007605 | 26 | - | pass |
| `gate_knock` | Hands | Ride / gate knock | weight in the paws | knock | single | -22.4 / -16.7 | 33.9 / - | 1/128 @ 0.104585 | 42 | - | pass |
| `getup` | Hands | Ride / getup | weight in the paws | zip, sigh | layered | -33.3 / -22.8 | 16.9 / - | 1/128 @ 0.013039 | 0 | - | pass |
| `knock` | Hands | Ride / knock | weight in the paws | knock | single | -22.8 / -14.8 | 16.0 / - | 4/128 @ 0.026296 | 32 | - | pass |
| `lamp_on` | Hands | Ride / lamp on | the latch closing | screw, relay, cup | layered | -30.8 / -15.4 | 32.3 / - | 11/128 @ 0.006248 | 24 | - | pass |
| `lamp_out` | Hands | Ride / lamp out | a failing light | breaker, cup | layered | -27.7 / -13.6 | 17.0 / - | 1/128 @ 0.029633 | 10 | - | pass |
| `lamps_back` | Hands | Trouble / lamps back | weight in the paws | screw, relay, cup | layered | -30.2 / -13.1 | 16.1 / - | 2/128 @ 0.007265 | 24 | - | pass |
| `lamps_branch` | Hands | A branch comes free of the lamp | a dry snap followed by leaves | crackwood, leaves | layered | -35.4 / -28.2 | 16.1 / - | 7/128 @ 0.004156 | 24 | - | pass |
| `lamps_done` | Hands | Both lamps light steadily | the switch holds | breaker, zap, pane | layered | -34.1 / -20.3 | 16.3 / - | 1/128 @ 0.009080 | 10 | - | pass |
| `lamps_fail` | Hands | Trouble / lamps fail | weight in the paws | breaker, relay | layered | -30.2 / -14.4 | 14.0 / - | 2/128 @ 0.055770 | 10 | - | pass |
| `lamps_flicker` | Hands | Replacement bulb flickers | brief electrical contact | relay, zap, relay | layered | -36.8 / -18.7 | 16.3 / - | 1/128 @ 0.013345 | 30 | - | pass |
| `lamps_kite` | Hands | Kite comes free of the lamp | thin paper taking wind | paper, sheetwind | layered | -36.3 / -18.3 | 34.5 / - | 2/128 @ 0.011981 | 14 | - | pass |
| `lamps_new` | Hands | Fresh bulb lifts from the crate | fragile glass beside wood | glasstap, paper, pane | layered | -34.9 / -24.7 | 17.0 / - | 1/128 @ 0.015024 | 24 | - | pass |
| `lamps_open` | Hands | Lamp housing opens | the metal keeper lifts | hasp, hinge | layered | -38.0 / -26.8 | 16.9 / - | 6/128 @ 0.005941 | 18 | - | pass |
| `lamps_out` | Hands | Old bulb twists out | glass brushing the socket | screw, glasstap | layered | -35.5 / -19.4 | 16.3 / - | 2/128 @ 0.007677 | 2 | - | pass |
| `lamps_shut` | Hands | Lamp housing snaps shut | two small catches | clack, hasp | layered | -29.8 / -16.3 | 32.6 / - | 3/128 @ 0.013031 | 10 | - | pass |
| `lou_in` | Hands | Moments / lou in | weight in the paws | airbrake, bench | layered | -29.2 / -16.6 | 16.8 / - | 2/128 @ 0.023034 | 26 | - | pass |
| `mess_clean` | Hands | Last stroke removes a spill | weight in the paws | mop, slosh | layered | -32.0 / -20.9 | 34.7 / - | 9/128 @ 0.008627 | 10 | - | pass |
| `mess_spill` | Hands | New spill on the floor | weight in the paws | splash, cup | layered | -28.9 / -13.3 | 32.3 / - | 1/128 @ 0.030887 | 2 | - | pass |
| `mischief_bags` | Hands | Ride / mischief bags | a small giveaway | leather, whoosh, leather | layered | -29.9 / -20.2 | 16.7 / - | 2/128 @ 0.011544 | 0 | - | pass |
| `mischief_fight` | Hands | Ride / mischief fight | a small giveaway | pat, coo, pat, coo | layered | -26.6 / -20.0 | 16.3 / - | 2/128 @ 0.038774 | 36 | - | pass |
| `mischief_honk` | Hands | Ride / mischief honk | a small giveaway | horn, horn | layered | -33.1 / -27.4 | 16.7 / - | 11/128 @ 0.014884 | 4 | - | pass |
| `mischief_spill` | Hands | Ride / mischief spill | a small giveaway | cups, splash | layered | -28.5 / -13.0 | 31.1 / - | 5/128 @ 0.012053 | 14 | - | pass |
| `mischief_window` | Hands | Ride / mischief window | a small giveaway | windowboom | single | -22.7 / -14.4 | 33.4 / - | 1/128 @ 0.155692 | 2 | - | pass |
| `mug_fill` | Hands | Cocoa starts filling a mug | liquid against enamel | clack, pour | layered | -28.5 / -14.6 | 17.1 / - | 2/128 @ 0.031177 | 12 | - | pass |
| `mug_full` | Hands | Mug reaches capacity | a short clink at the rim | spoon, cup | layered | -35.8 / -22.5 | 16.8 / - | 14/128 @ 0.012291 | 20 | - | pass |
| `no` | Hands | Ride / no | weight in the paws | cloth, enamel | layered | -31.3 / -21.0 | 16.7 / - | 1/128 @ 0.032823 | 16 | - | pass |
| `nozzle_in` | Hands | Ride / nozzle in | weight in the paws | nozzle, slosh | layered | -27.1 / -18.7 | 17.1 / - | 3/128 @ 0.054186 | 26 | - | pass |
| `nozzle_out` | Hands | Ride / nozzle out | weight in the paws | nozzle | single | -26.3 / -17.0 | 17.5 / - | 5/128 @ 0.011515 | 20 | - | pass |
| `places_bolt` | Hands | Places / places bolt | life beyond the bus | ratchet | single | -32.1 / -16.8 | 10.7 / - | 69/128 @ 0.008927 | 8 | - | pass |
| `places_chalk` | Hands | Places / places chalk | life beyond the bus | crayon | single | -31.5 / -19.1 | 15.9 / - | 14/128 @ 0.011290 | 8 | - | pass |
| `places_cord` | Hands | Places / places cord | life beyond the bus | pullchain | single | -30.3 / -20.0 | 17.1 / - | 9/128 @ 0.010455 | 24 | - | pass |
| `places_crane_off` | Hands | Places / places crane off | life beyond the bus | ratchet, thud | layered | -34.3 / -20.2 | 15.9 / - | 2/128 @ 0.019763 | 14 | - | pass |
| `places_crane_on` | Hands | Places / places crane on | life beyond the bus | relay, ratchet | layered | -31.7 / -15.5 | 31.1 / - | 20/128 @ 0.011714 | 34 | - | pass |
| `places_door_open` | Hands | Places / places door open | life beyond the bus | clack, creak | layered | -28.8 / -15.0 | 17.2 / - | 3/128 @ 0.014665 | 12 | - | pass |
| `places_door_shut` | Hands | Places / places door shut | life beyond the bus | creak, thud | layered | -26.2 / -18.6 | 16.2 / - | 2/128 @ 0.056203 | 34 | - | pass |
| `places_gate_open` | Hands | Places / places gate open | life beyond the bus | chain, bough, halldoor, bang | layered | -24.5 / -14.3 | 15.7 / - | 2/128 @ 0.075727 | 44 | - | pass |
| `places_gate_shut` | Hands | Places / places gate shut | life beyond the bus | bough, bang | layered | -21.5 / -13.9 | 17.0 / - | 1/128 @ 0.105323 | 12 | - | pass |
| `places_glass_tap` | Hands | Places / places glass tap | life beyond the bus | glasstap, glasstap, glasstap | layered | -25.2 / -16.3 | 32.4 / - | 3/128 @ 0.016340 | 32 | - | pass |
| `places_hatch_chain` | Hands | Places / places hatch chain | life beyond the bus | chain, chain, ratchet | layered | -32.4 / -22.9 | 16.4 / - | 51/128 @ 0.016513 | 20 | - | pass |
| `places_hatch_thud` | Hands | Places / places hatch thud | life beyond the bus | bang, thud | layered | -21.8 / -14.6 | 33.1 / - | 2/128 @ 0.098472 | 6 | - | pass |
| `places_huh` | Hands | Places / places huh | life beyond the bus | breathy, coo | layered | -35.5 / -24.7 | 34.5 / - | 8/128 @ 0.010878 | 8 | - | pass |
| `places_kettle` | Hands | Places / places kettle | life beyond the bus | steam | single | -35.7 / -25.8 | 33.1 / - | 8/128 @ 0.012942 | 38 | - | pass |
| `places_part_lift` | Hands | Places / places part lift | life beyond the bus | chain, creak | layered | -34.1 / -19.7 | 16.0 / - | 48/128 @ 0.009223 | 20 | - | pass |
| `places_part_on` | Hands | Places / places part on | life beyond the bus | thud, ratchet | layered | -25.3 / -21.2 | 33.9 / - | 2/128 @ 0.060174 | 4 | - | pass |
| `places_school_bell` | Hands | Places / places school bell | life beyond the bus | handbell | single | -31.8 / -21.9 | 33.2 / - | 38/128 @ 0.013688 | 14 | - | pass |
| `point` | Hands | Ride / point | weight in the paws | pop, pat | layered | -32.0 / -22.6 | 16.1 / - | 4/128 @ 0.013533 | 30 | - | pass |
| `prank_box` | Hands | A friend gets stuck in the box | a lid snapping shut | hinge, thud, hasp, giggle | layered | -26.4 / -19.2 | 16.6 / - | 1/128 @ 0.048252 | 10 | - | pass |
| `prank_foam` | Hands | Ride / prank foam | surprise without a scare | foam, giggle | layered | -32.0 / -25.0 | 33.2 / - | 20/128 @ 0.010783 | 12 | - | pass |
| `prank_hat` | Hands | Ride / prank hat | surprise without a scare | hat, pop, giggle | layered | -28.9 / -19.2 | 21.6 / - | 1/128 @ 0.019749 | 4 | - | pass |
| `prank_sat` | Hands | Ride / prank sat | surprise without a scare | fall, bench, giggle | layered | -27.2 / -11.9 | 17.0 / - | 2/128 @ 0.013666 | 14 | - | pass |
| `put_back` | Hands | Ride / put back | weight in the paws | thud, cloth | layered | -31.4 / -25.4 | 17.2 / - | 2/128 @ 0.007908 | 2 | - | pass |
| `rack_aside` | Hands | Ride / rack aside | cloth on a hook | rings | single | -30.0 / -17.9 | 16.0 / - | 1/128 @ 0.034486 | 2 | - | pass |
| `rack_dry` | Hands | Ride / rack dry | fabric off a warm rack | cloth, pullchain | layered | -33.8 / -28.2 | 21.4 / - | 1/128 @ 0.021194 | 12 | - | pass |
| `rack_hang` | Hands | Ride / rack hang | a damp weight on a hook | rings, blanket, drip | layered | -35.6 / -22.6 | 35.1 / - | 1/128 @ 0.009462 | 2 | - | pass |
| `radio_crackle` | Hands | Ride / radio crackle | weight in the paws | static, static | layered | -39.2 / -30.7 | 16.9 / - | 13/128 @ 0.005592 | 28 | - | pass |
| `ratchet` | Hands | Wrench seats before the first nut | resistance and release | ratchet | single | -29.5 / -14.7 | 32.3 / - | 47/128 @ 0.002210 | 8 | - | pass |
| `rope` | Hands | Ride / rope | weight in the paws | whoosh, rope, giggle, fall | layered | -26.9 / -20.7 | 31.8 / - | 1/128 @ 0.044107 | 6 | - | pass |
| `station_in` | Hands | Ride / station in | weight in the paws | pumpbell, zap, pumpbell | layered | -31.1 / -21.7 | 31.1 / - | 66/128 @ 0.017699 | 28 | - | pass |
| `station_out` | Hands | Ride / station out | weight in the paws | pumpbell | single | -36.9 / -26.4 | 16.4 / - | 62/128 @ 0.010562 | 30 | - | pass |
| `station_spill` | Hands | Ride / station spill | weight in the paws | splashbig, gasp | layered | -25.4 / -9.1 | 31.2 / - | 32/128 @ 0.010204 | 30 | - | pass |
| `step_dirt` | Hands | A boot lands on soft ground | rubber sole on the surface | dirt, foot | layered | -38.3 / -18.3 | 17.1 / - | 3/128 @ 0.002360 | 2 | - | pass |
| `step_grass` | Hands | A boot lands on the verge | rubber sole on the surface | leaves, foot | layered | -41.4 / -30.1 | 17.3 / - | 3/128 @ 0.001082 | 2 | - | pass |
| `step_in` | Hands | Moments / step in | rubber sole on the surface | plank, creak | layered | -33.7 / -22.0 | 17.3 / - | 4/128 @ 0.000986 | 2 | - | pass |
| `step_out` | Hands | Moments / step out | rubber sole on the surface | plank, puddle | layered | -35.3 / -19.2 | 16.4 / - | 7/128 @ 0.013437 | 2 | - | pass |
| `step_stone` | Hands | A boot lands in a paved yard | rubber sole on the surface | foot, dirt | layered | -36.3 / -23.7 | 33.6 / - | 2/128 @ 0.003309 | 2 | - | pass |
| `step_tin` | Hands | A boot lands on the bus roof | rubber sole on the surface | enamel, foot | layered | -33.5 / -22.9 | 17.2 / - | 3/128 @ 0.008915 | 2 | - | pass |
| `step_wet` | Hands | A boot lands on stone after rain | rubber sole on the surface | foot, puddle | layered | -37.9 / -26.6 | 16.5 / - | 1/128 @ 0.006591 | 2 | - | pass |
| `step_wood` | Hands | A boot lands inside on planks | rubber sole on the surface | foot, plank, creak | layered | -35.7 / -22.7 | 32.3 / - | 1/128 @ 0.006289 | 2 | - | pass |
| `take_alien` | Hands | Ride / take alien | a material in the paw | squish, chatter | layered | -29.0 / -14.0 | 16.0 / - | 2/128 @ 0.019413 | 6 | - | pass |
| `take_blanket` | Hands | Crew / take blanket | a soft bundle | blanket, cloth | layered | -35.0 / -22.9 | 15.8 / - | 2/128 @ 0.008582 | 18 | - | pass |
| `take_bread` | Hands | Ride / take bread | a material in the paw | paper | single | -36.3 / -17.6 | 16.4 / - | 9/128 @ 0.006473 | 14 | - | pass |
| `take_broom` | Hands | Ride / take broom | a wooden shaft and bristles | plank, swing | layered | -33.3 / -18.6 | 16.7 / - | 4/128 @ 0.002105 | 0 | - | pass |
| `take_can` | Hands | Ride / take can | an awkward metal load | nozzle, slosh | layered | -32.1 / -23.1 | 16.0 / - | 4/128 @ 0.009825 | 26 | - | pass |
| `take_cocoa` | Hands | Ride / take cocoa | an enamel rim | cup, spoon | layered | -30.7 / -18.2 | 16.8 / - | 32/128 @ 0.016983 | 24 | - | pass |
| `take_cork` | Hands | Ride / take cork | a material in the paw | pop | single | -30.3 / -18.4 | 16.4 / - | 2/128 @ 0.003419 | 22 | - | pass |
| `take_extinguisher` | Hands | Ride / take extinguisher | a material in the paw | nozzle, chain | layered | -31.9 / -23.3 | 28.9 / - | 4/128 @ 0.016720 | 20 | - | pass |
| `take_kid` | Hands | Ride / take kid | a material in the paw | blanket | single | -30.4 / -25.4 | 17.8 / - | 1/128 @ 0.024687 | 22 | - | pass |
| `take_mop` | Hands | Ride / take mop | a material in the paw | plank, mop | layered | -34.4 / -19.9 | 15.7 / - | 13/128 @ 0.001771 | 0 | - | pass |
| `take_nozzle` | Hands | Ride / take nozzle | a material in the paw | nozzle, slosh | layered | -27.6 / -19.2 | 31.2 / - | 4/128 @ 0.016627 | 26 | - | pass |
| `take_part` | Hands | Ride / take part | an uneven load | chain, thud | layered | -33.3 / -25.2 | 16.5 / - | 1/128 @ 0.034377 | 20 | - | pass |
| `take_plank` | Hands | Ride / take plank | a material in the paw | plank | single | -28.2 / -15.8 | 17.3 / - | 4/128 @ 0.004016 | 2 | - | pass |
| `take_wet` | Hands | Ride / take wet | a material in the paw | blanket, slosh | layered | -32.5 / -21.5 | 32.1 / - | 5/128 @ 0.019510 | 22 | - | pass |
| `tank_full` | Hands | Ride / tank full | weight in the paws | pumpbell, clack | layered | -25.0 / -12.0 | 15.1 / - | 3/128 @ 0.020532 | 24 | - | pass |
| `trouble_bubble` | Hands | Trouble / trouble bubble | effort and progress | pop, squish | layered | -29.5 / -21.8 | 16.7 / - | 3/128 @ 0.010845 | 30 | - | pass |
| `trouble_done` | Hands | Ride / trouble done | effort and progress | thud, chorus | layered | -28.5 / -24.9 | 16.2 / - | 1/128 @ 0.044300 | 4 | - | pass |
| `trouble_plank_down` | Hands | Trouble / trouble plank down | effort and progress | plank, puddle | layered | -27.6 / -15.3 | 16.7 / - | 7/128 @ 0.006837 | 2 | - | pass |
| `trouble_plank_up` | Hands | Trouble / trouble plank up | effort and progress | plank, creak | layered | -29.6 / -17.6 | 32.7 / - | 5/128 @ 0.008668 | 2 | - | pass |
| `trouble_saw_a` | Hands | Trouble / trouble saw a | teeth biting wood | saw, creak | layered | -30.9 / -21.0 | 16.0 / - | 4/128 @ 0.020010 | 16 | - | pass |
| `trouble_saw_b` | Hands | Trouble / trouble saw b | a return stroke | saw, crackwood | layered | -33.0 / -23.0 | 16.9 / - | 2/128 @ 0.018608 | 26 | - | pass |
| `trouble_tree_roll` | Hands | Trouble / trouble tree roll | heavy timber rolling away | crackwood, bough, giant | layered | -24.6 / -14.0 | 27.2 / - | 1/128 @ 0.063101 | 34 | - | pass |
| `tyre_away` | Hands | Old tyre leaves the axle | weight rolling free | tyredrop, whoosh, rubber | layered | -30.2 / -23.5 | 15.4 / - | 2/128 @ 0.018174 | 20 | - | pass |
| `tyre_cap_land` | Hands | Hubcap lands face up | a hollow dish settling | lid, enamel, enamel | layered | -31.4 / -21.0 | 13.9 / - | 6/128 @ 0.012906 | 2 | - | pass |
| `tyre_cap_off` | Hands | Hubcap comes off the wheel | thin metal breaks free | hasp, lid | layered | -36.2 / -27.2 | 16.5 / - | 2/128 @ 0.008449 | 18 | - | pass |
| `tyre_cap_up` | Hands | Hubcap lifts from the ground | a rim tipping upright | enamel, lid | layered | -32.5 / -21.1 | 33.6 / - | 2/128 @ 0.013952 | 2 | - | pass |
| `tyre_done` | Hands | Hubcap clips back into place | a firm final seat | doorclunk, lid, spring | layered | -32.8 / -23.4 | 31.6 / - | 8/128 @ 0.017843 | 28 | - | pass |
| `tyre_flop` | Hands | Old tyre falls flat | a heavy soft landing | tyredrop, thud, pressure | layered | -29.7 / -16.1 | 16.5 / - | 4/128 @ 0.039868 | 20 | - | pass |
| `tyre_hop` | Hands | Spare bounces off its stand | a small upward rebound | tyredrop, spring | layered | -31.2 / -17.8 | 33.5 / - | 2/128 @ 0.022897 | 14 | - | pass |
| `tyre_jack` | Hands | Jack takes the axle weight | steel under tension | gearshift, ratchet, spring | layered | -30.1 / -18.7 | 15.3 / - | 2/128 @ 0.030866 | 12 | - | pass |
| `tyre_nail` | Hands | Nail falls to the road | a tiny sharp bounce | coin, keys | layered | -37.2 / -24.8 | 16.5 / - | 5/128 @ 0.004500 | 0 | - | pass |
| `tyre_nut_in` | Hands | A nut drops into the hubcap | a small hard ping | enamel, coin | layered | -31.5 / -19.1 | 16.3 / - | 5/128 @ 0.012239 | 0 | - | pass |
| `tyre_nut_off` | Hands | Wheel nut comes loose | a last turn under load | ratchet, screw | layered | -36.4 / -21.0 | 33.5 / - | 74/128 @ 0.001380 | 8 | - | pass |
| `tyre_nut_on` | Hands | Nut tightens on the wheel | a short stop against steel | ratchet, clack | layered | -32.2 / -22.3 | 16.3 / - | 2/128 @ 0.021822 | 10 | - | pass |
| `tyre_nut_up` | Hands | A nut lifts from the dish | metal sliding over metal | keys, enamel | layered | -36.1 / -23.7 | 15.9 / - | 4/128 @ 0.019723 | 8 | - | pass |
| `tyre_on` | Hands | Spare seats on the hub | a heavy close fit | thud, tyredrop, chain | layered | -29.2 / -20.9 | 15.8 / - | 1/128 @ 0.024746 | 4 | - | pass |
| `tyre_pump` | Hands | Jack handle reverses | a short hydraulic stroke | ratchet, doorhiss | layered | -47.5 / -35.4 | 16.7 / - | 12/128 @ 0.003626 | 10 | - | level |
| `tyre_ring` | Hands | Old tyre spins around a post | rubber under sideways load | tyredrop, rubber, leather | layered | -31.7 / -23.9 | 16.9 / - | 2/128 @ 0.009602 | 18 | - | pass |
| `window_open` | Hands | Ride / window open | the seal breaks | windowboom, whoosh | layered | -28.6 / -20.3 | 17.3 / - | 1/128 @ 0.079472 | 2 | - | pass |
| `window_shut` | Hands | Ride / window shut | the seal catches | windowshake, thud | layered | -29.2 / -23.3 | 16.2 / - | 1/128 @ 0.036136 | 10 | - | pass |
| `alien_box` | Voices | Alien lands in Lost and Found | a wet landing behind wood | hasp, hinge, thud, chatter | layered | -25.3 / -17.2 | 15.8 / - | 1/128 @ 0.084865 | 24 | - | pass |
| `alien_change` | Voices | Ride / alien change | wet and elastic | whoosh, pop | layered | -33.2 / -23.6 | 17.3 / - | 6/128 @ 0.005779 | 10 | - | pass |
| `alien_got` | Voices | Ride / alien got | wet and elastic | squish, chatter | layered | -27.2 / -18.0 | 33.2 / - | 3/128 @ 0.020588 | 8 | - | pass |
| `alien_hop` | Voices | Ride / alien hop | wet and elastic | dribble, squish, bench | layered | -31.9 / -14.3 | 16.8 / - | 9/128 @ 0.011326 | 8 | - | pass |
| `alien_odd` | Voices | Ride / alien odd | wet and elastic | chatter, windup | layered | -29.2 / -14.5 | 16.5 / - | 1/128 @ 0.035294 | 10 | - | pass |
| `alien_plop` | Voices | Ride / alien plop | wet and elastic | pop, squish, chatter | layered | -27.4 / -16.8 | 15.4 / - | 2/128 @ 0.047203 | 40 | - | pass |
| `alien_squeak` | Voices | Ride / alien squeak | wet and elastic | chatter, squish | layered | -27.0 / -15.8 | 16.9 / - | 4/128 @ 0.033736 | 0 | - | pass |
| `all_breathe` | Voices | Moments / all breathe | warm and close | sigh, sigh | layered | -32.3 / -22.0 | 16.0 / - | 2/128 @ 0.017989 | 0 | - | pass |
| `boss_cross` | Voices | Ride / boss cross | dry and formal | crayon, crayon | layered | -27.7 / -14.5 | 32.5 / - | 4/128 @ 0.023593 | 10 | - | pass |
| `boss_on` | Voices | Ride / boss on | dry and formal | plank, plank, leather, clack | layered | -29.2 / -14.9 | 15.4 / - | 2/128 @ 0.016020 | 2 | - | pass |
| `boss_tick` | Voices | Ride / boss tick | dry and formal | crayon, cup | layered | -29.7 / -14.6 | 16.8 / - | 12/128 @ 0.012702 | 6 | - | pass |
| `box_giggle` | Voices | Ride / box giggle | warm and close | chatter, chatter, lid | layered | -25.3 / -15.9 | 34.9 / - | 3/128 @ 0.043774 | 2 | - | pass |
| `brave_box` | Voices | Ride / brave box | reassurance | lid | single | -35.6 / -27.0 | 33.5 / - | 14/128 @ 0.006700 | 2 | - | pass |
| `brave_calm` | Voices | Ride / brave calm | reassurance | breath | single | -33.6 / -24.4 | 16.0 / - | 1/128 @ 0.010925 | 12 | - | pass |
| `brave_kid` | Voices | Ride / brave kid | reassurance | purr, coo | layered | -38.1 / -26.2 | 16.3 / - | 14/128 @ 0.008547 | 6 | - | pass |
| `brave_mug` | Voices | Ride / brave mug | reassurance | sigh | single | -34.1 / -24.0 | 17.0 / - | 1/128 @ 0.011937 | 0 | - | pass |
| `brave_song` | Voices | Ride / brave song | reassurance | giggle | single | -36.4 / -28.1 | 10.7 / - | 6/128 @ 0.009673 | 12 | - | pass |
| `crew_scare` | Voices | Ride / crew scare | warm and close | gasp | single | -33.7 / -24.8 | 34.7 / - | 6/128 @ 0.012184 | 0 | - | pass |
| `folk/afraid_alien` | Voices | Alien is frightened | a sudden intake of breath | say, say, snow | layered | -37.5 / -25.2 | 17.5 / - | 16/128 @ 0.007262 | 20 | - | pass |
| `folk/afraid_duckling` | Voices | Duckling is frightened | a sudden intake of breath | mouse, mouse, wing | layered | -34.0 / -19.7 | 31.0 / - | 10/128 @ 0.022273 | 16 | - | pass |
| `folk/afraid_hare` | Voices | Hare is frightened | a sudden intake of breath | pig, pig, rub | layered | -35.4 / -26.0 | 17.3 / - | 10/128 @ 0.014425 | 2 | - | pass |
| `folk/afraid_hedgehog` | Voices | Hedgehog is frightened | a sudden intake of breath | pig, pig, rub | layered | -36.8 / -28.3 | 16.5 / - | 13/128 @ 0.011681 | 2 | - | pass |
| `folk/afraid_lantern` | Voices | Lantern is frightened | a sudden intake of breath | say, say, squeak | layered | -36.7 / -24.8 | 17.5 / - | 8/128 @ 0.008066 | 32 | - | pass |
| `folk/afraid_matchbox` | Voices | Matchbox is frightened | a sudden intake of breath | mouse, mouse, ticks | layered | -34.5 / -25.7 | 32.5 / - | 18/128 @ 0.012950 | 4 | - | pass |
| `folk/afraid_moth` | Voices | Moth is frightened | a sudden intake of breath | say, say, wing | layered | -35.1 / -19.2 | 15.8 / - | 11/128 @ 0.011274 | 16 | - | pass |
| `folk/afraid_paper` | Voices | Paper is frightened | a sudden intake of breath | say, say, paper | layered | -35.7 / -22.9 | 11.1 / - | 13/128 @ 0.009652 | 24 | - | pass |
| `folk/afraid_snowman` | Voices | Snowman is frightened | a sudden intake of breath | say, say, snow | layered | -36.9 / -24.5 | 16.8 / - | 7/128 @ 0.011390 | 34 | - | pass |
| `folk/ahh_alien` | Voices | Alien relaxes | small sigh of relief | breath, say | layered | -31.7 / -22.0 | 16.3 / - | 7/128 @ 0.015905 | 16 | - | pass |
| `folk/ahh_duckling` | Voices | Duckling relaxes | small sigh of relief | breath, mouse | layered | -31.6 / -22.0 | 17.2 / - | 4/128 @ 0.018989 | 32 | - | pass |
| `folk/ahh_hare` | Voices | Hare relaxes | small sigh of relief | breath, pig | layered | -33.1 / -23.4 | 16.1 / - | 1/128 @ 0.015200 | 22 | - | pass |
| `folk/ahh_hedgehog` | Voices | Hedgehog relaxes | small sigh of relief | breath, pig | layered | -33.4 / -23.4 | 16.1 / - | 8/128 @ 0.015594 | 18 | - | pass |
| `folk/ahh_lantern` | Voices | Lantern relaxes | small sigh of relief | breath, say | layered | -33.7 / -23.1 | 32.8 / - | 5/128 @ 0.015646 | 22 | - | pass |
| `folk/ahh_matchbox` | Voices | Matchbox relaxes | small sigh of relief | breath, mouse | layered | -32.6 / -23.5 | 33.1 / - | 6/128 @ 0.023790 | 26 | - | pass |
| `folk/ahh_moth` | Voices | Moth relaxes | small sigh of relief | breath, say | layered | -33.8 / -23.1 | 15.2 / - | 5/128 @ 0.011925 | 22 | - | pass |
| `folk/ahh_paper` | Voices | Paper relaxes | small sigh of relief | breath, say | layered | -33.8 / -23.1 | 16.2 / - | 8/128 @ 0.009773 | 16 | - | pass |
| `folk/ahh_snowman` | Voices | Snowman relaxes | small sigh of relief | breath, say | layered | -31.6 / -22.0 | 35.0 / - | 4/128 @ 0.018989 | 32 | - | pass |
| `folk/ask_alien` | Voices | Alien asks for help | persistent without shouting | say, say, snow | layered | -34.4 / -21.2 | 16.4 / - | 1/128 @ 0.006480 | 16 | - | pass |
| `folk/ask_duckling` | Voices | Duckling asks for help | persistent without shouting | mouse, mouse, wing | layered | -31.8 / -19.7 | 32.7 / - | 20/128 @ 0.012907 | 16 | - | pass |
| `folk/ask_hare` | Voices | Hare asks for help | persistent without shouting | pig, pig, rub | layered | -33.8 / -26.0 | 34.5 / - | 11/128 @ 0.020853 | 2 | - | pass |
| `folk/ask_hedgehog` | Voices | Hedgehog asks for help | persistent without shouting | pig, pig, rub | layered | -34.7 / -28.0 | 32.2 / - | 15/128 @ 0.015165 | 6 | - | pass |
| `folk/ask_lantern` | Voices | Lantern asks for help | persistent without shouting | say, say, squeak | layered | -35.6 / -22.3 | 17.0 / - | 16/128 @ 0.010384 | 28 | - | pass |
| `folk/ask_matchbox` | Voices | Matchbox asks for help | persistent without shouting | mouse, mouse, ticks | layered | -34.0 / -24.7 | 15.3 / - | 14/128 @ 0.031666 | 4 | - | pass |
| `folk/ask_moth` | Voices | Moth asks for help | persistent without shouting | say, say, wing | layered | -35.4 / -19.7 | 32.7 / - | 14/128 @ 0.011692 | 16 | - | pass |
| `folk/ask_paper` | Voices | Paper asks for help | persistent without shouting | say, say, paper | layered | -34.4 / -20.2 | 17.0 / - | 19/128 @ 0.012224 | 20 | - | pass |
| `folk/ask_snowman` | Voices | Snowman asks for help | persistent without shouting | say, say, snow | layered | -34.1 / -21.2 | 15.5 / - | 11/128 @ 0.011410 | 34 | - | pass |
| `folk/blanket` | Voices | A blanket covers a passenger | cloth settling over shoulders | cloth, rub | layered | -31.8 / -25.3 | 15.1 / - | 2/128 @ 0.009381 | 18 | - | pass |
| `folk/bye_alien` | Voices | Alien says goodbye | an affectionate farewell | say, say, say, snow | layered | -36.1 / -23.8 | 16.9 / - | 1/128 @ 0.008201 | 14 | - | pass |
| `folk/bye_duckling` | Voices | Duckling says goodbye | an affectionate farewell | mouse, mouse, mouse, wing | layered | -33.5 / -18.0 | 15.7 / - | 12/128 @ 0.011100 | 16 | - | pass |
| `folk/bye_hare` | Voices | Hare says goodbye | an affectionate farewell | pig, pig, pig, rub | layered | -33.6 / -26.0 | 33.0 / - | 15/128 @ 0.013958 | 10 | - | pass |
| `folk/bye_hedgehog` | Voices | Hedgehog says goodbye | an affectionate farewell | pig, pig, pig, rub | layered | -35.7 / -27.8 | 17.0 / - | 19/128 @ 0.014377 | 0 | - | pass |
| `folk/bye_lantern` | Voices | Lantern says goodbye | an affectionate farewell | say, say, say, squeak | layered | -35.1 / -21.9 | 16.3 / - | 14/128 @ 0.009233 | 26 | - | pass |
| `folk/bye_matchbox` | Voices | Matchbox says goodbye | an affectionate farewell | mouse, mouse, mouse, ticks | layered | -34.3 / -25.0 | 33.6 / - | 15/128 @ 0.021613 | 4 | - | pass |
| `folk/bye_moth` | Voices | Moth says goodbye | an affectionate farewell | say, say, say, wing | layered | -36.4 / -18.5 | 21.3 / - | 23/128 @ 0.007069 | 16 | - | pass |
| `folk/bye_paper` | Voices | Paper says goodbye | an affectionate farewell | say, say, say, paper | layered | -33.8 / -19.9 | 33.6 / - | 26/128 @ 0.007252 | 18 | - | pass |
| `folk/bye_snowman` | Voices | Snowman says goodbye | an affectionate farewell | say, say, say, snow | layered | -33.3 / -20.6 | 21.5 / - | 10/128 @ 0.016546 | 34 | - | pass |
| `folk/cold_alien` | Voices | Alien shivers | breath catching in the cold | breath, say, say, say, say, say, snow | layered | -32.5 / -21.0 | 29.3 / - | 5/128 @ 0.018991 | 14 | - | pass |
| `folk/cold_duckling` | Voices | Duckling shivers | breath catching in the cold | breath, mouse, mouse, mouse, mouse, mouse, wing | layered | -33.2 / -18.9 | 16.1 / - | 15/128 @ 0.019067 | 12 | - | pass |
| `folk/cold_hare` | Voices | Hare shivers | breath catching in the cold | breath, pig, pig, pig, pig, pig, rub | layered | -33.7 / -23.3 | 32.3 / - | 6/128 @ 0.015102 | 8 | - | pass |
| `folk/cold_hedgehog` | Voices | Hedgehog shivers | breath catching in the cold | breath, pig, pig, pig, pig, pig, rub | layered | -35.7 / -24.7 | 16.1 / - | 7/128 @ 0.014058 | 10 | - | pass |
| `folk/cold_lantern` | Voices | Lantern shivers | breath catching in the cold | breath, say, say, say, say, say, squeak | layered | -33.2 / -21.6 | 16.3 / - | 7/128 @ 0.013911 | 20 | - | pass |
| `folk/cold_matchbox` | Voices | Matchbox shivers | breath catching in the cold | breath, mouse, mouse, mouse, mouse, mouse, ticks | layered | -33.6 / -23.5 | 17.7 / - | 20/128 @ 0.017315 | 4 | - | pass |
| `folk/cold_moth` | Voices | Moth shivers | breath catching in the cold | breath, say, say, say, say, say, wing | layered | -33.6 / -19.1 | 33.8 / - | 6/128 @ 0.017516 | 16 | - | pass |
| `folk/cold_paper` | Voices | Paper shivers | breath catching in the cold | breath, say, say, say, say, say, paper | layered | -32.3 / -19.3 | 32.7 / - | 7/128 @ 0.014554 | 16 | - | pass |
| `folk/cold_snowman` | Voices | Snowman shivers | breath catching in the cold | breath, say, say, say, say, say, snow | layered | -33.5 / -21.0 | 16.3 / - | 1/128 @ 0.013813 | 18 | - | pass |
| `folk/cough_alien` | Voices | Alien coughs | a short interruption | cough, snow | layered | -34.4 / -22.1 | 33.6 / - | 5/128 @ 0.024462 | 14 | - | pass |
| `folk/cough_duckling` | Voices | Duckling coughs | a short interruption | cough, wing | layered | -29.4 / -22.5 | 15.1 / - | 5/128 @ 0.038172 | 16 | - | pass |
| `folk/cough_hare` | Voices | Hare coughs | a short interruption | cough, rub | layered | -34.1 / -24.8 | 29.1 / - | 4/128 @ 0.017727 | 16 | - | pass |
| `folk/cough_hedgehog` | Voices | Hedgehog coughs | a short interruption | cough, rub | layered | -34.9 / -24.9 | 33.3 / - | 5/128 @ 0.018435 | 16 | - | pass |
| `folk/cough_lantern` | Voices | Lantern coughs | a short interruption | cough, squeak | layered | -33.3 / -24.8 | 16.7 / - | 4/128 @ 0.019986 | 18 | - | pass |
| `folk/cough_matchbox` | Voices | Matchbox coughs | a short interruption | cough, ticks | layered | -30.1 / -22.8 | 16.7 / - | 3/128 @ 0.020264 | 6 | - | pass |
| `folk/cough_moth` | Voices | Moth coughs | a short interruption | cough, wing | layered | -33.6 / -21.9 | 17.2 / - | 16/128 @ 0.005538 | 16 | - | pass |
| `folk/cough_paper` | Voices | Paper coughs | a short interruption | cough, paper | layered | -29.1 / -22.6 | 16.2 / - | 1/128 @ 0.061295 | 14 | - | pass |
| `folk/cough_snowman` | Voices | Snowman coughs | a short interruption | cough, snow | layered | -33.3 / -24.9 | 16.7 / - | 4/128 @ 0.018799 | 18 | - | pass |
| `folk/glass` | Voices | Glass contact | a tap beside the seat | glass, glass | layered | -32.5 / -19.1 | 16.8 / - | 10/128 @ 0.004406 | 36 | - | pass |
| `folk/hum_alien` | Voices | Alien hums | contented company | breath, say, say, say | layered | -39.2 / -27.0 | 15.5 / - | 7/128 @ 0.008067 | 16 | - | pass |
| `folk/hum_duckling` | Voices | Duckling hums | contented company | mouse, mouse, mouse | layered | -38.3 / -29.9 | 16.9 / - | 12/128 @ 0.009989 | 30 | - | pass |
| `folk/hum_hare` | Voices | Hare hums | contented company | pig, pig, pig | layered | -39.0 / -34.5 | 17.8 / - | 11/128 @ 0.010680 | 28 | - | pass |
| `folk/hum_hedgehog` | Voices | Hedgehog hums | contented company | pig, pig, pig | layered | -40.2 / -35.5 | 33.4 / - | 14/128 @ 0.009598 | 18 | - | pass |
| `folk/hum_lantern` | Voices | Lantern hums | contented company | squeak, say, say, say | layered | -40.6 / -29.9 | 31.4 / - | 10/128 @ 0.007783 | 30 | - | pass |
| `folk/hum_matchbox` | Voices | Matchbox hums | contented company | mouse, mouse, mouse | layered | -39.0 / -29.1 | 34.3 / - | 14/128 @ 0.007611 | 22 | - | pass |
| `folk/hum_moth` | Voices | Moth hums | contented company | wing, say, say, say | layered | -40.4 / -25.2 | 16.9 / - | 12/128 @ 0.005858 | 18 | - | pass |
| `folk/hum_paper` | Voices | Paper hums | contented company | paper, say, say, say | layered | -41.3 / -25.8 | 16.4 / - | 17/128 @ 0.003628 | 22 | - | pass |
| `folk/hum_snowman` | Voices | Snowman hums | contented company | snow, say, say, say | layered | -39.4 / -25.6 | 34.5 / - | 12/128 @ 0.006237 | 40 | - | pass |
| `folk/lamp` | Voices | A lamp comes on | a small catch engages | switch, bulb | layered | -35.8 / -17.3 | 33.2 / - | 1/128 @ 0.001301 | 38 | - | pass |
| `folk/lampout` | Voices | A lamp goes out | light cut short | switch, bulb, bulb, switch | layered | -30.3 / -14.6 | 33.3 / - | 37/128 @ 0.011707 | 38 | - | pass |
| `folk/longstep` | Voices | A long stride | something pacing above | cloth, joint, floor | layered | -35.6 / -24.5 | 16.0 / - | 1/128 @ 0.006975 | 28 | - | pass |
| `folk/sip` | Voices | Passenger drinks cocoa | a small mouthful | sip | single | -32.1 / -18.8 | 17.4 / - | 13/128 @ 0.009750 | 10 | - | pass |
| `folk/sit_alien` | Voices | Alien sits down | a small weight on the seat | cloth, snow | layered | -33.7 / -26.7 | 16.4 / - | 1/128 @ 0.019812 | 18 | - | pass |
| `folk/sit_duckling` | Voices | Duckling sits down | a small weight on the seat | cloth, wing | layered | -34.7 / -17.3 | 16.8 / - | 3/128 @ 0.009170 | 18 | - | pass |
| `folk/sit_hare` | Voices | Hare sits down | a small weight on the seat | cloth, rub | layered | -36.9 / -26.8 | 16.1 / - | 2/128 @ 0.011154 | 18 | - | pass |
| `folk/sit_hedgehog` | Voices | Hedgehog sits down | a small weight on the seat | cloth, rub | layered | -34.8 / -25.9 | 15.2 / - | 2/128 @ 0.006645 | 18 | - | pass |
| `folk/sit_lantern` | Voices | Lantern sits down | a small weight on the seat | cloth, squeak | layered | -37.3 / -26.9 | 16.4 / - | 2/128 @ 0.007985 | 18 | - | pass |
| `folk/sit_matchbox` | Voices | Matchbox sits down | a small weight on the seat | cloth, ticks | layered | -37.2 / -26.2 | 17.3 / - | 3/128 @ 0.010534 | 18 | - | pass |
| `folk/sit_moth` | Voices | Moth sits down | a small weight on the seat | cloth, wing | layered | -34.8 / -17.4 | 10.8 / - | 2/128 @ 0.006645 | 18 | - | pass |
| `folk/sit_paper` | Voices | Paper sits down | a small weight on the seat | cloth, paper | layered | -34.3 / -20.0 | 17.5 / - | 5/128 @ 0.011251 | 18 | - | pass |
| `folk/sit_snowman` | Voices | Snowman sits down | a small weight on the seat | cloth, snow | layered | -33.7 / -26.7 | 15.1 / - | 1/128 @ 0.019812 | 18 | - | pass |
| `folk/sleep_alien` | Voices | Alien dozes | quiet slow breathing | breath | single | -31.8 / -21.5 | 21.0 / - | 7/128 @ 0.024994 | 20 | - | pass |
| `folk/sleep_duckling` | Voices | Duckling dozes | quiet slow breathing | breath | single | -29.4 / -20.4 | 16.8 / - | 3/128 @ 0.035942 | 40 | - | pass |
| `folk/sleep_hare` | Voices | Hare dozes | quiet slow breathing | breath | single | -30.5 / -20.4 | 31.8 / - | 4/128 @ 0.023749 | 30 | - | pass |
| `folk/sleep_hedgehog` | Voices | Hedgehog dozes | quiet slow breathing | breath | single | -29.5 / -20.4 | 33.0 / - | 5/128 @ 0.028092 | 22 | - | pass |
| `folk/sleep_lantern` | Voices | Lantern dozes | quiet slow breathing | breath | single | -31.0 / -21.5 | 16.5 / - | 4/128 @ 0.029038 | 28 | - | pass |
| `folk/sleep_matchbox` | Voices | Matchbox dozes | quiet slow breathing | breath | single | -29.3 / -20.4 | 16.2 / - | 4/128 @ 0.035793 | 22 | - | pass |
| `folk/sleep_moth` | Voices | Moth dozes | quiet slow breathing | breath | single | -31.6 / -21.9 | 34.6 / - | 5/128 @ 0.031972 | 30 | - | pass |
| `folk/sleep_paper` | Voices | Paper dozes | quiet slow breathing | breath | single | -31.5 / -21.9 | 16.7 / - | 7/128 @ 0.027191 | 20 | - | pass |
| `folk/sleep_snowman` | Voices | Snowman dozes | quiet slow breathing | breath | single | -29.3 / -20.4 | 31.4 / - | 3/128 @ 0.037478 | 46 | - | pass |
| `folk/stand` | Voices | A passenger gets up | cloth sliding off a seat | floor, stretch | layered | -32.0 / -21.3 | 16.9 / - | 1/128 @ 0.019270 | 28 | - | pass |
| `folk/step_alien` | Voices | Alien takes a step | a light tread beside the crew | snow | single | -39.2 / -28.9 | 17.0 / - | 3/128 @ 0.008446 | 34 | - | pass |
| `folk/step_duckling` | Voices | Duckling takes a step | a light tread beside the crew | wing | single | -43.4 / -24.6 | 16.4 / - | 27/128 @ 0.002999 | 16 | - | pass |
| `folk/step_hare` | Voices | Hare takes a step | a light tread beside the crew | rub | single | -45.1 / -32.2 | 17.0 / - | 6/128 @ 0.003784 | 0 | - | pass |
| `folk/step_hedgehog` | Voices | Hedgehog takes a step | a light tread beside the crew | rub | single | -41.2 / -32.5 | 16.8 / - | 2/128 @ 0.006597 | 0 | - | pass |
| `folk/step_lantern` | Voices | Lantern takes a step | a light tread beside the crew | squeak | single | -41.8 / -33.6 | 16.2 / - | 22/128 @ 0.009069 | 24 | - | pass |
| `folk/step_matchbox` | Voices | Matchbox takes a step | a light tread beside the crew | ticks | single | -43.0 / -30.1 | 16.3 / - | 15/128 @ 0.004425 | 4 | - | pass |
| `folk/step_moth` | Voices | Moth takes a step | a light tread beside the crew | wing | single | -43.4 / -24.6 | 29.0 / - | 27/128 @ 0.002999 | 16 | - | pass |
| `folk/step_paper` | Voices | Paper takes a step | a light tread beside the crew | paper | single | -39.7 / -24.5 | 16.4 / - | 12/128 @ 0.003705 | 32 | - | pass |
| `folk/step_snowman` | Voices | Snowman takes a step | a light tread beside the crew | snow | single | -37.2 / -27.5 | 16.4 / - | 1/128 @ 0.015500 | 34 | - | pass |
| `folk/thanks_alien` | Voices | Alien receives help | a grateful answer | say, say, snow | layered | -36.0 / -23.3 | 32.6 / - | 22/128 @ 0.010127 | 14 | - | pass |
| `folk/thanks_duckling` | Voices | Duckling receives help | a grateful answer | mouse, mouse, wing | layered | -32.9 / -17.7 | 16.2 / - | 15/128 @ 0.027516 | 16 | - | pass |
| `folk/thanks_hare` | Voices | Hare receives help | a grateful answer | pig, pig, rub | layered | -34.6 / -26.1 | 32.4 / - | 14/128 @ 0.016194 | 10 | - | pass |
| `folk/thanks_hedgehog` | Voices | Hedgehog receives help | a grateful answer | pig, pig, rub | layered | -36.7 / -26.6 | 21.2 / - | 18/128 @ 0.012837 | 0 | - | pass |
| `folk/thanks_lantern` | Voices | Lantern receives help | a grateful answer | say, say, squeak | layered | -37.0 / -24.9 | 32.6 / - | 11/128 @ 0.008587 | 26 | - | pass |
| `folk/thanks_matchbox` | Voices | Matchbox receives help | a grateful answer | mouse, mouse, ticks | layered | -33.6 / -23.4 | 15.0 / - | 21/128 @ 0.009993 | 4 | - | pass |
| `folk/thanks_moth` | Voices | Moth receives help | a grateful answer | say, say, wing | layered | -34.0 / -17.9 | 14.4 / - | 17/128 @ 0.007845 | 16 | - | pass |
| `folk/thanks_paper` | Voices | Paper receives help | a grateful answer | say, say, paper | layered | -37.3 / -17.4 | 32.5 / - | 20/128 @ 0.008799 | 16 | - | pass |
| `folk/thanks_snowman` | Voices | Snowman receives help | a grateful answer | say, say, snow | layered | -33.4 / -20.4 | 16.9 / - | 9/128 @ 0.016263 | 34 | - | pass |
| `folk/unfold` | Voices | A fold opens | a soft paper edge | joint, stretch | layered | -29.3 / -14.1 | 32.2 / - | 4/128 @ 0.037865 | 36 | - | pass |
| `folk_giggle` | Voices | Folk / folk giggle | a physical reaction | giggle | single | -36.7 / -27.6 | 16.8 / - | 18/128 @ 0.014532 | 12 | - | pass |
| `folk_knock` | Voices | Folk / folk knock | a polite interruption | glasstap, pane | layered | -22.8 / -16.0 | 16.4 / - | 2/128 @ 0.053890 | 34 | - | pass |
| `folk_plop` | Voices | Folk / folk plop | a physical reaction | pop, squish | layered | -25.9 / -15.0 | 16.5 / - | 2/128 @ 0.094732 | 38 | - | pass |
| `folk_puff` | Voices | Folk / folk puff | a physical reaction | whoosh, pop | layered | -30.3 / -20.7 | 33.5 / - | 4/128 @ 0.029469 | 10 | - | pass |
| `folk_sigh` | Voices | Folk / folk sigh | a physical reaction | sigh | single | -34.0 / -23.7 | 33.2 / - | 1/128 @ 0.016198 | 0 | - | pass |
| `folk_sneeze` | Voices | Folk / folk sneeze | a physical reaction | sneeze, cloth | layered | -37.8 / -28.2 | 16.9 / - | 1/128 @ 0.016005 | 16 | - | pass |
| `folk_splat` | Voices | Folk / folk splat | a physical reaction | squish, fall | layered | -31.6 / -13.1 | 16.6 / - | 34/128 @ 0.032117 | 12 | - | pass |
| `kid_ask` | Voices | Drive / kid ask | small and near | breath, coo | layered | -38.1 / -25.2 | 16.2 / - | 6/128 @ 0.007141 | 8 | - | pass |
| `kid_board` | Voices | Ride / kid board | small and near | plank, plank, leather | layered | -36.0 / -20.6 | 17.3 / - | 2/128 @ 0.001066 | 0 | - | pass |
| `kid_care` | Voices | Ride / kid care | small and near | cloth, coo | layered | -37.9 / -29.4 | 17.1 / - | 1/128 @ 0.006121 | 10 | - | pass |
| `kid_frozen` | Voices | Ride / kid frozen | small and near | cups, ticks, ticks | layered | -32.2 / -16.8 | 16.0 / - | 16/128 @ 0.012710 | 8 | - | pass |
| `kid_give` | Voices | Ride / kid give | small and near | blanket, coo | layered | -31.5 / -27.3 | 16.5 / - | 2/128 @ 0.022205 | 22 | - | pass |
| `kid_help` | Voices | Ride / kid help | small and near | plank, plank, plank | layered | -35.9 / -21.2 | 21.1 / - | 16/128 @ 0.001483 | 0 | - | pass |
| `kid_home` | Voices | Passenger reaches the front door | relief at the doorstep | chorus, stampdown | layered | -27.6 / -22.4 | 17.8 / - | 2/128 @ 0.048286 | 6 | - | pass |
| `kid_hum` | Voices | Drive / kid hum | small and near | breathy, purr | layered | -40.2 / -30.6 | 16.0 / - | 4/128 @ 0.008451 | 2 | - | pass |
| `kid_in` | Voices | Ride / kid in | small and near | fall, coo | layered | -30.8 / -23.2 | 17.6 / - | 1/128 @ 0.027384 | 10 | - | pass |
| `kid_kerb` | Voices | Ride / kid kerb | small and near | foot, coo, cup | layered | -34.3 / -17.5 | 16.6 / - | 19/128 @ 0.009784 | 0 | - | pass |
| `kid_lay` | Voices | Ride / kid lay | small and near | blanket, bench | layered | -32.3 / -20.5 | 17.2 / - | 1/128 @ 0.033733 | 18 | - | pass |
| `kid_lift` | Voices | Ride / kid lift | small and near | blanket, sigh | layered | -33.8 / -21.7 | 16.1 / - | 1/128 @ 0.013900 | 22 | - | pass |
| `kid_miss` | Voices | Ride / kid miss | small and near | gasp, whoosh | layered | -30.3 / -20.4 | 16.7 / - | 7/128 @ 0.034431 | 0 | - | pass |
| `kid_missed` | Voices | Ride / kid missed | small and near | sigh | single | -31.7 / -21.4 | 16.6 / - | 1/128 @ 0.035490 | 0 | - | pass |
| `kid_murmur` | Voices | Drive / kid murmur | small and near | purr, baby, coo | layered | -43.1 / -32.2 | 16.6 / - | 4/128 @ 0.005861 | 6 | - | pass |
| `kid_off` | Voices | Ride / kid off | small and near | plank, plank, coo | layered | -35.1 / -20.2 | 17.1 / - | 6/128 @ 0.010151 | 0 | - | pass |
| `kid_packs` | Voices | Ride / kid packs | small and near | zip, leather, coo | layered | -31.2 / -20.8 | 32.4 / - | 1/128 @ 0.024754 | 0 | - | pass |
| `kid_shiver` | Voices | Drive / kid shiver | small and near | breath, cloth | layered | -34.9 / -25.1 | 16.8 / - | 1/128 @ 0.008401 | 10 | - | pass |
| `kid_sneeze` | Voices | Ride / kid sneeze | small and near | sneeze, sniff | layered | -38.8 / -28.8 | 31.4 / - | 15/128 @ 0.007755 | 10 | - | pass |
| `kid_sniff` | Voices | Passenger has a blocked nose | a wet little nose | sniff, cloth | layered | -39.8 / -25.2 | 16.9 / - | 25/128 @ 0.005843 | 8 | - | pass |
| `kid_snore` | Voices | Drive / kid snore | asleep against the window | snore, purr | layered | -41.0 / -32.0 | 14.9 / - | 3/128 @ 0.008724 | 0 | - | pass |
| `kid_squabble` | Voices | Drive / kid squabble | small and near | cloth, coo, baby | layered | -36.9 / -27.8 | 15.8 / - | 4/128 @ 0.008592 | 10 | - | pass |
| `kid_warm` | Voices | Ride / kid warm | small and near | sigh | single | -33.7 / -23.3 | 16.2 / - | 1/128 @ 0.020585 | 0 | - | pass |
| `kid_wet` | Voices | Ride / kid wet | small and near | slosh, gasp | layered | -32.9 / -18.9 | 16.3 / - | 6/128 @ 0.024200 | 30 | - | pass |
| `kid_whimper` | Voices | Drive / kid whimper | small and near | coo, snivel | layered | -44.0 / -34.5 | 16.1 / - | 3/128 @ 0.004521 | 14 | - | pass |
| `kid_wrong` | Voices | Ride / kid wrong | small and near | sniff, coo, pat, squish | layered | -26.8 / -18.1 | 16.0 / - | 2/128 @ 0.039427 | 18 | - | pass |
| `kid_yawn` | Voices | Drowsy passenger yawns | sleepy and close | breath, breathy, sigh | layered | -36.0 / -27.7 | 14.9 / - | 1/128 @ 0.009283 | 12 | - | pass |
| `marge_cord` | Voices | Folk / marge cord | warm and close | pullchain, relay | layered | -32.4 / -17.2 | 17.3 / - | 9/128 @ 0.009532 | 26 | - | pass |
| `marge_glass` | Voices | Folk / marge glass | warm and close | glasstap, glasstap | layered | -26.6 / -18.2 | 16.7 / - | 1/128 @ 0.049997 | 32 | - | pass |
| `me_scare` | Voices | Ride / me scare | warm and close | gasp, windowboom | layered | -29.9 / -20.3 | 26.9 / - | 1/128 @ 0.040617 | 0 | - | pass |
| `nikita_helps` | Voices | Ride / nikita helps | warm and close | clack, splash, chatter | layered | -28.8 / -16.7 | 15.9 / - | 2/128 @ 0.036073 | 10 | - | pass |
| `playground` | Voices | Drawing up at the school | a crowd just beyond the gate | playground | loop | -34.3 / -25.4 | 16.7 / - | 10/128 @ 0.015082 | - | 1 / -49.2 / 5.0 / 0.4 | pass |
| `say_a` | Voices | Ride / say a | a wordless reply | chatter | single | -28.9 / -20.2 | 17.5 / - | 3/128 @ 0.033698 | 0 | - | pass |
| `say_acc` | Voices | Ride / say acc | a wordless reply | giggle | single | -35.8 / -27.3 | 32.5 / - | 9/128 @ 0.012333 | 12 | - | pass |
| `say_aft` | Voices | Ride / say aft | a wordless reply | breathy, coo, coo | layered | -37.6 / -23.7 | 16.2 / - | 10/128 @ 0.007881 | 4 | - | pass |
| `say_boss` | Voices | Ride / say boss | a wordless reply | paper, coo, crayon | layered | -33.2 / -22.7 | 17.0 / - | 9/128 @ 0.011432 | 18 | - | pass |
| `say_brk` | Voices | Ride / say brk | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -26.6 | 17.1 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_dng` | Voices | Ride / say dng | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -26.5 | 16.2 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_fam` | Voices | Ride / say fam | a wordless reply | purr, baby, coo | layered | -43.9 / -33.1 | 16.5 / - | 5/128 @ 0.008241 | 6 | - | pass |
| `say_frz` | Voices | Ride / say frz | a wordless reply | breath, cloth | layered | -34.3 / -23.6 | 15.8 / - | 2/128 @ 0.014168 | 10 | - | pass |
| `say_k` | Voices | Ride / say k | a wordless reply | breath, coo | layered | -39.1 / -26.0 | 16.5 / - | 1/128 @ 0.005497 | 8 | - | pass |
| `say_mch` | Voices | Ride / say mch | a wordless reply | breathy, coo, coo | layered | -36.8 / -24.4 | 16.6 / - | 9/128 @ 0.010216 | 4 | - | pass |
| `say_mrg` | Voices | Ride / say mrg | a wordless reply | static, coo, coo, coo, static | layered | -38.4 / -26.0 | 15.3 / - | 13/128 @ 0.006151 | 28 | - | pass |
| `say_rad` | Voices | Ride / say rad | a wordless reply | static, coo, coo, coo, static | layered | -37.4 / -26.4 | 18.1 / - | 8/128 @ 0.009334 | 28 | - | pass |
| `say_slp` | Voices | Ride / say slp | a wordless reply | breathy, purr | layered | -40.9 / -32.0 | 15.8 / - | 3/128 @ 0.005509 | 2 | - | pass |
| `song` | Voices | Everyone responds together | company on a long ride | chorus, chorus, baby | layered | -40.2 / -30.1 | 32.3 / - | 8/128 @ 0.006192 | 0 | - | pass |
| `thief_back` | Voices | Ride / thief back | warm and close | zip | single | -33.6 / -22.5 | 31.7 / - | 4/128 @ 0.010268 | 0 | - | pass |
| `thief_gone` | Voices | Ride / thief gone | warm and close | zip, sigh | layered | -32.8 / -22.6 | 16.2 / - | 1/128 @ 0.018580 | 2 | - | pass |
| `thief_take` | Voices | Ride / thief take | warm and close | pullchain, zip | layered | -36.4 / -23.6 | 15.2 / - | 2/128 @ 0.008046 | 24 | - | pass |
| `walla` | Voices | Two or more awake passengers | many small passengers | walla | loop | -40.7 / -27.4 | 16.7 / - | 8/128 @ 0.005268 | - | 1 / -54.2 / 5.1 / 0.4 | pass |
| `badge_in` | Signs | Ui / badge in | readable through motion | chain, enamel | layered | -35.7 / -22.4 | 16.4 / - | 3/128 @ 0.009696 | 50 | - | pass |
| `badge_press` | Signs | Ui / badge press | a definite catch | enamel, knob | layered | -26.9 / -15.7 | 16.9 / - | 2/128 @ 0.011781 | 2 | - | pass |
| `badge_touch` | Signs | Ui / badge touch | readable through motion | knob | single | -41.9 / -27.5 | 16.5 / - | 31/128 @ 0.000542 | 16 | - | pass |
| `card_away` | Signs | Ui / card away | paper sliding out of view | cloth, chain | layered | -36.7 / -31.0 | 16.1 / - | 1/128 @ 0.015147 | 12 | - | pass |
| `card_up` | Signs | Ui / card up | a card lifted from a stack | chain, thud | layered | -36.5 / -30.0 | 15.8 / - | 2/128 @ 0.021939 | 32 | - | pass |
| `clock_tick` | Signs | Ride / clock tick | readable through motion | relay | single | -33.6 / -16.0 | 16.2 / - | 1/128 @ 0.002599 | 22 | - | pass |
| `coin` | Signs | Ui / coin | metal striking metal | clack, coin | layered | -27.2 / -14.7 | 14.2 / - | 3/128 @ 0.017598 | 8 | - | pass |
| `counter_stop` | Signs | Ui / counter stop | readable through motion | register | single | -29.6 / -20.3 | 17.2 / - | 2/128 @ 0.019005 | 0 | - | pass |
| `counter_turn` | Signs | Ui / counter turn | a single increment | knob | single | -36.4 / -18.7 | 15.8 / - | 40/128 @ 0.010140 | 16 | - | pass |
| `ink` | Signs | Ui / ink | readable through motion | drip, cloth | layered | -36.1 / -30.2 | 16.8 / - | 2/128 @ 0.014433 | 26 | - | pass |
| `map_lamp` | Signs | Ui / map lamp | a positive switch | pullchain, relay | layered | -36.2 / -22.8 | 16.7 / - | 9/128 @ 0.007260 | 24 | - | pass |
| `over` | Signs | Ride / over | readable through motion | paper | single | -31.0 / -15.0 | 16.1 / - | 1/128 @ 0.017332 | 14 | - | pass |
| `paper_rise` | Signs | Ui / paper rise | readable through motion | paper, paper | layered | -34.7 / -20.0 | 15.9 / - | 20/128 @ 0.010564 | 22 | - | pass |
| `patch_sew` | Signs | Ui / patch sew | thread through cloth | cloth, stitch, stitch, stitch, stitch | layered | -33.6 / -21.5 | 16.9 / - | 3/128 @ 0.016170 | 12 | - | pass |
| `patch_undo` | Signs | Ui / patch undo | readable through motion | stitch, stitch, stitch, cloth | layered | -31.7 / -24.9 | 16.7 / - | 2/128 @ 0.024364 | 24 | - | pass |
| `photo` | Signs | Ui / photo | shutter and print | paper, thud | layered | -38.2 / -23.1 | 32.4 / - | 1/128 @ 0.003288 | 14 | - | pass |
| `roll_stop` | Signs | Ui / roll stop | a mechanical stop | thud, knob | layered | -34.2 / -21.3 | 16.5 / - | 1/128 @ 0.020948 | 4 | - | pass |
| `roll_turn` | Signs | Ui / roll turn | readable through motion | clack, cloth | layered | -34.4 / -22.3 | 16.4 / - | 3/128 @ 0.015995 | 6 | - | pass |
| `sad` | Signs | Ui / sad | readable through motion | doorbell | single | -39.8 / -33.5 | 15.8 / - | 6/128 @ 0.009264 | 30 | - | pass |
| `shop_buy` | Signs | Ride / shop buy | readable through motion | coin, register | layered | -29.9 / -17.1 | 32.6 / - | 2/128 @ 0.028411 | 2 | - | pass |
| `shop_on` | Signs | Ride / shop on | readable through motion | ratchet, thud | layered | -28.0 / -17.8 | 17.4 / - | 1/128 @ 0.033853 | 10 | - | pass |
| `signs_away` | Signs | Sign away via ticket_tear | a rough paper edge | tear | single | -37.5 / -25.7 | 34.7 / - | 53/128 @ 0.005034 | 26 | - | pass |
| `signs_badge` | Signs | Sign badge via badge_in | a physical response to the control | chain, enamel | layered | -39.7 / -26.3 | 32.4 / - | 3/128 @ 0.014790 | 50 | - | pass |
| `signs_board` | Signs | Sign board via roll_stop | a mechanical stop | thud, knob | layered | -32.2 / -24.4 | 17.0 / - | 2/128 @ 0.027370 | 4 | - | pass |
| `signs_bubble` | Signs | Sign bubble via tag | a physical response to the control | paper, stitch | layered | -43.2 / -26.7 | 32.7 / - | 9/128 @ 0.002646 | 14 | - | pass |
| `signs_card` | Signs | Sign card via card_up | a card lifted from a stack | chain, thud | layered | -37.5 / -33.1 | 32.3 / - | 1/128 @ 0.011731 | 32 | - | pass |
| `signs_card_away` | Signs | Sign card away via card_away | paper sliding out of view | cloth, chain | layered | -38.2 / -32.9 | 16.7 / - | 2/128 @ 0.003436 | 12 | - | pass |
| `signs_coat` | Signs | Sign coat via patch_sew | thread through cloth | cloth, stitch, stitch, stitch, stitch | layered | -33.6 / -21.0 | 17.2 / - | 3/128 @ 0.016170 | 12 | - | pass |
| `signs_coin` | Signs | Sign coin via coin | metal striking metal | clack, coin | layered | -31.0 / -18.1 | 32.4 / - | 12/128 @ 0.022206 | 8 | - | pass |
| `signs_count` | Signs | Sign count via counter_turn | a single increment | knob | single | -38.4 / -20.6 | 16.3 / - | 28/128 @ 0.000821 | 16 | - | pass |
| `signs_dot` | Signs | Sign dot via counter_stop | a physical response to the control | register | single | -29.9 / -21.9 | 16.4 / - | 2/128 @ 0.023375 | 0 | - | pass |
| `signs_doubt` | Signs | Sign doubt via tag | a physical response to the control | paper, stitch | layered | -34.9 / -19.0 | 15.8 / - | 1/128 @ 0.011081 | 14 | - | pass |
| `signs_drawing` | Signs | Sign drawing via paper_rise | a physical response to the control | paper, paper | layered | -34.8 / -19.9 | 16.4 / - | 20/128 @ 0.010564 | 22 | - | pass |
| `signs_drive` | Signs | Sign drive via badge_press | a definite catch | enamel, knob | layered | -26.6 / -14.5 | 33.5 / - | 3/128 @ 0.015774 | 2 | - | pass |
| `signs_gave_up` | Signs | Sign gave up via sad | a physical response to the control | doorbell | single | -39.8 / -33.5 | 32.3 / - | 6/128 @ 0.009264 | 30 | - | pass |
| `signs_guide` | Signs | Sign guide via patch_sew | thread through cloth | cloth, stitch, stitch, stitch, stitch | layered | -33.5 / -23.4 | 17.7 / - | 1/128 @ 0.021799 | 12 | - | pass |
| `signs_helped` | Signs | Sign helped via patch_undo | a physical response to the control | stitch, stitch, stitch, cloth | layered | -34.5 / -23.5 | 17.0 / - | 2/128 @ 0.009668 | 24 | - | pass |
| `signs_lamp` | Signs | Sign lamp via map_lamp | a positive switch | pullchain, relay | layered | -36.0 / -22.8 | 16.8 / - | 9/128 @ 0.007179 | 24 | - | pass |
| `signs_page` | Signs | Sign page via paper_rise | a physical response to the control | paper, paper | layered | -34.2 / -18.9 | 32.8 / - | 1/128 @ 0.014480 | 22 | - | pass |
| `signs_paw` | Signs | Sign paw via badge_press | a definite catch | enamel, knob | layered | -27.2 / -15.1 | 16.4 / - | 4/128 @ 0.013822 | 2 | - | pass |
| `signs_pen` | Signs | Sign pen via ink | a physical response to the control | drip, cloth | layered | -33.0 / -26.9 | 21.1 / - | 4/128 @ 0.018809 | 26 | - | pass |
| `signs_photo` | Signs | Sign photo via photo | shutter and print | paper, thud | layered | -37.2 / -17.8 | 17.8 / - | 16/128 @ 0.005478 | 14 | - | pass |
| `signs_pick` | Signs | Sign pick via badge_touch | a physical response to the control | knob | single | -37.8 / -23.4 | 34.3 / - | 29/128 @ 0.009233 | 16 | - | pass |
| `signs_press` | Signs | Sign press via badge_press | a definite catch | enamel, knob | layered | -27.6 / -16.0 | 16.5 / - | 4/128 @ 0.041133 | 2 | - | pass |
| `signs_radio` | Signs | Sign radio via map_lamp | a positive switch | pullchain, relay | layered | -37.0 / -24.4 | 31.9 / - | 1/128 @ 0.007517 | 24 | - | pass |
| `signs_rescue` | Signs | Sign rescue via stamp_best | a firm final mark | thud, giant, clack, enamel | layered | -23.1 / -18.4 | 16.8 / - | 3/128 @ 0.010079 | 4 | - | pass |
| `signs_roll` | Signs | Sign roll via roll_turn | a physical response to the control | clack, cloth | layered | -33.4 / -18.5 | 16.6 / - | 3/128 @ 0.007765 | 6 | - | pass |
| `signs_stamp` | Signs | Sign stamp via stamp | a physical response to the control | thud, clack | layered | -26.8 / -17.0 | 16.6 / - | 2/128 @ 0.043634 | 4 | - | pass |
| `signs_storm` | Signs | Sign storm via map_lamp | a positive switch | pullchain, relay | layered | -33.2 / -21.0 | 15.9 / - | 9/128 @ 0.007394 | 24 | - | pass |
| `signs_tag` | Signs | Sign tag via tag | a physical response to the control | paper, stitch | layered | -38.6 / -19.5 | 16.6 / - | 31/128 @ 0.004546 | 14 | - | pass |
| `signs_tape` | Signs | Sign tape via counter_turn | a single increment | knob | single | -45.6 / -27.8 | 15.5 / - | 28/128 @ 0.000359 | 16 | - | pass |
| `signs_tear` | Signs | Sign tear via ticket_tear | a rough paper edge | tear | single | -33.4 / -21.6 | 34.0 / - | 53/128 @ 0.008055 | 26 | - | pass |
| `signs_tick` | Signs | Sign tick via tag | a physical response to the control | paper, stitch | layered | -39.8 / -24.9 | 17.0 / - | 9/128 @ 0.004964 | 14 | - | pass |
| `signs_urgent` | Signs | Sign urgent via map_lamp | a positive switch | pullchain, relay | layered | -31.9 / -19.7 | 16.5 / - | 9/128 @ 0.008626 | 24 | - | pass |
| `signs_wish` | Signs | Sign wish via patch_sew | thread through cloth | cloth, stitch, stitch, stitch, stitch | layered | -33.5 / -23.3 | 17.5 / - | 1/128 @ 0.021799 | 12 | - | pass |
| `stamp` | Signs | Ui / stamp | readable through motion | thud, clack | layered | -23.2 / -18.8 | 15.9 / - | 3/128 @ 0.008714 | 4 | - | pass |
| `stamp_best` | Signs | Ui / stamp best | a firm final mark | thud, giant, clack, enamel | layered | -23.5 / -16.4 | 10.8 / - | 1/128 @ 0.064728 | 4 | - | pass |
| `tag` | Signs | Ui / tag | readable through motion | paper, stitch | layered | -39.8 / -24.6 | 16.8 / - | 1/128 @ 0.002782 | 14 | - | pass |
| `ticket` | Signs | Ride / ticket | readable through motion | swing, chain, clack | layered | -29.9 / -17.3 | 15.9 / - | 3/128 @ 0.015448 | 12 | - | pass |
| `ticket_tear` | Signs | Ui / ticket tear | a rough paper edge | tear | single | -31.7 / -23.4 | 31.9 / - | 23/128 @ 0.014080 | 26 | - | pass |
| `ui_away` | Signs | Ui / ui away | tactile feedback | cloth, chain | layered | -38.7 / -31.1 | 17.0 / - | 2/128 @ 0.008325 | 12 | - | pass |
| `ui_badge` | Signs | Ui / ui badge | tactile feedback | chain, enamel | layered | -36.6 / -22.2 | 17.1 / - | 4/128 @ 0.015299 | 50 | - | pass |
| `ui_best` | Signs | Ui / ui best | tactile feedback | thud, giant, clack, enamel | layered | -21.8 / -15.4 | 32.3 / - | 1/128 @ 0.073075 | 4 | - | pass |
| `ui_card` | Signs | Ui / ui card | tactile feedback | chain, thud | layered | -36.5 / -30.0 | 16.9 / - | 2/128 @ 0.021980 | 32 | - | pass |
| `ui_count` | Signs | Ui / ui count | tactile feedback | knob | single | -36.4 / -18.7 | 16.5 / - | 40/128 @ 0.010140 | 16 | - | pass |
| `ui_done` | Signs | Ui / ui done | tactile feedback | paper, cloth | layered | -38.3 / -24.0 | 16.1 / - | 1/128 @ 0.008062 | 16 | - | pass |
| `ui_eyes` | Signs | Ui / ui eyes | tactile feedback | breath | single | -32.8 / -23.9 | 17.8 / - | 4/128 @ 0.023819 | 18 | - | pass |
| `ui_fare` | Signs | Ui / ui fare | tactile feedback | paper, stitch | layered | -40.1 / -23.7 | 16.5 / - | 9/128 @ 0.003780 | 14 | - | pass |
| `ui_gold` | Signs | Ui / ui gold | tactile feedback | paper, doorbell | layered | -35.0 / -20.6 | 17.1 / - | 9/128 @ 0.015059 | 14 | - | pass |
| `ui_ink` | Signs | Ui / ui ink | tactile feedback | drip, cloth | layered | -33.5 / -28.0 | 16.3 / - | 4/128 @ 0.015766 | 26 | - | pass |
| `ui_machine` | Signs | Ui / ui machine | tactile feedback | crank, clack | layered | -29.8 / -20.3 | 33.2 / - | 2/128 @ 0.022745 | 0 | - | pass |
| `ui_paid` | Signs | Ui / ui paid | tactile feedback | paper | single | -34.3 / -19.2 | 17.0 / - | 1/128 @ 0.005166 | 14 | - | pass |
| `ui_press` | Signs | Button press via badge_press | a definite catch | enamel, knob | layered | -27.2 / -14.9 | 17.1 / - | 4/128 @ 0.011098 | 2 | - | pass |
| `ui_print` | Signs | Ui / ui print | tactile feedback | clack, paperfeed | layered | -28.2 / -12.7 | 17.3 / - | 2/128 @ 0.027368 | 8 | - | pass |
| `ui_roll` | Signs | Ui / ui roll | tactile feedback | clack, cloth | layered | -33.3 / -20.5 | 15.9 / - | 4/128 @ 0.007431 | 6 | - | pass |
| `ui_rolled` | Signs | Ui / ui rolled | tactile feedback | thud, knob | layered | -34.2 / -21.3 | 17.4 / - | 1/128 @ 0.020948 | 4 | - | pass |
| `ui_rope` | Signs | Ui / ui rope | tactile feedback | chain, cloth, pullchain | layered | -34.1 / -27.7 | 16.2 / - | 1/128 @ 0.032443 | 14 | - | pass |
| `ui_sold` | Signs | Ui / ui sold | tactile feedback | scissors, paper, coin | layered | -33.4 / -18.3 | 15.9 / - | 4/128 @ 0.009798 | 6 | - | pass |
| `ui_stamp` | Signs | Ui / ui stamp | tactile feedback | thud, clack | layered | -26.0 / -15.3 | 16.1 / - | 2/128 @ 0.050303 | 4 | - | pass |
| `ui_stitch` | Signs | Ui / ui stitch | tactile feedback | stitch, cloth | layered | -37.4 / -22.1 | 15.6 / - | 9/128 @ 0.008492 | 22 | - | pass |
| `ui_tear` | Signs | Button tear via ticket_tear | a rough paper edge | tear | single | -31.7 / -23.4 | 21.5 / - | 23/128 @ 0.014080 | 26 | - | pass |
| `ui_tick` | Signs | Button tick via tag | a physical response to the control | paper, stitch | layered | -39.7 / -23.2 | 15.8 / - | 9/128 @ 0.003499 | 14 | - | pass |
| `ui_touch` | Signs | Button touch via badge_touch | a physical response to the control | knob | single | -41.9 / -27.5 | 17.2 / - | 31/128 @ 0.000542 | 16 | - | pass |
| `ui_undo` | Signs | Ui / ui undo | tactile feedback | stitch, stitch, stitch, cloth | layered | -32.7 / -23.4 | 33.8 / - | 2/128 @ 0.013312 | 24 | - | pass |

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
| bed/burner | [9112780438](https://create.roblox.com/store/asset/9112780438) | Fireplace Constant Burning Flame 2 | ProSoundEffects | 36.011 | 4.000 to 19.900 |
| bed/cobbles | [9112886518](https://create.roblox.com/store/asset/9112886518) | Tires Cobblestones 2 | ProSoundEffects | 33.998 | 0.600 to 33.000 |
| bed/crickets | [9112764558](https://create.roblox.com/store/asset/9112764558) | Crickets Night 2 | ProSoundEffects | 36.011 | 0.500 to 35.981 |
| bed/diesel | [9112735582](https://create.roblox.com/store/asset/9112735582) | 1982 Diesel Dump Truck 2 | ProSoundEffects | 33.057 | 0.840 to 21.440 |
| bed/doves | [9113444270](https://create.roblox.com/store/asset/9113444270) | Birds Doves Coo Fly By Wing Flaps Squeaks 2 | ProSoundEffects | 14.852 | 1.000 to 13.750 |
| bed/exhaust | [9112919458](https://create.roblox.com/store/asset/9112919458) | 1934 Rolls- Royce 1 | ProSoundEffects | 46.016 | 2.000 to 44.000 |
| bed/fields | [9116258071](https://create.roblox.com/store/asset/9116258071) | Leaves Rustle Wind Blowing Through Trees 1 | ProSoundEffects | 75.773 | 0.500 to 74.000 |
| bed/fire | [9112780462](https://create.roblox.com/store/asset/9112780462) | Fireplace Constant Burning Flame 4 | ProSoundEffects | 42.752 | 16.900 to 41.900 |
| bed/gusts | [9114057104](https://create.roblox.com/store/asset/9114057104) | Desert Wind Whistley Light Gusts 1 | ProSoundEffects | 37.383 | 1.000 to 36.000 |
| bed/hall | [9125446543](https://create.roblox.com/store/asset/9125446543) | Command Room Tone Deep Air Conditioning Hum  | ProSoundEffects | 18.016 | 1.000 to 17.000 |
| bed/howl | [9113286969](https://create.roblox.com/store/asset/9113286969) | Barstow Wind Light Blustery Low Howl 2 | ProSoundEffects | 37.020 | 5.000 to 34.000 |
| bed/hull | [9119646118](https://create.roblox.com/store/asset/9119646118) | Stream Babble 1 | ProSoundEffects | 27.019 | 1.000 to 26.000 |
| bed/motor | [9112919271](https://create.roblox.com/store/asset/9112919271) | 1934 Rolls- Royce 1 | ProSoundEffects | 46.016 | 2.000 to 44.000 |
| bed/neon | [9112823813](https://create.roblox.com/store/asset/9112823813) | Light Bulb Buzz 2 | ProSoundEffects | 49.398 | 1.000 to 46.000 |
| bed/playground | [9112811007](https://create.roblox.com/store/asset/9112811007) | Kids Walla 2 | ProSoundEffects | 44.827 | 1.000 to 43.000 |
| bed/rainground | [9112877184](https://create.roblox.com/store/asset/9112877184) | Splatty Rain 2 | ProSoundEffects | 48.122 | 0.500 to 48.000 |
| bed/rainroof | [9118033647](https://create.roblox.com/store/asset/9118033647) | Rain On Vehicle Roof Interior 1 | ProSoundEffects | 67.321 | 8.000 to 43.800 |
| bed/rattle | [9112889536](https://create.roblox.com/store/asset/9112889536) | Truck Rattles 1 | ProSoundEffects | 41.010 | 0.500 to 40.980 |
| bed/river | [9119646667](https://create.roblox.com/store/asset/9119646667) | Stream Flow 1 | ProSoundEffects | 46.016 | 1.000 to 45.000 |
| bed/storm | [9126099976](https://create.roblox.com/store/asset/9126099976) | Thunder Constant Huge Hissing Strikes Cracki | ProSoundEffects | 46.388 | 1.000 to 41.000 |
| bed/timber | [9112853563](https://create.roblox.com/store/asset/9112853563) | Rain Heavy Rainfall Grass Wooden Roof 2 | ProSoundEffects | 63.872 | 1.000 to 62.000 |
| bed/transformer | [9112889082](https://create.roblox.com/store/asset/9112889082) | Transformer Hum 1 | ProSoundEffects | 36.010 | 1.000 to 31.990 |
| bed/walla | [9112811182](https://create.roblox.com/store/asset/9112811182) | Kids Walla 2 | ProSoundEffects | 53.125 | 1.000 to 45.000 |
| bed/wheels | [9112886486](https://create.roblox.com/store/asset/9112886486) | Tire Constant 2 | ProSoundEffects | 32.059 | 0.500 to 32.000 |
| bed/wind | [9113203785](https://create.roblox.com/store/asset/9113203785) | Attic Wind Whistley Cold Hollow 1 | ProSoundEffects | 94.162 | 3.000 to 92.000 |
| bed/windows | [9120766393](https://create.roblox.com/store/asset/9120766393) | Window Rattle 23 | ProSoundEffects | 11.605 | 5.200 to 11.200 |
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
