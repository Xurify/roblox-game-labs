--!strict
--[[ Town: who lives where. Only facts, no Roblox globals. Names are never here: they are in docs/copy.md under the same ids
(plc_05, fam_01, kid_09) and reach the game through Words. ]]
local Town = {}

-- high: stands on the hill, the water never gets there (the workshop floats). road: the street it stands in, for the scenery
export type Place = {
	high: boolean?,
	kind: "school" | "shelter" | "lantern" | "workshop" | "street" | "bridge" | "wreck",
}
Town.PLACES = {
	plc_01 = { kind = "school", high = true },
	plc_02 = { kind = "shelter" },
	plc_03 = { kind = "lantern", high = true },
	plc_04 = { kind = "workshop", high = true },
	plc_05 = { kind = "street" },
	plc_06 = { kind = "street" },
	plc_07 = { kind = "street" },
	plc_08 = { kind = "street" },
	plc_09 = { kind = "bridge" },
	plc_10 = { kind = "street" },
	plc_11 = { kind = "street" },
	plc_12 = { kind = "street" },
	plc_13 = { kind = "street" },
	plc_14 = { kind = "street" },
	plc_16 = { kind = "wreck", high = true }, -- the still eye of the storm
} :: { [string]: Place }

-- A house is known by one colour and one mark. The same two are on its door, on the ribbon of the kid's cap, on the edge of
-- the bus card and on the route strip. swap: on some trips it takes the place of another wet house (Sim/Plan). No two houses share a mark, so nobody needs to see colours.
export type Home = { place: string, kind: string, colour: string, mark: string, wet: boolean?, swap: boolean? }
Town.HOMES = {
	lantern = { place = "plc_03", kind = "mole", colour = "E9B44C", mark = "lantern" },
	fam_01 = { place = "plc_05", kind = "hare", colour = "D65A4A", mark = "carrot" },
	fam_02 = { place = "plc_08", kind = "hedgehog", colour = "6FA05A", mark = "apple" },
	fam_03 = { place = "plc_06", kind = "cat", colour = "D98BB0", mark = "bell" },
	fam_04 = { place = "plc_07", kind = "mouse", colour = "E8DCC0", mark = "cheese" },
	fam_05 = { place = "plc_05", kind = "owl", colour = "7A5BA8", mark = "moon" },
	fam_06 = { place = "plc_07", kind = "fox", colour = "8C6A4F", mark = "candle" },
	fam_07 = { place = "plc_14", kind = "duckling", colour = "3E8FB0", mark = "anchor" },
	fam_08 = { place = "plc_13", kind = "frog", colour = "2F7F6B", mark = "leaf" },
	fam_09 = { place = "plc_08", kind = "duckling", colour = "F08A3C", mark = "star" },
	fam_10 = { place = "plc_10", kind = "goldfish", colour = "F2B632", mark = "bread", wet = true },
	fam_11 = { place = "plc_11", kind = "pufferfish", colour = "4FC0B5", mark = "shell", wet = true },
	fam_12 = { place = "plc_12", kind = "seahorse", colour = "5470C6", mark = "clock", wet = true },
	fam_13 = { place = "plc_06", kind = "hare", colour = "9A4F8E", mark = "kite" },
	fam_14 = { place = "plc_13", kind = "fox", colour = "4F7FA8", mark = "key" },
	fam_15 = { place = "plc_10", kind = "hedgehog", colour = "B8743A", mark = "acorn" },
	-- number 31 where houses have numbers (docs/decisions-folk.md)
	fam_16 = { place = "plc_11", kind = "shark", colour = "C4F4FA", mark = "mitten", wet = true, swap = true },
} :: { [string]: Home }

-- kid -> what it is and its home
export type Kid = { kind: string, home: string }
Town.KIDS = {} :: { [string]: Kid }
do
	local list = {
		{ "lantern", { "hare", "fox", "hedgehog", "mouse", "owl", "cat", "frog", "duckling" } },
		{ "fam_01", { "hare", "hare", "hare" } },
		{ "fam_02", { "hedgehog", "hedgehog", "hedgehog" } },
		{ "fam_03", { "cat", "cat", "cat" } },
		{ "fam_04", { "mouse", "mouse", "mouse" } },
		{ "fam_05", { "owl", "owl" } },
		{ "fam_06", { "fox", "fox", "fox" } },
		{ "fam_07", { "duckling", "duckling", "duckling" } },
		{ "fam_08", { "frog", "frog", "frog" } },
		{ "fam_09", { "duckling", "duckling" } },
		{ "fam_10", { "goldfish", "goldfish", "goldfish" } },
		{ "fam_11", { "pufferfish", "pufferfish" } },
		{ "fam_12", { "seahorse", "seahorse" } },
		{ "fam_13", { "hare", "hare", "hare" } },
		{ "fam_14", { "fox", "fox", "fox" } },
		{ "fam_15", { "hedgehog", "hedgehog", "hedgehog" } },
		{ "lantern", { "hare", "hedgehog", "duckling" } },
		{ "fam_16", { "shark", "shark", "shark" } }, -- new ones always at the end: looks and saves hang on the number
	} :: { { any } }
	local n = 0
	for _, row in list do
		for _, kind in row[2] do
			n += 1
			Town.KIDS[string.format("kid_%02d", n)] = { kind = kind, home = row[1] }
		end
	end
end

-- figures: which kinds exist from which round of building on (docs/contract.md, "Rounds")
Town.ROUND = {
	{ "hare", "fox", "hedgehog", "duckling" },
	{ "mouse", "frog", "cat", "owl" },
	{ "goldfish", "pufferfish", "seahorse", "shark" },
}

-- who carries its own water about, in a bowl over the head
Town.FISH = { goldfish = true, pufferfish = true, seahorse = true, shark = true } :: { [string]: boolean }
-- does anybody ride today who needs the jug? Server and screens ask the same plan, so the jug is there for both or for none.
-- Fakes count like everybody: who they are must not show in this either
function Town.wet(plan: any): boolean
	if not plan or plan.all then
		return false
	end
	if plan.guest then
		return true -- the tester panel put a fish on the bus
	end
	for _, l in plan.legs do
		for _, w in l.stop and l.stop.waiting or {} do
			if Town.FISH[w.rider.kind] then
				return true
			end
		end
		for _, k in l.wave and l.wave.kids or {} do
			if Town.FISH[k.wait.rider.kind] then
				return true
			end
		end
	end
	return false
end

-- The houses a bus on wheels can stop at, by the kind of the family: kind -> homes, in a fixed order
function Town.houses(kinds: { [string]: boolean }): { [string]: { string } }
	local out: { [string]: { string } } = {}
	for id, h in Town.HOMES do
		if id ~= "lantern" and not h.wet and kinds[h.kind] then
			out[h.kind] = out[h.kind] or {}
			table.insert(out[h.kind], id)
		end
	end
	for _, l in out do
		table.sort(l)
	end
	return out
end

-- on a trip where every kid is the same animal (the twist "hedgehogs"): Ride sets it from the plan, only for the pictures
Town.all = nil :: string?
function Town.kind(kid: string): string?
	local k = Town.KIDS[kid]
	return if k then Town.all or k.kind else nil
end

-- Who opens the door for these kids: grown-ups are always what their kids are. In the Lantern House many families live side by
-- side, so there the parents of whoever gets off come down. The first one is for the first kid. A friend who shares a house with
-- a family of another kind finds its own grown-up beside theirs
function Town.family(home: string, kids: { any }): { string }
	local h = Town.HOMES[home]
	local out: { string } = {}
	if Town.all then
		return { Town.all }
	end
	if home ~= "lantern" then
		table.insert(out, if h then h.kind else "hare")
	end
	for _, r in kids do
		if r.home == home and not table.find(out, r.kind) then
			table.insert(out, r.kind)
		end
	end
	if #out == 0 then
		table.insert(out, "hedgehog")
	end
	return out
end

-- the same for a stop of a trip: whoever got on before it
function Town.familyAt(home: string, plan: any, stop: any): { string }
	local kids = {}
	for _, leg in if plan then plan.legs else {} do
		if leg.stop.place == stop.place and leg.stop.seed == stop.seed then
			break
		end
		for _, w in leg.stop.waiting do
			table.insert(kids, w.rider)
		end
	end
	return Town.family(home, kids)
end

return Town
