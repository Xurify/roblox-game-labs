--!strict
--[[ Plan: makes the plan of one trip (TripTypes.Plan) and what only the server knows (Secret). The same order gives the same
plan. Trip 1 of a crew in which somebody is new is written by hand in Sample. No Roblox globals.
  Plan.make({ seed, trip, players, parts, road, twist? }) -> plan, secret ]]
local Rng = require("./Rng")
local Town = require("../Town")

local Plan = {}

export type Order = {
	seed: number,
	trip: number,
	players: number,
	parts: { [string]: any },
	road: ("easy" | "pay")?,
	twist: string?,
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
	local road = o.road or "easy"
	local more = (trip - 1) // 5
	local seats = if o.parts.seats then 18 else 12
	local river = trip % 5 == 3 -- the bridge is gone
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

	-- the houses of today
	local homes = rng:shuffle(table.clone(HOMES[1]))
	local n = if trip >= 4 then 3 else 2
	local today = {}
	for i = 1, n do
		today[i] = homes[i]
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

	-- the owner of the fake card waits at the rescue stop. It lives at the last house, or at Lantern House
	local real = take(today[n]) or take("lantern") :: string
	-- school: a few for every house, the others sleep at Lantern House
	local school = {}
	local count = math.min(SCHOOL[players] + more, seats - 5)
	for i, home in today do
		local want = if i == 1 then (if players >= 2 then 3 else 2) else (if players >= 3 and i == n then 1 else 2)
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
	while #school < count do
		local kid = anybody()
		if not kid then
			break
		end
		table.insert(school, honest(kid))
	end
	rng:shuffle(school)
	-- the alien with a card, never the first in the line
	local aliens = {}
	local mask = rng:pick(school).rider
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
		leg = 1,
		real = real,
		turns = if first == "copy" then { "copy", "thing" } else { "thing", "copy" },
	})

	-- ------------------------------------------------------------ the legs
	local legs = {}
	local function leg(seconds: number, bumps: number): any
		local l = {
			land = "HILL",
			seed = rng:int(1, 9999),
			seconds = seconds,
			water = "dry",
			bumps = {},
			stop = nil :: any,
		}
		for i = 1, bumps do
			-- never under the wheels right after a stop or in front of one
			local at = 0.15 + (i - 0.5) / bumps * 0.7 + rng:next() * 0.1 / bumps
			table.insert(l.bumps, { at = at, x = math.floor((rng:next() * 1.6 - 0.8) * 10 + 0.5) / 10 })
		end
		table.insert(legs, l)
		return l
	end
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
	local list = dangers(trip, o.seed, road)
	local function danger(l: any)
		local name = table.remove(list, 1)
		if name then
			-- the sign comes 10 s after the stop, the thing itself at 15 s, and it is over before anybody gets up for the next one
			l.seconds = 32
			l.danger = { id = name, at = 0.3 + rng:next() * 0.05, seed = rng:int(1, 9999) }
			l.land = "LOW" -- what is strange happens on the wrong side of town (docs/worlds.md)
			if name == "hitchhiker" then
				l.danger.kid = school[1].rider.kid
			end
		end
	end
	local troubles = { "tree", "mud" }
	local l = leg(11, 0) -- nobody is on board yet: just long enough to look at the hill
	l.stop = stop("school", "plc_01", 34, school)
	l = leg(30, bumps)
	l.trouble = { id = troubles[(trip + 1) % 2 + 1], at = 0.45, seed = rng:int(1, 9999) }
	l.stop = house(today[1])
	if n > 2 then
		l = leg(22, bumps)
		danger(l)
		l.stop = house(today[2])
	end
	l = leg(if river then 50 else 30, if river then 0 else bumps)
	if river then
		l.land = "RIVER"
		l.change = { at = 0.3, to = "boat" }
	elseif n == 2 then
		danger(l)
	elseif trip >= 7 then
		-- never two uneasy legs in a row: after the wrong side of town only work, and the hill
		l.trouble = { id = troubles[trip % 2 + 1], at = 0.4, seed = rng:int(1, 9999) }
	end
	l.stop = stop("rescue", Town.HOMES[Town.KIDS[real].home].place, 12, { honest(real) })
	l.stop.card = real

	-- the storm wave. There is always a free seat left
	local onboard = #school + 1
	for _, w in school do
		for i = 1, n - 1 do
			if w.rider.home == today[i] then
				onboard -= 1
				break
			end
		end
	end
	local want = math.min(WAVE[players] + more + (if big then 1 else 0), seats - 1 - onboard)
	local kids = {}
	local wave = leg(if big then 75 else 60, 1)
	wave.bumps = {}
	for i = 1, math.max(want, 2) - 1 do
		local kid = if i <= 2 then take(today[n]) or anybody() else anybody()
		if kid then
			table.insert(kids, honest(kid))
		end
	end
	-- the second alien: a copy of somebody who is on board already
	local twin = rng:pick(school).rider
	for _ = 1, 10 do
		if twin.home ~= today[1] and (n < 3 or twin.home ~= today[2]) and twin.id ~= id then
			break
		end
		twin = rng:pick(school).rider
	end
	id += 1
	table.insert(kids, rng:int(math.min(2, #kids + 1), #kids + 1), {
		rider = { id = id, kid = twin.kid, kind = twin.kind, look = twin.look, home = twin.home },
		card = { id = id, kid = twin.kid },
	})
	table.insert(aliens, { rider = id, leg = #legs, turns = { "thing", "copy" } })
	local list2 = {}
	for i, w in kids do
		table.insert(list2, { at = math.floor((0.16 + (i - 0.5) / #kids * 0.72) * 1000) / 1000, wait = w })
	end
	wave.wave = { from = 0.08, to = 0.9, kids = list2 }
	wave.bridge = true
	wave.stop = house(today[n])

	l = leg(22, bumps)
	if #list > 0 then
		danger(l)
	elseif road == "pay" then
		l.trouble = { id = troubles[trip % 2 + 1], at = 0.4, seed = rng:int(1, 9999) }
	end
	l.stop = stop("lantern", "plc_03", 22)
	l = leg(10, 0)
	l.stop = stop("workshop", "plc_04", 60)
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
	}, { aliens = aliens }
end

return Plan
