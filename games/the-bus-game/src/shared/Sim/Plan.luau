--!strict
--[[ Plan: makes the plan of one trip (TripTypes.Plan) and what only the server knows (Secret). The same order gives the same
plan. Trip 1 of a crew in which somebody is new is written by hand in Sample. No Roblox globals.
  Plan.make({ seed, trip, players, parts, road, twist? }) -> plan, secret ]]
local Config = require("../Config")
local Rng = require("./Rng")
local Town = require("../Town")
local Tune = require("./Tune")

local Plan = {}

export type Order = {
	seed: number,
	trip: number,
	players: number,
	parts: { [string]: any },
	road: ("easy" | "pay")?,
	twist: string?,
	on: { [string]: boolean }?, -- Config.PART_B
}

-- How far this game is built (docs/contract.md, "Rounds"). In round 1 the trips after the fifth are made of the dry town
Plan.ROUND = 1
Plan.STAGE = 5 -- trips

local SCHOOL = { 5, 6, 8, 9 }
local WAVE = { 3, 4, 5, 6 }
local HOMES = { { "fam_01", "fam_02", "fam_09" } }
local NEW: { [number]: { id: string, from: number } } = {
	{ id = "hitchhiker", from = 2 },
	{ id = "tapper", from = 4 },
	{ id = "fire", from = 5 },
}

-- Seconds of a road at full speed, by what happens on it
local SECONDS: { [string]: number } = { start = 11, talk = 24, trouble = 30, danger = 32, river = 50, wave = 60 }
-- The order of the stops, for two and for three houses. "wave" is a house at the end of the storm. Each of the five trips of a
-- stage gets another one. Alien and card always get on before the rescue
local SHAPES: { [number]: { { string } } } = {
	[2] = {
		{ "school", "home", "rescue", "wave", "lantern" },
		{ "school", "rescue", "home", "wave", "lantern" },
		{ "shelter", "school", "home", "rescue", "wave", "lantern" },
		{ "school", "home", "wave", "rescue", "lantern" },
		{ "shelter", "school", "rescue", "home", "wave", "lantern" },
	},
	[3] = {
		{ "school", "home", "home", "rescue", "wave", "lantern" },
		{ "school", "rescue", "home", "home", "wave", "lantern" },
		{ "school", "home", "wave", "rescue", "home", "lantern" },
		{ "school", "home", "rescue", "home", "wave", "lantern" },
		{ "shelter", "school", "home", "rescue", "home", "wave", "lantern" },
	},
}

-- which of the five shapes a trip has: a shuffled deck for every stage
function Plan.shape(seed: number, trip: number): number
	local deck = Rng.new(seed * 131 + Plan.stage(trip) * 17):shuffle({ 1, 2, 3, 4, 5 })
	return deck[(trip - 1) % Plan.STAGE + 1]
end

function Plan.stage(trip: number): number
	return (trip - 1) // Plan.STAGE + 1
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
	for i = 1, #known do
		if #list < most then
			table.insert(list, known[(trip + seed + i) % #known + 1])
		end
	end
	return list
end

function Plan.make(o: Order): (any, any)
	local rng = Rng.new(o.seed * 31 + o.trip * 7919)
	local trip, players = o.trip, math.clamp(o.players, 1, 4)
	local on = o.on or Config.PART_B
	local road = o.road or "easy"
	local more = (trip - 1) // 5
	local seats = if o.parts.seats then 18 else 12
	local boatTrip = trip >= 6
	local river = trip % 5 == 3 and not boatTrip -- the bridge is gone (dry town)
	local big = trip % 5 == 0 -- the big storm of a stage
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
		if kinds[k.kind] then
			free[k.home] = free[k.home] or {}
			table.insert(free[k.home], kid)
		end
	end
	for _, home in sorted(free) do
		rng:shuffle(free[home])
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

	-- the houses of today, and in which order the trip goes. Every trip of a stage has another shape
	local homes = rng:shuffle(table.clone(HOMES[1]))
	local n = if trip >= 4 then 3 else 2
	local shape: { string } = SHAPES[n][Plan.shape(o.seed, trip)]
	local today = {} -- in the order of the trip
	for i = 1, n do
		today[i] = homes[i]
	end
	-- what still lies ahead when the bus has left the stop number k
	local function ahead(k: number): { string }
		local l, h = {}, 0
		for i, what in shape do
			if what == "home" or what == "wave" then
				h += 1
				if i > k then
					table.insert(l, today[h])
				end
			end
		end
		return l
	end
	local others = {} :: { string }
	table.insert(others, "lantern")
	for _, home in sorted(free) do
		if not table.find(others, home) and not table.find(today, home) then
			table.insert(others, home)
		end
	end
	local function anybody(): string?
		for _ = 1, 12 do
			local home = if rng:chance(0.55) then "lantern" else rng:pick(others)
			local kid = take(home)
			if kid then
				return kid
			end
		end
		for _, home in sorted(free) do
			local kid = take(home)
			if kid then
				return kid
			end
		end
		return nil
	end

	-- the owner of the fake card waits at the rescue stop. It lives at the last house after that, or at Lantern House
	local after = ahead(table.find(shape, "rescue") :: number)
	local real = (#after > 0 and take(after[#after])) or take("lantern") :: string
	-- the shelter: two from Lantern House who are always there
	local shelter = {} :: { any }
	if shape[1] == "shelter" then
		for _ = 1, 2 do
			local kid = take("lantern")
			if kid then
				table.insert(shelter, honest(kid))
			end
		end
	end
	-- school: a few for every house, the others sleep at Lantern House
	local school = {} :: { any }
	local count = math.min(SCHOOL[players] + more, seats - 5) - #shelter
	for i, home in today do
		local want = if i == 1 then (if count > 6 then 3 else 2) else (if players >= 3 and i == n then 1 else 2)
		if i == n and n > 2 then
			want = 1
		end
		for _ = 1, want do
			if #school < count - (if i < n then 1 else 0) then
				local kid = take(home)
				if kid then
					table.insert(school, honest(kid))
				end
			end
		end
	end
	-- never a stop full of ducklings: is there one of this kind already, a rarer kind goes instead.
	-- No random number is drawn here, so the rest of the trip stays what it was
	local function rarer(kid: string): string
		local seen: { [string]: number } = {}
		for _, w in school do
			seen[w.rider.kind] = (seen[w.rider.kind] or 0) + 1
		end
		local mine = Town.KIDS[kid]
		local low, from, at = seen[mine.kind] or 0, nil :: string?, 0
		for _, home in sorted(free) do
			-- whoever would sleep at Lantern House is only changed for another one from there
			if (home == "lantern") == (mine.home == "lantern") then
				for i = #free[home], 1, -1 do
					local k = seen[Town.KIDS[free[home][i]].kind] or 0
					if k < low then
						low, from, at = k, home, i
					end
				end
			end
		end
		if not from then
			return kid
		end
		local new = table.remove(free[from], at) :: string
		table.insert(free[mine.home], kid)
		return new
	end
	while #school < count do
		local kid = anybody()
		if not kid then
			break
		end
		table.insert(school, honest(rarer(kid)))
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
				if what == "home" or what == "wave" then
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
	-- the alien with a card, never the first in the line
	local aliens = {}
	local mask = rng:pick(school).rider
	for _ = 1, 9 do
		if not mask.costume then
			break
		end
		mask = rng:pick(school).rider
	end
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
		return stop("home", Town.HOMES[home].place, 18, nil, home)
	end
	local bumps = math.min(1 + trip // 3, 4)
	-- What happens on which road. Two in a row are never of the same kind, and two empty ones never follow each other
	local events: { string } = {}
	for _ = 1, 1 + (if trip >= 7 then 1 else 0) + (if road == "pay" and trip < 7 then 1 else 0) do
		table.insert(events, "trouble")
	end
	local strange = dangers(trip, o.seed, road)
	for _ = 1, #strange do
		table.insert(events, "danger")
	end
	if river then
		table.insert(events, "river")
	end
	local places = {} -- the roads that are free for something
	for k, what in shape do
		if k > 1 and what ~= "wave" then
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
		for i, k in places do
			at[k] = events[i]
		end
		for k = 2, #shape do
			local here, last = at[k] or "wave", at[k - 1] or (if k == 2 then "" else "wave")
			bad += if here == last then 1 else 0
			-- the first road after the shelter: two kids on board, nothing frightening yet
			bad += if k == 2 and shape[1] == "shelter" and here == "danger" then 1 else 0
			-- the river needs a road of its own length, and the card in it needs time
			bad += if here == "danger" and last == "river" then 0.5 else 0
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

	local troubles = { "tree", "mud" }
	local nth = trip -- the tree comes first, on trip 2
	local h = 0
	for k, what in shape do
		local kind = at[k] or (if what == "wave" then "wave" else "start")
		local l: any = {
			land = "HILL",
			seed = rng:int(1, 9999),
			seconds = SECONDS[kind],
			water = "dry",
			bumps = {},
			stop = nil,
		}
		table.insert(legs, l)
		for i = 1, if kind == "start" or kind == "river" or kind == "wave" then 0 else bumps do
			-- never under the wheels right after a stop or in front of one
			local where = 0.15 + (i - 0.5) / bumps * 0.7 + rng:next() * 0.1 / bumps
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
		elseif what == "home" then
			h += 1
			l.stop = house(today[h])
		elseif what == "rescue" then
			l.stop = stop("rescue", Town.HOMES[Town.KIDS[real].home].place, 12, { honest(real) })
			l.stop.card = real
		elseif what == "lantern" then
			l.stop = stop("lantern", "plc_03", 22)
		else
			h += 1
			l.seconds = if big then 75 else 60
			l.stop = house(today[h])
			-- the storm wave. There is always a free seat left, also for the kid of the rescue, before or after
			local onboard = #shelter + #school + 1
			for _, w in school do
				if table.find(today, w.rider.home) and not table.find(ahead(k - 1), w.rider.home) then
					onboard -= 1
				end
			end
			local want = math.min(WAVE[players] + more + (if big then 1 else 0), seats - 1 - onboard)
			local kids = {}
			for i = 1, math.max(want, 2) - 1 do
				local kid = if i <= 2 then take(today[h]) or anybody() else anybody()
				if kid then
					table.insert(kids, honest(kid))
				end
			end
			-- the second alien: a copy of somebody who is on board already
			local copy = rng:pick(school).rider
			for _ = 1, 10 do
				local gone = table.find(today, copy.home) and not table.find(ahead(k - 1), copy.home)
				if not gone and not copy.costume and copy.id ~= aliens[1].rider then
					break
				end
				copy = rng:pick(school).rider
			end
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
	if boatTrip then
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

	return {
		seed = o.seed,
		trip = trip,
		players = players,
		flood = (trip - 1) % 5 / 4,
		twist = o.twist,
		road = road,
		legs = legs,
	}, { aliens = aliens, thief = thief }
end

return Plan
