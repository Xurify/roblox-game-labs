# Copy for The Bus Game

Every word a player reads or hears in The Bus Game. Matches `design.md`, `story.md`, and `dangers.md` (endless flooded town, five-trip stages, mechanic workshop, and dangers).

Word rules used throughout:
- Speech bubbles (kids, fish kids, aliens, families, talking dangers): at most 8 words.
- Radio lines (dispatcher) and mechanic lines: at most 14 words, at most 2 lines in a row.
- Run photograph captions: at most 4 words.
- Alien family photograph captions: at most 5 words.
- Signs and buttons: plain verbs, sentence case, `"no text"` where a picture is enough.

---

## 1. Screen words

### Title, lobby, and crew

| id | who | when | line |
|---|---|---|---|
| ui_title | screen | title screen | The Bus Game |
| ui_play | button | title screen, start | Drive |
| ui_stage_btn | button | title screen, start from reached stage | Pick stage |
| ui_wait_title | screen | waiting in workshop for friends | Waiting for crew |
| ui_wait_hint | screen | waiting in workshop | Friends can join at any stop. |
| ui_wait_ready | button | ready up in workshop | Sit in bus |
| ui_wait_solo | button | start without waiting | Drive alone |
| ui_crew_title | screen | picking crew animal in workshop | Pick your animal |
| ui_crew_bear | label | crew picker | Bear |
| ui_crew_goose | label | crew picker | Goose |
| ui_crew_toad | label | crew picker | Toad |
| ui_crew_badger | label | crew picker | Badger |
| ui_crew_goat | label | crew picker | Goat |
| ui_crew_stripe | label | picking coat stripe colour | Coat stripe |
| ui_crew_swatch | button | colour swatches | no text |
| ui_crew_confirm | button | confirm animal and stripe | Put on coat |

### Starting again from a stage

| id | who | when | line |
|---|---|---|---|
| ui_stg_title | screen | choosing starting stage | Start from a stage |
| ui_stg_1 | button | stage 1 unlocked | Trip 1: Dry town |
| ui_stg_6 | button | stage 2 unlocked | Trip 6: Boat |
| ui_stg_11 | button | stage 3 unlocked | Trip 11: Under water |
| ui_stg_16 | button | stage 4 unlocked | Trip 16: In the air |
| ui_stg_21 | button | stage 5 unlocked | Trip 21: Twists |
| ui_stg_lock | label | locked stage | Reach Trip {n} |

### Bus cards

| id | who | when | line |
|---|---|---|---|
| ui_card_name | label | field on bus card | Name |
| ui_card_kind | label | field on bus card | Kind |
| ui_card_home | label | field on bus card | Home |
| ui_card_stop | label | field on bus card | Stop |
| ui_card_trip | label | field on bus card | Trip |
| ui_card_photo | graphic | photo on bus card | no text |
| ui_card_stamp | graphic | school stamp on bus card | no text |

### Lead on the storm, storm minute, and choosing a road

| id | who | when | line |
|---|---|---|---|
| hud_lead | label | route bar above windscreen | Lead |
| hud_lead_up | popup | good work adds lead | +{n}s lead |
| hud_lead_down | popup | mistake costs lead | -{n}s lead |
| hud_lead_low | warning | storm cloud close behind | Storm close |
| hud_in_storm | banner | storm catches bus | Inside the storm |
| hud_break_out | timer | 60-second escape window | Break out: {n}s |
| hud_broke_free | banner | escaped storm cloud | Out of the storm |
| road_title | sign | two exits out of workshop | Pick a road |
| road_easy | sign | left exit, calmer route | Calmer road |
| road_pay | sign | right exit, pays more | Higher pay |
| road_twist | sign | workshop door twist picture | no text |

### Action prompts

| id | who | when | line |
|---|---|---|---|
| act_drive | prompt | standing by wheel | Drive |
| act_leave_wheel | prompt | seated at wheel | Stand up |
| act_door_open | prompt | bus door closed | Open door |
| act_door_close | prompt | bus door open | Close door |
| act_card_accept | prompt | checking card at door | Let on |
| act_card_stop | prompt | checking card at door | Stop |
| act_point | prompt | pointing at object or kid | no text |
| act_suspect | prompt | placing question mark | no text |
| act_grab | prompt | grabbing a suspect | Grab |
| act_box | prompt | holding caught alien by box | Put in box |
| act_sorry | prompt | wrongly accused kid | Say sorry |
| act_blanket_take | prompt | blanket shelf | no text |
| act_blanket_give | prompt | holding blanket by cold kid | Tuck in |
| act_cocoa_pour | prompt | cocoa machine | Pour cocoa |
| act_cocoa_give | prompt | holding cocoa by kid | no text |
| act_coffee | prompt | coffee pot | no text |
| act_sit_comfort | prompt | empty seat beside scared kid | Sit beside |
| act_night_light | prompt | dashboard switch | Night light |
| act_bag_give | prompt | holding paper bag by sick kid | no text |
| act_mop | prompt | mess or wet prints on floor | no text |
| act_break_fight | prompt | two fighting kids | Take paw |
| act_move_seat | prompt | empty seat while holding kid | Sit here |
| act_wake | prompt | sleeping kid at their stop | Wake up |
| act_bowl_fill | prompt | dry fish kid | Fill bowl |
| act_kid_off | prompt | at kid's home stop | Let off |
| act_horn | prompt | horn button on wheel | no text |
| act_curtain | prompt | bus window curtain | Draw curtain |
| act_shush | prompt | kid during Substitute | Shush |
| act_free_det | prompt | kid in back-row detention | Free kid |
| act_exting | prompt | fire extinguisher | Spray |
| act_lights_off | prompt | master light switch | Lights off |
| act_lights_on | prompt | master light switch | Lights on |
| act_broom | prompt | broom by hull arms | Tickle |
| act_duck | prompt | crouch below window sill | Duck |
| act_relight | prompt | unlit ceiling lamp | Relight lamp |
| act_logbook | prompt | driver's log book | Open log |
| act_saw | prompt | fallen tree, holding saw | Saw |
| act_jack | prompt | flat tyre | Lift bus |
| act_wheel | prompt | flat tyre | Swap wheel |
| act_mud_push | prompt | bus stuck in mud | Push |
| act_plank | prompt | mud or hole in bridge | Lay plank |
| act_geese | prompt | bread by geese on road | Toss bread |
| act_water_bonnet | prompt | bucket by steaming bonnet | Cool engine |
| act_storm_pull | prompt | kid outside during storm | Pull in |
| act_rope_pull | prompt | crew member left outside | Pull rope |
| act_window_shut | prompt | open window | Shut window |
| act_lever_boat | prompt | boat lever | Floats |
| act_lever_sub | prompt | submarine lever | Dive |
| act_lever_wings | prompt | wings lever | Wings |
| act_cork | prompt | leak in boat or sub | no text |
| act_pump | prompt | water pump in sub | Pump |
| act_periscope | prompt | periscope in sub | Look out |
| act_back_lock | prompt | submarine back lock | Open lock |
| act_part_carry | prompt | bought part in workshop | Carry |
| act_part_bolt | prompt | chalk outline on bus | Bolt on |
| act_crane | prompt | solo lift crane in workshop | Use crane |
| act_sit_depart | prompt | bus seat in workshop | Sit to leave |

### End of trip and end of run

| id | who | when | line |
|---|---|---|---|
| ui_trip_done | screen | ticket at workshop | Trip {n} done |
| ui_trip_home | label | ticket count | Kids home |
| ui_trip_lead | label | lead carried to next trip | Lead kept |
| ui_trip_coins | label | coins earned on trip | Coins |
| ui_trip_missed | label | section above alien family photos | Missed |
| ui_run_over | screen | storm or dark bus ended run | Run over |
| ui_run_storm | label | ended by storm minute | Caught by the storm |
| ui_run_lamps | label | ended by ten lamps out | All lamps went out |
| ui_run_reached | label | main score on run board | Trip {n} |
| ui_run_kids | label | under Trip {n} on run board | {n} kids home |
| ui_run_best | label | record | Best: Trip {n} |
| ui_run_badge | label | badge at trips 10, 25, 50, 100 | Trip {n} badge |
| ui_run_again | button | start again from a stage | Pick stage |
| ui_run_shop | button | return to workshop | Workshop |

### Workshop parts

| id | who | when | line |
|---|---|---|---|
| shop_title | sign | workshop wall | Workshop |
| shop_small | sign | one-trip shelf | Next trip only |
| shop_big | sign | permanent parts wall | For the bus |
| shop_spare | item | small shelf, one trip | Spare wheel |
| shop_thermos | item | small shelf, one trip | Thermos |
| shop_bread | item | small shelf, one trip | Bread for geese |
| shop_bell | item | small shelf, one trip | Desk bell |
| shop_seats | item | big part, permanent | Extra seats |
| shop_door | item | big part, permanent | Wide door |
| shop_cocoa2 | item | big part, permanent | Two-tap cocoa |
| shop_winch | item | big part, permanent | Winch |
| shop_lamps | item | big part, permanent | Brighter lamps |
| shop_paint | item | big part, permanent | Paint |
| shop_curtains | item | big part, permanent | Curtains |
| shop_horns | item | big part, permanent | Horns |
| shop_stairs | item | big part, piece 1 of upper deck | Stairs |
| shop_floor2 | item | big part, piece 2 of upper deck | Second floor |
| shop_sheet | label | covered part for next stage | Next stage |
| shop_buy | button | price tag on part | Buy |
| shop_owned | label | already on bus | On bus |
| shop_no_coins | label | cannot afford part | Need {n} more coins |

### Settings, pause, leaving, connection, saving

| id | who | when | line |
|---|---|---|---|
| set_title | screen | settings menu | Settings |
| set_sound | slider | sound volume | Sound |
| set_music | slider | music volume | Music |
| set_voices | slider | kid voice sounds | Kid voices |
| set_bubbles | toggle | ON state | Show speech bubbles |
| set_radio_cap | toggle | ON state | Show radio captions |
| set_look | slider | camera turn speed | Look speed |
| set_close | button | close settings | Close |
| pause_title | screen | pause menu | Paused |
| pause_resume | button | return to bus | Resume |
| pause_settings | button | open settings | Settings |
| pause_leave | button | leave current run | Leave bus |
| leave_title | dialog | confirm leaving run | Leave this run? |
| leave_body | dialog | confirm leaving run | Your coins and progress stay safe. Friends can keep driving without you. |
| leave_confirm | button | confirm leaving | Leave bus |
| leave_cancel | button | cancel leaving | Stay |
| conn_title | screen | network drop | Connection lost |
| conn_body | screen | trying to reconnect | Trying to rejoin the bus. |
| conn_retry | button | reconnect failed | Try again |
| conn_exit | button | give up reconnecting | Back to title |
| save_title | dialog | save request failed | Could not save |
| save_body | dialog | save request failed | Check your connection and try again. Your bus parts are safe. |
| save_retry | button | retry saving | Try again |
| save_continue | button | keep playing without save | Keep driving |

---

## 2. Names

### Town staff and small-story characters

| id | who | when | line |
|---|---|---|---|
| chr_disp | dispatcher | old hound at the bus office radio | Marge Novak |
| chr_mech | mechanic | old tortoise running the workshop | Lou Carter |
| chr_teacher | teacher | owl who teaches at Oak School (Story 3) | Mrs. Helen Park |
| chr_mole | caretaker | old mole at Lantern House door | Albert Doyle |
| chr_alien_story | alien | worst-disguise alien, crooked tape badge (Story 1) | Kevin |
| chr_hare_story | hare kid | Lantern House hare from Rain Shelter (Story 2) | Ira |
| chr_moth_story | moth kid | Lantern House moth from Rain Shelter (Story 2) | Tessa |
| chr_fish_story | goldfish kid | Old Bakery kitchen kid who never saw dry land (Story 4) | Rory |

### 14 places and stops (one small town, flooding higher every storm)

| id | who | when | line |
|---|---|---|---|
| plc_01 | stop | hilltop school pickup | Oak School |
| plc_02 | stop | Trip 1 first stop in the rain | Rain Shelter |
| plc_03 | stop | home for many kids, upper lane | Lantern House |
| plc_04 | stop | town edge shop, floats when flooded | Bus Workshop |
| plc_05 | stop | steep street of clapboard houses | Cedar Lane |
| plc_06 | stop | sharp curve by the flour mill | Mill Bend |
| plc_07 | stop | red row houses near the old kiln | Brick Yard |
| plc_08 | stop | high lane past the orchard | Apple Hill |
| plc_09 | place | end of storm wave | Covered Bridge |
| plc_10 | stop | corner house with big brick oven | Old Bakery |
| plc_11 | stop | narrow lane down by the water | River Steps |
| plc_12 | stop | square beside the stone clock | Bell Tower |
| plc_13 | stop | low stone arch at town edge | North Gate |
| plc_14 | stop | wooden dock where road meets water | West Pier |

### 12 families

| id | who | when | line |
|---|---|---|---|
| fam_01 | hare family | Cedar Lane | Nolan family |
| fam_02 | hedgehog family | Apple Hill | Bates family |
| fam_03 | cat family | Mill Bend | Dunn family |
| fam_04 | mouse family | Brick Yard | Sato family |
| fam_05 | owl family | Cedar Lane | Pryor family |
| fam_06 | moth family | Brick Yard | Gomez family |
| fam_07 | duckling family | West Pier | Tanner family |
| fam_08 | frog family | North Gate | Okafor family |
| fam_09 | duckling family | Apple Hill | Linden family |
| fam_10 | goldfish family | Old Bakery (moved into flooded kitchen) | Varga family |
| fam_11 | pufferfish family | River Steps (moved into flooded kitchen) | Mercer family |
| fam_12 | seahorse family | Bell Tower (moved into flooded ground floor) | Hollis family |

### 40 kids

| id | who | when | line |
|---|---|---|---|
| kid_01 | hare | Lantern House (Story 2) | Ira |
| kid_02 | moth | Lantern House (Story 2) | Tessa |
| kid_03 | hedgehog | Lantern House | Bruno |
| kid_04 | mouse | Lantern House | Kiki |
| kid_05 | owl | Lantern House | Nora |
| kid_06 | cat | Lantern House | Jude |
| kid_07 | frog | Lantern House | Paco |
| kid_08 | duckling | Lantern House | Arlo |
| kid_09 | hare | Nolan family, Cedar Lane | Dean |
| kid_10 | hare | Nolan family, Cedar Lane | Elsa |
| kid_11 | hare | Nolan family, Cedar Lane | Otis |
| kid_12 | hedgehog | Bates family, Apple Hill | Mina |
| kid_13 | hedgehog | Bates family, Apple Hill | Toby |
| kid_14 | hedgehog | Bates family, Apple Hill | Vera |
| kid_15 | cat | Dunn family, Mill Bend | Leo |
| kid_16 | cat | Dunn family, Mill Bend | Anya |
| kid_17 | cat | Dunn family, Mill Bend | Hugo |
| kid_18 | mouse | Sato family, Brick Yard | Emi |
| kid_19 | mouse | Sato family, Brick Yard | Ren |
| kid_20 | mouse | Sato family, Brick Yard | Yuki |
| kid_21 | owl | Pryor family, Cedar Lane | Ada |
| kid_22 | owl | Pryor family, Cedar Lane | Gabe |
| kid_23 | moth | Gomez family, Brick Yard | Nico |
| kid_24 | moth | Gomez family, Brick Yard | Lola |
| kid_25 | moth | Gomez family, Brick Yard | Rafi |
| kid_26 | duckling | Tanner family, West Pier | Faye |
| kid_27 | duckling | Tanner family, West Pier | Sam |
| kid_28 | duckling | Tanner family, West Pier | Cleo |
| kid_29 | frog | Okafor family, North Gate | Tunde |
| kid_30 | frog | Okafor family, North Gate | Zara |
| kid_31 | frog | Okafor family, North Gate | Kofi |
| kid_32 | duckling | Linden family, Apple Hill | Milo |
| kid_33 | duckling | Linden family, Apple Hill | Sora |
| kid_34 | goldfish | Varga family, Old Bakery (Story 4) | Rory |
| kid_35 | goldfish | Varga family, Old Bakery | Bela |
| kid_36 | goldfish | Varga family, Old Bakery | Jana |
| kid_37 | pufferfish | Mercer family, River Steps | Otto |
| kid_38 | pufferfish | Mercer family, River Steps | Inez |
| kid_39 | seahorse | Hollis family, Bell Tower | Dina |
| kid_40 | seahorse | Hollis family, Bell Tower | Caleb |

---

## 3. Kids (and flooded-town stops)

### Getting on (8)

| id | who | when | line |
|---|---|---|---|
| k_on_01 | kid | boarding the bus | I lost a tooth during lunch. |
| k_on_02 | kid | boarding the bus | Don't step on my bag, eggs inside. |
| k_on_03 | kid | boarding the bus | Dad packed two spoons and no fork. |
| k_on_04 | kid | boarding the bus | I sat in glue during art. |
| k_on_05 | kid | boarding the bus | Look, I drew a truck on myself. |
| k_on_06 | kid | boarding the bus | I found this bolt by the gate. |
| k_on_07 | kid | boarding the bus | Today is my sister's half birthday. |
| k_on_08 | kid | boarding the bus | My shoe came untied on the steps. |

### Cold (8)

| id | who | when | line |
|---|---|---|---|
| k_cold_01 | kid | cold, wants blanket | My ears feel like cold spoons. |
| k_cold_02 | kid | cold, wants blanket | My sneeze just made a little cloud. |
| k_cold_03 | kid | cold, wants blanket | My fingers will not bend right. |
| k_cold_04 | kid | cold, wants blanket | Mom made me wear the thin coat. |
| k_cold_05 | kid | cold, wants blanket | My nose is colder than the glass. |
| k_cold_06 | kid | cold, wants blanket | Somebody left the back window cracked. |
| k_cold_07 | kid | cold, wants blanket | My mittens are wet from the inside. |
| k_cold_08 | kid | cold, wants blanket | My teeth are clicking by themselves. |

### Tired or thirsty (8)

| id | who | when | line |
|---|---|---|---|
| k_thirst_01 | kid | thirsty, wants cocoa | My tongue feels like a dry sponge. |
| k_thirst_02 | kid | tired, wants cocoa | We ran six laps in gym. |
| k_thirst_03 | kid | thirsty, wants cocoa | Is the cocoa machine still warm? |
| k_thirst_04 | kid | thirsty, wants cocoa | I drank all my water before math. |
| k_thirst_05 | kid | tired, wants cocoa | My eyelids keep closing by themselves. |
| k_thirst_06 | kid | thirsty, wants cocoa | Can I have cocoa without the foam? |
| k_thirst_07 | kid | tired, wants cocoa | My knees stopped working after recess. |
| k_thirst_08 | kid | thirsty, wants cocoa | I left my bottle on the bench. |

### Scared of thunder (8)

| id | who | when | line |
|---|---|---|---|
| k_scare_01 | kid | thunder cracks | That one shook my whole seat. |
| k_scare_02 | kid | thunder cracks | I only counted three seconds that time. |
| k_scare_03 | kid | thunder cracks | Can you turn the small light on? |
| k_scare_04 | kid | thunder cracks | Wait, sit right here a minute. |
| k_scare_05 | kid | thunder cracks | Thunder made my teeth bump together. |
| k_scare_06 | kid | thunder cracks | The sky turned the wrong green. |
| k_scare_07 | kid | thunder cracks | Did the big tree just lean over? |
| k_scare_08 | kid | thunder cracks | Did lightning just hit our roof? |

### Sick from the bends (8)

| id | who | when | line |
|---|---|---|---|
| k_sick_01 | kid | sharp turn, motion sick | Why does this road have seventeen bends? |
| k_sick_02 | kid | sharp turn, motion sick | My lunch is coming back up. |
| k_sick_03 | kid | sharp turn, motion sick | The fence posts are making me dizzy. |
| k_sick_04 | kid | sharp turn, motion sick | I should not have eaten three pears. |
| k_sick_05 | kid | sharp turn, motion sick | My head feels like a washing machine. |
| k_sick_06 | kid | sharp turn, motion sick | Do you have a paper bag? |
| k_sick_07 | kid | sharp turn, motion sick | I read my book on the curve. |
| k_sick_08 | kid | sharp turn, motion sick | Tell the driver to go straight. |

### Fighting (8 pairs)

| id | who | when | line |
|---|---|---|---|
| k_fgt_01a | kid A | arguing on bus | He is looking out my window. |
| k_fgt_01b | kid B | replying to kid A | The outside belongs to everybody. |
| k_fgt_02a | kid A | arguing on bus | She breathed on my cheese sandwich. |
| k_fgt_02b | kid B | replying to kid A | I have to breathe somewhere. |
| k_fgt_03a | kid A | arguing on bus | Your elbow is past the seam. |
| k_fgt_03b | kid B | replying to kid A | My elbow is not even touching you. |
| k_fgt_04a | kid A | arguing on bus | Give back my shiny rock! |
| k_fgt_04b | kid B | replying to kid A | I saw it first in the dirt. |
| k_fgt_05a | kid A | arguing on bus | Stop humming that one note. |
| k_fgt_05b | kid B | replying to kid A | I am practicing for choir. |
| k_fgt_06a | kid A | arguing on bus | His tail is in my lap. |
| k_fgt_06b | kid B | replying to kid A | Move your lap then. |
| k_fgt_07a | kid A | arguing on bus | You stepped on my clean shoe. |
| k_fgt_07b | kid B | replying to kid A | Your shoe was in the aisle. |
| k_fgt_08a | kid A | arguing on bus | She said frogs are wet rocks. |
| k_fgt_08b | kid B | replying to kid A | I said they sit like rocks. |

### Talking on a quiet stretch (20)

| id | who | when | line |
|---|---|---|---|
| k_chat_01 | kid | quiet road | My uncle owns four hundred bricks. |
| k_chat_02 | kid | quiet road | Ants do not have knees, I think. |
| k_chat_03 | kid | quiet road | If you swallow a seed, nothing grows. |
| k_chat_04 | kid | quiet road | My grandma can open jars with elbows. |
| k_chat_05 | kid | quiet road | Rain smells different on brick than mud. |
| k_chat_06 | kid | quiet road | I saw a worm with two heads. |
| k_chat_07 | kid | quiet road | We are having red soup tonight. |
| k_chat_08 | kid | quiet road | My brother can whistle with grass. |
| k_chat_09 | kid | quiet road | Pigeons never look both ways. |
| k_chat_10 | kid | quiet road | I can hold my breath for fourteen. |
| k_chat_11 | kid | quiet road | Grandma keeps buttons in a cookie tin. |
| k_chat_12 | kid | quiet road | A cloud weighs more than a tractor. |
| k_chat_13 | kid | quiet road | I learned to tie a knot backwards. |
| k_chat_14 | kid | quiet road | Why do buses have so many rivets? |
| k_chat_15 | kid | quiet road | Our kitchen sink makes a frog noise. |
| k_chat_16 | kid | quiet road | I am seven and three quarters. |
| k_chat_17 | kid | quiet road | My little brother sleeps in the laundry basket. |
| k_chat_18 | kid | quiet road | I traded my cheese for two grapes. |
| k_chat_19 | kid | quiet road | When I grow up I want keys. |
| k_chat_20 | kid | quiet road | My dad's truck has three rusty pedals. |

### Arriving home (8)

| id | who | when | line |
|---|---|---|---|
| k_home_01 | kid | bus stops at their house | That is my dad on the porch. |
| k_home_02 | kid | bus stops at their house | Wait, my coat zipper is stuck. |
| k_home_03 | kid | bus stops at their house | I smell onions, it is stew night. |
| k_home_04 | kid | bus stops at their house | Hey, our gate is blue now. |
| k_home_05 | kid | bus stops at their house | Bye, do not lose my drawing. |
| k_home_06 | kid | bus stops at their house | Our front step still squeaks on left. |
| k_home_07 | kid | bus stops at their house | Mom is waving with a wooden spoon. |
| k_home_08 | kid | bus stops at their house | See you next trip, save my seat. |

### Wrongly accused of being an alien (8)

| id | who | when | line |
|---|---|---|---|
| k_acc_01 | kid | crew grabbed a real kid | Excuse me, I have two eyes. |
| k_acc_02 | kid | crew grabbed a real kid | I live on Cedar Lane, ask Mom. |
| k_acc_03 | kid | crew grabbed a real kid | Hey, stop poking my ears! |
| k_acc_04 | kid | crew grabbed a real kid | Check my shoes, real mud on both. |
| k_acc_05 | kid | crew grabbed a real kid | I am telling Mom you grabbed me. |
| k_acc_06 | kid | crew grabbed a real kid | That is my real nose, let go. |
| k_acc_07 | kid | crew grabbed a real kid | Now you owe me free cocoa. |
| k_acc_08 | kid | crew grabbed a real kid | My mom laminated that card herself. |

### Pulled in from the storm (8)

| id | who | when | line |
|---|---|---|---|
| k_stm_01 | kid | pulled aboard during storm wave | My umbrella turned inside out! |
| k_stm_02 | kid | pulled aboard during storm wave | I almost lost my left boot. |
| k_stm_03 | kid | pulled aboard during storm wave | A whole bucket flew past my head! |
| k_stm_04 | kid | pulled aboard during storm wave | My math sheet turned into wet soup. |
| k_stm_05 | kid | pulled aboard during storm wave | The wind tried to steal my hat. |
| k_stm_06 | kid | pulled aboard during storm wave | I was holding onto the mailbox. |
| k_stm_07 | kid | pulled aboard during storm wave | My socks are making squish sounds. |
| k_stm_08 | kid | pulled aboard during storm wave | Wait, did my lunchbox get in? |

### First time on water (8)

| id | who | when | line |
|---|---|---|---|
| k_wat_01 | kid | bus floats across river, Trip 3 | Where did the bridge go? |
| k_wat_02 | kid | bus floats across river, Trip 3 | The wheels folded right up! |
| k_wat_03 | kid | bus floats across river, Trip 3 | We are driving past our hedge! |
| k_wat_04 | kid | bus floats across river, Trip 3 | A duck just swam past my window. |
| k_wat_05 | kid | bus floats across river, Trip 3 | Is the floor supposed to tilt? |
| k_wat_06 | kid | bus floats across river, Trip 3 | My crayon rolled down the aisle. |
| k_wat_07 | kid | bus floats across river, Trip 3 | Does the bus have a boat name? |
| k_wat_08 | kid | bus floats across river, Trip 3 | Our bus is leaving a white tail. |

### First time under water (8)

| id | who | when | line |
|---|---|---|---|
| k_sub_01 | kid | bus dives, Trip 11 | Shut the windows, shut the windows! |
| k_sub_02 | kid | bus dives, Trip 11 | A snail is stuck to the headlight. |
| k_sub_03 | kid | bus dives, Trip 11 | A crab is on the windshield. |
| k_sub_04 | kid | bus dives, Trip 11 | Are school buses allowed down here? |
| k_sub_05 | kid | bus dives, Trip 11 | The bubbles go past like snow. |
| k_sub_06 | kid | bus dives, Trip 11 | My ears popped twice. |
| k_sub_07 | kid | bus dives, Trip 11 | There is our front door down there. |
| k_sub_08 | kid | bus dives, Trip 11 | A goldfish is in our kitchen. |

### Kids noticing their town is under water and taking it as normal (10)

| id | who | when | line |
|---|---|---|---|
| k_fld_01 | kid | flooded town, Trips 6-15 | Look, a carp lives in our mailbox. |
| k_fld_02 | kid | flooded town, Trips 6-15 | My bike is still locked down there. |
| k_fld_03 | kid | flooded town, Trips 6-15 | Hey, we can jump straight off roofs. |
| k_fld_04 | kid | flooded town, Trips 6-15 | That stop sign only shows two letters. |
| k_fld_05 | kid | flooded town, Trips 6-15 | I dropped my ruler near the bakery. |
| k_fld_06 | kid | flooded town, Trips 6-15 | Mom hung the wash on the chimney. |
| k_fld_07 | kid | flooded town, Trips 6-15 | Our porch swing is a reef now. |
| k_fld_08 | kid | flooded town, Trips 6-15 | Good, no mowing the grass this summer. |
| k_fld_09 | kid | flooded town, Trips 6-15 | That eel took my old rubber ball. |
| k_fld_10 | kid | flooded town, Trips 6-15 | Dad rows to the corner store now. |

### Families at an upstairs window (6)

| id | who | when | line |
|---|---|---|---|
| fam_up_01 | parent | boat at upstairs window, Trips 6-10 | Hold the boat steady, soup is hot. |
| fam_up_02 | parent | boat at upstairs window, Trips 6-10 | Climb through the bedroom window, boots off. |
| fam_up_03 | parent | boat at upstairs window, Trips 6-10 | Mind the window box, I planted herbs. |
| fam_up_04 | parent | boat at upstairs window, Trips 6-10 | Toss the bag up first, thank you. |
| fam_up_05 | parent | boat at upstairs window, Trips 6-10 | Watch the gutter, it wobbles when bumped. |
| fam_up_06 | parent | boat at upstairs window, Trips 6-10 | Pull right under the curtains, stew's ready. |

### Fish families who moved into somebody's kitchen (6)

| id | who | when | line |
|---|---|---|---|
| fam_fsh_01 | fish parent | flooded front door, Trips 11-15 | Come in, the sink makes nice bubbles. |
| fam_fsh_02 | fish parent | flooded front door, Trips 11-15 | We keep our kelp in the oven. |
| fam_fsh_03 | fish parent | flooded front door, Trips 11-15 | Nice kitchen, the fridge blocks cold currents. |
| fam_fsh_04 | fish parent | flooded front door, Trips 11-15 | Look, the land folks left us spoons. |
| fam_fsh_05 | fish parent | flooded front door, Trips 11-15 | Shut the door, eels keep drifting in. |
| fam_fsh_06 | fish parent | flooded front door, Trips 11-15 | Inside, love, I warmed clams on the stove. |

---

## 4. Fish kids (15)

| id | who | when | line |
|---|---|---|---|
| f_dry_01 | fish kid | water bowl running low | My bowl is down to my chin. |
| f_dry_02 | fish kid | water bowl running low | Hey, I am breathing air up here. |
| f_dry_03 | fish kid | water bowl running low | Put the hose in my bowl, quick. |
| f_dry_04 | fish kid | water bowl running low | My fins are sticking to the glass. |
| f_dry_05 | fish kid | water bowl running low | Do not tilt me, last inch left. |
| f_land_01 | fish kid | looking out at dry land | Why does nothing float up here? |
| f_land_02 | fish kid | looking out at dry land | How do trees stay in one spot? |
| f_land_03 | fish kid | looking out at dry land | Why is your air falling in drops? |
| f_land_04 | fish kid | looking out at dry land | Do land cats ever swim to school? |
| f_land_05 | fish kid | looking out at dry land | That grass looks sharp, does it bite? |
| f_ride_01 | fish kid | boarding with water bowl | Careful, I slosh on sharp hills. |
| f_ride_02 | fish kid | sitting by hedgehog | Keep your spikes away from my bowl. |
| f_ride_03 | fish kid | bus dives under water | Finally, my bowl feels light again. |
| f_ride_04 | fish kid | underwater, passing flooded town | My grandma sleeps in the bread oven. |
| f_ride_05 | fish kid | leaving through back lock | Hold the hatch, my bag floats. |

---

## 5. Aliens

### At the door (15)

| id | who | when | line |
|---|---|---|---|
| a_door_01 | alien | holding fake card at door | Hello driver, I am seven years. |
| a_door_02 | alien | holding fake card at door | Here is my dry paper card. |
| a_door_03 | alien | holding fake card at door | Today at school I learned many numbers. |
| a_door_04 | alien | holding fake card at door | Please drive my bones to House Street. |
| a_door_05 | alien | holding fake card at door | Yes, these are my standard two ears. |
| a_door_06 | alien | holding fake card at door | My shoes match, both are for left. |
| a_door_07 | alien | holding fake card at door | My mother baked me one warm bread. |
| a_door_08 | alien | holding fake card at door | Today at school we sat on chairs. |
| a_door_09 | alien | holding fake card at door | Do not mind the blinking photo. |
| a_door_10 | alien | holding fake card at door | I keep my homework in my mouth. |
| a_door_11 | alien | holding fake card at door | My stamp is facing the sky way. |
| a_door_12 | alien | holding fake card at door | Good afternoon, fellow tall mammal. |
| a_door_13 | alien | holding fake card at door | I live at the normal brown roof. |
| a_door_14 | alien | holding fake card at door | Let me on, I brought two shoes. |
| a_door_15 | alien | holding fake card at door | My teacher gave me one whole chalk. |

### Pretending on the bus (15)

| id | who | when | line |
|---|---|---|---|
| a_bus_01 | alien | seated, trying to blend in | I ate three whole pencils at lunch. |
| a_bus_02 | alien | seated, trying to blend in | My favorite snack is warm salt. |
| a_bus_03 | alien | seated, trying to blend in | How many toes go in one sock? |
| a_bus_04 | alien | seated, trying to blend in | My favorite school class is sitting down. |
| a_bus_05 | alien | drinking cocoa | I am drinking cocoa with my eye. |
| a_bus_06 | alien | seated, trying to blend in | Watch me do a normal yawn. |
| a_bus_07 | alien | seated, trying to blend in | My knees bend in four ways. |
| a_bus_08 | alien | talking to real kid | Let us trade our shiny lunch meats. |
| a_bus_09 | alien | disguised as fire extinguisher | I am a normal red metal tank. |
| a_bus_10 | alien | copied kid next to it | There were always two of us. |
| a_bus_11 | alien | blanket hovering above it | Blankets float when the wind blows. |
| a_bus_12 | alien | seated, trying to blend in | My backpack is full of dry dirt. |
| a_bus_13 | alien | disguised as starfish in sub | I am a starfish, do not poke. |
| a_bus_14 | alien | seated, trying to blend in | My mom says I am very dry. |
| a_bus_15 | alien | noticing driver's mirror | Why is the driver watching that glass? |

### When caught (10)

| id | who | when | line |
|---|---|---|---|
| a_cat_01 | alien | popped out of disguise | Hey, my paper ear fell off! |
| a_cat_02 | alien | running down the aisle | How did you know, I wore socks! |
| a_cat_03 | alien | running along the ceiling | Wait, let me put my hat back! |
| a_cat_04 | alien | dodging crew | Stop, I get slippery when chased! |
| a_cat_05 | alien | cornered at back | Fine, I do not live on Road. |
| a_cat_06 | alien | being grabbed | Do not poke the eye, please. |
| a_cat_07 | alien | being carried to box | That disguise took me all afternoon. |
| a_cat_08 | alien | caught after floating cocoa | Hey, I was still drinking that cocoa. |
| a_cat_09 | alien | caught | I only wanted a ride home. |
| a_cat_10 | alien | caught as mop bucket | Wait, I was a great bucket. |

### Inside the Lost and Found box (8)

| id | who | when | line |
|---|---|---|---|
| a_box_01 | alien | inside Lost and Found | Hey, nice yellow scarf down here. |
| a_box_02 | alien | inside Lost and Found | Who lost three left mittens? |
| a_box_03 | alien | inside Lost and Found | This box smells like old gym socks. |
| a_box_04 | alien | inside Lost and Found | Are we near the sky yet? |
| a_box_05 | alien | inside Lost and Found | Somebody dropped a whole bag of crackers. |
| a_box_06 | alien | inside Lost and Found | Excuse me, I found a tiny flute. |
| a_box_07 | alien | inside Lost and Found | Can you crack the lid an inch? |
| a_box_08 | alien | inside Lost and Found | Tell the other green one to scoot. |

### Mistakes on fake bus cards (6)

| id | who | when | line |
|---|---|---|---|
| a_crd_01 | fake card | Name field | ONE NORMAL HARE |
| a_crd_02 | fake card | Home field | 14 HOUSE STREET, TOWN |
| a_crd_03 | fake card | Stop field | THE BIG TREE |
| a_crd_04 | fake card | Kind field | DRY FROG (TWO EYES) |
| a_crd_05 | fake card | Trip field | TRIP 999 |
| a_crd_06 | fake card | Bottom line | SIGNED BY MY REAL MOTHER |

---

## 6. Radio (Marge Novak)

Marge Novak (old hound at the bus office) has done dispatch too long. Her small ongoing thread: a pigeon moved into the bus office and slowly takes over. It works by trip number and reads fine even if a crew starts directly at Trip 6, 11, 16, or 21. Her small disagreement with Lou Carter (the mechanic): Lou insists on letting the engine warm up before leaving the workshop; Marge insists on rolling straight out before the storm gains on you.

### Opening lines: Trips 1, 2, 3, 6, 11, 16, 21 (3 each)

| id | who | when | line |
|---|---|---|---|
| rad_t1_01 | Marge Novak | Trip 1 start (variant 1) | Marge here. Two kids missed pickup at Rain Shelter. A pigeon got in. |
| rad_t1_02 | Marge Novak | Trip 1 start (variant 2) | Bus office on. Two kids at Rain Shelter. Shoo, get off my map. |
| rad_t1_03 | Marge Novak | Trip 1 start (variant 3) | Dry roads for now. Start at Rain Shelter. A pigeon came through my vent. |
| rad_t2_01 | Marge Novak | Trip 2 start (variant 1) | Puddles got deeper. Kids are grumpy today, keep a paw ready for seat fights. |
| rad_t2_02 | Marge Novak | Trip 2 start (variant 2) | Tell Lou to stop holding you for warm oil. Storm will not wait. |
| rad_t2_03 | Marge Novak | Trip 2 start (variant 3) | Road is slick out past Mill Bend. That office pigeon ate my lunch crackers. |
| rad_t3_01 | Marge Novak | Trip 3 start (variant 1) | River took the bridge out. Pull the float lever and cross on the water. |
| rad_t3_02 | Marge Novak | Trip 3 start (variant 2) | Bridge is gone. Thirty seconds of boat, then dry road on the far side. |
| rad_t3_03 | Marge Novak | Trip 3 start (variant 3) | You are floating the river today. My office pigeon brought a wet twig inside. |
| rad_t6_01 | Marge Novak | Trip 6 start (variant 1) | Streets went under. Boat most of the way now, drop kids at upstairs windows. |
| rad_t6_02 | Marge Novak | Trip 6 start (variant 2) | Town is a lake down low. Keep corks handy for leaks and watch fog. |
| rad_t6_03 | Marge Novak | Trip 6 start (variant 3) | Boat stage starts now. A stray pigeon built a nest behind my coffee pot. |
| rad_t11_01 | Marge Novak | Trip 11 start (variant 1) | Only roofs left showing. Shut every window before you dive to the front doors. |
| rad_t11_02 | Marge Novak | Trip 11 start (variant 2) | First dive today. Fish families moved into the dry kitchens, check your route. |
| rad_t11_03 | Marge Novak | Trip 11 start (variant 3) | Going under from trip eleven. My bus office pigeon now sits on the kettle. |
| rad_t16_01 | Marge Novak | Trip 16 start (variant 1) | Storm pulled houses right off their yards. Watch the water and the sky both. |
| rad_t16_02 | Marge Novak | Trip 16 start (variant 2) | Water rises and drops mid-trip now. Keep a crew member near the levers. |
| rad_t16_03 | Marge Novak | Trip 16 start (variant 3) | Porches are floating past my office window. My dispatch pigeon brought a second pigeon. |
| rad_t21_01 | Marge Novak | Trip 21 start (variant 1) | Everything mixes from here. Check the twist picture on Lou's workshop door first. |
| rad_t21_02 | Marge Novak | Trip 21 start (variant 2) | Town shifts mid-trip now. Check the picture on Lou's door before you roll. |
| rad_t21_03 | Marge Novak | Trip 21 start (variant 3) | Still dry up in dispatch. Both pigeons are watching the storm chart with me. |

### Opening lines: later trips (12)

| id | who | when | line |
|---|---|---|---|
| rad_lat_01 | Marge Novak | later trip start | Storm is moving faster now. Build your lead from the very first stop. |
| rad_lat_02 | Marge Novak | later trip start | Another full bell at Oak School. Do not linger at the curb. |
| rad_lat_03 | Marge Novak | later trip start | Watch the mirror right after mischief starts. That is when the eye shows. |
| rad_lat_04 | Marge Novak | later trip start | Same town, new water height. Check which doors are dry before you open. |
| rad_lat_05 | Marge Novak | later trip start | Coffee pot is hot in the back. You are going to want a mug. |
| rad_lat_06 | Marge Novak | later trip start | Check cards fast, crew. Storm cloud is already over Apple Hill. |
| rad_lat_07 | Marge Novak | later trip start | Expect a second strange one to hop aboard once the rain hits. |
| rad_lat_08 | Marge Novak | later trip start | Ignore Lou about warming the engine. Roll out while you still have lead. |
| rad_lat_09 | Marge Novak | later trip start | Good lead carried over from last trip. Do not spend it on geese. |
| rad_lat_10 | Marge Novak | later trip start | Both pigeons fell asleep on my logbook. I am guessing the weather now. |
| rad_lat_11 | Marge Novak | later trip start | Keep an eye on the ceiling lamps. Darker bus means braver things outside. |
| rad_lat_12 | Marge Novak | later trip start | Never saw rain last this many trips. Lights on, roll out. |

### Stage ends (4)

| id | who | when | line |
|---|---|---|---|
| rad_stg_01 | Marge Novak | after Trip 5 | Dry stage done. Pull into Lou's workshop, the streets are filling up fast. |
| rad_stg_02 | Marge Novak | after Trip 10 | Boat stage cleared. Next storm is putting the roofs under water too. |
| rad_stg_03 | Marge Novak | after Trip 15 | Submarine stage done. Wind is lifting porches now, pick your next road. |
| rad_stg_04 | Marge Novak | after Trip 20 | Past trip twenty. From here on, check Lou's door for today's twist. |

### Lead gets small (5)

| id | who | when | line |
|---|---|---|---|
| rad_low_01 | Marge Novak | storm cloud close behind | Storm cloud is right on your bumper. Stop dawdling and move. |
| rad_low_02 | Marge Novak | storm cloud close behind | Your lead is almost gone. Shut the doors and drive. |
| rad_low_03 | Marge Novak | storm cloud close behind | Green wall is touching the back glass. Step on it. |
| rad_low_04 | Marge Novak | storm cloud close behind | No lead left to spare. Fix it fast or you lose the light. |
| rad_low_05 | Marge Novak | storm cloud close behind | Siren is loud even on my radio. Put road behind you. |

### Storm has caught you (5)

| id | who | when | line |
|---|---|---|---|
| rad_cgt_01 | Marge Novak | inside storm, 60s timer starts | Cloud got you. One minute to break out together, everybody grab a job. |
| rad_cgt_02 | Marge Novak | inside storm, 60s timer starts | You are in the storm. Shut the windows and push out of it. |
| rad_cgt_03 | Marge Novak | inside storm, 60s timer starts | Lamps are flickering. Work together for one minute or the run ends here. |
| rad_cgt_04 | Marge Novak | inside storm, 60s timer starts | Wall swallowed the bus. Keep moving forward, you have one minute. |
| rad_cgt_05 | Marge Novak | inside storm, repeat capture | Harder to break out this time. Nobody waits, get it rolling. |

### Breaking out of the storm (4)

| id | who | when | line |
|---|---|---|---|
| rad_brk_01 | Marge Novak | broke out of storm | You are through. Small lead ahead, catch your breath and keep going. |
| rad_brk_02 | Marge Novak | broke out of storm | Out of the dark. Good crew work, do not waste that gap. |
| rad_brk_03 | Marge Novak | broke out of storm | Wind dropped off your roof. You are clear, finish the route. |
| rad_brk_04 | Marge Novak | broke out of storm | Back on my screen. Barely made that minute, nice driving. |

### End of a run (6)

| id | who | when | line |
|---|---|---|---|
| rad_end_01 | Marge Novak | run ends in storm | Storm took the road. Engine off, wait it out. Good run, crew. |
| rad_end_02 | Marge Novak | run ends in storm | That is as far as the bus goes tonight. Count your kids home. |
| rad_end_03 | Marge Novak | run ends in storm | Run is over. Coins and stories stay safe, start from your stage later. |
| rad_end_04 | Marge Novak | run ends, all lamps out | Every ceiling lamp went dark. Pull over and wait for morning, crew. |
| rad_end_05 | Marge Novak | run ends, all lamps out | Too dark in the aisle to drive. Hang the coats up, try again. |
| rad_end_06 | Marge Novak | run ends | Not bad at all. Pull the floor mats out to dry first. |

### Twists from story.md (7)

| id | who | when | line |
|---|---|---|---|
| rad_tw_01 | Marge Novak | twist: all hedgehogs | Every kid on today's sheet is a hedgehog. Watch your paws in the aisle. |
| rad_tw_02 | Marge Novak | twist: birthday cake | Someone's birthday today. Keep that cake upright or you answer to their mom. |
| rad_tw_03 | Marge Novak | twist: power cut | Power cut in town. Dash lamps are dim, keep the night light working. |
| rad_tw_04 | Marge Novak | twist: all kids asleep | Every kid fell asleep before pickup. Wake them up at the right door. |
| rad_tw_05 | Marge Novak | twist: class trip (2x kids) | Class trip today, twice the kids. Hope somebody bought Lou's extra seats. |
| rad_tw_06 | Marge Novak | twist: wrong bags | Every kid grabbed the wrong bag at school. Sort them out along the way. |
| rad_tw_07 | Marge Novak | twist: aliens drive for 1 min | Hold on, the green ones took the wheel. Ride out one minute. |

### Kid left behind and mode changes

| id | who | when | line |
|---|---|---|---|
| rad_kid_01 | Marge Novak | real kid found on alien card | That card belongs to a real kid. Marked their spot on your route. |
| rad_kid_02 | Marge Novak | real kid found on alien card | Fake caught. The real kid is still waiting down the road. |
| rad_kid_03 | Marge Novak | real kid found on alien card | Read that name. Someone is standing in the rain waiting for you. |
| rad_kid_04 | Marge Novak | real kid found on alien card | Real owner is in the phone box ahead. Go pick them up. |
| rad_kid_05 | Marge Novak | real kid found on alien card | Good catch. Now go fetch the kid whose card they borrowed. |
| rad_boat_01 | Marge Novak | bus switches to floats | Floats are out. Keep the nose into the waves and follow the lights. |
| rad_sub_01 | Marge Novak | bus dives under water | Going under. Watch the periscope and keep corks handy. |
| rad_air_01 | Marge Novak | Trip 16, houses in air | Houses are drifting past the wires. Watch your roof clearance. |

---

## 7. Workshop and mechanic (Lou Carter)

- **Name:** Lou Carter (old tortoise)
- **Mood:** Gruff, proud of solid iron and tight bolts, fussy about people scratching the bus paint, secretly fond of the crew.
- **Small ongoing thing:** Growing one stubborn tomato plant in an old oil tin by the workshop door. He frets over it when the rain gets heavy and straps cork floats to the tin when the shop starts floating.
- **Disagreement with Marge Novak:** Lou insists you must warm the bus engine for two minutes before rolling out. Marge insists on driving straight out cold before the storm catches up.

### Greetings (10)

| id | who | when | line |
|---|---|---|---|
| mch_hi_01 | Lou Carter | bus drives into workshop | Park it straight. Let the engine cool before you touch anything. |
| mch_hi_02 | Lou Carter | bus drives into workshop | Another scratch on the bumper. Storm waits outside, take a look around. |
| mch_hi_03 | Lou Carter | bus drives into workshop | Marge told you to leave cold again, did she? Listen to that knock. |
| mch_hi_04 | Lou Carter | bus drives into workshop | Mud on my clean floor. Pull up by the crane if you are buying. |
| mch_hi_05 | Lou Carter | bus drives into workshop | My tomato finally grew one green lump. Do not bump the oil tin. |
| mch_hi_06 | Lou Carter | bus drives into workshop | Glad the wheels are still round. Small shelf is stocked for next trip. |
| mch_hi_07 | Lou Carter | bus drives into workshop | Hinges held. Chalk is out if you want to test a part. |
| mch_hi_08 | Lou Carter | bus drives into workshop | Back in one piece. Coffee smells burnt on your bus again. |
| mch_hi_09 | Lou Carter | bus drives into workshop | Sit in your seats whenever you are done. And warm the motor first. |
| mch_hi_10 | Lou Carter | bus drives into workshop | Look at that new sheet by the wall. Uncover it next stage. |

### Buying each part (14)

| id | who | when | line |
|---|---|---|---|
| mch_buy_01 | Lou Carter | bought Spare wheel | Good thinking. Keep a paw on it so it does not roll off. |
| mch_buy_02 | Lou Carter | bought Thermos | Fresh coffee inside. Do not tell Marge I used her good roast. |
| mch_buy_03 | Lou Carter | bought Bread for geese | Stale loaves from Old Bakery. Geese love them, saves your bumper. |
| mch_buy_04 | Lou Carter | bought Desk bell | Nice loud ring. Wakes sleepers faster than shouting does. |
| mch_buy_05 | Lou Carter | bought Extra seats | Bolt them down tight. Kids rattle loose if you skip a screw. |
| mch_buy_06 | Lou Carter | bought Wide door | Two pairs of paws, lift together. Easier to scoop kids in wind. |
| mch_buy_07 | Lou Carter | bought Two-tap cocoa | Double spouts, solid brass. Try not to catch this one on fire. |
| mch_buy_08 | Lou Carter | bought Winch | Heavy steel cable. Pulls you out of mud and ditches both. |
| mch_buy_09 | Lou Carter | bought Brighter lamps | Warm bulbs, thick glass. Keeps the ceiling lit longer in bad weather. |
| mch_buy_10 | Lou Carter | bought Paint | Wet coat, mind your sleeves. Try not to rub it off on trees. |
| mch_buy_11 | Lou Carter | bought Curtains | Heavy cloth, slides shut fast. Good for rain and polite knockers both. |
| mch_buy_12 | Lou Carter | bought Horns | Real brass horn. Two sharp blasts will wake the whole hill. |
| mch_buy_13 | Lou Carter | bought Stairs | Solid oak steps. Hold the bottom while your friend bolts the top. |
| mch_buy_14 | Lou Carter | bought Second floor | Biggest job in this shop. Bolt every corner, now you have a proper bus. |

### Buying nothing (5)

| id | who | when | line |
|---|---|---|---|
| mch_no_01 | Lou Carter | crew sits to leave without buying | Just passing through? Fine, save your coins for the stairs. |
| mch_no_02 | Lou Carter | crew sits to leave without buying | Leaving empty-handed. At least let the oil warm up thirty seconds. |
| mch_no_03 | Lou Carter | crew sits to leave without buying | Nothing today? Tell Marge the bus is fine despite her rushing you. |
| mch_no_04 | Lou Carter | crew sits to leave without buying | Door opening. Try not to knock over my tomato tin on the way. |
| mch_no_05 | Lou Carter | crew sits to leave without buying | Suit yourself. More room on my hooks until your bumper falls off. |

### Cannot afford a part (4)

| id | who | when | line |
|---|---|---|---|
| mch_can_01 | Lou Carter | crew tries to buy without enough coins | Short a few coins there. Bring a couple more kids home happy. |
| mch_can_02 | Lou Carter | crew tries to buy without enough coins | Brass costs money, crew. Try the small shelf for now. |
| mch_can_03 | Lou Carter | crew tries to buy without enough coins | Not enough in the jar yet. Take the higher-pay road next time. |
| mch_can_04 | Lou Carter | crew tries to buy without enough coins | I do not do credit. Come back after one clean trip. |

### Workshop floats (4)

| id | who | when | line |
|---|---|---|---|
| mch_flt_01 | Lou Carter | workshop floating, Trips 6+ | Shop floats fine. I tied corks around my tomato tin just in case. |
| mch_flt_02 | Lou Carter | workshop floating, Trips 6+ | Mind the swell when you bolt parts. Dropped two wrenches in the fish. |
| mch_flt_03 | Lou Carter | workshop floating, Trips 6+ | Water does not bother a tortoise. Rust on my saws is another story. |
| mch_flt_04 | Lou Carter | workshop floating, Trips 6+ | Tie off at the bay cleats. And yes, boats still need warm engines. |

---

## 8. Families at the door

### Normal (12)

| id | who | when | line |
|---|---|---|---|
| fam_ok_01 | parent | kid arrives on time | Come in, the soup is nearly done. |
| fam_ok_02 | parent | kid arrives on time | Take your wet boots off right there. |
| fam_ok_03 | parent | kid arrives on time | Thanks, mind the puddle by the gate. |
| fam_ok_04 | parent | kid arrives on time | Wash your paws, dinner is on. |
| fam_ok_05 | parent | kid arrives on time | Oh good, I just drained the pasta. |
| fam_ok_06 | parent | kid arrives on time | Leave the bag by the heater, love. |
| fam_ok_07 | parent | kid arrives on time | Thank you, keep the raincoat dry. |
| fam_ok_08 | parent | kid arrives on time | In you go, bread is out. |
| fam_ok_09 | parent | kid arrives on time | Wait, is that your coat or Sam's? |
| fam_ok_10 | parent | kid arrives on time | Come eat before the potatoes go cold. |
| fam_ok_11 | parent | kid arrives on time | Thanks, the soup just boiled over twice. |
| fam_ok_12 | parent | kid arrives on time | Inside, inside, you are letting heat out. |

### Bus came late (6)

| id | who | when | line |
|---|---|---|---|
| fam_late_01 | parent | bus arrives late | Thank goodness, the stew boiled down twice. |
| fam_late_02 | parent | bus arrives late | I kept your plate in the oven. |
| fam_late_03 | parent | bus arrives late | Tree down again? Come warm your ears. |
| fam_late_04 | parent | bus arrives late | We saw that storm over the hill. |
| fam_late_05 | parent | bus arrives late | Never mind the time, glad you came. |
| fam_late_06 | parent | bus arrives late | I was about to put my boots on. |

### Got an alien by mistake (6)

| id | who | when | line |
|---|---|---|---|
| fam_aln_01 | parent | oblivious, holding spoon | In you go, why are you so wet? |
| fam_aln_02 | parent | oblivious, stirring pot | Wash up, you look a bit green. |
| fam_aln_03 | parent | oblivious, wiping hands | Did you get a haircut at school? |
| fam_aln_04 | parent | oblivious, turning back to stove | Stop squinting at the lamp and eat. |
| fam_aln_05 | parent | oblivious, sniffing | You smell like pond mud, straight upstairs. |
| fam_aln_06 | parent | oblivious, holding towel | Take that sticky coat off in the hall. |

*(Families at upstairs windows and fish families in flooded kitchens are in Part 3.)*

---

## 9. Dangers

Every danger from `dangers.md` with an improved name where helpful, 2 radio hints from Marge Novak (one accurate, one slightly wrong in character), 3 kid lines when it appears, 2 when it is over, 6 lines each for the Hitchhiker's sign, the Tapper, and the Substitute, and a one-sentence log book rule scribbled by a bus driver.

### 9.1 Fake-Card Aliens (from Trip 1)

*Original name: Aliens with fake cards.* *(Kid and alien lines are in Parts 3 and 5.)*

| id | who | when | line |
|---|---|---|---|
| dng_aln_r1 | Marge Novak | radio hint (accurate) | Watch your mirror right after a prank. Their real eye glows one second. |
| dng_aln_r2 | Marge Novak | radio hint (slightly wrong) | If a card looks smeared, blame rain ink and let polite kids sit. |
| dng_aln_log | log book | scribbled driver rule | Card has one mistake or mirror shows one glowing eye: grab it, box it. |

### 9.2 The Hitchhiker (from Trip 2)

*Name kept: The Hitchhiker.*

| id | who | when | line |
|---|---|---|---|
| dng_hit_r1 | Marge Novak | radio hint (accurate) | When the radio hums, drive right past whoever is holding a cardboard sign. |
| dng_hit_r2 | Marge Novak | radio hint (slightly wrong) | That tall fellow by the curb might be Lou's cousin, slow down once. |
| dng_hit_s1 | Hitchhiker's sign | cardboard sign in rain | PICKING UP {KID}, I AM THEIR AUNT. |
| dng_hit_s2 | Hitchhiker's sign | cardboard sign in rain | GOING TO {KID}'S HOUSE, SAME SHOES. |
| dng_hit_s3 | Hitchhiker's sign | cardboard sign in rain | {KID} FORGOT THEIR EXTRA COAT. |
| dng_hit_s4 | Hitchhiker's sign | cardboard sign in rain | STOP FOR {KID}, DINNER IS EARLY. |
| dng_hit_s5 | Hitchhiker's sign | cardboard sign in rain | NEED RIDE TO {KID}'S STREET, THANKS. |
| dng_hit_s6 | Hitchhiker's sign | cardboard sign in rain | I KNOW {KID}, WE SHARE A ROOF. |
| dng_hit_k1 | kid | Hitchhiker appears | Wait, that sign has my name on it. |
| dng_hit_k2 | kid | Hitchhiker appears | I do not have an aunt that tall. |
| dng_hit_k3 | kid | Hitchhiker appears | Why is his umbrella upside down? |
| dng_hit_e1 | kid | Hitchhiker passed | His boots did not even leave prints. |
| dng_hit_e2 | kid | Hitchhiker passed | He is still waving back there. |
| dng_hit_log | log book | scribbled driver rule | Radio hums, tall stranger holding a kid's name: door stays shut, do not stop. |

### 9.3 The Tapper (from Trip 4)

*Name kept: The Tapper.*

| id | who | when | line |
|---|---|---|---|
| dng_tap_r1 | Marge Novak | radio hint (accurate) | Three slow knocks on any pane means pull the curtain shut right away. |
| dng_tap_r2 | Marge Novak | radio hint (slightly wrong) | Somebody knocking gently on the glass is probably a late kid, crack it. |
| dng_tap_t1 | The Tapper | outside window, polite | Excuse me, I dropped my glove outside. |
| dng_tap_t2 | The Tapper | outside window, polite | Could you slide this glass one finger? |
| dng_tap_t3 | The Tapper | outside window, polite | Is that seat by the window empty? |
| dng_tap_t4 | The Tapper | outside window, polite | Pardon me, it is damp out here. |
| dng_tap_t5 | The Tapper | outside window, polite | May I pass you a dry napkin? |
| dng_tap_t6 | The Tapper | outside window, polite | Just checking if your latch still works. |
| dng_tap_k1 | kid | three slow knocks | Somebody is walking beside us fast. |
| dng_tap_k2 | kid | three slow knocks | Why are they knocking so politely? |
| dng_tap_k3 | kid | three slow knocks | Close the curtain, close the curtain! |
| dng_tap_e1 | kid | Tapper gone | They stopped knocking. Do not peek. |
| dng_tap_e2 | kid | Tapper gone | Did they have six knuckles or seven? |
| dng_tap_log | log book | scribbled driver rule | Three slow knocks on any window: pull the curtain shut, never open the glass. |

### 9.4 Burnt Cocoa (from Trip 5)

*Original name: Fire in the cocoa machine.*

| id | who | when | line |
|---|---|---|---|
| dng_fir_r1 | Marge Novak | radio hint (accurate) | Burnt milk means cocoa fire. Grab the red tank that does not squeak. |
| dng_fir_r2 | Marge Novak | radio hint (slightly wrong) | Lou says cocoa smoke clears out by itself if you open two windows. |
| dng_fir_k1 | kid | cocoa machine smokes | Hey, the cocoa smells like burnt toast. |
| dng_fir_k2 | kid | cocoa machine smokes | Why are there two red tanks today? |
| dng_fir_k3 | kid | cocoa machine smokes | That smoke is stinging my nose. |
| dng_fir_e1 | kid | fire put out | Does that mean no cocoa until next stop? |
| dng_fir_e2 | kid | fire put out | My sandwich tastes like foam now. |
| dng_fir_log | log book | scribbled driver rule | Burnt milk and smoke from cocoa: spray with the red tank that stays quiet. |

### 9.5 The Substitute (from Trip 7)

*Name kept: The Substitute.*

| id | who | when | line |
|---|---|---|---|
| dng_sub_r1 | Marge Novak | radio hint (accurate) | If chalk scratches between stops, freeze in place and shush every single kid. |
| dng_sub_r2 | Marge Novak | radio hint (slightly wrong) | Say hello loudly if a tall teacher boards, Mrs. Park dislikes quiet crews. |
| dng_sub_t1 | The Substitute | walking down aisle | Eyes forward. I heard a shoe squeak. |
| dng_sub_t2 | The Substitute | walking down aisle | Who whispered? My chalk is still dry. |
| dng_sub_t3 | The Substitute | walking down aisle | Hands on knees until I reach back. |
| dng_sub_t4 | The Substitute | walking down aisle | Row three is breathing a bit loud. |
| dng_sub_t5 | The Substitute | walking down aisle | Somebody moved a whisker. Stay still. |
| dng_sub_t6 | The Substitute | walking down aisle | Good. Very quiet class today. |
| dng_sub_k1 | kid | chalk scratching starts | That is not Mrs. Park, she is huge. |
| dng_sub_k2 | kid | Substitute boards | Why does her neck bend like that? |
| dng_sub_k3 | kid | trying not to sneeze | Help, I have to cough right now. |
| dng_sub_e1 | kid | Substitute steps off | She did not even give us homework. |
| dng_sub_e2 | kid | Substitute steps off | My feet fell asleep sitting that still. |
| dng_sub_log | log book | scribbled driver rule | Chalk scratching between stops: freeze and shush every kid until she walks out. |

### 9.6 The Other Bus (from Trip 8)

*Name kept: The Other Bus.*

| id | who | when | line |
|---|---|---|---|
| dng_oth_r1 | Marge Novak | radio hint (accurate) | Dark bus beside you in fog means keep paws down and honk twice. |
| dng_oth_r2 | Marge Novak | radio hint (slightly wrong) | Give the other yellow bus a friendly wave, must be the north route. |
| dng_oth_k1 | kid | Other Bus pulls alongside | Hey, that kid over there has my hat. |
| dng_oth_k2 | kid | Other Bus pulls alongside | Why are none of their lamps on? |
| dng_oth_k3 | kid | Other Bus pulls alongside | They all wave at the same speed. |
| dng_oth_e1 | kid | Other Bus turns away | That other driver had no face. |
| dng_oth_e2 | kid | Other Bus turns away | That kid in my seat had backwards ears. |
| dng_oth_log | log book | scribbled driver rule | Dark copy of our bus in fog: nobody wave back, give two sharp honks. |

### 9.7 Nobody's Boots (from Trip 9)

*Original name: Wet footprints.*

| id | who | when | line |
|---|---|---|---|
| dng_ftp_r1 | Marge Novak | radio hint (accurate) | Mop empty wet footprints fast before they climb onto a dry bench. |
| dng_ftp_r2 | Marge Novak | radio hint (slightly wrong) | Drip noises in the aisle are just roof leaks, toss a blanket over. |
| dng_ftp_k1 | kid | wet prints appear | Who forgot to wipe their invisible boots? |
| dng_ftp_k2 | kid | wet prints appear | Those puddles are walking toward my row! |
| dng_ftp_k3 | kid | wet prints appear | Quick, get the mop before it sits! |
| dng_ftp_e1 | kid | prints mopped up | Why were both prints for left feet? |
| dng_ftp_e2 | kid | prints mopped up | You missed one little toe drop there. |
| dng_ftp_log | log book | scribbled driver rule | Drip-drip prints walking up the aisle with nobody in them: mop before a seat. |

### 9.8 The Lantern Fish (from Trip 11)

*Name kept: The Lantern Fish.*

| id | who | when | line |
|---|---|---|---|
| dng_lan_r1 | Marge Novak | radio hint (accurate) | Once the deep water turns pitch black, kill every lamp till it passes. |
| dng_lan_r2 | Marge Novak | radio hint (slightly wrong) | Flick your high beams on whenever the water goes dark down there. |
| dng_lan_k1 | kid | water turns black | Why did the whole lake turn off? |
| dng_lan_k2 | kid | Lantern Fish passes | That fish has its own streetlamp. |
| dng_lan_k3 | kid | Lantern Fish passes | Turn off the light, it sees us! |
| dng_lan_e1 | kid | Lantern Fish leaves | I can still smell the big fish. |
| dng_lan_e2 | kid | Lantern Fish leaves | That was bigger than Oak School. |
| dng_lan_log | log book | scribbled driver rule | Water goes black underwater: switch every light off until the big fish passes. |

### 9.9 The Hull Arms (from Trip 12)

*Original name: Arms around the hull.*

| id | who | when | line |
|---|---|---|---|
| dng_arm_r1 | Marge Novak | radio hint (accurate) | Hull creaking underwater means grab the broom and tickle every arm outside. |
| dng_arm_r2 | Marge Novak | radio hint (slightly wrong) | Lou swears revving the motor shakes loose anything clinging to the hull. |
| dng_arm_k1 | kid | bus slows and creaks | Something big is hugging the bus. |
| dng_arm_k2 | kid | arms wrap windows | Hey, there is a sucker on my window. |
| dng_arm_k3 | kid | crew grabs broom | Tickle the purple one, it is laughing! |
| dng_arm_e1 | kid | arms let go | It let go and waved goodbye. |
| dng_arm_e2 | kid | arms let go | My fish bowl did not even spill. |
| dng_arm_log | log book | scribbled driver rule | Hull creaks and stops underwater: grab the broom and tickle every arm outside. |

### 9.10 The Big Eye (from Trip 13)

*Name kept: The Big Eye.*

| id | who | when | line |
|---|---|---|---|
| dng_eye_r1 | Marge Novak | radio hint (accurate) | When everything underwater goes dead quiet, drop below the sills and stay low. |
| dng_eye_r2 | Marge Novak | radio hint (slightly wrong) | Tap hard on the glass whenever a big shadow blocks your view. |
| dng_eye_k1 | kid | underwater goes silent | Why did all the little fish leave? |
| dng_eye_k2 | kid | Big Eye appears | Get down, it is looking in here! |
| dng_eye_k3 | kid | ducking under seats | Is it blinking or is that me? |
| dng_eye_e1 | kid | Big Eye swims away | It moved on. My knees hurt. |
| dng_eye_e2 | kid | Big Eye swims away | I found a crayon under the seat. |
| dng_eye_log | log book | scribbled driver rule | Everything goes silent underwater: duck below every window sill until the eye goes. |

### 9.11 The Still Light (from Trip 14)

*Original name: The lighthouse that is not one.*

| id | who | when | line |
|---|---|---|---|
| dng_lgt_r1 | Marge Novak | radio hint (accurate) | If two lights show up in fog, always steer toward the blinking one. |
| dng_lgt_r2 | Marge Novak | radio hint (slightly wrong) | Follow the steady harbor light in fog, the blinking bulb is loose. |
| dng_lgt_k1 | kid | two lights in fog | Wait, since when do we have two towers? |
| dng_lgt_k2 | kid | two lights in fog | That bright one never blinks once. |
| dng_lgt_k3 | kid | two lights in fog | My uncle says rocks never blink. |
| dng_lgt_e1 | kid | passed safely | I heard something scrape under the floor. |
| dng_lgt_e2 | kid | passed safely | That other tower just swam away. |
| dng_lgt_log | log book | scribbled driver rule | Two lights ahead in fog: aim for the blinking one, the steady one is rocks. |

### 9.12 Proposed new dangers (3)

1. **The Wrong Coat** (Stage 2+, boat or sky)
   - **Sign:** An empty yellow raincoat wearing a crew cap hangs itself on the front rail beside the door, dripping water and swaying against the tilt of the bus.
   - **Rule:** Hand it a hot cup of cocoa (not coffee). It drinks neatly, stops dripping, and slips out the roof hatch. (Clashes with Burnt Cocoa and thirsty kids.)
   - **What goes wrong:** Touching it bare-pawed or ignoring it makes it hop onto a crew member's shoulders as a heavy wet cape for 15 s and puts out one ceiling lamp.

2. **The Newspaper Plane** (Stage 4+, sky)
   - **Sign:** Wind whistles through the front vent and a huge folded newspaper plane glides right beside the windscreen, matching your exact speed.
   - **Rule:** Open one window on the *opposite* side so the cross-breeze blows it off course. (Clashes with the Tapper, the storm wave, and shutting windows before a dive.)
   - **What goes wrong:** Opening the plane's side or keeping all windows shut lets it nose-dive onto the windscreen, plastering wet paper over the driver's view for 12 s and putting out one lamp.

3. **The Extra Stop** (Stage 2+, fog or sky)
   - **Sign:** A tidy red bus-stop pole with a warm porch bulb and a wooden bench rises out of empty water or clouds, and the bus radio gives one soft chime.
   - **Rule:** Ring the bus bell once before you pass the pole. It tips its lamp politely and sinks away. (Clashes directly with staying silent for the Substitute.)
   - **What goes wrong:** Passing without ringing locks the bus brakes for 10 s while the storm gains on you, flips every kid's card upside down, and puts out one lamp.

---

## 10. The four small stories

Each story runs five steps across trips, saved across runs. Missing a step simply brings it back on a later trip.

### Story 1: Kevin, the alien with the worst disguise (5 steps)

**Arc:** On some trips, Kevin shows up in a worse disguise with a crooked tape badge reading `KEVIN`. Crew can grab him or let him ride. The turn on step 4: he arrives in the rain with no disguise at all to return Mina's dropped lunchbox and boot, then climbs into Lost and Found on his own.

**Steps:**
1. **Step 1 (an early trip, Oak School):** Kevin stands in line wearing two rubber boots on his head like ears. His card is drawn in crayon. Crew grabs him for the box, or lets him ride (he sits upright copying how real kids sit).
2. **Step 2 (a later trip, Oak School):** Kevin wears a raincoat taped from yellow shopping bags and a cardboard cap, holding a paper steering wheel. He tries to check the card of the kid behind him. Crew grabs him or lets him sit behind the driver.
3. **Step 3 (a later trip, Oak School):** Kevin waddles up disguised as a stack of three lunchboxes with two paper eyes taped to the top lid. Crew grabs him or lets him ride.
4. **Step 4 (a later trip, roadside stop, the turn):** Kevin stands alone in the rain with no disguise, holding Mina's dropped lunchbox and left boot. Crew opens the door. He sets both neatly on the front step, walks past the seats, climbs into the Lost and Found box himself, and pulls the lid halfway shut.
5. **Step 5 (a later trip, unspoken ending):** When Kevin rides again or peeks out of the box, he straightens his cardboard driver cap and gives the driver one crisp salute. No speech.

**What stays in the bus:** Kevin's cardboard driver cap hangs on the hook beside the steering wheel. Photo on the wall: Kevin in his shopping-bag raincoat checking a duckling's card.

| id | who | when | line |
|---|---|---|---|
| st1_01 | Kevin | step 1, boots on head at door | Hello, I am Kevin. Big ears today. |
| st1_02 | Kevin | step 1, if let on | Look, I sit very still like furniture. |
| st1_03 | Kevin | step 1, if grabbed | Wait, my left ear boot slipped! |
| st1_04 | Kevin | step 2, shopping-bag coat at door | Move along, I am second driver Kevin. |
| st1_05 | Kevin | step 2, checking a kid's card | Good card, small mammal. Proceed inside. |
| st1_06 | Kevin | step 2, if grabbed | You cannot box a fellow driver! |
| st1_07 | Kevin | step 3, stack of lunchboxes at door | Beep. Just three normal lunchboxes boarding. |
| st1_08 | Kevin | step 3, if let on | Do not open me, only apples inside. |
| st1_09 | Kevin | step 3, if grabbed | Fine, I was mostly empty anyway. |
| st1_10 | Kevin | step 4, rain, no disguise, holding boot | Small spiky one dropped these back there. |
| st1_11 | Kevin | step 4, setting lunchbox on step | I did not eat the pear inside. |
| st1_12 | Kevin | step 4, climbing into Lost and Found | I know where the box is now. |

---

### Story 2: Ira and Tessa from Lantern House (5 steps)

**Arc:** Ira (hare, 7) and Tessa (moth, 6) wait at Rain Shelter on Trip 1. Ira acts like the tough boss carrying a dead brass flashlight; Tessa keeps drifting toward bright lights. The turn on step 3 (a foggy boat trip in Stage 2): Ira freezes up in the fog, and quiet Tessa takes the lit flashlight to the front glass and guides the bus to the Bell Tower lantern.

**Steps:**
1. **Step 1 (Trip 1, Rain Shelter):** Ira holds up both cards like a tiny inspector while Tessa tries to hug the warm bus headlight. On board, Ira gives Tessa his scarf while shivering and insisting he is warm.
2. **Step 2 (a later dry trip):** Ira bangs his dead brass flashlight on his knee all trip. Tessa sneaks up to stare at the glowing speedometer. Crew can hand Ira a spare battery from the dash (or switch on the night light). He clicks it on and claims he fixed it by knocking.
3. **Step 3 (a foggy boat trip, Trips 6 to 10, the turn):** Heavy fog swallows the flooded rooftops. The horn echoes back; Ira flattens his ears and hides behind his seat. Tessa takes Ira's lit flashlight, walks up to the front glass, and points out the blinking Bell Tower light so the crew finds the channel.
4. **Step 4 (a later trip, Lantern House):** Albert Doyle opens the door. Tessa hands the flashlight back to Ira. Ira steps aside so Tessa goes in first, then tapes a small cut-paper lantern onto the bus door glass before running up the steps.
5. **Step 5 (a later trip, unspoken ending):** Ira and Tessa ride side by side sharing one blanket. The brass flashlight stays tucked inside Ira's bag.

**What stays in the bus:** A cut-paper lantern taped above the driver's mirror that glows warmly when the storm gets dark. Photo on the wall: Tessa holding the brass flashlight against foggy glass while Ira's ears peek over the seat.

| id | who | when | line |
|---|---|---|---|
| st2_01 | Ira | step 1, Rain Shelter | Both cards ready. I am in charge. |
| st2_02 | Tessa | step 1, hugging bus headlight | That round yellow light is warm. |
| st2_03 | Ira | step 1, giving Tessa his scarf | Take it, my big ears keep warm. |
| st2_04 | Ira | step 2, banging broken flashlight | It worked before inside the cupboard. |
| st2_05 | Tessa | step 2, staring at dashboard | The green needle is going fast. |
| st2_06 | Ira | step 2, after crew gives battery | See? I knew it just needed knocking. |
| st2_07 | Ira | step 3, fog hits flooded streets | I cannot see the water or sky. |
| st2_08 | Tessa | step 3, taking flashlight to front | Wait. There is a big lamp ahead. |
| st2_09 | Tessa | step 3, pointing beam through fog | Turn left toward the blinking light. |
| st2_10 | Albert Doyle | step 4, Lantern House door | Tea is hot. Who guided the boat? |
| st2_11 | Ira | step 4, stepping back for Tessa | She did. Go first, Tessa. |
| st2_12 | Tessa | step 4, grinning at crew | I taped a lamp on your door. |

---

### Story 3: Mrs. Helen Park, the teacher who forgets things (5 steps)

**Arc:** On some trips at Oak School, Mrs. Helen Park leans in to count heads and leaves something behind. The crew assumes she is scatterbrained. The turn on step 4: she was secretly measuring the crew's shoulders to knit them a huge yellow scarf. She smugly claims she never forgets anything, then walks straight into the rain leaving her own umbrella against the bus door.

**Steps:**
1. **Step 1 (an early trip, Oak School):** Mrs. Park leans in to count heads and stretches a cloth measuring tape across the front seat rail, leaving it on the dashboard. Crew can keep it on the dash.
2. **Step 2 (a later trip, Oak School):** Mrs. Park eyes the driver's shoulders while nodding and leaves three big wooden coat buttons in the coin tray. If crew holds them out, she waves them off.
3. **Step 3 (a later trip, Oak School):** Mrs. Park sets a half-knitted, enormously wide yellow wool scarf on the first seat, still on the needles, far too big for an owl.
4. **Step 4 (a later trip, Oak School, the turn):** Mrs. Park climbs one step, finishes the last stitch, drapes the huge yellow scarf over the steering column, tells the crew she never forgets a thing, and walks straight into the downpour leaving her striped umbrella propped against the door.
5. **Step 5 (a later trip, Oak School, unspoken ending):** She leans in to count heads, spots her striped umbrella standing inside the bus, blinks once, and pretends she meant to leave a spare for the crew too.

**What stays in the bus:** Mrs. Park's striped umbrella standing by the door, and the big yellow knitted scarf looped behind the driver. Photo on the wall: Mrs. Park walking into the rain while her umbrella leans on the bumper.

| id | who | when | line |
|---|---|---|---|
| st3_01 | Mrs. Helen Park | step 1, leaving measuring tape | Just checking seat width. Drive safely now. |
| st3_02 | Mrs. Helen Park | step 2, leaving wooden buttons | Mind the mud. Your shoulders are very wide. |
| st3_03 | Mrs. Helen Park | step 2, if crew holds buttons out | Keep those safe for me, dear. |
| st3_04 | Mrs. Helen Park | step 3, leaving huge yellow scarf | Oh, my yarn again. I must rush. |
| st3_05 | Mrs. Helen Park | step 4, draping finished scarf on bus | Fits right. Raincoats always leak at collars. |
| st3_06 | Mrs. Helen Park | step 4, smiling on bottom step | People think I forget things. I don't. |
| st3_07 | kid | step 4, pointing at bus door | Mrs. Park, your umbrella is still here. |
| st3_08 | Mrs. Helen Park | step 5, spotting umbrella on later trip | Oh good, you kept my spare dry. |

---

### Story 4: Rory, the fish kid who never saw land (5 steps)

**Arc:** Rory (goldfish, 7) moved with his family into the flooded Old Bakery kitchen (Stage 3, Trips 11 to 15). On trips where the bus climbs back onto high dry streets at Oak School, he studies ordinary dry-land objects with total seriousness. The turn on step 4: back under water at the Old Bakery door, he opens his waterproof lunchbox to show his mother the dry pinecone the crew gave him, and it shoots straight up toward the surface like a cork.

**Steps:**
1. **Step 1 (first underwater-to-hilltop trip, Trip 11+):** As the bus climbs out of the water toward Oak School, Rory presses his bowl to the window and stares at an ordinary wet oak tree as if it is a monster.
2. **Step 2 (a later trip, dry road trouble):** While the crew clears a fallen tree outside, Rory taps the glass. A crew member can pick up a fallen dry pinecone and pass it to him; he locks it inside his waterproof lunchbox.
3. **Step 3 (a later trip, dry hilltop stop):** Rory leans so far sideways staring at a bicycle parked against a fence that half his bowl spills. Crew tops up his bowl.
4. **Step 4 (a later underwater trip, Old Bakery door, the turn):** Out through the back lock, Rory swims to his mother outside the flooded bakery kitchen and snaps open his waterproof lunchbox. The dry pinecone shoots straight up past the streetlamp out of sight. Both goldfish stare up into the green dark. Quiet beat. Rory pulls a heavy grey pebble from his pocket and sets a small pink spiral shell on the bus sill.
5. **Step 5 (a later trip, unspoken ending):** Rory's mother taps the pebble onto the bakery doorframe so it stays put, and Rory waves once through the glass without a word.

**What stays in the bus:** A small pink spiral shell wedged beside the dashboard clock. Photo on the wall: a dry pinecone shooting upward past a flooded streetlamp while Rory and his mother look straight up.

| id | who | when | line |
|---|---|---|---|
| st4_01 | Rory | step 1, bus climbs onto dry hill | Why is the sky not wet? |
| st4_02 | Rory | step 1, looking at an oak tree | That tree has not moved once. |
| st4_03 | Rory | step 2, crew passes dry pinecone | Is this a dry land shell? |
| st4_04 | Rory | step 2, locking it in lunchbox | Dry inside. Do not splash it. |
| st4_05 | Rory | step 3, tilting bowl at a bicycle | Why does that fence have two wheels? |
| st4_06 | Rory | step 3, after crew fills bowl | Thanks. My bowl keeps sliding on corners. |
| st4_07 | Rory | step 4, pinecone floats away underwater | Oh. Land goes up. |
| st4_08 | Rory's mom | step 4, watching it disappear | Bring a rock next time, love. |
| st4_09 | Rory | step 4, showing pebble, leaving shell | I did. You can keep the shell. |

---

## 11. Trip 20: the aliens' broken school bus

### Sequence

1. **The discovery (first time a crew reaches Trip 20):** Near the end of Trip 20, while the storm lifts houses into the air and shifts the water, Marge calls over the radio (`t20_rad_01`, `t20_rad_02`). Caught in the storm ahead lies a small, crooked yellow school bus with no wheels and soft green seats.
2. **The box opens:** The Lost and Found lid lifts from the inside. Every alien the crew caught hops out, plus Kevin in his cardboard cap giving one neat salute. They crowd the windscreen staring at their broken bus. One small alien holds up a crumpled drawing of a flying bus.
3. **The choice:** Two levers drop from the overhead rail above the windscreen. With two or three players, every player must hold the same lever together for 3 seconds. No menu appears.
4. **Choice A, Send them home:** The crew hooks the winch to the little bus. Both buses rev into the wind. Short green wings unfold from the alien bus, it lifts out of the storm, flashes its headlights twice, and rises through the clouds.
5. **Choice B, Let them stay:** The bus door opens. The crew stamps real paper bus cards and hands one to each alien. They climb into the regular seats, buckle up, and press their new cards proudly against the glass. From then on, they ride on later trips as proper passengers with real stops.
6. **Straight into Trip 21:** Photographs of your runs pass across the screen. Then Marge speaks the handoff line over the radio, and Trip 21 begins without stopping.

### Trip 20 lines and lever labels

| id | who | when | line |
|---|---|---|---|
| t20_rad_01 | Marge Novak | spotting alien bus on Trip 20 | Hold on. There is another yellow bus stuck in the storm ahead. |
| t20_rad_02 | Marge Novak | spotting alien bus (line 2) | Small seats, no wheels. Looks like theirs. Your call, crew. |
| t20_aln_01 | alien | Lost and Found opens | Hey, that is our bus over there! |
| t20_aln_02 | alien | looking at broken bus | Our driver is going to be mad. |
| t20_aln_03 | alien | holding crumpled card | Sorry we borrowed the dry paper cards. |
| t20_lev_home | lever | left overhead lever | Send them home |
| t20_lev_stay | lever | right overhead lever | Let them stay |
| t20_lev_wait | prompt | one player holding lever alone | Hold together |
| t20_end_a1 | alien | Choice A, bus lifting off | Bye! Keep the spare mittens! |
| t20_end_a2 | alien | Choice A, waving from window | We will bring back your bucket! |
| t20_end_b1 | alien | Choice B, holding real card | Look, my name is spelled right. |
| t20_end_b2 | alien | Choice B, buckling seat belt | I get the window seat next trip. |
| t20_rad_next | Marge Novak | after photos, rolling straight into Trip 21 | Good call, crew. Both pigeons are still here, Trip twenty-one starts now. |

### Captions for photographs of your runs (at most 4 words)

| id | who | when | line |
|---|---|---|---|
| cap_run_01 | caption | Trip 1 photo | Trip 1, Rain Shelter. |
| cap_run_02 | caption | first road trouble | First tree cleared. |
| cap_run_03 | caption | Trip 3 river float | Trip 3, river crossed. |
| cap_run_04 | caption | Trip 6 upstairs window | Upstairs window stop. |
| cap_run_05 | caption | Trip 11 underwater | Kitchen under water. |
| cap_run_06 | caption | Trip 16 air photo | Houses in air. |
| cap_run_07 | caption | Story 1 photo | Kevin checks cards. |
| cap_run_08 | caption | Story 2 photo | Tessa in fog. |
| cap_run_09 | caption | Story 3 photo | Forgotten striped umbrella. |
| cap_run_10 | caption | Story 4 photo | Rory's floating pinecone. |
| cap_run_11 | caption | Trip 20 Choice A photo | Trip 20, lifted off. |
| cap_run_12 | caption | Trip 20 Choice B photo | Trip 20, real cards. |
| cap_run_13 | caption | Workshop photo | Lou's floating tomato tin. |

---

## 12. Captions for 15 alien-family photographs (at most 5 words)

| id | who | when | line |
|---|---|---|---|
| cap_aln_01 | caption | Nolan family missed alien | Nolan dinner, one extra eye. |
| cap_aln_02 | caption | Bates family missed alien | Bates bedtime, hovering blanket. |
| cap_aln_03 | caption | Dunn family missed alien | Dunn portrait, blinking photo. |
| cap_aln_04 | caption | Sato family missed alien | Sato kitchen, floating soup spoon. |
| cap_aln_05 | caption | Pryor family missed alien | Pryor homework, six fingers. |
| cap_aln_06 | caption | Gomez family missed alien | Gomez tea, drinking with eye. |
| cap_aln_07 | caption | Tanner family missed alien | Tanner dock, stuck to ceiling. |
| cap_aln_08 | caption | Okafor family missed alien | Okafor bath, turned into sponge. |
| cap_aln_09 | caption | Linden family missed alien | Linden roof, staring at moon. |
| cap_aln_10 | caption | Varga family missed alien | Varga oven, dry fish bowl. |
| cap_aln_11 | caption | Mercer family missed alien | Mercer shelf, disguised as teapot. |
| cap_aln_12 | caption | Hollis family missed alien | Hollis kitchen, eating the napkin. |
| cap_aln_13 | caption | Lantern House missed alien | Lantern House, one green pillow. |
| cap_aln_14 | caption | Nolan family missed alien 2 | Nolan hallway, stuck to wall. |
| cap_aln_15 | caption | Dunn family missed alien 2 | Dunn sofa, two identical cats. |

---

## 13. Alternatives for the 15 most important lines

| id | current line | alternative A | alternative B |
|---|---|---|---|
| ui_play | Drive | Start run | Turn key |
| rad_t1_01 | Marge here. Two kids missed pickup at Rain Shelter. A pigeon got in. | Marge on dispatch. Hare and moth waiting at Rain Shelter. Roll out. | Trip one, dry streets. Two kids at Rain Shelter, pigeon in my vent. |
| rad_t3_01 | River took the bridge out. Pull the float lever and cross on the water. | Bridge washed away. Pull the big float lever and swim it across. | No bridge at the river today. Hit the float lever, thirty seconds on water. |
| rad_t11_01 | Only roofs left showing. Shut every window before you dive to the front doors. | Town is under now. Check every window latch before you sink to the doors. | Submarine run starts now. Same front doors, twenty feet down. Shut all windows. |
| rad_cgt_01 | Cloud got you. One minute to break out together, everybody grab a job. | Storm caught the bus. Sixty seconds to break clear, nobody stand still. | Inside the wall now. One minute on the clock, pull together and push. |
| mch_hi_03 | Marge told you to leave cold again, did she? Listen to that knock. | Marge rushes you out cold every trip. One day that engine quits. | Hear that rattle? That is what happens when you listen to dispatch. |
| mch_flt_01 | Shop floats fine. I tied corks around my tomato tin just in case. | Workshop is a barge now. Even my tomato bucket has corks on it. | Still open for business, just floating. Mind the sway near my tomato tin. |
| dng_tap_t1 | Excuse me, I dropped my glove outside. | Pardon me, could you hand my hat in? | Hello, your window latch looks loose. |
| dng_sub_t1 | Eyes forward. I heard a shoe squeak. | Sit straight. Somebody blinked too loudly. | No talking. I can hear your coats. |
| k_fld_01 | Look, a carp lives in our mailbox. | Hey, a perch is using our swing. | There is seaweed on our front steps. |
| fam_fsh_01 | Come in, the sink makes nice bubbles. | Inside, love, we hung shells on the hooks. | Nice house, the oven keeps our seaweed warm. |
| a_door_01 | Hello driver, I am seven years. | Good day, I am one standard child. | Hello, I would like one normal seat. |
| a_bus_01 | I ate three whole pencils at lunch. | Yes, I am enjoying this dry bus. | Sitting upright is my favorite hobby. |
| st4_07 | Oh. Land goes up. | Wait, why is land swimming away? | Oh. Dry things float. |
| t20_rad_next | Good call, crew. Both pigeons are still here, Trip twenty-one starts now. | Well handled. Storm keeps coming, roll straight into Trip twenty-one. | Nice work, crew. Kettle can wait, Trip twenty-one starts now. |
