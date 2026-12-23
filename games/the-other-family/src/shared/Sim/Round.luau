--!strict
--[[ One round: who is where, what every thing does, who was frightened by what, who keeps the house.
Runs on the server and in the tests. Time is seconds since the start. Families are 1 (autumn) and 2 (winter).

  local r = Round.new({ seed = 1, people = { { name = "You", family = 1 }, { name = "Ada", family = 1, bot = true } }, think = Bots.think })
  Round.pose(r, id, cell, x, z, yaw, pitch)   a real player moved (the server has checked it)
  Round.use(r, id, thing)                     press the button at a thing; returns true if something happened
  Round.bump(r, id, door)                     walked into a shut door
  Round.lantern(r, id, on)
  Round.step(r, dt)
  Round.drain(r) -> { Event }                 everything that happened since the last call

Nothing in here knows what anything looks like. ]]
local Config = require("../Config")
local Fright = require("./Fright")
local House = require("./House")
local Rng = require("./Rng")

local Round = {}

export type Person = {
	id: number,
	name: string,
	family: number,
	bot: boolean,
	skill: number, -- bots: 0 = clumsy, 1 = very good
	style: string, -- bots: "patient" or "rattle"
	cell: string,
	x: number,
	z: number,
	yaw: number,
	pitch: number,
	speed: number, -- how fast it moves right now, for the walk
	lantern: boolean,
	carry: string?,
	nerve: number,
	out: number?, -- outside until then
	shaken: number, -- cannot light the lantern until then
	strong: number, -- when the last strong fright was
	used: number,
	best: number, -- strongest fright given
	given: number, -- strong frights given
	taken: number,
	sign: number, -- when it last saw or heard anything of the others
	gap: number, -- longest time without
	firstSign: number?,
	stood: number, -- seconds without moving
	gave: number, -- when it last gave a strong fright
	board: number?,
	was: string, -- the cell of the last step
	printX: number,
	printZ: number,
	breath: number,
	mind: Mind?, -- the bot's own
}
export type State = {
	id: string,
	on: boolean,
	busy: number,
	used: number,
	held: number?,
	cell: string, -- only things that can be carried move
	x: number,
	z: number,
	h: number, -- over the floor
	yaw: number,
	vx: number,
	vz: number,
	vh: number,
	moving: boolean,
	by: number, -- family that moved it last
	last: { [number]: number }, -- person -> when it frightened them
}
-- what a bot wants to be told
export type Mind = {
	saw: (Round, Person, Person) -> (),
	heard: (Round, Person, string, number, number, string) -> (),
	frightened: (Round, Person, number, number, number, boolean) -> (),
	hit: (Round, Person, number, boolean) -> (),
	[string]: any,
}
type Glimpse = { t: number, best: number, why: string }
export type Moment = {
	thing: string,
	family: number,
	by: number,
	power: number,
	till: number,
	quiet: number,
	seen: { [number]: Glimpse },
	done: { [number]: boolean },
	float: boolean,
}
export type Scare = {
	t: number,
	family: number, -- who did it
	by: number,
	victim: number,
	thing: string,
	strength: number,
	strong: boolean,
	float: boolean,
}
export type Event = { k: string, [string]: any }
export type Clip = {
	scare: Scare,
	from: number, -- time of the first frame
	frames: { any },
	before: { [string]: boolean }, -- on or off at the start
	uses: { { t: number, id: string, on: boolean, family: number } },
	spots: { any }, -- where the two stood at that moment, as in a frame: first who did it, then who saw it
}
export type Round = {
	t: number,
	seconds: number,
	over: boolean,
	winner: number,
	why: string,
	rng: any,
	people: { Person },
	things: { [string]: State },
	order: { string },
	moments: { Moment },
	floats: { [string]: Moment },
	hush: { { [string]: number } },
	rung: { number }, -- when the bell last rang for each family
	score: { number },
	scares: { Scare },
	best: Scare?,
	clips: { [number]: Clip }, -- 0 = the best fright of the round, id = the best one a real player gave
	film: { { at: number, key: number, scare: Scare } }, -- still running
	events: { Event },
	prints: number,
	record: boolean,
	frames: { any },
	uses: { { t: number, id: string, on: boolean, family: number } },
	think: ((Round, Person, number) -> ())?,
	opening: { [number]: Opening }, -- bot -> what it does first
	ticks: number,
	shut: (string) -> boolean,
}
export type Seat = { name: string, family: number, bot: boolean?, skill: number?, style: string? }
export type Options = {
	seed: number,
	people: { Seat },
	think: ((Round, Person, number) -> ())?,
	extras: { string }?, -- things that only come after some rounds
	seconds: number?,
	record: boolean?,
}

type Start = { cell: string, x: number, z: number }
-- The first of each family is the place of a real player: something that rocks stands right in front, a doorway behind it.
local STARTS: { { Start } } = {
	{
		{ cell = "hall", x = 41, z = 10 },
		{ cell = "landing", x = 40, z = 14 },
		{ cell = "parlour", x = 68, z = 7 },
		{ cell = "bedroom", x = 79, z = 15 },
	},
	{
		{ cell = "nursery", x = 14, z = 10 },
		{ cell = "kitchen", x = 20, z = 15 },
		{ cell = "bedroom", x = 66, z = 14 },
		{ cell = "parlour", x = 76, z = 16 },
	},
}
-- The first seconds of a real player: somebody of the others comes in with a light, stops and looks at the thing in front
-- of the player. Nobody has to explain the game then.
export type Opening = { cell: string, x: number, z: number, thing: string }
local OPENING: { Opening } = {
	{ cell = "hall", x = 34, z = 13, thing = "rocking" },
	{ cell = "nursery", x = 11, z = 13.5, thing = "horse" },
}
local FACING = { 1.35, 1.2 }

function Round.new(o: Options): Round
	local r: Round = {
		t = 0,
		seconds = o.seconds or Config.Seconds,
		over = false,
		winner = 0,
		why = "",
		rng = Rng.new(o.seed),
		people = {},
		things = {},
		order = {},
		moments = {},
		floats = {},
		hush = { {}, {} },
		rung = { -99, -99 },
		score = { 0, 0 },
		scares = {},
		best = nil,
		clips = {},
		film = {},
		events = {},
		prints = 0,
		record = o.record == true,
		frames = {},
		uses = {},
		think = o.think,
		opening = {},
		ticks = 0,
		shut = function()
			return false
		end,
	}
	for _, t in House.things do
		if not t.extra or (o.extras and table.find(o.extras, t.id)) then
			r.things[t.id] = {
				id = t.id,
				on = t.on,
				busy = 0,
				used = -99,
				held = nil,
				cell = t.cell,
				x = t.x,
				z = t.z,
				h = t.y,
				yaw = t.yaw,
				vx = 0,
				vz = 0,
				vh = 0,
				moving = false,
				by = 0,
				last = {},
			}
			table.insert(r.order, t.id)
		end
	end
	r.shut = function(door: string): boolean
		local s = r.things[door]
		return s == nil or not s.on -- the front door is no thing: always shut
	end
	for _, c in House.list do
		r.hush[1][c.id], r.hush[2][c.id] = -Config.Quiet, -Config.Quiet
	end
	local count = { 0, 0 }
	for i, p in o.people do
		count[p.family] += 1
		local s = STARTS[p.family][(count[p.family] - 1) % 4 + 1]
		r.people[i] = {
			id = i,
			name = p.name,
			family = p.family,
			bot = p.bot == true,
			skill = p.skill or 0.6,
			style = p.style or "patient",
			cell = s.cell,
			x = s.x,
			z = s.z,
			yaw = r.rng:next() * 6.28,
			pitch = 0,
			speed = 0,
			lantern = true,
			carry = nil,
			nerve = Config.Nerve,
			out = nil,
			shaken = 0,
			strong = -99,
			used = -9,
			best = 0,
			given = 0,
			taken = 0,
			sign = 0,
			gap = 0,
			firstSign = nil,
			stood = 0,
			gave = -99,
			board = nil,
			was = s.cell,
			printX = 0,
			printZ = 0,
			breath = -99,
			mind = nil,
		}
		if not p.bot then
			r.people[i].yaw = FACING[p.family]
		end
	end
	for f = 1, 2 do
		local real, guest = false, nil :: Person?
		for _, p in r.people do
			if p.family == f and not p.bot then
				real = true
			elseif p.family ~= f and p.bot and not guest then
				guest = p
			end
		end
		if real and guest then
			r.opening[guest.id] = OPENING[f]
		end
	end
	return r
end

-- ------------------------------------------------------------------------------------------------ looking
function Round.light(r: Round, cell: string): number
	local n, lit = 0, 0
	for _, t in House.things do
		if t.cell == cell and (t.kind == "lamp" or t.kind == "fire") then
			n += 1
			if r.things[t.id].on then
				lit += 1
			end
		end
	end
	return if n == 0 then 0.35 else lit / n
end

local function lookDegrees(p: Person, dx: number, dy: number, dz: number, d: number): number
	if d < 0.5 then
		return 0
	end
	local cp = math.cos(p.pitch)
	local fx, fy, fz = -math.sin(p.yaw) * cp, math.sin(p.pitch), -math.cos(p.yaw) * cp
	return math.deg(math.acos(math.clamp((fx * dx + fy * dy + fz * dz) / d, -1, 1)))
end

local function sightThing(
	r: Round,
	p: Person,
	cell: string,
	x: number,
	z: number,
	y: number,
	door: boolean,
	id: string
): boolean
	local eye = House.floor(p.cell, p.x) + Config.Eye
	if door then
		for _, o in House.openings do
			if o.door == id then
				return House.sight(p.cell, p.x, p.z, eye, o.a, x, z, y, r.shut)
					or House.sight(p.cell, p.x, p.z, eye, o.b, x, z, y, r.shut)
			end
		end
	end
	return House.sight(p.cell, p.x, p.z, eye, cell, x, z, y, r.shut)
end

-- distance and degrees from the middle of p's view, or nil if a wall is between
function Round.sees(r: Round, p: Person, id: string): (number?, number)
	local s, t = r.things[id], House.thing[id]
	local y = House.floor(s.cell, s.x) + s.h
	local eye = House.floor(p.cell, p.x) + Config.Eye
	local dx, dy, dz = s.x - p.x, y - eye, s.z - p.z
	local d = math.sqrt(dx * dx + dy * dy + dz * dz)
	local deg = lookDegrees(p, dx, dy, dz, d)
	if d > 60 or not sightThing(r, p, s.cell, s.x, s.z, y, t.kind == "door", id) then
		return nil, 180
	end
	return d, deg
end

function Round.quiet(r: Round, family: number, cell: string): number
	return r.t - r.hush[family][cell]
end

function Round.power(r: Round, id: string): number
	local m = Config.Moments[House.thing[id].kind]
	return if r.things[id].on then m[5] else m[2]
end

function Round.strength(r: Round, victim: Person, id: string, power: number, quiet: number): (number, string)
	local d, deg = Round.sees(r, victim, id)
	if not d or deg > Config.Edge then
		return 0, ""
	end
	local s = r.things[id]
	return Fright.strength({
		power = power,
		distance = d,
		degrees = deg,
		light = Round.light(r, victim.cell),
		lantern = victim.lantern,
		quiet = quiet,
		rest = r.t - victim.strong,
		again = r.t - (s.last[victim.id] or -99),
	})
end

-- ------------------------------------------------------------------------------------------------ what happened
local function tell(r: Round, e: Event)
	table.insert(r.events, e)
end

function Round.drain(r: Round): { Event }
	local e = r.events
	r.events = {}
	return e
end

local function sign(r: Round, p: Person)
	p.gap = math.max(p.gap, r.t - p.sign)
	p.sign = r.t
	p.firstSign = p.firstSign or r.t
end

-- heard: a loud thing over three rooms, a quiet one next door
function Round.hears(p: Person, cell: string, loud: boolean): boolean
	return (House.steps[p.cell][cell] or 9) <= (if loud then 3 else 1)
end

local function noise(r: Round, family: number, cell: string, x: number, z: number, loud: boolean, what: string)
	for _, p in r.people do
		if p.family ~= family and not p.out and Round.hears(p, cell, loud) then
			sign(r, p)
			local m = p.mind
			if m then
				m.heard(r, p, cell, x, z, what)
			end
		end
	end
end

-- this room is no longer quiet for the family that made the noise
local function stir(r: Round, family: number, cell: string, loud: boolean)
	local h = r.hush[family]
	h[cell] = r.t
	if loud then
		for _, w in House.cells[cell].ways do
			h[w.to] = math.max(h[w.to], r.t - Config.Quiet * 0.6)
		end
	end
end

local function drop(r: Round, p: Person, vx: number, vz: number, vh: number)
	local id = p.carry
	if not id then
		return
	end
	local s = r.things[id]
	p.carry = nil
	s.held = nil
	s.moving = true
	s.vx, s.vz, s.vh = vx, vz, vh
	r.floats[id] = nil
end

local function runOut(r: Round, p: Person)
	drop(r, p, 0, 0, 2)
	p.out = r.t + Config.Out
	p.lantern = false
	p.cell, p.x, p.z, p.yaw, p.pitch = "porch", 43, -7, math.pi, 0.1
	p.speed = 0
	tell(r, { k = "out", id = p.id, family = p.family, till = p.out })
	noise(r, p.family, "hall", 43, 0, true, "front")
	local all = true
	for _, q in r.people do
		if q.family == p.family and not q.out then
			all = false
		end
	end
	if all then
		r.over, r.winner, r.why = true, 3 - p.family, "out"
	end
end

local function frighten(r: Round, m: Moment, p: Person, strength: number, why: string)
	local s = r.things[m.thing]
	local by = r.people[m.by]
	local strong = strength >= Config.Strong
	if strength >= 25 then
		s.last[p.id] = r.t -- a glimpse from far away does not use it up
	end
	local scare: Scare = {
		t = r.t,
		family = m.family,
		by = m.by,
		victim = p.id,
		thing = m.thing,
		strength = strength,
		strong = strong,
		float = m.float,
	}
	table.insert(r.scares, scare)
	by.best = math.max(by.best, strength)
	local fell = false
	if strong then
		p.strong = r.t
		p.nerve -= 1
		p.taken += 1
		by.given += 1
		by.gave = r.t
		r.score[m.family] += 1
		if p.lantern then
			p.lantern = false
			fell = true
		end
		p.shaken = r.t + Config.Shaken
		if not r.best or strength > (r.best :: Scare).strength then
			r.best = scare
			table.insert(r.film, { at = r.t + 2.2, key = 0, scare = scare })
		end
		if not by.bot and strength >= by.best then
			table.insert(r.film, { at = r.t + 2.2, key = by.id, scare = scare })
		end
	end
	tell(r, {
		k = "fright",
		by = m.by,
		family = m.family,
		victim = p.id,
		thing = m.thing,
		strength = strength,
		strong = strong,
		why = why,
		nerve = p.nerve,
		fell = fell,
	})
	local mind = p.mind
	if mind then
		mind.frightened(r, p, s.x, s.z, strength, strong)
	end
	local other = by.mind
	if other then
		other.hit(r, by, strength, strong)
	end
	if strong and p.nerve <= 0 then
		runOut(r, p)
	end
end

local function open(r: Round, p: Person, id: string, power: number, seconds: number, quiet: number)
	local m: Moment = {
		thing = id,
		family = p.family,
		by = p.id,
		power = power,
		till = r.t + seconds,
		quiet = quiet,
		seen = {},
		done = {},
		float = false,
	}
	table.insert(r.moments, m)
end

-- how long a look may still get better: a strong one counts at once, from the corner of the eye you have time to turn round
local function settle(g: Glimpse): number
	return if g.best >= Config.Strong then Config.Settle else Config.SettleWeak
end

-- everybody of the other family who has it in view; the best look counts
local function look(r: Round, m: Moment, quiet: number): boolean
	local any = false
	for _, p in r.people do
		if p.family ~= m.family and not p.out and not m.done[p.id] then
			local g = m.seen[p.id]
			local s, why = Round.strength(r, p, m.thing, m.power, quiet)
			if s > 0 then
				if not g then
					g = { t = r.t, best = s, why = why }
					m.seen[p.id] = g
				elseif s > g.best then
					g.best, g.why = s, why
				end
			end
			if g and r.t - g.t >= settle(g) then
				m.done[p.id] = true
				sign(r, p)
				any = true
				frighten(r, m, p, g.best, g.why)
				if r.over then
					return true
				end
			end
		end
	end
	return any
end

-- ------------------------------------------------------------------------------------------------ doing things
function Round.canUse(r: Round, p: Person, id: string): boolean
	local s, t = r.things[id], House.thing[id]
	if not s or p.out or r.over or r.t - p.used < Config.UseEvery then
		return false
	end
	if p.carry then
		return p.carry == id
	end
	if s.held or s.moving or r.t < s.busy or (t.kind == "flour" and s.on) then
		return false
	end
	local dx, dz = s.x - p.x, s.z - p.z
	if dx * dx + dz * dz > Config.Reach ^ 2 or math.abs(House.floor(s.cell, s.x) - House.floor(p.cell, p.x)) > 5 then
		return false
	end
	return sightThing(r, p, s.cell, s.x, s.z, House.floor(s.cell, s.x) + s.h, t.kind == "door", id)
end

function Round.use(r: Round, id: number, thing: string): boolean
	local p = r.people[id]
	if not p or not Round.canUse(r, p, thing) then
		return false
	end
	local s, t = r.things[thing], House.thing[thing]
	local m = Config.Moments[t.kind]
	p.used = r.t
	local loud = m[6]
	if t.kind == "carry" then
		if p.carry then
			-- throw it: a short way forward
			local quiet = Round.quiet(r, p.family, p.cell)
			drop(r, p, -math.sin(p.yaw) * 17, -math.cos(p.yaw) * 17, 5)
			s.by = p.family
			open(r, p, thing, m[5], if t.model == "ball" then 3 else 1, quiet)
			stir(r, p.family, p.cell, true)
			noise(r, p.family, p.cell, p.x, p.z, true, thing)
			tell(r, { k = "throw", thing = thing, by = p.id, family = p.family })
			return true
		end
		p.carry = thing
		s.held = p.id
		s.by = p.family
		r.floats[thing] = {
			thing = thing,
			family = p.family,
			by = p.id,
			power = Config.Float[t.model],
			till = math.huge,
			quiet = 0,
			seen = {},
			done = {},
			float = true,
		}
		tell(r, { k = "lift", thing = thing, by = p.id, family = p.family })
		return true
	end
	local power = Round.power(r, thing)
	local quiet = Round.quiet(r, p.family, s.cell)
	if t.kind == "door" then
		quiet = math.min(quiet, Round.quiet(r, p.family, p.cell))
	end
	local pulse = t.kind == "rocker" or t.kind == "piano" or t.kind == "clock" or t.kind == "music"
	if pulse then
		s.busy = r.t + m[3]
	else
		s.on = not s.on
		s.busy = r.t + 0.35
		if r.record then
			table.insert(r.uses, { t = r.t, id = thing, on = s.on, family = p.family })
		end
	end
	if pulse and r.record then
		table.insert(r.uses, { t = r.t, id = thing, on = true, family = p.family })
	end
	s.used = r.t
	s.by = p.family
	open(r, p, thing, power, m[3], quiet)
	if t.kind == "door" then
		-- both sides of the wall
		for _, o in House.openings do
			if o.door == thing then
				stir(r, p.family, o.a, not s.on)
				stir(r, p.family, o.b, not s.on)
			end
		end
	else
		stir(r, p.family, s.cell, loud)
	end
	noise(r, p.family, s.cell, s.x, s.z, loud, thing)
	tell(r, { k = "thing", thing = thing, on = s.on, by = p.id, family = p.family, pulse = pulse })
	return true
end

-- walking into a shut door opens it, also with full hands
function Round.bump(r: Round, id: number, door: string): boolean
	local p, s = r.people[id], r.things[door]
	if not s or House.thing[door].kind ~= "door" or s.on or p.out or r.over or r.t < s.busy then
		return false
	end
	local carry, used = p.carry, p.used
	p.carry, p.used = nil, -9
	local ok = Round.use(r, id, door)
	p.carry, p.used = carry, used
	return ok
end

function Round.lantern(r: Round, id: number, on: boolean): boolean
	local p = r.people[id]
	if p.out or r.over or p.lantern == on or (on and r.t < p.shaken) then
		return false
	end
	p.lantern = on
	tell(r, { k = "lantern", id = p.id, on = on, family = p.family })
	return true
end

function Round.pose(r: Round, id: number, cell: string, x: number, z: number, yaw: number, pitch: number, dt: number)
	local p = r.people[id]
	if p.out or r.over then
		return
	end
	local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
	p.speed = if dt > 0 then d / dt else 0
	p.cell, p.x, p.z, p.yaw, p.pitch = cell, x, z, yaw, pitch
end

-- tester panel only: a fright of any strength, now. victim: p itself, or somebody of the others
function Round.force(r: Round, p: Person, me: boolean, strength: number?, out: boolean?)
	local other: Person? = nil
	for _, q in r.people do
		if q.family ~= p.family and not q.out then
			other = q
		end
	end
	if not other or p.out or r.over then
		return
	end
	local by, victim = if me then other else p, if me then p else other
	local best, id = math.huge, "rocking"
	for _, k in r.order do
		local s = r.things[k]
		local d = (s.x - victim.x) ^ 2 + (s.z - victim.z) ^ 2 + (if s.cell == victim.cell then 0 else 9999)
		if d < best and House.thing[k].kind ~= "carry" then
			best, id = d, k
		end
	end
	if out then
		victim.nerve = 1
	end
	local m: Moment = {
		thing = id,
		family = by.family,
		by = by.id,
		power = 100,
		till = r.t,
		quiet = 99,
		seen = {},
		done = {},
		float = false,
	}
	tell(r, { k = "thing", thing = id, on = r.things[id].on, by = by.id, family = by.family, pulse = true })
	frighten(r, m, victim, strength or 80, "")
end

-- ------------------------------------------------------------------------------------------------ the clock
local function roll(r: Round, s: State, dt: number)
	local t = House.thing[s.id]
	local ball = t.model == "ball"
	local k = House.cells[s.cell]
	local before = House.floor(s.cell, s.x)
	if ball and k.stairs and s.h < 1.6 then
		local low, high = k.low :: number, k.high :: number
		if (s.x - low) * (s.x - high) < 0 then
			s.vx += (if low < high then -1 else 1) * 26 * dt
			s.vz *= 1 - dt
		end
	end
	local x, z = s.x, s.z
	s.cell, s.x, s.z = House.move(s.cell, s.x, s.z, s.vx * dt, s.vz * dt, 1, r.shut)
	if math.abs(s.x - x) < math.abs(s.vx * dt) * 0.5 then
		s.vx = if ball then -s.vx * 0.5 else 0
	end
	if math.abs(s.z - z) < math.abs(s.vz * dt) * 0.5 then
		s.vz = if ball then -s.vz * 0.5 else 0
	end
	-- height over the floor; the floor may fall away under it
	s.h += before - House.floor(s.cell, s.x) + s.vh * dt
	s.vh -= 62 * dt
	local rest = t.y
	if s.h <= rest then
		s.h = rest
		if s.vh < -12 then
			tell(r, { k = "land", thing = s.id, family = s.by })
		end
		s.vh = if ball and s.vh < -12 then -s.vh * 0.45 else 0
		local f = math.exp(-(if ball then 0.8 else 7) * dt)
		s.vx *= f
		s.vz *= f
	end
	s.yaw += (if ball then 0 else 2.2) * dt * (if s.h > rest then 1 else 0)
	if s.h <= rest + 0.01 and s.vx * s.vx + s.vz * s.vz < 0.5 and s.vh == 0 then
		s.moving = false
		s.vx, s.vz = 0, 0
		tell(r, { k = "rest", thing = s.id, cell = s.cell, x = s.x, z = s.z, h = s.h, yaw = s.yaw })
	end
end

local function feet(r: Round, p: Person, dt: number)
	p.stood = if p.speed > 1 then 0 else p.stood + dt
	-- The bell rings when somebody of the family that did not hang it up walks through that door. Not every time: in a test
	-- play it rang 25 times in one round and meant nothing any more
	if p.cell ~= p.was then
		local bell = r.things.bell
		if bell.on and bell.by ~= p.family and r.t - r.rung[p.family] > Config.Bell then
			for _, w in House.cells[p.was].ways do
				if w.to == p.cell and w.door == House.belled then
					r.rung[p.family] = r.t
					tell(r, { k = "ring", family = p.family })
					noise(r, p.family, bell.cell, bell.x, bell.z, true, "bell")
				end
			end
		end
		p.was = p.cell
	end
	-- creaking boards
	local on: number? = nil
	for i, b in House.boards do
		if b.cell == p.cell and (b.x - p.x) ^ 2 + (b.z - p.z) ^ 2 < 2.2 then
			on = i
		end
	end
	if on and on ~= p.board then
		tell(r, { k = "creak", board = on, family = p.family })
		noise(r, p.family, p.cell, p.x, p.z, false, "creak")
	end
	p.board = on
	-- footprints in the flour
	local f = House.flour
	if
		p.cell == f.cell
		and r.things.flour.on
		and (p.x - f.x) ^ 2 + (p.z - f.z) ^ 2 < f.r ^ 2
		and (p.x - p.printX) ^ 2 + (p.z - p.printZ) ^ 2 > 3.2
	then
		local yaw = math.atan2(-(p.x - p.printX), -(p.z - p.printZ))
		p.printX, p.printZ = p.x, p.z
		r.prints += 1
		tell(r, { k = "print", x = p.x, z = p.z, yaw = yaw, left = r.prints % 2 == 0, family = p.family })
		noise(r, p.family, p.cell, p.x, p.z, false, "print")
	end
	-- breath on the glass
	if p.stood > 1 and p.z < 3.4 and r.t - p.breath > 7 then
		for _, w in House.windows do
			if w.cell == p.cell and math.abs(w.x - p.x) < 2.6 then
				p.breath = r.t
				tell(r, { k = "breath", window = w.id, family = p.family })
				noise(r, p.family, p.cell, p.x, p.z, false, "breath")
			end
		end
	end
end

-- can p see a light or a carried thing of the others
local function signs(r: Round)
	for _, p in r.people do
		if not p.out then
			local eye = House.floor(p.cell, p.x) + Config.Eye
			for _, q in r.people do
				if q.family ~= p.family and not q.out and (q.lantern or q.carry) then
					local dx, dz = q.x - p.x, q.z - p.z
					local y = House.floor(q.cell, q.x) + 3.4
					local d = math.sqrt(dx * dx + dz * dz + (y - eye) ^ 2)
					if
						d < 50
						and lookDegrees(p, dx, y - eye, dz, d) < 50
						and House.sight(p.cell, p.x, p.z, eye, q.cell, q.x, q.z, y, r.shut)
					then
						sign(r, p)
						local m = p.mind
						if m and q.lantern then
							m.saw(r, p, q)
						end
					end
				end
			end
		end
	end
end

local function frame(r: Round)
	local people = {}
	for i, p in r.people do
		people[i] = {
			p.x,
			House.floor(p.cell, p.x),
			p.z,
			p.yaw,
			p.pitch,
			if p.lantern then 1 else 0,
			p.carry or "",
			p.cell,
		}
	end
	local moved = {}
	for _, id in r.order do
		local s = r.things[id]
		if s.moving and not s.held then
			moved[id] = { s.x, House.floor(s.cell, s.x) + s.h, s.z, s.yaw }
		end
	end
	table.insert(r.frames, { t = r.t, people = people, moved = moved })
	if #r.frames > 70 then
		table.remove(r.frames, 1)
	end
end

local function clip(r: Round, key: number, scare: Scare)
	local old = r.clips[key]
	if old and old.scare.strength > scare.strength then
		return -- two people frightened by the same thing: the stronger one stays
	end
	local frames = table.clone(r.frames)
	while #frames > 1 and frames[1].t < scare.t - 3.6 do
		table.remove(frames, 1)
	end
	local from = frames[1].t
	local before: { [string]: boolean } = {}
	for _, id in r.order do
		before[id] = r.things[id].on
	end
	local uses = {}
	for i = #r.uses, 1, -1 do
		local u = r.uses[i]
		if u.t < from then
			break
		end
		table.insert(uses, 1, u)
		local kind = House.thing[u.id].kind
		if kind ~= "rocker" and kind ~= "piano" and kind ~= "clock" and kind ~= "music" then
			before[u.id] = not u.on
		end
	end
	-- never the porch: a third strong fright puts its victim out there in the same moment
	local spots = {}
	for i, id in { scare.by, scare.victim } do
		for _, f in frames do
			if (f.t <= scare.t or not spots[i]) and f.people[id][8] ~= "porch" then
				spots[i] = f.people[id]
			end
		end
	end
	if #spots == 2 then
		r.clips[key] = { scare = scare, from = from, frames = frames, before = before, uses = uses, spots = spots }
	end
end

local function finish(r: Round)
	r.over = true
	r.why = "time"
	local a, b = r.score[1], r.score[2]
	if a == b then
		-- even: the strongest fright decides
		local s = r.best
		r.winner = if s then s.family else 0
		r.why = "best"
	else
		r.winner = if a > b then 1 else 2
	end
end

function Round.step(r: Round, dt: number)
	if r.over then
		return
	end
	r.t += dt
	r.ticks += 1
	local think = r.think
	for _, p in r.people do
		if p.out then
			if r.t >= (p.out :: number) then
				p.out = nil
				p.nerve = Config.Nerve
				p.cell, p.x, p.z, p.yaw, p.pitch = "hall", 43, 2, math.pi, 0
				p.strong = r.t - Config.RestNone
				tell(r, { k = "back", id = p.id, family = p.family })
			end
		elseif p.bot and think then
			think(r, p, dt)
		end
		if not p.out and not r.over then
			feet(r, p, dt)
		end
	end
	for _, id in r.order do
		local s = r.things[id]
		if s.held then
			local p = r.people[s.held]
			s.cell = p.cell
			s.x, s.z = p.x - math.sin(p.yaw) * 1.6, p.z - math.cos(p.yaw) * 1.6
			-- never on the other side of a wall
			local k = House.cells[p.cell]
			s.x, s.z = math.clamp(s.x, k.x0 + 0.5, k.x1 - 0.5), math.clamp(s.z, k.z0 + 0.5, k.z1 - 0.5)
			s.h = 3
			s.yaw = p.yaw
			local f = r.floats[id]
			if f and p.speed > 1.5 then -- hanging still in the air it frightens nobody
				if look(r, f, Round.quiet(r, f.family, s.cell)) then
					stir(r, f.family, s.cell, false)
				end
				for q, g in f.seen do
					if f.done[q] and r.t - g.t > 14 then
						f.seen[q], f.done[q] = nil, nil
					end
				end
			end
		elseif s.moving then
			roll(r, s, dt)
		end
		if r.over then
			break
		end
	end
	for i = #r.moments, 1, -1 do
		local m = r.moments[i]
		if r.over then
			break
		end
		look(r, m, m.quiet)
		local waiting = false
		for q, g in m.seen do
			if not m.done[q] and r.t - g.t < settle(g) then
				waiting = true
			end
		end
		if r.t > m.till and not waiting then
			table.remove(r.moments, i)
			if next(m.done) == nil and Config.Moments[House.thing[m.thing].kind][1] ~= "" then
				tell(r, { k = "missed", by = m.by, family = m.family, thing = m.thing })
			end
		end
	end
	if r.ticks % 4 == 0 then
		signs(r)
	end
	if r.record and r.ticks % 2 == 0 then
		frame(r)
	end
	for i = #r.film, 1, -1 do
		local f = r.film[i]
		if r.t >= f.at then
			table.remove(r.film, i)
			if r.record then
				clip(r, f.key, f.scare)
			end
		end
	end
	if r.t >= r.seconds and not r.over then
		finish(r)
	end
	if r.over then
		for _, p in r.people do
			p.gap = math.max(p.gap, r.t - p.sign)
		end
		if r.record then
			for _, f in r.film do
				clip(r, f.key, f.scare)
			end
			r.film = {}
		end
		tell(r, { k = "over", winner = r.winner, why = r.why })
	end
end

return Round
