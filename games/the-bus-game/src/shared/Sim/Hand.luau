--!strict
--[[ Hand: every tool or place that opens on trips 1 to 20 is handed over by somebody it belongs to (docs/decisions-endless.md). They
stand beside the door of the bus in Lou's hall and hold it out. One line, then you take it; whoever drives off instead has it anyway.
Never twice for the same player, and nobody waits for anybody. Sim/Run asks here.
  Hand.next(trip, given) -> Gift?     what this player still gets before this trip
  jobs: use "hand:take"               tell "hand" { id? } what is held out to you now, nil = nobody stands there ]]
local Hand = {}

export type Gift = { trip: number, id: string, who: string, line: string }
-- which trip opens what: docs/decisions-together.md, docs/wear.md
Hand.LIST = {
	{ trip = 1, id = "list", who = "marge", line = "hnd_list" },
	{ trip = 2, id = "pump", who = "lou", line = "hnd_pump" }, -- flat tire
	{ trip = 2, id = "pencils", who = "park", line = "hnd_pencils" }, -- drawing
	{ trip = 3, id = "pegs", who = "albert", line = "hnd_pegs" }, -- damp blankets, the rack
	{ trip = 4, id = "thermos", who = "june", line = "hnd_thermos" }, -- gas stations
	{ trip = 4, id = "key", who = "lou", line = "hnd_key" }, -- seat heating, window motor
	{ trip = 5, id = "stamp", who = "boss", line = "hnd_stamp" }, -- he rides along
	{ trip = 5, id = "broom", who = "lou", line = "hnd_broom" }, -- dirt stays
	{ trip = 6, id = "corks", who = "lou", line = "hnd_corks" }, -- the boat, leaks
	{ trip = 7, id = "can", who = "lou", line = "hnd_can" }, -- the engine boils
	{ trip = 8, id = "straps", who = "park", line = "hnd_straps" }, -- the shelves
	{ trip = 8, id = "oil", who = "lou", line = "hnd_oil" }, -- the door jams
	{ trip = 9, id = "lamp", who = "june", line = "hnd_lamp" }, -- headlamps out
	{ trip = 11, id = "jug", who = "fish", line = "hnd_jug" }, -- fish kids
	{ trip = 11, id = "syrup", who = "albert", line = "hnd_syrup" }, -- cold or sick
	{ trip = 15, id = "cover", who = "lou", line = "hnd_cover" }, -- the red button
	{ trip = 16, id = "needle", who = "lou", line = "hnd_needle" }, -- up in the air
	{ trip = 18, id = "fuse", who = "lou", line = "hnd_fuse" },
	{ trip = 19, id = "lock", who = "lou", line = "hnd_lock" }, -- the wheel lock
} :: { Gift }
Hand.NEAR = 9 -- studs

function Hand.find(id: any): Gift?
	for _, g in Hand.LIST do
		if g.id == id then
			return g
		end
	end
	return nil
end
function Hand.next(trip: number, given: { [string]: boolean }): Gift?
	for _, g in Hand.LIST do
		if g.trip == trip and not given[g.id] then
			return g
		end
	end
	return nil
end
-- everything of this trip is on the bus now, taken or not
function Hand.all(trip: number, given: { [string]: boolean }): boolean
	local new = false
	for _, g in Hand.LIST do
		if g.trip == trip and not given[g.id] then
			given[g.id], new = true, true
		end
	end
	return new
end

return Hand
