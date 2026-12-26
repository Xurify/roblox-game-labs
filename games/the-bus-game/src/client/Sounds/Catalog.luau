--!strict
-- Cue names for the listening desk. Ui.Noise supplies the sign mappings and Folk supplies the animal variants.
local Catalog = {}
Catalog.order = { "Engine", "Weather", "Hands", "Voices", "Signs", "Music" }
Catalog.events = {
	Engine = [[
arrive_brake arrive_silence body_creak break_boil break_door break_lamps break_tyre bump bus_dip bus_door_open
bus_door_shut bus_down bus_horn engine_cough engine_off engine_rev engine_start gear hiss kettle_off kettle_on
from_blimp kettle_ready lever_ready suspension sub_creak to_boat to_dive to_surface to_wheels to_blimp wipers
]],
	Weather = [[
bridge_in drip hall_bang low_arch low_curtain low_drip low_hat low_lamp low_phone low_pickup low_swing siren
storm_bridge storm_carry storm_caught_kid storm_closes storm_drip storm_flash storm_free storm_hand storm_hit
storm_letgo storm_tears storm_thunder thunder_far thunder_near water_float water_ford water_lap water_puddle
]],
	Hands = [[
blanket_off bowl_fill boil_done boil_hiss boil_open boil_pump boil_ring boil_shut clink coffee curl curtain danger_fire
danger_fire_breath danger_fire_foam danger_fire_hiss danger_fire_mug danger_fire_on danger_fire_pop
danger_friend danger_hitch_again danger_hitch_cocoa danger_hitch_friend danger_hitch_hum danger_hitch_roof
danger_hitch_seen danger_hitch_step danger_hitchhiker danger_kind danger_knock danger_lantern danger_lantern_by danger_lantern_gulp danger_lantern_near danger_marshmallow danger_boots danger_otherbus danger_substitute danger_sub_in danger_sub_step danger_sub_nod danger_sub_turn danger_sub_out danger_other_on danger_other_off danger_boots_step danger_boots_off danger_boots_sit danger_falsestation danger_station_off danger_station_lick danger_eye danger_eye_look danger_eye_off danger_light danger_light_right danger_light_scrape danger_right
danger_tapper danger_tapper_in danger_tapper_oh danger_tapper_sneeze danger_tapper_song danger_tapper_warm
danger_wrong door_creak door_land door_pop door_squeak door_swish gate_knock getup knock lamp_on lamp_out
lamps_back lamps_branch lamps_done lamps_fail lamps_flicker lamps_kite lamps_new lamps_open lamps_out
lamps_shut lou_in mess_clean mess_spill mischief_bags mischief_fight mischief_honk mischief_spill
mischief_window mug_fill mug_full no nozzle_in nozzle_out places_bolt places_chalk places_cord
places_crane_off places_crane_on places_door_open places_door_shut places_gate_open places_gate_shut
places_glass_tap places_hatch_chain places_hatch_thud places_huh places_kettle places_part_lift places_part_on
places_school_bell point prank_box prank_foam prank_hat prank_sat put_back rack_aside rack_dry rack_hang
radio_crackle ratchet rope station_in station_out station_spill step_dirt step_grass step_in step_out
step_stone step_tin step_wet step_wood take_alien take_bag take_blanket take_bread take_broom take_can take_candy take_cocoa
take_cork take_extinguisher take_kid take_medicine take_mop take_nozzle take_part take_plank take_rag take_water take_wet tank_full
trouble_bubble trouble_done trouble_plank_down trouble_plank_up trouble_saw_a trouble_saw_b trouble_tree_roll
tyre_away tyre_cap_land tyre_cap_off tyre_cap_up tyre_done tyre_flop tyre_hop tyre_jack tyre_nail tyre_nut_in
tyre_nut_off tyre_nut_on tyre_nut_up tyre_on tyre_pump tyre_ring window_open window_shut wreck_flies
]],
	Voices = [[
alien_box alien_change alien_got alien_hop alien_odd alien_plop alien_squeak all_breathe boss_cross boss_on
boss_tick box_giggle brave_box brave_calm brave_kid brave_mug brave_song crew_scare folk_giggle folk_knock
folk_plop folk_puff folk_sigh folk_sneeze folk_splat kid_ask kid_belt kid_board kid_care kid_frozen kid_give kid_help
kid_home kid_hum kid_in kid_kerb kid_lay kid_lift kid_miss kid_missed kid_murmur kid_off kid_packs kid_shiver
kid_sneeze kid_sniff kid_snore kid_squabble kid_unbelt kid_warm kid_wet kid_whimper kid_wrong kid_yawn marge_cord
marge_glass me_scare trainee_helps say_a say_acc say_aft say_badge say_bolt say_boss say_brk say_cpy say_dng say_f say_fam say_frz say_hnd say_k say_mch
say_mrg say_qui say_roof say_rad say_slp song thief_back thief_gone thief_take
]],
	Signs = [[
badge_in badge_press badge_touch card_away card_up clock_tick coin counter_stop counter_turn ink map_lamp over
paper_rise patch_sew patch_undo photo roll_stop roll_turn sad shop_buy shop_on signs_away signs_badge
signs_board signs_bubble signs_card signs_card_away signs_coat signs_coin signs_count signs_dot signs_doubt
signs_drawing signs_drive signs_gave_up signs_guide signs_helped signs_lamp signs_page signs_paw signs_pen
signs_photo signs_pick signs_press signs_radio signs_rescue signs_roll signs_stamp signs_storm signs_tag
signs_tape signs_tear signs_tick signs_urgent signs_wish stamp stamp_best tag ticket ticket_tear ui_away
ui_badge ui_best ui_card ui_count ui_done ui_eyes ui_fare ui_gold ui_ink ui_machine ui_paid ui_press ui_print
ui_roll ui_rolled ui_rope ui_sold ui_stamp ui_stitch ui_tear ui_tick ui_touch ui_undo
]],
} :: { [string]: string }
Catalog.beds = {
	Engine = "cobbles diesel exhaust motor rattle wheels windows",
	Weather = "burner crickets doves fields fire gusts hall howl hull neon rainground rainroof river storm timber transformer underwater wind",
	Voices = "playground walla",
} :: { [string]: string }

return Catalog
