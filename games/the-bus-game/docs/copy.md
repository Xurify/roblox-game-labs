# Copy for The Bus Game

Every word a player reads or hears in The Bus Game. Matches `design.md`, `story.md`, `dangers.md`, `wear.md`, `people.md`, and `docs/design/GAME-COPY.md` (endless flooded town, five-trip stages, mechanic workshop, dangers, courage, gas, breakdowns, drying rack, shift report, and the boss).

Word rules used throughout:
- American English on screen (`color`, `tire`, `gas`, `hood`, `curb`, `candy`).
- Routine lines stay plain and warm so real jokes and strange moments stand out.
- Spoken voice: everybody real (kids, fish kids, families, Marge, Lou, Arthur Cole, June, Ira, Tessa, Rory, Albert Doyle, Mrs. Park, the kid in the costume) speaks with contractions and the way people talk out loud. ONLY fakes, Nikita, the false boss, the Tapper, the Substitute, and the Hitchhiker's sign never contract.
- Speech bubbles (kids, fish kids, aliens, families, the boss, talking dangers): at most 8 words.
- Radio lines (dispatcher) and mechanic lines: aim for 6 to 10 words (at most 14 words), one fact per line, at most 2 lines in a row.
- Shift report remarks (`rep_*`): at most 8 words, always about something that really happened, never an insult.
- Log book rules: at most 10 words, scribbled by a driver with a paw.
- Next-step plates (`job_*`): at most 5 words, start with a verb.
- Masking-tape notes (`note_*`) and crayon thank-you drawings (`thx_*`): at most 5 words.
- Object labels (`about_*`): two short parts (`Name: state` and use, separated by `\n`), at most 3 words each.
- Courage reason tags (`why_*`): 1 or 2 words, no numbers.
- Urgent list (`urg_*`): at most 3 words.
- Run-ended sentences (`ui_lost_*`): one plain sentence, at most 8 words.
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
| ui_crew_stripe | label | picking coat stripe color | Coat stripe |
| ui_crew_swatch | button | colour swatches | no text |
| ui_crew_confirm | button | confirm animal and stripe | Put on coat |

### Starting again from a stage

| id | who | when | line |
|---|---|---|---|
| ui_stg_title | screen | choosing starting stage | Start from a stage |
| ui_stg_1 | screen | stage 1 | Bus |
| ui_stg_6 | screen | stage 2 | Boat |
| ui_stg_11 | screen | stage 3 | Submarine |
| ui_stg_16 | screen | stage 4 | Blimp |
| ui_stg_21 | screen | stage 5 | All of them |
| ui_stg_do_1 | screen | stage 1 chosen | The streets are dry. Bring the kids home. |
| ui_stg_do_6 | screen | stage 2 chosen | The streets are flooded. Plug the leaks. |
| ui_stg_do_11 | screen | stage 3 chosen | The houses are under water. Shut every window. |
| ui_stg_do_16 | screen | stage 4 chosen | The houses are in the sky. Keep the burner lit. |
| ui_stg_do_21 | screen | stage 5 chosen | Every trip has a surprise. |
| ui_stg_trips | label | small print over the name | Trips {a} to {b} |
| ui_stg_on | label | small print, the last stage | Trip {a} on |
| ui_stg_best | label | best trip of this crew, in this stage | Best: trip {n} |
| ui_stg_lock | label | locked stage | Finish trip {n} |
| ui_back | button | leave a screen | Back |

### The yard of the depot, where a bus is the group

| id | who | when | line |
|---|---|---|---|
| ui_others | button | title screen, second button | With others |
| ui_yard_friends | label | plate over the door, bus shut for others | Friends |
| ui_yard_hello | label | arriving in the yard | Get on a bus. |
| ui_yard_full | label | fifth player at the door | This bus is full. |
| ui_yard_shut | label | stranger at a shut bus | This bus is for friends. |
| ui_yard_leaving | label | bus is about to go | This bus is leaving. |
| ui_yard_leaves | label | everybody sits | Leaving in {n} |
| ui_yard_going | label | group is on its way | Here we go. |
| ui_yard_refused | label | way to the new server failed | That did not work. Try again. |
| ui_yard_noinvite | label | inviting is not possible here | You cannot invite anybody here. |
| act_yard_sit | button | free seat in the yard | Sit |
| act_yard_wheel | button | free driver's seat in the yard | Take the wheel |
| act_yard_drive | button | at the wheel in the yard | Drive |
| act_yard_stand | button | sitting in the yard | Stand |
| act_yard_shut | button | first on board, at the door | Friends only |
| act_yard_open | button | first on board, bus is shut | Let anyone in |
| act_yard_invite | button | board with the town | Invite friends |
| act_yard_alone | button | Lou's workshop door | Drive alone |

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
| hud_storm | gauge | seconds the storm is behind the bus | Storm |
| hud_caught | gauge | inside the storm: seconds left to get out | In the storm |
| hud_fuel | gauge | tank low or filling | Gas |
| hud_courage | gauge | courage below 50 | Courage |
| hud_kids | gauge | at a stop and just after | Kids home |
| hud_calls | gauge | after a parent rings, and from 3 on | Angry calls |
| hud_seconds | gauge | storm | {n} s |
| hud_of | gauge | kids and calls | {n}/{m} |
| hud_horn | key hint | at the wheel until used, and on the controls page | Horn |
| hud_break_out | timer | 60-second escape window | Break out: {n}s |
| hud_broke_free | banner | escaped storm cloud (sky clears + radio) | no text |
| road_title | sign | two exits out of workshop | Pick a road |
| road_easy | sign | left exit, calmer route | Calmer road |
| road_pay | sign | right exit, pays more | Higher pay |
| road_twist | sign | workshop door twist picture | no text |

### Action prompts

| id | who | when | line |
|---|---|---|---|
| act_drive | prompt | standing by wheel | Drive bus |
| act_leave_wheel | prompt | seated at wheel | Leave wheel |
| act_door_open | prompt | bus door closed | Open door |
| act_door_close | prompt | bus door open | Close door |
| act_card_accept | prompt | checking card at door | Let kid on |
| act_card_stop | prompt | checking card at door | Stop fake card |
| act_point | prompt | pointing at object or kid | Point here |
| act_suspect | prompt | placing question mark | Mark as suspect |
| act_grab | prompt | grabbing a suspect | Catch fake |
| act_check_card | prompt | a kid in its seat: it holds up its card | Check card |
| act_grab_kid | prompt | while you look at its card | Grab |
| act_leave | prompt | while you look at its card: it is fine | Leave |
| act_box | prompt | holding caught alien by box | Put fake in box |
| act_sorry | prompt | wrongly accused kid | Say sorry |
| act_blanket_take | prompt | blanket shelf | Take blanket |
| act_blanket_give | prompt | holding blanket by cold kid | Give blanket |
| act_cocoa_pour | prompt | cocoa machine | Pour cocoa |
| act_cocoa_give | prompt | holding cocoa by kid | Give cocoa |
| act_coffee | prompt | coffee pot | no text |
| act_sit_comfort | prompt | empty seat beside scared kid | Sit beside kid |
| act_night_light | prompt | dashboard switch | Night light |
| act_bag_give | prompt | holding paper bag by sick kid | no text |
| act_mop | prompt | mess or wet prints on floor | Mop puddle |
| act_sweep | prompt | crumbs, a wrapper or a tissue on the floor | Sweep up |
| act_wipe_seat | prompt | something sticky on a seat | Wipe seat |
| act_broom_take | prompt | broom beside the door | Take broom |
| act_rag_take | prompt | cloth beside the door | Take cloth |
| act_break_fight | prompt | two fighting kids | Break up fight |
| act_move_seat | prompt | empty seat while holding kid | Sit here |
| act_wake | prompt | sleeping kid at their stop | Wake kid up |
| act_cake_fix | prompt | cake on its table leans | Straighten |
| act_wipe | prompt | misty mirror | Wipe |
| act_case_take | prompt | the case with the pencils, on its shelf or on a bench | Take |
| act_draw_give | prompt | give the case, the lost pencil or a sheet to a kid | Give |
| act_draw_take | prompt | a kid holds up its finished picture | Take |
| act_draw_pencil | prompt | a pencil on the floor | Pick up |
| act_draw_sharpen | prompt | a kid whose pencil broke | Sharpen |
| act_draw_light | prompt | the small lamp beside a kid that draws | Light on |
| act_draw_hang | prompt | a free place on the wall, with a picture in your paws | Hang up |
| act_lap_take | prompt | kid with another kid's bag | Take bag |
| act_lap_give | prompt | holding a bag by a kid | Give bag |
| act_own_take | prompt | a kid's thing, or a tool on a shelf | Take |
| act_shelf_put | prompt | something in the paws under an empty shelf | Put up |
| act_own_give | prompt | holding a kid's thing by a kid that misses one | Give back |
| act_bowl_fill | prompt | dry fish kid | Fill bowl |
| act_kid_off | prompt | at kid's home stop | Let off |
| act_horn | prompt | horn button on wheel | no text |
| act_curtain | prompt | bus window curtain | Draw curtain |
| act_shush | prompt | kid during Substitute | Shush |
| act_free_det | prompt | kid in back-row detention | Free kid |
| act_exting | prompt | holding fire extinguisher by fire | Put out fire |
| act_lights_off | prompt | master light switch | Lights off |
| act_lights_on | prompt | master light switch | Lights on |
| act_broom | prompt | broom by hull arms | Tickle |
| act_duck | prompt | crouch below window sill | Duck |
| act_relight | prompt | unlit ceiling lamp | Relight lamp |
| act_logbook | prompt | driver's log book | Open log |
| act_saw | prompt | fallen tree, holding saw | Saw fallen tree |
| act_jack | prompt | flat tire | Lift bus |
| act_wheel | prompt | flat tire | Swap wheel |
| act_mud_push | prompt | bus stuck in mud | Push |
| act_plank | prompt | mud or hole in bridge | Lay plank |
| act_geese | prompt | bread by geese on road | Toss bread |
| act_water_bonnet | prompt | bucket by steaming hood | Cool engine |
| act_storm_pull | prompt | kid outside during storm | Pull in |
| act_rope_pull | prompt | crew member left outside | Pull rope |
| act_hatch_open | prompt | round door at the back, shut | Open hatch |
| act_hatch_shut | prompt | round door at the back, open | Close hatch |
| act_rope_throw | prompt | a kid runs after the bus, hatch open | Throw rope |
| act_window_shut | prompt | open window | Close window |
| act_lever_boat | prompt | boat lever | Switch to boat |
| act_lever_sub | prompt | submarine lever | Dive |
| act_lever_up | prompt | submarine lever, back to the top | Surface |
| act_lever_blimp | prompt | blimp lever | Blimp |
| act_burner | prompt | the fire under the balloon | Feed fire |
| act_sew | prompt | an open seam, at the roof hatch | Patch |
| act_sack | prompt | a gust pushes down, at the roof hatch | Drop sand |
| act_lever_home | prompt | trip 20, the lever on the left | Bring them home |
| act_lever_stay | prompt | trip 20, the lever on the right | Let them go |
| act_story_give | prompt | a battery for Ira, the buttons for Mrs. Park | Give |
| act_story_clasp | prompt | the dock, Lana's bowl | Close the clasp |
| act_story_tape | prompt | Lana's cracked bowl | Tape it |
| act_story_hang | prompt | the picture the Kyutis drew | Hang it up |
| act_story_lamp | prompt | the dark door | Hold the lamp |
| act_story_proof | prompt | what a fake has lost, beside Greta | Pick it up |
| act_story_drawing | prompt | Greta's notebook | Look |
| act_story_back | prompt | beside Nika, on her one paw | Give it back |
| act_story_keep | prompt | beside Nika, on her other paw | Keep it |
| act_story_tell | prompt | at Marge, the boss or June, after a sighting | Tell them |
| act_aloft | prompt | kid floating under the ceiling | Pull down |
| act_strap | prompt | something loose on the roof, at the roof hatch | Tie it down |
| act_mend | prompt | broken school bus of the fakes | Fix |
| act_cork | prompt | leak in boat or sub | no text |
| act_pump | prompt | water pump in sub | Pump |
| act_periscope | prompt | periscope in sub | no text |
| act_back_lock | prompt | submarine back lock | Open lock |
| act_part_carry | prompt | bought part in workshop | Carry part |
| act_part_bolt | prompt | chalk outline on bus | Bolt part on |
| act_crane | prompt | lift crane in workshop | Use crane |
| act_sit_depart | prompt | bus seat in workshop | Sit to leave |
| act_drink | prompt | drinking cocoa yourself for courage | Drink cocoa |
| act_getup | prompt | pulling a curled-up teammate open | Pull friend up |
| act_giveback | prompt | holding out paw to costume kid | Take item back |
| act_nozzle | prompt | gas pump filler | Put nozzle in |
| act_nozzle_out | prompt | full gas nozzle | Take nozzle out |
| act_knock | prompt | station restroom door | Knock on door |
| act_can | prompt | gas can by filler | Pour gas |
| act_sing | prompt | start bus song for courage | Sing bus song |
| act_unjam | prompt | jammed bus door | Free jammed door |
| act_bulb | prompt | dead headlamp | Swap headlamp bulb |
| act_carry | prompt | kid woken at their stop, or the other paw of a kid a friend leads | Take hand |
| act_handover | prompt | kid by the paw, at the parent | Let off |
| act_putdown | prompt | kid by the paw | Let go |
| act_foam | prompt | holding extinguisher by a friend | Spray friend |
| act_put_friend | prompt | holding a friend by Lost and Found | Put friend in box |
| act_stay | prompt | hold on leaving kid at door | Ask to stay |
| act_lid | prompt | hold on rattling Lost and Found lid | Hold lid shut |
| act_damp_take | screen | prompt | Pick up wet blanket |
| act_rack_hang | screen | prompt | Hang on drying rack |
| act_rack_aside | screen | prompt | Push blankets aside |
| act_cocoa_take | screen | prompt | Take cocoa |
| act_ext_take | screen | prompt | Take extinguisher |
| act_spray | screen | prompt | Spray foam |
| act_put_back | screen | prompt | Put back |
| act_mop_take | screen | prompt | Take mop |
| act_curtain_shut | screen | prompt | Close curtain |
| act_curtain_open | screen | prompt | Open curtain |
| act_candy | screen | prompt | Give candy |
| act_medicine_take | screen | prompt | Medicine |
| act_medicine_give | screen | prompt | Give |
| grp_dark | screen | what a kid will tell at home | Lamp was out |
| grp_mess | screen | what a kid will tell at home | Puddle by feet |
| grp_cold | screen | what a kid will tell at home | Too cold |
| grp_hot | screen | what a kid will tell at home | Too hot |
| grp_ignored | screen | what a kid will tell at home | Nobody helped |
| grp_fight | screen | what a kid will tell at home | Had a fight |
| grp_scared | screen | what a kid will tell at home | Scared and alone |
| urg_complain | urgent | kid getting off next has a complaint | Kid getting off will complain. Give candy. |
| rad_call_dark_1 | Marge Novak | parents have called the school | Parent just called in because their kid's lamp was out. |
| rad_call_dark_2 | Marge Novak | parents have called the school | School's on the line about a dead lamp on board. |
| rad_call_mess_1 | Marge Novak | parents have called the school | Parent just called about a puddle right by their kid's boots. |
| rad_call_mess_2 | Marge Novak | parents have called the school | That stop's calling in about a wet mess on your floor. |
| rad_dirty_1 | Marge Novak | kids rode in a filthy bus, once a trip, no call for the record | A parent asked if we transport kids or leftovers. |
| rad_dirty_2 | Marge Novak | kids rode in a filthy bus, once a trip | Somebody's mom found our floor on her kid's boots. |
| rad_dirty_3 | Marge Novak | kids rode in a filthy bus, once a trip | Your bus came up on the phone. Bring a mop. |
| rad_call_cold_1 | Marge Novak | parents have called the school | Parent called saying their kid's freezing after that ride. |
| rad_call_cold_2 | Marge Novak | parents have called the school | Just heard from that house. Their kid's still shivering. |
| rad_call_hot_1 | Marge Novak | parents have called the school | Parent called saying it's way too hot inside your bus. |
| rad_call_hot_2 | Marge Novak | parents have called the school | That house just called. Their kid came home sweating. |
| rad_call_ignored_1 | Marge Novak | parents have called the school | Parent called because nobody answered when their kid needed help. |
| rad_call_ignored_2 | Marge Novak | parents have called the school | School's calling in, said their kid waited and nobody came. |
| rad_call_fight_1 | Marge Novak | parents have called the school | Parent's upset on the phone about a fight on board. |
| rad_call_fight_2 | Marge Novak | parents have called the school | That last stop called in about two kids fighting. |
| rad_call_scared_1 | Marge Novak | parents have called the school | Parent called saying their kid sat scared and alone. |
| rad_call_scared_2 | Marge Novak | parents have called the school | School's on the line. That kid was left scared alone. |
| rad_call_warn | Marge Novak | parents have called the school | Third call. The boss sent a warning and took thirty coins. |
| rad_call_last | Marge Novak | parents have called the school | That's four calls on your record. One more and you're fired. |
| rad_call_fired | Marge Novak | parents have called the school | Five calls. You're fired, so bring the bus back in. |
| rad_call_none | Marge Novak | parents have called the school | Not one call all trip. I took one off your record. |
| ui_fired_title | screen | calls of parents | You're fired |
| ui_fired_line | screen | calls of parents | Five parents called the school about your bus. |
| ui_record | screen | calls of parents | Parent calls |
| note_candy | Lou Carter | masking tape on the candy jar | One candy fixes one complaint |
| act_sit | screen | prompt | Sit down |
| act_stand | screen | prompt | Stand up |
| act_window_open | screen | prompt | Open window |
| act_lever_wheels | screen | prompt | Switch to wheels |
| act_buy | screen | prompt | Buy part |
| act_getup_self | screen | prompt | Get back up |
| act_panel | screen | prompt, control panel | Use the panel |
| act_panel_back | screen | prompt, control panel | Lean back |
| act_heat_on_1 | screen | prompt, control panel | Heat row A |
| act_heat_on_2 | screen | prompt, control panel | Heat row B |
| act_heat_on_3 | screen | prompt, control panel | Heat row C |
| act_heat_on_4 | screen | prompt, control panel | Heat row D |
| act_heat_on_5 | screen | prompt, control panel | Heat row E |
| act_heat_off_1 | screen | prompt, control panel | Row A off |
| act_heat_off_2 | screen | prompt, control panel | Row B off |
| act_heat_off_3 | screen | prompt, control panel | Row C off |
| act_heat_off_4 | screen | prompt, control panel | Row D off |
| act_heat_off_5 | screen | prompt, control panel | Row E off |
| act_shut_all | screen | prompt, control panel | Close all windows |
| act_lock | screen | prompt, control panel | Lock the wheel |
| act_unlock | screen | prompt, control panel | Unlock the wheel |
| act_red | screen | prompt, control panel | Press it |
| act_head_on | screen | prompt, control panel | Headlights on |
| act_head_off | screen | prompt, control panel | Headlights off |
| act_wipe_glass | screen | prompt, control panel | Wipers |
| act_bolt_on | screen | prompt, control panel | Lock the door |
| act_bolt_off | screen | prompt, control panel | Unlock the door |
| act_radio_on | screen | prompt, control panel | Radio on |
| act_radio_off | screen | prompt, control panel | Radio off |
| act_fuse | screen | prompt, control panel | Reset the fuse |
| act_pick | screen | prompt, control panel | Pick up |
| act_return | screen | prompt, control panel | Give back |
| act_paw | screen | prompt, control panel | Take its paw |

### Gas station signs

| id | who | when | line |
|---|---|---|---|
| sign_station | sign | real gas station | Hillside Gas |
| sign_wrong_01 | sign | wrong station price board 1 | REGULAR: 4.99 / PER BLINK |
| sign_wrong_02 | sign | wrong station price board 2 | DIESEL: TUESDAY |
| sign_wrong_03 | sign | wrong station price board 3 | UNLEADED: THREE BUTTONS |

### Shift report and end of run

| id | who | when | line |
|---|---|---|---|
| ui_rep_title | screen | clipboard heading at workshop | Shift report |
| ui_trip_done | label | shift report, top right | Trip {n} |
| ui_trip_home | label | shift report count | Kids home |
| ui_rep_of | label | kids home value | {n} of {m} |
| ui_rep_aliens | label | shift report count | Fakes caught |
| ui_trip_lead | label | lead carried to next trip | Lead kept |
| ui_trip_coins | label | coins earned on trip | Coins |
| ui_trip_missed | label | section above alien family photos | Slipped past |
| ui_rep_home_stamp | stamp | green stamp on each kid photo | HOME |
| ui_rep_from_marge | label | above Marge's handwritten remark | From Marge |
| ui_rep_from_boss | label | above the boss's handwritten remark | From the boss |
| ui_rep_from_nikita | label | above Nikita's crayon remark | From Nikita |
| ui_run_over | screen | storm or courage ended run | Shift cut short |
| ui_run_storm | label | ended by storm minute | Caught by the storm |
| ui_run_courage | label | ended by 0 courage, no kid to help | Out of courage |
| ui_run_reached | label | main score on run board | Trip {n} |
| ui_run_kids | label | under Trip {n} on run board | {n} kids home |
| ui_run_best | label | record | Best: Trip {n} |
| ui_run_badge | label | badge at trips 10, 25, 50, 100 | Trip {n} badge |
| ui_run_again | button | start again from a stage | Drive again |
| ui_run_shop | button | return to workshop | Go to workshop |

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
| shop_can | item | small shelf, one trip | Gas can |
| shop_seats | item | big part, permanent | Extra seats |
| shop_door | item | big part, permanent | Wide door |
| shop_cocoa2 | item | big part, permanent | Two-tap cocoa |
| shop_winch | item | big part, permanent | Winch |
| shop_lamps | item | big part, permanent | Brighter lamps |
| shop_paint | item | big part, permanent | Paint |
| shop_curtains | item | big part, permanent | Curtains |
| shop_horns | item | big part, permanent | Horns |
| shop_rack5 | item | big part, permanent (five blanket spots) | Bigger drying rack |
| shop_fuse4 | item | big part, permanent (a fourth thing at once on the panel) | Fourth power lamp |
| shop_rackfan | item | big part, permanent (dries blankets in 10s) | Heater fan |
| shop_rackup | item | big part, permanent (pulley rack, clears mirror) | Ceiling rack |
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
| set_engine | slider | engine and road volume | Engine |
| set_weather | slider | rain, wind and storm volume | Weather |
| set_hands | slider | sounds of things you touch | Hands |
| set_signs | slider | sounds of signs and paper | Signs |
| set_bubbles | toggle | ON state | Show speech bubbles |
| set_radio_cap | toggle | ON state | Show radio captions |
| set_still | toggle | ON state | Less camera movement |
| set_look | slider | camera turn speed | Look speed |
| set_close | button | close settings | Close |
| pause_title | screen | pause menu | Paused |
| pause_resume | button | return to bus | Resume |
| pause_settings | button | open settings | Settings |
| patch_cold | label | under the picture over a kid, the first three times | Cold |
| patch_hot | label | under the picture over a kid, the first three times | Hot |
| patch_thirsty | label | under the picture over a kid, the first three times | Thirsty |
| patch_dry | label | under the picture over a kid, the first three times | Needs water |
| patch_fight | label | under the picture over a kid, the first three times | Fighting |
| patch_asleep | label | under the picture over a kid, the first three times | Asleep |
| patch_scared | label | under the picture over a kid, the first three times | Scared |
| patch_tell | label | under the picture over a kid, the first three times | Calling Mom |
| patch_aloft | label | under the picture over a kid, the first three times | Floating |
| patch_frozen | label | under the picture over a kid, the first three times | Freezing |
| patch_shiver | label | under the picture over a kid, the first three times | Shivering |
| patch_shelf | label | under the picture over a kid, the first three times | Put this up |
| patch_mine | label | under the picture over a kid, the first three times | Wants it back |
| patch_draw | label | under the picture over a kid, the first three times | Wants to draw |
| ctl_title | screen | what every key does | Controls |
| ctl_walk | label | controls page | Walk |
| ctl_use | label | controls page | Use, grab |
| ctl_other | label | controls page | Second choice |
| ctl_point | label | controls page | Point |
| ctl_sing | label | controls page | Hold to sing |
| ctl_menu | label | controls page | Menu |
| ctl_steer | key hint | at the wheel, until used | Steer |
| ctl_brake | key hint | at the wheel, until used | Brake |
| ctl_leave | key hint | at the wheel, for a moment | Leave wheel |
| pause_leave | button | leave current run | Leave bus |
| leave_title | dialog | confirm leaving run | Leave this run? |
| leave_body | dialog | confirm leaving run | Your coins and progress stay safe. The bus keeps going without you. |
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
| save_wait | sentence at the bottom | saving failed twice, once per outage | Could not save yet. Still trying. |
| save_ok | sentence at the bottom | saving works again | Saved. |
| conn_wait | sentence at the bottom | nothing from the server for 5 s | Connection lost. Waiting for it to come back. |

### Next step (enamel plate top right, first two times ever, at most 5 words, verb-first)

| id | who | when | line |
|---|---|---|---|
| job_sit_bus | plate | waiting to board bus | Sit in the bus |
| job_drive | plate | ready to drive to stop | Drive to the next stop |
| job_check_card | plate | kid holding up bus card | Check the card at the door |
| job_stop_card | plate | fake or wrong card at door | Stop them, wrong card |
| job_grab_alien | plate | alien revealed in bus | Grab the fake |
| job_box_alien | plate | holding caught alien | Put fake in the back box |
| job_blanket | plate | kid shivering | Give the kid a blanket |
| job_cocoa | plate | kid thirsty or tired | Pour cocoa for the kid |
| job_shelf | plate | kid with something big beside it | Put it up |
| job_own | plate | kid points at its thing on a shelf | Give it back |
| job_sit_beside | plate | kid scared of thunder or danger | Sit beside the scared kid |
| job_wake | plate | kid asleep at their stop | Wake up the sleeping kid |
| job_let_off | plate | arrived at kid's stop | Let the kid off here |
| job_rescue_kid | plate | kid waiting in storm wave | Pull the kid inside |
| job_clear_tree | plate | fallen tree blocking road | Clear the fallen tree |
| job_relight | plate | ceiling lamp went out | Relight the dark lamp |
| job_pull_up | plate | friend curled up at 0 courage | Pull your friend up |
| job_buy_part | plate | workshop wall part affordable | Buy a bus part |
| job_leave_workshop | plate | ready to exit workshop | Leave the workshop |
| job_wait_kids | plate | stopped at pickup, kids coming | Wait for the kids |
| job_warm_up | plate | break at Lou's, low courage | Warm up by the stove |
| job_damp_blanket | plate | damp blanket left on seat | Pick up the damp blanket |
| job_hang_blanket | plate | holding a damp blanket | Hang blanket on the rack |
| job_push_rack | plate | hanging blankets blocking mirror | Push blankets out of mirror |
| job_carry | plate | kid woken at their stop | Walk kid |
| job_frozen | plate | kid stiff with cold in storm | Heat its row or bring something warm |
| job_mend | plate | trip 20, broken bus of the fakes | Fix their bus |
| job_mud | plate | bus stuck in mud | Lay planks over the mud |
| job_tyre | plate | flat tire on bus | Lift bus and swap wheel |
| job_geese | plate | geese blocking the road | Toss bread off the road |
| job_hole | plate | hole in the bridge | Lay planks over the hole |
| job_steam | plate | engine boiling over | Pour water under the hood |
| job_door | plate | bus door jammed | Free the jammed bus door |
| job_headlamps | plate | headlamps went out | Swap the dead headlamp bulbs |
| job_petrol_turn | plate | gas station coming up on right | Steer right for gas |
| job_nozzle | plate | standing at gas pump | Put nozzle in the tank |
| job_nozzle_out | plate | gas tank is full | Pull nozzle out of tank |
| job_knock | plate | kid still in station restroom | Knock on the restroom door |
| job_stay | plate | kid with packed bag at door | Ask the kid to stay |
| job_steer_curb | plate | kid walking beside the road | Slow down beside the kid |
| job_pull_over | plate | the bus broke down while you drive | Hold brake to pull over |
| job_ice | plate | frozen kid nobody warmed in time | Thaw the block of ice |
| job_lid | plate | boss near rattling Lost and Found | Hold the box lid shut |
| job_boss_cocoa | plate | boss is annoyed | Give the boss hot cocoa |
| want_toilet | plate | wish above kid needing restroom | Restroom |
| job_let_on | screen | next step | Let kids on at the door |
| job_get_in | screen | next step | Get back inside the bus |
| job_drive_off | screen | next step | Sit at the wheel to drive |
| job_board | screen | next step | Get on the bus |
| job_nobody_drives | screen | next step | Take the wheel up front |

### Masking-tape notes (Lou's handwriting stuck to objects, at most 5 words)

| id | who | when | line |
|---|---|---|---|
| note_cocoa | Lou Carter | masking tape on cocoa machine | Cocoa warms kids and you |
| note_seats | Lou Carter | masking tape on folded benches | Buy Extra seats in workshop |
| note_box | Lou Carter | masking tape on Lost and Found | Fakes go in here |
| note_blankets | Lou Carter | masking tape on blanket rack | Blankets for cold kids |
| note_rack | Lou Carter | masking tape on drying rack | Hang wet blankets up here |
| note_rack_push | Lou Carter | masking tape beside mirror rack | Push blankets to see mirror |
| note_mirror | Lou Carter | masking tape on driver mirror | Fakes glow in here |
| note_horn | Lou Carter | masking tape by horn button | Honk when things get close |
| note_lamp | Lou Carter | masking tape by ceiling lamp | Relight when it goes dark |
| note_lever | Lou Carter | masking tape by mode lever | Pull for boat, sub, blimp |
| note_extinguisher | Lou Carter | masking tape on extinguisher | Spray fires with this |
| note_door | Lou Carter | masking tape by bus door | Check cards at this door |
| note_crane | Lou Carter | masking tape on workshop crane | Use crane for heavy parts |

### Object labels on look (two parts separated by `\n`, at most 3 words each)

| id | who | when | line |
|---|---|---|---|
| about_cocoa | label | cocoa machine (`{state}`: ready, filling, broken) | Cocoa: {state}\nKids and courage |
| about_extinguisher | label | extinguisher (`{state}`: full, empty) | Extinguisher: {state}\nPuts out fires |
| about_blankets | label | blanket rack | Blankets: {n} left\nWarm cold kids |
| about_damp | label | damp blanket on seat | Blanket: damp\nHang to dry |
| about_rack | label | drying rack over heater | Rack: {n} drying\nDries damp blankets |
| about_rack_push | label | rack when blocking driver's mirror | Rack: blocking mirror\nPush blankets aside |
| about_box | label | Lost and Found box | Box: {n} inside\nHolds caught fakes |
| about_lever | label | bus mode lever | Lever: ready\nFloats, dives, flies |
| about_thermos | label | one-trip thermos | Thermos: ready\nGives you courage |
| about_stove | label | workshop stove during break | Stove: warm\nGives you courage |

### Courage change tags (cloth label beside sleeve, 1 or 2 words, no numbers)

| id | who | when | line |
|---|---|---|---|
| why_dark | tag | standing in dark row | Dark row |
| why_danger | tag | danger answered wrongly | Danger |
| why_wrong_grab | tag | grabbed a real kid | Wrong grab |
| why_sad_kids | tag | three kids gave up a wish | Sad kids |
| why_storm | tag | caught inside storm | Storm |
| why_cocoa | tag | drank hot cocoa | Hot cocoa |
| why_friend | tag | friend pulled you up | Friend helped |
| why_kid | tag | sat beside scared kid | Helped kid |
| why_calm | tag | 45s with nobody unhappy | Calm bus |
| why_box | tag | put alien in box | Fake boxed |
| why_song | tag | sang bus song | Bus song |

### Urgent list (right side with countdown ring, at most 3 words)

| id | who | when | line |
|---|---|---|---|
| urg_kid_outside | urgent | kid waiting outside in storm | Kid outside |
| urg_fire | urgent | cocoa machine on fire | Cocoa fire |
| urg_friend_down | urgent | friend curled up at 0 courage | Friend curled up |
| urg_kid_leaving | urgent | fed-up kid walking off bus | Kid leaving |
| urg_alien_loose | urgent | caught alien hopping loose | Fake loose |
| urg_stop_wait | urgent | last 20 s before the bus honks at a stop, kids still outside | Kids board without card check |
| urg_leaving | urgent | horn at a stop, whoever is still outside | Bus is leaving |
| urg_leak | urgent | leak in boat or submarine | Water leak |
| urg_late | urgent | a kid runs after the bus | Kid behind us |
| urg_windows | urgent | windows open before or under water | Shut windows |
| urg_lights | urgent | the Lantern Fish is looking for light | Lights off |
| urg_curtains | urgent | the Big Eye looks in | Shut the curtains |
| urg_honk | urgent | the Other Bus drives beside us | Honk twice |
| urg_still | urgent | the Substitute walks through the bus | Stand still |
| urg_prints | urgent | wet prints come up the aisle | Wipe the wet prints |
| urg_left | urgent | the station that is none | Stay left |
| urg_blink | urgent | two lights in the mist | Steer to the blinking light |
| urg_aloft | urgent | kid floating under the ceiling | Pull kid down |
| urg_burner | urgent | the fire under the balloon is low | Feed the fire |
| urg_sew | urgent | a seam of the balloon is open | Patch the blimp |
| urg_sack | urgent | a gust pushes the bus down | Drop some sand |
| urg_strap | urgent | something knocks on the roof | Something's loose on the roof |
| urg_fuse | urgent | the fuse of the panel is out | Reset the fuse |
| urg_lock | urgent | the locked wheel lets go in 3 s, nobody drives | Take the wheel |
| urg_bolt | urgent | the bus stands at a stop and its door is locked | Unlock the door |
| urg_run | urgent | a fake runs after the bus, the door is open for it | Lock the door |
| urg_dark | urgent | dark stretch without headlights | Headlights on |
| urg_frozen | urgent | kid stiff with cold | Frozen kid |

### Shift report rating words, loss sentences, and break clock

| id | who | when | line |
|---|---|---|---|
| ui_word_1 | report | trip rating: just made it | Close |
| ui_word_2 | report | trip rating: solid trip | Good |
| ui_word_3 | report | trip rating: strong trip | Great |
| ui_word_4 | report | trip rating: could not be better | Perfect |
| ui_lost_storm | screen | run ended by storm (<= 8 words) | The storm caught up and stopped the bus. |
| ui_lost_courage | screen | run ended at 0 courage (<= 8 words) | You ran out of courage on the road. |
| ui_break_clock | sign | over workshop gate, strangers only | Bus leaves in {n}s |

### Crayon drawings and thank-yous after a trip (kid's words, at most 5 words, never a ranking)

| id | who | when | line |
|---|---|---|---|
| thx_driver_1 | kid | crayon note: drove most (variant 1) | You steered around the puddles. |
| thx_driver_2 | kid | crayon note: drove most (variant 2) | Thanks for the smooth ride. |
| thx_blankets_1 | kid | crayon note: gave blankets (variant 1) | My ears got warm again. |
| thx_blankets_2 | kid | crayon note: gave blankets (variant 2) | My toes stopped freezing. |
| thx_cocoa_1 | kid | crayon note: poured cocoa (variant 1) | Your cocoa didn't spill once. |
| thx_cocoa_2 | kid | crayon note: poured cocoa (variant 2) | I loved the hot cocoa. |
| thx_catcher_1 | kid | crayon note: caught aliens (variant 1) | You got the sneaky one. |
| thx_catcher_2 | kid | crayon note: caught aliens (variant 2) | You boxed the green one. |
| thx_comfort_1 | kid | crayon note: sat beside scared kids (variant 1) | Thunder wasn't scary with you. |
| thx_comfort_2 | kid | crayon note: sat beside scared kids (variant 2) | Thanks for sitting with me. |
| thx_fixer_1 | kid | crayon note: cleared tree, mud, wheel (variant 1) | You fixed the bus fast. |
| thx_fixer_2 | kid | crayon note: cleared tree, mud, wheel (variant 2) | You got us unstuck again. |
| thx_rescuer_1 | kid | crayon note: fetched kid in rain (variant 1) | You came back for me. |
| thx_rescuer_2 | kid | crayon note: fetched kid in rain (variant 2) | Good grab in the rain. |
| thx_lamps_1 | kid | crayon note: relit lamps (variant 1) | You kept the lights on. |
| thx_lamps_2 | kid | crayon note: relit lamps (variant 2) | Thanks for fixing the dark. |
| thx_friend_1 | kid | crayon note: pulled friend up (variant 1) | You helped your friend up. |
| thx_friend_2 | kid | crayon note: pulled friend up (variant 2) | You're a really good friend. |
| thx_song_1 | kid | crayon note: led bus song (variant 1) | I liked your bus song. |
| thx_song_2 | kid | crayon note: led bus song (variant 2) | Let's sing that song again. |
| thx_passenger_1 | kid | crayon note: mostly sat (variant 1) | You kept that seat warm. |
| thx_passenger_2 | kid | crayon note: mostly sat (variant 2) | You sat still all trip. |
| thx_sleep_1 | kid | crayon note: walked sleepy kid home (variant 1) | Good nap! |
| thx_sleep_2 | kid | crayon note: walked sleepy kid home (variant 2) | Thanks! |
| thx_sleep_3 | kid | crayon note: walked sleepy kid home (variant 3) | Stayed dry! |
| thx_sleep_4 | kid | crayon note: walked sleepy kid home (variant 4) | Home safe! |

*(Lou's free gift lines `mch_gift_1`–`2` and break lines `mch_break_1`–`4` are in Part 7; aliens at the workshop card table `a_table_1`–`6` are in Part 5.)*

---

## 2. Names

### Town staff and small-story characters

| id | who | when | line |
|---|---|---|---|
| chr_disp | dispatcher | old bloodhound lady at dispatch, she/her, see people.md | Marge Novak |
| chr_boss | supervisor | tall thin strict heron who inspects the bus, see people.md | Arthur Cole |
| chr_mech | mechanic | old tortoise running the workshop | Lou Carter |
| chr_station | station worker | old beaver running Hillside Gas | June Patel |
| chr_teacher | teacher | owl who teaches at Oak School (Story 3) | Mrs. Helen Park |
| chr_mole | caretaker | old mole at Lantern House door | Albert Doyle |
| chr_alien_story | alien | worst-disguise alien, crooked tape badge (Story 1) | Nikita |
| chr_hare_story | hare kid | Lantern House hare from Rain Shelter (Story 2) | Ira |
| chr_fox_story | snow fox kid | Lantern House snow fox from Rain Shelter (Story 2) | Tessa |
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
| plc_15 | stop | roadside pumps, jetty, or air bubble | Hillside Gas |
| plc_16 | stop | trip 20, where the broken bus lies | Eye of the storm |

### 12 families

| id | who | when | line |
|---|---|---|---|
| fam_01 | hare family | Cedar Lane | Nolan family |
| fam_02 | hedgehog family | Apple Hill | Bates family |
| fam_03 | cat family | Mill Bend | Dunn family |
| fam_04 | mouse family | Brick Yard | Sato family |
| fam_05 | owl family | Cedar Lane | Pryor family |
| fam_06 | snow fox family | Brick Yard | Gomez family |
| fam_07 | duckling family | West Pier | Tanner family |
| fam_08 | frog family | North Gate | Okafor family |
| fam_09 | duckling family | Apple Hill | Linden family |
| fam_10 | goldfish family | Old Bakery (moved into flooded kitchen) | Varga family |
| fam_11 | pufferfish family | River Steps (moved into flooded kitchen) | Mercer family |
| fam_12 | seahorse family | Bell Tower (moved into flooded ground floor) | Hollis family |
| fam_13 | hare family | Mill Bend | Reyes family |
| fam_14 | snow fox family | North Gate | Lund family |
| fam_15 | hedgehog family | Old Bakery | Marlow family |
| fam_16 | sharks and a hare | River Steps (moved into the flooded house) | Kyuti family |
| fam_17 | cow family | Apple Hill | Buckley family |

### 40 kids

| id | who | when | line |
|---|---|---|---|
| kid_01 | hare | Lantern House (Story 2) | Ira |
| kid_02 | snow fox | Lantern House (Story 2) | Tessa |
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
| kid_23 | snow fox | Gomez family, Brick Yard | Nico |
| kid_24 | snow fox | Gomez family, Brick Yard | Lola |
| kid_25 | snow fox | Gomez family, Brick Yard | Rafi |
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
| kid_41 | hare | Reyes family, Mill Bend | Pia |
| kid_42 | hare | Reyes family, Mill Bend | Nils |
| kid_43 | hare | Reyes family, Mill Bend | Cora |
| kid_44 | snow fox | Lund family, North Gate | Ezra |
| kid_45 | snow fox | Lund family, North Gate | Juno |
| kid_46 | snow fox | Lund family, North Gate | Sven |
| kid_47 | hedgehog | Marlow family, Old Bakery | Wren |
| kid_48 | hedgehog | Marlow family, Old Bakery | Theo |
| kid_49 | hedgehog | Marlow family, Old Bakery | Maya |
| kid_50 | hare | Lantern House | Ollie |
| kid_51 | hedgehog | Lantern House | Greta |
| kid_52 | duckling | Lantern House | Dale |
| kid_53 | shark | Kyuti family, River Steps, 8 years | Nika |
| kid_54 | shark | Kyuti family, River Steps, 6 years | Tavi |
| kid_55 | shark | Kyuti family, River Steps, 4 years | Bo |
| kid_56 | hare | Kyuti family, River Steps, 7 years | Lana |
| kid_57 | cow | the farm on Apple Hill | Elfi |
| kid_58 | cow | the farm on Apple Hill, not before trip 21 | Benno |
| kid_59 | cow | the farm on Apple Hill | Josie |

---

## 3. Kids (and flooded-town stops)

### Getting on (8)

| id | who | when | line |
|---|---|---|---|
| k_on_01 | kid | boarding the bus | Is the back seat taken? |
| k_on_02 | kid | boarding the bus | Watch my bag, my project's inside. |
| k_on_03 | kid | boarding the bus | It's pouring out there. |
| k_on_04 | kid | boarding the bus | I sat in glue during art. |
| k_on_05 | kid | boarding the bus | Wait for me, wait for me! |
| k_on_06 | kid | boarding the bus | Here's my card, don't bend it. |
| k_on_07 | kid | boarding the bus | Here's my card, I didn't lose it. |
| k_on_08 | kid | boarding the bus | My backpack got stuck in the door. |
| k_mess_water | kid | steps round a puddle on its way in | Careful, there's a puddle here. |
| k_mess_cocoa | kid | steps round spilled cocoa | Somebody lost their cocoa. |
| k_mess_paws | kid | steps round muddy prints | Those paws are bigger than mine. |
| k_mess_crumbs | kid | steps round crumbs | Who had cake without me? |
| k_mess_wrapper | kid | steps round a candy wrapper | It's empty. I checked. |
| k_mess_tissue | kid | steps round a used tissue | I'm walking around that one. |
| k_mess_sticky | kid | sees a sticky seat | Not that seat. It's sticky. |

### Cold (8)

| id | who | when | line |
|---|---|---|---|
| k_hot_01 | kid | too hot, wants the window open | Can you open this window? I'm sweating. |
| k_hot_02 | kid | too hot, wants the window open | It's way too hot in this row. |
| k_hot_03 | kid | too hot, wants the window open | Open the window a little, I'm roasting. |
| k_hot_04 | kid | too hot, wants the window open | I'm too hot, I need fresh air. |
| k_hot_05 | kid | too hot, wants the window open | Who turned the heat all the way up? |
| k_hot_06 | kid | too hot, wants the window open | Hey, my seat's right by the heater. |
| k_hot_07 | kid | too hot, wants the window open | Please open my window, it's stuffy. |
| k_hot_08 | kid | too hot, wants the window open | My ears are getting hot under this cap. |
| k_cold_01 | kid | cold, wants blanket | My ears are freezing. |
| k_cold_02 | kid | cold, wants blanket | Brrr, can I get a blanket? |
| k_cold_03 | kid | cold, wants blanket | My fingers won't bend right. |
| k_cold_04 | kid | cold, wants blanket | Mom made me wear the thin coat. |
| k_cold_05 | kid | cold, wants blanket | I'm freezing over here. |
| k_cold_06 | kid | cold, wants blanket | There's a cold draft back here. |
| k_cold_07 | kid | cold, wants blanket | My mittens are wet from the inside. |
| k_cold_08 | kid | cold, wants blanket | I can't stop shivering. |

### Given a damp blanket (3)

| id | who | when | line |
|---|---|---|---|
| k_damp_1 | kid | given a damp blanket | Ew, this blanket's still wet! |
| k_damp_2 | kid | given a damp blanket | This one's damp, I'm even colder now. |
| k_damp_3 | kid | given a damp blanket | That blanket's wet, hang it up first. |

### Tired or thirsty (8)

| id | who | when | line |
|---|---|---|---|
| k_thirst_01 | kid | thirsty, wants cocoa | I'm really thirsty. |
| k_thirst_02 | kid | tired, wants cocoa | We ran six laps, got any cocoa? |
| k_thirst_03 | kid | thirsty, wants cocoa | Is the cocoa machine still warm? |
| k_thirst_04 | kid | thirsty, wants cocoa | Got any cocoa? I finished my water. |
| k_thirst_05 | kid | tired, wants cocoa | My mouth is so dry, any cocoa? |
| k_thirst_06 | kid | thirsty, wants cocoa | Can I have cocoa without the foam? |
| k_thirst_07 | kid | tired, wants cocoa | I'm thirsty after gym class. |
| k_thirst_08 | kid | thirsty, wants cocoa | I left my bottle on the bench. |

### Scared of thunder (8)

| id | who | when | line |
|---|---|---|---|
| k_scare_01 | kid | thunder cracks | That one shook my whole seat. |
| k_scare_02 | kid | thunder cracks | I only counted three seconds that time. |
| k_scare_03 | kid | thunder cracks | Can you turn the small light on? |
| k_scare_04 | kid | thunder cracks | Wait, wait, sit right here a second. |
| k_scare_05 | kid | thunder cracks | That thunder was way too loud. |
| k_scare_06 | kid | thunder cracks | The sky's getting really dark. |
| k_scare_07 | kid | thunder cracks | Don't leave me by this window. |
| k_scare_08 | kid | thunder cracks | Did lightning just hit our roof? |

### Sick from the bends (8)

| id | who | when | line |
|---|---|---|---|
| k_sick_01 | kid | sharp turn, motion sick | Slow down on the turns. |
| k_sick_02 | kid | sharp turn, motion sick | My lunch is coming back up. |
| k_sick_03 | kid | sharp turn, motion sick | The fence posts are making me dizzy. |
| k_sick_04 | kid | sharp turn, motion sick | My stomach really hurts. |
| k_sick_05 | kid | sharp turn, motion sick | I feel really dizzy. |
| k_sick_06 | kid | sharp turn, motion sick | You got a paper bag? Quick. |
| k_sick_07 | kid | sharp turn, motion sick | Ugh, I'm going to be sick, bag! |
| k_sick_08 | kid | sharp turn, motion sick | Tell the driver to go straight. |

### Fighting (8 pairs)

| id | who | when | line |
|---|---|---|---|
| k_fgt_01a | kid A | arguing on bus | He's looking out my window. |
| k_fgt_01b | kid B | replying to kid A | The outside belongs to everybody. |
| k_fgt_02a | kid A | arguing on bus | She breathed on my cheese sandwich. |
| k_fgt_02b | kid B | replying to kid A | I have to breathe somewhere. |
| k_fgt_03a | kid A | arguing on bus | Your elbow is past the seam. |
| k_fgt_03b | kid B | replying to kid A | My elbow isn't even touching you. |
| k_fgt_04a | kid A | arguing on bus | Give back my shiny rock! |
| k_fgt_04b | kid B | replying to kid A | I saw it first in the dirt. |
| k_fgt_05a | kid A | arguing on bus | Stop humming that one note. |
| k_fgt_05b | kid B | replying to kid A | I'm practicing for choir. |
| k_fgt_06a | kid A | arguing on bus | His tail's in my lap. |
| k_fgt_06b | kid B | replying to kid A | Move your lap then. |
| k_fgt_07a | kid A | arguing on bus | You stepped on my clean shoe. |
| k_fgt_07b | kid B | replying to kid A | Your shoe was in the aisle. |
| k_fgt_08a | kid A | arguing on bus | She said frogs are wet rocks. |
| k_fgt_08b | kid B | replying to kid A | I said they sit like rocks. |

### Talking on a quiet stretch (20)

| id | who | when | line |
|---|---|---|---|
| k_chat_01 | kid | quiet road | Are we almost at my stop? |
| k_chat_02 | kid | quiet road | I lost my eraser in math. |
| k_chat_03 | kid | quiet road | How many stops till Cedar Lane? |
| k_chat_04 | kid | quiet road | I forgot my spelling sheet at school. |
| k_chat_05 | kid | quiet road | Hey, your raincoat has really big buttons. |
| k_chat_06 | kid | quiet road | Is it going to rain all day? |
| k_chat_07 | kid | quiet road | We're having baked beans tonight. |
| k_chat_08 | kid | quiet road | Want to see how far I hop? |
| k_chat_09 | kid | quiet road | Pigeons never look both ways. |
| k_chat_10 | kid | quiet road | I'm sitting up front next time. |
| k_chat_11 | kid | quiet road | Grandma keeps buttons in a cookie tin. |
| k_chat_12 | kid | quiet road | You drive way faster than the last bus. |
| k_chat_13 | kid | quiet road | Wait, did we pass Oak School already? |
| k_chat_14 | kid | quiet road | My mom says I talk too much. |
| k_chat_15 | kid | quiet road | My shoes are still wet from recess. |
| k_chat_16 | kid | quiet road | I'm seven and three quarters. |
| k_chat_17 | kid | quiet road | We're skipping practice if it keeps raining. |
| k_chat_18 | kid | quiet road | I traded my cheese for two grapes. |
| k_chat_19 | kid | quiet road | Can you honk at that cow? |
| k_chat_20 | kid | quiet road | My dad's truck makes that exact noise. |

### Arriving home (8)

| id | who | when | line |
|---|---|---|---|
| k_home_01 | kid | bus stops at their house | That's my dad on the porch. |
| k_home_02 | kid | bus stops at their house | Wait, wait, my zipper's stuck. |
| k_home_03 | kid | bus stops at their house | I'm starving, see you tomorrow. |
| k_home_04 | kid | bus stops at their house | That's my house right there. |
| k_home_05 | kid | bus stops at their house | Bye, don't lose my drawing. |
| k_home_06 | kid | bus stops at their house | Thanks for the ride. |
| k_home_07 | kid | bus stops at their house | Mom's waving with a wooden spoon. |
| k_home_08 | kid | bus stops at their house | See you next trip, save my seat. |

### Wrongly accused of being an alien (8)

| id | who | when | line |
|---|---|---|---|
| k_acc_01 | kid | crew grabbed a real kid | Excuse me, I've got two eyes. |
| k_acc_02 | kid | crew grabbed a real kid | I live on Cedar Lane, ask Mom. |
| k_acc_03 | kid | crew grabbed a real kid | Hey, stop poking my ears! |
| k_acc_04 | kid | crew grabbed a real kid | Check my shoes, real mud on both. |
| k_acc_05 | kid | crew grabbed a real kid | I'm telling Mom you grabbed me. |
| k_acc_06 | kid | crew grabbed a real kid | That's my real nose, let go! |
| k_acc_07 | kid | crew grabbed a real kid | Now you owe me free cocoa. |
| k_acc_08 | kid | crew grabbed a real kid | My mom laminated that card herself. |

### Pulled in from the storm (8)

| id | who | when | line |
|---|---|---|---|
| k_stm_01 | kid | pulled aboard during storm wave | My umbrella turned inside out! |
| k_stm_02 | kid | pulled aboard during storm wave | I almost lost my left boot. |
| k_stm_03 | kid | pulled aboard during storm wave | A whole bucket flew past my head! |
| k_stm_04 | kid | pulled aboard during storm wave | My math sheet turned into wet mush. |
| k_stm_05 | kid | pulled aboard during storm wave | The wind tried to steal my hat. |
| k_stm_06 | kid | pulled aboard during storm wave | I was holding onto the mailbox. |
| k_stm_07 | kid | pulled aboard during storm wave | My socks are squishing, listen. |
| k_stm_08 | kid | pulled aboard during storm wave | Wait, did my lunchbox get in? |

### Missed the bus, comes in at the back (8)

| id | who | when | line |
|---|---|---|---|
| k_late_01 | kid | runs after the bus, knocks at the back | Hey! Wait for me! |
| k_late_02 | kid | runs after the bus, knocks at the back | I'm still back here! |
| k_late_03 | kid | runs after the bus, knocks at the back | Don't go, I'm coming! |
| k_late_04 | kid | runs after the bus, knocks at the back | Open the round door, please! |
| k_late_05 | kid | too slow, waits at the next stop | Okay. I'll walk to the next stop. |
| k_late_06 | kid | too slow, waits at the next stop | My legs are done. Next stop, then. |
| k_late_07 | kid | pulled in at the back | I tied my shoes. Then you left. |
| k_late_08 | kid | pulled in at the back | That was so fast. Thank you! |

### First time on water (8)

| id | who | when | line |
|---|---|---|---|
| k_wat_01 | kid | bus floats across river, Trip 3 | Wait, where'd the bridge go? |
| k_wat_02 | kid | bus floats across river, Trip 3 | The wheels folded right up! |
| k_wat_03 | kid | bus floats across river, Trip 3 | We're driving past our hedge! |
| k_wat_04 | kid | bus floats across river, Trip 3 | A duck just swam past my window. |
| k_wat_05 | kid | bus floats across river, Trip 3 | Is the floor supposed to tilt? |
| k_wat_06 | kid | bus floats across river, Trip 3 | My crayon rolled down the aisle. |
| k_wat_07 | kid | bus floats across river, Trip 3 | Does the bus have a boat name? |
| k_wat_08 | kid | bus floats across river, Trip 3 | Look at the splashes behind us. |

### First time under water (8)

| id | who | when | line |
|---|---|---|---|
| k_sub_01 | kid | bus dives, Trip 11 | Shut the windows, shut the windows! |
| k_sub_02 | kid | bus dives, Trip 11 | There's a snail on the headlight. |
| k_sub_03 | kid | bus dives, Trip 11 | Hey, there's a crab on the glass. |
| k_sub_04 | kid | bus dives, Trip 11 | Are school buses allowed down here? |
| k_sub_05 | kid | bus dives, Trip 11 | Whoa, a fish just bumped my window! |
| k_sub_06 | kid | bus dives, Trip 11 | My ears popped twice. |
| k_sub_07 | kid | bus dives, Trip 11 | There's our front door down there. |
| k_sub_08 | kid | bus dives, Trip 11 | There's a goldfish in our kitchen. |
| k_draw_ask_1 | kid | draws on the foggy window | Do we have any paper? |
| k_draw_ask_2 | kid | draws on the foggy window | I want to draw something. |
| k_draw_ask_3 | kid | draws on the foggy window | Can I have the pencils? |
| k_draw_join | kid | sits beside a kid that draws | Can I draw too? |
| k_draw_color | kid | a pencil rolled under a seat | One pencil rolled away. |
| k_draw_sharp | kid | the tip of its pencil broke | The tip broke off. |
| k_draw_light | kid | it draws and it is dark | I can't see my paper. |
| k_draw_pose | kid | it draws you | Hold still, I'm drawing you. |
| k_draw_jerk_1 | kid | a bump went through its line | Oh. That line's longer now. |
| k_draw_jerk_2 | kid | a bump went through its line | That was the road, not me. |
| k_draw_jerk_3 | kid | a bump went through its line | I'll make something out of that. |
| k_draw_done_1 | kid | holds up its finished picture | Look, I'm done! |
| k_draw_done_2 | kid | holds up its finished picture | This is today. |
| k_draw_done_3 | kid | holds up its finished picture | You can have it. |

### Kids noticing their town is under water and taking it as normal (10)

| id | who | when | line |
|---|---|---|---|
| k_fld_01 | kid | flooded town, Trips 6-15 | Look, a carp lives in our mailbox. |
| k_fld_02 | kid | flooded town, Trips 6-15 | My bike's still locked down there. |
| k_fld_03 | kid | flooded town, Trips 6-15 | Hey, we can jump straight off roofs. |
| k_fld_04 | kid | flooded town, Trips 6-15 | That stop sign only shows two letters. |
| k_fld_05 | kid | flooded town, Trips 6-15 | I dropped my ruler near the bakery. |
| k_fld_06 | kid | flooded town, Trips 6-15 | Mom hung the laundry on the chimney. |
| k_fld_07 | kid | flooded town, Trips 6-15 | Our porch swing's a reef now. |
| k_fld_08 | kid | flooded town, Trips 6-15 | Good, no mowing the grass this summer. |
| k_fld_09 | kid | flooded town, Trips 6-15 | That eel took my old rubber ball. |
| k_fld_10 | kid | flooded town, Trips 6-15 | Dad rows to the corner store now. |

### Families at an upstairs window (6)

| id | who | when | line |
|---|---|---|---|
| fam_up_01 | parent | boat at upstairs window, Trips 6-10 | Hold her steady, soup's hot. |
| fam_up_02 | parent | boat at upstairs window, Trips 6-10 | Climb through the bedroom window, boots off. |
| fam_up_03 | parent | boat at upstairs window, Trips 6-10 | Watch the window box, I planted herbs. |
| fam_up_04 | parent | boat at upstairs window, Trips 6-10 | Toss the bag up first, thanks. |
| fam_up_05 | parent | boat at upstairs window, Trips 6-10 | Watch that gutter, it's loose. |
| fam_up_06 | parent | boat at upstairs window, Trips 6-10 | Pull right under the curtains, dinner's ready. |

### Fish families who moved into somebody's kitchen (8)

| id | who | when | line |
|---|---|---|---|
| fam_fsh_01 | fish parent | flooded front door, Trips 11-15 | Come in, the sink makes nice bubbles. |
| fam_fsh_02 | fish parent | flooded front door, Trips 11-15 | We keep our kelp in the oven. |
| fam_fsh_03 | fish parent | flooded front door, Trips 11-15 | Nice kitchen, the fridge blocks cold currents. |
| fam_fsh_04 | fish parent | flooded front door, Trips 11-15 | Look, the land folks left us spoons. |
| fam_fsh_05 | fish parent | flooded front door, Trips 11-15 | Shut the door, eels keep drifting in. |
| fam_fsh_06 | fish parent | flooded front door, Trips 11-15 | In you swim, I've got warm clams. |
| fam_shk_01 | shark parent | the Kyutis' front door | In you come, I left the lamp on. |
| fam_shk_02 | shark parent | the Kyutis' front door | Thanks for bringing them. Soup's warm. |

### Happy kid pulling you back up (6)

| id | who | when | line |
|---|---|---|---|
| k_up_01 | kid | pulls your hood open | Hey, come out, it's just rain. |
| k_up_02 | kid | pulls your hood open | Get up, you're blocking the aisle! |
| k_up_03 | kid | pulls your hood open | Your hood's stuck. Here, I've got it. |
| k_up_04 | kid | pulls your hood open | Don't curl up, we're almost home. |
| k_up_05 | kid | pulls your hood open | Come on, I'll share my crackers. |
| k_up_06 | kid | pulls your hood open | You're too big to be a ball. |

### Kid needing the bathroom (4)

| id | who | when | line |
|---|---|---|---|
| k_loo_01 | kid | hopping near gas station | Pull in, pull in, I can't hold it! |
| k_loo_02 | kid | hopping near gas station | Please turn right, I'm hopping here. |
| k_loo_03 | kid | hopping near gas station | Wait, I drank two whole juices. |
| k_loo_04 | kid | hopping near gas station | Can we stop? I need the bathroom. |

### The kid in the costume (8)

| id | who | when | line |
|---|---|---|---|
| k_cos_01 | costume kid | boarding the bus | Boo! Don't mind my pumpkin bag. |
| k_cos_02 | costume kid | boarding the bus | It's Halloween today. I checked. |
| k_cos_03 | costume kid | caught, hands item back | Aww, fine. It looked nice in there. |
| k_cos_04 | costume kid | caught, hands item back | Okay, okay, you've got sharp eyes. |
| k_cos_05 | costume kid | waving goodbye with stolen item | Bye! My bag's super heavy now. |
| k_cos_06 | costume kid | waving goodbye with stolen item | Bye! Best trick or treat ever. |
| k_cos_07 | costume kid | asked, only sweets inside (hurt) | Hey, it's just my candy in there. |
| k_cos_08 | costume kid | asked, only sweets inside (hurt) | I didn't take anything, look yourself. |

### Kid who has had enough (12)

| id | who | when | line |
|---|---|---|---|
| k_wlk_d1 | kid | packed bag, standing at door | Fine, I'll just walk home myself. |
| k_wlk_d2 | kid | packed bag, standing at door | I even put my own cap on. |
| k_wlk_d3 | kid | packed bag, standing at door | I packed my bag. Open the door. |
| k_wlk_d4 | kid | packed bag, standing at door | I know the way from Mill Bend. |
| k_wlk_d5 | kid | packed bag, standing at door | My feet work faster than this bus. |
| k_wlk_d6 | kid | packed bag, standing at door | I waited twice. I'm getting off. |
| k_wlk_r1 | kid | trudging along the curb | Don't honk at me, I'm walking. |
| k_wlk_r2 | kid | trudging along the curb | My boots are fine, leave me alone. |
| k_wlk_r3 | kid | trudging along the curb | I'm almost halfway to Cedar Lane. |
| k_wlk_b1 | kid | fetched back onto the bus | Okay, fine, my bag got heavy. |
| k_wlk_b2 | kid | fetched back onto the bus | I'm only coming back for cocoa. |
| k_wlk_b3 | kid | fetched back onto the bus | My boots got wet. I'm still mad. |

### Bus breakdowns: kids' lines (10)

| id | who | when | line |
|---|---|---|---|
| brk_tyr_k1 | kid | flat tire | Hey, my side's way lower than yours. |
| brk_tyr_k2 | kid | flat tire | Why's the bus going thump, thump, thump? |
| brk_lek_k1 | kid | boat leaks | Uh oh, my shoes are floating. |
| brk_lek_k2 | kid | boat leaks | There's a tiny fountain by row two. |
| brk_bol_k1 | kid | engine boils | Steam's pouring off the hood up front. |
| brk_bol_k2 | kid | engine boils | Can't see a thing through that cloud. |
| brk_dor_k1 | kid | door jams | Hey, the door's stuck, my hat's flying! |
| brk_dor_k2 | kid | door jams | Rain's coming straight onto row one. |
| brk_lmp_k1 | kid | headlamps out | Hey, the front lights just went out. |
| brk_lmp_k2 | kid | headlamps out | We're driving in the dark, slow down! |

### Sleeping kid walked home (15)

| id | who | when | line |
|---|---|---|---|
| slp_talk_1 | kid | talks in its dream at its own stop | No... the purple crayon's mine... |
| slp_talk_2 | kid | talks in its dream at its own stop | Five more minutes... gym's over... |
| slp_talk_3 | kid | talks in its dream at its own stop | Don't tell Mrs. Park I ate... |
| slp_talk_4 | kid | talks in its dream at its own stop | Two ducks... no, three ducks... |
| slp_talk_5 | kid | talks in its dream at its own stop | My shoe's in the fish tank... |
| slp_talk_6 | kid | talks in its dream at its own stop | Wait, frogs don't wear sweaters... |
| slp_talk_7 | kid | talks in its dream at its own stop | I already brushed that tooth... |
| slp_talk_8 | kid | talks in its dream at its own stop | Give the ham back, Bruno... |
| slp_talk_9 | kid | talks in its dream at its own stop | Not the big puddle... |
| slp_talk_10 | kid | talks in its dream at its own stop | Is recess after cheese... |
| slp_wake_1 | kid | put down in rain by mistake | Hey, why's my pillow wet? |
| slp_wake_2 | kid | put down in rain by mistake | You dropped me in the rain! |
| slp_wake_3 | kid | put down in rain by mistake | I wasn't done sleeping yet. |
| slp_wake_4 | kid | put down in rain by mistake | Hey, my boots weren't even on. |
| slp_wake_5 | kid | put down in rain by mistake | Wait, this isn't my bed. |
| slp_up_1 | kid | woken by you at their own stop | Is it morning already? |
| slp_up_2 | kid | woken by you at their own stop | Five more minutes. Please. |
| slp_up_3 | kid | woken by you at their own stop | My legs are still asleep. |
| slp_up_4 | kid | woken by you at their own stop | I was having a good dream. |
| slp_up_5 | kid | woken by you at their own stop | Okay, okay. I'm up. |
| slp_up_6 | kid | woken by you at their own stop | Hold my hand. I can't see yet. |

### The frozen kid (17)

| id | who | when | line |
|---|---|---|---|
| frz_kid_1 | kid | sitting beside frozen kid | Hey, they stopped blinking, they're frozen. |
| frz_kid_2 | kid | sitting beside frozen kid | Their coat's stiff like a board. |
| frz_kid_3 | kid | sitting beside frozen kid | Heat their seat, quick! |
| frz_kid_4 | kid | sitting beside frozen kid | I poked their hat and it clinked. |
| frz_kid_5 | kid | sitting beside frozen kid | They're shivering so hard the bench shakes. |
| frz_self_1 | frozen kid | chattering teeth, stiff with cold | M-my toes can't feel my shoes. |
| frz_self_2 | frozen kid | chattering teeth, stiff with cold | C-can't bend my knees at all. |
| frz_self_3 | frozen kid | chattering teeth, stiff with cold | T-too cold, a b-blanket, please. |
| frz_warm_1 | kid | thawed in time | Whoa, my fingers work again. |
| frz_warm_2 | kid | thawed in time | My seat smells like toasted socks. |
| frz_warm_3 | kid | thawed in time | I'm not stiff anymore, thanks. |
| frz_warm_4 | kid | thawed in time | My ears are finally thawing out. |
| frz_warm_5 | kid | thawed in time | Can I just sit here till home? |
| frz_late_1 | kid | sitting beside kid who just froze into ice | Whoa, they turned into a whole ice cube. |
| frz_late_2 | kid | sitting beside kid who just froze into ice | Hey, I'm getting cold sitting next to them. |
| frz_late_3 | kid | sitting beside kid who just froze into ice | Their eyes are still blinking inside the ice. |
| frz_late_4 | kid | sitting beside kid who just froze into ice | Warm that block up, my seat's freezing over here! |

### Accidents between friends: kids watching (15)

| id | who | when | line |
|---|---|---|---|
| acc_foam_1 | kid | crew member sprayed white with foam | You look like a giant snowman. |
| acc_foam_2 | kid | crew member sprayed white with foam | Hey, you missed the fire and got them. |
| acc_foam_3 | kid | crew member sprayed white with foam | There's foam hanging off your cap. |
| acc_foam_4 | kid | crew member sprayed white with foam | Don't shake off, I'll get covered too. |
| acc_foam_5 | kid | crew member sprayed white with foam | Can we keep the white coat one? |
| acc_box_1 | kid | friend put into Lost and Found | Wait, you just boxed the other driver. |
| acc_box_2 | kid | friend pops out wearing lost hat | Hey, that's my missing sun hat. |
| acc_box_3 | kid | friend put into Lost and Found | Do you fit in the box too? |
| acc_box_4 | kid | friend pops out wearing lost hat | Nice hat, did you find my mitten? |
| acc_box_5 | kid | friend put into Lost and Found | Wrong one, that's your friend! |
| acc_brake_1 | kid | standing crew sits on floor after brake | Whoa, you slid all the way up here. |
| acc_brake_2 | kid | standing crew sits on floor after brake | Everybody sat down at the exact same time. |
| acc_brake_3 | kid | standing crew sits on floor after brake | Good thing I was holding on. |
| acc_brake_4 | kid | standing crew sits on floor after brake | You okay down there on the floor? |
| acc_brake_5 | kid | standing crew sits on floor after brake | Do that brake thing again, do it again! |

### The quiet trip: kids in the eye of the storm (12)

| id | who | when | line |
|---|---|---|---|
| qui_kid_1 | kid | splashing through puddles in sun | Hit the big one by the curb! |
| qui_kid_2 | kid | splashing through puddles in sun | Whoa, that splash went past my window. |
| qui_kid_3 | kid | splashing through puddles in sun | Do the next puddle, do the next one! |
| qui_kid_4 | kid | splashing through puddles in sun | Look, there's a rainbow in the spray. |
| qui_kid_5 | kid | splashing through puddles in sun | Steer right into it, don't dodge. |
| qui_kid_6 | kid | sunny street after rain | Look, steam's coming off the street. |
| qui_kid_7 | kid | quiet trip, birds singing | I can hear the birds without thunder. |
| qui_kid_8 | kid | splashing through puddles in sun | That splash reached the roof. |
| qui_susp_1 | kid | quiet trip, sure it's a trick | Wait, why's nobody hiding in the back? |
| qui_susp_2 | kid | quiet trip, sure it's a trick | Is that sun even allowed right now? |
| qui_susp_3 | kid | quiet trip, sure it's a trick | Something's got to jump out soon, right? |
| qui_susp_4 | kid | quiet trip, sure it's a trick | Why aren't the lights flickering yet? |

### Copied crew member: kids noticing two of you (5)

| id | who | when | line |
|---|---|---|---|
| cpy_kid_1 | kid | Trip 11+, two identical crew members | Wait, which yellow coat's the real one? |
| cpy_kid_2 | kid | Trip 11+, two identical crew members | Why are there two of you standing there? |
| cpy_kid_3 | kid | Trip 11+, two identical crew members | That one's holding the mop upside down. |
| cpy_kid_4 | kid | Trip 11+, two identical crew members | Don't let the copy grab the steering wheel! |
| cpy_kid_5 | kid | Trip 11+, two identical crew members | You're standing in two rows at once. |
| roof_kid_1 | kid | something knocks on the roof | Something up there wants to come in. |
| roof_kid_2 | kid | something knocks on the roof | Is that knocking for us? |
| roof_kid_3 | kid | my own thing knocks on the roof | That's my stuff dancing up there. |
| roof_ok_1 | kid | its thing is tied down again | Stay. Good luggage. |
| roof_fell_1 | kid | it fell off the roof | Something just waved at us from the road. |

---

## 4. Fish kids, and Lana (26)

| id | who | when | line |
|---|---|---|---|
| f_dry_01 | fish kid | water bowl running low | My bowl's down to my chin. |
| f_dry_02 | fish kid | water bowl running low | Hey, I'm breathing air up here. |
| f_dry_03 | fish kid | water bowl running low | Put the hose in my bowl, quick. |
| f_dry_04 | fish kid | water bowl running low | My fins are sticking to the glass. |
| f_dry_05 | fish kid | water bowl running low | Don't tilt me, last inch left. |
| f_land_01 | fish kid | looking out at dry land | Wait, why doesn't anything float up here? |
| f_land_02 | fish kid | looking out at dry land | How do trees stay in one spot? |
| f_land_03 | fish kid | looking out at dry land | Why is your air falling in drops? |
| f_land_04 | fish kid | looking out at dry land | Do land cats ever swim to school? |
| f_land_05 | fish kid | looking out at dry land | That grass looks sharp, does it bite? |
| f_ride_01 | fish kid | boarding with water bowl | Careful, I slosh on sharp hills. |
| f_ride_02 | fish kid | sitting by hedgehog | Keep your spikes away from my bowl. |
| f_ride_03 | fish kid | bus dives under water | Finally, my bowl's light again. |
| f_ride_04 | fish kid | underwater, passing flooded town | My grandma sleeps in the bread oven. |
| f_ride_05 | fish kid | leaving through back lock | Hold the hatch, my bag floats. |
| f_nika_01 | Nika | quiet stretch, no contraction: a fake says it too | Look, my scarf floats like a tail. |
| f_nika_02 | Nika | somebody beside her is scared | You can hold my paw. |
| f_nika_03 | Nika | quiet stretch, Lana beside her | Lana, you left your mitten at school again. |
| f_nika_04 | Nika | helps Lana with her bowl, last stretch | Ears in, Lana. Now the cap. |
| f_tavi_01 | Tavi | scared of thunder, or above water | Is the thunder allowed to do that? |
| f_tavi_02 | Tavi | quiet stretch | My bag can sit in front of me. |
| f_bo_01 | Bo | quiet stretch | Hic. That was a big bubble. |
| k_lana_01 | Lana | quiet stretch | I am having soup with my sister tonight. |
| k_lana_02 | Lana | quiet stretch, Nika beside her | Nika snores, but only a little. |
| k_lana_03 | Lana | quiet stretch, Nika beside her | Nika takes most of our blanket. |
| k_lana_04 | Lana | puts on her bowl alone, last stretch | My ears tickle in here. |

### Elfi and Josie Buckley (11)

A fake that copies one of them says the same lines, so none of them has a contraction (as with the fish kids). What really happened stands in `kyuti-story.md`; nobody on the bus says that Elfi is wrong.

| id | who | when | line |
|---|---|---|---|
| k_elfi_01 | Elfi | now and then, on one trip in three | Nika stole my walkie-talkie. Everybody knows it. |
| k_elfi_02 | Elfi | any road | I am always right. Ask Josie. |
| k_elfi_03 | Elfi | any road | I can moo louder than your horn. |
| k_elfi_04 | Elfi | any road | Our hay is the best. I tasted it. |
| k_elfi_05 | Elfi | any road | I waved first. The cloud started it. |
| k_elfi_06 | Elfi | after Josie stood up for her, a little late | Right. |
| k_josie_01 | Josie | right after k_elfi_01, beside her | Nika stole it. Elfi told me. |
| k_josie_02 | Josie | the same, another time | Elfi never lies. Ask anybody. |
| k_josie_03 | Josie | any road, beside Elfi | My sister is the loud one. |
| k_josie_04 | Josie | any road, beside Elfi | Elfi gets the window. She called it. |
| k_josie_05 | Josie | any road, without Elfi | I am saving this seat for Elfi. |
| k_elfi_07 | Elfi | after Nika has given it back | She had it. Everybody saw it. |
| k_josie_06 | Josie | after the first talk with Nika | Nika steals things. Elfi told me. |
| k_josie_07 | Josie | after the third one | That is why Benno is gone. |

---

## 5. Aliens

### At the door (15)

| id | who | when | line |
|---|---|---|---|
| a_door_01 | alien | holding fake card at door | Hello driver, I am seven years. |
| a_door_02 | alien | holding fake card at door | Here is my dry paper card. |
| a_door_03 | alien | holding fake card at door | Today at school I learned many numbers. |
| a_door_04 | alien | holding fake card at door | Please take me to fourteen House Street. |
| a_door_05 | alien | holding fake card at door | Yes, these are my standard two ears. |
| a_door_06 | alien | holding fake card at door | My shoes match, both are for left. |
| a_door_07 | alien | holding fake card at door | Hello, I am ready for home now. |
| a_door_08 | alien | holding fake card at door | Today at school we sat on chairs. |
| a_door_09 | alien | holding fake card at door | Do not mind the blinking photo. |
| a_door_10 | alien | holding fake card at door | I have my backpack and my card. |
| a_door_11 | alien | holding fake card at door | The school stamped my card this morning. |
| a_door_12 | alien | holding fake card at door | Hello bus driver, I did all my homework. |
| a_door_13 | alien | holding fake card at door | I live in the house with doors. |
| a_door_14 | alien | holding fake card at door | Let me on, I brought two shoes. |
| a_door_15 | alien | holding fake card at door | My name is written on the paper. |

### Pretending on the bus (15)

| id | who | when | line |
|---|---|---|---|
| a_bus_01 | alien | seated, trying to blend in | I enjoy riding inside this yellow bus. |
| a_bus_02 | alien | seated, trying to blend in | My favorite snack is warm salt. |
| a_bus_03 | alien | seated, trying to blend in | How many toes go in one sock? |
| a_bus_04 | alien | seated, trying to blend in | My favorite school class is sitting down. |
| a_bus_05 | alien | drinking cocoa | This hot brown water is very good. |
| a_bus_06 | alien | seated, trying to blend in | Watch me do a normal yawn. |
| a_bus_07 | alien | seated, trying to blend in | My seat is the right height today. |
| a_bus_08 | alien | talking to real kid | Do you want to trade half an onion? |
| a_bus_09 | alien | disguised as fire extinguisher | I am a normal red metal tank. |
| a_bus_10 | alien | copied kid next to it | There were always two of us. |
| a_bus_11 | alien | blanket hovering above it | Blankets float when the wind blows. |
| a_bus_12 | alien | seated, trying to blend in | Is it my stop yet? Never mind. |
| a_bus_13 | alien | disguised as starfish in sub | I am a starfish, do not poke. |
| a_bus_14 | alien | seated, trying to blend in | School was fine. We did school things. |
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

### At the workshop card table during break (6)

| id | who | when | line |
|---|---|---|---|
| a_table_1 | alien | playing cards at Lou's | I have four kings and a bus card. |
| a_table_2 | alien | playing cards at Lou's | Is seven bigger than four? Good. |
| a_table_3 | alien | playing cards at Lou's | Your turn. Put down a red one. |
| a_table_4 | alien | drinking cocoa at Lou's | My cocoa stopped floating when I sat down. |
| a_table_5 | alien | playing cards at Lou's | I won. I have all the cards now. |
| a_table_6 | alien | playing cards at Lou's | Do not look at my cards, please. |

### Copied crew member (from Trip 11, never contracts, at most 8 words)

| id | who | when | line |
|---|---|---|---|
| cpy_alien_1 | alien | copied a crew member | Hello crew. I am the real driver here. |
| cpy_alien_2 | alien | copied a crew member | Grab the other one, not me, please. |
| cpy_alien_3 | alien | copied a crew member | I wear this yellow coat every single day. |
| cpy_alien_4 | alien | copied a crew member | Do not look in the mirror right now. |
| cpy_alien_5 | alien | copied a crew member | I am pouring normal cocoa for our kids. |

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

## 6. Radio and dispatch (Marge Novak)

Marge Novak (she/her, an old bloodhound lady with style, cat-eye glasses, mustard cardigan, and chipped mug) runs dispatch from a lit glass box up five steps in Lou's hall (`people.md`). She has seen every storm, never raises her voice, is dry and fond of the crew, and never uses pet names or old-lady jokes. Her small ongoing thread: a pigeon moves into her office and appears at most four times on the radio (Trips 1, 6, 16, and 21), plus in person at Lou's break. Her small disagreement with Lou Carter: Lou insists on warming the engine before leaving the workshop; Marge insists on rolling straight out before the storm gains on you.

### Opening lines: Trips 1, 2, 3, 6, 11, 16, 21 (3 each)

| id | who | when | line |
|---|---|---|---|
| rad_t1_01 | Marge Novak | Trip 1 start (variant 1) | Marge here. Two kids missed pickup at Rain Shelter. |
| rad_t1_02 | Marge Novak | Trip 1 start (variant 2) | Hare and fox are waiting at Rain Shelter. |
| rad_t2_01 | Marge Novak | Trip 2 start (variant 1) | Puddles got deeper and the kids are grumpy today. |
| rad_t3_01 | Marge Novak | Trip 3 start (variant 1) | River took the bridge, so you're floating across today. |
| rad_t3_02 | Marge Novak | Trip 3 start (variant 2) | Thirty seconds on water where the bridge used to be. |
| rad_t3_03 | Marge Novak | Trip 3 start (variant 3) | Float lever's live. Pull it at the river. |
| rad_t6_01 | Marge Novak | Trip 6 start (variant 1) | Streets went under, so drop kids at upstairs windows. |
| rad_t6_02 | Marge Novak | Trip 6 start (variant 2) | Keep corks handy down in the flooded streets. |
| rad_t11_01 | Marge Novak | Trip 11 start (variant 1) | Shut every window before you dive to the front doors. |
| rad_t11_02 | Marge Novak | Trip 11 start (variant 2) | Fish families moved into the dry kitchens down there. |
| rad_t16_01 | Marge Novak | Trip 16 start (variant 1) | The storm lifted the houses into the sky, so pull the lever and fill the blimp. |
| rad_t16_02 | Marge Novak | Trip 16 start (variant 2) | Kids float up in the air, so pull them back down. |
| rad_t21_01 | Marge Novak | Trip 21 start (variant 1) | Routes mix now. Check the workshop sign first. |
| rad_t21_02 | Marge Novak | Trip 21 start (variant 2) | Check the sign above the workshop exit. |

### Opening lines: later trips (12)

| id | who | when | line |
|---|---|---|---|
| rad_lat_01 | Marge Novak | later trip start | Build your lead early while the storm's still back. |
| rad_lat_02 | Marge Novak | later trip start | Don't linger at Oak School today. |
| rad_lat_03 | Marge Novak | later trip start | Check your mirror right after any prank. |
| rad_lat_05 | Marge Novak | later trip start | Hot cocoa's ready in back if you need courage. |
| rad_lat_06 | Marge Novak | later trip start | Storm's moving quicker today, so don't stall at school. |
| rad_lat_10 | Marge Novak | later trip start | Watch the mirror closely for two sneaky ones today. |
| rad_lat_11 | Marge Novak | later trip start | Keep ceiling lamps lit so dark rows don't drain you. |
| rad_lat_12 | Marge Novak | later trip start | Watch your coat buttons whenever a lamp blows. |

### Stage ends (4)

| id | who | when | line |
|---|---|---|---|
| rad_stg_01 | Marge Novak | after Trip 5 | Dry stage is done and the streets are filling fast. |
| rad_stg_02 | Marge Novak | after Trip 10 | Boat stage cleared before the roofs go under. |
| rad_stg_03 | Marge Novak | after Trip 15 | Done under water, and wind's lifting porches now. |
| rad_stg_04 | Marge Novak | after Trip 20 | Check the workshop exit sign from Trip 21 on. |

### Lead gets small (5)

| id | who | when | line |
|---|---|---|---|
| rad_low_01 | Marge Novak | storm cloud close behind | Storm cloud's right on your bumper. |
| rad_low_02 | Marge Novak | storm cloud close behind | Shut those doors before your lead's gone. |
| rad_low_03 | Marge Novak | storm cloud close behind | Green wall's touching your back glass. |
| rad_low_04 | Marge Novak | storm cloud close behind | Finish fast because you've got no lead left. |

### Storm has caught you (5)

| id | who | when | line |
|---|---|---|---|
| rad_cgt_01 | Marge Novak | inside storm, 60s timer starts | Cloud got you. Sixty seconds to break out. |
| rad_cgt_02 | Marge Novak | inside storm, 60s timer starts | Keep pushing forward through the storm wall. |
| rad_cgt_03 | Marge Novak | inside storm, 60s timer starts | Your coat buttons are dimming in that wall. |
| rad_cgt_04 | Marge Novak | inside storm, 60s timer starts | Don't stop moving inside the cloud. |
| rad_cgt_05 | Marge Novak | inside storm, repeat capture | Harder to break out this time. Don't let up. |

### Breaking out of the storm (4)

| id | who | when | line |
|---|---|---|---|
| rad_brk_01 | Marge Novak | broke out of storm | You're through with a small lead ahead. |
| rad_brk_02 | Marge Novak | broke out of storm | Out of the dark, so don't lose that gap. |
| rad_brk_03 | Marge Novak | broke out of storm | Wind just dropped off your roof. |
| rad_brk_04 | Marge Novak | broke out of storm | Back on my screen with seconds to spare. |

### End of a run (6)

| id | who | when | line |
|---|---|---|---|
| rad_end_01 | Marge Novak | run ends in storm | Storm took the road, so shut the engine down. |
| rad_end_03 | Marge Novak | run ends in storm | Shift's over. Your coins and bus parts are safe. |
| rad_end_04 | Marge Novak | run ends, 0 courage | All coat buttons went dark. Rest till morning. |
| rad_end_05 | Marge Novak | run ends, 0 courage | Out of courage. Warm up back at the workshop. |

### Twists from story.md (9)

| id | who | when | line |
|---|---|---|---|
| rad_tw_01 | Marge Novak | twist: all hedgehogs | Every kid is a hedgehog today. Don't brake hard, it scares them. |
| rad_tw_02 | Marge Novak | twist: birthday cake | Drive smoothly so the birthday cake doesn't tip over. |
| rad_tw_03 | Marge Novak | twist: power cut | The town power is out and lamps burn down. Keep lighting them. |
| rad_tw_04 | Marge Novak | twist: all kids asleep | All the kids are sleepy today, so walk them to their doors. |
| rad_tw_05 | Marge Novak | twist: class trip with twins | It's a class trip with twins. Twins always want the same thing. |
| rad_tw_06 | Marge Novak | twist: wrong bags | Every kid has the wrong bag. Swap them until the numbers match. |
| rad_tw_08 | Marge Novak | twist: more fakes | Careful at the doors today, there are more fakes than usual. |
| rad_tw_09 | Marge Novak | twist: fog | It's foggy and the mirror mists up. Wipe it or open a window. |
| rad_tw_10 | Marge Novak | twist: wind | Strong wind today. Hold the wheel and keep the windows shut. |

### Kid left behind and mode changes

| id | who | when | line |
|---|---|---|---|
| rad_kid_01 | Marge Novak | real kid found on alien card | Marked the real kid's stop on your route. |
| rad_kid_02 | Marge Novak | real kid found on alien card | Real kid's still waiting down the road. |
| rad_kid_03 | Marge Novak | real kid found on alien card | Check that name because someone's still in the rain. |
| rad_kid_04 | Marge Novak | real kid found on alien card | The real kid's waiting under a tree ahead. |
| rad_kid_05 | Marge Novak | real kid found on alien card | Good catch. Go grab the kid they copied. |
| rad_boat_01 | Marge Novak | bus switches to floats | Keep your nose straight into those waves. |
| rad_sub_01 | Marge Novak | bus dives under water | Watch your periscope once you go under. |
| rad_air_01 | Marge Novak | Trip 16, houses in air | Houses are drifting past the wires. |

### Gas, costume kid, and breakdowns (sign only)

| id | who | when | line |
|---|---|---|---|
| rad_fuel_low | Marge Novak | fuel needle below 25 | Fuel light's blinking on my board. |
| rad_fuel_ahead | Marge Novak | gas station 8s ahead | Gas station's coming up on your right. |
| rad_costume_seen | Marge Novak | costume kid spotted at stop | Saw a tiny bed sheet waiting by the curb. |
| rad_costume_late | Marge Novak | any other costume, after trip 3 | Kid in a costume waiting by the curb. |
| rad_item_miss | Marge Novak | costume kid stole something | Something's missing off your wall since pickup. |
| brk_tyr_r1 | Marge Novak | flat tire (sign only) | Hear that thumping? Your bus is leaning hard. |
| brk_lek_r1 | Marge Novak | boat leaks (sign only) | Water's coming through your floorboards down there. |
| brk_bol_r1 | Marge Novak | engine boils (sign only) | Steam's pouring off your hood right now. |
| brk_dor_r1 | Marge Novak | door jams (sign only) | That door's squealing and stuck half open. |
| brk_lmp_r1 | Marge Novak | headlamps out (sign only) | Your headlamps just flickered out on my chart. |

### Quiet warnings before the boss boards (6)

| id | who | when | line |
|---|---|---|---|
| rad_boss_first | Marge Novak | Trip 5, 15s before boss boards for first time | The boss is boarding next stop. Clean up fast. |
| rad_boss_1 | Marge Novak | 15s before boss boards | Quiet heads-up, the boss is waiting at the next stop. |
| rad_boss_2 | Marge Novak | 15s before boss boards | Boss is boarding next, so mop up and latch the box. |
| rad_boss_3 | Marge Novak | 15s before boss boards | The boss is waiting ahead. Check your lamps. |
| rad_boss_4 | Marge Novak | 15s before boss boards | Fifteen seconds till the boss gets on. Hang wet blankets. |
| rad_boss_5 | Marge Novak | 15s before boss boards | Boss is stepping out by the curb. Look sharp. |

### Marge in person at Lou's break (16)

| id | who | when | line |
|---|---|---|---|
| mrg_hi_1 | Marge Novak | crew arrives at Lou's break | Come warm your paws by the stove after that trip. |
| mrg_hi_3 | Marge Novak | crew arrives at Lou's break | Take a minute while my map's quiet. |
| mrg_hi_5 | Marge Novak | crew arrives at Lou's break | Glad you're back in before the rain picks up. |
| mrg_hi_6 | Marge Novak | crew arrives at Lou's break | Good work out there. Rest your legs a minute. |
| mrg_go_1 | Marge Novak | tapping on glass as bus leaves | Route's clear ahead, see you next break. |
| mrg_go_2 | Marge Novak | tapping on glass as bus leaves | Have a steady run out there. |
| mrg_go_4 | Marge Novak | tapping on glass as bus leaves | I'm right here on the radio if trouble starts. |

### Shift report remarks: Marge (33, handwritten, at most 8 words)

| id | who | when | line |
|---|---|---|---|
| rep_marge_all_home_1 | Marge Novak | remark: all kids home | Every kid home, my board's all green. |
| rep_marge_all_home_2 | Marge Novak | remark: all kids home | Not a single kid missed tonight. |
| rep_marge_all_home_3 | Marge Novak | remark: all kids home | Full count home. Take five by the stove. |
| rep_marge_late_1 | Marge Novak | remark: a kid late | One ran late, still made it to dinner. |
| rep_marge_late_2 | Marge Novak | remark: a kid late | Bit behind at the stop, nobody minded. |
| rep_marge_late_3 | Marge Novak | remark: a kid late | Tight clock today, glad everyone got home. |
| rep_marge_lamp_1 | Marge Novak | remark: lamp dark | Lou's got spare bulbs for that dark row. |
| rep_marge_lamp_2 | Marge Novak | remark: lamp dark | One lamp stayed out way too long. |
| rep_marge_lamp_3 | Marge Novak | remark: lamp dark | Dark seat in back. Don't let it linger. |
| rep_marge_cocoa_1 | Marge Novak | remark: cocoa spilled | Ease off on the turns to save cocoa. |
| rep_marge_cocoa_2 | Marge Novak | remark: cocoa spilled | Spilled cocoa again, at least it smells good. |
| rep_marge_cocoa_3 | Marge Novak | remark: cocoa spilled | Half a mug hit row two. Mop's handy. |
| rep_marge_damp_1 | Marge Novak | remark: damp blankets | Hang those wet blankets on the heater sooner. |
| rep_marge_damp_2 | Marge Novak | remark: damp blankets | Damp wool on the bench won't warm anyone. |
| rep_marge_damp_3 | Marge Novak | remark: damp blankets | Couple wet blankets left over. Rack's warm now. |
| rep_marge_aliens_1 | Marge Novak | remark: many aliens caught | Good eyes catching all those green ones. |
| rep_marge_aliens_2 | Marge Novak | remark: many aliens caught | Full card table in the corner tonight. |
| rep_marge_aliens_3 | Marge Novak | remark: many aliens caught | Busy catch today. Box barely shut. |
| rep_marge_missed_alien_1 | Marge Novak | remark: alien got home with family | Someone's porch has a very quiet extra kid. |
| rep_marge_missed_alien_2 | Marge Novak | remark: alien got home with family | One slipped home with the wrong family tonight. |
| rep_marge_missed_alien_3 | Marge Novak | remark: alien got home with family | One family got a strange dinner guest tonight. |
| rep_marge_clean_1 | Marge Novak | remark: nothing went wrong | Nothing broke, nobody cried. I'm almost bored. |
| rep_marge_clean_2 | Marge Novak | remark: nothing went wrong | Even Lou's got nothing to grumble about today. |
| rep_marge_clean_3 | Marge Novak | remark: nothing went wrong | Nice quiet run on my end tonight. |
| rep_marge_storm_1 | Marge Novak | remark: storm was close | That green cloud nearly brushed your bumper. |
| rep_marge_storm_2 | Marge Novak | remark: storm was close | Storm nearly had you. Glad you're in. |
| rep_marge_storm_3 | Marge Novak | remark: storm was close | Cutting it awfully close ahead of that wall. |
| rep_marge_bumpy_1 | Marge Novak | remark: bumpy driving | Hit enough potholes to rattle my mug here. |
| rep_marge_bumpy_2 | Marge Novak | remark: bumpy driving | Steer around the worst bumps on Mill Bend. |
| rep_marge_bumpy_3 | Marge Novak | remark: bumpy driving | Lou's already eyeing your tires after those bumps. |
| rep_marge_curled_1 | Marge Novak | remark: somebody was curled up | Saw a hood snap shut out there. |
| rep_marge_curled_2 | Marge Novak | remark: somebody was curled up | Grab some extra cocoa after that scare. |
| rep_marge_curled_3 | Marge Novak | remark: somebody was curled up | You got back up. That's what counts. |
| rep_acc_1 | Marge Novak | remark: friend sprayed with foam | Foam goes on the cocoa, not your crew. |
| rep_acc_2 | Marge Novak | remark: friend put in Lost and Found | Lost and Found isn't for fellow drivers. |
| rep_acc_3 | Marge Novak | remark: friend came out wearing lost hat | Nice hat you found inside that crate. |
| rep_acc_4 | Marge Novak | remark: hard brake sat crew down | Easy on that brake pedal next trip. |
| rep_acc_5 | Marge Novak | remark: friend accidents | Kids haven't laughed that hard since June. |
| rep_acc_6 | Marge Novak | remark: hard brake sat crew down | Try keeping your boots on the floor. |
| rep_quiet_1 | Marge Novak | remark: quiet trip | Not one fake. Just wet shoes. |
| rep_quiet_2 | Marge Novak | remark: quiet trip | Eye of the storm. Glad you enjoyed it. |
| rep_quiet_3 | Marge Novak | remark: quiet trip | Nothing jumped out. I checked. |
| rep_quiet_4 | Marge Novak | remark: quiet trip | Even Lou left the door open. |

### Frozen kid, quiet trip, copied crew, and after-report crackle (13)

| id | who | when | line |
|---|---|---|---|
| frz_radio_1 | Marge Novak | frozen kid in storm (sign only) | Cold snap in that wave, someone's shivering hard back there. |
| frz_radio_2 | Marge Novak | frozen kid in storm (sign only) | That storm wind's freezing, check on your quietest kid. |
| qui_radio_1 | Marge Novak | quiet trip starts, doesn't trust it | Clear sky, dry streets. I don't trust it. |
| qui_radio_2 | Marge Novak | quiet trip starts, doesn't trust it | Sun's out today. Enjoy it. |
| qui_radio_3 | Marge Novak | quiet trip starts, doesn't trust it | There's no storm on my map at all. |
| qui_radio_4 | Marge Novak | quiet trip starts, doesn't trust it | Everybody's hanging their laundry outside. |
| qui_end_1 | Marge Novak | end of quiet trip, storm returns | There it is. Clouds coming back over the hill. |
| qui_end_2 | Marge Novak | end of quiet trip, storm returns | Wind's back. Break's over, crew. |
| wth_dark | Marge Novak | weather when the radio goes on (Trip 28+) | Foggy and dark up ahead. |
| wth_storm | Marge Novak | weather when the radio goes on (Trip 28+) | Big wind on its way to you. |
| wth_odd | Marge Novak | weather when the radio goes on (Trip 28+) | Something odd on your road. |
| wth_block | Marge Novak | weather when the radio goes on (Trip 28+) | Something's lying across your road. |
| wth_clear | Marge Novak | weather when the radio goes on (Trip 28+) | Nothing but road ahead. |
| bolt_run_1 | Marge Novak | a fake runs after the bus (Trip 27+) | Somebody green is running after your bus. |
| cpy_radio_1 | Marge Novak | Trip 11+, alien copied a crew member | There's one raincoat too many on your bus. |
| roof_back_3 | Marge Novak | fell off the bus's roof, found on the road | Somebody found your luggage. It wants an apology. |
| aft_radio_1 | Marge Novak | after shift report, cut off by crackle | Wait, something just walked past the workshop with... |
| aft_radio_2 | Marge Novak | after shift report, cut off by crackle | Hold on, why's the gate light blinking on my... |
| aft_radio_3 | Marge Novak | after shift report, cut off by crackle | Crew, did anybody leave a spare bus outside my... |
| aft_radio_4 | Marge Novak | after shift report, cut off by crackle | That wasn't thunder, my whole window just rattled from... |

---

## 7. Workshop and mechanic (Lou Carter)

- **Name:** Lou Carter (old tortoise)
- **Mood:** Gruff, proud of solid iron and tight bolts, fussy about people scratching the bus paint, secretly fond of the crew.
- **Small ongoing thing:** Growing one stubborn tomato plant in an old oil tin by the workshop door. He frets over it when the rain gets heavy and straps cork floats to the tin when the shop starts floating.
- **Disagreement with Marge Novak:** Lou insists you must warm the bus engine for two minutes before rolling out. Marge insists on driving straight out cold before the storm catches up.

### Greetings (10)

| id | who | when | line |
|---|---|---|---|
| mch_hi_01 | Lou Carter | bus drives into workshop | Park straight and let that engine cool first. |
| mch_hi_02 | Lou Carter | bus drives into workshop | Another scratch on the bumper already? |
| mch_hi_03 | Lou Carter | bus drives into workshop | Marge rushed you out cold again, didn't she? Listen to that knock. |
| mch_hi_04 | Lou Carter | bus drives into workshop | Pull up by the crane if you're buying anything heavy. |
| mch_hi_05 | Lou Carter | bus drives into workshop | Don't bump my tomato tin, it grew a green lump. |
| mch_hi_06 | Lou Carter | bus drives into workshop | Small shelf's stocked for next trip if you need supplies. |
| mch_hi_07 | Lou Carter | bus drives into workshop | Chalk's out if you want to test a part. |
| mch_hi_08 | Lou Carter | bus drives into workshop | How'd you burn the coffee on a four-minute drive? |
| mch_hi_09 | Lou Carter | bus drives into workshop | Sit in the bus when you're done, and warm the motor. |
| mch_hi_10 | Lou Carter | bus drives into workshop | That new sheet comes off next stage. |

### Buying each part (18)

| id | who | when | line |
|---|---|---|---|
| mch_buy_01 | Lou Carter | bought Spare wheel | Keep a paw on that wheel so it won't roll off. |
| mch_buy_02 | Lou Carter | bought Thermos | Don't tell Marge I used her good coffee roast. |
| mch_buy_03 | Lou Carter | bought Bread for geese | Geese love stale loaves more than your bumper. |
| mch_buy_04 | Lou Carter | bought Desk bell | Nice loud ring wakes sleepers faster than shouting. |
| mch_buy_can | Lou Carter | bought Gas can | Emergency gas for when the needle's dead. |
| mch_buy_05 | Lou Carter | bought Extra seats | Bolt them down tight or the kids rattle loose. |
| mch_buy_06 | Lou Carter | bought Wide door | Crane's right there if that frame's too heavy. |
| mch_buy_07 | Lou Carter | bought Two-tap cocoa | Try not to burn these double brass spouts. |
| mch_buy_08 | Lou Carter | bought Winch | Steel cable pulls you out of mud and ditches both. |
| mch_buy_09 | Lou Carter | bought Brighter lamps | Thick warm bulbs keep your coat buttons bright. |
| mch_buy_10 | Lou Carter | bought Paint | Watch your sleeves on that wet paint. |
| mch_buy_11 | Lou Carter | bought Curtains | Heavy cloth slides shut fast for rain and knockers. |
| mch_buy_12 | Lou Carter | bought Horns | Two blasts on that brass horn wake the whole hill. |
| mch_buy_rack5 | Lou Carter | bought Bigger drying rack | Five hooks on that bar, won't run short now. |
| mch_buy_fuse4 | Lou Carter | bought Fourth power lamp | A fourth lamp on the panel, so four things run at once. |
| mch_buy_rackfan | Lou Carter | bought Heater fan | Heater fan's wired in, dries wool twice as fast. |
| mch_buy_rackup | Lou Carter | bought Ceiling rack | Pulley's rigged up so wet wool won't block your mirror. |
| mch_buy_13 | Lou Carter | bought Stairs | Use my crane if those oak steps get heavy. |
| mch_buy_14 | Lou Carter | bought Second floor | Bolt every corner and you've got a real bus. |

### Buying nothing (5)

| id | who | when | line |
|---|---|---|---|
| mch_no_01 | Lou Carter | crew sits to leave without buying | Just passing through? Save your coins for the stairs. |
| mch_no_02 | Lou Carter | crew sits to leave without buying | At least warm the oil thirty seconds before you leave. |
| mch_no_03 | Lou Carter | crew sits to leave without buying | Tell Marge I said stop rushing you out cold. |
| mch_no_04 | Lou Carter | crew sits to leave without buying | Don't clip my tomato tin on your way out. |
| mch_no_05 | Lou Carter | crew sits to leave without buying | More room on my wall till next trip. |

### Cannot afford a part (4)

| id | who | when | line |
|---|---|---|---|
| mch_can_01 | Lou Carter | crew tries to buy without enough coins | You're a few coins short for that one. |
| mch_can_02 | Lou Carter | crew tries to buy without enough coins | Brass isn't cheap. Try the small shelf for now. |
| mch_can_03 | Lou Carter | crew tries to buy without enough coins | Take the higher-pay road if you want that part. |
| mch_can_04 | Lou Carter | crew tries to buy without enough coins | I don't do credit in this shop. |

### Workshop floats (4)

| id | who | when | line |
|---|---|---|---|
| mch_flt_01 | Lou Carter | workshop floating, Trips 6+ | Shop floats fine since I tied corks to my tomato tin. |
| mch_flt_02 | Lou Carter | workshop floating, Trips 6+ | Watch the waves while bolting or you'll feed the fish. |
| mch_flt_03 | Lou Carter | workshop floating, Trips 6+ | Water doesn't bother a tortoise, just rust on my saws. |
| mch_flt_04 | Lou Carter | workshop floating, Trips 6+ | Tie off at the cleats and still warm the engine. |

### Returning with a mended breakdown (5)

| id | who | when | line |
|---|---|---|---|
| brk_tyr_m1 | Lou Carter | returned after flat tire fix | Nice wheel swap. Glad it didn't roll far. |
| brk_lek_m1 | Lou Carter | returned after plugging leaks | Floor's way drier than last trip. |
| brk_bol_m1 | Lou Carter | returned after cooling engine | Engine boiled over again? Good thing you cooled it down. |
| brk_dor_m1 | Lou Carter | returned after freeing door | Door's straight again so I'll oil the track tonight. |
| brk_lmp_m1 | Lou Carter | returned after bulb swap | Clean bulb swap. Try keeping both lit this time. |

### Free gifts after Trip 1 and Trip 2 (2)

| id | who | when | line |
|---|---|---|---|
| mch_gift_1 | Lou Carter | after Trip 1, bolts brighter lamp on free | I've bolted on a brighter lamp for free before it gets dark. |
| mch_gift_2 | Lou Carter | after Trip 2, bolts second mug holder on free | That second mug holder's free since you'll need more cocoa. |

### During the break at Lou's (4)

| id | who | when | line |
|---|---|---|---|
| mch_break_1 | Lou Carter | crew resting at Lou's | Rest by the stove while the cocoa pot's filling. |
| mch_break_2 | Lou Carter | crew resting at Lou's | No rush, the storm can't get past my gate. |
| mch_break_3 | Lou Carter | crew resting at Lou's | I'll swap the blown lamps while you warm up. |
| mch_break_4 | Lou Carter | crew resting at Lou's | You'll hear the kettle when the bus is ready. |
| mch_mop_1 | Lou Carter | after Trip 1, he has cleaned the bus | I went over your floor. Don't get used to it. |
| mch_mop_2 | Lou Carter | after Trip 2, he has cleaned the bus | Floor's done, and that was the last time. Mop's by the door. |
| mch_clean_1 | Lou Carter | the crew has wiped up the last spot | Huh. So that's what color the floor is. |
| mch_clean_2 | Lou Carter | the crew has wiped up the last spot | Clean enough. I'd still wipe my boots. |
| mch_clean_3 | Lou Carter | the crew has wiped up the last spot | Give it one stop. |
| mch_clean_4 | Lou Carter | the crew has wiped up the last spot | Marge won't believe me. |

### Something moves at Lou's after the shift report (6)

| id | who | when | line |
|---|---|---|---|
| aft_gate_1 | Lou Carter | knock at workshop gate after report | Who's knocking on the gate this late in rain? |
| aft_gate_2 | Lou Carter | knock at workshop gate after report | Didn't order parts tonight, somebody's tapping that steel door. |
| aft_gate_3 | Lou Carter | knock at workshop gate after report | Hold your mugs, something just leaned against my gate. |
| aft_box_1 | Lou Carter | Lost and Found box giggling after report | Either my tools are laughing or that box isn't shut. |
| aft_box_2 | Lou Carter | Lost and Found box giggling after report | Don't look now, your Lost and Found's giggling again. |
| aft_box_3 | Lou Carter | Lost and Found box giggling after report | Something inside that back box is laughing. |

---

## 8. Families, station, and the boss (Arthur Cole)

### Normal (12)

| id | who | when | line |
|---|---|---|---|
| fam_draw_1 | family | their kid gives them its picture | Oh, that's going on the fridge. |
| fam_draw_2 | family | their kid gives them its picture | You made this on the bus? |
| fam_ok_01 | parent | kid arrives on time | Come on in, soup's nearly done. |
| fam_ok_02 | parent | kid arrives on time | Boots off right there, you're dripping. |
| fam_ok_03 | parent | kid arrives on time | Thanks, watch the puddle by the gate. |
| fam_ok_04 | parent | kid arrives on time | Wash your paws, dinner's on. |
| fam_ok_05 | parent | kid arrives on time | Oh good, I just drained the pasta. |
| fam_ok_06 | parent | kid arrives on time | Leave your wet bag by the heater. |
| fam_ok_07 | parent | kid arrives on time | Thanks, hope you're keeping dry out there. |
| fam_ok_08 | parent | kid arrives on time | In you go, bread's out. |
| fam_ok_09 | parent | kid arrives on time | Wait, is that your coat or Sam's? |
| fam_ok_10 | parent | kid arrives on time | Come eat before the potatoes go cold. |
| fam_ok_11 | parent | kid arrives on time | Thanks, the rice just boiled over twice. |
| fam_ok_12 | parent | kid arrives on time | Inside, inside, you're letting heat out. |

### Bus came late (6)

| id | who | when | line |
|---|---|---|---|
| roof_back_1 | parent | fell off the bus's roof, found on the road | This fell on our step. It isn't talking to you. |
| roof_back_2 | parent | fell off the bus's roof, found on the road | Is this yours? It's wet, and a bit hurt. |
| fam_late_01 | parent | bus arrives late | Oh good, the stew's boiled down twice. |
| fam_late_02 | parent | bus arrives late | I've got your plate in the oven. |
| fam_late_03 | parent | bus arrives late | Tree down again? Come warm your ears. |
| fam_late_04 | parent | bus arrives late | We saw that storm over the hill. |
| fam_late_05 | parent | bus arrives late | Don't mind the clock, glad you're back. |
| fam_late_06 | parent | bus arrives late | I was about to put my boots on. |

### Got an alien by mistake (6)

| id | who | when | line |
|---|---|---|---|
| fam_aln_01 | parent | oblivious, holding spoon | You're awfully wet tonight, get inside. |
| fam_aln_02 | parent | oblivious, stirring pot | Wash up, you look a bit green. |
| fam_aln_03 | parent | oblivious, wiping hands | Did you get a haircut at school? |
| fam_aln_04 | parent | oblivious, turning back to stove | Stop squinting at the lamp and eat. |
| fam_aln_05 | parent | oblivious, sniffing | You smell like pond mud, straight upstairs. |
| fam_aln_06 | parent | oblivious, holding towel | Take that sticky coat off in the hall. |

### Handing over a sleeping kid at the door (8, quiet)

| id | who | when | line |
|---|---|---|---|
| slp_home_1 | parent | receiving sleeping kid quietly | There you are, sleepyhead. Come in. |
| slp_home_2 | parent | receiving sleeping kid quietly | Fell asleep again? Let me take the bag. |
| slp_home_3 | parent | receiving sleeping kid quietly | Watch the step, sleepyhead. |
| slp_home_4 | parent | receiving sleeping kid quietly | Thanks for walking them over. |
| slp_home_5 | parent | receiving sleeping kid quietly | Boots off, then straight to bed. |
| slp_home_6 | parent | receiving sleeping kid quietly | Thanks. I've been up since five myself. |
| slp_home_7 | parent | receiving sleeping kid quietly | Your bed is warm already. Come on. |
| slp_home_8 | parent | receiving sleeping kid quietly | Every rainy ride, straight to sleep. |

### Families in the sun during the quiet trip (4)

| id | who | when | line |
|---|---|---|---|
| qui_fam_1 | parent | sunny door, quiet trip | Quick, take off that coat, it's warm out. |
| qui_fam_2 | parent | sunny door, quiet trip | Finally got the laundry out on the line. |
| qui_fam_3 | parent | sunny door, quiet trip | Forgot what our front yard looked like dry. |
| qui_fam_4 | parent | sunny door, quiet trip | Nice afternoon for once, drive easy now. |

*(Families at upstairs windows and fish families in flooded kitchens are in Part 3.)*

### Hillside Gas attendant (June Patel) (6)

| id | who | when | line |
|---|---|---|---|
| stn_01 | June Patel | bus pulls in, dry or jetty | Pull up to pump two and get dry. |
| stn_02 | June Patel | nozzle clicked in | Fills by itself, just don't forget it. |
| stn_03 | June Patel | storm outside, under bright roof | Stay under the roof till you warm up. |
| stn_04 | June Patel | nozzle overflows | Whoa, watch your boots, rainbow puddle! |
| stn_05 | June Patel | underwater air bubble, diving helmet | Same pump, just wetter, and my helmet's foggy. |
| stn_06 | June Patel | underwater air bubble, waving bus off | Watch the kelp on your way out. |

### The boss on board: Arthur Cole (45, at most 8 words)

Arthur Cole (a very tall, thin, strict heron in a grey coat with a clipboard, `people.md`) rides one stretch, checks three real things, never believes in aliens, and speaks plainly with contractions.

| id | who | when | line |
|---|---|---|---|
| boss_on_1 | Arthur Cole | getting on the bus | Keep driving, I'm just riding along today. |
| boss_on_2 | Arthur Cole | getting on the bus | Spot check. Watch the lamps up here. |
| boss_on_3 | Arthur Cole | getting on the bus | Carry on your route as usual. |
| boss_lamp_1 | Arthur Cole | looking at a dark lamp | That row's dark, that's an X. |
| boss_lamp_2 | Arthur Cole | looking at a dark lamp | You've got a dead lamp in back. |
| boss_lamp_3 | Arthur Cole | looking at a dark lamp | Can't read my clipboard under a dead bulb. |
| boss_pud_1 | Arthur Cole | looking at a puddle | Watch where you're spilling cocoa by my boots. |
| boss_pud_2 | Arthur Cole | looking at a puddle | Spilled drink by row two. Noted. |
| boss_pud_3 | Arthur Cole | looking at a puddle | Somebody's taking corners too fast for mugs. |
| boss_sulk_1 | Arthur Cole | looking at a sulking kid | Check why that student's frowning back here. |
| boss_sulk_2 | Arthur Cole | looking at a sulking kid | Unhappy student in row three. X. |
| boss_sulk_3 | Arthur Cole | looking at a sulking kid | Somebody forgot a student back here. |
| boss_damp_1 | Arthur Cole | looking at damp blankets | Get that damp blanket onto the rack. |
| boss_damp_2 | Arthur Cole | looking at damp blankets | Wet wool on the seat doesn't warm anybody. |
| boss_damp_3 | Arthur Cole | looking at damp blankets | Heater rack's right there. Use it. |
| boss_ice_1 | Arthur Cole | seeing a kid frozen in a block of ice | That student's frozen in solid ice. That's fifteen coins. |
| boss_ice_2 | Arthur Cole | seeing a kid frozen in a block of ice | We don't deliver frozen students, so I'm fining you fifteen. |
| boss_ice_3 | Arthur Cole | seeing a kid frozen in a block of ice | Why's a student in an ice block? Fifteen coins. |
| boss_good_1 | Arthur Cole | something good (a check) | Clean floor today, I'll give you a check. |
| boss_good_2 | Arthur Cole | something good (a check) | Lights are on. I suppose that's fine. |
| boss_good_3 | Arthur Cole | something good (a check) | Quiet students and dry blankets earn a check. |
| boss_box_rattle_1 | Arthur Cole | hearing Lost and Found rattle | Why's your Lost and Found rattling? |
| boss_box_rattle_2 | Arthur Cole | hearing Lost and Found rattle | What's thumping inside that back crate? |
| boss_box_rattle_3 | Arthur Cole | hearing Lost and Found rattle | Loose umbrellas don't knock like that. |
| boss_box_sit_1 | Arthur Cole | somebody sits on the lid | Stand up off the Lost and Found, please. |
| boss_box_sit_2 | Arthur Cole | somebody sits on the lid | That lid's shaking under you. Never mind. |
| boss_box_sit_3 | Arthur Cole | somebody sits on the lid | Resting on the crate? Very well, moving on. |
| boss_cocoa_1 | Arthur Cole | given a hot cocoa | Oh. Hot cocoa. Give me ten seconds. |
| boss_cocoa_2 | Arthur Cole | given a hot cocoa | Not bad, just let me finish this cup. |
| boss_cocoa_3 | Arthur Cole | given a hot cocoa | Good foam on this. I'll pause the check. |
| boss_box_open_1 | Arthur Cole | opening box, seeing hats | Why are those green hats hopping? |
| boss_box_open_2 | Arthur Cole | opening box, seeing hats | Awfully springy hats. Keep the lid shut. |
| boss_box_open_3 | Arthur Cole | opening box, seeing hats | Mice in the hats again, closing it. |
| boss_count_1 | Arthur Cole | counting the crew | One, two... wait. That's one coat too many. |
| boss_count_2 | Arthur Cole | counting the crew | Hold still while I count yellow coats again. |
| boss_count_3 | Arthur Cole | counting the crew | My roster says fewer drivers than this. |
| boss_nikita_1 | Arthur Cole | asking who Nikita is | Who's this short one in the spare coat? |
| boss_nikita_2 | Arthur Cole | asking who Nikita is | Is this driver even on my list? |
| boss_nikita_3 | Arthur Cole | asking who Nikita is | Wait, who hired this very small driver? |
| boss_leave_ok_1 | Arthur Cole | leaving happy | Passable work today. Don't get smug. |
| boss_leave_ok_2 | Arthur Cole | leaving happy | Mostly check marks on my sheet today. |
| boss_leave_ok_3 | Arthur Cole | leaving happy | Keep those lamps lit for next visit. |
| boss_leave_bad_1 | Arthur Cole | leaving unhappy | Too many X marks. Read my report. |
| boss_leave_bad_2 | Arthur Cole | leaving unhappy | Tighten up this aisle before next week. |
| boss_leave_bad_3 | Arthur Cole | leaving unhappy | I've written down every fault for later. |
| boss_grab_1 | Arthur Cole | grabbed by crew | Let go! I'm your supervisor, not a frog! |
| boss_grab_2 | Arthur Cole | grabbed by crew | Unhand my coat! You're wrinkling my report! |
| boss_grab_3 | Arthur Cole | grabbed by crew | Put me down! I don't go in boxes! |

### The false boss (6, alien disguised as Arthur Cole, never contracts, at most 8 words)

| id | who | when | line |
|---|---|---|---|
| boss_false_1 | false boss | getting on during two-boss visit | Good evening, I am checking your boat wheels. |
| boss_false_2 | false boss | looking at a dark lamp | That dark lamp gets a very big check. |
| boss_false_3 | false boss | looking at a puddle | Please keep the floor nice and wet. |
| boss_false_4 | false boss | walking aisle with clipboard | I am the real boss. Look at clipboard. |
| boss_false_5 | false boss | near rattling Lost and Found | No need to open that box back there. |
| boss_false_6 | false boss | inspecting bus interior | This bus has a great number of ceilings. |

### The two lights behind us (trip 3)

| id | who | when | line |
|---|---|---|---|
| bear_kid_3 | a kid | the two lights in the mirror have blinked | That car is very big. |

### Shift report remarks: Arthur Cole and Nikita (42, handwritten/crayon, at most 8 words)

| id | who | when | line |
|---|---|---|---|
| rep_boss_all_home_1 | Arthur Cole | remark: all kids home | Every student delivered to the right door. |
| rep_boss_all_home_2 | Arthur Cole | remark: all kids home | Full headcount home. That's the job. |
| rep_boss_all_home_3 | Arthur Cole | remark: all kids home | Not one student missed on my list. |
| rep_boss_late_1 | Arthur Cole | remark: a kid late | Arrival ran behind schedule by my watch. |
| rep_boss_late_2 | Arthur Cole | remark: a kid late | One stop ran late. Don't make it habit. |
| rep_boss_late_3 | Arthur Cole | remark: a kid late | Watch the clock on those early stops. |
| rep_boss_lamp_1 | Arthur Cole | remark: lamp dark | One lamp's out. Why is a hat moving? |
| rep_boss_lamp_2 | Arthur Cole | remark: lamp dark | Poor cabin lighting along the back rows. |
| rep_boss_lamp_3 | Arthur Cole | remark: lamp dark | Replace that dead bulb before next route. |
| rep_boss_cocoa_1 | Arthur Cole | remark: cocoa spilled | Spilled cocoa in the aisle nearly hit me. |
| rep_boss_cocoa_2 | Arthur Cole | remark: cocoa spilled | Keep hot mugs level around sharp corners. |
| rep_boss_cocoa_3 | Arthur Cole | remark: cocoa spilled | Sticky puddle by row three. Mop it. |
| rep_boss_damp_1 | Arthur Cole | remark: damp blankets | Hang damp blankets over the heater sooner. |
| rep_boss_damp_2 | Arthur Cole | remark: damp blankets | Wet wool on the bench helps nobody. |
| rep_boss_damp_3 | Arthur Cole | remark: damp blankets | Blankets sat damp. Use the rack. |
| rep_boss_aliens_1 | Arthur Cole | remark: many aliens caught | Too many restless green hats in that box. |
| rep_boss_aliens_2 | Arthur Cole | remark: many aliens caught | Keep your noisy stray frogs locked in back. |
| rep_boss_aliens_3 | Arthur Cole | remark: many aliens caught | Very lively luggage in that rear crate. |
| rep_boss_missed_alien_1 | Arthur Cole | remark: alien got home with family | Two identical students left together, likely cousins. |
| rep_boss_missed_alien_2 | Arthur Cole | remark: alien got home with family | One tall student wore a strange green hood. |
| rep_boss_missed_alien_3 | Arthur Cole | remark: alien got home with family | Unlisted student stepped off. Update your roster. |
| rep_boss_clean_1 | Arthur Cole | remark: nothing went wrong | Nothing out of order on my checklist. |
| rep_boss_clean_2 | Arthur Cole | remark: nothing went wrong | Clean aisle and bright lamps the whole trip. |
| rep_boss_clean_3 | Arthur Cole | remark: nothing went wrong | No faults found. Don't let it slip. |
| rep_boss_storm_1 | Arthur Cole | remark: storm was close | Keep a steadier pace ahead of storms. |
| rep_boss_storm_2 | Arthur Cole | remark: storm was close | Storm wall came far too close today. |
| rep_boss_storm_3 | Arthur Cole | remark: storm was close | Rain wall touched the glass. Unnecessary drama. |
| rep_boss_bumpy_1 | Arthur Cole | remark: bumpy driving | Three bumps hit. My clipboard stayed level. |
| rep_boss_bumpy_2 | Arthur Cole | remark: bumpy driving | Steer around the potholes on Mill Bend. |
| rep_boss_bumpy_3 | Arthur Cole | remark: bumpy driving | Rough road handling shook half the cabin. |
| rep_boss_curled_1 | Arthur Cole | remark: somebody was curled up | Rest by the stove after curling up. |
| rep_boss_curled_2 | Arthur Cole | remark: somebody was curled up | Staff hid inside a yellow hood mid-route. |
| rep_boss_curled_3 | Arthur Cole | remark: somebody was curled up | One yellow coat rolled past my boots. |
| rep_boss_grabbed_1 | Arthur Cole | remark: crew grabbed real boss | Crew grabbed my coat. I'm your supervisor. |
| rep_boss_grabbed_2 | Arthur Cole | remark: crew grabbed real boss | Please stop tackling management during inspections. |
| rep_boss_grabbed_3 | Arthur Cole | remark: crew grabbed real boss | I'm not a stray hat. Hands off. |
| rep_nikita_1 | Nikita | crayon remark under boss's | I checked all the seats for you. |
| rep_nikita_2 | Nikita | crayon remark under boss's | Very good bus. I drew three stars. |
| rep_nikita_3 | Nikita | crayon remark under boss's | Nobody opened the quiet box in back. |
| rep_nikita_4 | Nikita | crayon remark under boss's | I counted four round wheels on this bus. |
| rep_nikita_5 | Nikita | crayon remark under boss's | Nice cocoa. I did not spill my clipboard. |
| rep_nikita_6 | Nikita | crayon remark under boss's | Good driving. My boss says hello also. |

---

## 9. Dangers

Every danger from `dangers.md` with an improved name where helpful, 2 radio hints from Marge Novak (one accurate hint giving only the sign or what happened to another crew, never the answer; one confidently wrong about a harmless detail), 3 kid lines when it appears, 2 when it is over, 6 lines each for the Hitchhiker's sign, the Tapper, and the Substitute, and a log book rule (at most 10 words) scribbled by a bus driver.

### 9.1 Fake-Card Aliens (from Trip 1)

*Original name: Aliens with fake cards.* *(Kid and alien lines are in Parts 3 and 5.)*

| id | who | when | line |
|---|---|---|---|
| dng_aln_r1 | Marge Novak | radio hint (accurate, sign only) | Mirror flashed green on route two right after a prank. |
| dng_aln_r2 | Marge Novak | radio hint (harmlessly wrong) | Those green ones came off the mail barge, I'm sure. |
| dng_aln_log | log book | scribbled driver rule | Bad card or glowing mirror eye: grab it, box it. |

### 9.2 The Hitchhiker (from Trip 2)

*Name kept: The Hitchhiker.*

| id | who | when | line |
|---|---|---|---|
| dng_hit_r1 | Marge Novak | radio hint (accurate, sign only) | If the radio starts humming, last bus heard roof knocks. |
| dng_hit_r2 | Marge Novak | radio hint (harmlessly wrong) | That tall fellow is probably Lou's cousin from North Gate. |
| dng_hit_s1 | Hitchhiker's sign | cardboard sign in rain | PICKING UP {KID}, I AM THEIR AUNT. |
| dng_hit_s2 | Hitchhiker's sign | cardboard sign in rain | GOING TO {KID}'S HOUSE, SAME SHOES. |
| dng_hit_s3 | Hitchhiker's sign | cardboard sign in rain | {KID} FORGOT THEIR EXTRA COAT. |
| dng_hit_s4 | Hitchhiker's sign | cardboard sign in rain | STOP FOR {KID}, DINNER IS EARLY. |
| dng_hit_s5 | Hitchhiker's sign | cardboard sign in rain | NEED RIDE TO {KID}'S STREET, THANKS. |
| dng_hit_s6 | Hitchhiker's sign | cardboard sign in rain | I KNOW {KID}, WE SHARE A ROOF. |
| dng_hit_k1 | kid | Hitchhiker appears | Wait, that's my name on his sign. |
| dng_hit_k2 | kid | Hitchhiker appears | I don't have an aunt that tall. |
| dng_hit_k3 | kid | Hitchhiker appears | Why's his umbrella upside down? |
| dng_hit_e1 | kid | Hitchhiker passed | His boots didn't even leave prints. |
| dng_hit_e2 | kid | Hitchhiker passed | He's still waving back there. |
| dng_hit_log | log book | scribbled driver rule | Radio hums, tall sign by curb: keep door shut. |
| log_blank_hit | log book | unfinished scribble on blank half (<= 6 words) | He never leaves the rain, maybe... |
| dng_hit_kind_1 | Hitchhiker's sign | later warning sign (after cocoa): hole | BIG HOLE PAST THE TURN, STAY LEFT. |
| dng_hit_kind_2 | Hitchhiker's sign | later warning sign (after cocoa): water | DEEP WATER OVER THE ROAD AHEAD. |
| dng_hit_kind_3 | Hitchhiker's sign | later warning sign (after cocoa): tree | TREE DOWN AROUND THE NEXT CORNER. |
| dng_hit_kind_4 | Hitchhiker's sign | later warning sign (after cocoa): black ice | BLACK ICE BY THE MILL, GO SLOW. |
| dng_hit_kind_5 | Hitchhiker's sign | later warning sign (after cocoa): alien at stop | ONE EYE WAITING AT THE NEXT STOP. |
| dng_hit_kind_6 | Hitchhiker's sign | later warning sign (after cocoa): storm close | STORM IS CLOSE BEHIND YOU, HURRY. |
| dng_hit_kindk_1 | kid | sees Hitchhiker's warning sign | Hey, he's still holding our cocoa mug. |
| dng_hit_kindk_2 | kid | sees Hitchhiker's warning sign | Wait, his sign's actually helping us now. |
| dng_hit_kindk_3 | kid | sees Hitchhiker's warning sign | Good thing we tossed him that drink. |

### 9.3 The Tapper (from Trip 4)

*Name kept: The Tapper.*

| id | who | when | line |
|---|---|---|---|
| dng_tap_r1 | Marge Novak | radio hint (accurate, sign only) | Three slow knocks froze route four's whole window solid. |
| dng_tap_r2 | Marge Novak | radio hint (harmlessly wrong) | That slow tapping is just hail off the oak trees. |
| dng_tap_t1 | The Tapper | outside window, polite | Excuse me, I dropped my glove outside. |
| dng_tap_t2 | The Tapper | outside window, polite | Could you slide this glass one finger? |
| dng_tap_t3 | The Tapper | outside window, polite | Is that seat by the window empty? |
| dng_tap_t4 | The Tapper | outside window, polite | Pardon me, it is damp out here. |
| dng_tap_t5 | The Tapper | outside window, polite | May I pass you a dry napkin? |
| dng_tap_t6 | The Tapper | outside window, polite | Just checking if your latch still works. |
| dng_tap_k1 | kid | three slow knocks | Somebody's running right beside the bus. |
| dng_tap_k2 | kid | three slow knocks | Why are they knocking so politely? |
| dng_tap_k3 | kid | three slow knocks | Close the curtain, close the curtain! |
| dng_tap_e1 | kid | Tapper gone | They stopped. Don't peek, don't peek. |
| dng_tap_e2 | kid | Tapper gone | Did they have six knuckles or seven? |
| dng_tap_log | log book | scribbled driver rule | Three slow knocks: pull the curtain, never open glass. |
| log_blank_tap | log book | unfinished scribble on blank half (<= 6 words) | Hands looked freezing out there, wonder... |
| dng_tap_kind_1 | The Tapper | handed dry blanket through window | Oh, for me? It is still warm. |
| dng_tap_kind_2 | The Tapper | handed dry blanket through window | Nobody has handed me a dry blanket before. |
| dng_tap_kind_3 | The Tapper | handed dry blanket through window | Thank you, I will leave your glass alone. |
| dng_tap_kind_4 | The Tapper | handed dry blanket through window | I will remember this in the rain. |
| dng_tap_kindk_1 | kid | later, Tapper tapping song beat | Hey, that tapping matches our song. |
| dng_tap_kindk_2 | kid | later, Tapper tapping song beat | They're wearing our bus blanket out there. |
| dng_tap_kindk_3 | kid | later, Tapper tapping song beat | Wait, they're keeping the beat on the glass. |

### 9.4 Burnt Cocoa (from Trip 5)

*Original name: Fire in the cocoa machine.*

| id | who | when | line |
|---|---|---|---|
| dng_fir_r1 | Marge Novak | radio hint (accurate, sign only) | Route four smelled burnt milk right before the cocoa smoked. |
| dng_fir_r2 | Marge Novak | radio hint (harmlessly wrong) | Burnt cocoa smell is from Lou wiring the boiler backwards. |
| dng_fir_k1 | kid | cocoa machine smokes | Hey, the cocoa smells like burnt toast. |
| dng_fir_k2 | kid | cocoa machine smokes | Hold on, there's two red tanks today. |
| dng_fir_k3 | kid | cocoa machine smokes | That smoke's stinging my nose. |
| dng_fir_e1 | kid | fire put out | So, no cocoa till next stop? |
| dng_fir_e2 | kid | fire put out | My sandwich tastes like foam now. |
| dng_fir_log | log book | scribbled driver rule | Burnt milk smell: spray cocoa with the quiet red tank. |
| log_blank_fir | log book | unfinished scribble on blank half (<= 6 words) | Smelled like campfire once, before spraying... |
| dng_fir_kind_1 | kid | given burnt cocoa from burning machine | Whoa, this tastes like campfire marshmallows. |
| dng_fir_kind_2 | kid | given burnt cocoa from burning machine | Don't spray it yet, I like it smoky. |
| dng_fir_kind_3 | kid | given burnt cocoa from burning machine | Best burnt cocoa I've ever had. |

### 9.5 The Substitute (from Trip 7)

*Name kept: The Substitute.*

| id | who | when | line |
|---|---|---|---|
| dng_sub_r1 | Marge Novak | radio hint (accurate, sign only) | Chalk scratching between stops got two kids detention yesterday. |
| dng_sub_r2 | Marge Novak | radio hint (harmlessly wrong) | That tall teacher is from the county board, hates wet floors. |
| dng_sub_t1 | The Substitute | walking down aisle | Eyes forward. I heard a shoe squeak. |
| dng_sub_t2 | The Substitute | walking down aisle | Who whispered? My chalk is still dry. |
| dng_sub_t3 | The Substitute | walking down aisle | Hands on knees until I reach back. |
| dng_sub_t4 | The Substitute | walking down aisle | Row three is breathing a bit loud. |
| dng_sub_t5 | The Substitute | walking down aisle | Somebody moved a whisker. Stay still. |
| dng_sub_t6 | The Substitute | walking down aisle | Good. Very quiet class today. |
| dng_sub_k1 | kid | chalk scratching starts | That's not Mrs. Park, she's huge. |
| dng_sub_k2 | kid | Substitute boards | Why does her neck bend like that? |
| dng_sub_k3 | kid | trying not to sneeze | Uh oh, I've got to cough. |
| dng_sub_e1 | kid | Substitute steps off | She didn't even give us homework. |
| dng_sub_e2 | kid | Substitute steps off | My feet fell asleep sitting that still. |
| dng_sub_log | log book | scribbled driver rule | Chalk scratching between stops: freeze and shush every kid. |

### 9.6 The Other Bus (from Trip 8)

*Name kept: The Other Bus.*

| id | who | when | line |
|---|---|---|---|
| dng_oth_r1 | Marge Novak | radio hint (accurate, sign only) | Extra engine in the fog nearly got kids switching buses. |
| dng_oth_r2 | Marge Novak | radio hint (harmlessly wrong) | Dark bus in the fog is just the old county spare. |
| dng_oth_k1 | kid | Other Bus pulls alongside | Hey, that kid over there has my hat. |
| dng_oth_k2 | kid | Other Bus pulls alongside | Why aren't their lights on? |
| dng_oth_k3 | kid | Other Bus pulls alongside | They all wave at the same speed. |
| dng_oth_e1 | kid | Other Bus turns away | That other driver had no face. |
| dng_oth_e2 | kid | Other Bus turns away | That kid in my seat had backwards ears. |
| dng_oth_log | log book | scribbled driver rule | Dark bus in fog: don't wave, honk twice. |

### 9.7 Nobody's Boots (from Trip 9)

*Original name: Wet footprints.*

| id | who | when | line |
|---|---|---|---|
| dng_ftp_r1 | Marge Novak | radio hint (accurate, sign only) | When wet prints climb the aisle, that seat stays freezing. |
| dng_ftp_r2 | Marge Novak | radio hint (harmlessly wrong) | Wet prints up the aisle? Somebody forgot to wipe mud. |
| dng_ftp_k1 | kid | wet prints appear | Who forgot to wipe their invisible boots? |
| dng_ftp_k2 | kid | wet prints appear | Those puddles are walking toward my row! |
| dng_ftp_k3 | kid | wet prints appear | Quick, get the mop before it sits! |
| dng_ftp_e1 | kid | prints mopped up | Why were both prints for left feet? |
| dng_ftp_e2 | kid | prints mopped up | You missed one little toe drop there. |
| dng_ftp_log | log book | scribbled driver rule | Empty wet footprints: mop them before a seat. |

### 9.8 The Lantern Fish (from Trip 11)

*Name kept: The Lantern Fish.*

| id | who | when | line |
|---|---|---|---|
| dng_lan_r1 | Marge Novak | radio hint (accurate, sign only) | Water went black on route three and ate a headlamp. |
| dng_lan_r2 | Marge Novak | radio hint (harmlessly wrong) | Big glowing thing down there is just an old buoy lamp. |
| dng_lan_k1 | kid | water turns black | Why did the whole lake turn off? |
| dng_lan_k2 | kid | Lantern Fish passes | That fish has its own streetlamp. |
| dng_lan_k3 | kid | Lantern Fish passes | Turn off the light, it sees us! |
| dng_lan_e1 | kid | Lantern Fish leaves | I can still smell the big fish. |
| dng_lan_e2 | kid | Lantern Fish leaves | That thing's bigger than Oak School. |
| dng_lan_log | log book | scribbled driver rule | Water turns black: kill every light till it passes. |

### 9.9 The Hull Arms (from Trip 12)

*Original name: Arms around the hull.*

| id | who | when | line |
|---|---|---|---|
| dng_arm_r1 | Marge Novak | radio hint (accurate, sign only) | Hull's creaking because something down there is holding the sides. |
| dng_arm_r2 | Marge Novak | radio hint (harmlessly wrong) | Those purple arms are just giant river kelp, I swear. |
| dng_arm_k1 | kid | bus slows and creaks | Something big's hugging the bus. |
| dng_arm_k2 | kid | arms wrap windows | Hey, there's a sucker on my glass. |
| dng_arm_k3 | kid | crew grabs broom | Tickle the purple one, it's laughing! |
| dng_arm_e1 | kid | arms let go | It let go and waved goodbye. |
| dng_arm_e2 | kid | arms let go | My fish bowl didn't even spill. |
| dng_arm_log | log book | scribbled driver rule | Hull creaks underwater: tickle each arm with the broom. |

### 9.10 The Big Eye (from Trip 13)

*Name kept: The Big Eye.*

| id | who | when | line |
|---|---|---|---|
| dng_eye_r1 | Marge Novak | radio hint (accurate, sign only) | Everything went dead quiet and it followed route one home. |
| dng_eye_r2 | Marge Novak | radio hint (harmlessly wrong) | Big round eye at the glass? Just a curious whale. |
| dng_eye_k1 | kid | underwater goes silent | Hey, where'd all the fish go? |
| dng_eye_k2 | kid | Big Eye appears | It's looking in here! Shut the curtain! |
| dng_eye_k3 | kid | ducking under seats | Is it blinking or is that me? |
| dng_eye_e1 | kid | Big Eye swims away | It's gone. Can we open them again? |
| dng_eye_e2 | kid | Big Eye swims away | I found a crayon under the seat. |
| dng_eye_log | log book | scribbled driver rule | Dead quiet underwater: draw the curtains on that side. |

### 9.11 The Still Light (from Trip 14)

*Original name: The lighthouse that is not one.*

| id | who | when | line |
|---|---|---|---|
| dng_lgt_r1 | Marge Novak | radio hint (accurate, sign only) | Two lights in the fog put route two on rocks. |
| dng_lgt_r2 | Marge Novak | radio hint (harmlessly wrong) | Second tower in the fog is probably the new pier shed. |
| dng_lgt_k1 | kid | two lights in fog | Wait, since when do we have two towers? |
| dng_lgt_k2 | kid | two lights in fog | That bright one isn't blinking at all. |
| dng_lgt_k3 | kid | two lights in fog | My uncle says rocks never blink. |
| dng_lgt_e1 | kid | passed safely | I heard something scrape under the floor. |
| dng_lgt_e2 | kid | passed safely | That other tower just swam away. |
| dng_lgt_log | log book | scribbled driver rule | Two lights in fog: steer for the blinking one. |

### 9.12 The Wrong Station (from Trip 10)

*Original name: The station that is not one. Price signs are in Part 1 (`sign_wrong_01` to `sign_wrong_03`).*

| id | who | when | line |
|---|---|---|---|
| dng_stn_r1 | Marge Novak | radio hint (accurate, sign only) | That bright gas station's lamps were blinking backwards. |
| dng_stn_r2 | Marge Novak | radio hint (harmlessly wrong) | Extra gas sign out there? June built a second one. |
| dng_stn_k1 | kid | approaching wrong station | Wait, why's that hose moving by itself? |
| dng_stn_k2 | kid | approaching wrong station | Look at the price, that's not numbers. |
| dng_stn_k3 | kid | approaching wrong station | Nobody's in the booth, why's it open? |
| dng_stn_e1 | kid | passed wrong station safely | All its lights went out when we passed. |
| dng_stn_e2 | kid | passed wrong station safely | I saw the sign turn around to watch. |
| dng_stn_price | sign | on the board of the wrong station | GAS FOR SOCKS |
| dng_stn_log | log book | scribbled driver rule | Nonsense price sign, moving hose: stay left, never pull in. |

### 9.13 The Kid in the Costume (from Trip 3, log book)

*Real kid, not a danger. Kid lines are in Part 3 (`k_cos_01` to `k_cos_08`); radio lines are in Part 6 (`rad_costume_seen`, `rad_item_miss`).*

| id | who | when | line |
|---|---|---|---|
| dng_cos_log | log book | scribbled driver rule | Kid in a costume: check what's missing, hold out paw. |

### 9.14 Proposed new dangers (3)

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

### Story 1: Nikita, the alien with the worst disguise (5 steps)

**Arc:** On some trips, Nikita shows up in a worse disguise with a crooked tape badge reading `NIKITA`. He wants to be a bus driver (`people.md`). Crew can grab him or let him ride. The turn on step 4: Nikita is on board wearing the spare raincoat when Arthur Cole boards to inspect. Arthur counts the crew twice and asks who this is. Crew has 10 seconds to cover for Nikita or point at him.

**Steps:**
1. **Step 1 (an early trip, Oak School):** Nikita stands in line wearing two rubber boots on his head like ears. His card is drawn in crayon. Crew grabs him for the box, or lets him ride (he sits upright copying how real kids sit).
2. **Step 2 (a later trip, Oak School):** Nikita wears a raincoat taped from yellow shopping bags and a cardboard cap, holding a paper steering wheel. He tries to check the card of the kid behind him. Crew grabs him or lets him sit behind the driver.
3. **Step 3 (a later trip, Oak School):** Nikita waddles up disguised as a stack of three lunchboxes with two paper eyes taped to the top lid. Crew grabs him or lets him ride.
4. **Step 4 (a later trip, the decision):** Nikita is already on board wearing the spare yellow raincoat when Arthur Cole boards for an inspection. Arthur counts the crew, counts again, and asks who this is (`boss_count_*`, `boss_nikita_*`). Crew has 10 seconds:
   - **Cover for him** (hand Arthur a cocoa, stand in front of Nikita, or stay quiet): Arthur sighs and adds one more driver to his roster (`st1_12`). Nikita salutes proudly (`st1_13`).
   - **Point at him** (anybody can still cancel within 5 seconds with a cocoa): Arthur marches Nikita off as an unlisted trainee (`st1_14`); Nikita waves goodbye happily (`st1_15`).
5. **Step 5 (later trips, saved for the crew):**
   - **If covered for (5A):** Nikita rides along and tries to help, badly: pours mugs that mostly land inside (`st1_16`), hangs dry blankets right in front of the driver's mirror (`st1_17`), salutes at every stop (`st1_18`, `st1_19`).
   - **If pointed at (5B):** Two boss visits later, Nikita returns behind Arthur Cole as the boss's assistant with a tiny clipboard (`st1_20`–`st1_22`), and adds his own crayon line under Arthur's on the shift report (`rep_nikita_1`–`6`).

**What stays in the bus:** Nikita's cardboard driver cap hangs on the hook beside the steering wheel (or his tiny spare pencil if he went with the boss). Photo on the wall: Nikita in his shopping-bag raincoat checking a duckling's card.

| id | who | when | line |
|---|---|---|---|
| st1_01 | Nikita | step 1, boots on head at door | Hello, I am Nikita. Big ears today. |
| st1_02 | Nikita | step 1, if let on | Look, I sit very still like furniture. |
| st1_03 | Nikita | step 1, if grabbed | Wait, my left ear boot slipped! |
| st1_04 | Nikita | step 2, shopping-bag coat at door | Move along, I am second driver Nikita. |
| st1_05 | Nikita | step 2, checking a kid's card | Card looks fine. Go sit in back. |
| st1_06 | Nikita | step 2, if grabbed | You cannot box a fellow driver! |
| st1_07 | Nikita | step 3, stack of lunchboxes at door | Beep. Just three normal lunchboxes boarding. |
| st1_08 | Nikita | step 3, if let on | Do not open me, only apples inside. |
| st1_09 | Nikita | step 3, if grabbed | Fine, I was mostly empty anyway. |
| st1_10 | Nikita | step 4, in spare coat as boss boards | Hello boss. I am also a tall driver. |
| st1_11 | Nikita | step 4, while boss counts crew twice | Please do not point at my boots. |
| st1_12 | Arthur Cole | step 4, crew covers for Nikita | Fine. One more driver on the roster. |
| st1_13 | Nikita | step 4, covered for, saluting | Thank you. I will help very hard now. |
| st1_14 | Arthur Cole | step 4, crew points at Nikita | Aha. Unlisted trainee. Come with me, son. |
| st1_15 | Nikita | step 4, leaving with boss, waving | Goodbye friends. I am getting a clipboard! |
| st1_16 | Nikita | step 5A, bad help pouring cocoa | I filled a mug. Most stayed inside. |
| st1_17 | Nikita | step 5A, hanging blanket over mirror | Blanket is dry. I hung it up front. |
| st1_18 | Nikita | step 5A, saluting at stop | Stop complete. Nobody escaped. Good job. |
| st1_19 | Nikita | step 5A, proud of messy help | I am helping. Do not check the floor. |
| st1_20 | Nikita | step 5B, returns as boss's assistant | Hello again. I am assistant boss now. |
| st1_21 | Nikita | step 5B, inspecting aisle with clipboard | Hmm. Good wheels. Very round today. |
| st1_22 | Arthur Cole | step 5B, grudgingly approving Nikita | He's odd, yes, but his counts are right. |

---

### Story 2: Ira and Tessa from Lantern House (5 steps)

**Arc:** Ira (hare, 7) and Tessa (snow fox, 6) wait at Rain Shelter on Trip 1. Ira acts like the tough boss carrying a dead brass flashlight; Tessa keeps drifting toward bright lights. The turn on step 3 (a foggy boat trip in Stage 2): Ira freezes up in the fog, and quiet Tessa takes the lit flashlight to the front glass and guides the bus to the Bell Tower lantern.

**Steps:**
1. **Step 1 (Trip 1, Rain Shelter):** Ira holds up both cards like a tiny inspector while Tessa tries to hug the warm bus headlight. On board, Ira gives Tessa his scarf while shivering and insisting he is warm.
2. **Step 2 (a later dry trip):** Ira bangs his dead brass flashlight on his knee all trip. Tessa sneaks up to stare at the glowing speedometer. Crew can hand Ira a spare battery from the dash (or switch on the night light). He clicks it on and claims he fixed it by knocking.
3. **Step 3 (a foggy boat trip, Trips 6 to 10, the turn):** Heavy fog swallows the flooded rooftops. The horn echoes back; Ira flattens his ears and hides behind his seat. Tessa takes Ira's lit flashlight, walks up to the front glass, and points out the blinking Bell Tower light so the crew finds the channel.
4. **Step 4 (a later trip, Lantern House):** Albert Doyle opens the door. Tessa hands the flashlight back to Ira. Ira steps aside so Tessa goes in first, then tapes a small cut-paper lantern onto the bus door glass before running up the steps.
5. **Step 5 (a later trip, unspoken ending):** Ira and Tessa ride side by side sharing one blanket. The brass flashlight stays tucked inside Ira's bag.

**What stays in the bus:** A cut-paper lantern taped above the driver's mirror that glows warmly when the storm gets dark. Photo on the wall: Tessa holding the brass flashlight against foggy glass while Ira's ears peek over the seat.

| id | who | when | line |
|---|---|---|---|
| st2_01 | Ira | step 1, Rain Shelter | Both cards ready. I'm in charge. |
| st2_02 | Tessa | step 1, hugging bus headlight | That yellow light's so warm. |
| st2_03 | Ira | step 1, giving Tessa his scarf | Take it, my big ears keep warm. |
| st2_04 | Ira | step 2, banging broken flashlight | It worked before inside the closet. |
| st2_05 | Tessa | step 2, staring at dashboard | Look, the green needle's going fast. |
| st2_06 | Ira | step 2, after crew gives battery | See? I knew it just needed knocking. |
| st2_07 | Ira | step 3, fog hits flooded streets | I can't see the water or sky. |
| st2_08 | Tessa | step 3, taking flashlight to front | Wait. There's a big lamp ahead. |
| st2_09 | Tessa | step 3, pointing beam through fog | Turn left toward the blinking light. |
| st2_10 | Albert Doyle | step 4, Lantern House door | Tea's hot. Who steered through that fog? |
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
| st3_02 | Mrs. Helen Park | step 2, leaving wooden buttons | Watch the mud. You've got wide shoulders. |
| st3_03 | Mrs. Helen Park | step 2, if crew holds buttons out | Keep those safe for me, dear. |
| st3_04 | Mrs. Helen Park | step 3, leaving huge yellow scarf | Oh, my yarn again. I've got to run. |
| st3_05 | Mrs. Helen Park | step 4, draping finished scarf on bus | Fits right. Raincoats always leak at collars. |
| st3_06 | Mrs. Helen Park | step 4, smiling on bottom step | People think I forget things. I don't. |
| st3_07 | kid | step 4, pointing at bus door | Mrs. Park, your umbrella's still here! |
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
| st4_01 | Rory | step 1, bus climbs onto dry hill | Why isn't the sky wet? |
| st4_02 | Rory | step 1, looking at an oak tree | That tree hasn't moved once. |
| st4_03 | Rory | step 2, crew passes dry pinecone | Is this a dry land shell? |
| st4_04 | Rory | step 2, locking it in lunchbox | Dry inside. Don't splash it. |
| st4_05 | Rory | step 3, tilting bowl at a bicycle | Why's that fence got two wheels? |
| st4_06 | Rory | step 3, after crew fills bowl | Thanks. My bowl keeps sliding on corners. |
| st4_07 | Rory | step 4, pinecone floats away underwater | Oh. Land goes up. |
| st4_08 | Rory's mom | step 4, watching it disappear | Bring a rock next time, kiddo. |
| st4_09 | Rory | step 4, showing pebble, leaving shell | I did. You can keep the shell. |

---

## 10b. Nika's family, the aliens and Greta

The story is `kyuti-story.md`; when each line comes is in `Sim/Kyuti.luau`. In these steps the kids are real, so they may use contractions. At most 8 words. Nobody explains anything.

### Lana, five favors

Each starts by itself and can be ignored. A missed one comes back.

| id | who | when | line |
|---|---|---|---|
| ky_lana_01 | Lana | 1, the dock: she shows her bowl | It says Nika. It was hers first. |
| ky_lana_02 | Lana | 1, somebody has closed the clasp | Thanks. It always sticks. |
| ky_lana_03 | Lana | 2, a road, a dark house ahead | Can you go slow here? |
| ky_lana_04 | Lana | 2, the driver has slowed down | That was my house. |
| ky_lana_05 | Lana | 3, a bump | My bowl! |
| ky_lana_06 | Nika | 3, holds it together | I've got it. Somebody bring tape. |
| ky_lana_07 | Lana | 3, taped | Now it has a stripe. |
| ky_lana_08 | Lana | 4, the drawing on her lap | We drew everybody. |
| ky_lana_09 | Lana | 4, it hangs on the wall | The chair's for whoever comes next. |
| ky_lana_10 | Lana | 5, the stop beside the dark house | Wait for me. I brought a lamp. |
| ky_lana_11 | Lana | 5, the lamp hangs on its door | For the next kid. |

### Nika and the walkie-talkie

Three talks beside her, the fork, what follows. "Give" and "keep": what she answers to that advice.

| id | who | when | line |
|---|---|---|---|
| ky_nika_01 | Nika | talk 1 | Elfi wants this back. |
| ky_nika_02 | Nika | talk 1, give | Maybe. I don't want to fight anymore. |
| ky_nika_03 | Nika | talk 1, keep | It was a present. From her. |
| ky_nika_04 | Nika | talk 2 | Hers just sits there every evening. |
| ky_nika_05 | Nika | talk 2, give | Maybe she wants to talk, too. |
| ky_nika_06 | Nika | talk 2, keep | If I give it back, I'm the thief. |
| ky_nika_07 | Nika | talk 3 | We used to talk until dinner. |
| ky_nika_08 | Nika | talk 3, give | I'd rather have her than this. |
| ky_nika_09 | Nika | talk 3, keep | It's all I have left of us. |
| ky_fork_01 | Nika | the fork, she wants to give it back | Take the farm road. I'll give it back. |
| ky_fork_02 | Nika | the fork, she wants to keep it | Don't turn. I'm keeping it. |
| ky_fork_03 | Nika | the fork, the crew was split | I can't decide. You drive. |
| ky_fork_04 | Nika | the driver turns against her wish | Hey, I said don't turn. |
| ky_fork_05 | Nika | the driver drives on against her wish | That was the turn. |
| ky_farm_01 | Elfi | given back, at the farm | See? She had it. |
| ky_farm_02 | Josie | given back, at the farm | I knew it. You never lie. |
| ky_ride_01 | Nika | kept, on the bus | You gave it to me. |
| ky_ride_02 | Elfi | kept | Did not! You took it! |
| ky_ride_03 | Josie | kept | Elfi never lies! |
| ky_ride_04 | Elfi | kept: she stops in the middle of the word | I never gave y... |
| ky_song_01 | Nika | kept, a storm: hers hums | Elfi. Listen. |
| ky_song_02 | Elfi | both ways: she knows who hums | Benno? |
| ky_told_01 | Elfi | both ways, to Josie | Josie? I told you wrong. |
| ky_told_02 | Elfi | kept | I sent him to the other bus. |
| ky_told_03 | Elfi | given back: she puts one in Nika's lap | I gave it to you. |
| ky_benno_01 | Elfi | the farm, trip 21 or later | You're late. |
| ky_benno_02 | Benno | right after that | I took the other bus. |

### Greta's notebook

She asks somebody who has seen it, too.

| id | who | when | line |
|---|---|---|---|
| ky_greta_01 | Greta | 1, a button lies beside her | Don't step on that. It's evidence. |
| ky_greta_02 | Greta | 1, she has it | Five holes. Nobody makes those. |
| ky_greta_03 | Greta | 2, a road | Lights off. Count to five. |
| ky_greta_04 | Greta | 2, the ship has blinked back | They said hi. |
| ky_greta_05 | Greta | 3, her drawing | I drew what we saw. |
| ky_greta_06 | Greta | 3, the last page | That's last year's class. Look closer. |

### The five sightings, and who does not believe them

`ky_tell_*`: one of the crew has told it. Marge takes longer every time. After Trip 20 she says nothing and pours a cocoa.

| id | who | when | line |
|---|---|---|---|
| ky_sky_01 | a kid | 1, a second moon | That's just the moon. |
| ky_sky_02 | Arthur Cole | 3, the ship over the road | Weather balloon. Keep driving. |
| ky_sky_03 | a kid | 4, the face at the window | What? Where? |
| ky_sky_04 | Marge Novak | 5, counts at the school | Seven, eight, nine... nine? |
| ky_tell_m1 | Marge Novak | told of the 1st | Sure you did, hon. |
| ky_tell_m2 | Marge Novak | told of the 2nd | Mm-hm. Get some sleep. |
| ky_tell_m3 | Marge Novak | told of the 3rd | It blinked at you. Okay. |
| ky_tell_m4 | Marge Novak | told of the 4th | What kind of cap? |
| ky_tell_m5 | Marge Novak | told of the 5th | I counted nine. I had eight. |
| ky_tell_b1 | Arthur Cole | told | Fog. Write down fog. |
| ky_tell_b2 | Arthur Cole | told | Balloons. The town's full of them. |
| ky_tell_b3 | Arthur Cole | told | You need a day off. |
| ky_tell_j1 | June Patel | told | Wind. |
| ky_tell_j2 | June Patel | told | Raccoons, probably. |
| ky_tell_j3 | June Patel | told | You want a receipt for that? |

### What the town says instead

Now and then, from Trip 4 on, on a road where nothing else is, or at the gas station.

| id | who | when | line |
|---|---|---|---|
| rad_town_01 | Marge Novak | radio | Folks say they moved away. All of them. |
| rad_town_02 | Marge Novak | radio | Kids run off. That's what the paper said. |
| rad_town_03 | Marge Novak | radio | Aliens, my caller says. I hung up. |
| jun_town_01 | June Patel | gas station | Those kids? Moved to the coast, I heard. |
| jun_town_02 | June Patel | gas station | Ran off with a circus. Somebody said. |
| jun_town_03 | June Patel | gas station | Nobody talks about that bus, sweetie. |

---

## 10c. Trips without an end

Decided on 2026-12-25, see `decisions-endless.md`. What Marge says when a trip begins, the things people hand over, the three small stories after trip 20.

### Big, quiet and harder trips (Marge, on the radio)

| id | who | when | line |
|---|---|---|---|
| rad_big_ways | Marge Novak | trips 25, 45: every vehicle in one trip | Sky, street, boat and submarine today. All in one trip. |
| rad_big_marge | Marge Novak | trips 30, 50: she is on board | I'm riding along today. Pretend I'm not here. |
| rad_big_nine | Marge Novak | trips 35, 55: the second bus broke down | Bus nine broke down. Their kids ride home with you. |
| rad_big_boss | Marge Novak | trips 40, 60: inspection | Inspection today. He's getting on twice. |
| rad_quiet_1 | Marge Novak | quiet trip | Easy one today. The storm's taking its time. |
| rad_quiet_2 | Marge Novak | quiet trip | Nothing on my map but you. Enjoy it. |
| rad_quiet_3 | Marge Novak | quiet trip | Quiet trip. Have a cocoa yourselves for once. |
| rad_step_time | Marge Novak | first trip on which the storm is quicker | The storm's a bit quicker from here on. |
| rad_step_both | Marge Novak | first trip with more at once | Trouble comes in pairs from here on. |
| rad_step_see | Marge Novak | first trip with better fakes | The fakes are getting better at this. |

### Marge on board (5)

| id | who | when | line |
|---|---|---|---|
| mrg_odd_1 | Marge Novak | on board, a fake sits there too | My count's one higher than yours. |
| mrg_odd_2 | Marge Novak | on board, a fake sits there too | I counted twice. There's one extra. |
| mrg_odd_3 | Marge Novak | on board, a fake sits there too | One too many back there. Look again. |
| mrg_even_1 | Marge Novak | on board, the number is right | All there. Good. |
| mrg_cocoa_1 | Marge Novak | on board, somebody gave her a cocoa | Thanks, hon. That's better than Lou's. |

### Handing over a new thing (19)

| id | who | when | line |
|---|---|---|---|
| hnd_list | Marge Novak | before trip 1 | Here's your list. Count them twice. |
| hnd_pump | Lou Carter | before trip 2 | Pump. For when a tire goes flat. |
| hnd_pencils | Mrs. Helen Park | before trip 2 | Pencils. They'll want to draw. |
| hnd_pegs | Albert Doyle | before trip 3 | Clothespins. Wet blankets go on the rack. |
| hnd_thermos | June Patel | before trip 4 | Here, a thermos. Stop by for gas. |
| hnd_key | Lou Carter | before trip 4 | New switches. Warm seats, and all windows shut. |
| hnd_stamp | Arthur Cole | before trip 5 | My stamp. I'll want it back. |
| hnd_broom | Lou Carter | before trip 5 | Broom. I'm not sweeping up after you anymore. |
| hnd_corks | Lou Carter | before trip 6 | Corks. When she leaks, plug the hole. |
| hnd_can | Lou Carter | before trip 7 | Water can. The engine's been running hot. |
| hnd_straps | Mrs. Helen Park | before trip 8 | Straps. Big things go up on the shelf. |
| hnd_oil | Lou Carter | before trip 8 | Oil can. That door's going to stick. |
| hnd_lamp | June Patel | before trip 9 | Spare headlamp. Yours won't last. |
| hnd_jug | Nika's mother | before trip 11 | A jug. Their bowls get low. |
| hnd_syrup | Albert Doyle | before trip 11 | Syrup. Some shiver because they're sick. |
| hnd_cover | Lou Carter | before trip 15 | That's off the red button. Don't ask me. |
| hnd_needle | Lou Carter | before trip 16 | Needle and thread. You're going up. |
| hnd_fuse | Lou Carter | before trip 18 | Spare fuse. Four switches are one too many. |
| hnd_lock | Lou Carter | before trip 19 | Wheel lock. Ten seconds, straight road only. |

### Lou and his boat (10)

| id | who | when | line |
|---|---|---|---|
| st5_01 | Lou Carter | step 1, in the hall | Eleven years I've been building that boat. |
| st5_02 | Lou Carter | step 1, in the hall | She's one plank short. Don't lean on her. |
| st5_03 | Mrs. Helen Park | step 2, at the school | The shop class made Lou a plank. |
| st5_04 | Mrs. Helen Park | step 2, somebody takes it | It's crooked. So is the boat. |
| st5_05 | Albert Doyle | step 3, at Lantern House | The little ones named Lou's boat. |
| st5_06 | Albert Doyle | step 3, at Lantern House | They voted. It took two days. |
| st5_07 | Albert Doyle | step 3, somebody takes the board | Nearly. That's the name. It's always nearly done. |
| st5_08 | Lou Carter | step 4, in the hall | Took her out at five this morning. |
| st5_09 | Lou Carter | step 4, in the hall | Once around the lake. Nobody saw. |
| st5_10 | Lou Carter | step 4, in the hall | That'll do. I've got a bus to fix. |

### Marge and the pigeon (8)

| id | who | when | line |
|---|---|---|---|
| st6_01 | Marge Novak | step 1, in the hall | Has anybody seen my pigeon? |
| st6_02 | Marge Novak | step 1, in the hall | Not that I mind. |
| st6_03 | Marge Novak | step 2, it sits in the bus | It's with you? Has it eaten? |
| st6_04 | Marge Novak | step 2, it got crumbs | Good. I was only asking. |
| st6_05 | Mrs. Helen Park | step 3, at the school | That pigeon took my blue wool. |
| st6_06 | Mrs. Helen Park | step 3, at the school | I'd have said yes. It didn't ask. |
| st6_07 | Marge Novak | step 4, in the hall | There are three of them now. |
| st6_08 | Marge Novak | step 4, in the hall | They can have the shelf. For now. |

### Arthur Cole's ticket (8)

| id | who | when | line |
|---|---|---|---|
| st7_01 | Arthur Cole | step 1, beside the line at the school | I'm not here. Carry on. |
| st7_02 | Arthur Cole | step 1, beside the line at the school | It used to be a smaller bus. |
| st7_03 | Albert Doyle | step 2, at Lantern House | Arthur grew up here, you know. |
| st7_04 | Albert Doyle | step 2, at Lantern House | He knew every bus by its brakes. |
| st7_05 | Arthur Cole | step 3, he rides along | I've got a ticket. It's rather old. |
| st7_06 | Arthur Cole | step 3, somebody punches it | It still counts, then. Good. |
| st7_07 | Albert Doyle | step 4, at Lantern House | You're late, Arthur. Soup's on. |
| st7_08 | Arthur Cole | step 4, at Lantern House | The bus was on time. I wasn't. |

### When everything has been told (6)

| id | who | when | line |
|---|---|---|---|
| rad_told_01 | Marge Novak | quiet road, all stories told | The small pigeons walked all over my map. |
| rad_told_02 | Marge Novak | quiet road, all stories told | Lou's looking at planks again. Don't encourage him. |
| rad_told_03 | Marge Novak | quiet road, all stories told | Arthur had two bowls of soup last night. |
| rad_told_04 | Marge Novak | quiet road, all stories told | Mrs. Park's knitting something. It's pigeon size. |
| rad_told_05 | Marge Novak | quiet road, all stories told | Albert fixed the porch step. It squeaks more now. |
| rad_told_06 | Marge Novak | quiet road, all stories told | June named a pump after Lou. It sticks. |

### The record, and what you can do (5)

| id | who | when | line |
|---|---|---|---|
| act_gift_take | action badge | somebody holds something out | Take |
| act_story_crumbs | action badge | the pigeon on the bus | Feed it |
| act_story_punch | action badge | Arthur Cole's ticket | Punch it |
| ui_run_crew | screen | end of a run, with friends | This crew: trip {n} |
| ui_run_mine | screen | end of a run, with friends | You: trip {n} |

---

## 11. Trip 20: the second bus

### Sequence

Since 2026-12-25 it is not the fakes' own bus any more: `kyuti-story.md`, "Trip 20", wins over older texts.
1. **The second bus.** Near the end of Trip 20 Marge calls over the radio (`t20_rad_01`, `t20_rad_02`). In the eye of the storm stands one of our buses, the same model, a year in the rain, a nine on it. Behind its windows hang caps in the right colors and real cards with faces.
2. **Fix it.** Three things, one hold each: a lamp, a wheel, a hole in the side. The fakes help, slowly.
3. **The ship** comes down over the road and waits, in full view. Two levers drop from the ceiling. With more than one player everybody holds the same one for 3 seconds. No menu.
4. **Bring them home** (left): they get their cards back and get on our bus; on later trips one or two ride along as themselves. **Let them go** (right): they wave to the ship and go up in its light.
5. In both somebody calls Benno (`t20_call_01` to `t20_call_03`), and he comes with us. On the next trip that has the farm on its way he walks to his door.
6. On the morning after there is a round burned ring in the grass. The boss: "Kids."

### Trip 20 lines and lever labels

| id | who | when | line |
|---|---|---|---|
| t20_rad_01 | Marge Novak | spotting alien bus on Trip 20 | There's a bus down ahead, in the storm. |
| t20_rad_02 | Marge Novak | spotting alien bus (line 2) | That's one of ours. Number nine. Go on, fix it. |
| t20_aln_01 | alien | Lost and Found opens | Hey, that is our bus over there! |
| t20_aln_02 | alien | looking at broken bus | Our driver did not wait. |
| t20_aln_03 | alien | holding crumpled card | This card has my face on it. |
| t20_lev_home | lever | left overhead lever | Bring them home |
| t20_lev_stay | lever | right overhead lever | Let them go |
| t20_lev_wait | prompt | one player holding lever alone | Hold together |
| t20_end_a1 | alien | Choice A, bus lifting off | Bye! Keep the spare mittens! |
| t20_end_a2 | alien | Choice A, waving from window | We will bring back your bucket! |
| t20_end_b1 | alien | Choice B, holding real card | Look, my name is spelled right. |
| t20_end_b2 | alien | Choice B, buckling seat belt | I get the window seat next trip. |
| t20_rad_next | Marge Novak | after photos, rolling straight into Trip 21 | Good call, crew. Trip twenty-one starts right now. |
| t20_call_01 | Nika, on the walkie-talkie | only when she has kept hers | Benno? Elfi's here, too. |
| t20_call_02 | Elfi, on the walkie-talkie | right after the lever | Benno? Take our bus. |
| t20_call_03 | Benno | his whole answer | Okay. |
| t20_boss | Arthur Cole | first road of Trip 21, the burned ring | Kids. |

### Captions for photographs of your runs (at most 4 words)

| id | who | when | line |
|---|---|---|---|
| cap_run_01 | caption | Trip 1 photo | Only two kids late. |
| cap_run_02 | caption | first road trouble | Nice flat cut. |
| cap_run_03 | caption | Trip 3 river float | Dry inside, mostly. |
| cap_run_04 | caption | Trip 6 upstairs window | Still right on time. |
| cap_run_05 | caption | Trip 11 underwater | New neighbors moved in. |
| cap_run_06 | caption | Trip 16 air photo | Nice view up here. |
| cap_run_07 | caption | Story 1 photo | New trainee helping out. |
| cap_run_08 | caption | Story 2 photo | Tessa found the lamp. |
| cap_run_09 | caption | Story 3 photo | She never forgets things. |
| cap_run_10 | caption | Story 4 photo | Bye, little pinecone. |
| cap_run_11 | caption | Trip 20 Choice A photo | They waved back. |
| cap_run_12 | caption | Trip 20 Choice B photo | Full bus tomorrow. |
| cap_run_31 | caption | Trip 20, they went with the ship | They blinked first. |
| cap_run_32 | caption | Trip 20, we brought them home | One year late. Home. |
| cap_run_13 | caption | Workshop photo | Lou's prized green lump. |

---

## 12. Captions for 15 alien-family photographs (at most 5 words)

| id | who | when | line |
|---|---|---|---|
| cap_aln_01 | caption | Nolan family missed alien | Ate every single pea. |
| cap_aln_02 | caption | Bates family missed alien | Tucked in nice and warm. |
| cap_aln_03 | caption | Dunn family missed alien | Finally smiled for the camera. |
| cap_aln_04 | caption | Sato family missed alien | Helped clear the table today. |
| cap_aln_05 | caption | Pryor family missed alien | Got an A in counting. |
| cap_aln_06 | caption | Gomez family missed alien | Loved the hot tea. |
| cap_aln_07 | caption | Tanner family missed alien | So much energy after school. |
| cap_aln_08 | caption | Okafor family missed alien | Didn't fight bath time once. |
| cap_aln_09 | caption | Linden family missed alien | Loves watching the clouds. |
| cap_aln_10 | caption | Varga family missed alien | Grew out of their bowl. |
| cap_aln_11 | caption | Mercer family missed alien | Very quiet after dinner. |
| cap_aln_12 | caption | Hollis family missed alien | Cleanest plate at the table. |
| cap_aln_13 | caption | Lantern House missed alien | Asleep before lights out. |
| cap_aln_14 | caption | Nolan family missed alien 2 | Never wants to come down. |
| cap_aln_15 | caption | Dunn family missed alien 2 | Wait, did we have twins? |

---

## 13. Alternatives for the 15 most important lines

| id | current line | alternative A | alternative B |
|---|---|---|---|
| ui_play | Drive | Start run | Turn key |
| rad_t1_01 | Marge here. Two kids missed pickup at Rain Shelter. | Marge on dispatch. Rain Shelter first, two waiting. | Dry roads for now, grab the pair at Rain Shelter. |
| rad_t3_01 | River took the bridge, so you're floating across today. | Bridge washed away, so pull the float lever. | No bridge left at the river, float it across. |
| rad_t11_01 | Shut every window before you dive to the front doors. | Latch every window before you sink to the doors. | Submarine run starts now, shut all windows first. |
| rad_cgt_01 | Cloud got you. Sixty seconds to break out. | Storm caught the bus, sixty seconds to break clear. | One minute to push through the wall! |
| mch_hi_03 | Marge rushed you out cold again, didn't she? Listen to that knock. | Marge sends you out cold every trip until she quits. | Hear that rattle? That's what listening to dispatch gets you. |
| mch_flt_01 | Shop floats fine since I tied corks to my tomato tin. | Workshop's a barge now, even my tomato tin's got corks. | Still open on the water, just watch my tomato tin. |
| dng_tap_t1 | Excuse me, I dropped my glove outside. | Pardon me, could you hand my hat in? | Hello, your window latch looks loose. |
| dng_sub_t1 | Eyes forward. I heard a shoe squeak. | Sit straight. Somebody blinked too loudly. | No talking. I can hear your coats. |
| k_fld_01 | Look, a carp lives in our mailbox. | Hey, a perch is using our swing. | There's seaweed on our front steps. |
| fam_fsh_01 | Come in, the sink makes nice bubbles. | In you swim, we hung shells on the hooks. | Nice kitchen, the oven keeps our seaweed warm. |
| a_door_01 | Hello driver, I am seven years. | Good day, I am one standard child. | Hello, I would like one normal seat. |
| a_bus_01 | I enjoy riding inside this yellow bus. | Yes, I am enjoying this dry bus. | Sitting upright is my favorite hobby. |
| st4_07 | Oh. Land goes up. | Wait, why's land swimming away? | Oh. Dry things float. |
| t20_rad_next | Good call, crew. Trip twenty-one starts right now. | Well handled, crew. Roll straight into Trip twenty-one. | Nice work, crew. Kettle can wait, Trip twenty-one's up. |
