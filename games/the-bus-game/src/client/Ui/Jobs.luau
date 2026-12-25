--!strict
--[[ Jobs: picture and word of the badge for every job of docs/contract.md ("Jobs"). Some need no word: "" .
  Jobs.of(job, item?, want?) -> icon, word        item = what I hold, want = what this kid needs ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)

local Jobs = {}
-- the part before the colon -> { picture, id in copy.md }
local PLAIN: { [string]: { string } } = {
	wave = { "wave", "act_card_accept" },
	stop = { "stop", "act_card_stop" },
	kid = { "sit", "act_sit_comfort" },
	grab = { "grab", "act_grab" },
	check = { "book", "act_check_card" },
	leave = { "wave", "act_leave" },
	box = { "box", "act_box" },
	blanket = { "blanket", "act_blanket_take" },
	mop = { "mop", "act_mop" },
	broom = { "broom", "" },
	rag = { "mop", "act_rag_take" },
	cork = { "drop", "act_cork" },
	bread = { "bread", "" },
	plank = { "plank", "act_plank" },
	ext = { "spray", "" },
	mug = { "cocoa", "act_cocoa_pour" },
	jug = { "jug", "act_pump" },
	fire = { "spray", "act_exting" },
	lamp = { "relight", "act_relight" },
	mess = { "mop", "act_mop" },
	leak = { "drop", "act_cork" },
	window = { "window", "act_window_shut" },
	curtain = { "curtain", "act_curtain" },
	switch = { "switch", "act_lights_off" },
	bell = { "bell", "" },
	lever = { "lever", "act_lever_boat" },
	hatch = { "hatch", "act_hatch_open" },
	pull = { "rope", "act_rope_pull" },
	horn = { "horn", "act_horn" },
	tug = { "grab", "act_aloft" },
	burner = { "relight", "act_burner" },
	sew = { "bolt", "act_sew" },
	sack = { "carry", "act_sack" },
	strap = { "rope", "act_strap" },
	mend = { "bolt", "act_mend" },
	work = { "saw", "act_saw" },
	free = { "rope", "" },
	part = { "carry", "act_part_carry" },
	bolt = { "bolt", "act_part_bolt" },
	crane = { "crane", "act_crane" },
	wheel = { "wheel", "act_drive" },
	off = { "off", "act_leave_wheel" },
	log = { "book", "act_logbook" },
	sit = { "sit", "act_sit_depart" },
	buy = { "coin", "shop_buy" },
}
local WANT: { [string]: { string } } = {
	cold = { "blanket", "act_blanket_give" },
	thirsty = { "cocoa", "act_cocoa_give" },
	dry = { "bowl", "act_bowl_fill" },
	fight = { "fight", "act_break_fight" },
	asleep = { "bell", "act_wake" },
	scared = { "sit", "act_sit_comfort" },
}
local WORK: { [string]: { string } } = {
	tree = { "saw", "act_saw" },
	mud = { "shove", "act_mud_push" },
}
function Jobs.of(job: string, item: string?, want: string?): (string, string)
	local name = string.match(job, "^[^:]+") or job
	local at = PLAIN[name] or { "take", "" }
	if name == "kid" then
		if item == "blanket" then
			at = WANT.cold
		elseif item == "cocoa" then
			at = WANT.thirsty
		elseif item == "water" then
			at = WANT.dry
		elseif want and WANT[want] then
			at = WANT[want]
		end
	elseif name == "work" and want and WORK[want] then
		at = WORK[want]
	end
	return at[1], if at[2] == "" then "" else Words.get(at[2])
end

return Jobs
