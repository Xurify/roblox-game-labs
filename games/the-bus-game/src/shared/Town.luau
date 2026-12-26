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

-- A house is known by one number and one colour. Both are on its door, its mailbox, the bus card and the route strip, and the
-- whole cap of a kid has the colour of its house. No two numbers are alike and they are not in the order of the trip, so nobody
-- needs to see colours. The colours were searched by a program (scripts/colours.py): any two houses stay apart by day, under the
-- warm lamps and for people with weak colour sight (docs/decisions-signs.md, tests/houses.spec.luau).
-- swap: on some trips it takes the place of another wet house (Sim/Plan). mark: only which house stands there (Places/Spots/Street). Nobody ever sees it
export type Home = {
	place: string,
	kind: string,
	colour: string,
	number: number,
	mark: string,
	wet: boolean?,
	swap: boolean?,
}
Town.HOMES = {
	lantern = { place = "plc_03", kind = "mole", colour = "E58D1A", number = 3, mark = "lantern" },
	fam_01 = { place = "plc_05", kind = "hare", colour = "8E5164", number = 24, mark = "carrot" },
	fam_02 = { place = "plc_08", kind = "hedgehog", colour = "11BB74", number = 58, mark = "apple" },
	fam_03 = { place = "plc_06", kind = "cat", colour = "BF99BE", number = 41, mark = "bell" },
	fam_04 = { place = "plc_07", kind = "mouse", colour = "75C8FB", number = 90, mark = "cheese" },
	fam_05 = { place = "plc_05", kind = "owl", colour = "1F4455", number = 17, mark = "moon" },
	fam_06 = { place = "plc_07", kind = "fox", colour = "5E4E10", number = 8, mark = "candle" },
	fam_07 = { place = "plc_14", kind = "duckling", colour = "7C83FB", number = 35, mark = "anchor" },
	fam_08 = { place = "plc_13", kind = "frog", colour = "758868", number = 63, mark = "leaf" },
	fam_09 = { place = "plc_08", kind = "duckling", colour = "C65A0D", number = 12, mark = "star" },
	fam_10 = { place = "plc_10", kind = "goldfish", colour = "F9C213", number = 46, mark = "bread", wet = true },
	fam_11 = { place = "plc_11", kind = "pufferfish", colour = "A3D296", number = 72, mark = "shell", wet = true },
	fam_12 = { place = "plc_12", kind = "seahorse", colour = "7E46DD", number = 29, mark = "clock", wet = true },
	fam_13 = { place = "plc_06", kind = "hare", colour = "8E0880", number = 77, mark = "kite" },
	fam_14 = { place = "plc_13", kind = "fox", colour = "3847AC", number = 50, mark = "key" },
	fam_15 = { place = "plc_10", kind = "hedgehog", colour = "B263B9", number = 84, mark = "acorn" },
	fam_16 = {
		place = "plc_11",
		kind = "shark",
		colour = "C4F4FA",
		number = 31,
		mark = "mitten",
		wet = true,
		swap = true,
	},
	fam_17 = { place = "plc_08", kind = "cow", colour = "5C1A10", number = 52, mark = "daisy" },
} :: { [string]: Home }

-- what stands on the sign of a home and in which colours. A home nobody knows gives an empty grey sign, never an error
local CREAM, DARK = "FFF6E0", "2B1D22"
local function light(hex: string): number
	local function part(i: number): number
		local c = (tonumber(string.sub(hex, i, i + 1), 16) or 0) / 255
		return if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * part(1) + 0.7152 * part(3) + 0.0722 * part(5)
end
export type Sign = { text: string, colour: string, ink: string }
function Town.sign(home: string?): Sign
	local h = Town.HOMES[home or ""]
	local colour = if h then h.colour else "8A7B8E"
	local k = light(colour)
	local pale = (light(CREAM) + 0.05) / (k + 0.05) > (k + 0.05) / (light(DARK) + 0.05)
	return { text = if h then tostring(h.number) else "", colour = colour, ink = if pale then CREAM else DARK }
end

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
		{ "fam_16", { "shark", "shark", "shark", "hare" } }, -- new ones always at the end: looks and saves hang on the number
		{ "fam_17", { "cow", "cow", "cow" } }, -- kid_57 to kid_59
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
	{ "goldfish", "pufferfish", "seahorse", "shark" },
}

-- who carries its own water about, in a bowl over the head
Town.FISH = { goldfish = true, pufferfish = true, seahorse = true, shark = true } :: { [string]: boolean }
-- Who lives under water and is no fish wears the same bowl, full of air, but only at a door down there. The same for whoever
-- looks like that kid. On a trip where all are the same animal nobody has one, nor has anybody under a sheet
function Town.airy(rider: any): boolean
	local kid = if rider and rider.kid then Town.KIDS[rider.kid] else nil
	local home = if kid then Town.HOMES[kid.home] else nil
	return kid ~= nil
		and home ~= nil
		and home.wet == true
		and rider.kind == kid.kind
		and not Town.FISH[kid.kind]
		and not rider.costume
end
-- does anybody ride today who needs the jug? Server and screens ask the same plan, so the jug is there for both or for none.
-- Fakes count like everybody: who they are must not show in this either
-- On the trips under water the bowls of the fish sink. Whoever comes from the dock before that has a full one and wishes what all wish
function Town.thirsty(trip: number): boolean
	return trip >= 11 and (trip < 16 or trip > 20)
end
function Town.wet(plan: any): boolean
	if not plan or plan.all then
		return false
	end
	if plan.guest then
		return true -- the tester panel put a fish on the bus
	end
	if not Town.thirsty(plan.trip) then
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

-- how that kid looks, on every trip: the row in the tables of its kind (Folk/Kids). The same number as in Sim/Plan
function Town.look(kid: string): number
	return (tonumber(string.sub(kid, 5)) or 1) * 7 + 3
end

-- who lives with friends today, kid -> home. Ride sets it from the plan, so that every picture of a kid has the right cap
Town.guests = {} :: { [string]: string }
function Town.homeOf(kid: string): string?
	local k = Town.KIDS[kid]
	return Town.guests[kid] or (if k then k.home else nil)
end
function Town.visits(plan: any): { [string]: string }
	local out: { [string]: string } = {}
	local function see(r: any)
		local k = Town.KIDS[r.kid]
		if k and k.home ~= r.home then
			out[r.kid] = r.home
		end
	end
	for _, l in plan.legs do
		for _, w in l.stop.waiting do
			see(w.rider)
		end
		for _, kid in if l.wave then l.wave.kids else {} do
			see(kid.wait.rider)
		end
	end
	return out
end

-- Who opens the door for these kids: the family of the house, whatever animal each of its kids is. In the Lantern House many families live side by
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
		local kid = if r.kid then Town.KIDS[r.kid] else nil
		local guest = home == "lantern" or not kid or kid.home ~= home
		if r.home == home and guest and not table.find(out, r.kind) then
			table.insert(out, r.kind)
		end
	end
	if #out == 0 then
		table.insert(out, "hedgehog")
	end
	return out
end

-- The small one who waits in the door of a family that is not all one kind of animal, or from which somebody is missing: one who
-- is at home today. nil: any kid of that kind will do. false: nobody, somebody is gone and all others ride
function Town.little(home: string, plan: any, seed: number): ({ kid: string, kind: string, look: number } | false)?
	local h = Town.HOMES[home]
	if not h or home == "lantern" or Town.all then
		return nil
	end
	local rides: { [string]: boolean } = {}
	-- whom the crew is bringing home as a guest, or still has to: he cannot open the door as well
	local away: string? = if plan and plan.town then plan.town.away else nil
	for _, leg in if plan then plan.legs else {} do
		for _, w in leg.stop.waiting do
			rides[w.rider.kid] = true
		end
		for _, k in leg.wave and leg.wave.kids or {} do
			rides[k.wait.rider.kid] = true
		end
	end
	local free: { string }, mixed, gaps = {}, false, false
	for id, kid in Town.KIDS do
		if kid.home == home then
			mixed = mixed or kid.kind ~= h.kind
			gaps = gaps or kid.from ~= nil
			if not rides[id] and id ~= away and Town.rides(id, if plan then plan.trip else 1) then
				table.insert(free, id)
			end
		end
	end
	if not (mixed or gaps) then
		return nil
	elseif #free == 0 then
		return if gaps then false else nil
	end
	table.sort(free)
	local id = free[seed % #free + 1]
	return { kid = id, kind = Town.KIDS[id].kind, look = Town.look(id) }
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
