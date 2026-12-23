# Copy for The Bus Game

Every word a player reads or hears in The Bus Game. Matches the endless flooded-town version of `design.md` and `story.md`.

Word rules used throughout:
- Speech bubbles: at most 8 words.
- Radio lines: at most 14 words, at most 2 lines in a row.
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
| ui_wait_title | screen | waiting in garage for friends | Waiting for crew |
| ui_wait_hint | screen | waiting in garage | Friends can join at any stop. |
| ui_wait_ready | button | ready up in garage | Ready |
| ui_wait_solo | button | start without waiting | Drive alone |
| ui_crew_title | screen | picking crew animal | Pick your animal |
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
| ui_stg_3 | button | stage 2 unlocked | Trip 3: Boat |
| ui_stg_5 | button | stage 3 unlocked | Trip 5: Under water |
| ui_stg_7 | button | stage 4 unlocked | Trip 7: In the air |
| ui_stg_9 | button | stage 5 unlocked | Trip 9: Twists |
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
| road_title | sign | two exits out of garage | Pick a road |
| road_easy | sign | left exit, calmer route | Calmer road |
| road_pay | sign | right exit, pays more | Higher pay |
| road_twist | sign | garage door twist picture | no text |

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
| act_mop | prompt | mess on bus floor | no text |
| act_break_fight | prompt | two fighting kids | Take paw |
| act_move_seat | prompt | empty seat while holding kid | Sit here |
| act_wake | prompt | sleeping kid at their stop | Wake up |
| act_bowl_fill | prompt | dry fish kid | Fill bowl |
| act_kid_off | prompt | at kid's home stop | Let off |
| act_horn | prompt | horn button on wheel | no text |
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

### End of trip and end of run

| id | who | when | line |
|---|---|---|---|
| ui_trip_done | screen | ticket between trips | Trip {n} done |
| ui_trip_home | label | ticket count | Kids home |
| ui_trip_lead | label | lead carried to next trip | Lead kept |
| ui_trip_coins | label | coins earned on trip | Coins |
| ui_trip_missed | label | section above alien family photos | Missed |
| ui_trip_next | button | roll into next trip | Next trip |
| ui_run_over | screen | storm ended the run | Run over |
| ui_run_reached | label | main score on run board | Trip {n} |
| ui_run_kids | label | under Trip {n} on run board | {n} kids home |
| ui_run_best | label | record | Best: Trip {n} |
| ui_run_badge | label | badge earned at 10, 25, 50, 100 | Trip {n} badge |
| ui_run_again | button | start again from a stage | Pick stage |
| ui_run_garage | button | open garage shop | Garage |

### Garage shop

| id | who | when | line |
|---|---|---|---|
| shop_title | screen | garage shop | Garage |
| shop_seats | item | more seats | Extra seats |
| shop_floor2 | item | stairs and upper deck | Second floor |
| shop_cocoa2 | item | cocoa machine upgrade | Two-tap cocoa |
| shop_door | item | wider doorway | Wide door |
| shop_winch | item | tow and mud winch | Winch |
| shop_paint | item | bus body colour | Paint |
| shop_curtains | item | bus window curtains | Curtains |
| shop_horns | item | bus horn sounds | Horns |
| shop_buy | button | buy part | Buy |
| shop_equip | button | put owned part on bus | Put on |
| shop_equipped | label | active part | On bus |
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
| leave_body | dialog | confirm leaving run | Your coins, stages, and stories stay safe. Friends can keep driving without you. |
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
| chr_disp | dispatcher | old hound at the garage radio | Marge Novak |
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
| plc_04 | stop | start, shop, and road fork | Bus Garage |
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
| k_cold_02 | kid | cold, wants blanket | I can see my own breath. |
| k_cold_03 | kid | cold, wants blanket | My fingers will not bend right. |
| k_cold_04 | kid | cold, wants blanket | Mom made me wear the thin coat. |
| k_cold_05 | kid | cold, wants blanket | My nose is colder than the glass. |
| k_cold_06 | kid | cold, wants blanket | Somebody left the back window cracked. |
| k_cold_07 | kid | cold, wants blanket | Even my wool socks are cold now. |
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
| k_thirst_07 | kid | tired, wants cocoa | My legs feel like wet noodles. |
| k_thirst_08 | kid | thirsty, wants cocoa | I left my bottle on the bench. |

### Scared of thunder (8)

| id | who | when | line |
|---|---|---|---|
| k_scare_01 | kid | thunder cracks | That one shook my whole seat. |
| k_scare_02 | kid | thunder cracks | I only counted three seconds that time. |
| k_scare_03 | kid | thunder cracks | Can you turn the small light on? |
| k_scare_04 | kid | thunder cracks | Wait, sit right here a minute. |
| k_scare_05 | kid | thunder cracks | Thunder should not be that loud. |
| k_scare_06 | kid | thunder cracks | The sky turned the wrong green. |
| k_scare_07 | kid | thunder cracks | My stomach dropped into my boots. |
| k_scare_08 | kid | thunder cracks | Did lightning just hit our roof? |

### Sick from the bends (8)

| id | who | when | line |
|---|---|---|---|
| k_sick_01 | kid | sharp turn, motion sick | Please stop turning the bus so much. |
| k_sick_02 | kid | sharp turn, motion sick | My lunch is coming back up. |
| k_sick_03 | kid | sharp turn, motion sick | Everything outside is going too fast. |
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
| k_chat_04 | kid | quiet road | My dog knows how to open cupboards. |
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
| k_chat_17 | kid | quiet road | My cat sleeps inside the laundry basket. |
| k_chat_18 | kid | quiet road | I traded my cheese for two grapes. |
| k_chat_19 | kid | quiet road | When I grow up I want keys. |
| k_chat_20 | kid | quiet road | You can count rings on a stump. |

### Arriving home (8)

| id | who | when | line |
|---|---|---|---|
| k_home_01 | kid | bus stops at their house | That is my dad on the porch. |
| k_home_02 | kid | bus stops at their house | Wait, my coat zipper is stuck. |
| k_home_03 | kid | bus stops at their house | I smell onions, it is stew night. |
| k_home_04 | kid | bus stops at their house | Hey, our gate is blue now. |
| k_home_05 | kid | bus stops at their house | Bye, do not lose my drawing. |
| k_home_06 | kid | bus stops at their house | My dog heard the bus brakes. |
| k_home_07 | kid | bus stops at their house | Mom is waving with a wooden spoon. |
| k_home_08 | kid | bus stops at their house | See you next trip, save my seat. |

### Wrongly accused of being an alien (8)

| id | who | when | line |
|---|---|---|---|
| k_acc_01 | kid | crew grabbed a real kid | Excuse me, I have two eyes. |
| k_acc_02 | kid | crew grabbed a real kid | I live on Cedar Lane, ask Mom. |
| k_acc_03 | kid | crew grabbed a real kid | Hey, stop poking my ears! |
| k_acc_04 | kid | crew grabbed a real kid | Do I look green to you? |
| k_acc_05 | kid | crew grabbed a real kid | I am telling Mom you grabbed me. |
| k_acc_06 | kid | crew grabbed a real kid | That is my real nose, let go. |
| k_acc_07 | kid | crew grabbed a real kid | Now you owe me free cocoa. |
| k_acc_08 | kid | crew grabbed a real kid | My card is real, look closer. |

### Pulled in from the storm (8)

| id | who | when | line |
|---|---|---|---|
| k_stm_01 | kid | pulled aboard during storm wave | My umbrella turned inside out! |
| k_stm_02 | kid | pulled aboard during storm wave | I almost lost my left boot. |
| k_stm_03 | kid | pulled aboard during storm wave | A whole bucket flew past my head! |
| k_stm_04 | kid | pulled aboard during storm wave | My bag is full of rainwater. |
| k_stm_05 | kid | pulled aboard during storm wave | The wind tried to steal my hat. |
| k_stm_06 | kid | pulled aboard during storm wave | I was holding onto the mailbox. |
| k_stm_07 | kid | pulled aboard during storm wave | My socks are making squish sounds. |
| k_stm_08 | kid | pulled aboard during storm wave | Wait, did my lunchbox get in? |

### First time on water (8)

| id | who | when | line |
|---|---|---|---|
| k_wat_01 | kid | bus switches to floats, Trip 2 | Where did the road go? |
| k_wat_02 | kid | bus switches to floats, Trip 2 | The wheels folded right up! |
| k_wat_03 | kid | bus switches to floats, Trip 2 | We are driving past our hedge! |
| k_wat_04 | kid | bus switches to floats, Trip 2 | A duck just swam past my window. |
| k_wat_05 | kid | bus switches to floats, Trip 2 | Is the floor supposed to tilt? |
| k_wat_06 | kid | bus switches to floats, Trip 2 | My crayon rolled down the aisle. |
| k_wat_07 | kid | bus switches to floats, Trip 2 | Does the bus have a boat name? |
| k_wat_08 | kid | bus switches to floats, Trip 2 | Look, waves are hitting the door. |

### First time under water (8)

| id | who | when | line |
|---|---|---|---|
| k_sub_01 | kid | bus dives, Trip 5 | Shut the windows, shut the windows! |
| k_sub_02 | kid | bus dives, Trip 5 | Everything outside just turned green. |
| k_sub_03 | kid | bus dives, Trip 5 | A crab is on the windshield. |
| k_sub_04 | kid | bus dives, Trip 5 | Are school buses allowed down here? |
| k_sub_05 | kid | bus dives, Trip 5 | The bubbles go past like snow. |
| k_sub_06 | kid | bus dives, Trip 5 | My ears popped twice. |
| k_sub_07 | kid | bus dives, Trip 5 | There is our front door down there. |
| k_sub_08 | kid | bus dives, Trip 5 | A goldfish is in our kitchen. |

### Kids noticing their town is under water and taking it as normal (10)

| id | who | when | line |
|---|---|---|---|
| k_fld_01 | kid | flooded town, Trips 3-6 | Look, a carp lives in our mailbox. |
| k_fld_02 | kid | flooded town, Trips 3-6 | My bike is still locked down there. |
| k_fld_03 | kid | flooded town, Trips 3-6 | Hey, we can jump straight off roofs. |
| k_fld_04 | kid | flooded town, Trips 3-6 | That stop sign only shows two letters. |
| k_fld_05 | kid | flooded town, Trips 3-6 | I dropped my ruler near the bakery. |
| k_fld_06 | kid | flooded town, Trips 3-6 | Mom hung the wash on the chimney. |
| k_fld_07 | kid | flooded town, Trips 3-6 | Our porch swing is a reef now. |
| k_fld_08 | kid | flooded town, Trips 3-6 | Good, no weeding the yard this week. |
| k_fld_09 | kid | flooded town, Trips 3-6 | That eel took my old rubber ball. |
| k_fld_10 | kid | flooded town, Trips 3-6 | Dad rows to the corner store now. |

### Families at an upstairs window (6)

| id | who | when | line |
|---|---|---|---|
| fam_up_01 | parent | boat at upstairs window, Trips 3-4 | Hold the boat steady, soup is hot. |
| fam_up_02 | parent | boat at upstairs window, Trips 3-4 | Climb through the bedroom window, boots off. |
| fam_up_03 | parent | boat at upstairs window, Trips 3-4 | Mind the window box, I planted herbs. |
| fam_up_04 | parent | boat at upstairs window, Trips 3-4 | Toss the bag up first, thank you. |
| fam_up_05 | parent | boat at upstairs window, Trips 3-4 | Watch the gutter, it wobbles when bumped. |
| fam_up_06 | parent | boat at upstairs window, Trips 3-4 | Pull right under the curtains, stew's ready. |

### Fish families who moved into somebody's kitchen (6)

| id | who | when | line |
|---|---|---|---|
| fam_fsh_01 | fish parent | flooded front door, Trips 5-6 | Come in, the sink makes nice bubbles. |
| fam_fsh_02 | fish parent | flooded front door, Trips 5-6 | We keep our kelp in the oven. |
| fam_fsh_03 | fish parent | flooded front door, Trips 5-6 | Nice kitchen, the fridge blocks cold currents. |
| fam_fsh_04 | fish parent | flooded front door, Trips 5-6 | Thank you, these tiles feel great underwater. |
| fam_fsh_05 | fish parent | flooded front door, Trips 5-6 | Shut the door, eels keep drifting in. |
| fam_fsh_06 | fish parent | flooded front door, Trips 5-6 | Inside, love, I warmed clams on the stove. |

---

## 4. Fish kids (15)

| id | who | when | line |
|---|---|---|---|
| f_dry_01 | fish kid | water bowl running low | My bowl is down to my chin. |
| f_dry_02 | fish kid | water bowl running low | Hey, I am breathing air up here. |
| f_dry_03 | fish kid | water bowl running low | A splash would really help right now. |
| f_dry_04 | fish kid | water bowl running low | My fins are sticking to the glass. |
| f_dry_05 | fish kid | water bowl running low | Do not tilt me, last inch left. |
| f_land_01 | fish kid | looking out at dry land | Why does nothing float up here? |
| f_land_02 | fish kid | looking out at dry land | How do trees stay in one spot? |
| f_land_03 | fish kid | looking out at dry land | Your rain falls down instead of up. |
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
| a_door_06 | alien | holding fake card at door | I enjoy breathing air with my nose. |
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
| a_bus_01 | alien | seated, trying to blend in | Boy, I sure love sitting on chairs. |
| a_bus_02 | alien | seated, trying to blend in | My favorite snack is warm salt. |
| a_bus_03 | alien | seated, trying to blend in | Do you also keep blood inside you? |
| a_bus_04 | alien | seated, trying to blend in | Gravity is working very well today. |
| a_bus_05 | alien | drinking cocoa | I am drinking cocoa with my eye. |
| a_bus_06 | alien | seated, trying to blend in | Watch me do a normal yawn. |
| a_bus_07 | alien | seated, trying to blend in | My knees bend in four ways. |
| a_bus_08 | alien | talking to real kid | Let us trade our shiny lunch meats. |
| a_bus_09 | alien | disguised as fire extinguisher | I am a normal red metal tank. |
| a_bus_10 | alien | copied kid next to it | There were always two of us. |
| a_bus_11 | alien | blanket hovering above it | Blankets float when the wind blows. |
| a_bus_12 | alien | seated, trying to blend in | What a fine day for having skin. |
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
| a_cat_08 | alien | caught after floating cocoa | Okay, the floating cocoa gave it away. |
| a_cat_09 | alien | caught | I only wanted a ride home. |
| a_cat_10 | alien | caught as mop bucket | Wait, I was a great bucket. |

### Inside the Lost and Found box (8)

| id | who | when | line |
|---|---|---|---|
| a_box_01 | alien | inside Lost and Found | Hey, nice yellow scarf down here. |
| a_box_02 | alien | inside Lost and Found | Who lost three left mittens? |
| a_box_03 | alien | inside Lost and Found | It is actually pretty warm in here. |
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

Marge's ongoing pigeon story follows trip numbers and works standalone if a crew starts directly at Trip 3, 5, 7, or 9.

### Opening lines: Trips 1, 2, 3, 5, 7, 9 (3 each)

| id | who | when | line |
|---|---|---|---|
| rad_t1_01 | Marge Novak | Trip 1 start (variant 1) | Marge here. Two kids missed the bus at Rain Shelter. Also a pigeon got in. |
| rad_t1_02 | Marge Novak | Trip 1 start (variant 2) | Dispatch on. Hare and moth waiting at Rain Shelter. Shoo, get off my map. |
| rad_t1_03 | Marge Novak | Trip 1 start (variant 3) | Dry roads for now. Start at Rain Shelter. A pigeon came through my vent. |
| rad_t2_01 | Marge Novak | Trip 2 start (variant 1) | Lower streets flooded overnight. Pull the float lever when the road ends. |
| rad_t2_02 | Marge Novak | Trip 2 start (variant 2) | Water reached West Pier. Watch the mirror too, the aliens learned to copy kids. |
| rad_t2_03 | Marge Novak | Trip 2 start (variant 3) | Half wheels, half boat today. That garage pigeon ate all my lunch crackers. |
| rad_t3_01 | Marge Novak | Trip 3 start (variant 1) | Only roofs left out there. Boat all the way, drop kids at upstairs windows. |
| rad_t3_02 | Marge Novak | Trip 3 start (variant 2) | Town is a lake now. Keep corks handy for leaks and watch the waves. |
| rad_t3_03 | Marge Novak | Trip 3 start (variant 3) | Upstairs windows only today. A wet pigeon just dragged a twig onto my desk. |
| rad_t5_01 | Marge Novak | Trip 5 start (variant 1) | Whole town went under. Shut every window before you dive to the front doors. |
| rad_t5_02 | Marge Novak | Trip 5 start (variant 2) | Submarine run. Fish families moved into the dry kitchens, check your stops. |
| rad_t5_03 | Marge Novak | Trip 5 start (variant 3) | Deep run today. A stray pigeon now owns my dispatch coffee pot. |
| rad_t7_01 | Marge Novak | Trip 7 start (variant 1) | Storm lifted half the houses off their yards. Watch the sky and water. |
| rad_t7_02 | Marge Novak | Trip 7 start (variant 2) | Water is rising and dropping fast out there. Keep your paws near the levers. |
| rad_t7_03 | Marge Novak | Trip 7 start (variant 3) | Porches are drifting past my roof. My dispatch pigeon brought a second pigeon. |
| rad_t9_01 | Marge Novak | Trip 9 start (variant 1) | Everything is mixed up now. Check the picture on the garage door before rolling. |
| rad_t9_02 | Marge Novak | Trip 9 start (variant 2) | Road, water, sky in one trip. Check the garage board before you leave. |
| rad_t9_03 | Marge Novak | Trip 9 start (variant 3) | Still dry up in dispatch. Both pigeons are staring at the storm chart. |

### Opening lines: later trips (12)

| id | who | when | line |
|---|---|---|---|
| rad_lat_01 | Marge Novak | later trip start | Storm is moving faster now. Build your lead from the very first stop. |
| rad_lat_02 | Marge Novak | later trip start | Another load waiting at Oak School. Do not linger at the curb. |
| rad_lat_03 | Marge Novak | later trip start | Watch the mirror right after mischief happens. That is when the eye shows. |
| rad_lat_04 | Marge Novak | later trip start | Same town, new water height. Check which doors are dry before you open. |
| rad_lat_05 | Marge Novak | later trip start | Coffee pot is hot in the back. You are going to want a mug. |
| rad_lat_06 | Marge Novak | later trip start | Check cards fast, crew. Storm cloud is already over the orchard. |
| rad_lat_07 | Marge Novak | later trip start | Wind shifted east. Expect a second strange one to hop on in rain. |
| rad_lat_08 | Marge Novak | later trip start | I swept bay one twice. Bring the bus back with the doors attached. |
| rad_lat_09 | Marge Novak | later trip start | Good lead carried over from last trip. Do not spend it on geese. |
| rad_lat_10 | Marge Novak | later trip start | Both pigeons fell asleep on my logbook. I am guessing the weather now. |
| rad_lat_11 | Marge Novak | later trip start | Busy bell at Oak School. Keep the aisle clear so two can pass. |
| rad_lat_12 | Marge Novak | later trip start | Never saw rain last this many trips. Lights on, roll out. |

### Stage ends (4)

| id | who | when | line |
|---|---|---|---|
| rad_stg_01 | Marge Novak | end of dry/first boat stage (after Trip 2) | Dry streets are gone. Pick your next road out of the garage. |
| rad_stg_02 | Marge Novak | end of boat stage (after Trip 4) | Made it past the roofs. Next storm is putting the whole town under. |
| rad_stg_03 | Marge Novak | end of submarine stage (after Trip 6) | Done under water. Next trip the wind lifts houses, pick your road. |
| rad_stg_04 | Marge Novak | end of Trip 8 stage | Past trip eight. From here on, check the garage door for today's twist. |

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
| rad_brk_03 | Marge Novak | broke out of storm | Light cracked through ahead. You broke free, now finish the stops. |
| rad_brk_04 | Marge Novak | broke out of storm | Back on my screen. Barely made that minute, nice driving. |

### End of a run (6)

| id | who | when | line |
|---|---|---|---|
| rad_end_01 | Marge Novak | run ends in storm | Storm took the road. Engine off, wait it out. Good run, crew. |
| rad_end_02 | Marge Novak | run ends in storm | That is as far as the bus goes tonight. Count your kids home. |
| rad_end_03 | Marge Novak | run ends in storm | Run is over. Coins and stories stay safe, pick your stage next time. |
| rad_end_04 | Marge Novak | run ends in storm | Storm won that round. Hang the wet coats up and check the photos. |
| rad_end_05 | Marge Novak | run ends in storm | Good number on the board. Dry the seats before you head back out. |
| rad_end_06 | Marge Novak | run ends in storm | Wind pinned the bus. Nothing lost that matters, start from your stage later. |

### Twists from story.md (7)

| id | who | when | line |
|---|---|---|---|
| rad_tw_01 | Marge Novak | twist: all hedgehogs | Every kid on today's sheet is a hedgehog. Watch your paws in the aisle. |
| rad_tw_02 | Marge Novak | twist: birthday cake | Someone's birthday today. Keep that cake upright or you answer to their mom. |
| rad_tw_03 | Marge Novak | twist: power cut | Power cut in town. Dash lamps are dim, keep the night light working. |
| rad_tw_04 | Marge Novak | twist: all kids asleep | Every kid fell asleep before pickup. Wake them up at the right door. |
| rad_tw_05 | Marge Novak | twist: class trip (2x kids) | Class trip today, twice the kids. Hope somebody bought extra seats. |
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
| rad_air_01 | Marge Novak | Trip 7, houses in air | Houses are drifting past the wires. Watch your roof clearance. |

---

## 7. Families at the door

### Normal (12)

| id | who | when | line |
|---|---|---|---|
| fam_ok_01 | parent | kid arrives on time | Come in, the soup is nearly done. |
| fam_ok_02 | parent | kid arrives on time | Take your wet boots off right there. |
| fam_ok_03 | parent | kid arrives on time | Thanks, drive safe out there tonight. |
| fam_ok_04 | parent | kid arrives on time | Wash your paws, dinner is on. |
| fam_ok_05 | parent | kid arrives on time | Oh good, I just drained the pasta. |
| fam_ok_06 | parent | kid arrives on time | Leave the bag by the heater, love. |
| fam_ok_07 | parent | kid arrives on time | Thank you, keep the raincoat dry. |
| fam_ok_08 | parent | kid arrives on time | In you go, bread is out. |
| fam_ok_09 | parent | kid arrives on time | Wait, is that your coat or Sam's? |
| fam_ok_10 | parent | kid arrives on time | Come eat before the potatoes go cold. |
| fam_ok_11 | parent | kid arrives on time | Thanks a lot, rough wind today. |
| fam_ok_12 | parent | kid arrives on time | Inside, inside, you are letting heat out. |

### Bus came late (6)

| id | who | when | line |
|---|---|---|---|
| fam_late_01 | parent | bus arrives late | Thank goodness, the stew boiled down twice. |
| fam_late_02 | parent | bus arrives late | I kept your plate in the oven. |
| fam_late_03 | parent | bus arrives late | Rough road tonight? Come get dry. |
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

*(For families at upstairs windows and fish families in flooded kitchens, see Part 3.)*

---

## 8. The four small stories

Each story runs four or five steps across trips, saved across runs. Missing a step simply brings it back on a later trip.

### Story 1: Kevin, the alien with the worst disguise (5 steps)

**Arc:** On some trips, Kevin shows up in a worse disguise with a crooked tape badge reading `KEVIN`. Crew can grab him or let him ride. The turn on step 4: he arrives in the rain with no disguise at all to return Mina's dropped lunchbox and boot, then climbs into Lost and Found on his own.

**Steps:**
1. **Step 1 (an early trip, Oak School):** Kevin stands in line wearing two rubber boots on his head like ears. His card is drawn in crayon. Crew grabs him for the box, or lets him ride (he sits upright copying how real kids sit).
2. **Step 2 (a later trip, Oak School):** Kevin wears a raincoat taped from yellow shopping bags and a cardboard cap, holding a paper steering wheel. He tries to check the card of the kid behind him. Crew grabs him or lets him sit behind the driver.
3. **Step 3 (a later trip, Oak School):** Kevin waddles up disguised as a stack of three lunchboxes with two paper eyes taped to the top lid. Crew grabs him or lets him ride.
4. **Step 4 (a later trip, roadside stop — the turn):** Kevin stands alone in the rain with no disguise, holding Mina's dropped lunchbox and left boot. Crew opens the door. He sets both neatly on the front step, walks past the seats, climbs into the Lost and Found box himself, and pulls the lid halfway shut.
5. **Step 5 (a later trip, inside the bus — unspoken ending):** When Kevin rides again or peeks out of the box, he straightens his cardboard driver cap and gives the driver one crisp salute. No speech.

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

**Arc:** Ira (hare, 7) and Tessa (moth, 6) wait at Rain Shelter on Trip 1. Ira acts like the tough boss carrying a dead brass flashlight; Tessa keeps drifting toward bright lights. The turn on step 3 (a foggy boat trip): Ira freezes up in the fog, and quiet Tessa takes the lit flashlight to the front glass and guides the bus to the Bell Tower lantern.

**Steps:**
1. **Step 1 (Trip 1, Rain Shelter):** Ira holds up both cards like a tiny inspector while Tessa tries to hug the warm bus headlight. On board, Ira gives Tessa his scarf while shivering and insisting he is warm.
2. **Step 2 (a later trip):** Ira bangs his dead brass flashlight on his knee all trip. Tessa sneaks up to stare at the glowing speedometer. Crew can hand Ira a spare battery from the glovebox (or switch on the night light). He clicks it on and claims he fixed it by knocking.
3. **Step 3 (a foggy boat trip — the turn):** Heavy fog swallows the flooded rooftops. The horn echoes back; Ira flattens his ears and hides behind his seat. Tessa takes Ira's lit flashlight, walks up to the front glass, and points out the blinking Bell Tower light so the crew finds the channel.
4. **Step 4 (a later trip, Lantern House):** Albert Doyle opens the door. Tessa hands the flashlight back to Ira. Ira steps aside so Tessa goes in first, then tapes a small cut-paper lantern onto the bus door glass before running up the steps.
5. **Step 5 (a later trip — unspoken ending):** Ira and Tessa ride side by side sharing one blanket. The brass flashlight stays tucked inside Ira's bag.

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
| st2_12 | Tessa | step 4, grinning at crew | Look on your glass when it rains. |

---

### Story 3: Mrs. Helen Park, the teacher who forgets things (5 steps)

**Arc:** On some trips at Oak School, Mrs. Helen Park leans in to count heads and leaves something behind. The crew assumes she is scatterbrained. The turn on step 4: she was secretly measuring the crew's shoulders to knit them a huge yellow scarf. She smugly claims she never forgets anything, then walks straight into the rain leaving her own umbrella against the bus door.

**Steps:**
1. **Step 1 (an early trip, Oak School):** Mrs. Park leans in to count heads and stretches a cloth measuring tape across the front seat rail, leaving it on the dashboard. Crew can keep it on the dash.
2. **Step 2 (a later trip, Oak School):** Mrs. Park eyes the driver's shoulders while nodding and leaves three big wooden coat buttons in the coin tray. If crew holds them out, she waves them off.
3. **Step 3 (a later trip, Oak School):** Mrs. Park sets a half-knitted, enormously wide yellow wool scarf on the first seat, still on the needles — far too big for an owl.
4. **Step 4 (a later trip, Oak School — the turn):** Mrs. Park climbs one step, finishes the last stitch, drapes the huge yellow scarf over the steering column, tells the crew she never forgets a thing, and walks straight into the downpour leaving her striped umbrella propped against the door.
5. **Step 5 (a later trip, Oak School — unspoken ending):** She leans in to count heads, spots her striped umbrella standing inside the bus, blinks once, and pretends she meant to leave a spare for the crew too.

**What stays in the bus:** Mrs. Park's striped umbrella standing by the door, and the big yellow knitted scarf looped behind the driver. Photo on the wall: Mrs. Park walking into the rain while her umbrella leans on the bumper.

| id | who | when | line |
|---|---|---|---|
| st3_01 | Mrs. Helen Park | step 1, leaving measuring tape | Just checking seat width. Drive safely now. |
| st3_02 | Mrs. Helen Park | step 2, leaving wooden buttons | Mind the mud. Broad shoulders you have. |
| st3_03 | Mrs. Helen Park | step 2, if crew holds buttons out | Keep those safe for me, dear. |
| st3_04 | Mrs. Helen Park | step 3, leaving huge yellow scarf | Oh, my yarn again. I must rush. |
| st3_05 | Mrs. Helen Park | step 4, draping finished scarf on bus | Fits right. Raincoats always leak at collars. |
| st3_06 | Mrs. Helen Park | step 4, smiling on bottom step | People think I forget things. I don't. |
| st3_07 | kid | step 4, pointing at bus door | Mrs. Park, your umbrella is still here. |
| st3_08 | Mrs. Helen Park | step 5, spotting umbrella on later trip | Oh good, you kept my spare dry. |

---

### Story 4: Rory, the fish kid who never saw land (5 steps)

**Arc:** Rory (goldfish, 7) moved with his family into the flooded Old Bakery kitchen. On trips where the bus climbs back onto dry streets (or up to hilltop Oak School), he studies ordinary dry-land objects with total seriousness. The turn on step 4: back under water at the Old Bakery door, he opens his waterproof lunchbox to show his mother the dry pinecone the crew gave him, and it shoots straight up toward the surface like a cork.

**Steps:**
1. **Step 1 (first underwater-to-hilltop trip):** As the bus climbs out of the water toward Oak School, Rory presses his bowl to the window and stares at an ordinary wet oak tree as if it is a monster.
2. **Step 2 (a later trip, dry road trouble):** While the crew clears a fallen tree outside, Rory taps the glass. A crew member can pick up a fallen dry pinecone and pass it to him; he locks it inside his waterproof lunchbox.
3. **Step 3 (a later trip, dry hilltop stop):** Rory leans so far sideways staring at a bicycle parked against a fence that half his bowl spills. Crew tops up his bowl.
4. **Step 4 (a later underwater trip, Old Bakery door — the turn):** Out through the back lock, Rory swims to his mother outside the flooded bakery kitchen and snaps open his waterproof lunchbox. The dry pinecone shoots straight up past the streetlamp out of sight. Both goldfish stare up into the green dark. Quiet beat. Rory pulls a heavy grey pebble from his pocket and sets a small pink spiral shell on the bus sill.
5. **Step 5 (a later trip — unspoken ending):** Rory's mother taps the pebble onto the bakery doorframe so it stays put, and Rory waves once through the glass without a word.

**What stays in the bus:** A small pink spiral shell wedged beside the dashboard clock. Photo on the wall: a dry pinecone shooting upward past a flooded streetlamp while Rory and his mother look straight up.

| id | who | when | line |
|---|---|---|---|
| st4_01 | Rory | step 1, bus climbs onto dry hill | Why is the sky not wet? |
| st4_02 | Rory | step 1, looking at an oak tree | That tree has not moved once. |
| st4_03 | Rory | step 2, crew passes dry pinecone | Is this a dry land shell? |
| st4_04 | Rory | step 2, locking it in lunchbox | Dry inside. Do not splash it. |
| st4_05 | Rory | step 3, tilting bowl at a bicycle | Why does that fence have two wheels? |
| st4_06 | Rory | step 3, after crew fills bowl | Thanks. Land is heavier than I thought. |
| st4_07 | Rory | step 4, pinecone floats away underwater | Oh. Land goes up. |
| st4_08 | Rory's mom | step 4, watching it disappear | Bring a rock next time, love. |
| st4_09 | Rory | step 4, showing pebble, leaving shell | I did. You can keep the shell. |

---

## 9. Trip 8: the aliens' broken school bus

### Sequence

1. **The discovery (first time a crew reaches Trip 8):** Near the end of Trip 8, while the storm shifts water and lifts houses into the air, Marge calls over the radio (`t8_rad_01`, `t8_rad_02`). Caught in the storm ahead lies a small, crooked yellow school bus with no wheels and soft green seats.
2. **The box opens:** The Lost and Found lid lifts from the inside. Every alien the crew caught hops out — plus Kevin in his cardboard cap, giving one neat salute. They crowd the windscreen staring at their broken bus. One small alien holds up a crumpled drawing of a flying bus.
3. **The choice:** Two levers drop from the overhead rail above the windscreen. With two or three players, every player must hold the same lever together for 3 seconds. No menu appears.
4. **Choice A — Send them home:** The crew hooks the winch to the little bus. Both buses rev into the wind. Short green wings unfold from the alien bus, it lifts out of the storm, flashes its headlights twice, and rises through the clouds.
5. **Choice B — Let them stay:** The bus door opens. The crew stamps real paper bus cards and hands one to each alien. They climb into the regular seats, buckle up, and press their new cards proudly against the glass. From then on, they ride on later trips as proper passengers with real stops.
6. **Straight into Trip 9:** Photographs of your runs pass across the screen. Then Marge speaks the handoff line over the radio, and Trip 9 begins without stopping.

### Trip 8 lines and lever labels

| id | who | when | line |
|---|---|---|---|
| t8_rad_01 | Marge Novak | spotting alien bus on Trip 8 | Hold on. There is another yellow bus stuck in the storm ahead. |
| t8_rad_02 | Marge Novak | spotting alien bus (line 2) | Small seats, no wheels. Looks like theirs. Your call, crew. |
| t8_aln_01 | alien | Lost and Found opens | Hey, that is our bus over there! |
| t8_aln_02 | alien | looking at broken bus | Our driver is going to be mad. |
| t8_aln_03 | alien | holding crumpled card | Sorry we borrowed the dry paper cards. |
| t8_lev_home | lever | left overhead lever | Send them home |
| t8_lev_stay | lever | right overhead lever | Let them stay |
| t8_lev_wait | prompt | one player holding lever alone | Hold together |
| t8_end_a1 | alien | Choice A, bus lifting off | Bye! Keep the spare mittens! |
| t8_end_a2 | alien | Choice A, waving from window | We will bring back your bucket! |
| t8_end_b1 | alien | Choice B, holding real card | Look, my name is spelled right. |
| t8_end_b2 | alien | Choice B, buckling seat belt | I get the window seat next trip. |
| t8_rad_next | Marge Novak | after photos, rolling straight into Trip 9 | Good call, crew. Storm is not done, Trip nine is up next. |

### Captions for photographs of your runs (at most 4 words)

| id | who | when | line |
|---|---|---|---|
| cap_run_01 | caption | Trip 1 photo | Trip 1, Rain Shelter. |
| cap_run_02 | caption | first road trouble | First tree cleared. |
| cap_run_03 | caption | Trip 2 boat photo | Trip 2, bus floats. |
| cap_run_04 | caption | Trip 3 upstairs window | Upstairs window stop. |
| cap_run_05 | caption | Trip 5 underwater photo | Kitchen under water. |
| cap_run_06 | caption | Trip 7 air photo | Houses in air. |
| cap_run_07 | caption | Story 1 photo | Kevin checks cards. |
| cap_run_08 | caption | Story 2 photo | Tessa in fog. |
| cap_run_09 | caption | Story 3 photo | Forgotten striped umbrella. |
| cap_run_10 | caption | Story 4 photo | Rory's floating pinecone. |
| cap_run_11 | caption | Trip 8 Choice A photo | Trip 8, lifted off. |
| cap_run_12 | caption | Trip 8 Choice B photo | Trip 8, real cards. |
| cap_run_13 | caption | Dispatch photo | Marge's pigeons stayed. |

---

## 10. Captions for 15 alien-family photographs (at most 5 words)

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

## 11. Alternatives for the 15 most important lines

| id | current line | alternative A | alternative B |
|---|---|---|---|
| ui_play | Drive | Start run | Turn key |
| rad_t1_01 | Marge here. Two kids missed the bus at Rain Shelter. Also a pigeon got in. | Marge on dispatch. Hare and moth waiting at Rain Shelter. Roll out. | Trip one, dry streets. Two kids at Rain Shelter, pigeon in my vent. |
| rad_t5_01 | Whole town went under. Shut every window before you dive to the front doors. | Town is underwater now. Check every window latch before you sink. | Submarine run. Same front doors, just twenty feet down. Shut all windows. |
| rad_cgt_01 | Cloud got you. One minute to break out together, everybody grab a job. | Storm caught the bus. Sixty seconds to break clear, nobody stand still. | Inside the wall now. One minute on the clock, pull together and push. |
| rad_tw_02 | Someone's birthday today. Keep that cake upright or you answer to their mom. | Birthday cake on board today. Take every bend like you baked it yourself. | Kid's birthday on this route. Do not tip the cake or hear from Mom. |
| k_fld_01 | Look, a carp lives in our mailbox. | Hey, a perch is using our swing. | There is seaweed on our front steps. |
| fam_up_01 | Hold the boat steady, soup is hot. | Watch the sill, I just mopped upstairs. | Climb straight over the bed, dinner's ready. |
| fam_fsh_01 | Come in, the sink makes nice bubbles. | Inside, love, we hung shells on the hooks. | Nice house, the oven keeps our seaweed warm. |
| k_acc_01 | Excuse me, I have two eyes. | Hey, count my eyes before you grab. | I am not slime, let go. |
| a_door_01 | Hello driver, I am seven years. | Good day, I am one standard child. | Hello, I would like one normal seat. |
| a_bus_01 | Boy, I sure love sitting on chairs. | Yes, I am enjoying this dry bus. | Sitting upright is my favorite hobby. |
| fam_aln_01 | In you go, why are you so wet? | Come eat, you look awfully shiny tonight. | Inside, love, did you roll in moss? |
| st1_10 | Small spiky one dropped these back there. | The pointy kid left her boot outside. | Found a lunchbox in the ditch. |
| st4_07 | Oh. Land goes up. | Wait, why is land swimming away? | Oh. Dry things float. |
| t8_rad_next | Good call, crew. Storm is not done, Trip nine is up next. | Well handled. Both pigeons approve. Roll straight into Trip nine. | Nice work, crew. Kettle can wait, Trip nine starts now. |
