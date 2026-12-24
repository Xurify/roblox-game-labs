--!strict
--[[ Town: who lives where. Only facts, no Roblox globals. Names are never here: they are in docs/copy.md under the same ids
(plc_05, fam_01, kid_09) and reach the game through Words. ]]
local Town = {}

-- high: stands on the hill, the water never gets there (the workshop floats). road: the street it stands in, for the scenery
export type Place = { high: boolean?, kind: "school" | "shelter" | "lantern" | "workshop" | "street" | "bridge" }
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
} :: { [string]: Place }

-- A house is known by one colour and one mark. The same two are on its door, on the ribbon of the kid's cap, on the edge of
-- the bus card and on the route strip. No two houses share a mark, so nobody needs to see colours.
export type Home = { place: string, kind: string, colour: string, mark: string, wet: boolean? }
Town.HOMES = {
	lantern = { place = "plc_03", kind = "mole", colour = "E9B44C", mark = "lantern" },
	fam_01 = { place = "plc_05", kind = "hare", colour = "D65A4A", mark = "carrot" },
	fam_02 = { place = "plc_08", kind = "hedgehog", colour = "6FA05A", mark = "apple" },
	fam_03 = { place = "plc_06", kind = "cat", colour = "D98BB0", mark = "bell" },
	fam_04 = { place = "plc_07", kind = "mouse", colour = "E8DCC0", mark = "cheese" },
	fam_05 = { place = "plc_05", kind = "owl", colour = "7A5BA8", mark = "moon" },
	fam_06 = { place = "plc_07", kind = "moth", colour = "8C6A4F", mark = "candle" },
	fam_07 = { place = "plc_14", kind = "duckling", colour = "3E8FB0", mark = "anchor" },
	fam_08 = { place = "plc_13", kind = "frog", colour = "2F7F6B", mark = "leaf" },
	fam_09 = { place = "plc_08", kind = "duckling", colour = "F08A3C", mark = "star" },
	fam_10 = { place = "plc_10", kind = "goldfish", colour = "F2B632", mark = "bread", wet = true },
	fam_11 = { place = "plc_11", kind = "pufferfish", colour = "4FC0B5", mark = "shell", wet = true },
	fam_12 = { place = "plc_12", kind = "seahorse", colour = "5470C6", mark = "clock", wet = true },
} :: { [string]: Home }

-- kid -> what it is and its home
export type Kid = { kind: string, home: string }
Town.KIDS = {} :: { [string]: Kid }
do
	local list = {
		{ "lantern", { "hare", "moth", "hedgehog", "mouse", "owl", "cat", "frog", "duckling" } },
		{ "fam_01", { "hare", "hare", "hare" } },
		{ "fam_02", { "hedgehog", "hedgehog", "hedgehog" } },
		{ "fam_03", { "cat", "cat", "cat" } },
		{ "fam_04", { "mouse", "mouse", "mouse" } },
		{ "fam_05", { "owl", "owl" } },
		{ "fam_06", { "moth", "moth", "moth" } },
		{ "fam_07", { "duckling", "duckling", "duckling" } },
		{ "fam_08", { "frog", "frog", "frog" } },
		{ "fam_09", { "duckling", "duckling" } },
		{ "fam_10", { "goldfish", "goldfish", "goldfish" } },
		{ "fam_11", { "pufferfish", "pufferfish" } },
		{ "fam_12", { "seahorse", "seahorse" } },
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
	{ "hare", "moth", "hedgehog", "duckling" },
	{ "mouse", "frog", "cat", "owl" },
	{ "goldfish", "pufferfish", "seahorse" },
}

-- Who opens the door for these kids: grown-ups are always what their kids are. In the Lantern House many families live side by
-- side, so there the parents of whoever gets off come down. The first one is for the first kid
function Town.family(home: string, kids: { any }): { string }
	local h = Town.HOMES[home]
	local out: { string } = {}
	if home ~= "lantern" then
		return { if h then h.kind else "hare" }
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
