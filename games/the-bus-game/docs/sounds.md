# The Bus Game audio

## Listening in Studio

Play the game, press F2 or tap T, then choose **Sound / Listen**. Pick a group and a cue to replay it, or use **Play group**. **Play all** runs a short preview of every name in under five minutes at normal frame rates. Use the name in gold to report a problem. A single selection gives the full short effect or up to 12 seconds of a bed. The desk solos the recording before room effects and distance. Stop, Close and F2 restore the game. The minus and plus buttons change the selected group's local volume. Press the percentage to reset it to full.

A person still needs to judge the weight of the engine, whether the tyre and roof feel like different surfaces, which voices get annoying, whether the thunder leaves room for Marge and whether seams or abrupt endings are audible. Compare a closed and open door, then step outside. Check built-in phone speakers as well as headphones.

## Mix and scope

Engine, Weather, Hands, Voices, Signs and Music have independent local gain attributes. Sound controls the master. Pause settings currently expose Sound, Music and Kid voices. See the proposed settings patch at the end for the four extra sliders. No music track ships. The singing action uses recorded, wordless crowd responses. The danger bed is weather and electrical hum. Homecoming is a short group exhale with the sound of a stamp.

Two microphones on a 1934 car provide the idle and rear exhaust. The gearbox, engine load, road speed, bends and bumps control the other layers. Camera position, open windows and the door control the cabin and outside filters. The storm draws up behind the bus before a wave. Radio calls and danger signals push the beds down. A limiter at -2 dB protects the output. At most 24 short voices play at once. Long beds crossfade between two players under equal-power curves. No generated tones, missing-asset clicks or fallback music.

## Checks

Run `bash scripts/demo.sh Sounds 360` in the game directory for the isolated AudioAnalyzer pass. Run `bash scripts/play.sh sound-trip 460 'first = true'` for the normal trip. The general lab counter sees legacy Sound instances and reads only one recipe book. Use the separate `lab/sound_play.py` probe for the AudioPlayer mix, starts, active beds and frame cost. The coverage test reads the cue register below, actual recipes, kit and sign calls, contract Part B, the trouble list, water, state transitions, character variants and dialogue names.

## Cue register

One row per cue. Includes sign names and dispatch targets, dynamic item and dialogue names, automatic beds and passenger variants. The folk/ prefix distinguishes the separate passenger book. Names may share a mix. The singing action gets a group response without a tune.

| Cue | Group | When | Intended feel | Recordings in order | State |
|---|---|---|---|---|---|
| `arrive_brake` | Engine | Final 2.2 seconds before a stop | mass and inertia | brakesqueak, bench, brakesqueak, windowshake | layered |
| `arrive_silence` | Engine | First quiet second standing still | mass and inertia | relay, relay | layered |
| `body_creak` | Engine | Bus leans into a turn | timber under torsion | creak, bench | layered |
| `break_boil` | Engine | Ride / break boil | mechanical distress | steam, ratchet | layered |
| `break_door` | Engine | Ride / break door | mechanical distress | doorclunk, chain, creak | layered |
| `break_lamps` | Engine | Ride / break lamps | mechanical distress | crackwood, cups, breaker | layered |
| `break_tyre` | Engine | Ride / break tyre | mechanical distress | tyredrop, pressure, thud, windowshake | layered |
| `bump` | Engine | Ride / bump | mass and inertia | thud, windowshake, bench, cups | layered |
| `bus_dip` | Engine | Springs compress | mass and inertia | spring, bench, windowshake | layered |
| `bus_door_open` | Engine | Ride / bus door open | mass and inertia | doorclunk, doorair, doorclunk | layered |
| `bus_door_shut` | Engine | Ride / bus door shut | mass and inertia | doorhiss, doorslam | layered |
| `bus_down` | Engine | Bus lands | mass and inertia | windowboom, bench, cups, airbrake | layered |
| `bus_horn` | Engine | Driver sounds the horn | recognisable from the yard | horn, oldhorn, windowshake | layered |
| `cobbles` | Engine | Hill road under the back axle | roughness through the floor | cobbles | loop |
| `diesel` | Engine | Pulling under load or accelerating | strain below the bonnet | diesel | loop |
| `engine_cough` | Engine | Cold start in the workshop | a reluctant start | cough, catch | layered |
| `engine_off` | Engine | Driver leaves the parked bus | a last shudder | cough, keys | layered |
| `engine_rev` | Engine | Lever moves into drive | mass and inertia | lever, airbrake | layered |
| `engine_start` | Engine | Starter turns over | a heavy flywheel catching | turnkey, ignition, catch | layered |
| `exhaust` | Engine | At the tailpipe while running | a soft uneven pulse at the rear | exhaust | loop |
| `gear` | Engine | Gearbox shifts up | a short mechanical catch | gearshift, lever | layered |
| `hiss` | Engine | Bus comes to rest | the bus settling | airbrake, bench | layered |
| `kettle_off` | Engine | Ride / kettle off | mass and inertia | airbrake | single |
| `kettle_on` | Engine | Ride / kettle on | mass and inertia | relay, steam | layered |
| `kettle_ready` | Engine | Ride / kettle ready | mass and inertia | steam | single |
| `lever_ready` | Engine | Ride / lever ready | mass and inertia | deskbell, deskbell | layered |
| `motor` | Engine | Under the bonnet while running | steady idle under load | motor | loop |
| `rattle` | Engine | Cabin over bumps and bends | a worn chassis | rattle | loop |
| `suspension` | Engine | After a strong shake or bend | springs settling | tyredrop, spring, windowshake | layered |
| `to_boat` | Engine | Moments / to boat | mass and inertia | lever, splashbig, rubber, airbrake, rubber, ratchet, rubber, pop, steam, chorus | layered |
| `to_wheels` | Engine | Moments / to wheels | mass and inertia | lever, airbrake, rubber, ratchet, splashbig, thud, bench | layered |
| `wheels` | Engine | Road speed with the wheels down | speed without a whine | wheels | loop |
| `windows` | Engine | Loose glass at speed and in storms | glass held loosely | windows | loop |
| `bridge_in` | Weather | Entering cover | instant shelter | whoosh, windowboom, drip, drip | layered |
| `burner` | Weather | Fire aboard the bus | close, urgent crackles | burner | loop |
| `crickets` | Weather | Evening on the hills | still evening | crickets | loop |
| `doves` | Weather | Drawing up at Lantern House | a quiet welcome | doves | loop |
| `drip` | Weather | Drive / drip | distance and shelter | drip | single |
| `fields` | Weather | Quiet open country | leaves in a light breeze | fields | loop |
| `fire` | Weather | Workshop stove as Lou waves | a warm stove | fire | loop |
| `gusts` | Weather | Wind along the road | air over the roof | gusts | loop |
| `hall` | Weather | In the workshop or under cover | air in a tall room | hall | loop |
| `hall_bang` | Weather | Drive / hall bang | distance and shelter | shutter, bang | layered |
| `howl` | Weather | Storm closing on the roof | wind forcing its way in | howl | loop |
| `hull` | Weather | Water against the floating bus | water against pontoons | hull | loop |
| `low_arch` | Weather | Road / low arch | passing in the mist | spring, bench, windowshake | layered |
| `low_curtain` | Weather | Road / low curtain | passing in the mist | rings, cloth | layered |
| `low_drip` | Weather | Water in the mist | small movement in the mist | drip, spatter | layered |
| `low_hat` | Weather | Road / low hat | passing in the mist | hat, pop, giggle | layered |
| `low_lamp` | Weather | Road / low lamp | passing in the mist | screw, relay, cup | layered |
| `low_phone` | Weather | Road / low phone | passing in the mist | telephone, telephone | layered |
| `low_pickup` | Weather | Road / low pickup | passing in the mist | clack, static | layered |
| `low_swing` | Weather | Road / low swing | passing in the mist | swing | single |
| `neon` | Weather | Petrol pump during a fuel stop | a lonely lit pump | neon | loop |
| `rainground` | Weather | Rain outside the door | exposed to open rain | rainground | loop |
| `rainroof` | Weather | Rain heard in the cabin | safe under timber | rainroof | loop |
| `river` | Weather | Near water on the route | a broad current | river | loop |
| `siren` | Weather | Moments / siren | warning from far away | warning, siren | layered |
| `storm` | Weather | Low lead or wave ahead | something gaining from behind | storm | loop |
| `storm_bridge` | Weather | Reaching the covered bridge | a receding echo | creak, drip | layered |
| `storm_carry` | Weather | Moments / storm carry | pressure building | whoosh, giggle | layered |
| `storm_caught_kid` | Weather | Storm / storm caught kid | pressure building | cloth, splash, gasp | layered |
| `storm_closes` | Weather | Storm / storm closes | pressure building | boom, windowshake | layered |
| `storm_drip` | Weather | Water falling from the bridge | space beneath a tall roof | spatter, drip | layered |
| `storm_flash` | Weather | When lightning flashes | a split in the sky | crackwood | single |
| `storm_free` | Weather | Breaking free of the storm | a breath of relief | whoosh, airbrake, chorus | layered |
| `storm_hand` | Weather | Hand presses against a window | sticky glass | pane, squish | layered |
| `storm_hit` | Weather | Storm strikes the bodywork | weight against the windows | thunder, windowboom, windowshake, gasp | layered |
| `storm_letgo` | Weather | Hand releases the glass | rubber losing suction | pane, rubber, pop | layered |
| `storm_tears` | Weather | Storm / storm tears | pressure building | sheetwind, tear | layered |
| `storm_thunder` | Weather | After the flash, at its position | pressure building | thunder | single |
| `thunder_far` | Weather | Storm still behind the bus | mass behind the bus | boom | single |
| `thunder_near` | Weather | Weather over 70 percent | a broad crack overhead | thunder | single |
| `timber` | Weather | Rain striking wood above | dry shelter above the seats | timber | loop |
| `transformer` | Weather | Hitchhiker at the radio | interference near the radio | transformer | loop |
| `water_float` | Weather | Water / water float | depth and motion | slosh, rubber, pop | layered |
| `water_ford` | Weather | Water / water ford | depth and motion | splashbig, splashbig | layered |
| `water_lap` | Weather | Water / water lap | depth and motion | slosh | single |
| `water_puddle` | Weather | Water / water puddle | depth and motion | splashbig, puddle | layered |
| `wind` | Weather | Moving through open country | air through a crack | wind | loop |
| `blanket_off` | Hands | Ride / blanket off | weight in the paws | blanket, slosh | layered |
| `clink` | Hands | Moments / clink | weight in the paws | cups, cup | layered |
| `coffee` | Hands | Moments / coffee | weight in the paws | clack, pour, cup, spoon | layered |
| `curl` | Hands | Ride / curl | weight in the paws | zip, fall, blanket | layered |
| `curtain` | Hands | Ride / curtain | weight in the paws | rings, cloth | layered |
| `danger_fire` | Hands | Ride / danger fire | early warning | match, ticks | layered |
| `danger_fire_breath` | Hands | Dangers / danger fire breath | early warning | whoosh, crackwood | layered |
| `danger_fire_foam` | Hands | Dangers / danger fire foam | a sudden blanket of foam | foam, pressure | layered |
| `danger_fire_hiss` | Hands | Dangers / danger fire hiss | escaping pressure | pressure, relay | layered |
| `danger_fire_on` | Hands | Dangers / danger fire on | early warning | match, ticks | layered |
| `danger_fire_pop` | Hands | Dangers / danger fire pop | early warning | crackwood | single |
| `danger_friend` | Hands | Ride / danger friend | early warning | breath, coo | layered |
| `danger_hitch_again` | Hands | Dangers / danger hitch again | early warning | static, growl, static | layered |
| `danger_hitch_hum` | Hands | Interference from the hitchhiker | uncertain radio reception | static, growl, static | layered |
| `danger_hitch_roof` | Hands | Dangers / danger hitch roof | early warning | windowboom, windowshake, foot | layered |
| `danger_hitch_seen` | Hands | Dangers / danger hitch seen | early warning | sheetwind, deskbell | layered |
| `danger_hitch_step` | Hands | Dangers / danger hitch step | early warning | puddle, giant | layered |
| `danger_hitchhiker` | Hands | Ride / danger hitchhiker | early warning | sheetwind, deskbell | layered |
| `danger_kind` | Hands | Ride / danger kind | early warning | purr, coo | layered |
| `danger_knock` | Hands | Finger meets the glass | a finger outside the window | glasstap, knock, pane | layered |
| `danger_marshmallow` | Hands | Dangers / danger marshmallow | early warning | pop, squish | layered |
| `danger_right` | Hands | Ride / danger right | early warning | sigh | single |
| `danger_tapper` | Hands | Ride / danger tapper | early warning | glasstap, glasstap, glasstap | layered |
| `danger_tapper_in` | Hands | Dangers / danger tapper in | early warning | pane, whoosh, gasp | layered |
| `danger_tapper_oh` | Hands | Dangers / danger tapper oh | early warning | breath, coo, cloth | layered |
| `danger_tapper_sneeze` | Hands | Dangers / danger tapper sneeze | early warning | sneeze, sniff | layered |
| `danger_wrong` | Hands | Ride / danger wrong | early warning | windowboom, gasp, cups | layered |
| `gate_knock` | Hands | Ride / gate knock | weight in the paws | knock | single |
| `getup` | Hands | Ride / getup | weight in the paws | zip, sigh | layered |
| `knock` | Hands | Ride / knock | weight in the paws | knock | single |
| `lamp_on` | Hands | Ride / lamp on | a firm switch | screw, relay, cup | layered |
| `lamp_out` | Hands | Ride / lamp out | a firm switch | breaker, cup | layered |
| `lamps_back` | Hands | Trouble / lamps back | weight in the paws | screw, relay, cup | layered |
| `lamps_fail` | Hands | Trouble / lamps fail | weight in the paws | breaker, relay | layered |
| `lou_in` | Hands | Moments / lou in | weight in the paws | airbrake, bench | layered |
| `mess_clean` | Hands | Last stroke removes a spill | weight in the paws | mop, slosh | layered |
| `mess_spill` | Hands | New spill on the floor | weight in the paws | splash, cup | layered |
| `mischief_bags` | Hands | Ride / mischief bags | a small giveaway | leather, whoosh, leather | layered |
| `mischief_fight` | Hands | Ride / mischief fight | a small giveaway | pat, coo, pat, coo | layered |
| `mischief_honk` | Hands | Ride / mischief honk | a small giveaway | horn, horn | layered |
| `mischief_spill` | Hands | Ride / mischief spill | a small giveaway | cups, splash | layered |
| `mischief_window` | Hands | Ride / mischief window | a small giveaway | windowboom | single |
| `mug_fill` | Hands | Cocoa starts filling a mug | liquid against enamel | clack, pour | layered |
| `mug_full` | Hands | Mug reaches capacity | a short clink at the rim | spoon, cup | layered |
| `no` | Hands | Ride / no | weight in the paws | cloth, enamel | layered |
| `nozzle_in` | Hands | Ride / nozzle in | weight in the paws | nozzle, slosh | layered |
| `nozzle_out` | Hands | Ride / nozzle out | weight in the paws | nozzle | single |
| `places_bolt` | Hands | Places / places bolt | life beyond the bus | ratchet | single |
| `places_chalk` | Hands | Places / places chalk | life beyond the bus | crayon | single |
| `places_cord` | Hands | Places / places cord | life beyond the bus | pullchain | single |
| `places_crane_off` | Hands | Places / places crane off | life beyond the bus | ratchet, thud | layered |
| `places_crane_on` | Hands | Places / places crane on | life beyond the bus | relay, ratchet | layered |
| `places_door_open` | Hands | Places / places door open | life beyond the bus | clack, creak | layered |
| `places_door_shut` | Hands | Places / places door shut | life beyond the bus | creak, thud | layered |
| `places_gate_open` | Hands | Places / places gate open | life beyond the bus | chain, bough, halldoor, bang | layered |
| `places_gate_shut` | Hands | Places / places gate shut | life beyond the bus | bough, bang | layered |
| `places_glass_tap` | Hands | Places / places glass tap | life beyond the bus | glasstap, glasstap, glasstap | layered |
| `places_hatch_chain` | Hands | Places / places hatch chain | life beyond the bus | chain, chain, ratchet | layered |
| `places_hatch_thud` | Hands | Places / places hatch thud | life beyond the bus | bang, thud | layered |
| `places_huh` | Hands | Places / places huh | life beyond the bus | breathy, coo | layered |
| `places_kettle` | Hands | Places / places kettle | life beyond the bus | steam | single |
| `places_part_lift` | Hands | Places / places part lift | life beyond the bus | chain, creak | layered |
| `places_part_on` | Hands | Places / places part on | life beyond the bus | thud, ratchet | layered |
| `places_school_bell` | Hands | Places / places school bell | life beyond the bus | handbell | single |
| `point` | Hands | Ride / point | weight in the paws | pop, pat | layered |
| `prank_box` | Hands | A friend gets stuck in the box | a lid snapping shut | hinge, thud, hasp, giggle | layered |
| `prank_foam` | Hands | Ride / prank foam | surprise without a scare | foam, giggle | layered |
| `prank_hat` | Hands | Ride / prank hat | surprise without a scare | hat, pop, giggle | layered |
| `prank_sat` | Hands | Ride / prank sat | surprise without a scare | fall, bench, giggle | layered |
| `put_back` | Hands | Ride / put back | weight in the paws | thud, cloth | layered |
| `rack_aside` | Hands | Ride / rack aside | cloth on a hook | rings | single |
| `rack_dry` | Hands | Ride / rack dry | cloth on a hook | cloth, pullchain | layered |
| `rack_hang` | Hands | Ride / rack hang | cloth on a hook | rings, blanket, drip | layered |
| `radio_crackle` | Hands | Ride / radio crackle | weight in the paws | static, static | layered |
| `ratchet` | Hands | Tyre repair advances | resistance and release | ratchet | single |
| `rope` | Hands | Ride / rope | weight in the paws | whoosh, rope, giggle, fall | layered |
| `station_in` | Hands | Ride / station in | weight in the paws | pumpbell, zap, pumpbell | layered |
| `station_out` | Hands | Ride / station out | weight in the paws | pumpbell | single |
| `station_spill` | Hands | Ride / station spill | weight in the paws | splashbig, gasp | layered |
| `step_dirt` | Hands | Drive / step dirt | rubber sole on the surface | dirt, foot | layered |
| `step_grass` | Hands | Drive / step grass | rubber sole on the surface | leaves, foot | layered |
| `step_in` | Hands | Moments / step in | rubber sole on the surface | plank, creak | layered |
| `step_out` | Hands | Moments / step out | rubber sole on the surface | plank, puddle | layered |
| `step_stone` | Hands | Drive / step stone | rubber sole on the surface | foot, dirt | layered |
| `step_tin` | Hands | Drive / step tin | rubber sole on the surface | enamel, foot | layered |
| `step_wet` | Hands | Drive / step wet | rubber sole on the surface | foot, puddle | layered |
| `step_wood` | Hands | Drive / step wood | rubber sole on the surface | foot, plank, creak | layered |
| `take_alien` | Hands | Ride / take alien | a material in the paw | squish, chatter | layered |
| `take_blanket` | Hands | Crew / take blanket | a material in the paw | blanket, cloth | layered |
| `take_bread` | Hands | Ride / take bread | a material in the paw | paper | single |
| `take_broom` | Hands | Ride / take broom | a material in the paw | plank, swing | layered |
| `take_can` | Hands | Ride / take can | a material in the paw | nozzle, slosh | layered |
| `take_cocoa` | Hands | Ride / take cocoa | a material in the paw | cup, spoon | layered |
| `take_cork` | Hands | Ride / take cork | a material in the paw | pop | single |
| `take_extinguisher` | Hands | Ride / take extinguisher | a material in the paw | nozzle, chain | layered |
| `take_kid` | Hands | Ride / take kid | a material in the paw | blanket | single |
| `take_mop` | Hands | Ride / take mop | a material in the paw | plank, mop | layered |
| `take_nozzle` | Hands | Ride / take nozzle | a material in the paw | nozzle, slosh | layered |
| `take_part` | Hands | Ride / take part | a material in the paw | chain, thud | layered |
| `take_plank` | Hands | Ride / take plank | a material in the paw | plank | single |
| `take_wet` | Hands | Ride / take wet | a material in the paw | blanket, slosh | layered |
| `tank_full` | Hands | Ride / tank full | weight in the paws | pumpbell, clack | layered |
| `trouble_bubble` | Hands | Trouble / trouble bubble | effort and progress | pop, squish | layered |
| `trouble_done` | Hands | Ride / trouble done | effort and progress | thud, chorus | layered |
| `trouble_plank_down` | Hands | Trouble / trouble plank down | effort and progress | plank, puddle | layered |
| `trouble_plank_up` | Hands | Trouble / trouble plank up | effort and progress | plank, creak | layered |
| `trouble_saw_a` | Hands | Trouble / trouble saw a | effort and progress | saw, creak | layered |
| `trouble_saw_b` | Hands | Trouble / trouble saw b | effort and progress | saw, crackwood | layered |
| `trouble_tree_roll` | Hands | Trouble / trouble tree roll | effort and progress | crackwood, bough, giant | layered |
| `window_open` | Hands | Ride / window open | the seal breaks | windowboom, whoosh | layered |
| `window_shut` | Hands | Ride / window shut | the seal catches | windowshake, thud | layered |
| `alien_box` | Voices | Alien lands in Lost and Found | a wet landing behind wood | hasp, hinge, thud, chatter | layered |
| `alien_change` | Voices | Ride / alien change | wet and elastic | whoosh, pop | layered |
| `alien_got` | Voices | Ride / alien got | wet and elastic | squish, chatter | layered |
| `alien_hop` | Voices | Ride / alien hop | wet and elastic | dribble, squish, bench | layered |
| `alien_odd` | Voices | Ride / alien odd | wet and elastic | chatter, windup | layered |
| `alien_plop` | Voices | Ride / alien plop | wet and elastic | pop, squish, chatter | layered |
| `alien_squeak` | Voices | Ride / alien squeak | wet and elastic | chatter, squish | layered |
| `all_breathe` | Voices | Moments / all breathe | warm and close | sigh, sigh | layered |
| `boss_cross` | Voices | Ride / boss cross | dry and formal | crayon, crayon | layered |
| `boss_on` | Voices | Ride / boss on | dry and formal | plank, plank, leather, clack | layered |
| `boss_tick` | Voices | Ride / boss tick | dry and formal | crayon, cup | layered |
| `box_giggle` | Voices | Ride / box giggle | warm and close | chatter, chatter, lid | layered |
| `brave_box` | Voices | Ride / brave box | reassurance | lid | single |
| `brave_calm` | Voices | Ride / brave calm | reassurance | breath | single |
| `brave_kid` | Voices | Ride / brave kid | reassurance | purr, coo | layered |
| `brave_mug` | Voices | Ride / brave mug | reassurance | sigh | single |
| `brave_song` | Voices | Ride / brave song | reassurance | giggle | single |
| `crew_scare` | Voices | Ride / crew scare | warm and close | gasp | single |
| `folk/afraid_alien` | Voices | Folk voice / afraid alien | warm and close | say, say, snow | layered |
| `folk/afraid_duckling` | Voices | Folk voice / afraid duckling | warm and close | mouse, mouse, wing | layered |
| `folk/afraid_hare` | Voices | Folk voice / afraid hare | warm and close | pig, pig, rub | layered |
| `folk/afraid_hedgehog` | Voices | Folk voice / afraid hedgehog | warm and close | pig, pig, rub | layered |
| `folk/afraid_lantern` | Voices | Folk voice / afraid lantern | warm and close | say, say, squeak | layered |
| `folk/afraid_matchbox` | Voices | Folk voice / afraid matchbox | warm and close | mouse, mouse, ticks | layered |
| `folk/afraid_moth` | Voices | Folk voice / afraid moth | warm and close | say, say, wing | layered |
| `folk/afraid_paper` | Voices | Folk voice / afraid paper | warm and close | say, say, paper | layered |
| `folk/afraid_snowman` | Voices | Folk voice / afraid snowman | warm and close | say, say, snow | layered |
| `folk/ahh_alien` | Voices | Folk voice / ahh alien | warm and close | breath, say | layered |
| `folk/ahh_duckling` | Voices | Folk voice / ahh duckling | warm and close | breath, mouse | layered |
| `folk/ahh_hare` | Voices | Folk voice / ahh hare | warm and close | breath, pig | layered |
| `folk/ahh_hedgehog` | Voices | Folk voice / ahh hedgehog | warm and close | breath, pig | layered |
| `folk/ahh_lantern` | Voices | Folk voice / ahh lantern | warm and close | breath, say | layered |
| `folk/ahh_matchbox` | Voices | Folk voice / ahh matchbox | warm and close | breath, mouse | layered |
| `folk/ahh_moth` | Voices | Folk voice / ahh moth | warm and close | breath, say | layered |
| `folk/ahh_paper` | Voices | Folk voice / ahh paper | warm and close | breath, say | layered |
| `folk/ahh_snowman` | Voices | Folk voice / ahh snowman | warm and close | breath, say | layered |
| `folk/ask_alien` | Voices | Folk voice / ask alien | warm and close | say, say, snow | layered |
| `folk/ask_duckling` | Voices | Folk voice / ask duckling | warm and close | mouse, mouse, wing | layered |
| `folk/ask_hare` | Voices | Folk voice / ask hare | warm and close | pig, pig, rub | layered |
| `folk/ask_hedgehog` | Voices | Folk voice / ask hedgehog | warm and close | pig, pig, rub | layered |
| `folk/ask_lantern` | Voices | Folk voice / ask lantern | warm and close | say, say, squeak | layered |
| `folk/ask_matchbox` | Voices | Folk voice / ask matchbox | warm and close | mouse, mouse, ticks | layered |
| `folk/ask_moth` | Voices | Folk voice / ask moth | warm and close | say, say, wing | layered |
| `folk/ask_paper` | Voices | Folk voice / ask paper | warm and close | say, say, paper | layered |
| `folk/ask_snowman` | Voices | Folk voice / ask snowman | warm and close | say, say, snow | layered |
| `folk/blanket` | Voices | Folk voice / blanket | warm and close | cloth, rub | layered |
| `folk/bye_alien` | Voices | Folk voice / bye alien | warm and close | say, say, say, snow | layered |
| `folk/bye_duckling` | Voices | Folk voice / bye duckling | warm and close | mouse, mouse, mouse, wing | layered |
| `folk/bye_hare` | Voices | Folk voice / bye hare | warm and close | pig, pig, pig, rub | layered |
| `folk/bye_hedgehog` | Voices | Folk voice / bye hedgehog | warm and close | pig, pig, pig, rub | layered |
| `folk/bye_lantern` | Voices | Folk voice / bye lantern | warm and close | say, say, say, squeak | layered |
| `folk/bye_matchbox` | Voices | Folk voice / bye matchbox | warm and close | mouse, mouse, mouse, ticks | layered |
| `folk/bye_moth` | Voices | Folk voice / bye moth | warm and close | say, say, say, wing | layered |
| `folk/bye_paper` | Voices | Folk voice / bye paper | warm and close | say, say, say, paper | layered |
| `folk/bye_snowman` | Voices | Folk voice / bye snowman | warm and close | say, say, say, snow | layered |
| `folk/cold_alien` | Voices | Folk voice / cold alien | warm and close | breath, say, say, say, say, say, snow | layered |
| `folk/cold_duckling` | Voices | Folk voice / cold duckling | warm and close | breath, mouse, mouse, mouse, mouse, mouse, wing | layered |
| `folk/cold_hare` | Voices | Folk voice / cold hare | warm and close | breath, pig, pig, pig, pig, pig, rub | layered |
| `folk/cold_hedgehog` | Voices | Folk voice / cold hedgehog | warm and close | breath, pig, pig, pig, pig, pig, rub | layered |
| `folk/cold_lantern` | Voices | Folk voice / cold lantern | warm and close | breath, say, say, say, say, say, squeak | layered |
| `folk/cold_matchbox` | Voices | Folk voice / cold matchbox | warm and close | breath, mouse, mouse, mouse, mouse, mouse, ticks | layered |
| `folk/cold_moth` | Voices | Folk voice / cold moth | warm and close | breath, say, say, say, say, say, wing | layered |
| `folk/cold_paper` | Voices | Folk voice / cold paper | warm and close | breath, say, say, say, say, say, paper | layered |
| `folk/cold_snowman` | Voices | Folk voice / cold snowman | warm and close | breath, say, say, say, say, say, snow | layered |
| `folk/cough_alien` | Voices | Folk voice / cough alien | warm and close | cough, snow | layered |
| `folk/cough_duckling` | Voices | Folk voice / cough duckling | warm and close | cough, wing | layered |
| `folk/cough_hare` | Voices | Folk voice / cough hare | warm and close | cough, rub | layered |
| `folk/cough_hedgehog` | Voices | Folk voice / cough hedgehog | warm and close | cough, rub | layered |
| `folk/cough_lantern` | Voices | Folk voice / cough lantern | warm and close | cough, squeak | layered |
| `folk/cough_matchbox` | Voices | Folk voice / cough matchbox | warm and close | cough, ticks | layered |
| `folk/cough_moth` | Voices | Folk voice / cough moth | warm and close | cough, wing | layered |
| `folk/cough_paper` | Voices | Folk voice / cough paper | warm and close | cough, paper | layered |
| `folk/cough_snowman` | Voices | Folk voice / cough snowman | warm and close | cough, snow | layered |
| `folk/glass` | Voices | Folk voice / glass | warm and close | glass, glass | layered |
| `folk/hum_alien` | Voices | Folk voice / hum alien | warm and close | breath, say, say, say | layered |
| `folk/hum_duckling` | Voices | Folk voice / hum duckling | warm and close | mouse, mouse, mouse | layered |
| `folk/hum_hare` | Voices | Folk voice / hum hare | warm and close | pig, pig, pig | layered |
| `folk/hum_hedgehog` | Voices | Folk voice / hum hedgehog | warm and close | pig, pig, pig | layered |
| `folk/hum_lantern` | Voices | Folk voice / hum lantern | warm and close | squeak, say, say, say | layered |
| `folk/hum_matchbox` | Voices | Folk voice / hum matchbox | warm and close | mouse, mouse, mouse | layered |
| `folk/hum_moth` | Voices | Folk voice / hum moth | warm and close | wing, say, say, say | layered |
| `folk/hum_paper` | Voices | Folk voice / hum paper | warm and close | paper, say, say, say | layered |
| `folk/hum_snowman` | Voices | Folk voice / hum snowman | warm and close | snow, say, say, say | layered |
| `folk/lamp` | Voices | Folk voice / lamp | warm and close | switch, bulb | layered |
| `folk/lampout` | Voices | Folk voice / lampout | warm and close | switch, bulb, bulb, switch | layered |
| `folk/longstep` | Voices | Folk voice / longstep | warm and close | cloth, joint, floor | layered |
| `folk/sip` | Voices | Folk voice / sip | warm and close | sip | single |
| `folk/sit_alien` | Voices | Folk voice / sit alien | warm and close | cloth, snow | layered |
| `folk/sit_duckling` | Voices | Folk voice / sit duckling | warm and close | cloth, wing | layered |
| `folk/sit_hare` | Voices | Folk voice / sit hare | warm and close | cloth, rub | layered |
| `folk/sit_hedgehog` | Voices | Folk voice / sit hedgehog | warm and close | cloth, rub | layered |
| `folk/sit_lantern` | Voices | Folk voice / sit lantern | warm and close | cloth, squeak | layered |
| `folk/sit_matchbox` | Voices | Folk voice / sit matchbox | warm and close | cloth, ticks | layered |
| `folk/sit_moth` | Voices | Folk voice / sit moth | warm and close | cloth, wing | layered |
| `folk/sit_paper` | Voices | Folk voice / sit paper | warm and close | cloth, paper | layered |
| `folk/sit_snowman` | Voices | Folk voice / sit snowman | warm and close | cloth, snow | layered |
| `folk/sleep_alien` | Voices | Folk voice / sleep alien | warm and close | breath | single |
| `folk/sleep_duckling` | Voices | Folk voice / sleep duckling | warm and close | breath | single |
| `folk/sleep_hare` | Voices | Folk voice / sleep hare | warm and close | breath | single |
| `folk/sleep_hedgehog` | Voices | Folk voice / sleep hedgehog | warm and close | breath | single |
| `folk/sleep_lantern` | Voices | Folk voice / sleep lantern | warm and close | breath | single |
| `folk/sleep_matchbox` | Voices | Folk voice / sleep matchbox | warm and close | breath | single |
| `folk/sleep_moth` | Voices | Folk voice / sleep moth | warm and close | breath | single |
| `folk/sleep_paper` | Voices | Folk voice / sleep paper | warm and close | breath | single |
| `folk/sleep_snowman` | Voices | Folk voice / sleep snowman | warm and close | breath | single |
| `folk/stand` | Voices | Folk voice / stand | warm and close | floor, stretch | layered |
| `folk/step_alien` | Voices | Folk voice / step alien | warm and close | snow | single |
| `folk/step_duckling` | Voices | Folk voice / step duckling | warm and close | wing | single |
| `folk/step_hare` | Voices | Folk voice / step hare | warm and close | rub | single |
| `folk/step_hedgehog` | Voices | Folk voice / step hedgehog | warm and close | rub | single |
| `folk/step_lantern` | Voices | Folk voice / step lantern | warm and close | squeak | single |
| `folk/step_matchbox` | Voices | Folk voice / step matchbox | warm and close | ticks | single |
| `folk/step_moth` | Voices | Folk voice / step moth | warm and close | wing | single |
| `folk/step_paper` | Voices | Folk voice / step paper | warm and close | paper | single |
| `folk/step_snowman` | Voices | Folk voice / step snowman | warm and close | snow | single |
| `folk/thanks_alien` | Voices | Folk voice / thanks alien | warm and close | say, say, snow | layered |
| `folk/thanks_duckling` | Voices | Folk voice / thanks duckling | warm and close | mouse, mouse, wing | layered |
| `folk/thanks_hare` | Voices | Folk voice / thanks hare | warm and close | pig, pig, rub | layered |
| `folk/thanks_hedgehog` | Voices | Folk voice / thanks hedgehog | warm and close | pig, pig, rub | layered |
| `folk/thanks_lantern` | Voices | Folk voice / thanks lantern | warm and close | say, say, squeak | layered |
| `folk/thanks_matchbox` | Voices | Folk voice / thanks matchbox | warm and close | mouse, mouse, ticks | layered |
| `folk/thanks_moth` | Voices | Folk voice / thanks moth | warm and close | say, say, wing | layered |
| `folk/thanks_paper` | Voices | Folk voice / thanks paper | warm and close | say, say, paper | layered |
| `folk/thanks_snowman` | Voices | Folk voice / thanks snowman | warm and close | say, say, snow | layered |
| `folk/unfold` | Voices | Folk voice / unfold | warm and close | joint, stretch | layered |
| `folk_giggle` | Voices | Folk / folk giggle | a physical reaction | giggle | single |
| `folk_knock` | Voices | Folk / folk knock | a polite interruption | glasstap, pane | layered |
| `folk_plop` | Voices | Folk / folk plop | a physical reaction | pop, squish | layered |
| `folk_puff` | Voices | Folk / folk puff | a physical reaction | whoosh, pop | layered |
| `folk_sigh` | Voices | Folk / folk sigh | a physical reaction | sigh | single |
| `folk_sneeze` | Voices | Folk / folk sneeze | a physical reaction | sneeze, cloth | layered |
| `folk_splat` | Voices | Folk / folk splat | a physical reaction | squish, fall | layered |
| `kid_ask` | Voices | Drive / kid ask | small and near | breath, coo | layered |
| `kid_board` | Voices | Ride / kid board | small and near | plank, plank, leather | layered |
| `kid_care` | Voices | Ride / kid care | small and near | cloth, coo | layered |
| `kid_frozen` | Voices | Ride / kid frozen | small and near | cups, ticks, ticks | layered |
| `kid_give` | Voices | Ride / kid give | small and near | blanket, coo | layered |
| `kid_help` | Voices | Ride / kid help | small and near | plank, plank, plank | layered |
| `kid_home` | Voices | Passenger reaches the front door | relief at the doorstep | chorus, stampdown | layered |
| `kid_hum` | Voices | Drive / kid hum | small and near | breathy, purr | layered |
| `kid_in` | Voices | Ride / kid in | small and near | fall, coo | layered |
| `kid_kerb` | Voices | Ride / kid kerb | small and near | foot, coo, cup | layered |
| `kid_lay` | Voices | Ride / kid lay | small and near | blanket, bench | layered |
| `kid_lift` | Voices | Ride / kid lift | small and near | blanket, sigh | layered |
| `kid_miss` | Voices | Ride / kid miss | small and near | gasp, whoosh | layered |
| `kid_missed` | Voices | Ride / kid missed | small and near | sigh | single |
| `kid_murmur` | Voices | Drive / kid murmur | small and near | purr, baby, coo | layered |
| `kid_off` | Voices | Ride / kid off | small and near | plank, plank, coo | layered |
| `kid_packs` | Voices | Ride / kid packs | small and near | zip, leather, coo | layered |
| `kid_shiver` | Voices | Drive / kid shiver | small and near | breath, cloth | layered |
| `kid_sneeze` | Voices | Ride / kid sneeze | small and near | sneeze, sniff | layered |
| `kid_sniff` | Voices | Passenger has a blocked nose | a wet little nose | sniff, cloth | layered |
| `kid_snore` | Voices | Drive / kid snore | asleep against the window | snore, purr | layered |
| `kid_squabble` | Voices | Drive / kid squabble | small and near | cloth, coo, baby | layered |
| `kid_warm` | Voices | Ride / kid warm | small and near | sigh | single |
| `kid_wet` | Voices | Ride / kid wet | small and near | slosh, gasp | layered |
| `kid_whimper` | Voices | Drive / kid whimper | small and near | coo, snivel | layered |
| `kid_wrong` | Voices | Ride / kid wrong | small and near | sniff, coo, pat, squish | layered |
| `kid_yawn` | Voices | Drowsy passenger yawns | sleepy and close | breath, breathy, sigh | layered |
| `marge_cord` | Voices | Folk / marge cord | warm and close | pullchain, relay | layered |
| `marge_glass` | Voices | Folk / marge glass | warm and close | glasstap, glasstap | layered |
| `me_scare` | Voices | Ride / me scare | warm and close | gasp, windowboom | layered |
| `nikita_helps` | Voices | Ride / nikita helps | warm and close | clack, splash, chatter | layered |
| `playground` | Voices | Drawing up at the school | a crowd just beyond the gate | playground | loop |
| `say_a` | Voices | Ride / say a | a wordless reply | chatter | single |
| `say_acc` | Voices | Ride / say acc | a wordless reply | giggle | single |
| `say_aft` | Voices | Ride / say aft | a wordless reply | breathy, coo, coo | layered |
| `say_boss` | Voices | Ride / say boss | a wordless reply | paper, coo, crayon | layered |
| `say_brk` | Voices | Ride / say brk | a wordless reply | static, coo, coo, coo, static | layered |
| `say_dng` | Voices | Ride / say dng | a wordless reply | static, coo, coo, coo, static | layered |
| `say_fam` | Voices | Ride / say fam | a wordless reply | purr, baby, coo | layered |
| `say_frz` | Voices | Ride / say frz | a wordless reply | breath, cloth | layered |
| `say_k` | Voices | Ride / say k | a wordless reply | breath, coo | layered |
| `say_mch` | Voices | Ride / say mch | a wordless reply | breathy, coo, coo | layered |
| `say_mrg` | Voices | Ride / say mrg | a wordless reply | static, coo, coo, coo, static | layered |
| `say_rad` | Voices | Ride / say rad | a wordless reply | static, coo, coo, coo, static | layered |
| `say_slp` | Voices | Ride / say slp | a wordless reply | breathy, purr | layered |
| `song` | Voices | Everyone responds together | company on a long ride | chorus, chorus, baby | layered |
| `thief_back` | Voices | Ride / thief back | warm and close | zip | single |
| `thief_gone` | Voices | Ride / thief gone | warm and close | zip, sigh | layered |
| `thief_take` | Voices | Ride / thief take | warm and close | pullchain, zip | layered |
| `walla` | Voices | Two or more awake passengers | many small passengers | walla | loop |
| `badge_in` | Signs | Ui / badge in | readable through motion | chain, enamel | layered |
| `badge_press` | Signs | Ui / badge press | readable through motion | enamel, knob | layered |
| `badge_touch` | Signs | Ui / badge touch | readable through motion | knob | single |
| `card_away` | Signs | Ui / card away | readable through motion | cloth, chain | layered |
| `card_up` | Signs | Ui / card up | readable through motion | chain, thud | layered |
| `clock_tick` | Signs | Ride / clock tick | readable through motion | relay | single |
| `coin` | Signs | Ui / coin | readable through motion | clack, coin | layered |
| `counter_stop` | Signs | Ui / counter stop | readable through motion | register | single |
| `counter_turn` | Signs | Ui / counter turn | readable through motion | knob | single |
| `ink` | Signs | Ui / ink | readable through motion | drip, cloth | layered |
| `map_lamp` | Signs | Ui / map lamp | readable through motion | pullchain, relay | layered |
| `over` | Signs | Ride / over | readable through motion | paper | single |
| `paper_rise` | Signs | Ui / paper rise | readable through motion | paper, paper | layered |
| `patch_sew` | Signs | Ui / patch sew | readable through motion | cloth, stitch, stitch, stitch, stitch | layered |
| `patch_undo` | Signs | Ui / patch undo | readable through motion | stitch, stitch, stitch, cloth | layered |
| `photo` | Signs | Ui / photo | readable through motion | paper, thud | layered |
| `roll_stop` | Signs | Ui / roll stop | readable through motion | thud, knob | layered |
| `roll_turn` | Signs | Ui / roll turn | readable through motion | clack, cloth | layered |
| `sad` | Signs | Ui / sad | readable through motion | doorbell | single |
| `shop_buy` | Signs | Ride / shop buy | readable through motion | coin, register | layered |
| `shop_on` | Signs | Ride / shop on | readable through motion | ratchet, thud | layered |
| `signs_away` | Signs | Ui / signs away | paper and enamel | tear | single |
| `signs_badge` | Signs | Ui / signs badge | paper and enamel | chain, enamel | layered |
| `signs_board` | Signs | Ui / signs board | paper and enamel | thud, knob | layered |
| `signs_bubble` | Signs | Ui / signs bubble | paper and enamel | paper, stitch | layered |
| `signs_card` | Signs | Ui / signs card | paper and enamel | chain, thud | layered |
| `signs_card_away` | Signs | Ui / signs card away | paper and enamel | cloth, chain | layered |
| `signs_coat` | Signs | Ui / signs coat | paper and enamel | cloth, stitch, stitch, stitch, stitch | layered |
| `signs_coin` | Signs | Ui / signs coin | paper and enamel | clack, coin | layered |
| `signs_count` | Signs | Ui / signs count | paper and enamel | knob | single |
| `signs_dot` | Signs | Ui / signs dot | paper and enamel | register | single |
| `signs_doubt` | Signs | Ui / signs doubt | paper and enamel | paper, stitch | layered |
| `signs_drawing` | Signs | Ui / signs drawing | paper and enamel | paper, paper | layered |
| `signs_drive` | Signs | Ui / signs drive | paper and enamel | enamel, knob | layered |
| `signs_gave_up` | Signs | Ui / signs gave up | paper and enamel | doorbell | single |
| `signs_guide` | Signs | Ui / signs guide | paper and enamel | cloth, stitch, stitch, stitch, stitch | layered |
| `signs_helped` | Signs | Ui / signs helped | paper and enamel | stitch, stitch, stitch, cloth | layered |
| `signs_lamp` | Signs | Ui / signs lamp | paper and enamel | pullchain, relay | layered |
| `signs_page` | Signs | Ui / signs page | paper and enamel | paper, paper | layered |
| `signs_paw` | Signs | Ui / signs paw | paper and enamel | enamel, knob | layered |
| `signs_pen` | Signs | Ui / signs pen | paper and enamel | drip, cloth | layered |
| `signs_photo` | Signs | Ui / signs photo | paper and enamel | paper, thud | layered |
| `signs_pick` | Signs | Ui / signs pick | paper and enamel | knob | single |
| `signs_press` | Signs | Ui / signs press | paper and enamel | enamel, knob | layered |
| `signs_radio` | Signs | Ui / signs radio | paper and enamel | pullchain, relay | layered |
| `signs_rescue` | Signs | Ui / signs rescue | paper and enamel | thud, giant, clack, enamel | layered |
| `signs_roll` | Signs | Ui / signs roll | paper and enamel | clack, cloth | layered |
| `signs_stamp` | Signs | Ui / signs stamp | paper and enamel | thud, clack | layered |
| `signs_storm` | Signs | Ui / signs storm | paper and enamel | pullchain, relay | layered |
| `signs_tag` | Signs | Ui / signs tag | paper and enamel | paper, stitch | layered |
| `signs_tape` | Signs | Ui / signs tape | paper and enamel | knob | single |
| `signs_tear` | Signs | Ui / signs tear | paper and enamel | tear | single |
| `signs_tick` | Signs | Ui / signs tick | paper and enamel | paper, stitch | layered |
| `signs_urgent` | Signs | Ui / signs urgent | paper and enamel | pullchain, relay | layered |
| `signs_wish` | Signs | Ui / signs wish | paper and enamel | cloth, stitch, stitch, stitch, stitch | layered |
| `stamp` | Signs | Ui / stamp | readable through motion | thud, clack | layered |
| `stamp_best` | Signs | Ui / stamp best | readable through motion | thud, giant, clack, enamel | layered |
| `tag` | Signs | Ui / tag | readable through motion | paper, stitch | layered |
| `ticket` | Signs | Ride / ticket | readable through motion | swing, chain, clack | layered |
| `ticket_tear` | Signs | Ui / ticket tear | readable through motion | tear | single |
| `ui_away` | Signs | Ui / ui away | tactile feedback | cloth, chain | layered |
| `ui_badge` | Signs | Ui / ui badge | tactile feedback | chain, enamel | layered |
| `ui_best` | Signs | Ui / ui best | tactile feedback | thud, giant, clack, enamel | layered |
| `ui_card` | Signs | Ui / ui card | tactile feedback | chain, thud | layered |
| `ui_count` | Signs | Ui / ui count | tactile feedback | knob | single |
| `ui_done` | Signs | Ui / ui done | tactile feedback | paper, cloth | layered |
| `ui_eyes` | Signs | Ui / ui eyes | tactile feedback | breath | single |
| `ui_fare` | Signs | Ui / ui fare | tactile feedback | paper, stitch | layered |
| `ui_gold` | Signs | Ui / ui gold | tactile feedback | paper, doorbell | layered |
| `ui_ink` | Signs | Ui / ui ink | tactile feedback | drip, cloth | layered |
| `ui_machine` | Signs | Ui / ui machine | tactile feedback | crank, clack | layered |
| `ui_paid` | Signs | Ui / ui paid | tactile feedback | paper | single |
| `ui_press` | Signs | Ui / ui press | tactile feedback | enamel, knob | layered |
| `ui_print` | Signs | Ui / ui print | tactile feedback | clack, paperfeed | layered |
| `ui_roll` | Signs | Ui / ui roll | tactile feedback | clack, cloth | layered |
| `ui_rolled` | Signs | Ui / ui rolled | tactile feedback | thud, knob | layered |
| `ui_rope` | Signs | Ui / ui rope | tactile feedback | chain, cloth, pullchain | layered |
| `ui_sold` | Signs | Ui / ui sold | tactile feedback | scissors, paper, coin | layered |
| `ui_stamp` | Signs | Ui / ui stamp | tactile feedback | thud, clack | layered |
| `ui_stitch` | Signs | Ui / ui stitch | tactile feedback | stitch, cloth | layered |
| `ui_tear` | Signs | Ui / ui tear | tactile feedback | tear | single |
| `ui_tick` | Signs | Ui / ui tick | tactile feedback | paper, stitch | layered |
| `ui_touch` | Signs | Ui / ui touch | tactile feedback | knob | single |
| `ui_undo` | Signs | Ui / ui undo | tactile feedback | stitch, stitch, stitch, cloth | layered |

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
