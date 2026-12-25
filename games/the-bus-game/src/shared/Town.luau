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
-- the bus card and on the route strip. No two houses share a mark, so nobody needs to see colours.
export type Home = { place: string, kind: string, colour: string, mark: string, wet: boolean? }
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
	-- fam_16 are the Kyutis (feat/bus-keller-family). Number 52 where houses have numbers (docs/decisions-folk.md)
	fam_17 = { place = "plc_08", kind = "cow", colour = "5C1A10", mark = "daisy" },
} :: { [string]: Home }

-- kid -> what it is and its home
-- from: before this trip of a crew it is nowhere to be seen, neither on the bus nor at its door
export type Kid = { kind: string, home: string, from: number? }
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
		{ "fam_17", { "cow", "cow", "cow" }, 57 }, -- begins with that number: 53 to 56 are the Kyutis
	} :: { { any } }
	local n = 0
	for _, row in list do
		n = if row[3] then row[3] - 1 else n
		for _, kind in row[2] do
			n += 1
			Town.KIDS[string.format("kid_%02d", n)] = { kind = kind, home = row[1] }
		end
	end
end

-- Benno Buckley, Elfi's little brother, is missing until the crew has been through trip 20 (docs/kyuti-story.md)
Town.KIDS.kid_58.from = 21
function Town.rides(kid: string, trip: number): boolean
	local k = Town.KIDS[kid]
	return k ~= nil and trip >= (k.from or 1)
end

-- figures: which kinds exist from which round of building on (docs/contract.md, "Rounds"). The shop asks Plan.ROUND too, and
-- its second round is not built yet: so whoever is finished comes into the first row, and Plan.ROUND stays
Town.ROUND = {
	{ "hare", "fox", "hedgehog", "duckling", "mouse", "frog", "cat", "owl", "cow" },
	{},
	{ "goldfish", "pufferfish", "seahorse" },
}

-- who carries its own water about, in a bowl over the head
Town.FISH = { goldfish = true, pufferfish = true, seahorse = true } :: { [string]: boolean }
-- does anybody ride today who needs the jug? Server and screens ask the same plan, so the jug is there for both or for none.
-- Fakes count like everybody: who they are must not show in this either
function Town.wet(plan: any): boolean
	if not plan or plan.all then
		return false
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

-- The small one who waits in the door of a family from which somebody is missing: one who is at home today. nil: any kid of
-- that kind will do. false: nobody, they all ride or are gone
function Town.little(home: string, plan: any, seed: number): ({ kid: string, kind: string, look: number } | false)?
	local rides: { [string]: boolean } = {}
	for _, leg in if plan then plan.legs else {} do
		for _, w in leg.stop.waiting do
			rides[w.rider.kid] = true
		end
		for _, k in leg.wave and leg.wave.kids or {} do
			rides[k.wait.rider.kid] = true
		end
	end
	local free: { string }, gaps = {}, false
	for id, kid in Town.KIDS do
		if kid.home == home then
			gaps = gaps or kid.from ~= nil
			if not rides[id] and Town.rides(id, if plan then plan.trip else 1) then
				table.insert(free, id)
			end
		end
	end
	if not gaps or home == "lantern" or Town.all then
		return nil
	elseif #free == 0 then
		return false
	end
	table.sort(free)
	local id = free[seed % #free + 1]
	return { kid = id, kind = Town.KIDS[id].kind, look = (tonumber(string.sub(id, 5)) :: number) * 7 + 3 } -- as in Sim/Plan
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
