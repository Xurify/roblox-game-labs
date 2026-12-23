--!strict
--[[ The relatives and the other family. A bot only knows what a player could know: lights and carried things of the others
that it really sees, and what it hears (Round calls saw, heard, frightened, hit). It has plans, habits, fear and mistakes.

Styles: "patient" listens, goes to a thing near a light, puts its own lantern out, waits for the quiet and for the look.
        "rattle"  uses whatever is nearest, all the time (only for the tests: it has to lose). ]]
local Config = require("../Config")
local Fright = require("./Fright")
local House = require("./House")
local Round = require("./Round")

type Round = Round.Round
type Person = Round.Person
type Light = { t: number, cell: string, x: number, z: number, yaw: number, shaken: number }
export type Mind = {
	mode: string, -- roam, stand, hunt, wait, carry, flee, scared
	path: { House.Point },
	at: number,
	till: number,
	pace: number,
	lights: { [number]: Light },
	noise: { t: number, cell: string, x: number, z: number }?,
	turn: number?, -- where it wants to look
	turnTill: number,
	glance: number,
	thing: string?, -- the plan: this thing
	since: number,
	ready: number?,
	rest: number, -- no new plan before
	relight: number,
	likes: { [string]: number },
	patience: number,
	stuck: number,
	sly: boolean, -- puts its light out for this plan
	prey: number?, -- the real player it was sent to
	seen: number, -- when it last saw the light it waits for
	nextCheck: number,
	mine: { [string]: number }, -- when it used what
	saw: any,
	heard: any,
	frightened: any,
	hit: any,
}

local Bots = {}
Bots.Names = {
	{ "Ada", "Uncle Bo", "Grandma", "Theo", "Aunt May", "Finn" },
	{ "Mr. Frost", "Olga", "Old Nils", "Freya", "Aunt Siv", "Lars" },
}

local ROOMS = House.rooms

local function go(p: Person, m: Mind, cell: string, x: number, z: number, pace: number)
	m.path = House.path(p.cell, p.x, p.z, cell, x, z)
	m.at = 1
	m.pace = pace
end

local function face(m: Mind, p: Person, x: number, z: number, t: number, hold: number)
	m.turn = math.atan2(-(x - p.x), -(z - p.z))
	m.turnTill = t + hold
end

local function somewhere(r: Round, cell: string): (number, number)
	local k = House.cells[cell]
	return House.free(cell, k.x0 + 3 + r.rng:next() * (k.x1 - k.x0 - 6), k.z0 + 4 + r.rng:next() * (k.z1 - k.z0 - 8))
end

local function lit(r: Round, p: Person, on: boolean)
	if p.lantern ~= on then
		Round.lantern(r, p.id, on)
	end
end

local function new(r: Round): Mind
	local rng = r.rng
	local likes = {}
	for kind in Config.Moments do
		likes[kind] = 0.7 + rng:next() * 0.6
	end
	local m: Mind = {
		mode = "stand",
		path = {},
		at = 1,
		till = 1 + rng:next() * 2,
		pace = 0.7,
		lights = {},
		noise = nil,
		turn = nil,
		turnTill = 0,
		glance = rng:next() * 6,
		thing = nil,
		since = 0,
		ready = nil,
		rest = 3 + rng:next() * 6,
		relight = 0,
		likes = likes,
		patience = 9 + rng:next() * 7,
		stuck = 0,
		seen = 0,
		sly = false,
		prey = nil,
		nextCheck = 0,
		mine = {},
		saw = nil,
		heard = nil,
		frightened = nil,
		hit = nil,
	}
	m.saw = function(r2: Round, _: Person, q: Person)
		m.lights[q.id] = { t = r2.t, cell = q.cell, x = q.x, z = q.z, yaw = q.yaw, shaken = q.strong }
	end
	m.heard = function(r2: Round, me: Person, cell: string, x: number, z: number, what: string)
		m.noise = { t = r2.t, cell = cell, x = x, z = z }
		if
			m.mode ~= "scared"
			and (House.steps[me.cell][cell] or 9) <= 1
			and what ~= "breath"
			and r2.rng:chance(0.75)
		then
			-- everybody turns round to a noise, a little late
			face(m, me, x, z, r2.t + 0.2 + r2.rng:next() * 0.3, 1.3)
		end
	end
	m.frightened = function(r2: Round, me: Person, x: number, z: number, _: number, strong: boolean)
		if not strong then
			face(m, me, x, z, r2.t, 1)
			return
		end
		m.mode = "scared"
		m.till = r2.t + 2.6 + r2.rng:next() * 1.5
		m.thing, m.ready = nil, nil
		m.relight = r2.t + Config.Shaken + 0.5 + r2.rng:next() * 3
		m.rest = r2.t + 5 + r2.rng:next() * 5
		-- away from it: the neighbour room that is farthest from the fright
		local best, cell = -1, me.cell
		for _, id in ROOMS do
			if House.steps[me.cell][id] <= 2 and id ~= me.cell then
				local k = House.cells[id]
				local d = math.abs((k.x0 + k.x1) / 2 - x) + math.abs(k.y - House.cells[me.cell].y) + r2.rng:next() * 20
				if d > best then
					best, cell = d, id
				end
			end
		end
		local gx, gz = somewhere(r2, cell)
		go(me, m, cell, gx, gz, 1)
	end
	m.hit = function(r2: Round, _: Person, _: number, strong: boolean)
		if strong then
			m.rest = math.max(m.rest, r2.t + 3)
		end
	end
	return m
end

-- a real player whom nobody has properly frightened for a while: the director lets the others look there first
local function calm(r: Round, q: Person): boolean
	return not q.bot and not q.out and r.t > 20 and r.t - q.strong > 24
end
local function calmNear(r: Round, p: Person): boolean
	for _, q in r.people do
		if q.family ~= p.family and calm(r, q) and (House.steps[p.cell][q.cell] or 9) <= 2 then
			return true
		end
	end
	return false
end

-- one of the family is after such a player and this one stands near: hands off, or the quiet is gone
local function hush(r: Round, p: Person): boolean
	for _, o in r.people do
		local other = o.mind
		if o ~= p and o.family == p.family and not o.out and other and other.prey then
			local q = r.people[other.prey :: number]
			if q and (other.mode == "hunt" or other.mode == "wait") and (House.steps[p.cell][q.cell] or 9) <= 1 then
				return true
			end
		end
	end
	return false
end

-- a relative already stands there, or a real player of the family is busy in the room
local function taken(r: Round, p: Person, id: string): boolean
	local s = r.things[id]
	for _, q in r.people do
		if q.family == p.family and q ~= p and not q.out then
			if q.bot then
				-- one hunter per room, or nobody is ever quiet
				local other = q.mind and q.mind.thing
				if other and (other == id or r.things[other].cell == s.cell) then
					return true
				end
			elseif q.cell == s.cell then
				return true
			end
		end
	end
	return false
end

-- how strong it would be if I used this thing now and the light stands like that
local function guess(r: Round, id: string, l: Light, skill: number, power: number, quiet: number): number
	local wobble = (r.rng:next() - 0.5) * 60 * (1 - skill)
	local s = r.things[id]
	local dx, dz = s.x - l.x, s.z - l.z
	local d = math.sqrt(dx * dx + dz * dz)
	local a = math.deg(math.abs((math.atan2(-dx, -dz) - l.yaw + math.pi) % (2 * math.pi) - math.pi)) + wobble
	return power
		* Fright.near(d)
		* Fright.middle(math.abs(a))
		* Fright.quiet(quiet)
		* Fright.dark(Round.light(r, l.cell), true)
		-- whoever just screamed needs a moment; only the good ones think of that
		* (if skill > 0.45 then Fright.rested(r.t - l.shaken) else 1)
end

-- both families get bolder when nobody was properly frightened for a while: 0 = calm, 1 = very bold
local function bold(r: Round): number
	local last = 0
	for i = #r.scares, 1, -1 do
		if r.scares[i].strong then
			last = r.scares[i].t
			break
		end
	end
	return math.clamp((r.t - last - 12) / 22, 0, 1)
end

-- The director gives one of them a tip where such a player is, as long as the player's lantern burns. Whoever hides is
-- left alone. The rest is the same as always: walk there, wait for the quiet, wait for the look.
local function tip(r: Round, p: Person, m: Mind): Light?
	for _, q in r.people do
		if q.family ~= p.family and q.lantern and calm(r, q) and (House.steps[p.cell][q.cell] or 9) <= 3 then
			local busy = false
			for _, o in r.people do
				local other = o.mind
				if o ~= p and other and other.prey == q.id and (other.mode == "hunt" or other.mode == "wait") then
					busy = true
				end
			end
			if not busy then
				local l: Light = { t = r.t, cell = q.cell, x = q.x, z = q.z, yaw = q.yaw, shaken = q.strong }
				m.lights[q.id] = l
				m.prey = q.id
				return l
			end
		end
	end
	return nil
end

local function plan(r: Round, p: Person, m: Mind): boolean
	m.prey = nil
	-- who do I know about?
	local target: Light? = tip(r, p, m)
	if not target then
		local latest = r.t - 3
		for _, l in m.lights do
			if l.t > latest then
				target, latest = l, l.t
			end
		end
	end
	local seen = target ~= nil
	local n = m.noise
	if not target and n and r.t - n.t < 6 then
		target = { t = n.t, cell = n.cell, x = n.x, z = n.z, yaw = 0, shaken = -99 }
	end
	local l = target
	if not l or House.cells[l.cell].stairs or (House.steps[p.cell][l.cell] or 9) > 3 then
		return false
	end
	local best, pick = 18, nil :: string?
	for _, id in r.order do
		local s, t = r.things[id], House.thing[id]
		local near = s.cell == l.cell
		if t.kind == "door" then
			for _, o in House.openings do
				if o.door == id and (o.a == l.cell or o.b == l.cell) then
					near = true
				end
			end
		elseif t.kind == "carry" then
			near = (House.steps[s.cell][l.cell] or 9) <= 1 and (House.steps[p.cell][s.cell] or 9) <= 1
		end
		if
			near
			and not s.held
			and not s.moving
			and r.t - (m.mine[id] or -99) > 45
			and not (t.kind == "flour" and s.on)
		then
			local power = if t.kind == "carry" then Config.Float[t.model] else Round.power(r, id)
			if t.kind == "door" then
				power *= 0.8 -- everybody thinks of doors first; the rest of the house is more fun
			end
			if power >= 50 then
				local d = math.sqrt((s.x - l.x) ^ 2 + (s.z - l.z) ^ 2)
				local me = math.abs(s.x - p.x) + math.abs(s.z - p.z)
				local v = power * Fright.near(d) * m.likes[t.kind] - me * 0.5 + r.rng:next() * 60 * (1.15 - p.skill)
				if d < 3 then
					v -= 25 -- it stands right in front of it
				elseif seen then
					-- better something it is looking at already
					v += 22 * math.cos(math.atan2(-(s.x - l.x), -(s.z - l.z)) - l.yaw)
				end
				if v > best and not taken(r, p, id) then
					best, pick = v, id
				end
			end
		end
	end
	if not pick then
		return false
	end
	local id = pick :: string
	m.thing = id
	m.since = r.t
	m.ready = nil
	m.mode = "hunt"
	m.sly = r.rng:chance(0.4 * (1 - bold(r)))
	local def, s = House.thing[id], r.things[id]
	local cell, x, z
	if def.kind == "door" then
		cell, x, z = House.stand(def, p.cell)
	elseif def.kind == "carry" then
		cell = s.cell
		x, z = House.free(cell, s.x + (if p.x > s.x then 2 else -2), s.z)
	else
		cell, x, z = House.stand(def)
		-- not in the light: a step to the side
		x, z = House.free(cell, x + (if r.rng:chance(0.5) then 3.2 else -3.2), z)
	end
	go(p, m, cell, x, z, 0.85)
	return true
end

-- Visiting: walks into a room where one of the others is busy and looks at the thing there. The bot does not know that; the
-- director does. Never more than one of a family at a time.
local function visiting(r: Round, p: Person): boolean
	for _, o in r.people do
		if o.family == p.family and o ~= p and o.mind and o.mind.mode == "visit" then
			return true
		end
	end
	return false
end
local function visit(r: Round, p: Person, m: Mind, id: string)
	local s = r.things[id]
	local k = House.cells[s.cell]
	local a = r.rng:next() * 6.28
	local x, z = House.free(
		s.cell,
		math.clamp(s.x + math.sin(a) * 9, k.x0 + 2, k.x1 - 2),
		math.clamp(s.z + math.cos(a) * 9, k.z0 + 2, k.z1 - 2)
	)
	m.mode, m.thing, m.ready = "visit", id, nil
	go(p, m, s.cell, x, z, 0.65)
	lit(r, p, true)
end

-- a real player who stands at a thing and waits: the thing. Patience has to pay, so somebody comes by
local function bait(r: Round, p: Person): string?
	for _, q in r.people do
		if
			q.family ~= p.family
			and not q.bot
			and not q.out
			and q.stood > 3
			and r.t - q.gave > 12
			and (House.steps[p.cell][q.cell] or 9) <= 3
		then
			local best, pick = 9, nil :: string?
			for _, id in r.order do
				local s, kind = r.things[id], House.thing[id].kind
				if s.cell == q.cell and kind ~= "carry" and kind ~= "bell" and Round.power(r, id) >= 50 then
					local d = math.sqrt((s.x - q.x) ^ 2 + (s.z - q.z) ^ 2)
					if d < best then
						best, pick = d, id
					end
				end
			end
			if pick then
				return pick
			end
		end
	end
	return nil
end

-- when nobody was properly frightened for a while: somebody of the others who waits, or anybody near
local function company(r: Round, p: Person): string?
	local best, pick = 0, nil :: string?
	for _, q in r.people do
		local far = House.steps[p.cell][q.cell] or 9
		if q.family ~= p.family and not q.out and far <= 2 and not House.cells[q.cell].stairs then
			local waits = q.mind and q.mind.mode == "wait" and q.mind.thing
			local v = r.rng:next() + (if waits then 1.5 elseif q.bot then 0 else 1)
			if v > best then
				best = v
				pick = waits or nil
				if not pick then
					local list = {}
					for _, id in r.order do
						local kind = House.thing[id].kind
						if r.things[id].cell == q.cell and kind ~= "carry" and kind ~= "bell" and kind ~= "flour" then
							table.insert(list, id)
						end
					end
					pick = if #list > 0 then r.rng:pick(list) else nil
				end
			end
		end
	end
	return pick
end

local function roam(r: Round, p: Person, m: Mind)
	m.mode = "roam"
	m.thing, m.ready = nil, nil
	local rng = r.rng
	-- the director: a real player of the others who noticed nothing for a while gets company next door. The bot is not told where.
	local toward: string? = nil
	for _, q in r.people do
		if q.family ~= p.family and not q.bot and not q.out and (r.t - q.sign > 9 or calm(r, q)) then
			local steps = House.steps[p.cell][q.cell] or 9
			if steps <= 3 then
				toward = q.cell
			end
		end
	end
	-- and when nobody was properly frightened for a while, the families drift towards each other
	if not visiting(r, p) then
		local id = bait(r, p)
		if not id and not toward and rng:chance(bold(r) * 1.4) then
			id = company(r, p)
		end
		if id then
			visit(r, p, m, id)
			return
		end
	end
	-- hang up the bell, so that the family hears who goes through the door
	local bell = r.things.bell
	if not bell.on and bell.cell == p.cell and rng:chance(0.3) and not taken(r, p, "bell") then
		local cell, x, z = House.stand(House.thing.bell)
		m.thing, m.mode = "bell", "lamp"
		go(p, m, cell, x, z, 0.6)
		return
	end
	-- a lamp that went out in this room
	if not toward and rng:chance(0.5) then
		for _, id in r.order do
			local s, t = r.things[id], House.thing[id]
			if (t.kind == "lamp" or t.kind == "fire") and not s.on and s.cell == p.cell and not taken(r, p, id) then
				local cell, x, z = House.stand(t)
				m.thing = id
				m.mode = "lamp"
				go(p, m, cell, x, z, 0.6)
				return
			end
		end
	end
	local cell = p.cell
	if toward then
		cell = toward
	else
		local options = {}
		for _, id in ROOMS do
			local s = House.steps[p.cell][id]
			for _, q in r.people do
				if q ~= p and q.family == p.family and q.cell == id then
					s += 1 -- the family spreads out
				end
			end
			for _ = 1, if s == 0 then 3 elseif s <= 1 then 5 elseif s == 2 then 3 else 1 do
				table.insert(options, id)
			end
		end
		cell = rng:pick(options)
	end
	if House.cells[cell].stairs then
		cell = "landing"
	end
	local x, z = somewhere(r, cell)
	if rng:chance(0.3) then
		-- a look out of the window
		for _, w in House.windows do
			if w.cell == cell and rng:chance(0.6) then
				x, z = House.free(cell, w.x, 2)
			end
		end
	end
	go(p, m, cell, x, z, 0.55 + rng:next() * 0.2)
	if rng:chance(0.92) then
		lit(r, p, true)
	elseif r.t > m.rest then
		lit(r, p, false)
	end
end

local function walk(r: Round, p: Person, m: Mind, dt: number): boolean
	local w = m.path[m.at]
	if not w then
		p.speed = 0
		return true
	end
	if w.door and r.shut(w.door) then
		local s = r.things[w.door]
		if s and (s.x - p.x) ^ 2 + (s.z - p.z) ^ 2 < 25 then
			p.speed = 0
			if r.t >= s.busy then
				Round.bump(r, p.id, w.door)
			end
			return false
		end
	end
	local dx, dz = w.x - p.x, w.z - p.z
	local d = math.sqrt(dx * dx + dz * dz)
	local v = Config.Walk * m.pace
	if d < math.max(v * dt, 0.3) then
		m.at += 1
		return m.path[m.at] == nil
	end
	local px, pz = p.x, p.z
	p.cell, p.x, p.z = House.move(p.cell, p.x, p.z, dx / d * v * dt, dz / d * v * dt, Config.Body, r.shut)
	local got = math.sqrt((p.x - px) ^ 2 + (p.z - pz) ^ 2)
	p.speed = got / dt
	if got < v * dt * 0.2 then
		-- stuck: ask for the way again, then try something else
		m.stuck += dt
		if m.stuck > 0.8 then
			m.stuck = 0
			m.path = {}
			return true
		end
		m.till = math.min(m.till, r.t + 0.6)
		local last = m.path[#m.path]
		m.path = House.path(p.cell, p.x, p.z, last.cell, last.x, last.z)
		m.at = 1
	end
	if r.t > m.turnTill then
		m.turn = math.atan2(-dx, -dz) + math.sin(r.t * 0.9 + m.glance) * 0.45
	end
	return false
end

local function turn(p: Person, m: Mind, dt: number)
	local want = m.turn
	if want then
		local d = (want - p.yaw + math.pi) % (2 * math.pi) - math.pi
		p.yaw += math.clamp(d * 7 * dt, -5.5 * dt, 5.5 * dt)
	end
	p.pitch = -0.12
end

local function leave(r: Round, p: Person, m: Mind)
	m.mode = "flee"
	m.thing, m.ready = nil, nil
	m.till = r.t + 5
	m.relight = r.t + 0.8 + r.rng:next() * 2
	m.rest = r.t + (2 + r.rng:next() * 7) * (3 - 2.7 * p.skill)
	local options = {}
	for _, id in ROOMS do
		local s = House.steps[p.cell][id]
		if s >= 1 and s <= 2 then
			table.insert(options, id)
		end
	end
	local cell = r.rng:pick(options)
	local x, z = somewhere(r, cell)
	go(p, m, cell, x, z, 0.8)
end

local function wait(r: Round, p: Person, m: Mind)
	local id = m.thing :: string
	local s, t = r.things[id], House.thing[id]
	p.speed = 0
	local waited = r.t - m.since
	local skill = if m.prey then math.max(p.skill, 0.8) else p.skill -- takes care with somebody who was calm for long
	if s.held and s.held ~= p.id then
		roam(r, p, m)
		return
	end
	if t.kind == "carry" and p.carry ~= id then
		m.mine[id] = r.t
		if not Round.use(r, p.id, id) and waited > 2 then
			roam(r, p, m)
		end
		return
	end
	-- the light I watch
	local near: Light? = nil
	local best = 0
	local quiet = Round.quiet(r, p.family, s.cell)
	local power = if t.kind == "carry" then Config.Float[t.model] else Round.power(r, id)
	for _, l in m.lights do
		if r.t - l.t < 0.7 then
			local g = guess(r, id, l, skill, power, quiet)
			if g > best or not near then
				best, near = math.max(best, g), l
			end
		end
	end
	if near then
		m.seen = r.t
		face(m, p, near.x, near.z, r.t, 0.4)
	elseif r.t > m.turnTill then
		m.turn = p.yaw + (r.rng:next() - 0.5) * 2
		m.turnTill = r.t + 1.2
	end
	if t.kind == "carry" then
		-- wait for the quiet with the thing in both hands, then walk it through the light
		if quiet > Config.Quiet * (0.5 + 0.4 * p.skill) or waited > m.patience then
			local l = near
			if not l then
				for _, o in m.lights do
					if r.t - o.t < 12 and (not l or o.t > (l :: Light).t) then
						l = o
					end
				end
			end
			if l then
				m.mode = "carry"
				m.till = r.t + 9
				local gx, gz = House.free(l.cell, l.x - math.sin(l.yaw) * 7, l.z - math.cos(l.yaw) * 7)
				go(p, m, l.cell, gx, gz, 0.7)
				return
			end
		end
		if waited > m.patience + 4 then
			Round.use(r, p.id, id) -- lost patience: throws it
			leave(r, p, m)
		end
		return
	end
	-- the longer it waits, the less it asks for
	-- a good one takes exactly what counts, a clumsy one strikes at anything
	local want = 26 + 34 * skill - (18 - 14 * skill) * math.clamp((waited - 4) / m.patience, 0, 1)
	if m.prey then
		want = 62 - 6 * math.clamp((waited - 4) / m.patience, 0, 1) -- only what really counts, or it was for nothing
	else
		want -= 5 * bold(r)
	end
	if best >= want then
		m.ready = m.ready or r.t + 0.1 + r.rng:next() * 0.5 * (1.2 - skill)
		if r.t >= (m.ready :: number) then
			m.mine[id] = r.t
			Round.use(r, p.id, id)
			m.mode = "after"
			m.till = r.t + 0.5 + r.rng:next()
		end
	else
		m.ready = nil
	end
	local empty = r.t - math.max(m.since, m.seen)
	if waited > m.patience or empty > 4 then
		-- nobody came, or the light has gone: the clumsy ones do it anyway
		if r.rng:chance((if empty > 4 then 0.6 else 0.95) - 0.6 * skill) then
			m.mine[id] = r.t
			Round.use(r, p.id, id)
			leave(r, p, m)
		else
			-- after the light, with a new plan
			roam(r, p, m)
			lit(r, p, true)
			m.rest = r.t + (1 - p.skill) * 6 * r.rng:next()
		end
	end
end

local function rattle(r: Round, p: Person, m: Mind, dt: number)
	lit(r, p, true)
	if m.mode ~= "hunt" or not m.thing then
		local best, pick = math.huge, nil :: string?
		for _, id in r.order do
			local s, t = r.things[id], House.thing[id]
			if not s.held and not s.moving and t.kind ~= "carry" and not (t.kind == "flour" and s.on) then
				local steps = House.steps[p.cell][s.cell] or 9
				local d = steps * 25 + math.abs(s.x - p.x) + math.abs(s.z - p.z) + r.rng:next() * 14
				if r.t - (m.mine[id] or -99) < 9 then
					d += 40
				end
				if d < best then
					best, pick = d, id
				end
			end
		end
		if not pick then
			return
		end
		m.thing, m.mode, m.since = pick, "hunt", r.t
		local cell, x, z = House.stand(House.thing[pick :: string], p.cell)
		go(p, m, cell, x, z, 0.95)
	end
	if walk(r, p, m, dt) or r.t - m.since > 6 then
		local id = m.thing :: string
		m.mine[id] = r.t
		Round.use(r, p.id, id)
		m.mode, m.thing = "roam", nil
	end
	turn(p, m, dt)
end

-- a bad habit: cannot keep its hands off things. It breaks the quiet for the whole family
local function fiddle(r: Round, p: Person): boolean
	for _ = 1, 12 do
		local id = r.rng:pick(r.order)
		local kind = House.thing[id].kind
		if r.things[id].cell == p.cell and kind ~= "carry" and kind ~= "flour" and Round.use(r, p.id, id) then
			return true
		end
	end
	return false
end

function Bots.think(r: Round, p: Person, dt: number)
	local m: Mind
	if p.mind then
		m = p.mind :: any
	else
		m = new(r)
		p.mind = m :: any
		local o = r.opening[p.id]
		if o then
			m.mode, m.thing = "visit", o.thing
			m.rest = 26
			go(p, m, o.cell, o.x, o.z, 0.62)
		end
	end
	if not p.lantern and m.relight > 0 and r.t > m.relight and m.mode ~= "wait" and m.mode ~= "hunt" then
		m.relight = 0
		lit(r, p, true)
	end
	if m.mode == "scared" then
		if walk(r, p, m, dt) or r.t > m.till then
			m.mode = "stand"
			m.till = r.t + 1 + r.rng:next() * 2
		end
		turn(p, m, dt)
		return
	end
	if p.style == "rattle" then
		rattle(r, p, m, dt)
		return
	end
	-- a new idea?
	if r.t > m.nextCheck then
		m.nextCheck = r.t + 0.5
		if
			(m.mode == "roam" or m.mode == "stand")
			and (r.t > m.rest - 9 * bold(r) or calmNear(r, p))
			and r.rng:chance(0.3 + 0.6 * p.skill)
			and not hush(r, p)
		then
			plan(r, p, m)
		end
	end
	if m.mode == "stand" or m.mode == "after" then
		p.speed = 0
		if r.t > m.turnTill then
			-- people look at things, not at walls
			local id = r.rng:pick(r.order)
			local s = r.things[id]
			if s.cell == p.cell then
				face(m, p, s.x, s.z, r.t, 1 + r.rng:next() * 1.8)
			end
		end
		if r.t > m.till then
			if m.mode == "after" then
				leave(r, p, m)
			elseif r.rng:chance(0.75 * (0.95 - p.skill)) and not hush(r, p) and fiddle(r, p) then
				m.till = r.t + 1
			else
				roam(r, p, m)
			end
		end
	elseif m.mode == "wait" then
		wait(r, p, m)
	else
		local there = walk(r, p, m, dt)
		if m.mode == "hunt" then
			-- the last steps in the dark
			if p.lantern and m.sly and m.path[#m.path] then
				local last = m.path[#m.path]
				if last.cell == p.cell and (last.x - p.x) ^ 2 + (last.z - p.z) ^ 2 < 144 then
					lit(r, p, false)
				end
			end
			if there then
				m.mode = "wait"
				m.since = r.t
			elseif r.t - m.since > 14 then
				roam(r, p, m)
			end
		elseif m.mode == "carry" then
			if there or r.t > m.till then
				if p.carry then
					Round.use(r, p.id, p.carry :: string)
				end
				leave(r, p, m)
			end
		elseif m.mode == "lamp" then
			if there then
				local id = m.thing :: string
				if not r.things[id].on then
					Round.use(r, p.id, id)
				end
				m.mode, m.thing = "stand", nil
				m.till = r.t + 1 + r.rng:next() * 2
			end
		elseif m.mode == "visit" and there then
			-- looks at the thing in front of the player for a good while
			if m.thing then
				local s = r.things[m.thing :: string]
				face(m, p, s.x, s.z, r.t, 9)
				m.thing = nil
				m.till = r.t + 7
			elseif r.t > m.till then
				-- stays a while in this room and comes back to the thing: nobody misses the first chance
				local o = r.opening[p.id]
				if o and r.t < 38 then
					local back = m.sly
					m.sly = not back
					if back then
						m.thing = o.thing
						go(p, m, o.cell, o.x, o.z, 0.5)
					else
						local x, z = somewhere(r, o.cell)
						go(p, m, o.cell, x, z, 0.5)
						m.till = r.t + 5
					end
				else
					roam(r, p, m)
				end
			end
		elseif there then
			m.mode = "stand"
			m.till = r.t + 1.2 + r.rng:next() * 3.2
		end
	end
	turn(p, m, dt)
end

return Bots
