# Sounds

How to listen: [listen.md](listen.md). Why it is like this: [decisions-sound.md](decisions-sound.md). The passengers' voices: [sounds-folk.md](sounds-folk.md).

- `src/client/Sound.luau`: what the rest of the game calls.
- `src/client/Sounds/Night.luau`: everything that sounds by itself (engine, weather, hall, steps, cups, breath). Nobody has to call it.
- `src/client/Sounds/Recipes.luau`: what each name is made of, and how loud it is.
- `src/client/Sounds/Library.luau`: every asset number. A test fails if a recording is unused or was never measured.
- `src/client/Sounds/Desk.luau`: which place muffles which.
- `src/client/SoundKit.luau`: the player underneath. It knows nothing about this game.

## Names

Call `Sound.play(name)` for things on the screen and `Sound.at(name, position)` for things in the world.

| For | Names |
|---|---|
| Signs that hang | `badge_in`, `badge_out`, `badge_press`, `press` |
| Cloth patches | `patch_sew`, `patch_undo` |
| Tickets | `ticket_print` (one line), `ticket_feed` (a long one), `ticket_give`, `ticket_tear`, `stamp` |
| Counters | `counter_turn` (each digit), `counter_stop` (the last one) |
| Rolling signs | `roll_wind`, `roll_stop` |
| Paper tags and map | `tag`, `map_lamp`, `photo` |
| Money | `coin`, `coin_rare`, `buy`, `won`, `gone`, `regular`, `no` |
| Doors of the bus | `door_fold` = `dooropen`, `door_fold_shut` = `doorshut` |
| Coming to a stop | `arrive_brake`, `arrive_silence` |
| The hall | `hall_doors` (6 seconds: motor, then the doors hit the end) |
| Losing | `lamps_out_1` (back row) to `lamps_out_5` (right behind you), then nothing at all, then `match` |

These come by themselves, so a scene may call them again without hearing them twice: `door_fold` and `door_fold_shut` (not again within 0.8 s),
`arrive_brake` (4 s), `hall_doors` (8 s), `match` (3 s), `lamps_out_*` (1 s each).

For the scenes there are four switches: `Sound.hush(0 to 1, seconds)` lets beds and steps step back, `Sound.quiet(true)` lets the engine only purr,
`Sound.wipers(true)` lets the wipers go behind the title, `Sound.ground("wood")` says what people walk on (`wood tin wet stone grass dirt paper`,
nothing = by itself).

<!-- table -->

Written by `python lab/sound_trim.py nobody-got-on`. Loudness is before levelling.

| Group | Heard in | Asset | Name | By | Used part | Loudness |
|---|---|---|---|---|---|---|
| doorair | dooropen | [9114661790](https://create.roblox.com/store/asset/9114661790) | Greyhound Bus Sliding Doors Open Close 3 | ProSoundEffects | 1.70 s, 1.35 s long | -17 dB |
| doorhiss | doorshut | [9114661760](https://create.roblox.com/store/asset/9114661760) | Greyhound Bus Sliding Doors Open Close 1 | ProSoundEffects | 3.45 s, 0.45 s long | -20 dB |
| doorhiss | doorshut | [9114661764](https://create.roblox.com/store/asset/9114661764) | Greyhound Bus Sliding Doors Open Close 2 | ProSoundEffects | 4.62 s, 0.50 s long | -19 dB |
| doorclunk | dooropen, rattle | [9114661760](https://create.roblox.com/store/asset/9114661760) | Greyhound Bus Sliding Doors Open Close 1 | ProSoundEffects | 1.40 s, 0.45 s long | -22 dB |
| doorclunk | dooropen, rattle | [9114661764](https://create.roblox.com/store/asset/9114661764) | Greyhound Bus Sliding Doors Open Close 2 | ProSoundEffects | 1.62 s, 0.40 s long | -25 dB |
| doorclunk | dooropen, rattle | [9114661760](https://create.roblox.com/store/asset/9114661760) | Greyhound Bus Sliding Doors Open Close 1 | ProSoundEffects | 0.22 s, 0.30 s long | -31 dB |
| doorclunk | dooropen, rattle | [9114661764](https://create.roblox.com/store/asset/9114661764) | Greyhound Bus Sliding Doors Open Close 2 | ProSoundEffects | 0.32 s, 0.30 s long | -28 dB |
| doorslam | doorshut | [9114661760](https://create.roblox.com/store/asset/9114661760) | Greyhound Bus Sliding Doors Open Close 1 | ProSoundEffects | 5.10 s, 0.90 s long | -14 dB |
| doorslam | doorshut | [9114661764](https://create.roblox.com/store/asset/9114661764) | Greyhound Bus Sliding Doors Open Close 2 | ProSoundEffects | 6.42 s, 0.80 s long | -15 dB |
| doorslam | doorshut | [9114660515](https://create.roblox.com/store/asset/9114660515) | Greyhound Bus Door Open Close 1 | ProSoundEffects | 2.25 s, 0.70 s long | -11 dB |
| airbrake | engine, brake, cord_brake, hiss | [9114659986](https://create.roblox.com/store/asset/9114659986) | Greyhound Bus Air Brakes Hiss 5 | ProSoundEffects | 1.98 s, 0.95 s long | -11 dB |
| airbrake | engine, brake, cord_brake, hiss | [9114659843](https://create.roblox.com/store/asset/9114659843) | Greyhound Bus Air Brakes Hiss 1 | ProSoundEffects | 0.86 s, 1.10 s long | -8 dB |
| airbrake | engine, brake, cord_brake, hiss | [9114660025](https://create.roblox.com/store/asset/9114660025) | Greyhound Bus Air Brakes Hiss 3 | ProSoundEffects | 0.86 s, 0.95 s long | -8 dB |
| airbrake | engine, brake, cord_brake, hiss | [9114660025](https://create.roblox.com/store/asset/9114660025) | Greyhound Bus Air Brakes Hiss 3 | ProSoundEffects | 3.12 s, 0.90 s long | -9 dB |
| brakesqueak | brake, cord_brake, arrive_brake | [9114659986](https://create.roblox.com/store/asset/9114659986) | Greyhound Bus Air Brakes Hiss 5 | ProSoundEffects | 0.67 s, 0.20 s long | -21 dB |
| brakesqueak | brake, cord_brake, arrive_brake | [9114660025](https://create.roblox.com/store/asset/9114660025) | Greyhound Bus Air Brakes Hiss 3 | ProSoundEffects | 0.28 s, 0.18 s long | -20 dB |
| brakesqueak | brake, cord_brake, arrive_brake | [9114659834](https://create.roblox.com/store/asset/9114659834) | Greyhound Bus Air Brakes Hiss 2 | ProSoundEffects | 0.22 s, 0.28 s long | -27 dB |
| horn | horn | [9114661361](https://create.roblox.com/store/asset/9114661361) | Greyhound Bus Horn Honks Short Long 2 | ProSoundEffects | 0.08 s, 1.10 s long | -9 dB |
| horn | horn | [9114661388](https://create.roblox.com/store/asset/9114661388) | Greyhound Bus Horn Honks Short Long 4 | ProSoundEffects | 0.04 s, 1.15 s long | -9 dB |
| cough | engine_start, engine_off | [9125657802](https://create.roblox.com/store/asset/9125657802) | Mercedes- Benz 280 Sl Failed Starts Engine S | ProSoundEffects | 0.28 s, 0.85 s long | -40 dB |
| catch | engine_start | [9125657723](https://create.roblox.com/store/asset/9125657723) | Mercedes- Benz 280 Sl Failed Starts Engine S | ProSoundEffects | 0.86 s, 2.10 s long | -28 dB |
| catch | engine_start | [9125657802](https://create.roblox.com/store/asset/9125657802) | Mercedes- Benz 280 Sl Failed Starts Engine S | ProSoundEffects | 1.52 s, 1.50 s long | -33 dB |
| lever | engine, gear, way | [9119727134](https://create.roblox.com/store/asset/9119727134) | Switch Impact On Flip Up Large Metal 2 | ProSoundEffects | 0.01 s, 0.35 s long | -12 dB |
| windowboom | bump | [9120761249](https://create.roblox.com/store/asset/9120761249) | Window Rattle 11 | ProSoundEffects | 0.15 s, 1.20 s long | -20 dB |
| windowshake | cord_brake, arrive_brake, rattle | [9120766393](https://create.roblox.com/store/asset/9120766393) | Window Rattle 23 | ProSoundEffects | 0.56 s, 0.50 s long | -23 dB |
| windowshake | cord_brake, arrive_brake, rattle | [9120762268](https://create.roblox.com/store/asset/9120762268) | Window Rattle 14 | ProSoundEffects | 0.38 s, 0.40 s long | -40 dB |
| windowshake | cord_brake, arrive_brake, rattle | [9120762268](https://create.roblox.com/store/asset/9120762268) | Window Rattle 14 | ProSoundEffects | 0.95 s, 0.80 s long | -32 dB |
| wiper | wiper | [9112906343](https://create.roblox.com/store/asset/9112906343) | Windshield Wipers 1 | ProSoundEffects | 5.00 s, 1.00 s long | -22 dB |
| creak | creak, body_creak, step_wood | [9114496277](https://create.roblox.com/store/asset/9114496277) | Floor Creaks Short Med Wood Creaks 24 | ProSoundEffects | 0.30 s, 0.42 s long | -32 dB |
| creak | creak, body_creak, step_wood | [9114496277](https://create.roblox.com/store/asset/9114496277) | Floor Creaks Short Med Wood Creaks 24 | ProSoundEffects | 1.30 s, 0.35 s long | -34 dB |
| creak | creak, body_creak, step_wood | [9114493757](https://create.roblox.com/store/asset/9114493757) | Floor Creaks Short Med Wood Creaks 2 | ProSoundEffects | 0.10 s, 1.00 s long | -24 dB |
| creak | creak, body_creak, step_wood | [9114493757](https://create.roblox.com/store/asset/9114493757) | Floor Creaks Short Med Wood Creaks 2 | ProSoundEffects | 2.25 s, 0.30 s long | -33 dB |
| creak | creak, body_creak, step_wood | [9114494715](https://create.roblox.com/store/asset/9114494715) | Floor Creaks Short Med Wood Creaks 1 | ProSoundEffects | 0.30 s, 0.95 s long | -33 dB |
| creak | creak, body_creak, step_wood | [9114494715](https://create.roblox.com/store/asset/9114494715) | Floor Creaks Short Med Wood Creaks 1 | ProSoundEffects | 1.80 s, 0.30 s long | -32 dB |
| bench | cord_brake, arrive_brake, hiss, creak, body_creak, near, wiper, sit, content, fork, rope_pull | [9113805011](https://create.roblox.com/store/asset/9113805011) | Church Pews Creaking Seats Benches 3 | ProSoundEffects | 4.00 s, 0.90 s long | -39 dB |
| bench | cord_brake, arrive_brake, hiss, creak, body_creak, near, wiper, sit, content, fork, rope_pull | [9113805118](https://create.roblox.com/store/asset/9113805118) | Church Pews Creaking Seats Benches 8 | ProSoundEffects | 1.90 s, 0.45 s long | -44 dB |
| bench | cord_brake, arrive_brake, hiss, creak, body_creak, near, wiper, sit, content, fork, rope_pull | [9113805068](https://create.roblox.com/store/asset/9113805068) | Church Pews Creaking Seats Benches 7 | ProSoundEffects | 2.65 s, 1.05 s long | -36 dB |
| leather | seat, near | [9116254990](https://create.roblox.com/store/asset/9116254990) | Leather Chair 8 | ProSoundEffects | 0.30 s, 0.80 s long | -25 dB |
| cloth | sit, content, take_blanket, patch_sew, patch_undo, counter_turn, badge_touch, rope_down, ticket_done, ink, card_away, count_chalk, page_pop | [9113819586](https://create.roblox.com/store/asset/9113819586) | Cloth Flap 11 | ProSoundEffects | 0.03 s, 0.27 s long | -17 dB |
| cloth | sit, content, take_blanket, patch_sew, patch_undo, counter_turn, badge_touch, rope_down, ticket_done, ink, card_away, count_chalk, page_pop | [9113820124](https://create.roblox.com/store/asset/9113820124) | Cloth Flap 20 | ProSoundEffects | 0.03 s, 0.29 s long | -17 dB |
| cloth | sit, content, take_blanket, patch_sew, patch_undo, counter_turn, badge_touch, rope_down, ticket_done, ink, card_away, count_chalk, page_pop | [9113819689](https://create.roblox.com/store/asset/9113819689) | Cloth Flap 12 | ProSoundEffects | 0.04 s, 0.28 s long | -19 dB |
| cloth | sit, content, take_blanket, patch_sew, patch_undo, counter_turn, badge_touch, rope_down, ticket_done, ink, card_away, count_chalk, page_pop | [9113819607](https://create.roblox.com/store/asset/9113819607) | Cloth Flap 9 | ProSoundEffects | 0.03 s, 0.25 s long | -19 dB |
| keys | engine_off, seat | [9116170262](https://create.roblox.com/store/asset/9116170262) | Keys Grab Set Down 3 | ProSoundEffects | 0.00 s, 0.40 s long | -23 dB |
| keys | engine_off, seat | [9116174828](https://create.roblox.com/store/asset/9116174828) | Keys Grab Set Down 24 | ProSoundEffects | 0.00 s, 0.50 s long | -28 dB |
| cup | clink, cup_ring, sad | [9119923655](https://create.roblox.com/store/asset/9119923655) | Tea Cup Impacts 9 | ProSoundEffects | 0.00 s, 0.30 s long | -30 dB |
| cup | clink, cup_ring, sad | [9119938301](https://create.roblox.com/store/asset/9119938301) | Tea Cup Impacts 17 | ProSoundEffects | 0.00 s, 0.22 s long | -28 dB |
| cup | clink, cup_ring, sad | [9119937528](https://create.roblox.com/store/asset/9119937528) | Tea Cup Impacts 19 | ProSoundEffects | 0.50 s, 0.28 s long | -22 dB |
| cup | clink, cup_ring, sad | [9119937528](https://create.roblox.com/store/asset/9119937528) | Tea Cup Impacts 19 | ProSoundEffects | 0.71 s, 0.36 s long | -22 dB |
| cup | clink, cup_ring, sad | [9119937528](https://create.roblox.com/store/asset/9119937528) | Tea Cup Impacts 19 | ProSoundEffects | 1.70 s, 0.24 s long | -29 dB |
| cup | clink, cup_ring, sad | [9119937528](https://create.roblox.com/store/asset/9119937528) | Tea Cup Impacts 19 | ProSoundEffects | 1.93 s, 0.28 s long | -22 dB |
| cups | clink, bump, take_blanket | [9114118481](https://create.roblox.com/store/asset/9114118481) | Dishes Shaking 4 | ProSoundEffects | 0.25 s, 1.20 s long | -22 dB |
| cups | clink, bump, take_blanket | [9114118480](https://create.roblox.com/store/asset/9114118480) | Dishes Shaking 3 | ProSoundEffects | 0.55 s, 1.10 s long | -23 dB |
| cups | clink, bump, take_blanket | [9114118300](https://create.roblox.com/store/asset/9114118300) | Dishes Shaking 6 | ProSoundEffects | 1.40 s, 1.30 s long | -23 dB |
| cups | clink, bump, take_blanket | [9114118069](https://create.roblox.com/store/asset/9114118069) | Dishes Shaking 5 | ProSoundEffects | 0.38 s, 1.30 s long | -20 dB |
| spoon | sad, star | [9119945608](https://create.roblox.com/store/asset/9119945608) | Tea Cup Spoon 6 | ProSoundEffects | 0.28 s, 0.55 s long | -24 dB |
| spoon | sad, star | [9119945608](https://create.roblox.com/store/asset/9119945608) | Tea Cup Spoon 6 | ProSoundEffects | 2.55 s, 0.90 s long | -22 dB |
| pour | sad | [9117866003](https://create.roblox.com/store/asset/9117866003) | Pour Tea From Pot Into Cup Liquid 5 | ProSoundEffects | 1.40 s, 1.30 s long | -35 dB |
| pour | sad | [9117865590](https://create.roblox.com/store/asset/9117865590) | Pour Tea From Pot Into Cup Liquid 3 | ProSoundEffects | 0.90 s, 1.60 s long | -32 dB |
| splash | take_blanket, whale_tail | [9117944976](https://create.roblox.com/store/asset/9117944976) | Puddle Splash 2 | ProSoundEffects | 0.00 s, 0.60 s long | -27 dB |
| enamel | badge_in, badge_press, press, machine, step_tin, page_wake | [9114313981](https://create.roblox.com/store/asset/9114313981) | Enamel Hit 15 | ProSoundEffects | 0.00 s, 0.30 s long | -18 dB |
| enamel | badge_in, badge_press, press, machine, step_tin, page_wake | [9114313819](https://create.roblox.com/store/asset/9114313819) | Enamel Hit 12 | ProSoundEffects | 0.00 s, 0.30 s long | -20 dB |
| enamel | badge_in, badge_press, press, machine, step_tin, page_wake | [9114314116](https://create.roblox.com/store/asset/9114314116) | Enamel Hit 20 | ProSoundEffects | 0.00 s, 0.30 s long | -16 dB |
| enamel | badge_in, badge_press, press, machine, step_tin, page_wake | [9114313577](https://create.roblox.com/store/asset/9114313577) | Enamel Hit 6 | ProSoundEffects | 0.00 s, 0.30 s long | -15 dB |
| enamel | badge_in, badge_press, press, machine, step_tin, page_wake | [9114313121](https://create.roblox.com/store/asset/9114313121) | Enamel Hit 3 | ProSoundEffects | 0.00 s, 0.30 s long | -18 dB |
| enamel | badge_in, badge_press, press, machine, step_tin, page_wake | [9114313107](https://create.roblox.com/store/asset/9114313107) | Enamel Hit 1 | ProSoundEffects | 0.00 s, 0.30 s long | -13 dB |
| chain | take_blanket, fork, badge_in, badge_out, rope_down, card_up, card_away | [9113760225](https://create.roblox.com/store/asset/9113760225) | Chain Movement 3 | ProSoundEffects | 0.66 s, 0.24 s long | -16 dB |
| chain | take_blanket, fork, badge_in, badge_out, rope_down, card_up, card_away | [9113760351](https://create.roblox.com/store/asset/9113760351) | Chain Movement 5 | ProSoundEffects | 0.02 s, 0.35 s long | -13 dB |
| chain | take_blanket, fork, badge_in, badge_out, rope_down, card_up, card_away | [9113760343](https://create.roblox.com/store/asset/9113760343) | Chain Movement 6 | ProSoundEffects | 0.04 s, 0.45 s long | -16 dB |
| clack | coin, coin_rare, ticket_print, ticket_feed, counter_turn, machine, page_tick | [9113042661](https://create.roblox.com/store/asset/9113042661) | Adding Machine 1 | ProSoundEffects | 0.66 s, 0.30 s long | -25 dB |
| clack | coin, coin_rare, ticket_print, ticket_feed, counter_turn, machine, page_tick | [9113042661](https://create.roblox.com/store/asset/9113042661) | Adding Machine 1 | ProSoundEffects | 1.20 s, 0.30 s long | -24 dB |
| clack | coin, coin_rare, ticket_print, ticket_feed, counter_turn, machine, page_tick | [9113042661](https://create.roblox.com/store/asset/9113042661) | Adding Machine 1 | ProSoundEffects | 1.62 s, 0.36 s long | -20 dB |
| clack | coin, coin_rare, ticket_print, ticket_feed, counter_turn, machine, page_tick | [9113042661](https://create.roblox.com/store/asset/9113042661) | Adding Machine 1 | ProSoundEffects | 2.13 s, 0.32 s long | -23 dB |
| crank | buy, won, machine | [9113042942](https://create.roblox.com/store/asset/9113042942) | Adding Machine 6 | ProSoundEffects | 0.27 s, 0.31 s long | -13 dB |
| crank | buy, won, machine | [9113042914](https://create.roblox.com/store/asset/9113042914) | Adding Machine 5 | ProSoundEffects | 0.53 s, 0.27 s long | -13 dB |
| register | buy, won, gone, counter_turn | [9113042942](https://create.roblox.com/store/asset/9113042942) | Adding Machine 6 | ProSoundEffects | 0.52 s, 1.80 s long | -18 dB |
| register | buy, won, gone, counter_turn | [9113042914](https://create.roblox.com/store/asset/9113042914) | Adding Machine 5 | ProSoundEffects | 0.66 s, 1.66 s long | -13 dB |
| paperfeed | ticket_print, ticket_feed | [9113042431](https://create.roblox.com/store/asset/9113042431) | Adding Machine 1 | ProSoundEffects | 0.00 s, 1.05 s long | -26 dB |
| paperfeed | ticket_print, ticket_feed | [9113042467](https://create.roblox.com/store/asset/9113042467) | Adding Machine 2 | ProSoundEffects | 0.00 s, 1.10 s long | -19 dB |
| tear | ticket_feed | [9125724621](https://create.roblox.com/store/asset/9125724621) | Paper Tear Fast Harsh Rip Rustling Movement | ProSoundEffects | 0.05 s, 0.55 s long | -9 dB |
| tear | ticket_feed | [9125724895](https://create.roblox.com/store/asset/9125724895) | Paper Tear Fast Harsh Rip Rustling Movement | ProSoundEffects | 0.12 s, 0.80 s long | -14 dB |
| paper | aboard, regular, ticket_feed, tag, photo, ticket_gold, ticket_done, sold, step_paper, drip, page_lift, page_snip | [9125722074](https://create.roblox.com/store/asset/9125722074) | Paper Movement Cu Handling Grabs Flips Wavin | ProSoundEffects | 0.40 s, 0.42 s long | -34 dB |
| paper | aboard, regular, ticket_feed, tag, photo, ticket_gold, ticket_done, sold, step_paper, drip, page_lift, page_snip | [9118106802](https://create.roblox.com/store/asset/9118106802) | Record Sleeve Pulled Out Back In 9 | ProSoundEffects | 0.13 s, 0.16 s long | -36 dB |
| paper | aboard, regular, ticket_feed, tag, photo, ticket_gold, ticket_done, sold, step_paper, drip, page_lift, page_snip | [9116471880](https://create.roblox.com/store/asset/9116471880) | Map Movement 1 | ProSoundEffects | 2.55 s, 0.40 s long | -30 dB |
| paper | aboard, regular, ticket_feed, tag, photo, ticket_gold, ticket_done, sold, step_paper, drip, page_lift, page_snip | [9116471880](https://create.roblox.com/store/asset/9116471880) | Map Movement 1 | ProSoundEffects | 3.90 s, 0.35 s long | -27 dB |
| paper | aboard, regular, ticket_feed, tag, photo, ticket_gold, ticket_done, sold, step_paper, drip, page_lift, page_snip | [9116471880](https://create.roblox.com/store/asset/9116471880) | Map Movement 1 | ProSoundEffects | 5.45 s, 0.40 s long | -34 dB |
| thud | take_blanket, regular, ticket_feed, roll_stop, photo, machine, card_up, page_home, page_lift, page_slide, page_cut, page_crush | [9114773735](https://create.roblox.com/store/asset/9114773735) | Hands Table 1 | ProSoundEffects | 0.00 s, 0.35 s long | -9 dB |
| thud | take_blanket, regular, ticket_feed, roll_stop, photo, machine, card_up, page_home, page_lift, page_slide, page_cut, page_crush | [9120798134](https://create.roblox.com/store/asset/9120798134) | Wood Bench Hits 2 | ProSoundEffects | 0.00 s, 0.35 s long | -6 dB |
| shade | counter_turn | [9114020474](https://create.roblox.com/store/asset/9114020474) | Curtains Open With A Ratchet Mechanism 2 | ProSoundEffects | 0.02 s, 1.50 s long | -20 dB |
| stitch | patch_sew, patch_undo, tag, badge_touch | [9126029570](https://create.roblox.com/store/asset/9126029570) | Switch Small Push Button Sewing Machine Clic | ProSoundEffects | 0.06 s, 0.14 s long | -39 dB |
| stitch | patch_sew, patch_undo, tag, badge_touch | [9126029710](https://create.roblox.com/store/asset/9126029710) | Switch Small Push Button Sewing Machine Clic | ProSoundEffects | 0.94 s, 0.12 s long | -40 dB |
| stitch | patch_sew, patch_undo, tag, badge_touch | [9126029710](https://create.roblox.com/store/asset/9126029710) | Switch Small Push Button Sewing Machine Clic | ProSoundEffects | 1.18 s, 0.12 s long | -40 dB |
| pullchain | horn, take_blanket, map_lamp, rope_down | [9116216027](https://create.roblox.com/store/asset/9116216027) | Lamp Switch Pull Chain Slow Fast Pulls 15 | ProSoundEffects | 0.13 s, 0.48 s long | -25 dB |
| pullchain | horn, take_blanket, map_lamp, rope_down | [9116215782](https://create.roblox.com/store/asset/9116215782) | Lamp Switch Pull Chain Slow Fast Pulls 12 | ProSoundEffects | 0.12 s, 0.50 s long | -24 dB |
| pullchain | horn, take_blanket, map_lamp, rope_down | [9116215322](https://create.roblox.com/store/asset/9116215322) | Lamp Switch Pull Chain Slow Fast Pulls 7 | ProSoundEffects | 0.28 s, 0.75 s long | -24 dB |
| relay | arrive_silence, blinker_tick, wiper, way, map_lamp, page_tick | [9119717286](https://create.roblox.com/store/asset/9119717286) | Switch Circuit Breaker Clicks 9 | ProSoundEffects | 0.00 s, 0.25 s long | -32 dB |
| relay | arrive_silence, blinker_tick, wiper, way, map_lamp, page_tick | [9119717089](https://create.roblox.com/store/asset/9119717089) | Switch Circuit Breaker Clicks 7 | ProSoundEffects | 0.13 s, 0.28 s long | -31 dB |
| relay | arrive_silence, blinker_tick, wiper, way, map_lamp, page_tick | [9119716840](https://create.roblox.com/store/asset/9119716840) | Switch Circuit Breaker Clicks 4 | ProSoundEffects | 0.24 s, 0.28 s long | -33 dB |
| breaker | blinker_tick, wiper, hall_doors, count_chalk | [9119716802](https://create.roblox.com/store/asset/9119716802) | Switch Circuit Breaker Clicks 2 | ProSoundEffects | 0.27 s, 0.35 s long | -29 dB |
| knob | aboard, gone, badge_press, press, counter_turn, roll_stop, badge_touch | [9118728147](https://create.roblox.com/store/asset/9118728147) | Rotary Switch 9 | ProSoundEffects | 0.00 s, 0.16 s long | -26 dB |
| coin | coin, coin_rare, buy, sold | [9113849011](https://create.roblox.com/store/asset/9113849011) | Coins Drop Wood Table Hits Brass Gear 6 | ProSoundEffects | 0.00 s, 0.40 s long | -17 dB |
| coin | coin, coin_rare, buy, sold | [9113848943](https://create.roblox.com/store/asset/9113848943) | Coins Drop Wood Table Hits Brass Gear 4 | ProSoundEffects | 0.00 s, 0.42 s long | -20 dB |
| coin | coin, coin_rare, buy, sold | [9113848780](https://create.roblox.com/store/asset/9113848780) | Coins Drop Wood Table Hits Brass Gear 1 | ProSoundEffects | 0.00 s, 0.38 s long | -18 dB |
| coin | coin, coin_rare, buy, sold | [9113848878](https://create.roblox.com/store/asset/9113848878) | Coins Drop Wood Table Hits Brass Gear 2 | ProSoundEffects | 0.00 s, 0.42 s long | -23 dB |
| deskbell | horn | [9114058586](https://create.roblox.com/store/asset/9114058586) | Desk Bell Counter Service 7 | ProSoundEffects | 0.13 s, 2.20 s long | -14 dB |
| doorbell | sad, coin_rare, regular, ticket_gold, star | [9119642644](https://create.roblox.com/store/asset/9119642644) | Store Entry Bell 1 | ProSoundEffects | 0.00 s, 2.80 s long | -34 dB |
| halldoor | hall_doors, hall_shut | [9119208088](https://create.roblox.com/store/asset/9119208088) | Sliding Metal Door 1 | ProSoundEffects | 0.15 s, 5.60 s long | -15 dB |
| drip | ink, drip | [9126190860](https://create.roblox.com/store/asset/9126190860) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 0.48 s, 0.35 s long | -17 dB |
| drip | ink, drip | [9126190860](https://create.roblox.com/store/asset/9126190860) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 1.74 s, 0.30 s long | -23 dB |
| drip | ink, drip | [9126190860](https://create.roblox.com/store/asset/9126190860) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 3.20 s, 0.40 s long | -18 dB |
| drip | ink, drip | [9126190860](https://create.roblox.com/store/asset/9126190860) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 5.68 s, 0.35 s long | -23 dB |
| drip | ink, drip | [9126190860](https://create.roblox.com/store/asset/9126190860) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 7.68 s, 0.35 s long | -22 dB |
| drip | ink, drip | [9126190860](https://create.roblox.com/store/asset/9126190860) | Water Drips Into Filled Bowl Cave Water Drop | ProSoundEffects | 13.36 s, 0.35 s long | -18 dB |
| bang | hall_doors, hall_shut, drip | [9113135451](https://create.roblox.com/store/asset/9113135451) | Apartment Bumps 1 | ProSoundEffects | 2.72 s, 0.90 s long | -31 dB |
| bang | hall_doors, hall_shut, drip | [9113135451](https://create.roblox.com/store/asset/9113135451) | Apartment Bumps 1 | ProSoundEffects | 6.98 s, 0.75 s long | -33 dB |
| match | match | [9120930142](https://create.roblox.com/store/asset/9120930142) | Wood Matches 2 | ProSoundEffects | 4.62 s, 1.60 s long | -28 dB |
| match | match | [9120930155](https://create.roblox.com/store/asset/9120930155) | Wood Matches 1 | ProSoundEffects | 3.32 s, 1.60 s long | -31 dB |
| match | match | [9120930393](https://create.roblox.com/store/asset/9120930393) | Wood Matches 5 | ProSoundEffects | 6.24 s, 1.60 s long | -34 dB |
| breath | cup_ring, eyes | [9113586280](https://create.roblox.com/store/asset/9113586280) | Breath Exhale 20 | ProSoundEffects | 0.02 s, 0.32 s long | -40 dB |
| breath | cup_ring, eyes | [9113586144](https://create.roblox.com/store/asset/9113586144) | Breath Exhale 17 | ProSoundEffects | 0.04 s, 0.56 s long | -41 dB |
| foot | aboard, step_wood, step_tin, step_wet, step_stone, step_grass, step_dirt, step_paper, count_hop, count_patter, count_run | [9114523345](https://create.roblox.com/store/asset/9114523345) | Foot Stomp 3 | ProSoundEffects | 0.00 s, 0.30 s long | -29 dB |
| foot | aboard, step_wood, step_tin, step_wet, step_stone, step_grass, step_dirt, step_paper, count_hop, count_patter, count_run | [9114523358](https://create.roblox.com/store/asset/9114523358) | Foot Stomp 4 | ProSoundEffects | 0.00 s, 0.30 s long | -28 dB |
| foot | aboard, step_wood, step_tin, step_wet, step_stone, step_grass, step_dirt, step_paper, count_hop, count_patter, count_run | [9114523161](https://create.roblox.com/store/asset/9114523161) | Foot Stomp 1 | ProSoundEffects | 0.00 s, 0.30 s long | -25 dB |
| foot | aboard, step_wood, step_tin, step_wet, step_stone, step_grass, step_dirt, step_paper, count_hop, count_patter, count_run | [9114523351](https://create.roblox.com/store/asset/9114523351) | Foot Stomp 2 | ProSoundEffects | 0.00 s, 0.30 s long | -30 dB |
| foot | aboard, step_wood, step_tin, step_wet, step_stone, step_grass, step_dirt, step_paper, count_hop, count_patter, count_run | [9114523636](https://create.roblox.com/store/asset/9114523636) | Foot Stomp 5 | ProSoundEffects | 0.00 s, 0.30 s long | -23 dB |
| plank | aboard, step_wood | [9120910993](https://create.roblox.com/store/asset/9120910993) | Wood Impacts 1X2 Planks Hitting Floor 12 | ProSoundEffects | 0.00 s, 0.30 s long | -24 dB |
| plank | aboard, step_wood | [9120910010](https://create.roblox.com/store/asset/9120910010) | Wood Impacts 1X2 Planks Hitting Floor 3 | ProSoundEffects | 0.00 s, 0.30 s long | -23 dB |
| plank | aboard, step_wood | [9120910658](https://create.roblox.com/store/asset/9120910658) | Wood Impacts 1X2 Planks Hitting Floor 7 | ProSoundEffects | 0.00 s, 0.30 s long | -23 dB |
| plank | aboard, step_wood | [9120911163](https://create.roblox.com/store/asset/9120911163) | Wood Impacts 1X2 Planks Hitting Floor 15 | ProSoundEffects | 0.00 s, 0.30 s long | -22 dB |
| puddle | step_wet | [9117942768](https://create.roblox.com/store/asset/9117942768) | Puddle Impact Small Footsteps 1 | ProSoundEffects | 0.00 s, 0.22 s long | -33 dB |
| puddle | step_wet | [9117944976](https://create.roblox.com/store/asset/9117944976) | Puddle Splash 2 | ProSoundEffects | 0.00 s, 0.22 s long | -27 dB |
| dirt | step_stone, step_dirt | [9118687058](https://create.roblox.com/store/asset/9118687058) | Rocks Dirt Impacts In Ground 35 | ProSoundEffects | 0.00 s, 0.20 s long | -36 dB |
| dirt | step_stone, step_dirt | [9118688017](https://create.roblox.com/store/asset/9118688017) | Rocks Dirt Impacts In Ground 46 | ProSoundEffects | 0.00 s, 0.20 s long | -36 dB |
| dirt | step_stone, step_dirt | [9118686201](https://create.roblox.com/store/asset/9118686201) | Rocks Dirt Impacts In Ground 23 | ProSoundEffects | 0.02 s, 0.18 s long | -35 dB |
| leaves | step_grass, giant_step | [9116258239](https://create.roblox.com/store/asset/9116258239) | Leaves Slide 1 | ProSoundEffects | 2.10 s, 0.30 s long | -31 dB |
| leaves | step_grass, giant_step | [9116258239](https://create.roblox.com/store/asset/9116258239) | Leaves Slide 1 | ProSoundEffects | 5.10 s, 0.30 s long | -30 dB |
| leaves | step_grass, giant_step | [9116258239](https://create.roblox.com/store/asset/9116258239) | Leaves Slide 1 | ProSoundEffects | 8.30 s, 0.30 s long | -22 dB |
| whale | whale | [9113907064](https://create.roblox.com/store/asset/9113907064) | Contrabass Clarinet Simulated Whale Sounds 3 | ProSoundEffects | 1.15 s, 5.40 s long | -16 dB |
| growl | wiper, content | [9113907064](https://create.roblox.com/store/asset/9113907064) | Contrabass Clarinet Simulated Whale Sounds 3 | ProSoundEffects | 0.20 s, 0.95 s long | -22 dB |
| rope | rope_pull | [9118722583](https://create.roblox.com/store/asset/9118722583) | Rope Zuzz Moving Through Pulley System 1 | ProSoundEffects | 3.38 s, 1.00 s long | -40 dB |
| rope | rope_pull | [9118722583](https://create.roblox.com/store/asset/9118722583) | Rope Zuzz Moving Through Pulley System 1 | ProSoundEffects | 6.70 s, 1.00 s long | -43 dB |
| giant | bump, machine, giant_step, roof_step, count_birch, count_tag, page_turn | [9114080709](https://create.roblox.com/store/asset/9114080709) | Dinosaur Footsteps Boomy Thumps 16 | ProSoundEffects | 0.00 s, 1.60 s long | -29 dB |
| bookpage | page_rise, page_slide, page_cut | [9118835414](https://create.roblox.com/store/asset/9118835414) | Scrapbook Open And Turn Pages 2 | ProSoundEffects | 0.70 s, 0.55 s long | -22 dB |
| bookpage | page_rise, page_slide, page_cut | [9118835650](https://create.roblox.com/store/asset/9118835650) | Scrapbook Open And Turn Pages 6 | ProSoundEffects | 0.00 s, 0.65 s long | -32 dB |
| bookpage | page_rise, page_slide, page_cut | [9118835637](https://create.roblox.com/store/asset/9118835637) | Scrapbook Open And Turn Pages 5 | ProSoundEffects | 0.72 s, 0.50 s long | -22 dB |
| flutter | page_turn | [9117076537](https://create.roblox.com/store/asset/9117076537) | Newspaper Flutter 24 | ProSoundEffects | 0.20 s, 1.00 s long | -28 dB |
| flutter | page_turn | [9117078479](https://create.roblox.com/store/asset/9117078479) | Newspaper Flutter 41 | ProSoundEffects | 0.55 s, 1.70 s long | -25 dB |
| flutter | page_turn | [9117079088](https://create.roblox.com/store/asset/9117079088) | Newspaper Flutter Many Sheets Passing By 7 | ProSoundEffects | 0.20 s, 2.40 s long | -23 dB |
| sheetwind | page_turn | [9120771434](https://create.roblox.com/store/asset/9120771434) | Wing Flaps 23 | ProSoundEffects | 0.05 s, 1.30 s long | -12 dB |
| unfold | page_fold, page_rise, page_pop | [9125723912](https://create.roblox.com/store/asset/9125723912) | Paper Packet Handling Unfolding Crumpled She | ProSoundEffects | 0.10 s, 0.50 s long | -40 dB |
| unfold | page_fold, page_rise, page_pop | [9125723700](https://create.roblox.com/store/asset/9125723700) | Paper Packet Handling Unfolding Crumpled She | ProSoundEffects | 0.74 s, 0.35 s long | -38 dB |
| unfold | page_fold, page_rise, page_pop | [9125723700](https://create.roblox.com/store/asset/9125723700) | Paper Packet Handling Unfolding Crumpled She | ProSoundEffects | 1.68 s, 0.35 s long | -38 dB |
| unfold | page_fold, page_rise, page_pop | [9125723704](https://create.roblox.com/store/asset/9125723704) | Paper Packet Handling Unfolding Crumpled She | ProSoundEffects | 0.40 s, 0.22 s long | -35 dB |
| wad | page_crush | [9117088526](https://create.roblox.com/store/asset/9117088526) | Newspaper Wadding Into A Ball 16 | ProSoundEffects | 0.00 s, 1.30 s long | -36 dB |
| unroll | page_lift, page_slide | [9117231544](https://create.roblox.com/store/asset/9117231544) | Paper Scroll Unroll Handle 3 | ProSoundEffects | 0.08 s, 1.45 s long | -15 dB |
| card | count_owl, page_home, page_fold, page_rise, page_lift | [9113578018](https://create.roblox.com/store/asset/9113578018) | Box Slide Cardboard Rub 9 | ProSoundEffects | 0.05 s, 0.35 s long | -23 dB |
| card | count_owl, page_home, page_fold, page_rise, page_lift | [9113578018](https://create.roblox.com/store/asset/9113578018) | Box Slide Cardboard Rub 9 | ProSoundEffects | 0.55 s, 0.45 s long | -32 dB |
| card | count_owl, page_home, page_fold, page_rise, page_lift | [9113579415](https://create.roblox.com/store/asset/9113579415) | Box Slide Cardboard Rub 8 | ProSoundEffects | 0.00 s, 0.40 s long | -19 dB |
| card | count_owl, page_home, page_fold, page_rise, page_lift | [9113579530](https://create.roblox.com/store/asset/9113579530) | Box Slide Cardboard Rub 11 | ProSoundEffects | 0.00 s, 0.25 s long | -24 dB |
| card | count_owl, page_home, page_fold, page_rise, page_lift | [9113579530](https://create.roblox.com/store/asset/9113579530) | Box Slide Cardboard Rub 11 | ProSoundEffects | 0.85 s, 0.35 s long | -38 dB |
| windup | count_owl | [9117044099](https://create.roblox.com/store/asset/9117044099) | Music Box Winding Up 4 | ProSoundEffects | 0.32 s, 0.62 s long | -33 dB |
| windup | count_owl | [9117044349](https://create.roblox.com/store/asset/9117044349) | Music Box Winding Up 5 | ProSoundEffects | 0.05 s, 0.95 s long | -35 dB |
| shears | page_cut, page_wake, page_snip, page_crush | [9116221852](https://create.roblox.com/store/asset/9116221852) | Large Hedge Clipper 5 | ProSoundEffects | 0.06 s, 0.32 s long | -26 dB |
| shears | page_cut, page_wake, page_snip, page_crush | [9116221852](https://create.roblox.com/store/asset/9116221852) | Large Hedge Clipper 5 | ProSoundEffects | 0.78 s, 0.30 s long | -34 dB |
| shears | page_cut, page_wake, page_snip, page_crush | [9125570952](https://create.roblox.com/store/asset/9125570952) | Garden Shears Cutting Brush Ivy Leaves Snips | ProSoundEffects | 0.80 s, 0.18 s long | -10 dB |
| shears | page_cut, page_wake, page_snip, page_crush | [9125570952](https://create.roblox.com/store/asset/9125570952) | Garden Shears Cutting Brush Ivy Leaves Snips | ProSoundEffects | 1.02 s, 0.30 s long | -19 dB |
| shears | page_cut, page_wake, page_snip, page_crush | [9125571249](https://create.roblox.com/store/asset/9125571249) | Garden Shears Cutting Brush Ivy Leaves Snips | ProSoundEffects | 0.40 s, 0.25 s long | -26 dB |
| scissors | sold | [9118827069](https://create.roblox.com/store/asset/9118827069) | Scissors Snap 2 | ProSoundEffects | 0.46 s, 0.10 s long | -40 dB |
| twig | count_twig | [9119636756](https://create.roblox.com/store/asset/9119636756) | Stick Breaks 4 | ProSoundEffects | 0.44 s, 0.22 s long | -26 dB |
| twig | count_twig | [9119636647](https://create.roblox.com/store/asset/9119636647) | Stick Breaks 3 | ProSoundEffects | 0.80 s, 0.26 s long | -24 dB |
| twig | count_twig | [9119636602](https://create.roblox.com/store/asset/9119636602) | Stick Breaks 2 | ProSoundEffects | 0.80 s, 0.22 s long | -22 dB |
| twig | count_twig | [9119636602](https://create.roblox.com/store/asset/9119636602) | Stick Breaks 2 | ProSoundEffects | 1.14 s, 0.18 s long | -23 dB |
| twig | count_twig | [9119232904](https://create.roblox.com/store/asset/9119232904) | Small Branch Break Cracks Snaps 8 | ProSoundEffects | 0.22 s, 0.20 s long | -17 dB |
| twig | count_twig | [9119232605](https://create.roblox.com/store/asset/9119232605) | Small Branch Break Cracks Snaps 9 | ProSoundEffects | 0.40 s, 0.20 s long | -19 dB |
| twig | count_twig | [9120258724](https://create.roblox.com/store/asset/9120258724) | Tree Branches Breaking Snapping Cracking 1 | ProSoundEffects | 0.42 s, 0.20 s long | -17 dB |
| bough | count_birch, count_tag | [9125407481](https://create.roblox.com/store/asset/9125407481) | Bow Stretches Wood Creaking Ripping Tearing | ProSoundEffects | 0.21 s, 0.75 s long | -19 dB |
| bough | count_birch, count_tag | [9125407169](https://create.roblox.com/store/asset/9125407169) | Bow Stretches Wood Creaking Ripping Tearing | ProSoundEffects | 0.40 s, 0.76 s long | -17 dB |
| bough | count_birch, count_tag | [9125405369](https://create.roblox.com/store/asset/9125405369) | Bow Stretches Wood Creaking Ripping Tearing | ProSoundEffects | 0.22 s, 1.02 s long | -21 dB |
| bough | count_birch, count_tag | [9125406760](https://create.roblox.com/store/asset/9125406760) | Bow Stretches Wood Creaking Ripping Tearing | ProSoundEffects | 0.20 s, 0.64 s long | -25 dB |
| bough | count_birch, count_tag | [9120261928](https://create.roblox.com/store/asset/9120261928) | Tree Creak 1 | ProSoundEffects | 2.31 s, 0.21 s long | -27 dB |
| hedge | count_run, count_birch, count_ran, count_tag | [9114576220](https://create.roblox.com/store/asset/9114576220) | Giant Leaves 1 | ProSoundEffects | 0.24 s, 0.58 s long | -9 dB |
| hedge | count_run, count_birch, count_ran, count_tag | [9114518245](https://create.roblox.com/store/asset/9114518245) | Foliage Movement 3 | ProSoundEffects | 0.16 s, 0.94 s long | -13 dB |
| crayon | count_chalk | [9113781512](https://create.roblox.com/store/asset/9113781512) | Chalkboard 8 | ProSoundEffects | 0.00 s, 0.16 s long | -30 dB |
| crayon | count_chalk | [9113781512](https://create.roblox.com/store/asset/9113781512) | Chalkboard 8 | ProSoundEffects | 0.32 s, 0.15 s long | -32 dB |
| crayon | count_chalk | [9113781512](https://create.roblox.com/store/asset/9113781512) | Chalkboard 8 | ProSoundEffects | 1.08 s, 0.14 s long | -33 dB |
| crayon | count_chalk | [9113781512](https://create.roblox.com/store/asset/9113781512) | Chalkboard 8 | ProSoundEffects | 1.88 s, 0.16 s long | -30 dB |
| crayon | count_chalk | [9113781693](https://create.roblox.com/store/asset/9113781693) | Chalkboard 12 | ProSoundEffects | 0.00 s, 0.18 s long | -26 dB |
| coo | count_chalk, count_ran | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 0.76 s, 0.16 s long | -24 dB |
| coo | count_chalk, count_ran | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 2.18 s, 0.24 s long | -22 dB |
| coo | count_chalk, count_ran | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 3.74 s, 0.26 s long | -23 dB |
| coo | count_chalk, count_ran | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 4.76 s, 0.18 s long | -21 dB |
| coo | count_chalk, count_ran | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 5.44 s, 0.24 s long | -23 dB |
| coo | count_chalk, count_ran | [9113989459](https://create.roblox.com/store/asset/9113989459) | Creature Vocals 1 | ProSoundEffects | 6.36 s, 0.28 s long | -17 dB |
| owl | count_owl | [9117181543](https://create.roblox.com/store/asset/9117181543) | Owl Hooting Reverberant Dry Several 5 | ProSoundEffects | 1.00 s, 1.90 s long | -26 dB |
| owl | count_owl | [9117181321](https://create.roblox.com/store/asset/9117181321) | Owl Hooting Reverberant Dry Several 4 | ProSoundEffects | 0.28 s, 1.88 s long | -27 dB |
| owl | count_owl | [9117181540](https://create.roblox.com/store/asset/9117181540) | Owl Hooting Reverberant Several 1 | ProSoundEffects | 0.20 s, 1.90 s long | -19 dB |
| swing | count_owl | [9118709226](https://create.roblox.com/store/asset/9118709226) | Rope 1 | ProSoundEffects | 0.04 s, 0.96 s long | -20 dB |
| pat | count_hop | [9119313203](https://create.roblox.com/store/asset/9119313203) | Snowballs Hit Leather Coat Back 5 | ProSoundEffects | 0.18 s, 0.16 s long | -10 dB |
| pat | count_hop | [9119312904](https://create.roblox.com/store/asset/9119312904) | Snowballs Hit Leather Coat Back 3 | ProSoundEffects | 0.32 s, 0.14 s long | -11 dB |
| pat | count_hop | [9120271740](https://create.roblox.com/store/asset/9120271740) | Truck Seat Impacts 2 | ProSoundEffects | 0.00 s, 0.17 s long | -8 dB |
| pat | count_hop | [9120271740](https://create.roblox.com/store/asset/9120271740) | Truck Seat Impacts 2 | ProSoundEffects | 0.28 s, 0.13 s long | -15 dB |
| motor | all the time, by itself | [9112919271](https://create.roblox.com/store/asset/9112919271) | 1934 Rolls- Royce 1 | ProSoundEffects | 2.00 to 44.00 s, again and again | -25 dB |
| exhaust | all the time, by itself | [9112919458](https://create.roblox.com/store/asset/9112919458) | 1934 Rolls- Royce 1 | ProSoundEffects | 2.00 to 44.00 s, again and again | -29 dB |
| wheels | all the time, by itself | [9112886486](https://create.roblox.com/store/asset/9112886486) | Tire Constant 2 | ProSoundEffects | 0.00 to 32.00 s, again and again | -16 dB |
| rattle | all the time, by itself | [9112889536](https://create.roblox.com/store/asset/9112889536) | Truck Rattles 1 | ProSoundEffects | 0.00 to 41.00 s, again and again | -24 dB |
| windows | all the time, by itself | [9120766393](https://create.roblox.com/store/asset/9120766393) | Window Rattle 23 | ProSoundEffects | 5.20 to 11.20 s, again and again | -43 dB |
| rainroof | all the time, by itself | [9118033647](https://create.roblox.com/store/asset/9118033647) | Rain On Vehicle Roof Interior 1 | ProSoundEffects | 2.00 to 24.00 s, again and again | -35 dB |
| rainground | all the time, by itself | [9112877184](https://create.roblox.com/store/asset/9112877184) | Splatty Rain 2 | ProSoundEffects | 0.00 to 48.00 s, again and again | -40 dB |
| wind | all the time, by itself | [9113203785](https://create.roblox.com/store/asset/9113203785) | Attic Wind Whistley Cold Hollow 1 | ProSoundEffects | 3.00 to 92.00 s, again and again | -40 dB |
| sea | all the time, by itself | [9120571364](https://create.roblox.com/store/asset/9120571364) | Water Lap Deep Glugs 2 | ProSoundEffects | 2.00 to 56.00 s, again and again | -35 dB |
| fields | all the time, by itself | [9116258071](https://create.roblox.com/store/asset/9116258071) | Leaves Rustle Wind Blowing Through Trees 1 | ProSoundEffects | 0.50 to 74.00 s, again and again | -51 dB |
| crickets | all the time, by itself | [9112764558](https://create.roblox.com/store/asset/9112764558) | Crickets Night 2 | ProSoundEffects | 0.00 to 36.00 s, again and again | -50 dB |
| gusts | all the time, by itself | [9114057104](https://create.roblox.com/store/asset/9114057104) | Desert Wind Whistley Light Gusts 1 | ProSoundEffects | 1.00 to 36.00 s, again and again | -50 dB |
| hall | all the time, by itself | [9125446543](https://create.roblox.com/store/asset/9125446543) | Command Room Tone Deep Air Conditioning Hum | ProSoundEffects | 1.00 to 17.00 s, again and again | -28 dB |
| wipers | all the time, by itself | [9112906343](https://create.roblox.com/store/asset/9112906343) | Windshield Wipers 1 | ProSoundEffects | 0.00 to 27.00 s, again and again | -29 dB |
| radio | all the time, by itself | [9042685268](https://create.roblox.com/store/asset/9042685268) | Old Johanna - Piano Only | APMOfficial | 0.00 to 129.00 s, again and again | -14 dB |
| bed | all the time, by itself | [9039580127](https://create.roblox.com/store/asset/9039580127) | Isle of the Oaks (c) | APMOfficial | 0.00 to 231.00 s, again and again | -26 dB |
