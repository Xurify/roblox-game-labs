--!strict
--[[ Trip: the rules of one trip, from the workshop back to the workshop. A pure state machine: it knows no Roblox globals, the
server and the simulated crews (Sim/Crews) both play it. What is told with which fields: docs/contract.md.

  local trip = Trip.new(plan, secret, crew, env)    crew = { Member }, env = { bus = BusPlan, now, seed, parts, small, paint, lead?,
                                                    lamps?, caught?, reached?, tune? }
  trip:place(user, at)                              where somebody stands (its feet), every step
  trip:step(dt) -> { { topic, data, user? } }         everything there is to tell. With a user only this one hears it
  trip:act(user, topic, a, b)                       wheel, use, hold, point, doubt
  trip:feel(user, steer, slow, arms)
  trip:join(member), trip:leave(user)
  trip:state(user) -> State
  trip.finished / trip.over                         it stands in the workshop again / the run has ended ]]
local Rng = require("./Rng")
local Tune = require("./Tune")

local Trip = {}
Trip.__index = Trip

export type V = any -- a Vector3; in the tests Luau's own vector, which is the same thing
export type Event = { any } -- topic, data, and who hears it (nil = everybody)
export type Member = {
	user: number,
	animal: string,
	stripe: number,
	item: string?,
	itemId: number?, -- which extinguisher, which alien
	inside: boolean,
	at: V?,
	last: number, -- when it did something
	steer: number,
	slow: boolean,
	arms: boolean,
	sticky: number, -- until then
	late: number?, -- comes running, on board at this time
}
export type Alien = {
	id: number,
	rider: any,
	real: string?,
	turns: { string },
	turn: number,
	mode: string, -- "away" "kid" "thing" "own" "hop" "pant" "tired" "held" "twins" "boxed" "gone"
	at: V,
	thing: any?,
	copied: number?, -- the id of the kid it looks like
	mischief: number,
	eye: number,
	next: number, -- when the next step of a change or a chase comes
	hops: number,
	by: number?,
	known: boolean, -- somebody has seen what it is (the crew may talk about it)
}
export type R = {
	rider: any,
	seat: number,
	mood: number,
	want: string?,
	since: number,
	with: number?,
	blanket: boolean?,
	busy: number, -- still walking until then
	up: boolean?,
	alien: Alien?,
}
type Hold = { done: number, by: { [number]: boolean }, told: number }
export type Trip = typeof(setmetatable({} :: any, Trip))

local function flat(a: V, b: V): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end

function Trip.new(plan: any, secret: any, crew: { any }, env: any): Trip
	local bus = env.bus
	local tune = env.tune or Tune
	local self: any = setmetatable({}, Trip)
	self.plan, self.bus, self.tune = plan, bus, tune
	self.rng = Rng.new(env.seed or plan.seed)
	self.t = env.now or 0
	self.out = {} :: { Event }
	self.phase, self.since, self.leg, self.dist, self.speed, self.x = "workshop", self.t, 0, 0, 0, 0
	self.lead = env.lead or tune.LEAD
	self.lamps = {}
	for i = 1, 10 do
		self.lamps[i] = if env.lamps then i <= env.lamps else true
	end
	self.lit = true
	self.door = true
	self.windows = {}
	for i = 1, 10 do
		self.windows[i] = { open = false, curtain = false }
	end
	self.riders = {} :: { [number]: R }
	self.things = {
		{ id = 101, kind = "extinguisher", spot = 1 },
		{ id = 102, kind = "extinguisher", spot = 2 },
	}
	self.mugs = { 0, 0 }
	self.filling = { false, false }
	self.mess = {}
	self.messId = 0
	self.boxed = 0
	self.cards = {} :: { string }
	self.home = {} :: { any }
	self.missed = {} :: { string }
	self.photos = {} :: { any }
	self.coins = 0
	self.parts = env.parts or {}
	self.small = env.small or {}
	self.paint = env.paint or "sun"
	self.reached = env.reached or 1
	self.water, self.mode = "dry", "wheels"
	self.caughtBefore = env.caught or 0
	self.members = {} :: { [number]: Member }
	self.order = {} :: { number }
	self.driver = nil :: number?
	self.driverAt, self.driverSince = 0, 0
	self.holds = {} :: { [string]: Hold }
	self.aliens = {} :: { Alien }
	for _, a in secret.aliens do
		table.insert(self.aliens, {
			id = a.rider,
			rider = nil,
			real = a.real,
			turns = a.turns,
			turn = 0,
			mode = "away",
			at = bus.IN,
			mischief = 0,
			eye = 0,
			next = 0,
			hops = 0,
			known = false,
		})
	end
	self.wantAt, self.sad, self.calm, self.lost, self.relit = self.t + 8, 0, self.t, {}, -99
	self.moodAt, self.speech = 0, 0
	self.stats =
		{ grabs = 0, right = 0, boxed = 0, wrong = 0, wants = 0, gave = 0, lampsLost = 0, hunts = 0, doorStops = 0 }
	if (self.small.thermos or 0) > 0 then
		self.small.thermos -= 1
		self.mugs = { 1, 1 }
	end
	for _, m in crew do
		Trip.join(self, m, true)
	end
	return self
end

-- ---------------------------------------------------------------- helpers
local function tell(self: Trip, topic: string, data: any, to: number?)
	table.insert(self.out, { topic, data, to } :: any)
end
local function say(self: Trip, line: string, by: any, words: any?)
	tell(self, "say", { line = line, by = by, words = words })
end
-- one of the lines k_cold_01 to k_cold_08
local function line(self: Trip, name: string, most: number): string
	return string.format("%s_%02d", name, self.rng:int(1, most))
end
local function near(_: Trip, m: Member, at: V, range: number): boolean
	local p = m.at
	if not p then
		return false
	end
	local dy = (p.Y - at.Y) * 0.5
	local d = flat(p, at)
	return math.sqrt(d * d + dy * dy) <= range + 3
end
local function seatAt(self: Trip, n: number): V
	return self.bus.SEATS[n].at.Position
end
local function setLead(self: Trip, by: number, why: string)
	self.lead = math.clamp(self.lead + by, -20, self.tune.LEAD_MOST)
	tell(self, "lead", { by = by, why = why })
end
function Trip.active(self: Trip): number
	local n = 0
	for _, m in self.members do
		if not m.late and self.t - m.last < self.tune.ACTIVE then
			n += 1
		end
	end
	return math.max(n, 1)
end
local function anyInside(self: Trip): boolean
	for _, m in self.members do
		if m.inside and not m.late then
			return true
		end
	end
	return false
end
local function allInside(self: Trip): boolean
	for _, m in self.members do
		if not m.inside and not m.late then
			return false
		end
	end
	return true
end
local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

-- everybody on board in the order of their ids: a random pick is the same on every machine
local function list(self: Trip, ok: ((R) -> boolean)?): { R }
	local l = {}
	for _, r in self.riders do
		if not ok or ok(r) then
			table.insert(l, r)
		end
	end
	table.sort(l, function(a: R, b: R)
		return a.rider.id < b.rider.id
	end)
	return l
end

local function lampsOn(self: Trip): number
	local n = 0
	for _, on in self.lamps do
		n += if on then 1 else 0
	end
	return n
end
function Trip.loseLamp(self: Trip, why: string)
	if self.phase == "workshop" or self.phase == "over" then
		return
	end
	-- never more than two in ten seconds
	while #self.lost > 0 and self.t - self.lost[1] > self.tune.LAMPS_IN do
		table.remove(self.lost, 1)
	end
	if #self.lost >= self.tune.LAMPS_AT_ONCE then
		return
	end
	for n = 10, 1, -1 do
		if self.lamps[n] then
			self.lamps[n] = false
			table.insert(self.lost, self.t)
			self.stats.lampsLost += 1
			self.calm = self.t
			tell(self, "lamp", { n = n, on = false, why = why })
			break
		end
	end
	if lampsOn(self) == 0 then
		Trip.finish(self, "lamps")
	end
end
local function light(self: Trip, n: number, why: string)
	self.lamps[n] = true
	tell(self, "lamp", { n = n, on = true, why = why })
end

-- ---------------------------------------------------------------- the crew
function Trip.join(self: Trip, m: any, now: boolean?)
	local old = self.members[m.user]
	if old then
		return
	end
	local stands = self.phase == "workshop" or self.phase == "over"
	self.members[m.user] = {
		user = m.user,
		animal = m.animal or "bear",
		stripe = m.stripe or 1,
		inside = m.inside ~= false,
		at = m.at,
		last = self.t,
		steer = 0,
		slow = false,
		arms = false,
		sticky = 0,
		late = if now or stands then nil else self.t + self.tune.JOIN,
	}
	table.insert(self.order, m.user)
	Trip.crew(self)
end
local function drop(self: Trip, m: Member)
	local item, id = m.item, m.itemId
	m.item, m.itemId = nil, nil
	if item == "alien" then
		for _, a in self.aliens do
			if a.id == id then
				a.mode, a.next, a.by = "own", self.t + self.tune.CHANGE, nil
				a.at = m.at or a.at
			end
		end
	end
	if item then
		tell(self, "carry", { user = m.user })
	end
end
function Trip.leave(self: Trip, user: number)
	local m = self.members[user]
	if not m then
		return
	end
	drop(self, m)
	self.members[user] = nil
	table.remove(self.order, table.find(self.order, user) or 0)
	for _, h in self.holds do
		h.by[user] = nil
	end
	if self.driver == user then
		Trip.wheel(self, nil)
	end
	Trip.crew(self)
end
function Trip.crewList(self: Trip): { any }
	local l = {}
	for _, u in self.order do
		local m = self.members[u]
		table.insert(l, {
			user = u,
			animal = m.animal,
			stripe = m.stripe,
			item = m.item,
			inside = m.inside,
			active = self.t - m.last < self.tune.ACTIVE,
		})
	end
	return l
end
function Trip.crew(self: Trip)
	tell(self, "crew", { list = Trip.crewList(self) })
end
function Trip.wheel(self: Trip, user: number?)
	if self.driver == user then
		return
	end
	self.driver, self.driverAt = user, self.t
	if user then
		self.members[user].arms = false
		self.members[user].last = self.t
		self.driverSince = self.t
	end
	tell(self, "wheel", { user = user })
end
local function carry(self: Trip, m: Member, item: string?, id: number?)
	m.item, m.itemId = item, id
	tell(self, "carry", { user = m.user, item = item, thing = if item == "extinguisher" then id else nil })
end
-- the world moves again: whoever is outside flies in
local function rope(self: Trip)
	for _, u in self.order do
		local m = self.members[u]
		if not m.inside and not m.late then
			local from = m.at
			m.at, m.inside = self.bus.IN, true
			tell(self, "rope", { user = u, from = from, how = "door" })
		end
	end
end

function Trip.place(self: Trip, user: number, at: V)
	local m = self.members[user]
	if not m or m.late then
		return
	end
	if m.at and flat(m.at, at) > 0.5 then
		m.last = self.t
	end
	m.at = at
	m.inside = math.abs(at.X) < self.bus.WIDTH / 2 + 0.6 and math.abs(at.Z) < self.bus.LENGTH / 2 + 1 and at.Y > -1.4
end

function Trip.feel(self: Trip, user: number, steer: any, slow: any, arms: any)
	local m = self.members[user]
	if not m or type(steer) ~= "number" or steer ~= steer then
		return
	end
	steer = math.clamp(steer, -1, 1)
	if math.abs(steer - m.steer) > 0.1 or (slow == true) ~= m.slow then
		m.last = self.t
	end
	if self.driver == user and (math.abs(steer) > 0.1 or slow) then
		self.driverSince = self.t
	end
	m.steer, m.slow = steer, slow == true
	m.arms = arms == true and not m.item and self.driver ~= user
end

-- ---------------------------------------------------------------- who sits where
local function openSeats(self: Trip): { number }
	local taken = {}
	for _, r in self.riders do
		taken[r.seat] = true
	end
	local l = {}
	for _, n in self.bus.open(self.parts) do
		if not taken[n] then
			table.insert(l, n)
		end
	end
	return l
end
local function neighbour(n: number): number
	return if n % 2 == 1 then n + 1 else n - 1
end
local function seatOf(self: Trip, n: number): R?
	for _, r in self.riders do
		if r.seat == n then
			return r
		end
	end
	return nil
end
local function board(self: Trip, w: any, how: string, seat: number?): R?
	local free = openSeats(self)
	if #free == 0 then
		return nil
	end
	local n = seat or self.rng:pick(free)
	-- half of them like company
	if not seat and self.rng:chance(0.5) then
		for _, s in free do
			if seatOf(self, neighbour(s)) then
				n = s
				break
			end
		end
	end
	local r: R = {
		rider = w.rider,
		seat = n,
		mood = 0.7,
		since = 0,
		busy = self.t + (if how == "walk" then 6 else 3.5),
	}
	self.riders[w.rider.id] = r
	tell(self, "board", { rider = w.rider, seat = n, how = how })
	for _, a in self.aliens do
		if a.id == w.rider.id then
			r.alien, a.rider, a.mode = a, w.rider, "kid"
			a.at = seatAt(self, n)
			a.mischief = self.t + self.tune.MISCHIEF_FIRST + r.busy - self.t
			a.eye = r.busy + 4
			for _, o in self.riders do
				if o ~= r and o.rider.kid == w.rider.kid then
					a.copied = o.rider.id
				end
			end
		end
	end
	return r
end
-- it goes, and nobody fights with it any more
local function out(self: Trip, r: R)
	self.riders[r.rider.id] = nil
	for _, o in self.riders do
		if o.with == r.rider.id then
			o.with, o.want = nil, nil
			tell(self, "want", { id = o.rider.id })
		end
	end
end

-- ---------------------------------------------------------------- wishes
local function want(self: Trip, r: R, what: string?, with: R?, gave: boolean?)
	r.want, r.since = what, self.t
	r.with = with and with.rider.id
	tell(self, "want", { id = r.rider.id, want = what, with = r.with, gave = gave })
end
local function calmDown(self: Trip, r: R)
	local o = r.with and self.riders[r.with]
	want(self, r, nil)
	if o and o.want == "fight" then
		want(self, o, nil)
	end
end
local function fight(self: Trip, a: R, b: R)
	want(self, a, "fight", b)
	want(self, b, "fight", a)
	if self.t > self.speech then
		self.speech = self.t + 5
		local n = self.rng:int(1, 8)
		say(self, string.format("k_fgt_%02da", n), a.rider.id)
	end
end
local function bigJob(self: Trip): boolean
	if self.phase ~= "road" or self.danger then
		return true
	end
	for _, r in self.riders do
		if r.want == "fight" then
			return true
		end
	end
	for _, a in self.aliens do
		if a.mode == "hop" or a.mode == "pant" or a.mode == "tired" or a.mode == "held" then
			return true
		end
	end
	return false
end
local function chase(self: Trip): boolean
	for _, a in self.aliens do
		if a.mode == "hop" or a.mode == "pant" or a.mode == "tired" or a.mode == "held" then
			return true
		end
	end
	return false
end
local LINES = { cold = "k_cold", thirsty = "k_thirst", scared = "k_scare" }
local function newWish(self: Trip)
	local storm = self.waving or self.phase == "caught"
	local ready = list(self, function(r: R)
		return not r.want and not r.up and self.t > r.busy + 1
	end)
	if #ready == 0 then
		return
	end
	local r = self.rng:pick(ready)
	if self.plan.trip >= 2 and not bigJob(self) and self.rng:chance(0.2) then
		local o = seatOf(self, neighbour(r.seat))
		if o and not o.want and not o.up and self.t > o.busy + 1 then
			fight(self, r, o)
			return
		end
	end
	local w = self.bus.WINDOWS
	local row = self.bus.SEATS[r.seat].row
	local open = false
	for n, win in w do
		open = open or (win.row == row and self.windows[n].open)
	end
	local what = if storm and self.rng:chance(0.5)
		then "scared"
		elseif open or self.rng:chance(0.5) then "cold"
		else "thirsty"
	if what == "cold" and r.blanket and not open then
		what = "thirsty"
	end
	self.stats.wants += 1
	want(self, r, what)
	if self.t > self.speech then
		self.speech = self.t + 7
		say(self, line(self, LINES[what], 8), r.rider.id)
	end
end
local function wishes(self: Trip, dt: number)
	if not anyInside(self) or chase(self) then
		-- the old ones wait, no new ones
		for _, r in self.riders do
			r.since += dt
		end
		self.wantAt += dt
		return
	end
	if self.t > self.wantAt then
		self.wantAt = self.t + self.tune.WANT[math.min(Trip.active(self), 4)] * (0.75 + self.rng:next() * 0.5)
		newWish(self)
	end
	for _, r in list(self) do
		if r.want and r.want ~= "asleep" and not r.up and self.t - r.since > self.tune.WAIT then
			self.stats.gave += 1
			r.mood = math.max(0, r.mood + self.tune.GIVE_UP)
			local o = r.with and self.riders[r.with]
			want(self, r, nil, nil, true)
			if o then
				want(self, o, nil, nil, true)
			end
			self.calm = self.t
			self.sad += 1
			if self.sad >= self.tune.SAD then
				self.sad = 0
				Trip.loseLamp(self, "sad")
				if self.phase == "over" then
					return
				end
			end
		end
	end
end

local function stormJob(self: Trip)
	if self.phase == "caught" then
		self.done += 1
		tell(self, "caught", { on = true, need = self.need, done = self.done, left = math.max(0, self.till - self.t) })
	end
end

-- ---------------------------------------------------------------- windows, mess
local function window(self: Trip, n: number, open: boolean?, curtain: boolean?)
	local w = self.windows[n]
	if open ~= nil then
		w.open = open
	end
	if curtain ~= nil then
		w.curtain = curtain
	end
	tell(self, "window", { n = n, open = w.open, curtain = w.curtain })
end
local function spill(self: Trip, at: V)
	if #self.mess >= 4 then
		return
	end
	self.messId += 1
	local m = { id = self.messId, at = at }
	table.insert(self.mess, m)
	tell(self, "mess", { id = m.id, at = at })
end

-- ---------------------------------------------------------------- aliens
local function byId(self: Trip, id: number): Alien?
	for _, a in self.aliens do
		if a.id == id then
			return a
		end
	end
	return nil
end
-- out of whatever it is now
local function strip(self: Trip, a: Alien)
	if a.thing then
		local i = table.find(self.things, a.thing)
		if i then
			table.remove(self.things, i)
		end
		for _, m in self.members do
			if m.item == "extinguisher" and m.itemId == a.thing.id then
				carry(self, m, nil)
			end
		end
		a.thing = nil
	end
	local r = self.riders[a.id]
	if r then
		out(self, r)
	end
	a.copied = nil
end
local function become(self: Trip, a: Alien)
	a.turn += 1
	local what = a.turns[(a.turn - 1) % #a.turns + 1]
	strip(self, a)
	a.by, a.hops = nil, 0
	a.mischief = self.t + self.tune.MISCHIEF_FIRST
	a.eye = self.t + 5
	if what == "copy" then
		local free = openSeats(self)
		local kids = list(self, function(r: R)
			return not r.alien and not r.up and self.t > r.busy
		end)
		-- the kid next to it, else anybody
		table.sort(kids, function(x: R, y: R)
			return flat(seatAt(self, x.seat), a.at) < flat(seatAt(self, y.seat), a.at)
		end)
		if #free > 0 and #kids > 0 then
			local k = kids[1]
			table.sort(free, function(x: number, y: number)
				return flat(seatAt(self, x), seatAt(self, k.seat)) < flat(seatAt(self, y), seatAt(self, k.seat))
			end)
			local rider = table.clone(k.rider)
			rider.id = a.id
			a.rider, a.mode, a.copied = rider, "kid", k.rider.id
			a.at = seatAt(self, free[1])
			self.riders[a.id] = {
				rider = rider,
				seat = free[1],
				mood = k.mood,
				since = 0,
				busy = self.t + 0.6,
				alien = a,
				blanket = k.blanket,
			}
			tell(self, "change", { id = a.id, seat = free[1], rider = rider })
			return
		end
	end
	-- a thing: one extinguisher too many
	local spots = {}
	for n = 3, #self.bus.THINGS do
		local used = false
		for _, th in self.things do
			used = used or th.spot == n
		end
		if not used then
			table.insert(spots, n)
		end
	end
	table.sort(spots, function(x: number, y: number)
		return flat(self.bus.THINGS[x], a.at) < flat(self.bus.THINGS[y], a.at)
	end)
	local spot = spots[self.rng:int(1, math.min(3, #spots))]
	a.thing = { id = 100 + a.id * 10 + a.turn, kind = "extinguisher", spot = spot }
	table.insert(self.things, a.thing)
	a.at, a.mode = self.bus.THINGS[spot], "thing"
	tell(self, "change", { id = a.id, thing = a.thing })
end
Trip.become = become

local function hop(self: Trip, a: Alien)
	-- somebody on both sides within nine studs: nowhere to go
	local before, behind = false, false
	local close: V? = nil
	local best = math.huge
	for _, m in self.members do
		local p = m.at
		if p and m.inside then
			local d = flat(p, a.at)
			if d < best then
				best, close = d, p
			end
			if d < self.tune.CORNER then
				if p.Z < a.at.Z - 1 then
					before = true
				elseif p.Z > a.at.Z + 1 then
					behind = true
				end
			end
		end
	end
	if a.hops >= self.tune.HOPS or (before and behind) then
		a.mode, a.next = "tired", self.t + 14
		return
	end
	a.hops += 1
	local from = a.at
	local options = {}
	for n = 1, 12 do
		local at = seatAt(self, n)
		local d = flat(at, from)
		if d > 7 and d < 19 then
			-- away from the nearest one, and not always the same way
			local away = if close then flat(at, close) else 0
			table.insert(options, { at = at, k = away + self.rng:next() * 5 })
		end
	end
	table.sort(options, function(x: any, y: any)
		return x.k > y.k
	end)
	a.at = options[1].at
	a.mode, a.next = "hop", self.t + self.tune.HOP
	tell(self, "hop", { id = a.id, from = from, to = a.at, pant = self.tune.PANT })
end
local function plop(self: Trip, a: Alien, by: number, held: boolean?)
	strip(self, a)
	a.known = true
	a.hops = 0
	self.stats.right += 1
	self.stats.hunts += 1
	tell(self, "plop", { id = a.id, at = a.at, by = by })
	if a.real and not table.find(self.cards, a.real) then
		table.insert(self.cards, a.real)
		say(self, line(self, "rad_kid", 5), "radio")
	end
	if held then
		return
	end
	a.mode, a.next = "pant", self.t + 0.5
end
local function got(self: Trip, a: Alien, m: Member)
	drop(self, m)
	a.mode, a.by, a.next = "held", m.user, self.t + self.tune.WRIGGLE
	carry(self, m, "alien", a.id)
	tell(self, "got", { id = a.id, by = m.user })
	say(self, line(self, "a_cat", 10), a.id)
end

local MISCHIEF = { "window", "spill", "bags", "honk", "fight" }
local function mischief(self: Trip, a: Alien)
	local what = self.rng:pick(MISCHIEF)
	local at = a.at
	local with: number? = nil
	if what == "fight" then
		-- the two nearest neighbours that sit together
		local best: R? = nil
		for _, r in list(self) do
			local o = seatOf(self, neighbour(r.seat))
			if
				o
				and not r.want
				and not o.want
				and not r.up
				and not o.up
				and not r.alien
				and not o.alien
				and self.t > math.max(r.busy, o.busy)
				and (not best or flat(seatAt(self, r.seat), at) < flat(seatAt(self, best.seat), at))
			then
				best = r
			end
		end
		if best and self.plan.trip >= 2 then
			fight(self, best, seatOf(self, neighbour(best.seat)) :: R)
			with = best.rider.id
		else
			what = "window"
		end
	end
	if what == "window" then
		local best, d = 1, math.huge
		for n, w in self.bus.WINDOWS do
			local k = flat(w.at.Position, at)
			if k < d and not self.windows[n].open then
				best, d = n, k
			end
		end
		window(self, best, true)
	elseif what == "spill" then
		local side = if at.X < 0 then 3 else -3
		spill(self, at + self.right * side)
	end
	tell(self, "mischief", { what = what, at = at, with = with })
	a.eye = self.t
end
local function aliens(self: Trip)
	local calm = self.phase == "road" and not chase(self) and self.t > self.quiet
	for _, a in self.aliens do
		if a.mode == "own" or a.mode == "tired" then
			-- tired and nobody took it: it gets its breath back and hides again
			if self.t > a.next then
				become(self, a)
			end
		elseif a.mode == "pant" then
			if self.t > a.next then
				hop(self, a)
			end
		elseif a.mode == "hop" then
			if self.t > a.next then
				a.mode, a.next = "pant", self.t + self.tune.PANT
			end
		elseif a.mode == "held" then
			if self.t > a.next then
				local m = a.by and self.members[a.by]
				if m then
					drop(self, m)
				end
			end
		elseif a.mode == "kid" or a.mode == "thing" then
			local r = self.riders[a.id]
			if r and (self.t < r.busy or r.up) then
				continue
			end
			if
				calm
				and self.t > a.mischief
				and self.t > self.driverAt + (if self.driver then 0 else self.tune.STAYS)
			then
				a.mischief = self.t + self.tune.MISCHIEF
				mischief(self, a)
			end
			if self.t > a.eye then
				a.eye = self.t + self.tune.EYE
				if self.driver and self.phase == "road" then
					tell(self, "eye", { at = a.at, seconds = self.tune.EYE_LONG }, self.driver)
				end
			end
		end
	end
end
local function grab(self: Trip, m: Member, id: number?, thing: number?)
	self.stats.grabs += 1
	for _, a in self.aliens do
		if (id and a.id == id) or (thing and a.thing and a.thing.id == thing) then
			if not near(self, m, a.at, 7) then
				return
			end
			if a.mode == "twins" then
				plop(self, a, m.user, true)
				self.twins = nil
				got(self, a, m)
			elseif a.mode == "kid" or a.mode == "thing" then
				if m.item then
					drop(self, m)
				end
				plop(self, a, m.user)
			elseif a.mode == "pant" or a.mode == "tired" then
				got(self, a, m)
			end
			return
		end
	end
	local r = id and self.riders[id]
	if r and near(self, m, seatAt(self, r.seat), 7) and self.t > r.busy then
		r.mood = math.max(0, r.mood - 0.3)
		m.sticky = self.t + self.tune.STICKY
		self.stats.wrong += 1
		drop(self, m)
		tell(self, "wrong", { id = r.rider.id, by = m.user, sticky = self.tune.STICKY })
		say(self, line(self, "k_acc", 8), r.rider.id)
		setLead(self, self.tune.WRONG, "wrong")
	elseif thing then
		tell(self, "no", { job = "grab:t" .. thing }, m.user)
	end
end

-- ---------------------------------------------------------------- phases
local function phase(self: Trip, name: string)
	self.phase, self.since = name, self.t
	self.holds = {}
	tell(self, "phase", { phase = name, leg = self.leg, since = self.t })
end
local function setDoor(self: Trip, open: boolean)
	if self.door ~= open then
		self.door = open
		tell(self, "door", { open = open })
	end
end
function Trip.length(self: Trip, i: number?): number
	local l = self.plan.legs[i or self.leg]
	return if l then l.seconds * self.bus.DRIVE else 1
end
local function legStart(self: Trip, i: number)
	self.leg, self.dist, self.slowFree = i, 0, self.tune.SLOW_FREE
	local l = self.plan.legs[i]
	self.soonDone, self.upDone, self.changeStep = false, false, 0
	self.bumpNext, self.troubleDone, self.dangerDone = 1, l.trouble == nil, l.danger == nil
	self.waveNext, self.waving, self.climb = 1, false, nil
	self.quiet = self.t + self.tune.QUIET
	setDoor(self, false)
	phase(self, "road")
end
local function photo(self: Trip, what: string, home: string?, by: number?)
	table.insert(self.photos, { what = what, home = home, by = by })
end
-- somebody had an alien at the table and never noticed
local function dinner(self: Trip, a: Alien, home: string)
	strip(self, a)
	a.mode = "gone"
	photo(self, "dinner", home)
	Trip.loseLamp(self, "dinner")
end
local function goHome(self: Trip, r: R, home: string)
	local id = r.rider.id
	if r.alien then
		tell(self, "off", { id = id, home = home, pay = self.tune.PAY.kid })
		say(self, line(self, "fam_aln", 6), "family")
		dinner(self, r.alien, home)
		return
	end
	local happy = r.mood >= self.tune.HAPPY
	local pay = self.tune.PAY.kid + (if happy then self.tune.PAY.happy else 0)
	if self.plan.road == "pay" then
		pay = math.floor(pay * self.tune.PAY_ROAD + 0.5)
	end
	self.coins += pay
	out(self, r)
	table.insert(self.home, { id = id, kid = r.rider.kid, happy = happy })
	tell(self, "off", { id = id, home = home, pay = pay })
	setLead(self, self.tune.KID, "home")
end
local function standUp(self: Trip, r: R)
	if r.with then
		calmDown(self, r)
	end
	if r.want and r.want ~= "asleep" then
		want(self, r, nil)
	end
	r.up = true
	tell(self, "up", { id = r.rider.id, asleep = r.want == "asleep" })
end
local function getsOff(self: Trip, r: R, stop: any): boolean
	return stop.kind == "lantern" or (stop.kind == "home" and r.rider.home == stop.home)
end
local function stopStart(self: Trip)
	local stop = self.plan.legs[self.leg].stop
	self.speed, self.x = 0, 0
	self.roof = nil
	Trip.wheel(self, nil)
	setDoor(self, true)
	if stop.kind == "workshop" then
		Trip.arrive(self)
		return
	end
	self.queue, self.spots = table.clone(stop.waiting), {}
	self.offAt, self.shutAt, self.hornAt, self.greeted = self.t + 1.2, nil, nil, false
	self.boardAt, self.twins = 0, nil
	-- a thing does not stay behind at Lantern House: it gets off with the others
	if stop.kind == "lantern" then
		for _, a in self.aliens do
			if a.mode == "thing" or a.mode == "own" then
				a.turns, a.turn = { "copy" }, 0
				become(self, a)
			end
		end
	end
	for _, r in list(self) do
		if getsOff(self, r, stop) and not r.up then
			standUp(self, r)
		end
	end
	phase(self, "stop")
end
Trip.goHome = goHome

local function cards(self: Trip)
	local l = {}
	for spot = 1, 3 do
		local c = self.spots[spot]
		if c then
			table.insert(l, { id = c.w.rider.id, spot = spot })
		end
	end
	tell(self, "cards", { spots = l })
end
local function comeIn(self: Trip, spot: number, how: string)
	local c = self.spots[spot]
	self.spots[spot] = nil
	self.boardAt = self.t
	local r = board(self, c.w, how)
	if r and self.t > self.speech then
		self.speech = self.t + 5
		say(self, if r.alien then line(self, "a_door", 15) else line(self, "k_on", 8), r.rider.id)
	end
	cards(self)
end

-- whoever lives here gets off, one a second; the others get on
local function stopStep(self: Trip)
	local stop = self.plan.legs[self.leg].stop
	local t = self.t
	if self.ropeAt then
		if t > self.ropeAt then
			self.ropeAt = nil
			legStart(self, self.leg + 1)
		end
		return
	end
	-- off
	local waitsOff = 0
	if t > self.offAt then
		for _, r in
			list(self, function(r: R)
				return r.up == true
			end)
		do
			waitsOff += 1
			if self.twins and (self.twins.a == r.rider.id or self.twins.b == r.rider.id) then
				continue
			end
			if r.want == "asleep" then
				continue
			end
			-- two of the same at the door
			local a = r.alien
			local other = a and a.copied and self.riders[a.copied]
			if a and other and other.up and self.plan.trip >= self.tune.TWINS_FROM and not a.by and not self.twins then
				a.mode = "twins"
				self.twins = { a = a.id, b = other.rider.id, till = t + self.tune.TWINS }
				tell(self, "twins", {
					a = math.min(a.id, other.rider.id),
					b = math.max(a.id, other.rider.id),
					seconds = self.tune.TWINS,
				})
				a.at = self.bus.IN
				continue
			end
			local home = stop.home or "lantern"
			goHome(self, r, home)
			if self.phase == "over" then
				return
			end
			self.offAt = t + self.tune.OFF
			if not self.greeted and not r.alien then
				self.greeted = true
				say(
					self,
					line(self, if self.lead < 25 then "fam_late" else "fam_ok", if self.lead < 25 then 6 else 12),
					"family"
				)
			end
			break
		end
	else
		for _, r in self.riders do
			waitsOff += if r.up then 1 else 0
		end
	end
	local tw = self.twins
	if tw and t > tw.till then
		self.twins = nil
		photo(self, "twins", stop.home or "lantern")
		for _, id in { tw.a, tw.b } do
			local r = self.riders[id]
			if r then
				goHome(self, r, stop.home or "lantern")
				if self.phase == "over" then
					return
				end
			end
		end
	end
	if stop.kind == "lantern" and t - self.since > 7 then
		-- Albert Doyle comes in and wakes whoever still sleeps
		for _, r in self.riders do
			if r.want == "asleep" then
				want(self, r, nil)
			end
		end
	end
	-- on
	local changed = false
	for spot = 1, 3 do
		if not self.spots[spot] and #self.queue > 0 and t > self.boardAt + 0.8 then
			self.spots[spot] = { w = table.remove(self.queue, 1), since = t, stopped = false }
			changed = true
		end
	end
	if changed then
		cards(self)
	end
	if t > self.boardAt + self.tune.CARD_GAP then
		local old = 0
		for spot = 1, 3 do
			local c = self.spots[spot]
			if c and t - c.since > self.tune.CARD and (old == 0 or c.since < self.spots[old].since) then
				old = spot
			end
		end
		if old > 0 then
			if stop.kind == "rescue" then
				setLead(self, self.tune.RESCUE, "rescue")
				self.coins += self.tune.PAY.rescue
				photo(self, "rescue", self.spots[old].w.rider.home)
			end
			comeIn(self, old, "walk")
		end
	end
	local waits = #self.queue + count(self.spots) + waitsOff
	local busy = waits > 0 or self.twins ~= nil or t < self.boardAt + 2.5
	-- the horn
	local since = t - self.since
	if not self.hornAt and since > stop.seconds - self.tune.HORN then
		self.hornAt = t + self.tune.HORN
		tell(self, "horn", { seconds = self.tune.HORN })
	end
	if self.hornAt then
		-- whoever is left on the pavement runs in
		if t > self.boardAt + 0.35 then
			for spot = 1, 3 do
				if self.spots[spot] then
					comeIn(self, spot, "wave")
					break
				end
			end
		end
		if t > self.hornAt and #self.queue + count(self.spots) == 0 and not self.twins then
			for _, r in self.riders do
				-- it slept through its stop. Lantern House has a bed
				if r.up and r.want == "asleep" then
					r.up = nil
				end
			end
			local all = allInside(self)
			rope(self)
			self.ropeAt = t + (if all then 0.2 else 1.2)
		end
		return
	end
	if busy or not allInside(self) then
		self.shutAt = nil
	elseif not self.shutAt then
		self.shutAt = t + self.tune.SHUT
	elseif t > self.shutAt then
		self.shutAt = nil
		self.ropeAt = t + 0.4
	end
end

-- ---------------------------------------------------------------- dangers
local function dangerStep(self: Trip, step: string, at: V?, by: number?, dist: number?)
	local d = self.danger
	tell(self, "danger", { id = d.id, step = step, at = at, by = by, dist = dist, n = d.n, kid = d.kid })
end
local function dangerEnd(self: Trip, right: boolean, by: number?)
	local d = self.danger
	dangerStep(self, if right then "right" else "wrong", d.at, by, d.dist)
	self.danger, self.dangerDone = nil, true
	tell(self, "danger", { id = d.id, step = "gone" })
	if right then
		self.answered = self.answered or {}
		self.answered[d.id] = by or self.order[1]
	else
		-- two frightened kids
		local kids = list(self, function(r: R)
			return not r.want and not r.up
		end)
		self.rng:shuffle(kids)
		for i = 1, math.min(2, #kids) do
			want(self, kids[i], "scared")
		end
		Trip.loseLamp(self, "danger")
	end
end
local function dangerStart(self: Trip, d: any)
	local now: any = { id = d.id, since = self.t, step = "sign", kid = d.kid }
	self.danger = now
	if d.id == "hitchhiker" then
		now.dist = self.dist + 330
		now.slow = 0
		say(self, "dng_hit_r1", "radio")
	elseif d.id == "tapper" then
		-- a window with somebody behind it, whose curtain is open
		local windows = {}
		for n, w in self.bus.WINDOWS do
			local score = 0
			for _, r in self.riders do
				local s = self.bus.SEATS[r.seat]
				if s.row == w.row and s.side == w.side then
					score = 1
				end
			end
			if not self.windows[n].curtain then
				table.insert(windows, { n = n, k = score + self.rng:next() * 0.5 })
			end
		end
		if #windows == 0 then
			window(self, 3, nil, false)
			windows = { { n = 3, k = 0 } }
		end
		table.sort(windows, function(a: any, b: any)
			return a.k > b.k
		end)
		now.n = windows[1].n
		now.at = self.bus.WINDOWS[now.n].at.Position
	elseif d.id == "fire" then
		now.at = self.bus.TEA.Position
	end
	dangerStep(self, "sign", now.at, nil, now.dist)
end
local function dangers(self: Trip, dt: number)
	local d = self.danger
	if not d then
		return
	end
	if d.step == "sign" then
		local here = if d.id == "hitchhiker" then self.dist > d.dist - 110 else self.t - d.since > self.tune.SIGN
		if here then
			d.step, d.since = "here", self.t
			dangerStep(self, "here", d.at, nil, d.dist)
			if d.id == "tapper" then
				say(self, "dng_tap_t" .. self.rng:int(1, 6), "sign")
			elseif d.id == "fire" then
				self.mugs, self.filling = { 0, 0 }, { false, false }
				say(self, "dng_fir_k" .. self.rng:int(1, 3), "sign")
			end
		end
	elseif d.id == "hitchhiker" then
		if self.speed < 23 then
			d.slow += dt
		end
		if d.slow > 1.2 then
			self.roof = true -- it sits on the roof until the next stop
			dangerEnd(self, false, self.driver)
		elseif self.dist > d.dist + 12 then
			dangerEnd(self, true, self.driver)
		end
	elseif d.id == "tapper" then
		if self.windows[d.n].curtain then
			dangerEnd(self, true, d.by)
		elseif self.windows[d.n].open or self.t - d.since > self.tune.TAPPER then
			window(self, d.n, true)
			dangerEnd(self, false)
		end
	elseif d.id == "fire" then
		if self.t - d.since > self.tune.FIRE then
			self.noCocoa = self.t + 30
			dangerEnd(self, false)
		end
	end
end

-- ---------------------------------------------------------------- the storm has the bus
local function catch(self: Trip)
	-- where it goes on afterwards
	self.back = if self.phase == "stop" then self.leg + 1 else self.leg
	self.backDist = if self.phase == "stop" then 0 else self.dist
	if self.phase == "stop" then
		-- whoever wanted to get on is on board, whoever wanted to get off sleeps at Lantern House
		for spot = 1, 3 do
			if self.spots[spot] then
				comeIn(self, spot, "wave")
			end
		end
		for _, w in self.queue do
			board(self, w, "wave")
		end
		self.queue, self.twins = {}, nil
		for _, a in self.aliens do
			if a.mode == "twins" then
				a.mode = "kid"
			end
		end
		for _, r in self.riders do
			r.up = nil
		end
	elseif self.phase == "trouble" then
		self.troubleDone = true
		tell(self, "trouble", { id = self.work.id, on = false })
		self.work = nil
	end
	if self.danger then
		tell(self, "danger", { id = self.danger.id, step = "gone" })
		self.danger, self.dangerDone = nil, true
	end
	rope(self)
	setDoor(self, false)
	self.done, self.till = 0, self.t + self.tune.CAUGHT
	self.need = self.tune.jobs(math.max(#self.order, 1), self.caughtBefore)
	self.caughtBefore += 1
	self.stormAt = self.t + 0.5
	phase(self, "caught")
	tell(self, "caught", { on = true, need = self.need, done = 0, left = self.tune.CAUGHT })
	say(self, line(self, "rad_cgt", if self.caughtBefore > 1 then 5 else 4), "radio")
end
local function stormOpen(self: Trip): number
	local n = 0
	for i = 1, 10 do
		n += if self.windows[i].open then 1 else 0
		n += if self.lamps[i] then 0 else 1
	end
	for _, r in self.riders do
		n += if r.want == "scared" then 1 else 0
	end
	return n
end
local function stormStep(self: Trip)
	if self.done >= self.need then
		for i = 1, 10 do
			if self.windows[i].open then
				window(self, i, false)
			end
		end
		self.lead = 0
		setLead(self, self.tune.FREE, "free")
		tell(self, "caught", { on = false, need = self.need, done = self.done, left = 0 })
		say(self, line(self, "rad_brk", 4), "radio")
		if self.back ~= self.leg then
			legStart(self, self.back)
		else
			self.dist = self.backDist
			phase(self, "road")
		end
		return
	end
	if self.t > self.till then
		Trip.finish(self, "storm")
		return
	end
	if self.t > self.stormAt then
		self.stormAt = self.t + 60 / self.need * 0.55
		if stormOpen(self) < #self.order * 2 + 1 then
			local kids = list(self, function(r: R)
				return r.want ~= "scared" and self.t > r.busy
			end)
			if #kids > 0 and self.rng:chance(0.45) then
				local r = self.rng:pick(kids)
				if r.with then
					calmDown(self, r)
				end
				want(self, r, "scared")
			else
				local n = self.rng:int(1, 10)
				for i = 0, 9 do
					local w = (n + i - 1) % 10 + 1
					if not self.windows[w].open then
						window(self, w, true)
						break
					end
				end
			end
		end
	end
end

function Trip.finish(self: Trip, why: string)
	if self.over then
		return
	end
	self.over = why
	self.speed = 0
	rope(self)
	phase(self, "over")
	if #self.photos == 0 then
		photo(self, "crew")
	end
	say(self, line(self, "rad_end", if why == "storm" then 3 else 6), "radio")
	tell(self, "over", { why = why, trip = self.plan.trip, kids = #self.home, photos = self.photos })
end
function Trip.arrive(self: Trip)
	self.finished = true
	self.leg = #self.plan.legs
	if #self.photos == 0 then
		photo(self, "home", "lantern")
	end
	phase(self, "workshop")
end

-- ---------------------------------------------------------------- the road
local function hardStop(self: Trip): (number, string)
	local l = self.plan.legs[self.leg]
	local length = Trip.length(self)
	if not self.troubleDone then
		return l.trouble.at * length, "trouble"
	end
	return length, "stop"
end
local function drives(self: Trip): boolean
	-- no card, no stop: the kid under the tree only waves
	local s = self.plan.legs[self.leg].stop
	return s.kind == "rescue" and not table.find(self.cards, s.card)
end
function Trip.passes(self: Trip): boolean
	return drives(self)
end

local function waveStep(self: Trip, l: any, length: number, dt: number)
	local w = l.wave
	local on = self.dist > w.from * length and self.dist < w.to * length
	if on ~= self.waving then
		self.waving = on
		tell(self, "wave", { on = on })
	end
	local k = w.kids[self.waveNext]
	if not k then
		return
	end
	local ahead = k.at * length - self.dist -- studs until it is at the door
	local reach = self.bus.CATCH_Z
	if ahead > reach then
		return
	end
	-- somebody in the open door with open arms
	local catcher: Member? = nil
	for _, u in self.order do
		local m = self.members[u]
		if m.arms and m.inside and near(self, m, self.bus.IN, 3) then
			catcher = m
		end
	end
	local x = self.bus.KERB_X - self.x * self.bus.LANE
	local wide = if self.parts.door then 1.2 else 0
	local close = x <= self.bus.CATCH_X + wide
	local function lands(how: string)
		self.waveNext += 1
		local r = board(self, k.wait, how)
		if r then
			if r.alien then
				r.alien.known = false
			end
			say(self, line(self, "k_stm", 8), r.rider.id)
		end
		if how == "jump" and catcher then
			photo(self, "caught", nil, catcher.user)
		end
	end
	if ahead > -reach then
		if close and catcher and self.speed <= self.tune.CATCH_SPEED + (if self.parts.door then 6 else 0) then
			lands("jump")
			self.climb = nil
		elseif close and not catcher and (self.climb or self.speed < 21) and (self.driver or self.climb) then
			-- the bus stands and the kid climbs in by itself
			self.climb = (self.climb or 0) + dt
			self.halt = true
			if self.climb > self.tune.CLIMB then
				lands("climb")
				self.climb = nil
			end
		end
	else
		self.waveNext += 1
		self.climb = nil
		tell(self, "miss", { id = k.wait.rider.id })
		local a = byId(self, k.wait.rider.id)
		if a then
			-- it gets on anyway: nobody saw it
			a.at, a.mode, a.next = self.bus.THINGS[5], "own", self.t + 4
			a.turns = { "thing", "copy" }
		else
			table.insert(self.missed, k.wait.rider.kid)
		end
	end
end

local function water(self: Trip, l: any, length: number)
	local c = l.change
	local at = self.dist / length
	-- 1 = pull to the boat, 2 = it changes, 3 = back: pull, 4 = done
	local function begin(to: string, step: number)
		self.changeStep = step
		self.pullTill = self.t + 5
		self.pullTo = to
		tell(self, "mode", { to = to, pull = "now" })
	end
	if self.changeStep == 0 and c and at > c.at then
		begin(c.to, 1)
	elseif self.changeStep == 2 and l.stop.level ~= self.water and at > 0.88 then
		begin(l.stop.level, 3)
	end
	if self.pullTo and self.t > self.pullTill then
		Trip.pull(self)
	end
end
function Trip.pull(self: Trip)
	if not self.pullTo then
		return
	end
	self.water, self.pullTo = self.pullTo, nil
	self.mode = if self.water == "dry" then "wheels" else "boat"
	self.changeStep += 1
	tell(self, "mode", { to = self.water, pull = "done" })
	if self.mode == "boat" then
		say(self, "rad_boat_01", "radio")
	end
end

local function roadStep(self: Trip, dt: number)
	local bus, tune = self.bus, self.tune
	local l = self.plan.legs[self.leg]
	local length = Trip.length(self)
	local m = self.driver and self.members[self.driver]
	local slow = m ~= nil and m.slow
	local top = if m then (if slow then bus.SLOW else bus.DRIVE) else bus.AUTO
	local target, what = hardStop(self)
	local pass = what == "stop" and drives(self)
	local left = target - self.dist
	if not pass then
		top = math.min(top, math.sqrt(math.max(0, 2 * tune.BRAKE * left)) + 1.5)
	end
	if self.halt then
		top = 0
		self.halt = false
	end
	local was = self.speed
	if self.speed < top then
		self.speed = math.min(top, self.speed + tune.SPEED_UP * dt)
	else
		self.speed = math.max(top, self.speed - (if pass or left > 60 then 40 else 60) * dt)
	end
	-- full speed to the pedal at once: whatever is not real holds on and squeaks
	if slow and was > 40 and not self.squeaked then
		self.squeaked = true
		Trip.squeak(self)
	elseif self.speed > 42 then
		self.squeaked = false
	end
	if m then
		self.x = math.clamp(self.x + m.steer * tune.STEER * dt, -1, 1)
	else
		self.x += (0 - self.x) * math.min(1, dt)
	end
	self.dist = math.min(self.dist + self.speed * dt, target)

	-- lead
	if slow and not self.climb then
		if self.slowFree > 0 then
			self.slowFree -= dt
		else
			self.lead += tune.SLOW * dt
		end
	elseif self.climb then
		self.lead += tune.STAND * dt * 0.5
	elseif m and self.speed > 30 then
		self.lead += math.max(tune.GAIN_LEAST, tune.GAIN - tune.GAIN_LESS * (self.plan.trip - 1)) * dt
	end
	self.lead = math.min(self.lead, tune.LEAD_MOST)

	-- what lies on the road
	local b = l.bumps[self.bumpNext]
	if b and self.dist > b.at * length then
		self.bumpNext += 1
		if math.abs(self.x - b.x) < tune.BUMP_WIDE and self.water == "dry" then
			tell(self, "bump", { k = 1 })
			setLead(self, tune.BUMP, "bump")
			Trip.squeak(self)
			for i, full in self.mugs do
				if full >= 1 then
					self.mugs[i], self.filling[i] = 0, false
					tell(self, "mug", { n = i, full = 0 })
					spill(self, bus.MUGS[i] + self.right * 3)
				end
			end
		end
	end
	if not self.dangerDone and not self.danger and self.dist > l.danger.at * length then
		dangerStart(self, l.danger)
	end
	dangers(self, dt)
	if self.phase ~= "road" then
		return
	end
	if l.wave then
		waveStep(self, l, length, dt)
	end
	water(self, l, length)

	-- where it leads
	local seconds = (length - self.dist) / math.max(self.speed, 25)
	if self.troubleDone then
		if not self.soonDone and seconds < tune.SOON then
			self.soonDone = true
			tell(self, "soon", { leg = self.leg })
			-- who dozes before its own stop
			for _, r in list(self) do
				if l.stop.kind == "home" and getsOff(self, r, l.stop) and not r.alien and not r.want then
					if self.rng:chance(tune.ASLEEP) then
						want(self, r, "asleep")
					end
				end
			end
		end
		if not self.upDone and seconds < tune.UP then
			self.upDone = true
			for _, r in list(self) do
				if getsOff(self, r, l.stop) then
					standUp(self, r)
				end
			end
		end
	end
	if self.dist >= target - 0.3 then
		if what == "trouble" then
			self.speed = 0
			self.work = { id = l.trouble.id, done = 0 }
			Trip.wheel(self, nil)
			setDoor(self, true)
			phase(self, "trouble")
			tell(self, "trouble", { id = l.trouble.id, on = true })
		elseif pass then
			table.insert(self.missed, l.stop.card)
			for _, w in l.stop.waiting do
				tell(self, "miss", { id = w.rider.id })
			end
			local v = self.speed
			legStart(self, self.leg + 1)
			self.speed = v
		else
			stopStart(self)
		end
	end
end
function Trip.squeak(self: Trip)
	for _, a in self.aliens do
		if a.mode == "kid" or a.mode == "thing" then
			tell(self, "squeak", { at = a.at })
		end
	end
end

local function troubleStep(self: Trip)
	if self.ropeAt then
		if self.t > self.ropeAt then
			self.ropeAt = nil
			self.troubleDone = true
			tell(self, "trouble", { id = self.work.id, on = false })
			self.work = nil
			setDoor(self, false)
			phase(self, "road")
		end
		return
	end
	if self.hornAt and self.t > self.hornAt then
		self.hornAt = nil
		rope(self)
	end
	if self.work.done >= 1 then
		if not self.workHorn then
			-- it is done: whoever still stands there after six seconds flies in
			self.workHorn = self.t + 6
		end
		if allInside(self) or self.t > self.workHorn then
			local all = allInside(self)
			rope(self)
			self.ropeAt = self.t + (if all then 0.5 else 1.2)
			self.workHorn = nil
		end
	end
end

local function workshopStep(self: Trip)
	if self.finished then
		return
	end
	if self.ropeAt then
		if self.t > self.ropeAt then
			self.ropeAt = nil
			legStart(self, 1)
		end
		return
	end
	-- all inside and somebody at the wheel; nobody waits longer than a minute for somebody else
	if self.driver and self.carried == nil then
		local all = allInside(self)
		if all and self.t - self.driverAt > 1.2 or self.t - self.since > 60 and self.t - self.driverAt > 3 then
			rope(self)
			self.ropeAt = self.t + (if all then 0.3 else 1.2)
		end
	end
end

-- ---------------------------------------------------------------- things that take time
local function lampNear(self: Trip, n: number): V
	return self.bus.LAMPS[n]
end
local function split(job: string): (string, string)
	local a, b = string.match(job, "^(%a+):?(.*)$")
	return a or "", b or ""
end
-- how long, where, and may it be done now?
local function holdOf(self: Trip, m: Member?, job: string): (number, V?, number)
	local kind, rest = split(job)
	local n = tonumber(rest)
	if kind == "kid" and n then
		local r = self.riders[n]
		if r and (r.want == "scared" or r.want == "fight") then
			return self.tune.SIT, seatAt(self, r.seat), 5
		elseif r and r.want == "asleep" then
			return self.tune.WAKE, seatAt(self, r.seat), 5
		end
	elseif kind == "fire" then
		local d = self.danger
		if d and d.id == "fire" and (not m or m.item == "extinguisher") then
			return self.tune.SPRAY, self.bus.TEA.Position, 7
		end
	elseif kind == "lamp" and n and self.lamps[n] == false then
		if self.phase == "caught" or self.t > self.relit + self.tune.RELIGHT then
			return if self.parts.lamps then 2 else 3, lampNear(self, n), 5
		end
	elseif kind == "mess" and n and (not m or m.item == "mop") then
		for _, x in self.mess do
			if x.id == n then
				return 1.5, x.at, 5
			end
		end
	elseif kind == "lever" and self.pullTo then
		return 1, self.bus.LEVER.Position, 5
	elseif kind == "work" and self.phase == "trouble" and (n == 1 or n == 2) and self.work.done < 1 then
		return self.tune.WORK / (if self.parts.winch then self.tune.WINCH else 1), self.bus.HANDLES[n], 5
	end
	return 0, nil, 0
end
local function finished(self: Trip, job: string, by: number)
	local kind, rest = split(job)
	local n = tonumber(rest) :: number
	if kind == "kid" then
		local r = self.riders[n]
		local what = r.want
		if what == "fight" then
			calmDown(self, r)
		else
			want(self, r, nil)
		end
		if what ~= "asleep" then
			r.mood = math.min(1, r.mood + self.tune.CARE)
			tell(self, "care", { id = n, item = what, by = by })
		end
		if what == "scared" then
			stormJob(self)
		end
	elseif kind == "fire" then
		dangerEnd(self, true, by)
	elseif kind == "lamp" then
		if self.phase ~= "caught" then
			self.relit = self.t
		end
		light(self, n, "hand")
		stormJob(self)
	elseif kind == "mess" then
		for i, x in self.mess do
			if x.id == n then
				table.remove(self.mess, i)
				tell(self, "clean", { id = n })
				break
			end
		end
	elseif kind == "lever" then
		Trip.pull(self)
	elseif kind == "work" then
		self.work.done = 1
	end
end
local function holds(self: Trip, dt: number)
	local work = 0
	local workers = {}
	for job, h in self.holds do
		if self.holds[job] ~= h then
			continue
		end
		local n, by = 0, {}
		local need = 0
		for user in h.by do
			local m = self.members[user]
			local seconds, at, range = holdOf(self, m, job)
			if m and at and seconds > 0 and self.t > m.sticky and near(self, m, at, range) and n < 2 then
				n += 1
				need = seconds
				table.insert(by, user)
				m.last = self.t
			end
		end
		if n > 0 then
			if string.sub(job, 1, 4) == "work" then
				work += n / need
				for _, u in by do
					table.insert(workers, u)
				end
			else
				h.done += n * dt / need
				if self.t > h.told then
					h.told = self.t + 0.2
					tell(self, "work", { job = job, done = math.min(h.done, 1), by = by })
				end
				if h.done >= 1 then
					self.holds[job] = nil
					finished(self, job, by[1])
				end
			end
		end
	end
	if work > 0 and self.work then
		-- a third one is never needed
		local most = 2 * (if self.parts.winch then self.tune.WINCH else 1) / self.tune.WORK
		self.work.done = math.min(1, self.work.done + math.min(work, most) * dt)
		if self.t > (self.workTold or 0) or self.work.done >= 1 then
			self.workTold = self.t + 0.2
			tell(self, "work", { job = "work", done = self.work.done, by = workers })
		end
	end
end

-- ---------------------------------------------------------------- short things
local function use(self: Trip, m: Member, job: string)
	local kind, rest = split(job)
	local n = tonumber(rest)
	local bus = self.bus
	local function no()
		tell(self, "no", { job = job }, m.user)
	end
	if self.t < m.sticky and kind ~= "horn" then
		no()
	elseif kind == "wave" or kind == "stop" then
		if self.phase ~= "stop" or not n then
			return
		end
		for spot = 1, 3 do
			local c = self.spots[spot]
			if c and c.w.rider.id == n and near(self, m, bus.CARD_SPOTS[spot], 8) then
				if kind == "wave" then
					comeIn(self, spot, "wave")
					return
				end
				local a = byId(self, n)
				if a then
					-- it pops into its own shape, throws the card and jumps over your head into the bus
					self.spots[spot] = nil
					self.boardAt = self.t
					a.mode, a.next, a.rider, a.known = "own", self.t + self.tune.CHANGE, c.w.rider, true
					a.at = seatAt(self, self.rng:int(5, 12))
					self.stats.doorStops += 1
					self.stats.hunts += 1
					tell(self, "pop", { id = n, by = m.user, card = c.w.card.kid })
					if a.real and not table.find(self.cards, a.real) then
						table.insert(self.cards, a.real)
						say(self, line(self, "rad_kid", 5), "radio")
					end
					cards(self)
				elseif not c.stopped then
					c.stopped, c.since = true, self.t
					say(self, line(self, "k_acc", 8), n)
				end
			end
		end
	elseif kind == "kid" and n then
		local r = self.riders[n]
		if not r or not near(self, m, seatAt(self, r.seat), 5) or (m.item ~= "blanket" and m.item ~= "cocoa") then
			return no()
		end
		local item = m.item :: string
		carry(self, m, nil)
		if r.alien then
			r.alien.known = true
			tell(self, "odd", { id = n, item = item, by = m.user })
		else
			tell(self, "care", { id = n, item = item, by = m.user })
		end
		if item == "blanket" then
			r.blanket = true
		end
		if (r.want == "cold" and item == "blanket") or (r.want == "thirsty" and item == "cocoa") then
			r.mood = math.min(1, r.mood + self.tune.CARE)
			want(self, r, nil)
		else
			r.mood = math.min(1, r.mood + 0.05)
		end
	elseif kind == "grab" then
		if string.sub(rest, 1, 1) == "t" then
			grab(self, m, nil, tonumber(string.sub(rest, 2)))
		elseif n then
			grab(self, m, n)
		end
	elseif kind == "box" then
		if m.item ~= "alien" or not near(self, m, bus.LOST_BOX.Position, 5) then
			return no()
		end
		local a = byId(self, m.itemId :: number) :: Alien
		a.mode = "boxed"
		self.boxed += 1
		self.stats.boxed += 1
		self.coins += self.tune.PAY.box
		carry(self, m, nil)
		photo(self, "boxed", nil, m.user)
		tell(self, "boxed", { n = self.boxed })
		setLead(self, self.tune.BOX, "box")
		say(self, line(self, "a_box", 8), "box")
	elseif kind == "blanket" or kind == "mop" or kind == "broom" then
		local at = if kind == "blanket" then bus.BLANKETS.Position else bus.BROOM.Position
		if not near(self, m, at, 5) then
			return no()
		end
		if m.item == kind then
			carry(self, m, nil)
		elseif m.item ~= "alien" then
			drop(self, m)
			carry(self, m, kind)
		else
			no()
		end
	elseif kind == "ext" and n then
		if m.item == "extinguisher" then
			carry(self, m, nil)
			return
		end
		for _, th in self.things do
			if th.id == n then
				if not near(self, m, bus.THINGS[th.spot], 5) or m.item == "alien" then
					return no()
				end
				for _, a in self.aliens do
					if a.thing == th then
						-- it wriggles
						grab(self, m, nil, n)
						return
					end
				end
				drop(self, m)
				carry(self, m, "extinguisher", n)
				return
			end
		end
	elseif kind == "mug" and (n == 1 or n == 2) then
		if not near(self, m, bus.MUGS[n], 5) or self.t < (self.noCocoa or 0) then
			return no()
		end
		if self.mugs[n] >= 1 then
			if m.item == "alien" then
				return no()
			end
			drop(self, m)
			self.mugs[n] = 0
			tell(self, "mug", { n = n, full = 0 })
			carry(self, m, "cocoa")
		elseif not self.filling[n] then
			self.filling[n] = true
		end
	elseif kind == "window" and n and self.windows[n] then
		if not near(self, m, bus.WINDOWS[n].at.Position, 5) then
			return no()
		end
		local d = self.danger
		if self.windows[n].open then
			window(self, n, false)
			stormJob(self)
		elseif d and d.id == "tapper" and d.n == n then
			window(self, n, true)
		end
	elseif kind == "curtain" and n and self.windows[n] then
		if not near(self, m, bus.WINDOWS[n].at.Position, 5) then
			return no()
		end
		if self.danger and self.danger.n == n then
			self.danger.by = m.user
		end
		local to = not self.windows[n].curtain
		window(self, n, nil, to)
		if self.parts.curtains then
			-- the good ones run along the whole side
			for i, w in bus.WINDOWS do
				if i ~= n and w.side == bus.WINDOWS[n].side then
					window(self, i, nil, to)
				end
			end
		end
	elseif kind == "switch" then
		if near(self, m, bus.LIGHT_SWITCH.Position, 5) then
			self.lit = not self.lit
			tell(self, "light", { on = self.lit })
		end
	elseif kind == "bell" then
		if (self.small.bell or 0) > 0 and near(self, m, bus.DRIVER.Position, 7) then
			self.small.bell -= 1
			for _, r in self.riders do
				if r.want == "asleep" then
					want(self, r, nil)
				end
			end
		end
	elseif kind == "horn" then
		if self.driver ~= m.user or (self.hornTold or 0) > self.t - 1 then
			return
		end
		self.hornTold = self.t
		local seconds = if self.parts.horns then 1.5 else self.tune.HORN
		if (self.phase == "stop" or self.phase == "trouble") and not self.hornAt and not self.ropeAt then
			self.hornAt = self.t + seconds
			tell(self, "horn", { seconds = seconds })
		else
			tell(self, "horn", { seconds = 0 })
		end
	elseif kind == "free" then
		local o = n and self.members[n]
		if o and o.at and near(self, m, o.at, 6) and o.sticky > self.t then
			o.sticky = 0
			tell(self, "wrong", { by = o.user, sticky = 0 })
		end
	end
end

function Trip.act(self: Trip, user: number, topic: any, a: any, b: any)
	local m = self.members[user]
	if not m or m.late or type(topic) ~= "string" then
		return
	end
	m.last = self.t
	if topic == "wheel" then
		if a == true then
			local d = self.driver
			if d == user or m.item == "alien" or not near(self, m, self.bus.DRIVER.Position, 7) then
				return
			end
			if d and self.t - self.driverSince < self.tune.IDLE then
				tell(self, "no", { job = "wheel" }, user)
				return
			end
			if self.phase == "over" or (self.phase == "stop" and self.ropeAt) then
				return
			end
			drop(self, m)
			Trip.wheel(self, user)
		elseif self.driver == user then
			Trip.wheel(self, nil)
		end
	elseif topic == "use" and type(a) == "string" and #a < 32 then
		if self.phase ~= "over" and (self.driver ~= user or a == "horn" or a == "bell") then
			use(self, m, a)
		end
	elseif topic == "hold" and type(a) == "string" and #a < 32 then
		local h = self.holds[a]
		if b == true then
			local seconds, at, range = holdOf(self, m, a)
			if
				self.driver == user and a ~= "lever"
				or not at
				or seconds <= 0
				or not near(self, m, at, range)
				or self.t < m.sticky
			then
				tell(self, "no", { job = a }, user)
				return
			end
			for job, o in self.holds do
				if job ~= a then
					o.by[user] = nil
				end
			end
			if not h then
				h = { done = 0, by = {}, told = 0 }
				self.holds[a] = h
			end
			h.by[user] = true
		elseif h then
			h.by[user] = nil
			if next(h.by) == nil and a ~= "work:1" and a ~= "work:2" then
				self.holds[a] = nil
				tell(self, "work", { job = a, done = 0, by = {} })
			end
		end
	elseif topic == "point" and typeof(a) == typeof(self.bus.IN) then
		if self.t - (self.pointed and self.pointed[user] or -9) > 0.5 then
			self.pointed = self.pointed or {}
			self.pointed[user] = self.t
			tell(self, "point", { user = user, at = a })
		end
	elseif topic == "doubt" and type(a) == "number" and self.riders[a] then
		self.doubts = self.doubts or {}
		self.doubts[a] = if self.doubts[a] then nil else user
		tell(self, "doubt", { id = a, by = user, on = self.doubts[a] ~= nil })
	end
end

-- ---------------------------------------------------------------- the clock
function Trip.step(self: Trip, dt: number): { Event }
	self.t += dt
	if self.right == nil then
		self.right = self.bus.HANDLES[2] - self.bus.HANDLES[1]
		self.right /= 12
		self.quiet = self.t
	end
	for _, u in self.order do
		local m = self.members[u]
		if m.late and self.t > m.late then
			m.late = nil
			m.inside, m.at = true, self.bus.BACK_LOCK.Position
			tell(self, "rope", { user = u, how = "back" })
		end
	end
	local p = self.phase
	if p == "workshop" then
		workshopStep(self)
	elseif p ~= "over" and #self.order > 0 then
		holds(self, dt)
		if self.phase == "road" then
			roadStep(self, dt)
		elseif self.phase == "stop" then
			stopStep(self)
		elseif self.phase == "trouble" then
			troubleStep(self)
		elseif self.phase == "caught" then
			self.speed += (34 - self.speed) * math.min(1, dt)
			stormStep(self)
		end
		if self.phase == "stop" or self.phase == "trouble" then
			self.lead += self.tune.STAND * dt
		end
		if self.phase ~= "over" and self.phase ~= "workshop" then
			aliens(self)
			wishes(self, dt)
			-- the machine
			for i = 1, 2 do
				if self.filling[i] and self.mugs[i] < 1 then
					self.mugs[i] = math.min(1, self.mugs[i] + dt / (if self.parts.cocoa2 then 1.5 else 3))
					if self.mugs[i] >= 1 then
						self.filling[i] = false
					end
					if self.t > (self.mugTold or 0) or self.mugs[i] >= 1 then
						self.mugTold = self.t + 0.25
						tell(self, "mug", { n = i, full = self.mugs[i] })
					end
				end
			end
		end
		if self.phase == "road" or self.phase == "stop" or self.phase == "trouble" then
			-- a calm minute brings courage back
			if self.t - self.calm > (if self.parts.lamps then self.tune.CALM_LAMPS else self.tune.CALM) then
				self.calm = self.t
				for n = 1, 10 do
					if not self.lamps[n] then
						light(self, n, "calm")
						break
					end
				end
			end
			if self.lead < 15 and not self.low then
				self.low = true
				say(self, line(self, "rad_low", 5), "radio")
			elseif self.lead > 25 then
				self.low = false
			end
			if self.lead <= 0 then
				catch(self)
			end
		end
		if self.t > self.moodAt then
			self.moodAt = self.t + 2
			local moods = {}
			for id, r in self.riders do
				local row = self.bus.SEATS[r.seat].row
				if self.windows[row].open or self.windows[row + 5].open then
					r.mood = math.max(0, r.mood - 0.02)
				end
				moods[tostring(id)] = math.floor(r.mood * 100) / 100
			end
			tell(self, "moods", moods)
		end
	end
	local events = self.out
	self.out = {}
	return events
end

function Trip.drive(self: Trip): any
	return { leg = self.leg, dist = self.dist, speed = self.speed, x = self.x, lead = self.lead }
end

function Trip.state(self: Trip): any
	local riders, home = {}, {}
	for _, r in list(self) do
		table.insert(riders, {
			rider = r.rider,
			seat = r.seat,
			mood = r.mood,
			want = r.want,
			with = r.with,
			blanket = r.blanket,
		})
	end
	for _, h in self.home do
		table.insert(home, h.id)
	end
	local d = self.danger
	return {
		phase = self.phase,
		since = self.since,
		leg = if self.finished then 0 else self.leg,
		dist = self.dist,
		mode = self.mode,
		lead = self.lead,
		lamps = table.clone(self.lamps),
		lit = self.lit,
		door = self.door,
		windows = self.windows,
		riders = riders,
		things = self.things,
		mugs = self.mugs,
		mess = self.mess,
		leaks = {},
		boxed = self.boxed,
		cards = self.cards,
		home = home,
		crew = Trip.crewList(self),
		driver = self.driver,
		parts = self.parts,
		paint = self.paint,
		small = self.small,
		work = self.work,
		danger = d and { id = d.id, at = d.since },
		coins = 0,
		reached = self.reached,
	}
end

-- only for the tester panel
function Trip.test(self: Trip, what: string, value: any): boolean
	if what == "alien" then
		for _, a in self.aliens do
			if a.mode == "away" or a.mode == "boxed" or a.mode == "gone" then
				a.mode, a.at = "own", self.bus.THINGS[5]
				a.turns, a.turn = { value or "copy", "thing" }, 0
				a.next = self.t
				return true
			end
		end
	elseif what == "mischief" then
		for _, a in self.aliens do
			a.mischief = 0
		end
		self.quiet = 0
	elseif what == "danger" and self.phase == "road" and not self.danger then
		dangerStart(self, { id = value, kid = "kid_03" })
	elseif what == "want" then
		for _, r in list(self) do
			if not r.want then
				want(self, r, value)
				break
			end
		end
	elseif what == "lamp" then
		self.lost = {}
		Trip.loseLamp(self, "danger")
	elseif what == "lead" then
		self.lead = value
	elseif what == "skip" and self.phase == "road" then
		self.dist = math.max(self.dist, hardStop(self) - 200)
	else
		return false
	end
	return true
end

return Trip
