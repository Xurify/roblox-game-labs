--!strict
--[[ Ride: one whole night as pure rules. The server drives it with real players, the tests with simulated ones.
No Roblox globals. Time is seconds since the night began; one step may be at most 0.25 s.

  Ride.new(setup) -> Night
  Ride.step(night, dt, input) -> { News }          moves everything, says what happened
  Ride.go(night)                                   drives off (depot, stop, or after putting somebody off)
  Ride.board(night, guest) -> Rider?               a passenger won at a stop sits down
  Ride.give(night, id, item) -> News?              somebody hands a passenger something
  Ride.cord(night) -> boolean                      brakes, or drives on when it already stands
  Ride.off(night, id) -> News?                     after the cord: this one gets off
  Ride.choose(night, "next" | "depot")             at the fork
  Ride.pay(night, rider) -> number

Phases: "depot" (before the start) "road" "fork" "stop" "cord" (standing on the road, door open) "home" "lost" ]]
local Rng = require("./Rng")

local Ride = {}

export type Item = "blanket" | "tea" | "lamp"
export type Want = "cold" | "thirst" | "dark"
Ride.BRINGS = { cold = "blanket", thirst = "tea", dark = "lamp" } :: { [string]: Item }
local WANTS: { Want } = { "cold", "thirst", "dark" }

-- ---------------------------------------------------------------- numbers
Ride.HOLD = 12 -- seconds the bus holds its lane alone
Ride.HOLD_WARN = 3 -- the wheel starts to rattle this long before the end
Ride.TAKE = 0.8 -- so long somebody has to steer before the bus holds its lane again
Ride.STEER = 0.95 -- lane halves a second
Ride.EDGE = 1 -- off the road from here on
Ride.OFF = 1.4 -- it never gets farther out
Ride.BUMP = 1.1 -- seconds between bumps beside the road
Ride.BUMP_MOOD = 0.06
Ride.SPEED = 46 -- studs a second, for the landscape

Ride.FIRST_LEG = 12
Ride.LEG = 52 -- from a stop to the fork
Ride.LAST = 9 -- from the fork to the next stop or the depot
Ride.FORK_WAIT = 25 -- then it drives to the depot by itself
Ride.CORD_WAIT = 18
Ride.WALK_OFF = 7.5 -- the one you chose walks past you, out, and unfolds on the step. Nobody else can be chosen meanwhile

Ride.PAY = { 5, 8, 12, 18, 25 } -- for a passenger from stop 1, 2, ...
Ride.SEATS = 8 -- real passengers at most, two seats stay for the others
Ride.STOPS = 5 -- the seats are shared out over so many stops
Ride.PATIENCE = 24 -- seconds until a want is given up
Ride.GRACE = 6 -- ignoring somebody is free for so long
Ride.SULK = 0.02 -- mood a second after that
Ride.JOY = 0.34 -- mood for being looked after
Ride.WANT_EVERY = 9 -- seconds between two new wants, alone
Ride.WANT_FRIENDS = 0.55 -- each friend makes them come this much more often

-- the wrong one, by how many stops are behind you
Ride.PACE = { 21, 17, 13, 11, 9.5 } -- seconds between two moves while nobody looks
Ride.SLOW = { 1.5, 2.5, 4, 5, 6 } -- seconds until the cup empties, the blanket breathes, they lean to the lamp
Ride.QUIET = 0.7 -- nobody may have looked for so long. With friends the moments are shorter, so it is quicker
Ride.QUIET_GRAB = 1.5
Ride.BOLD = 0.14 -- each friend makes it move this much sooner
Ride.GRAB = 0.7 -- in row 1 it needs only this part of the pace
Ride.BLINK = { 0, 0, 22, 17, 14 } -- the light goes out for a moment this often. Then nobody sees anything. 0 = never
Ride.BLINK_FRIENDS = 0.4 -- a full bus is harder on the old wires: so much more often for each friend
Ride.GRAB_LEAST = 5 -- seconds in row 1 before it can take the wheel
Ride.LATE = 0.12 -- friends test faster, so it asks this much later for each of them
Ride.TWO_FROM = 4 -- stops
Ride.ASK = { 5, 8, 12, 14, 15 } -- seconds after it sat down it asks for its first thing

export type Guest = { kind: string, seed: number, version: number }
export type Setup = {
	seed: number,
	night: number, -- 1 = the very first: always the same, two stops, no fork before the second
	players: number,
	heater: boolean?, -- things in the bus make them ask a little less often
	radio: boolean?,
	stops: { { id: string, leg: string } }, -- in which order they come, as many as there could be
}
export type Rider = {
	id: number,
	kind: string,
	seed: number,
	version: number,
	row: number,
	side: "L" | "R",
	stop: number, -- got on here
	mood: number, -- 0 to 1
	want: Want?,
	since: number, -- when the want began
	has: Item?,
	last: number, -- last time they wanted something
	cared: number,
	-- only the wrong one uses these
	wrong: boolean,
	timer: number,
	quiet: number,
	steps: number,
	asked: number,
	ask: number, -- it wants its first thing at this time
}
export type Night = {
	setup: Setup,
	rng: any,
	t: number,
	phase: string,
	players: number,
	stops: number, -- how many stops you have been to
	stopId: string?,
	legKind: string,
	legSeed: number,
	length: number, -- of this leg, in seconds of normal driving
	dist: number,
	speed: number, -- 0 to 1
	ending: string, -- what comes at the end of the leg: "stop", "fork", "depot"
	x: number, -- place in the lane, -1 and 1 are the edges
	hold: number,
	taken: number, -- how long somebody has been steering
	wheel: boolean, -- somebody sits there
	bump: number,
	since: number, -- when the phase began
	picking: number, -- at the fork: how long the wheel has been held to one side
	riders: { Rider },
	nextId: number,
	nextWant: number,
	blink: number, -- the light goes out at this time
	due: number, -- wrong ones that still have to sit down
	late: number, -- since when
	putOff: { right: number, wrong: number },
	home: number,
	earned: number,
	lostTo: Rider?,
	trail: { { t: number, id: number, row: number, side: string } }, -- where the wrong ones sat, for the end screen
}
export type News = { [string]: any } -- always has "what"
export type Input = {
	steer: number?, -- nil: nobody at the wheel
	seen: ((row: number, side: string) -> boolean)?, -- does anybody see this seat
}

-- ---------------------------------------------------------------- the road
-- how much the road pulls to one side, by the place on it. Same on every computer
function Ride.bend(seed: number, dist: number): number
	local a = (seed % 97) / 97 * 6.28
	local b = (seed % 61) / 61 * 6.28
	return math.sin(dist / 3.1 + a) * 0.6 + math.sin(dist / 7.3 + b) * 0.4
end

local function leg(night: Night, length: number, ending: string)
	night.phase = "road"
	night.since = night.t
	night.length = length
	night.dist = 0
	night.ending = ending
	night.legSeed = night.setup.seed + night.stops * 7 + (if ending == "depot" then 3 else 0)
	local nextStop = night.setup.stops[night.stops + 1]
	night.legKind = if ending == "depot" or not nextStop then "town" else nextStop.leg
end

function Ride.new(setup: Setup): Night
	local night: Night = {
		setup = setup,
		rng = Rng.new(setup.seed),
		t = 0,
		phase = "depot",
		players = math.clamp(setup.players, 1, 4),
		stops = 0,
		stopId = nil,
		legKind = "town",
		legSeed = setup.seed,
		length = 1,
		dist = 0,
		speed = 0,
		ending = "stop",
		x = 0,
		hold = Ride.HOLD,
		taken = 0,
		wheel = false,
		bump = 0,
		since = 0,
		picking = 0,
		riders = {},
		nextId = 1,
		nextWant = 0,
		blink = 0,
		due = 0,
		late = 0,
		putOff = { right = 0, wrong = 0 },
		home = 0,
		earned = 0,
		lostTo = nil,
		trail = {},
	}
	return night
end

-- ---------------------------------------------------------------- seats
function Ride.at(night: Night, row: number, side: string): Rider?
	for _, r in night.riders do
		if r.row == row and r.side == side then
			return r
		end
	end
	return nil
end

function Ride.rider(night: Night, id: number): Rider?
	for _, r in night.riders do
		if r.id == id then
			return r
		end
	end
	return nil
end

function Ride.real(night: Night): number
	local n = 0
	for _, r in night.riders do
		if not r.wrong then
			n += 1
		end
	end
	return n
end

local function room(night: Night): number
	return Ride.SEATS - Ride.real(night)
end

-- a seat for somebody honest: anywhere, but one place in the back row stays free
local function seat(night: Night): (number?, "L" | "R")
	local free: { { row: number, side: "L" | "R" } } = {}
	local back = 0
	for row = 1, 5 do
		for _, side in { "L", "R" } :: { "L" | "R" } do
			if not Ride.at(night, row, side) then
				table.insert(free, { row = row, side = side })
				back += if row == 5 then 1 else 0
			end
		end
	end
	if back == 1 then
		for i, f in free do
			if f.row == 5 then
				table.remove(free, i)
				break
			end
		end
	end
	if #free == 0 then
		return nil, "L"
	end
	-- the first ones sit in the middle: near enough to look after, far enough to watch
	local f = night.rng:pick(free)
	if f.row == 1 and #free > 3 then
		f = night.rng:pick(free)
	end
	return f.row, f.side
end

local function sit(night: Night, guest: Guest, row: number, side: "L" | "R", wrong: boolean): Rider
	local r: Rider = {
		id = night.nextId,
		kind = guest.kind,
		seed = guest.seed,
		version = guest.version,
		row = row,
		side = side,
		stop = math.max(night.stops, 1),
		mood = 0.5,
		want = nil,
		since = 0,
		has = nil,
		last = night.t - night.rng:next() * 8,
		cared = 0,
		wrong = wrong,
		timer = 0,
		quiet = 0,
		steps = 0,
		asked = 0,
		ask = 0,
	}
	night.nextId += 1
	table.insert(night.riders, r)
	return r
end

function Ride.board(night: Night, guest: Guest): Rider?
	if room(night) <= 0 then
		return nil
	end
	local row, side = seat(night)
	if not row then
		return nil
	end
	return sit(night, guest, row, side, false)
end

-- how many passengers the next stop may give
function Ride.most(night: Night): number
	local free = room(night)
	local which = if night.phase == "stop" then night.stops else night.stops + 1
	local n = math.ceil(free / math.max(1, Ride.STOPS - which + 1))
		+ (if night.players >= 3 and which == 1 then 1 else 0)
	return math.clamp(math.min(n, free), 0, 3)
end

-- ---------------------------------------------------------------- driving off
local function wrongs(night: Night): number
	local n = 0
	for _, r in night.riders do
		n += if r.wrong then 1 else 0
	end
	return n
end

local function stage(list: { number }, night: Night): number
	return list[math.clamp(night.stops, 1, #list)]
end

function Ride.pace(night: Night): number
	return stage(Ride.PACE, night) / (1 + Ride.BOLD * (night.players - 1))
end

function Ride.slow(night: Night): number
	return if night.setup.night == 1 then Ride.SLOW[1] else stage(Ride.SLOW, night)
end

function Ride.go(night: Night): boolean
	if night.phase == "depot" then
		leg(night, Ride.FIRST_LEG, "stop")
		night.hold = Ride.HOLD
		return true
	elseif night.phase == "stop" then
		local first = night.setup.night == 1 and night.stops == 1
		leg(night, if first then Ride.LEG - 14 else Ride.LEG, if first then "stop" else "fork")
		night.hold = Ride.HOLD
		night.nextWant = night.t + 4
		night.blink = night.t + 12
		if not first then
			local most = if night.stops >= Ride.TWO_FROM then 2 else 1
			night.due = math.max(0, most - wrongs(night))
			night.late = night.t
		end
		return true
	elseif night.phase == "cord" and night.t - night.since > 1 then
		night.phase = "road"
		night.since = night.t
		night.hold = math.max(night.hold, 5)
		return true
	end
	return false
end

function Ride.choose(night: Night, way: string): boolean
	if night.phase ~= "fork" then
		return false
	end
	local dist = night.dist
	if way == "next" and night.setup.stops[night.stops + 1] and room(night) > 0 then
		leg(night, dist + Ride.LAST, "stop")
		night.dist = dist -- the same road goes on
	else
		leg(night, Ride.LAST, "depot")
	end
	night.hold = math.max(night.hold, 6)
	return true
end

-- ---------------------------------------------------------------- looking after them
function Ride.give(night: Night, id: number, item: Item): News?
	local r = Ride.rider(night, id)
	if not r or not r.want or Ride.BRINGS[r.want] ~= item then
		return nil
	end
	r.want = nil
	r.has = item
	r.asked += 1
	r.last = night.t
	r.cared += 1
	if not r.wrong then
		r.mood = math.min(1, r.mood + Ride.JOY)
	end
	return { what = "care", id = id, item = item, honest = not r.wrong, slow = Ride.slow(night) }
end

local function openWants(night: Night): number
	local n = 0
	for _, r in night.riders do
		n += if r.want then 1 else 0
	end
	return n
end

local function wanting(night: Night, news: { News })
	if night.t >= night.nextWant and #night.riders > 0 and openWants(night) < 1 + night.players then
		-- whoever has waited longest. The wrong one asks soon after it sat down, so there is always a chance to test it
		local best: Rider? = nil
		local wait = -1
		for _, r in night.riders do
			if not r.want and (not r.wrong or r.asked > 0) then
				local w = night.t - r.last
				if w > wait then
					best, wait = r, w
				end
			end
		end
		if best and wait > 5 then
			local likes = WANTS[best.seed % 3 + 1]
			local want = if night.rng:chance(0.45) then likes else night.rng:pick(WANTS)
			best.want = want
			best.since = night.t
			best.has = nil
			table.insert(news, { what = "want", id = best.id, want = want } :: News)
			local often = 1 + Ride.WANT_FRIENDS * (night.players - 1)
			local calm = (if night.setup.heater then 1.08 else 1) * (if night.setup.radio then 1.08 else 1)
			night.nextWant = night.t + Ride.WANT_EVERY / often * calm * (0.8 + night.rng:next() * 0.4)
		else
			night.nextWant = night.t + 1
		end
	end
	for _, r in night.riders do
		-- the wrong one asks by its own clock the first time, so there is always a chance to test it
		if r.wrong and r.asked == 0 and not r.want and night.t >= r.ask then
			r.want = night.rng:pick(WANTS)
			r.since = night.t
			table.insert(news, { what = "want", id = r.id, want = r.want } :: News)
		end
		if r.want then
			local age = night.t - r.since
			if r.wrong and age > 5 and r.asked == 0 then
				r.asked = 1
			end
			if age > Ride.PATIENCE then
				r.want = nil
				r.last = night.t
				table.insert(news, { what = "want", id = r.id } :: News)
			end
		end
	end
end

local function sulk(night: Night, dt: number)
	for _, r in night.riders do
		if r.want and night.t - r.since > Ride.GRACE then
			r.mood = math.max(0, r.mood - Ride.SULK * dt)
		end
	end
end

-- ---------------------------------------------------------------- the one who never got on
local function free(night: Night, row: number): ("L" | "R")?
	local first: "L" | "R" = if night.rng:chance(0.5) then "L" else "R"
	local other: "L" | "R" = if first == "L" then "R" else "L"
	return if not Ride.at(night, row, first) then first elseif not Ride.at(night, row, other) then other else nil
end

local function moveUp(night: Night, r: Rider, news: { News })
	local row = r.row - 1
	local side = free(night, row)
	local swap: Rider? = nil
	if not side then
		-- both seats taken: it changes places with somebody
		side = r.side
		swap = Ride.at(night, row, r.side)
	end
	if swap then
		swap.row, swap.side = r.row, r.side
		table.insert(news, { what = "seat", id = swap.id, row = swap.row, side = swap.side } :: News)
	end
	r.row, r.side = row, side :: "L" | "R"
	r.steps += 1
	r.timer = 0
	r.quiet = 0
	table.insert(news, { what = "seat", id = r.id, row = r.row, side = r.side } :: News)
	table.insert(night.trail, { t = night.t, id = r.id, row = r.row, side = r.side })
end

-- at least two honest signs before row 1: it has asked for something, and it has changed its seat
local function signs(r: Rider): boolean
	return r.asked >= 1 and r.steps >= 1
end

local function arriveWrong(night: Night, news: { News }, seen: (number, string) -> boolean)
	if night.due <= 0 or night.phase ~= "road" or night.dist < 1.5 then
		return
	end
	-- always the back row. The second one waits until the first has moved up
	local row = 5
	local side = free(night, row)
	if not side then
		for _, o in night.riders do
			if o.wrong and o.row == 5 then
				return
			end
		end
		-- both back seats taken by honest people: the next free seat from the back
		while row > 3 and not side do
			row -= 1
			side = free(night, row)
		end
	end
	if side then
		local dark = false
		if seen(row, side) then
			-- somebody keeps staring at the back: the light blinks once
			if night.t - night.late < 9 then
				return
			end
			dark = true
		end
		-- it looks like one of the kinds that ride tonight, so it cannot be told by its kind
		local kinds: { string } = {}
		for _, o in night.riders do
			table.insert(kinds, o.kind)
		end
		local kind = if #kinds > 0 then night.rng:pick(kinds) else "moth"
		local guest = { kind = kind, seed = night.rng:int(1, 99999), version = 1 }
		local r = sit(night, guest, row, side, true)
		r.last = night.t
		r.ask = night.t
			+ (if night.setup.night == 1 then 4 else stage(Ride.ASK, night) * (1 + Ride.LATE * (night.players - 1)))
			+ night.rng:next() * 3
		night.due -= 1
		table.insert(news, { what = "sit", id = r.id, dark = dark } :: News)
		table.insert(night.trail, { t = night.t, id = r.id, row = r.row, side = r.side })
		return
	end
end

local function creep(night: Night, dt: number, news: { News }, look: (number, string) -> boolean): Rider?
	local dark = false
	local every = stage(Ride.BLINK, night)
	if every > 0 and night.phase == "road" and night.t >= night.blink then
		night.blink = night.t + every / (1 + Ride.BLINK_FRIENDS * (night.players - 1)) * (0.8 + night.rng:next() * 0.4)
		if #night.riders > 0 and night.setup.night > 1 then
			dark = true
			table.insert(news, { what = "blink" } :: News)
		end
	end
	local function seen(row: number, side: string): boolean
		return not dark and look(row, side)
	end
	for _, r in night.riders do
		if r.wrong then
			-- its patience runs on while you look. It moves in the moment you look away
			r.timer += dt
			r.quiet = if dark then 9 elseif seen(r.row, r.side) then 0 else r.quiet + dt
			local pace = Ride.pace(night)
			if r.row > 1 then
				-- one row in every leg at least
				local must = r.steps == 0 and night.dist > night.length * 0.72
				if
					(r.timer >= pace or must)
					and r.quiet >= Ride.QUIET / night.players
					and not seen(r.row - 1, r.side)
					and (r.row > 2 or signs(r))
				then
					moveUp(night, r, news)
					if r.row == 1 then
						table.insert(news, { what = "near" } :: News)
					end
				end
			elseif
				r.timer >= math.max(Ride.GRAB_LEAST, pace * Ride.GRAB)
				and r.quiet >= Ride.QUIET_GRAB / night.players
			then
				return r
			end
		end
	end
	return nil
end

-- ---------------------------------------------------------------- the cord
function Ride.cord(night: Night): boolean
	if night.phase == "cord" then
		return Ride.go(night)
	end
	if night.phase ~= "road" or night.length - night.dist < 5 or night.dist < 3 then
		return false
	end
	night.phase = "cord"
	night.since = night.t
	-- braking gives it one row for nothing, but never the wheel
	for _, r in night.riders do
		if r.wrong and r.row > 2 then
			r.timer = 1e3
			r.quiet = 9
		end
	end
	return true
end

function Ride.off(night: Night, id: number): News?
	local r = Ride.rider(night, id)
	if night.phase ~= "cord" or not r or night.t - night.since < 1 or night.picking > 0 then
		return nil
	end
	table.remove(night.riders, table.find(night.riders, r) :: number)
	if r.wrong then
		night.putOff.right += 1
		for _, o in night.riders do
			o.mood = math.min(1, o.mood + 0.15)
		end
	else
		night.putOff.wrong += 1
	end
	night.picking = Ride.WALK_OFF
	return { what = "off", id = id, right = r.wrong, rider = r }
end

-- ---------------------------------------------------------------- pay
function Ride.pay(_night: Night, r: Rider): number
	local base = Ride.PAY[math.clamp(r.stop, 1, #Ride.PAY)]
	return if r.wrong then 0 else math.floor(base * (0.5 + r.mood) * (if r.version > 1 then 2 else 1) + 0.5)
end

function Ride.worth(night: Night): number
	local sum = 0
	for _, r in night.riders do
		sum += Ride.pay(night, r)
	end
	return sum
end

-- ---------------------------------------------------------------- one step
local function nobody(): boolean
	return false
end

local function arrive(night: Night, news: { News })
	night.speed = 0
	night.since = night.t
	if night.ending == "fork" then
		night.phase = "fork"
		night.picking = 0
		table.insert(news, { what = "fork" } :: News)
	elseif night.ending == "stop" then
		night.phase = "stop"
		night.stops += 1
		night.stopId = night.setup.stops[night.stops].id
		night.x = 0
		table.insert(news, { what = "stop" } :: News)
	else
		night.phase = "home"
		night.x = 0
		for _, r in night.riders do
			if not r.wrong then
				night.home += 1
				night.earned += Ride.pay(night, r)
			end
		end
		table.insert(news, { what = "home" } :: News)
	end
end

local function drive(night: Night, dt: number, steer: number?, news: { News })
	local off = math.abs(night.x) > Ride.EDGE
	local want = if off then 0.6 else 1
	night.speed += math.clamp(want - night.speed, -dt * 1.2, dt * 0.5)
	night.dist += night.speed * dt
	local pull = Ride.bend(night.legSeed, night.dist) * 0.42 * night.speed
	if steer then
		night.taken += dt
		if night.taken >= Ride.TAKE then
			night.hold = Ride.HOLD
		end
		night.x += (pull + steer * Ride.STEER) * dt
	else
		night.taken = 0
		local before = night.hold
		night.hold = math.max(0, night.hold - dt)
		if night.hold > 0 then
			night.x -= night.x * math.min(1, dt * 1.4)
			if before > Ride.HOLD_WARN and night.hold <= Ride.HOLD_WARN then
				table.insert(news, { what = "rattle" } :: News)
			end
		else
			night.x += (if pull >= 0 then 1 else -1) * math.max(math.abs(pull), 0.2) * dt
		end
	end
	night.x = math.clamp(night.x, -Ride.OFF, Ride.OFF)
	if math.abs(night.x) > Ride.EDGE then
		night.bump += dt
		if night.bump >= Ride.BUMP then
			night.bump = 0
			for _, r in night.riders do
				r.mood = math.max(0, r.mood - Ride.BUMP_MOOD)
			end
			table.insert(news, { what = "bump" } :: News)
		end
	else
		night.bump = Ride.BUMP * 0.6
	end
	if night.dist >= night.length then
		arrive(night, news)
	end
end

function Ride.step(night: Night, dt: number, input: Input): { News }
	local news: { News } = {}
	local seen = input.seen or nobody
	night.t += dt
	local phase = night.phase
	night.wheel = input.steer ~= nil
	if phase == "road" then
		drive(night, dt, input.steer, news)
		if night.phase == "road" then
			arriveWrong(night, news, seen)
		end
	elseif phase == "fork" then
		local s = input.steer or 0
		if math.abs(s) > 0.5 then
			night.picking += dt * (if s > 0 then 1 else -1)
		else
			night.picking = 0
		end
		-- left goes on, right goes home: as the two signs stand on the road
		if night.picking < -0.6 then
			Ride.choose(night, "next")
			table.insert(news, { what = "way", way = "next" } :: News)
		elseif night.picking > 0.6 or night.t - night.since > Ride.FORK_WAIT then
			Ride.choose(night, "depot")
			table.insert(news, { what = "way", way = "depot" } :: News)
		end
	elseif phase == "cord" then
		night.speed = math.max(0, night.speed - dt)
		if night.picking > 0 then
			night.picking -= dt
			if night.picking <= 0 then
				night.picking = 0
				Ride.go(night)
				night.hold = Ride.HOLD -- everybody looks back at the one on the road
				table.insert(news, { what = "on" } :: News)
			end
		elseif night.t - night.since > Ride.CORD_WAIT then
			Ride.go(night)
			table.insert(news, { what = "on" } :: News)
		end
	end
	phase = night.phase
	if phase == "road" or phase == "fork" then
		wanting(night, news)
		sulk(night, dt)
	end
	if phase == "road" or phase == "fork" or phase == "cord" then
		local grab = if phase == "cord" and night.picking > 0 then nil else creep(night, dt, news, seen)
		if grab and phase ~= "cord" then
			night.phase = "lost"
			night.since = night.t
			night.lostTo = grab
			table.insert(news, { what = "lost", id = grab.id } :: News)
		end
	end
	return news
end

return Ride
