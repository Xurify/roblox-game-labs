--!strict
--[[ Small: the table of all stories, and the words of the three that come after trip 20 (docs/decisions-endless.md). Told by Sim/Stories.
Lou and his boat, Marge's pigeon, Arthur Cole's old ticket. Four steps each, the last one is the end, and something stays.
at = "hall": in Lou's workshop, before the trip. Whoever drives off earlier gets it again next time. ]]
local Small = {}

-- which story when. `from`: not before this trip. `till`: from here on it goes before everything else, so it has an end.
-- One small story at a time after trip 20: the one that has begun, else in this order
export type When = { id: string, from: number, till: number, who: string, last: string, stays: string }
Small.WHEN = {
	{ id = "sky", from = 3, till = 20, who = "everybody on board", last = "nine in line", stays = "nothing" },
	{ id = "nika", from = 10, till = 19, who = "Nika, Elfi, Josie", last = "Josie is told", stays = "photo at Lou's" },
	{ id = "lana", from = 2, till = 10, who = "Lana", last = "a lamp on the dark door", stays = "drawing in the bus" },
	{ id = "greta", from = 21, till = 26, who = "Greta", last = "last year's class", stays = "drawing in the bus" },
	{ id = "benno", from = 21, till = 21, who = "Benno", last = "his own door", stays = "he rides again" },
	{
		id = "trainee",
		from = 2,
		till = 19,
		who = "Benno",
		last = "the boss asks, trip 10 or 15",
		stays = "cap or pencil",
	},
	{ id = "boat", from = 22, till = 30, who = "Lou, Mrs. Park, Albert", last = "once round the lake", stays = "sign" },
	{ id = "pigeon", from = 22, till = 36, who = "Marge, Mrs. Park", last = "three on the shelf", stays = "nest" },
	{ id = "ira", from = 1, till = 42, who = "Ira, Tessa", last = "under one blanket", stays = "paper lantern" },
	{ id = "ticket", from = 22, till = 48, who = "Arthur Cole, Albert", last = "home for soup", stays = "ticket" },
	{ id = "park", from = 1, till = 54, who = "Mrs. Park", last = "she forgets nothing", stays = "scarf, umbrella" },
} :: { When }
Small.FAMILY = { sky = true, nika = true, lana = true, greta = true, benno = true } :: { [string]: boolean }
-- What only happens and has to be followed by nobody: the ship, the kid in the bad disguise, and his way home. It comes beside a thread
Small.BESIDE = { sky = true, trainee = true, benno = true } :: { [string]: boolean }

Small.LIST = {
	boat = {
		{
			at = "hall",
			says = { { 0.4, "st5_01", "lou" }, { 3.4, "st5_02", "lou" } },
			keep = 4.6,
			long = 8,
		},
		{
			at = "school",
			says = { { 1.4, "st5_03", "park" } },
			ask = { 1.6, 10, "plank" },
			needs = true,
			after = { plank = { 0.4, "st5_04", "park" } },
			keep = 0,
			long = 10,
		},
		{
			at = "lantern",
			says = { { 0.8, "st5_05", "albert" }, { 3.6, "st5_06", "albert" } },
			ask = { 1, 10, "board" },
			needs = true,
			after = { board = { 0.4, "st5_07", "albert" } },
			keep = 0,
			long = 10,
		},
		{
			at = "hall",
			says = { { 0.4, "st5_08", "lou" }, { 3.6, "st5_09", "lou" }, { 6.8, "st5_10", "lou" } },
			keep = 7,
			long = 10.5,
		},
	},
	pigeon = {
		{
			at = "hall",
			says = { { 0.4, "st6_01", "marge" }, { 3.4, "st6_02", "marge" } },
			keep = 4.6,
			long = 8,
		},
		{
			at = "road",
			says = { { 0.6, "st6_03", "radio" } },
			ask = { 1, 9.6, "crumbs" },
			needs = true,
			after = { crumbs = { 0.8, "st6_04", "radio" } },
			keep = 0,
			long = 9.6,
		},
		{
			at = "school",
			says = { { 1.6, "st6_05", "park" }, { 4.6, "st6_06", "park" } },
			keep = 5,
			long = 8,
		},
		{
			at = "hall",
			says = { { 0.4, "st6_07", "marge" }, { 3.6, "st6_08", "marge" } },
			keep = 5,
			long = 8.5,
		},
	},
	ticket = {
		{
			at = "school",
			says = { { 1.4, "st7_01", "boss" }, { 4.4, "st7_02", "boss" } },
			keep = 5,
			long = 8,
		},
		{
			at = "lantern",
			says = { { 0.8, "st7_03", "albert" }, { 3.8, "st7_04", "albert" } },
			keep = 5,
			long = 8,
		},
		{
			at = "road",
			says = { { 1, "st7_05", "boss" } },
			ask = { 1.4, 10, "punch" },
			needs = true,
			after = { punch = { 0.8, "st7_06", "boss" } },
			keep = 0,
			long = 10,
		},
		{
			at = "lantern",
			says = { { 1.2, "st7_07", "albert" }, { 4.4, "st7_08", "boss" } },
			keep = 5.4,
			long = 9,
		},
	},
} :: { [string]: { any } }

-- when everything has been told: one line about how they are, on every other trip
Small.AFTER = { "rad_told_01", "rad_told_02", "rad_told_03", "rad_told_04", "rad_told_05", "rad_told_06" }

function Small.when(id: string): When?
	for _, w in Small.WHEN do
		if w.id == id then
			return w
		end
	end
	return nil
end
-- the small story of this trip: the one that has begun, else the first of the table. `many` = how many steps one has
function Small.now(trip: number, steps: { [string]: number }, many: (string) -> number): string?
	local first: string? = nil
	for _, w in Small.WHEN do
		local n = steps[w.id] or 0
		if not Small.FAMILY[w.id] and not Small.BESIDE[w.id] and n < many(w.id) and trip >= w.from then
			if n > 1 or n == 1 and w.id ~= "ira" then
				return w.id -- it has begun, so it goes on. (Ira's first step belongs to the very first trip)
			end
			first = first or w.id
		end
	end
	return first
end
-- One thread at a time (docs/decisions-storm.md): Lana to about trip 10, Elfi and the walkie-talkie to 19, everything together at 20.
-- After that comes what a crew has missed, then the small stories. There every other trip belongs to the next in line: somebody who
-- cannot or does not want to do one step shall not wait for all the others
function Small.thread(trip: number, steps: { [string]: number }, many: (string) -> number): string?
	local function open(id: string): boolean
		return (steps[id] or 0) < many(id)
	end
	if trip < 10 then
		return if open("lana") then "lana" else nil
	elseif trip <= 20 then
		return if open("nika") then "nika" elseif open("lana") then "lana" else nil
	end
	local list: { string } = {}
	for _, id in { "nika", "lana", "greta" } do
		if open(id) then
			table.insert(list, id)
		end
	end
	local small = Small.now(trip, steps, many)
	if small then
		table.insert(list, small)
	end
	return if trip % 2 == 0 and list[2] then list[2] else list[1]
end

return Small
