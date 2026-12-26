--!strict
--[[ Plan: makes the plan of one trip (TripTypes.Plan) and what only the server knows (Secret). The same order gives the same
plan. Trip 1 of a crew in which somebody is new is written by hand in Sample. No Roblox globals.
  Plan.make({ seed, trip, players, parts, road, twist? }) -> plan, secret ]]
local Config = require("../Config")
local Course = require("./Course")
local Papers = require("./Papers")
local Rng = require("./Rng")
local Tells = require("./Tells") :: any
local SkyWay = require("./SkyWay")
local Town = require("../Town")
local Tune = require("./Tune")
local Twists = require("./Twists")

local Plan = {}

export type Order = {
	seed: number,
	trip: number,
	players: number,
	parts: { [string]: any },
	road: ("easy" | "pay")?,
	twist: string?, -- only from the tester panel: this one, whatever the seed says
	on: { [string]: boolean }?, -- Config.PART_B
}

-- How far this game is built (docs/contract.md, "Rounds"). In round 1 the trips after the fifth are made of the dry town
Plan.ROUND = 1
Plan.STAGE = 5 -- trips

local SCHOOL = { 5, 6, 8, 9 }
local WAVE = { 3, 4, 5, 6 }
local NINE = { 2, 3, 4, 5 } -- kids of the second bus, beside the one who always waits there
local NEW: { [number]: { id: string, from: number } } = {
	{ id = "hitchhiker", from = 2 },
	{ id = "tapper", from = 4 },
	{ id = "fire", from = 5 },
	{ id = "substitute", from = 7 },
	{ id = "otherbus", from = 9 },
	{ id = "falsestation", from = 10 },
	{ id = "boots", from = 21 },
}
-- Under water from trip 11 on (docs/story.md). The people of the road stay up there: the fish and the fire take turns, and
-- the road that pays more has both
Plan.DEEP = 11
Plan.ALL_DEEP = 13 -- from this trip on only the storm is met on top of the water
Plan.MIXED = SkyWay.MIXED -- from this trip on the way changes in the middle of the trip
-- in the order they are met: 11, 12, 14, 15 (13 is a quiet one) and 21. After that they take turns
local DEEP_DANGERS = { "lanternfish", "eye", "light", "fire", "boots" }
function Plan.deep(trip: number): boolean
	local ways = SkyWay.ways(trip)
	-- up there the bus is dry again
	return trip >= Plan.DEEP and not SkyWay.covers(trip) and (not ways or ways[#ways] == "dive")
end

-- Seconds of a road at full speed, by what happens on it
local SECONDS: { [string]: number } =
	{ start = 11, near = 10, talk = 18, trouble = 30, danger = 32, river = 50, wave = 60 }
-- The order of the stops, for three and for four houses. "near" is a house in the next street: a short road on which nothing
-- happens. "wave" is a house at the end of the storm. Each of the five trips of a stage gets another one. Alien and card always
-- get on before the rescue
local SHAPES: { [number]: { { string } } } = {
	[3] = {
		{ "school", "home", "near", "rescue", "wave", "lantern" },
		{ "school", "rescue", "home", "near", "wave", "lantern" },
		{ "shelter", "school", "home", "near", "rescue", "wave", "lantern" },
		{ "school", "home", "wave", "near", "rescue", "lantern" },
		{ "shelter", "school", "rescue", "home", "wave", "near", "lantern" },
	},
	[4] = {
		{ "school", "home", "near", "home", "rescue", "wave", "lantern" },
		{ "school", "rescue", "home", "near", "home", "wave", "lantern" },
		{ "school", "home", "wave", "near", "rescue", "home", "lantern" },
		{ "school", "home", "rescue", "home", "near", "wave", "lantern" },
		{ "shelter", "school", "home", "rescue", "home", "wave", "near", "lantern" },
	},
}
local HOUSE: { [string]: boolean } = { home = true, near = true, wave = true }
Plan.MOST = 3 -- kids at one door
Plan.BEDS = 7 -- so many of the kids from Lantern House ride on one trip; with all eleven a full bus of four players got two more

-- which of the five shapes a trip has: a shuffled deck for every stage
function Plan.shape(seed: number, trip: number): number
	local deck = Rng.new(seed * 131 + Plan.stage(trip) * 17):shuffle({ 1, 2, 3, 4, 5 })
	return deck[(trip - 1) % Plan.STAGE + 1]
end

function Plan.stage(trip: number): number
	return (trip - 1) // Plan.STAGE + 1
end
-- the first trip of its stage. After 20 there is only one stage left, and it begins at 21
function Plan.first(trip: number): number
	return math.min((Plan.stage(trip) - 1) * Plan.STAGE + 1, Plan.MIXED)
end

local function sorted(map: { [string]: any }): { string }
	local list = {}
	for id in map do
		table.insert(list, id)
	end
	table.sort(list)
	return list
end

-- the dangers of a trip: the one that is new, then those that were not there last time
local function dangers(trip: number, seed: number, road: string): { string }
	local list = {}
	if Course.quiet(trip) then
		return list
	end
	if Plan.deep(trip) then
		local nth = 0 -- the how manyeth trip under water with a danger
		for n = Plan.DEEP, trip do
			nth += if Plan.deep(n) and not Course.quiet(n) then 1 else 0
		end
		local all = #DEEP_DANGERS
		-- the second one has been met before
		local second = if nth == 1 then "fire" else DEEP_DANGERS[(math.max(nth, 3) - 3) % all + 1]
		return if road == "pay"
			then { DEEP_DANGERS[(nth - 1) % all + 1], second }
			else { DEEP_DANGERS[(nth - 1) % all + 1] }
	end
	for _, d in NEW do
		if d.from == trip then
			table.insert(list, d.id)
		end
	end
	local known = {}
	for _, d in NEW do
		if d.from < trip then
			table.insert(known, d.id)
		end
	end
	-- one strange thing on a trip of the first stage, two later or on the road that pays more
	local most = if trip == 1 then 0 elseif trip % 5 == 3 then 0 else 1
	most += if trip > 5 or (road == "pay" and trip >= 3) then 1 else 0
	if trip == Course.COPY_FIRST then
		most -= 1 -- somebody strange rides along already
	end
	for i = 1, #known do
		if #list < most then
			table.insert(list, known[(trip + seed + i) % #known + 1])
		end
	end
	return list
end

-- How deep the town stands at every stop of a deep trip. Trip 11: one long dive, before the storm or after it. Trip 12: every house, only
-- school and Lantern House stand on their hills. From 13 on everything. From 21 on three vehicles in one trip (SkyWay.ways): wheels to the school, the boat for
-- two stops, so that an ordinary road lies between the two levers, then down. Or in the air from Lou's on, then two stops on wheels,
-- and then the boat or down. The big trip that has every vehicle lands behind the school and has both. It never lands in the storm
local function levels(trip: number, shape: { string }): { string }
	local out, storm = {}, table.find(shape, "wave") :: number
	local first = 0
	for k, what in shape do
		first += if k < storm and (what == "rescue" or HOUSE[what]) then 1 else 0
	end
	local ways = SkyWay.ways(trip)
	local school = table.find(shape, "school") :: number
	if ways and #ways == 3 then
		for k in shape do
			out[k] = if k <= school
				then "air"
				elseif k <= school + 2 then "dry"
				elseif k <= school + 4 then ways[2]
				else ways[3]
		end
		return out
	end
	if ways and ways[1] == "air" then
		local land = if storm == 3 then 4 else 3
		for k in shape do
			out[k] = if k < land then "air" elseif k <= land + 1 then "dry" else ways[2]
		end
		return out
	end
	if ways then
		for k in shape do
			out[k] = if k <= school then "dry" elseif k <= school + 2 then "boat" else "dive"
		end
		return out
	end
	for k, what in shape do
		local house = what == "rescue" or HOUSE[what]
		-- where at least two houses are, so that there is a road between them
		local one = if first >= 2 then k < storm else k >= storm
		out[k] = if trip >= Plan.ALL_DEEP or house and (trip > Plan.DEEP or one) then "dive" else "boat"
	end
	return out
end
-- The lever has to be pulled on this road, so nothing else happens on it
local function levers(level: { string }, k: number): boolean
	return (level[k - 1] or "dry") ~= level[k]
end
-- Boat, roofs, dive: writes into every leg where the water changes. A leg can have two changes, `change` and `turn`.
-- From boat to roofs and back nobody pulls anything: that is only the water itself
local function flood(legs: { any }, level: { string })
	local now = "dry"
	for k, l in legs do
		local to = level[k] or "dry"
		l.water = now
		l.stop.level = to
		if now == "air" or to == "air" then
			SkyWay.road(l, now, to)
		elseif l.wave then
			-- up into the storm, and at its end down under it again
			-- on a quiet trip it is shorter, but the dive after it needs its time
			local short = l.seconds < 60
			l.seconds = if short then 66 else 75
			l.change = if now ~= "roofs" then { at = 0.02, to = "roofs" } else nil
			l.turn = { at = if short then 0.73 else 0.77, to = to }
			l.wave.from, l.wave.to = if short then 0.19 else 0.17, if short then 0.71 else 0.75
			local n = #l.wave.kids
			for i, kid in l.wave.kids do
				kid.at = math.floor((0.22 + (i - 0.5) / n * (if short then 0.48 else 0.52)) * 1000) / 1000
			end
		elseif to ~= now then
			if to == "dive" and now == "boat" then
				l.change, l.turn = { at = 0.08, to = "roofs" }, { at = 0.32, to = "dive" }
				l.seconds = 36
			elseif to == "dive" then
				l.change = { at = 0.22, to = "dive" }
				l.seconds = 28
			elseif now == "dive" then
				l.change = { at = 0.3, to = to }
				l.seconds = math.max(l.seconds, 24)
			else
				l.change = { at = 0.25, to = to }
				l.seconds = math.max(l.seconds, 16)
			end
		end
		now = to
	end
end

function Plan.make(o: Order): (any, any)
	local rng = Rng.new(o.seed * 31 + o.trip * 7919)
	local trip, players = o.trip, math.clamp(o.players, 1, 4)
	local on = o.on or Config.PART_B
	local road = o.road or "easy"
	local more = (trip - 1) // 5
	local seats = if o.parts.seats then 18 else 12
	local deep = Plan.deep(trip)
	local mixed = trip >= Plan.MIXED
	local layered = deep or mixed -- the stops of this trip do not all stand equally deep
	local boatTrip = trip >= 6 and not layered
	local river = trip % 5 == 3 and trip < 6 -- the bridge is gone (dry town)
	local turn, quiet = Course.big(trip), Course.quiet(trip)
	local big = turn ~= nil -- the big storm of a stage
	local id = 0

	-- who can ride: the kinds that are drawn
	local kinds: { [string]: boolean } = {}
	for r = 1, Plan.ROUND do
		for _, kind in Town.ROUND[r] do
			kinds[kind] = true
		end
	end
	local free: { [string]: { string } } = {} -- home -> kids that are not used yet
	for _, kid in sorted(Town.KIDS) do
		local k = Town.KIDS[kid]
		-- (a house under water is asked further down, whatever animal lives there)
		if kinds[k.kind] and Town.rides(kid, trip) and not Town.HOMES[k.home].wet then
			free[k.home] = free[k.home] or {}
			table.insert(free[k.home], kid)
		end
	end
	for _, home in sorted(free) do
		rng:shuffle(free[home])
	end
	for _ = Plan.BEDS + 1, #free.lantern do
		table.remove(free.lantern)
	end
	local function take(home: string): string?
		return table.remove(free[home] or {})
	end
	local function rider(kid: string): any
		id += 1
		local k = Town.KIDS[kid]
		return {
			id = id,
			kid = kid,
			kind = k.kind,
			look = tonumber(string.sub(kid, 5)) :: number * 7 + 3,
			home = k.home,
		}
	end
	local function honest(kid: string): any
		local r = rider(kid)
		return { rider = r, card = { id = r.id, kid = kid } }
	end

	-- The houses of today, in the order of the trip. Every trip of a stage has another shape. Every house of a trip belongs to
	-- another kind of animal, and the next trip goes to the other house of that kind: nobody sees the same door twice in a row.
	-- A kind with a single house is visited every other trip at most, half of them on the even ones and half on the odd ones
	local streets = Town.houses(kinds)
	local single = 0
	for _, kind in sorted(streets) do
		if #streets[kind] == 1 then
			single += 1
			if (trip + o.seed + single) % 2 == 0 then
				streets[kind] = nil
			end
		end
	end
	local n = if trip >= 4 then 4 else 3
	local shape: { string } = SHAPES[n][Plan.shape(o.seed, trip)]
	local today: { string } = {}
	for _, kind in rng:shuffle(sorted(streets)) do
		if #today < n then
			local l = streets[kind]
			table.insert(today, l[(trip + o.seed + #kind) % #l + 1])
		end
	end
	-- Under water some of the doors belong to families of fish. Its own generator: the other trips stay as they are
	if Plan.deep(trip) then
		local wet, doors = {}, {}
		for house, home in Town.HOMES do
			if home.wet and not home.swap then
				table.insert(wet, house)
				kinds[home.kind] = true
			end
		end
		table.sort(wet)
		local others = #wet
		local depth, h = levels(trip, shape), 0
		for i, what in shape do
			if HOUSE[what] then
				h += 1
				if depth[i] == "dive" then
					table.insert(doors, h)
				end
			end
		end
		local tide = Rng.new(o.seed * 29 + trip * 331)
		tide:shuffle(wet)
		tide:shuffle(doors)
		for i = 1, math.min(#doors, if trip == Tune.FISH_FROM then 1 else 2) do
			today[doors[i]] = wet[i]
		end
		for _, kid in sorted(Town.KIDS) do
			local k = Town.KIDS[kid]
			if table.find(today, k.home) and Town.HOMES[k.home].wet then
				free[k.home] = free[k.home] or {}
				table.insert(free[k.home], kid)
			end
		end
		for _, home in wet do
			if free[home] then
				tide:shuffle(free[home])
			end
		end
		-- The Kyutis take the place of one of these houses, as often as every fish family rides, and send no more kids than would
		-- have ridden from there. So no trip has more fish than without them, and the rest of the trip stays as it was
		local swap = Rng.new(o.seed * 41 + trip * 173)
		local here = {}
		for door, home in today do
			if Town.HOMES[home].wet then
				table.insert(here, door)
			end
		end
		if #here > 0 and swap:chance(#here / (others + 1)) then
			local door = swap:pick(here)
			local new, kids = "fam_16", {}
			-- Nika and Lana come as two. `take` begins at the end, so Nika is asked before Lana: Lana never rides without her,
			-- and there is always a fish on board
			local others_ = swap:shuffle({ "kid_54", "kid_55" })
			local places = #free[today[door]]
			if places >= 3 then
				kids = { "kid_56", "kid_53" }
				table.insert(kids, if swap:chance(0.5) then 1 else 3, others_[1])
			elseif places == 2 and swap:chance(0.5) then
				kids = { "kid_56", "kid_53" }
			else
				kids = { others_[1], others_[2] }
				while #kids > places do
					table.remove(kids)
				end
			end
			free[today[door]], free[new] = nil, kids
			kinds[Town.HOMES[new].kind] = true
			today[door] = new
		end
	end
	-- what still lies ahead when the bus has left the stop number k
	local function ahead(k: number): { string }
		local l, h = {}, 0
		for i, what in shape do
			if HOUSE[what] then
				h += 1
				if i > k then
					table.insert(l, today[h])
				end
			end
		end
		return l
	end
	-- how many get off at each door. Lantern House is for whoever lives there, never for the rest
	local load: { [string]: number } = {}
	local function send(home: string, most: number): string?
		if (load[home] or 0) >= most then
			return nil
		end
		local kid = take(home)
		if kid then
			load[home] = (load[home] or 0) + 1
		end
		return kid
	end
	-- somebody for one of these houses, else somebody from Lantern House
	local function anybody(houses: { string }): string?
		if not rng:chance(0.22) then
			for _, home in rng:shuffle(table.clone(houses)) do
				local kid = send(home, Plan.MOST)
				if kid then
					return kid
				end
			end
		end
		-- never more beds there than all the houses together have
		local others = 0
		for home, k in load do
			others += if home == "lantern" then 0 else k
		end
		return send("lantern", others)
	end

	-- the owner of the fake card waits at the rescue stop. It lives at the last house after that, or at Lantern House
	local after = ahead(table.find(shape, "rescue") :: number)
	local real = (#after > 0 and send(after[#after], Plan.MOST)) or send("lantern", 99) :: string
	-- the shelter: two from Lantern House who are always there
	local shelter = {} :: { any }
	if shape[1] == "shelter" then
		for _ = 1, 2 do
			local kid = send("lantern", 99)
			if kid then
				table.insert(shelter, honest(kid))
			end
		end
	end
	-- School: first one for every house, then its brothers and sisters. The house at the end of the storm gets the rest of its
	-- family from the storm
	local school = {} :: { any }
	local count = math.min(SCHOOL[players] + more, seats - 5) - #shelter
	local storm = ahead((table.find(shape, "wave") :: number) - 1)
	local function pupil(kid: string?): boolean
		if kid then
			table.insert(school, honest(kid))
		end
		return kid ~= nil
	end
	for i = 1, n do
		if #school < count and today[i] ~= storm[1] then
			pupil(send(today[i], 1))
		end
	end
	local size: { [string]: number } = {}
	for _, home in today do
		size[home] = if home == storm[1] then 1 else rng:pick({ 1, 2, 2, 3 })
	end
	-- one pair at least gets off together, at one of the houses before the storm
	local pair = rng:int(1, n - #storm)
	size[today[pair]] = math.max(size[today[pair]], 2)
	if #school < count then
		pupil(send(today[pair], 2))
	end
	if #shelter == 0 and #school < count then
		pupil(send("lantern", 99))
	end
	for _, home in rng:shuffle(table.clone(today)) do
		for _ = 1, size[home] do
			if #school < count then
				pupil(send(home, size[home]))
			end
		end
	end
	for _ = #school + 1, count do
		pupil(anybody(today))
	end
	-- A friend: lives with a family of another kind, gets off together with one of them. Never on the first trip
	if trip > 1 and rng:chance(0.3) then
		local hosts = {}
		for _, w in school do
			local home = w.rider.home
			if home ~= "lantern" and load[home] < Plan.MOST then
				table.insert(hosts, home)
			end
		end
		local host = #hosts > 0 and rng:pick(hosts)
		for i, w in school do
			local old = w.rider.home
			if host and old ~= host and (old == "lantern" or load[old] > 1) then
				load[old] -= 1
				load[host] += 1
				w.rider.home, w.card.home = host, host
				school[i] = w
				break
			end
		end
	end
	rng:shuffle(school)
	-- One of them is in a costume (docs/wear.md, part 3). It gets off at a house, so it has at least one whole road before that.
	-- Its luck has a generator of its own: with the piece switched off everything else stays as it is
	local thief: any = nil
	local luck = Rng.new(o.seed * 17 + trip * 557)
	if on.thief and (trip == Tune.THIEF_FROM or trip > Tune.THIEF_FROM and luck:chance(Tune.THIEF)) then
		local from = table.find(shape, "school") :: number
		local best, far = nil :: any, 0
		for _, w in school do
			local k = #shape
			local h = 0
			for i, what in shape do
				if HOUSE[what] then
					h += 1
					if today[h] == w.rider.home then
						k = i
					end
				end
			end
			-- not at once, and not only at the very end
			local score = if k > from + 1 and k < #shape then 3 elseif k == #shape then 1 else 2
			if score > far then
				best, far = w.rider, score
				thief = { rider = w.rider.id, leg = from + 1 }
			end
		end
		if best then
			best.costume = if trip == Tune.THIEF_FROM
				then "ghost"
				else luck:pick({ "ghost", "pumpkin", "robot", "bus" })
			if trip < Tune.HONEST_FROM or not luck:chance(Tune.HONEST) then
				thief.what = luck:pick({ "lamp", "mug", "blankets" })
			end
		end
	end
	-- nobody of a kind that is honest today, also when the dice above never found another one
	local function plain(r: any): any
		for _, w in if Tells.mayBeFake(r.kind, trip, r.home) then {} else school do
			if Tells.mayBeFake(w.rider.kind, trip, w.rider.home) and not w.rider.costume then
				return w.rider
			end
		end
		return r
	end
	-- the alien with a card, never the first in the line
	local aliens = {}
	local mask = rng:pick(school).rider
	for _ = 1, 9 do
		if
			not mask.costume
			and mask.home == Town.KIDS[mask.kid].home
			and Tells.mayBeFake(mask.kind, trip, mask.home)
		then
			break
		end
		mask = rng:pick(school).rider
	end
	mask = plain(mask)
	id += 1
	local other = Town.KIDS[mask.kid]
	local lines = { "a_crd_01", "a_crd_02", "a_crd_03", "a_crd_04", "a_crd_05", "a_crd_06" }
	local easy = trip <= 3
	table.insert(school, rng:int(2, math.min(4, #school + 1)), {
		rider = { id = id, kid = mask.kid, kind = other.kind, look = mask.look, home = mask.home },
		card = {
			id = id,
			kid = real,
			line = if easy or rng:chance(0.35) then rng:pick(lines) else nil,
			alive = if easy then 1.5 else math.min(1.5 + trip * 0.25, 4),
		},
	})
	local first = if rng:chance(0.5) then "copy" else "thing"
	table.insert(aliens, {
		rider = id,
		leg = table.find(shape, "school") :: number,
		real = real,
		turns = if first == "copy" then { "copy", "thing" } else { "thing", "copy" },
	})

	-- ------------------------------------------------------------ the legs
	local legs = {}
	local function stop(kind: string, place: string, seconds: number, waiting: { any }?, home: string?): any
		return {
			kind = kind,
			place = place,
			home = home,
			seed = rng:int(1, 9999),
			level = "dry",
			seconds = seconds,
			waiting = waiting or {},
		}
	end
	local function house(home: string): any
		return stop("home", Town.HOMES[home].place, 16, nil, home)
	end
	local bumps = math.min(1 + trip // 3, 4)
	-- What happens on which road. Two in a row are never of the same kind, and two empty ones never follow each other
	local level = if layered then levels(trip, shape) else {}
	local events: { string } = {}
	-- (nothing lies on the road when he inspects the bus: he needs two roads for himself)
	local lies = if turn == "boss" then 0 elseif trip >= 7 and not quiet then 2 else 1
	for _ = 1, lies + (if road == "pay" and trip < 7 then 1 else 0) do
		table.insert(events, "trouble")
	end
	local strange = dangers(trip, o.seed, road)
	if deep then
		local free_ = 0
		for k, what in shape do
			free_ += if what ~= "wave" and level[k - 1] == "dive" and not levers(level, k) then 1 else 0
		end
		if free_ < 3 then
			strange[2] = nil -- two roads in a row would both be strange
		end
	end
	for _ = 1, #strange do
		table.insert(events, "danger")
	end
	if river then
		table.insert(events, "river")
	end
	local places = {} -- the roads that are free for something
	for k, what in shape do
		if k > 1 and what ~= "wave" and what ~= "near" and not (layered and levers(level, k)) then
			table.insert(places, k)
		end
	end
	while #events > #places do
		table.remove(events, 1) -- the second trouble first
	end
	while #events < #places do
		table.insert(events, "talk")
	end
	local function clashes(): number
		local at, bad = {}, 0
		for k = 2, if layered then #shape else 0 do
			at[k] = if shape[k] ~= "wave" and levers(level, k) then "lever" else shape[k]
		end
		for i, k in places do
			at[k] = events[i]
		end
		for k = 2, #shape do
			local here, last = at[k] or shape[k], at[k - 1] or (if k == 2 then "" else shape[k - 1])
			bad += if here == last then 1 else 0
			-- the first road after the shelter: two kids on board, nothing frightening yet
			bad += if k == 2 and shape[1] == "shelter" and here == "danger" then 1 else 0
			-- the river needs a road of its own length, and the card in it needs time
			bad += if here == "danger" and last == "river" then 0.5 else 0
			-- what lives in the deep does not come up
			bad += if deep and here == "danger" and level[k - 1] ~= "dive" then 3 else 0
		end
		return bad
	end
	local best, least = table.clone(events), math.huge
	for _ = 1, 30 do
		rng:shuffle(events)
		local bad = clashes()
		if bad < least then
			best, least = table.clone(events), bad
		end
		if bad == 0 then
			break
		end
	end
	local at = {}
	for i, k in places do
		at[k] = best[i]
	end
	for _, k in places do
		-- down there only few roads are free, sometimes just two in a row: never two dangers without a rest
		if deep and at[k] == "danger" and at[k - 1] == "danger" then
			at[k] = "talk"
		end
	end

	local troubles = { "tree", "mud" }
	local nth = trip -- the tree comes first, on trip 2
	local h = 0
	for k, what in shape do
		local kind = at[k] or (if k == 1 then "start" elseif SECONDS[what] then what else "talk") -- "talk": the lever is enough
		local l: any = {
			land = "HILL",
			seed = rng:int(1, 9999),
			seconds = SECONDS[kind],
			water = "dry",
			bumps = {},
			stop = nil,
		}
		table.insert(legs, l)
		for i = 1, if kind == "start" or kind == "river" or kind == "wave" then 0 elseif kind == "near" then 1 else bumps do
			-- never under the wheels right after a stop or in front of one
			local where = 0.15 + (i - 0.5) / (if kind == "near" then 1 else bumps) * 0.7 + rng:next() * 0.1 / bumps
			table.insert(l.bumps, { at = where, x = math.floor((rng:next() * 1.6 - 0.8) * 10 + 0.5) / 10 })
		end
		if kind == "trouble" then
			l.trouble = { id = troubles[nth % 2 + 1], at = 0.45, seed = rng:int(1, 9999) }
			nth += 1
		elseif kind == "danger" then
			-- the sign comes 10 s after the stop, the thing itself at 15 s, and it is over before anybody gets up for the next one
			local name = table.remove(strange, 1) :: string
			l.danger = { id = name, at = 0.3 + rng:next() * 0.05, seed = rng:int(1, 9999) }
			l.land = "LOW" -- what is strange happens on the wrong side of town (docs/worlds.md)
			if name == "hitchhiker" then
				l.danger.kid = school[1].rider.kid
			end
		elseif kind == "river" then
			l.land = "RIVER"
			l.change = { at = 0.3, to = "boat" }
		end
		if what == "shelter" then
			l.stop = stop("shelter", "plc_02", 22, shelter)
		elseif what == "school" then
			l.stop = stop("school", "plc_01", 34, school)
		elseif what == "home" or what == "near" then
			h += 1
			l.stop = house(today[h])
		elseif what == "rescue" then
			l.stop = stop("rescue", Town.HOMES[Town.KIDS[real].home].place, 12, { honest(real) })
			l.stop.card = real
			if turn == "nine" then
				-- bus nine has broken down here, and everybody on it comes over to us
				l.stop.nine, l.stop.seconds = true, 30
				local houses = ahead(k)
				for _ = 1, NINE[players] do
					local kid = anybody(houses)
					if kid then
						table.insert(l.stop.waiting, honest(kid))
					end
				end
			end
		elseif what == "lantern" then
			l.stop = stop("lantern", "plc_03", 22)
		else
			h += 1
			l.seconds = if big then 75 elseif quiet and trip > 20 then 45 else 60
			l.stop = house(today[h])
			-- the storm wave. There is always a free seat left, also for the kid of the rescue, before or after
			local onboard = #shelter + #school + 1
			for _, w in school do
				if table.find(today, w.rider.home) and not table.find(ahead(k - 1), w.rider.home) then
					onboard -= 1
				end
			end
			local want = math.min(
				WAVE[players] + more + (if big then 1 elseif quiet and trip > 20 then -1 else 0),
				seats - 1 - onboard
			)
			local kids = {}
			for i = 1, math.max(want, 2) - 1 do
				local kid = (if i <= 2 then send(today[h], Plan.MOST) else nil) or anybody(storm)
				if kid then
					table.insert(kids, honest(kid))
				end
			end
			-- the second alien: a copy of somebody who is on board already
			local copy = rng:pick(school).rider
			for _ = 1, 10 do
				local gone = table.find(today, copy.home) and not table.find(ahead(k - 1), copy.home)
				local lives = copy.home == Town.KIDS[copy.kid].home
				local may = Tells.mayBeFake(copy.kind, trip, copy.home)
				if not gone and lives and may and not copy.costume and copy.id ~= aliens[1].rider then
					break
				end
				copy = rng:pick(school).rider
			end
			copy = plain(copy)
			id += 1
			table.insert(kids, rng:int(math.min(2, #kids + 1), #kids + 1), {
				rider = { id = id, kid = copy.kid, kind = copy.kind, look = copy.look, home = copy.home },
				card = { id = id, kid = copy.kid },
			})
			table.insert(aliens, { rider = id, leg = k, turns = { "thing", "copy" } })
			local list = {}
			for i, w in kids do
				table.insert(list, { at = math.floor((0.16 + (i - 0.5) / #kids * 0.72) * 1000) / 1000, wait = w })
			end
			l.wave = { from = 0.08, to = 0.9, kids = list }
			l.bridge = true
		end
	end
	table.insert(legs, {
		land = "HILL",
		seed = rng:int(1, 9999),
		seconds = SECONDS.start,
		water = if boatTrip then "boat" else "dry",
		change = (if boatTrip then { at = 0.72, to = "dry" } else nil) :: any,
		bumps = {},
		stop = stop("workshop", "plc_04", 60),
	})
	if layered then
		flood(legs, level)
	elseif boatTrip then
		-- Flooded town (Trip 6+): deploy floats leaving the workshop, float through stops, fold back returning.
		legs[1].change = { at = 0.25, to = "boat" }
		legs[1].stop.level = "boat"
		for i = 2, #legs - 1 do
			legs[i].water = "boat"
			legs[i].stop.level = "boat"
		end
	end
	-- who takes the road that pays more stays there a little longer, but never in the storm or on the river
	if road == "pay" then
		for i = #legs - 1, 2, -1 do
			local a, b = legs[i - 1], legs[i]
			if a.danger and not b.danger and b.land == "HILL" and not b.wave and b.stop.kind ~= "workshop" then
				b.land = "LOW"
			end
		end
	end

	local made = {
		seed = o.seed,
		trip = trip,
		players = players,
		flood = (trip - 1) % 5 / 4,
		big = turn,
		quiet = quiet or nil,
		road = road,
		legs = legs,
	}
	if SkyWay.covers(trip) then
		SkyWay.lift(made)
	end
	if turn == "nine" then
		Twists.fit(made, seats)
	end
	local plan, secret = Twists.apply(
		made,
		{ aliens = aliens, thief = thief },
		o,
		{ Rng = Rng, seats = seats, off = on.twists == false }
	)
	Papers.deal(plan, secret)
	return plan, secret
end

return Plan
