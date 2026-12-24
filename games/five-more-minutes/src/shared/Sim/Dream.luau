--!strict
--[[ The rules of one dream. The server runs one of these; the tests and the simulated players run the same one.
Studs from the middle of the dream, seconds since it began. Knows nothing about heights: a hill is only in the picture.

  Dream.new(deps, { seed, alarm, guests, first }) -> Dream
  d:add(id)  d:remove(id)                people come and go (a friend may lie down again)
  d:move(id, x, z, noisy)                where somebody is now
  d:use(id)                              the one button: pull a friend out, take, swap, or put down
  d:step(dt) -> events                   { { what = ... } }, see the end of this file
  d:results() -> { [id]: { kind, guest } }     what comes home, once d.over
]]
local Dream = {}
Dream.__index = Dream

export type Lying = {
	iid: number,
	id: string,
	x: number,
	z: number,
	by: { number }, -- who holds it
	last: number?, -- who put it down
	tucker: number?, -- which of them carries it
	till: number?, -- came up early and goes under again at this time, unless somebody takes it
}
export type Person = {
	id: number,
	x: number,
	z: number,
	pace: number, -- studs a second, smoothed
	still: number, -- seconds
	noisy: boolean,
	hold: Lying?,
	hidden: number?, -- the fold
	caught: { at: number, by: number }?,
	safe: number, -- nobody takes you before this time
}
export type Tucker = {
	x: number,
	z: number,
	yaw: number, -- looks along sin, cos
	gx: number,
	gz: number,
	mode: "drift" | "come" | "tuck",
	who: number?,
	rest: number, -- stands dazed until this time
	thing: Lying?,
}
export type Fold = { x: number, z: number, yaw: number, left: number }
export type Event = { what: string, [string]: any }
export type Deps = { Config: any, Things: any, Land: any, Rng: any }
export type Options = { seed: number, alarm: number, guests: number?, first: boolean?, ids: { number }? }

type Fields = {
	deps: Deps,
	rng: any,
	land: any,
	alarm: number,
	first: boolean,
	guests: number,
	t: number,
	layer: number,
	over: boolean,
	ringing: boolean,
	people: { [number]: Person },
	things: { Lying },
	tuckers: { Tucker },
	folds: { Fold },
	rares: { [number]: { any } },
	nextId: number,
	coming: number, -- friends on their way down: the dream waits for them, and one of them may pull you out
	early: number, -- the last layer that had its early thing
	log: { Event },
}
export type Dream = typeof(setmetatable({} :: Fields, Dream))

local function gap(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

function Dream.new(deps: Deps, o: Options): Dream
	local rng = deps.Rng.new(o.seed)
	local self: Dream = setmetatable(
		{
			deps = deps,
			rng = rng,
			land = deps.Land.new(o.seed, deps.Rng),
			alarm = o.alarm,
			first = o.first == true,
			guests = o.guests or 0,
			t = 0,
			layer = 0,
			over = false,
			ringing = false,
			people = {} :: { [number]: Person },
			things = {} :: { Lying },
			tuckers = {} :: { Tucker },
			folds = {} :: { Fold },
			rares = {},
			nextId = 0,
			coming = 0,
			early = 0,
			log = {} :: { Event },
		} :: Fields,
		Dream
	)
	self.rares = deps.Things.rares(function()
		return rng:next()
	end, deps.Config.layers(o.alarm))
	for _, id in o.ids or {} do
		self:add(id)
	end
	self:sink()
	return self
end

function Dream.say(self: Dream, e: Event)
	table.insert(self.log, e)
end

-- where the beds stand
function Dream.bed(slot: number): (number, number)
	return ({ 0, -12, 12, -24 })[slot] or 24, 0
end

function Dream.add(self: Dream, id: number, x: number?, z: number?)
	self.people[id] = {
		id = id,
		x = x or 0,
		z = z or 0,
		pace = 0,
		still = 0,
		noisy = false,
		hold = nil,
		hidden = nil,
		caught = nil,
		safe = self.t + 3,
	}
end

function Dream.active(self: Dream, id: number): Person?
	local p = self.people[id]
	return if p and not p.caught then p else nil
end

function Dream.free(self: Dream): { Person }
	local out: { Person } = {}
	for _, p in self.people do
		if not p.caught then
			table.insert(out, p)
		end
	end
	table.sort(out, function(a: Person, b: Person)
		return a.id < b.id
	end)
	return out
end

-- lets go; the thing lies where you stand
function Dream.drop(self: Dream, p: Person)
	local thing = p.hold
	if not thing then
		return
	end
	p.hold = nil
	local i = table.find(thing.by, p.id)
	if i then
		table.remove(thing.by, i)
	end
	if #thing.by == 0 then
		thing.x, thing.z = p.x, p.z
		thing.last = p.id
		-- it was heard
		for _, k in self.tuckers do
			if k.mode == "drift" and gap(k.x, k.z, p.x, p.z) < 45 then
				k.mode, k.gx, k.gz = "come", p.x, p.z
			end
		end
	end
	self:say({ what = "thing", thing = thing })
end

function Dream.remove(self: Dream, id: number)
	local p = self.people[id]
	if p then
		self:drop(p)
		self.people[id] = nil
		for _, k in self.tuckers do
			if k.who == id then
				k.who, k.mode = nil, "drift"
			end
		end
	end
end

-- ---------------------------------------------------------------- one layer deeper
-- A free place for something, near somebody who has to find it.
function Dream.place(self: Dream, near: number, far: number, room: number): (number, number)
	local rng, free = self.rng, self:free()
	local bx, bz = 0, 0
	for try = 1, 60 do
		local px, pz = 0, 0
		if #free > 0 then
			local p = rng:pick(free)
			px, pz = p.x, p.z
		end
		local a, d = rng:next() * 6.2832, near + rng:next() * (far - near)
		local x, z = self.deps.Land.pushed(self.land, px + math.cos(a) * d, pz + math.sin(a) * d, 4)
		bx, bz = x, z
		local good = try > 50 or gap(x, z, px, pz) > near * 0.8
		for _, t in self.things do
			good = good and gap(x, z, t.x, t.z) > room
		end
		for _, f in self.folds do
			good = good and gap(x, z, f.x, f.z) > 12
		end
		if good then
			break
		end
	end
	return bx, bz
end

function Dream.lay(self: Dream, id: string, x: number, z: number): Lying
	self.nextId += 1
	local t: Lying = { iid = self.nextId, id = id, x = x, z = z, by = {}, last = nil, tucker = nil, till = nil }
	table.insert(self.things, t)
	return t
end

function Dream.wake(self: Dream) -- one more of them, far from everybody
	local best, bx, bz = -1, 0, 120
	local free = self:free()
	for i = 1, 24 do
		local a = self.rng:next() * 6.2832
		local x, z = math.cos(a) * 122, math.sin(a) * 122
		if self.first and self.layer == 1 then
			x, z = math.cos(i * 0.1) * 30, 118
		end
		local d = 1e9
		for _, p in free do
			d = math.min(d, gap(x, z, p.x, p.z))
		end
		for _, k in self.tuckers do
			d = math.min(d, gap(x, z, k.x, k.z) + 20)
		end
		if d > best then
			best, bx, bz = d, x, z
		end
	end
	table.insert(self.tuckers, {
		x = bx,
		z = bz,
		yaw = math.atan2(-bx, -bz),
		gx = 0,
		gz = 0,
		mode = "drift" :: "drift",
		who = nil,
		rest = 0,
		thing = nil,
	})
end

function Dream.sink(self: Dream)
	local Config, Things, rng = self.deps.Config, self.deps.Things, self.rng
	self.layer += 1
	local keep: { Lying } = {}
	for _, t in self.things do
		if #t.by > 0 or t.tucker then
			table.insert(keep, t)
		end
	end
	self.things = keep
	self.folds = {}
	-- the big wave: they stand still for a moment, and who lay hidden gets time to look for another place
	for _, k in self.tuckers do
		k.rest = math.max(k.rest, self.t + Config.Lull)
	end
	for _, p in self.people do
		if p.hidden then
			p.hidden = nil
			p.safe = math.max(p.safe, self.t + Config.Lull + 1.5)
		end
	end
	for i = 1, Config.Folds do
		local x, z = self:place(if i <= 3 then 24 else 40, if i <= 3 then 55 else 130, 10)
		table.insert(self.folds, { x = x, z = z, yaw = rng:next() * 6.2832, left = Config.FoldLasts })
	end
	local pool = Things.pool(self.layer)
	local list: { string } = {}
	for _, t in self.rares[self.layer] or {} do
		table.insert(list, t.id)
	end
	if self.guests > 0 then
		table.insert(list, Things.LIGHT)
	end
	if self.first and self.layer == 1 then
		self:lay("sheep", 5, -27)
	end
	local twice: { [string]: number } = {}
	for _ = 1, 60 do
		if #list + (if self.first and self.layer == 1 then 1 else 0) >= Config.Things then
			break
		end
		local t = rng:pick(pool)
		if (twice[t.id] or 0) < 2 then
			twice[t.id] = (twice[t.id] or 0) + 1
			table.insert(list, t.id)
		end
	end
	for _, id in list do
		local kind = Things.by[id]
		local x, z =
			self:place(if kind.weight == "great" then 55 else 34, if kind.weight == "small" then 80 else 100, 15)
		self:lay(id, x, z)
	end
	local want = Config.Tuckers[math.min(self.layer, #Config.Tuckers)] + self.guests
	while #self.tuckers < want do
		self:wake()
	end
	self:say({ what = "layer", layer = self.layer })
end

-- Half way through a layer something better comes up for a moment, far away: go, or stay safe?
function Dream.tempt(self: Dream)
	local Config, rng = self.deps.Config, self.rng
	local since = self.t - (self.layer - 1) * Config.Layer
	if self.early < self.layer and since >= Config.EarlyAt then
		self.early = self.layer
		if self.alarm - self.t > 7 then
			local list = {}
			for _, k in self.deps.Things.pool(self.layer + 1) do
				if k.from == math.min(self.layer + 1, 6) then
					table.insert(list, k)
				end
			end
			local kind = rng:pick(list)
			local x, z = self:place(62, 100, 15)
			local t = self:lay(kind.id, x, z)
			t.till = self.t + Config.EarlyStays
			self:say({ what = "early", thing = t })
		end
	end
	for i = #self.things, 1, -1 do
		local t = self.things[i]
		if t.till and self.t > t.till and #t.by == 0 then
			table.remove(self.things, i)
			self:say({ what = "gone", iid = t.iid })
		end
	end
end

-- ---------------------------------------------------------------- you
function Dream.fastest(self: Dream, p: Person): number
	local Config = self.deps.Config
	local t = p.hold
	if not t then
		return Config.Walk
	end
	local w = self.deps.Things.by[t.id].weight
	if w == "great" and #t.by > 1 then
		return Config.Speed.pair
	end
	return Config.Speed[w]
end

function Dream.move(self: Dream, id: number, x: number, z: number, noisy: boolean, dt: number)
	local p = self.people[id]
	if not p then
		return
	end
	local v = gap(x, z, p.x, p.z) / math.max(dt, 1e-3)
	-- creeping further in under your fold is still hiding
	local f = p.hidden and self.folds[p.hidden]
	local creeps = f and not noisy and v < 9 and gap(x, z, f.x, f.z) <= gap(p.x, p.z, f.x, f.z)
	p.pace += (math.min(v, 40) - p.pace) * math.min(1, dt * 9)
	p.x, p.z, p.noisy = x, z, noisy
	p.still = if creeps or p.pace < 1.4 and not noisy then p.still + dt else 0
	local t = p.hold
	if t then
		if #t.by > 1 then
			local mx, mz = 0, 0
			for _, o in t.by do
				mx += self.people[o].x / #t.by
				mz += self.people[o].z / #t.by
			end
			t.x, t.z = mx, mz
			if gap(x, z, mx, mz) > 6 then -- too far apart: the later one lets go
				self:drop(self.people[t.by[#t.by]])
			end
		else
			t.x, t.z = x, z
		end
	end
end

-- what the button would do for you now: "pull" a friend, "take" a thing, "put" down yours
function Dream.offer(self: Dream, id: number, slack: number?): (string?, any)
	local p = self:active(id)
	if not p or self.over then
		return nil, nil
	end
	local reach = self.deps.Config.Reach + (slack or 0)
	local best, found = reach, nil :: any
	for _, o in self.people do
		if o.caught then
			local d = gap(p.x, p.z, o.x, o.z)
			if d < best then
				best, found = d, o
			end
		end
	end
	if found then
		return "pull", found
	end
	best = reach
	for _, t in self.things do
		local open = not t.tucker
			and (#t.by == 0 or #t.by == 1 and t.by[1] ~= id and self.deps.Things.by[t.id].weight == "great")
		if open then
			local d = gap(p.x, p.z, t.x, t.z)
			if d < best then
				best, found = d, t
			end
		end
	end
	if found then
		return "take", found
	end
	if p.hold then
		return "put", p.hold
	end
	return nil, nil
end

-- `want`: what the player saw on the button; if that is no longer so, nothing happens
function Dream.use(self: Dream, id: number, slack: number?, want: string?): string?
	local what, target = self:offer(id, slack)
	if want and want ~= what then
		return nil
	end
	local p = self.people[id]
	if what == "pull" then
		local o: Person = target
		local by = o.caught
		if by then
			local k = self.tuckers[by.by]
			k.mode, k.who, k.rest = "drift", nil, self.t + 2.5
		end
		o.caught = nil
		o.safe, p.safe = self.t + 2.5, math.max(p.safe, self.t + 2)
		self:say({ what = "free", id = o.id, by = id })
	elseif what == "take" then
		self:drop(p)
		local t: Lying = target
		table.insert(t.by, id)
		t.last, t.till = nil, nil
		p.hold = t
		self:say({ what = "thing", thing = t })
	elseif what == "put" then
		self:drop(p)
	end
	return what
end

-- ---------------------------------------------------------------- the ones who tuck in
function Dream.hears(self: Dream, k: Tucker, p: Person): boolean
	local Config = self.deps.Config
	if p.caught or p.hidden or self.t < p.safe then
		return false
	end
	local d = gap(k.x, k.z, p.x, p.z)
	if self.ringing or d < 12 then
		return true
	end
	local hear = Config.Hear * (if self.first and self.layer == 1 then Config.FirstKind else 1)
	if p.noisy then
		return d < hear
	end
	if p.pace < 1.4 then
		return false
	end
	return d < (if p.pace > self:fastest(p) * 0.64 then hear else Config.HearSneak)
end

function Dream.errand(self: Dream, k: Tucker) -- it has heard nothing: tidies up
	local rng = self.rng
	k.mode = "drift"
	-- looked for you where you lie hidden and found nobody: goes to look somewhere else
	for _, p in self.people do
		if p.hidden and gap(k.x, k.z, p.x, p.z) < 25 then
			for _ = 1, 12 do
				local a = rng:next() * 6.2832
				k.gx, k.gz = self.deps.Land.pushed(self.land, p.x + math.cos(a) * 60, p.z + math.sin(a) * 60, 4)
				if gap(k.gx, k.gz, p.x, p.z) > 45 then
					break
				end
			end
			return
		end
	end
	local dice = rng:next()
	if not k.thing and dice < 0.6 then
		local best, found = 60, nil :: Lying?
		for _, t in self.things do
			if t.last and #t.by == 0 and not t.tucker then
				local d = gap(k.x, k.z, t.x, t.z)
				if d < best then
					best, found = d, t
				end
			end
		end
		if found then
			k.gx, k.gz = found.x, found.z
			return
		end
	end
	if dice < 0.35 and #self.things > 0 then
		local t = rng:pick(self.things)
		k.gx, k.gz = t.x, t.z
	else
		k.gx, k.gz = self:place(0, 42, 0)
	end
end

function Dream.walk(self: Dream, i: number, k: Tucker, dt: number)
	local Config, Land = self.deps.Config, self.deps.Land
	local near, who = 1e9, nil :: Person?
	for _, p in self.people do
		if self:hears(k, p) then
			local d = gap(k.x, k.z, p.x, p.z)
			if d < near then
				near, who = d, p
			end
		end
	end
	if who then
		if k.mode ~= "come" then
			self:say({ what = "heard", tucker = i, id = who.id })
		end
		k.mode, k.gx, k.gz = "come", who.x, who.z
	elseif gap(k.x, k.z, k.gx, k.gz) < 3 then
		self:errand(k)
	end
	local want = math.atan2(k.gx - k.x, k.gz - k.z)
	local off = (want - k.yaw + math.pi) % (2 * math.pi) - math.pi
	local most = Config.TuckTurn * dt
	k.yaw += math.clamp(off, -most, most)
	local speed = (Config.TuckSpeed + Config.TuckFaster * (self.layer - 1))
		* (if k.mode == "come" then 1 else Config.TuckDrift)
		* (if self.first and self.layer == 1 then Config.FirstKind else 1)
	local go = speed * dt * math.max(0.3, math.cos(off))
	local x, z = k.x + math.sin(k.yaw) * go, k.z + math.cos(k.yaw) * go
	for j, o in self.tuckers do -- they do not stand in each other
		local d = gap(x, z, o.x, o.z)
		if j ~= i and d < 11 and d > 0.01 then
			x += (x - o.x) / d * dt * 3
			z += (z - o.z) / d * dt * 3
		end
	end
	local px, pz = Land.pushed(self.land, x, z, 2)
	if px ~= x or pz ~= z then -- slides around a pillow
		local nx, nz = px - x, pz - z
		local n = math.sqrt(nx * nx + nz * nz)
		local side = if nx * (k.gz - z) - nz * (k.gx - x) > 0 then 1 else -1
		px, pz = px - nz / n * side * speed * dt * 0.8, pz + nx / n * side * speed * dt * 0.8
	end
	k.x, k.z = px, pz
	local mine = k.thing
	if mine then
		mine.x, mine.z = k.x, k.z
		return
	end
	for _, t in self.things do
		if t.last and #t.by == 0 and not t.tucker and gap(k.x, k.z, t.x, t.z) < 4 then
			t.tucker = i
			k.thing = t
			self:say({ what = "thing", thing = t })
			break
		end
	end
end

function Dream.step(self: Dream, dt: number): { Event }
	local Config = self.deps.Config
	if self.over then
		return {}
	end
	self.t += dt
	if self.t >= self.alarm then
		self.t = self.alarm
		self.over = true
		self:say({ what = "over" })
		local log = self.log
		self.log = {}
		return log
	end
	if self.t >= self.layer * Config.Layer then
		self:sink()
	end
	if not self.ringing and self.t >= self.alarm - Config.Ring then
		self.ringing = true
		self:say({ what = "ring" })
	end
	self:tempt()
	for i, k in self.tuckers do
		if k.mode ~= "tuck" and self.t >= k.rest then
			self:walk(i, k, dt)
		end
	end
	-- under a fold
	for _, p in self.people do
		if p.still < Config.Still or p.caught then
			p.hidden = nil
		elseif not p.hidden then
			local seen = false
			for _, k in self.tuckers do
				seen = seen or (self.t >= k.rest and gap(k.x, k.z, p.x, p.z) < Config.Seen)
			end
			for i, f in self.folds do
				if not seen and f.left > 0 and gap(p.x, p.z, f.x, f.z) < Config.FoldReach then
					p.hidden = i
					self:say({ what = "hide", id = p.id, fold = i })
				end
			end
		end
		local i = p.hidden
		if i then
			local f = self.folds[i]
			f.left -= dt
			if f.left <= 0 then
				p.hidden = nil
				self:say({ what = "flat", fold = i })
			end
		end
	end
	-- its arms
	for i, k in self.tuckers do
		if k.mode ~= "tuck" and self.t >= k.rest then
			for _, p in self.people do
				if not p.caught and not p.hidden and self.t >= p.safe and gap(k.x, k.z, p.x, p.z) < Config.Catch then
					p.caught = { at = self.t, by = i }
					k.mode, k.who = "tuck", p.id
					self:say({ what = "caught", id = p.id, tucker = i })
					break
				end
			end
		end
	end
	local alone = #self:free() == 0 and self.coming == 0
	for id, p in self.people do
		local c = p.caught
		if c and self.t - c.at >= (if alone then Config.TuckTime else Config.Rescue) then
			self:say({ what = "out", id = id, left = self.alarm - self.t })
			local k = self.tuckers[c.by]
			self:remove(id)
			self:errand(k)
		end
	end
	if next(self.people) == nil and self.coming == 0 then
		self.over = true
		self:say({ what = "over" })
	end
	local log = self.log
	self.log = {}
	return log
end

function Dream.results(self: Dream): { [number]: { kind: string?, guest: boolean } }
	local out: { [number]: { kind: string?, guest: boolean } } = {}
	for id, p in self.people do
		out[id] = { kind = if p.hold then p.hold.id else nil, guest = p.caught ~= nil }
	end
	for _, k in self.tuckers do
		local t = k.thing
		local r = t and t.last and out[t.last]
		if t and r then
			r.guest = true
			r.kind = r.kind or t.id
		end
	end
	return out
end

--[[ Events: layer { layer }   early { thing }   gone { iid }   thing { thing } (taken, put down, carried off)   heard { tucker, id }   ring
hide { id, fold }   flat { fold }   caught { id, tucker }   free { id, by }   out { id, left }   over ]]
return Dream
