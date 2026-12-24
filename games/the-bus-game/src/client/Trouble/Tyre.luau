--!strict
--!native
--[[ Tyre: the front wheel on the door side has trodden on something. Jack the bus up, let the old wheel go (it lets go of its last
air as well, and flies), put the new one on, nut by nut, and hang the hub cap back where it belongs.
  Tyre.new(kit, box, seed) -> t: set(done, busy, pair), leave(), step(dt, frame), destroy() ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Paints = require(script.Parent.Parent.Bus.Paints)
local Fx = require(script.Parent.Fx)
local Props = require(script.Parent.Props)
local Tools = require(script.Parent.Tools)

local Tyre = {}
Tyre.__index = Tyre
local v3, v2, cf, ang, c = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local C = Paints.colour
type B = Mesh.Builder

local GROUND = -1.5
local R = 2.25
local HUB = v3(9.62, R + GROUND, -9.2)
local LIE = ang(0, 0, -pi / 2) -- a lathe around the axle, its outside looks along +X
local RUBBER = c(58, 52, 62)
local NUTS = 5
local STAR = { 1, 3, 5, 2, 4 } -- the order in which a careful mechanic does it
local JACK = cf(9.95, GROUND, -12.55)
local DISH = cf(10.95, GROUND + 0.05, -5.7) * ang(0, 0.4, 0.05)
local LEANS = cf(10.35, GROUND + R - 0.05, -3.3) * ang(0, 0, 0.2)
local LAMP = cf(11.2, GROUND, -13.2) * ang(0, 0.5, 0)

local function rim(b: B, plate: Color3)
	-- the steel plate behind the cap, with the five bolts it waits for
	Tools.band(b, {
		v2(1.46, 0.76),
		v2(1.36, 0.72),
		v2(1.3, 0.44),
		v2(1.12, 0.38),
		v2(0.52, 0.5),
		v2(0.42, 0.66),
		v2(0.3, 0.66),
		v2(0.28, 0.3),
	}, 28, LIE, { C.cream, C.cream, plate, plate, plate, plate, C.dark, C.dark })
	b:lathe({ v2(0, 0.28), v2(0.3, 0.3) }, 12, LIE, C.dark)
	b:lathe({ v2(0, -0.6), v2(1.2, -0.6) }, 20, LIE, plate)
	for i = 1, NUTS do
		local a = i / NUTS * 2 * pi
		b:lathe(
			{ v2(0.09, 0.4), v2(0.09, 0.82), v2(0, 0.86) },
			7,
			LIE * cf(cos(a) * 0.78, 0, sin(a) * 0.78),
			c(120, 112, 124)
		)
	end
end
local function round(b: B)
	Tools.band(b, {
		v2(1.1, -0.72),
		v2(R * 0.8, -0.82),
		v2(R * 0.95, -0.66),
		v2(R, -0.34),
		v2(R, 0.34),
		v2(R * 0.95, 0.66),
		v2(R * 0.8, 0.82),
		v2(1.42, 0.78),
	}, 30, LIE, RUBBER)
	Tools.band(b, { v2(1.78, 0.8), v2(1.76, 0.86), v2(1.54, 0.85), v2(1.5, 0.76) }, 30, LIE, c(230, 214, 186))
	for i = 1, 20 do
		local t = i / 20 * 2 * pi
		for _, s in { -1, 1 } do
			b:box(
				v3(0.5, 0.12, 0.34),
				0.03,
				LIE * ang(0, t + s * 0.08, 0) * cf(R, 0.33 * s, 0) * ang(0, 0, pi / 2),
				RUBBER
			)
		end
	end
end
local function wheel(): B
	local b = Mesh.new()
	round(b)
	rim(b, C.coral)
	b:shade({ low = 0.86, high = 1.04, under = 0.12, grain = 0.06 })
	return b
end
-- no air left: it is flat below, its cheeks hang out, and it has a plaster from the last time
local function flat(): B
	local b = Mesh.new()
	round(b)
	for i, p in b.p do
		local r = math.sqrt(p.Y * p.Y + p.Z * p.Z)
		local soft = math.clamp((r - 1.36) / 0.5, 0, 1)
		local low = -1.42
		if p.Y < low then
			local over = (low - p.Y) / (R + low)
			local y = low + (p.Y - low) * 0.12
			b.p[i] = v3(p.X * (1 + 0.5 * over * soft) + 0.1 * noise(p.Z * 2, 1), y, p.Z * (1 + 0.16 * over))
		else
			local sag = noise(p.Y * 1.3, p.Z * 1.3, 4) * 0.14 * soft
			b.p[i] = v3(p.X * (1 + sag), p.Y * (1 - 0.05 * soft) - 0.05 * soft, p.Z)
		end
	end
	rim(b, c(176, 104, 74))
	-- the plaster: two strips, crossed
	local at = LIE * ang(0, 2.3, 0) * cf(1.9, 0.95, 0)
	for _, a in { 0.5, -0.9 } do
		b:box(v3(0.66, 0.05, 0.24), 0.02, at * ang(0, a, 0), c(240, 190, 150))
	end
	b:shade({ low = 0.8, high = 1.02, under = 0.16, grain = 0.08 })
	return b
end
-- the cap with its star, as it sits on every wheel of this bus. Its rim lies at y = 0, it is round towards +X
local function cap(): B
	local b = Mesh.new()
	Tools.band(b, {
		v2(1.24, 0.6),
		v2(1.38, 0.6),
		v2(1.3, 0.8),
		v2(1.05, 0.72),
		v2(0.86, 0.96),
		v2(0.5, 1.17),
		v2(0.02, 1.2),
	}, 26, LIE, C.cream)
	b:lathe({ v2(0.1, 1.19), v2(0, 1.2) }, 10, LIE, C.cream)
	-- hollow behind
	Tools.band(b, { v2(0.01, 1.08), v2(0.5, 1.04), v2(0.8, 0.88), v2(1.24, 0.6) }, 22, LIE, C.brass:Lerp(C.dark, 0.35))
	local star = {}
	for i = 0, 9 do
		local t = i / 10 * 2 * pi
		local r = if i % 2 == 0 then 0.44 else 0.2
		star[i + 1] = v2(sin(t) * r, cos(t) * r)
	end
	b:extrude(star, 0.1, 0.03, cf(1.24, 0, 0) * ang(0, -pi / 2, 0), C.coral)
	b:shade({ low = 0.9, high = 1.04, under = 0.1, grain = 0.05 })
	return b
end
-- a rack jack: foot, a toothed bar taller than a kid, and a box that climbs up it when somebody pumps the lever
local function bar(): B
	local b = Mesh.new()
	b:box(v3(1.3, 0.24, 1.3), 0.08, cf(0, 0.12, 0), C.wood)
	b:lathe({ v2(0.5, 0.24), v2(0.42, 0.4), v2(0.24, 0.5) }, 14, nil, C.iron)
	b:box(v3(0.3, 3.9, 0.36), 0.05, cf(0, 2.2, 0), c(92, 94, 116))
	for i = 0, 13 do
		b:box(v3(0.16, 0.12, 0.34), 0.03, cf(0.2, 0.7 + i * 0.25, 0) * ang(0, 0, 0.5), c(122, 124, 146))
	end
	b:lathe({ v2(0.27, 4.1), v2(0.3, 4.2), v2(0.22, 4.4), v2(0, 4.48) }, 12, nil, C.brass)
	b:shade({ low = 0.8, high = 1.1, grain = 0.05 })
	return b
end
local function runner(): B
	local b = Mesh.new()
	b:box(v3(0.72, 0.95, 0.78), 0.14, nil, C.coral)
	b:lathe({ v2(0.2, 0.36), v2(0.17, 0.5), v2(0, 0.54) }, 12, ang(-pi / 2, 0, 0), C.brass)
	b:lathe({ v2(0.2, 0.36), v2(0.17, 0.5), v2(0, 0.54) }, 12, ang(pi / 2, 0, 0), C.brass)
	-- the toe that goes under the bus
	b:box(v3(1.1, 0.26, 0.6), 0.08, cf(-0.72, 0.2, 0), c(92, 94, 116))
	b:shade({ low = 0.82, high = 1.08, grain = 0.05 })
	return b
end
local function lever(): B
	local b = Mesh.new()
	b:tube({ v3(0, 0, 0), v3(1.2, 0.05, 0), v3(2.5, 0, 0) }, 0.1, 8, c(92, 94, 116))
	b:tube({ v3(1.8, 0.02, 0), v3(2.3, 0.02, 0), v3(2.7, 0, 0) }, 0.17, 9, C.teal)
	b:blob(Vector3.one * 0.2, 1, cf(2.72, 0, 0), C.cream)
	b:shade({ low = 0.86, high = 1.08, grain = 0.04 })
	return b
end
-- a wheel brace: a cross with a socket at each end, one of them painted by a kid
local function brace(): B
	local b = Mesh.new()
	b:tube({ v3(0, -1.25, 0), v3(0, 1.25, 0) }, 0.09, 8, c(110, 112, 134))
	b:tube({ v3(0, 0, -1.25), v3(0, 0, 1.25) }, 0.09, 8, c(110, 112, 134))
	b:tube({ v3(-0.5, 0, 0), v3(0.2, 0, 0) }, 0.1, 8, c(110, 112, 134))
	b:lathe({ v2(0.16, -0.3), v2(0.27, -0.26), v2(0.27, 0.2), v2(0.12, 0.3) }, 10, cf(-0.6, 0, 0) * LIE, C.iron)
	for i = 0, 3 do
		local d = ang(i * pi / 2, 0, 0) * v3(0, 1.3, 0)
		b:blob(Vector3.one * 0.2, 1, cf(d), if i == 0 then C.coral else C.brass)
	end
	return b
end
-- what it trod on. All of them point along +X, the tip is at -0.7
local WHAT: { (B) -> () } = {
	function(b: B) -- a nail out of somebody's tree house
		b:tube({ v3(-0.7, 0, 0), v3(-0.3, 0, 0), v3(1.1, 0, 0) }, function(t)
			return 0.02 + 0.12 * math.min(1, t * 3)
		end, 9, c(150, 150, 172))
		b:lathe(
			{ v2(0.12, 1.02), v2(0.42, 1.08), v2(0.44, 1.18), v2(0.3, 1.26), v2(0, 1.28) },
			16,
			LIE,
			c(176, 176, 196)
		)
	end,
	function(b: B) -- a fork, and the carrot is still on it
		local steel = c(196, 194, 208)
		for i = -1, 1 do
			b:tube({ v3(-0.7, 0, i * 0.2), v3(0, 0, i * 0.2), v3(0.3, 0, i * 0.13) }, function(t)
				return 0.02 + 0.05 * math.min(1, t * 4)
			end, 6, steel)
		end
		b:tube({ v3(0.24, 0, 0), v3(0.5, 0, 0), v3(1.2, 0, 0), v3(1.75, 0, 0) }, function(t)
			return if t < 0.3 then 0.24 - t * 0.55 else 0.08 + (t - 0.3) * 0.1
		end, 9, steel)
		b:lathe(
			{ v2(0, -0.36), v2(0.33, -0.34), v2(0.36, -0.2), v2(0.36, 0.02), v2(0.3, 0.08), v2(0, 0.09) },
			14,
			cf(0.12, 0, 0) * LIE,
			c(240, 128, 46)
		)
	end,
	function(b: B) -- a pencil: somebody was going to do homework
		b:tube({ v3(-0.72, 0, 0), v3(-0.4, 0, 0), v3(-0.36, 0, 0), v3(1.1, 0, 0) }, function(t)
			return 0.02 + 0.19 * math.min(1, t * 3)
		end, 6, { c(60, 50, 60), c(232, 196, 150), C.mustard, C.mustard })
		b:lathe({ v2(0.23, 1.06), v2(0.24, 1.3), v2(0.2, 1.31) }, 12, LIE, c(196, 196, 206))
		b:lathe({ v2(0.2, 1.3), v2(0.2, 1.52), v2(0.12, 1.6), v2(0, 1.61) }, 12, LIE, c(236, 134, 136))
	end,
}

local kit: { [string]: MeshPart } = {}
local loading, loaded = false, false
function Tyre.load()
	if loading then
		while not loaded do
			task.wait()
		end
		return
	end
	loading = true
	Tools.load()
	local jobs: { { any } } = {
		{ "wheel", wheel },
		{ "flat", flat },
		{ "cap", cap },
		{ "bar", bar },
		{ "runner", runner },
		{ "lever", lever },
		{ "brace", brace },
	}
	for i, fill in WHAT do
		table.insert(jobs, {
			"what" .. i,
			function()
				local b = Mesh.new()
				fill(b)
				b:shade({ low = 0.84, high = 1.08, grain = 0.04 })
				return b
			end,
		})
	end
	for _, j in jobs do
		kit[j[1]] = j[2]():build({ smooth = 45, name = j[1], reflectance = if j[1] == "cap" then 0.04 else 0 })
	end
	loaded = true
end

local function bolt(i: number): Vector3
	local a = i / NUTS * 2 * pi
	return (LIE * v3(cos(a) * 0.78, 0, sin(a) * 0.78))
end

function Tyre.new(o: any, box: Instance, seed: number): any
	local self: any = setmetatable({}, Tyre)
	self.kit, self.box = o, box
	self.k, self.want, self.t, self.click = 0, 0, 0, 0
	self.props = Props.new(box)
	self.off, self.on = 0, 0
	-- the wheel of the bus itself, hidden while somebody works on it
	local shell = o.bus and o.bus.shell
	for _, w in if shell then shell.wheels else {} do
		if w.home.Position.X > 0 and w.home.Position.Z < 0 then
			self.mine = w
		end
	end
	local rng = Random.new(seed * 131 + 7)
	self.post = v3(16.6 + rng:NextNumber(-0.4, 0.6), GROUND, rng:NextNumber(0.5, 3.5))
	self.whatNo = seed % #WHAT + 1
	self.snailOn = seed % 2 == 0
	task.spawn(function()
		Tyre.load()
		Fx.load()
		if self.gone then
			return
		end
		self:build()
	end)
	return self
end
function Tyre.build(self: any)
	local p = self.props
	-- a step back from the wheel: closer up one saw nothing but the mudguard
	self.fence = Tools.fence(self.box, { { v3(2.7, 7, 7.4), v3(10.1, 2, -8.6) } })
	if self.mine then
		self.mine.part.Transparency = 1
		if self.mine.foot then
			self.mine.foot.Transparency = 1
		end
	end
	self.old = p:add(kit.flat, cf(HUB), true)
	self.nail = p:add(kit["what" .. self.whatNo], cf(HUB), true)
	self.capP = p:add(kit.cap, cf(HUB), true)
	self.new = p:add(kit.wheel, LEANS)
	self.barP = p:add(kit.bar, JACK * cf(0, -5, 0))
	self.runP = p:add(kit.runner, JACK * cf(0, -5, 0))
	self.levP = p:add(kit.lever, JACK * cf(0, -5, 0))
	self.cross = p:add(kit.brace, DISH * cf(0.3, 0.9, 0))
	self.cross.hidden = true
	self.nuts = {}
	for i = 1, NUTS do
		self.nuts[i] = p:add(Tools.kit.nut, cf(HUB + bolt(i)) * ang(0, pi / 2, 0), true)
		self.nuts[i].hidden = true
	end
	self.lamp = Tools.light(p, LAMP * cf(0, 6, 0))
	self.stake = p:add(Tools.kit.post, cf(self.post))
	self.snail = p:add(Tools.kit.snail, cf(self.post + v3(0, 3.66, 0)) * ang(0, -1.9, 0))
	self.built = true
	-- it begins: the lamp is set down, the jack stamps its foot, the cap jumps off and becomes a dish
	p:fly(self.lamp.body, LAMP, 0.35, 0.4)
	p:fly(self.lamp.flame, LAMP, 0.35, 0.4)
	task.delay(0.25, function()
		if self.gone then
			return
		end
		p:fly(self.barP, JACK, 0.4, 0, 0, function()
			self:snd("tyre_jack", JACK.Position)
			Tools.dust(self.box, JACK.Position, 8, 1.6)
		end)
		task.wait(0.25)
		if self.gone then
			return
		end
		self:snd("tyre_cap_off", HUB)
		for _, n in self.nuts do
			n.hidden = false
		end
		p:fly(self.capP, DISH * cf(0, 1.24, 0) * ang(0, 0, -pi / 2), 0.6, 2.2, -1, function()
			self:snd("tyre_cap_land", DISH.Position)
		end)
	end)
end
function Tyre.snd(self: any, name: string, at: Vector3, k: number?)
	self.kit.sound(name, at, k)
end
function Tyre.set(self: any, done: number, busy: boolean, pair: boolean)
	self.want, self.busy, self.pair = done, busy, pair
end

-- the last air: round and round, up over everybody's heads, and down over the post like a ring at the fair
local FLY, RING = 2.3, 1.5
function Tyre.escape(self: any, dt: number)
	local f = self.away
	f.t += dt
	local old = self.old
	local k = f.t / FLY
	local top = self.post + v3(0, 4.4, 0)
	if k < 1 then
		local e = k * k * (3 - 2 * k)
		local wide = sin(k * pi) * 3.6
		local a = k * 17
		local at = HUB:Lerp(top, e)
			+ v3(cos(a) * wide * 0.6 + sin(k * pi) * 2, sin(k * pi) * 7.5 + sin(a * 1.4) * 0.6, sin(a) * wide)
		local flap = sin(f.t * 60) * 0.1
		old.at = cf(at) * ang(a * 1.3 * (1 - e), a * 0.8 * (1 - e), e * pi / 2)
		old.size = v3(1 - k * 0.35 + flap, 1 - flap * 0.5, 1 - flap * 0.5)
		f.puff += dt
		if f.puff > 0.045 then
			f.puff = 0
			Fx.fling(self.box, {
				n = 1,
				at = at,
				speed = { 2, 5 },
				cone = 1,
				size = { 0.35, 0.8 },
				color = { c(236, 226, 214), c(206, 194, 196) },
				life = { 0.35, 0.7 },
				grow = 1.7,
				shape = "smoke",
			})
		end
	else
		-- round the post it goes, lower and faster, and lies still
		if not f.rang then
			f.rang = true
			self:snd("tyre_ring", top)
			self.snail.squash = 0.24
		end
		local q = math.min(1, (f.t - FLY) / RING)
		local fall = math.min(1, q / 0.45)
		local y = GROUND + 0.62 + (top.Y - GROUND - 0.62) * (1 - fall * fall)
		local tilt = (1 - q) ^ 1.6 * 0.5
		local turn = 6 * q + 34 * q * q
		old.at = cf(self.post.X, y + tilt * 1.1, self.post.Z)
			* ang(0, turn, 0)
			* ang(tilt, 0, 0)
			* ang(0, -turn * 0.9, 0)
			* ang(0, 0, pi / 2)
		old.size = v3(0.65, 1, 1)
		if fall >= 1 and not f.down then
			f.down = true
			self:snd("tyre_flop", self.post)
			Tools.dust(self.box, self.post, 12, 4)
		end
		if q >= 1 then
			self.away, self.lies = nil, true
			-- and one last little breath
			Fx.fling(self.box, {
				n = 3,
				at = self.post + v3(1.6, 1.2, 0),
				speed = { 2, 3 },
				cone = 0.2,
				size = { 0.3, 0.5 },
				color = { c(236, 226, 214) },
				life = { 0.7, 1 },
				grow = 1.8,
				shape = "smoke",
			})
		end
	end
end

function Tyre.step(self: any, dt: number, frame: CFrame)
	self.t += dt
	if not self.built then
		return
	end
	local p, t = self.props, self.t
	-- the server counts in steps of a fifth of a second
	self.k += math.clamp(self.want - self.k, -1, dt * 0.24)
	local k = self.k
	self.lamp.step(dt, if self.left then 0 else 1)

	-- the jack. Up to 0.36, and down again after the last nut
	local up = math.clamp(k / 0.34, 0, 1) * (1 - Fx.ease((k - 0.89) / 0.09))
	local pumping = self.busy and (k < 0.34 or (k > 0.88 and k < 0.99))
	self.pump = (self.pump or 0) + dt * (if pumping then (if self.pair then 9 else 6) else 0)
	local swing = sin(self.pump) * (if pumping then 1 else 0.3)
	if pumping and math.floor(self.pump / (2 * pi)) ~= self.click then
		self.click = math.floor(self.pump / (2 * pi))
		self:snd("tyre_pump", JACK.Position, 0.7)
	end
	local top = self.barP.at * cf(0, 0.55 + up * 0.62, 0)
	self.runP.at = top
	self.levP.at = top * cf(0.2, 0.1, 0) * ang(0, -0.85, 0) * ang(0, 0, 0.35 + swing * 0.42)

	-- the old wheel: pressed flat, then it only hangs there
	if not self.gone1 then
		local shake = if self.busy and k > 0.34 then sin(t * 38) * 0.015 else 0
		local load = 1 - up
		self.old.size = v3(1 + load * 0.16, 1 - load * 0.07, 1 + load * 0.05)
		self.old.at = cf(HUB + v3(0, -0.1 * load, shake))
		if k >= 0.47 then
			self.gone1 = true
			self.away = { t = 0, puff = 0 }
			self.old.on = false
			self:snd("tyre_away", HUB)
			Tools.dust(self.box, HUB + v3(1, 0, 0), 8, 1)
			-- what did it stands in the ground, for whoever wants to see it
			self.nail.on = false
			p:fly(self.nail, cf(12.5, GROUND + 0.62, -11.3) * ang(0.1, 0.4, pi / 2 - 0.14), 0.7, 3.4, 2, function()
				self:snd("tyre_nail", v3(12.4, GROUND, -11.8))
			end)
		else
			self.nail.at = self.old.at
				* cf(1.02, -0.78, 1.52)
				* ang(0, -0.5, -0.34)
				* ang(0, 0, sin(t * 21) * 0.05 * (if self.busy then 1 else 0))
		end
	elseif self.away then
		self:escape(dt)
	end

	-- the nuts: off into the dish, later back out of it
	local offTo = math.clamp(math.floor((k - 0.3) / 0.032), 0, NUTS)
	if k < 0.52 and offTo > self.off then
		self.off += 1
		local i = STAR[self.off]
		local n = self.nuts[i]
		self.turning = { i = i, t = 0, way = -1 }
		self:snd("tyre_nut_off", HUB)
		task.delay(0.16, function()
			if self.gone then
				return
			end
			n.on = false
			p:fly(
				n,
				DISH * cf(cos(i * 1.9) * 0.5, 0.36 + i * 0.04, sin(i * 1.9) * 0.5) * ang(pi / 2 + 0.3, i, 0.2),
				0.4,
				1.6,
				2,
				function()
					self:snd("tyre_nut_in", DISH.Position, 0.6)
				end,
				0.1
			)
		end)
	end
	if k >= 0.56 and not self.hung then
		self.hung = true
		self:snd("tyre_hop", LEANS.Position)
		self.new.squash = 0.24
		task.delay(0.12, function()
			if self.gone then
				return
			end
			p:fly(self.new, cf(HUB + v3(1.7, 0.2, 0)), 0.36, 2.6, -1, function()
				self.new.on = true
				p:fly(self.new, cf(HUB), 0.12, 0, 0, function()
					self:snd("tyre_on", HUB)
					Tools.glint(self.box, HUB + v3(0.9, 0, 0), 10)
				end, 0.16)
			end, 0)
		end)
	end
	local onTo = math.clamp(math.floor((k - 0.62) / 0.046), 0, NUTS)
	if self.hung and onTo > self.on then
		self.on += 1
		local i = STAR[self.on]
		self:snd("tyre_nut_up", DISH.Position, 0.6)
		p:fly(self.nuts[i], cf(HUB + bolt(i) + v3(0.62, 0, 0)) * ang(0, pi / 2, 0), 0.32, 1.1, 1, function()
			self.nuts[i].on = true
			self.turning = { i = i, t = 0, way = 1 }
			self:snd("tyre_nut_on", HUB)
		end, 0)
	end
	-- the brace goes to the nut that is being turned
	local turn = self.turning
	if turn then
		turn.t += dt
		local q = math.min(1, turn.t / 0.5)
		local spot = HUB + bolt(turn.i)
		local n = self.nuts[turn.i]
		if turn.way > 0 then
			n.at = cf(spot + v3(0.62 * (1 - q) + 0.62 * 0, 0, 0)) * ang(0, pi / 2, 0) * ang(0, 0, q * 9)
			n.at += v3(0.58 * q, 0, 0)
		end
		self.cross.hidden = false
		self.cross.on = true
		self.cross.at = cf(spot + v3(1.28 + (if turn.way < 0 then q * 0.3 else (1 - q) * 0.2), 0, 0))
			* ang(turn.way * q * 9, 0, 0)
		if q >= 1 then
			if turn.way > 0 then
				Tools.glint(self.box, spot + v3(0.8, 0, 0), 4)
			end
			self.turning = nil
		end
	else
		self.idle = (self.idle or 0) + dt
		if self.idle > 0.6 or k > 0.99 then
			self.cross.on = false
			self.cross.hidden = false
			self.cross.at = cf(12.35, GROUND + 0.3, -6.6) * ang(0.2, 0.5, pi / 2)
		end
	end
	if turn then
		self.idle = 0
	end

	-- the new one takes the weight: once fat, then round
	if self.hung and not self.new.fly and not self.new.squash then
		local s = math.clamp((k - 0.89) / 0.09, 0, 1)
		local boing = if s > 0 and s < 1 then sin(s * pi) * 0.09 else 0
		self.new.size = v3(1 + boing * 1.6, 1 - boing, 1 + boing * 0.6)
	end
	-- the cap: over the nuts, clonk, and it shines
	if k >= 0.985 and not self.capped then
		self.capped = true
		self:snd("tyre_cap_up", DISH.Position)
		p:fly(self.capP, cf(HUB + v3(0.7, 0, 0)), 0.42, 2.4, 1, function()
			self.capP.on = true
			p:fly(self.capP, cf(HUB), 0.09, 0, 0, function()
				self:snd("tyre_done", HUB)
				for _, n in self.nuts do
					n.hidden = true
				end
				Tools.glint(self.box, HUB + v3(1.3, 0, 0), 26)
				Tools.dust(self.box, HUB + v3(0.6, -2, 0), 10, 3)
				self.finished = true
			end, 0.2)
		end, 0)
	end
	-- the snail follows it all with its head
	self.snail.at = cf(self.post + v3(0, 3.66, 0)) * ang(0, -1.9 + noise(t * 0.4, 2) * 0.5, 0)
	p:step(dt, frame)
end
-- the bus drives on: what hangs on it is the bus's own wheel again
function Tyre.leave(self: any)
	self.left = true
	for _, f in self.fence or {} do
		f:Destroy()
	end
	if self.mine then
		self.mine.part.Transparency = 0
		if self.mine.foot then
			self.mine.foot.Transparency = 0
		end
	end
	if self.built then
		for _, x in { self.old, self.nail, self.capP, self.new } do
			if x.on then
				x.hidden = true
			end
		end
		for _, n in self.nuts do
			if n.on then
				n.hidden = true
			end
		end
		-- the tools are taken along
		for _, x in { self.barP, self.runP, self.levP, self.cross } do
			x.hidden = true
		end
	end
end
function Tyre.destroy(self: any)
	self.gone = true
	self:leave()
end

return Tyre
