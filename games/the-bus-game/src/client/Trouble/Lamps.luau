--!strict
--!native
--[[ Lamps: both eyes of the bus are dark. In one of them sticks a branch with a nest on it, over the other hangs a kite. Take that
away, open the glass, screw the black bulb out and a new one in: first it flickers, then the bus opens its eyes.
  Lamps.new(kit, box, seed) -> t: set(done, busy, pair), leave(), step(dt, frame), destroy() ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Paints = require(script.Parent.Parent.Bus.Paints)
local Fx = require(script.Parent.Fx)
local Props = require(script.Parent.Props)
local Tools = require(script.Parent.Tools)
local Hurt = require(script.Parent.Hurt)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Lamps = {}
Lamps.__index = Lamps
local v3, v2, cf, ang, c = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local C = Paints.colour
type B = Mesh.Builder

local GROUND = -1.5
local CRATE = cf(0, GROUND, -28.6) * ang(0, 0.16, 0)

-- everything of a lamp looks along +Y, like the lamps in Bus/Shell
local function bowl(): B
	local b = Mesh.new()
	Tools.band(
		b,
		{ v2(0.02, -0.2), v2(0.3, -0.2), v2(0.66, -0.14), v2(1.06, 0.02), v2(1.3, 0.24), v2(1.34, 0.36) },
		30,
		ang(pi, 0, 0),
		C.dark
	)
	-- a lathe looks outwards; a bowl is looked into. So its faces are turned round
	for i, p in b.p do
		b.p[i] = v3(p.X, -p.Y, p.Z)
		local r = math.sqrt(p.X * p.X + p.Z * p.Z) / 1.34
		b.c[i] = c(40, 34, 48):Lerp(c(158, 148, 154), r * r)
	end
	-- the socket
	b:lathe({ v2(0.4, -0.2), v2(0.4, 0.06), v2(0.3, 0.1), v2(0.28, -0.1) }, 16, nil, C.brass)
	b:shade({ low = 0.9, high = 1.06, under = 0, grain = 0.05 })
	return b
end
-- the glass in its ring, hinged at the origin; its middle is at x = 1.42
local function glass(): (B, B)
	local ring, pane = Mesh.new(), Mesh.new()
	local mid = cf(1.42, 0, 0)
	-- as a hose laid in a circle: a lathe would close it with a lid
	local loop = {}
	for i = 0, 36 do
		local a = i / 36 * 2 * pi
		loop[i + 1] = v3(1.42 + cos(a) * 1.36, 0.12, sin(a) * 1.36)
	end
	ring:tube(loop, 0.13, 8, C.brass)
	ring:lathe({ v2(0.12, -0.02), v2(0.14, 0.12), v2(0.12, 0.26) }, 8, nil, C.brass)
	ring:lathe({ v2(0.12, 0.12), v2(0.14, 0.24), v2(0, 0.3) }, 10, cf(2.88, 0, 0), C.coral)
	ring:shade({ low = 0.9, high = 1.05, under = 0.1, grain = 0.04 })
	local profile = {}
	for i = 0, 7 do
		local q = i / 7
		profile[i + 1] = v2(1.3 * (1 - q), 0.14 + 0.42 * (1 - (1 - q) ^ 2))
	end
	pane:lathe(profile, 32, mid, c(222, 232, 236))
	return ring, pane
end
local function bulb(dead: boolean): (B, B)
	local foot, ball = Mesh.new(), Mesh.new()
	foot:lathe({
		v2(0, -0.28),
		v2(0.14, -0.26),
		v2(0.27, -0.16),
		v2(0.3, -0.12),
		v2(0.26, -0.06),
		v2(0.3, 0),
		v2(0.26, 0.06),
		v2(0.3, 0.12),
		v2(0.28, 0.2),
	}, 14, nil, if dead then c(150, 118, 78) else C.brass)
	foot:shade({ low = 0.85, high = 1.05, grain = 0.05 })
	local soot =
		{ c(66, 58, 64), c(74, 66, 72), c(92, 86, 94), c(112, 106, 112), c(84, 76, 84), c(48, 42, 48), c(40, 34, 40) }
	local warm = {}
	for i = 1, 7 do
		warm[i] = c(255, 224 + math.min(i, 8 - i) * 4, 166 + math.min(i, 8 - i) * 10)
	end
	ball:lathe({
		v2(0.27, 0.18),
		v2(0.34, 0.34),
		v2(0.56, 0.62),
		v2(0.62, 0.86),
		v2(0.54, 1.12),
		v2(0.32, 1.32),
		v2(0, 1.4),
	}, 20, nil, if dead then soot else warm)
	return foot, ball
end
local function branch(): B
	local b = Mesh.new()
	local bark = c(120, 84, 62)
	b:tube(Mesh.curve({ v3(0, -0.1, 0), v3(0.25, 1.1, 0.1), v3(0.1, 2.1, 0.5), v3(0.6, 3, 0.7) }, 5), function(t)
		return 0.17 - t * 0.12
	end, 7, bark)
	b:tube(Mesh.curve({ v3(0.2, 1.1, 0.12), v3(-0.5, 1.7, 0.1), v3(-0.9, 2.4, 0.4) }, 4), function(t)
		return 0.1 - t * 0.07
	end, 6, bark)
	local leaves = { c(206, 112, 48), c(226, 156, 58), c(170, 72, 48) }
	for i = 1, 13 do
		local a = i * 2.4
		local at = if i % 3 == 0 then v3(-0.9, 2.3, 0.4) elseif i % 3 == 1 then v3(0.6, 2.9, 0.7) else v3(0.15, 2.1, 0.5)
		b:blob(v3(0.36, 0.07, 0.2), 1, cf(at) * ang(a, a * 1.7, a * 0.6) * cf(0.34, 0, 0), leaves[i % 3 + 1])
	end
	-- the nest in the fork: rounds of straw, and in it two eggs in knitted caps
	local nest = cf(-0.18, 1.62, 0.14)
	for i = 0, 3 do
		local loop = {}
		for k = 0, 14 do
			local a = k / 14 * 2 * pi
			local r = 0.36 + i * 0.05
			loop[k + 1] = nest * v3(cos(a) * r, i * 0.09, sin(a) * r + sin(a * 3 + i) * 0.03)
		end
		b:tube(loop, 0.075, 6, if i % 2 == 0 then c(214, 172, 104) else c(184, 136, 80))
	end
	b:blob(v3(0.36, 0.1, 0.36), 1, nest, c(170, 124, 74))
	for i = -1, 1, 2 do
		b:blob(v3(0.15, 0.2, 0.15), 2, nest * cf(0.15 * i, 0.28, 0.02), c(236, 228, 210))
		b:lathe(
			{ v2(0.15, 0.32), v2(0.16, 0.38), v2(0.1, 0.48), v2(0, 0.5) },
			10,
			nest * cf(0.15 * i, 0, 0.02),
			if i < 0 then C.coral else C.teal
		)
	end
	b:shade({ low = 0.8, high = 1.08, under = 0.2, grain = 0.05 })
	return b
end
local function kite(): B
	local b = Mesh.new()
	local p = { v3(0, 1.5, 0), v3(1.05, 0.25, -0.16), v3(0, -1.5, 0), v3(-1.05, 0.25, -0.16), v3(0, 0.25, 0.16) }
	local cols = { C.coral, C.mustard, C.teal, C.cream }
	for i = 1, 4 do
		local j = i % 4 + 1
		for _, s in { 1, -1 } do
			local off = v3(0, 0, 0.02 * s)
			local x, y, z = b:vert(p[i] + off, cols[i]), b:vert(p[j] + off, cols[i]), b:vert(p[5] + off, cols[i])
			if s > 0 then
				b:tri(x, z, y)
			else
				b:tri(x, y, z)
			end
		end
	end
	b:tube({ p[1], p[5], p[3] }, 0.045, 5, C.honey)
	b:tube({ p[4], p[5] + v3(0, 0, 0.02), p[2] }, 0.04, 5, C.honey)
	b:shade({ low = 0.92, high = 1.05, under = 0, grain = 0.03 })
	return b
end
local function crate(): B
	local b = Mesh.new()
	for i = 0, 2 do
		local wood = if i % 2 == 0 then C.honey else c(176, 118, 70)
		for _, s in { -1, 1 } do
			b:box(v3(1.9, 0.24, 0.1), 0.03, cf(0, 0.16 + i * 0.3, 0.6 * s), wood)
			b:box(v3(0.1, 0.24, 1.2), 0.03, cf(0.92 * s, 0.16 + i * 0.3, 0), wood)
		end
	end
	b:box(v3(1.8, 0.1, 1.2), 0.03, cf(0, 0.08, 0), c(150, 100, 66))
	-- wood wool
	b:blob(v3(0.86, 0.24, 0.54), 2, cf(0, 0.36, 0), c(236, 206, 146), Mesh.rough(0.22, 3, 5))
	b:shade({ low = 0.8, high = 1.06, grain = 0.06 })
	return b
end

local kit: { [string]: MeshPart } = {}
local loading, loaded = false, false
function Lamps.load()
	if loading then
		while not loaded do
			task.wait()
		end
		return
	end
	loading = true
	Tools.load()
	local function build(name: string, b: B, o: any?)
		local opt = o or {}
		opt.smooth, opt.name = opt.smooth or 50, name
		kit[name] = b:build(opt) :: any
	end
	build("bowl", bowl(), { reflectance = 0.06 })
	local r, p = glass()
	build("ring", r, { reflectance = 0.05 })
	build("pane", p, { smooth = 90, reflectance = 0.25 })
	for i, name in { "old", "new" } do
		local f, g = bulb(i == 1)
		build(name .. "Foot", f, { reflectance = 0.06 })
		build(name .. "Ball", g, {
			smooth = 90,
			reflectance = if i == 1 then 0.12 else 0,
		})
	end
	build("branch", branch())
	build("kite", kite(), { smooth = 20 })
	build("crate", crate())
	loaded = true
end

function Lamps.new(o: any, box: Instance, seed: number): any
	local self: any = setmetatable({}, Lamps)
	self.kit, self.box, self.bus = o, box, o.bus
	self.k, self.want, self.t = 0, 0, 0
	self.props = Props.new(box)
	self.swap = seed % 2 == 0
	task.spawn(function()
		Lamps.load()
		Fx.load()
		if not self.gone then
			self:build()
		end
	end)
	return self
end
function Lamps.build(self: any)
	local p = self.props
	self.fence = Tools.fence(self.box, { { v3(4, 7, 3), v3(-5, 2, -25.4) }, { v3(4, 7, 3), v3(5, 2, -25.4) } })
	local shell = self.bus and self.bus.shell
	self.eyes = {}
	self.crate = p:add(kit.crate, CRATE)
	self.crate.squash = 0.24
	for i = 1, 2 do
		local s = i * 2 - 3
		-- as Bus/Shell has built them, or where they would be
		local eye: CFrame = if shell and shell.eyes[i] then shell.eyes[i] else cf(5.2 * s, 2.1, -25)
		local x = math.sign(eye.Position.X)
		local at = eye * ang(-pi / 2, 0, 0)
		local e: any = { at = at, x = x, lens = shell and shell.lenses[i], step = 0 }
		-- the hinge sits on the outer side
		local out = at:VectorToObjectSpace(v3(x, 0, 0)).X >= 0
		e.hinge = at * cf(if out then 1.42 else -1.42, 0.18, 0) * ang(0, if out then pi else 0, 0)
		e.bowl = p:add(kit.bowl, at, true)
		e.ring = p:add(kit.ring, e.hinge, true)
		e.pane = p:add(kit.pane, e.hinge, true)
		Surface.put(e.pane.part, "sweet")
		e.pane.part.Transparency = 0.7
		e.pane.part.CastShadow = false
		e.oldFoot, e.oldBall = p:add(kit.oldFoot, at, true), p:add(kit.oldBall, at, true)
		e.newFoot, e.newBall = p:add(kit.newFoot, at), p:add(kit.newBall, at)
		e.nest = CRATE * cf(-0.5 * x, 0.62, 0.12 * x) * ang(0.5, x * 0.6, x * 0.5)
		e.newFoot.at, e.newBall.at = e.nest, e.nest
		e.kite = (x > 0) == self.swap
		e.thing = p:add(if e.kite then kit.kite else kit.branch, at, true)
		e.home = if e.kite
			then at * cf(0.1, 1.15, 0.1) * ang(pi / 2, 0, 0) * ang(0, 0, 0.5 * x)
			else at * cf(0.3 * x, 0.1, -0.2) * ang(0.75, 0, 0.3 * -x)
		if e.lens then
			e.lens.Transparency = 1
		end
		if e.kite then
			-- its tail: bows on a string, they follow the kite wherever it goes
			e.tail = {}
			for n = 1, 6 do
				local size = v3(0.34, 0.16, 0.06)
				local bow = Fx.shape("chip", size, at, ({ C.mustard, C.coral, C.teal })[n % 3 + 1], self.box)
				e.tail[n] = {
					part = bow,
					off = Vector3.zero,
					whole = size,
					at = e.home * cf(0, -1.5 - n * 0.42, 0),
					on = true,
				}
				table.insert(p.list, e.tail[n])
			end
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = c(255, 214, 150), 10, 0, false
		l.Parent = e.newBall.part
		e.light = l
		self.eyes[i] = e
	end
	self.lamp = Tools.light(p, cf(2.6, GROUND, -28.9))
	self.built = true
end
function Lamps.snd(self: any, name: string, at: Vector3, k: number?)
	self.kit.sound(name, at, k)
end
function Lamps.set(self: any, done: number, busy: boolean, pair: boolean)
	self.want, self.busy, self.pair = done, busy, pair
end

-- the wind has the kite: it goes on also when the work is done
local function flies(e: any, dt: number, t: number)
	if e.kite and e.flown then
		-- the wind takes it: up over the road, smaller and smaller
		e.flown += dt
		local f: number = e.flown
		e.thing.at = cf(
			e.home.Position + v3(e.x * (f * 2.4 + sin(f * 2) * 0.8), f * f * 1.5 + sin(f * 3) * 0.4, -f * 3.4)
		) * ang(-0.5, e.x * 0.5 + sin(f * 2.2) * 0.35, sin(f * 3.1) * 0.3)
		if f > 7 then
			e.thing.hidden = true
			for _, b in e.tail do
				b.hidden = true
			end
			e.flown = nil
		end
	end
	if e.tail and not e.thing.hidden then
		local from: Vector3 = e.thing.at * v3(0, -1.5, 0)
		for n, b in e.tail do
			b.on = e.thing.on
			local d = b.at.Position - from + v3(0, -dt * 5, dt * 2)
			if d.Magnitude > 0.42 then
				d = d.Unit * 0.42
			end
			local now = from + d
			b.at = CFrame.lookAt(now, from + v3(0, 0, 0.01)) * ang(0, 0, n * 1.1 + sin(t * 5 + n) * 0.4)
			from = now
		end
	end
end
-- one lamp. q: 0 to 1, how far this one is
local function one(self: any, e: any, q: number, dt: number, i: number)
	local p, t = self.props, self.t
	local shake = if self.busy and q > 0 and q < 1 then sin(t * 33) * 0.012 else 0
	-- what hangs in it
	if e.step == 0 then
		e.thing.at = e.home * ang(shake * 3, 0, sin(t * 1.7 + i) * 0.03)
		if q > 0.1 then
			e.step = 1
			e.thing.on = false
			e.flown = 0
			self:snd(if e.kite then "lamps_kite" else "lamps_branch", e.at.Position)
			Fx.fling(self.box, {
				n = 7,
				at = e.at.Position + v3(0, 0.6, -0.8),
				speed = { 3, 7 },
				cone = 0.8,
				size = { 0.3, 0.5 },
				color = { c(206, 112, 48), c(226, 156, 58), c(170, 72, 48) },
				life = { 0.9, 1.5 },
				fall = 9,
				drag = 1.6,
				shape = "leaf",
				spin = 6,
			})
			if not e.kite then
				local to = cf(8.2 * e.x, GROUND + 0.25, -29.5) * ang(1.35, e.x * 0.8, 0.2)
				p:fly(e.thing, to, 0.75, 2.6, 0, function()
					Tools.dust(self.box, to.Position, 5, 2)
				end, 0.1)
			end
		end
	end
	-- the glass
	local open = Fx.over((q - 0.12) / 0.09, 1.2) * (1 - Fx.ease((q - 0.88) / 0.07))
	if q > 0.12 and not e.opened then
		e.opened = true
		self:snd("lamps_open", e.at.Position)
	end
	local swing = e.hinge * ang(0, 0, open * 1.9)
	e.ring.at, e.pane.at = swing, swing
	-- the black bulb out
	if e.step <= 1 then
		local out = math.clamp((q - 0.22) / 0.2, 0, 1)
		local at = e.at * cf(shake, 0.04 + out * 0.6, shake) * ang(0, -out * 14, 0)
		e.oldFoot.at, e.oldBall.at = at, at
		if q > 0.43 and e.step == 1 then
			e.step = 2
			self:snd("lamps_out", e.at.Position)
			local to = cf(e.x * 2.6, GROUND + 0.5, -26.6 - i * 0.7) * ang(pi / 2, e.x, 0)
			for _, x in { e.oldFoot, e.oldBall } do
				x.on = false
				p:fly(x, to, 0.6, 2, 1, nil, 0.08)
			end
		end
	end
	-- the new one in
	if e.step == 2 and q > 0.5 then
		e.step = 3
		self:snd("lamps_new", CRATE.Position)
		for _, x in { e.newFoot, e.newBall } do
			p:fly(x, e.at * cf(0, 0.64, 0), 0.5, 1.6, 0, function()
				x.on = true
				if x == e.newBall then
					e.step = 4
				end
			end, 0)
		end
	end
	if e.step >= 4 then
		local inn = math.clamp((q - 0.58) / 0.22, 0, 1)
		local at = e.at * cf(0, 0.64 - inn * 0.6, 0) * ang(0, inn * 14, 0)
		e.newFoot.at, e.newBall.at = at, at
	end
	-- it thinks about it, then it shines
	local on = 0
	if q > 0.8 then
		on = if q > 0.88 then 1 elseif noise(t * 14, i) > 0.02 then 0.9 else 0.12
		if not e.lit then
			e.lit = true
			self:snd("lamps_flicker", e.at.Position)
		end
	end
	e.glow = (e.glow or 0) + (on - (e.glow or 0)) * math.min(1, dt * 26)
	local neon = e.glow > 0.3
	if neon ~= e.neon then
		e.neon = neon
		Surface.put(e.newBall.part, if neon then "glow" else "plain")
	end
	e.newBall.part.Color = if neon then c(120, 104, 92):Lerp(c(214, 170, 112), e.glow) else c(250, 246, 240)
	e.light.Brightness = e.glow * (if self.left then 0 else 1.6)
	if q >= 0.95 and e.step == 4 then
		e.step = 5
		self:snd("lamps_shut", e.at.Position)
		Tools.glint(self.box, e.at * v3(0, 0.6, 0), 14, v3(0, 0.5, -1))
	end
end
function Lamps.step(self: any, dt: number, frame: CFrame)
	self.t += dt
	if not self.built then
		return
	end
	self.k += math.clamp(self.want - self.k, -1, dt * 0.24)
	local k: number = self.k
	self.lamp.step(dt, if self.left then 0 else 0.7)
	if not self.over then
		for i, e in self.eyes do
			one(self, e, math.clamp((k - (i - 1) * 0.42) / 0.58, 0, 1), dt, i)
		end
	end
	if k >= 0.995 and not self.over then
		self.over = true
		self:snd("lamps_done", v3(0, 3, -26))
		self:whole()
	end
	for _, e in self.eyes do
		flies(e, dt, self.t)
	end
	self.props:step(dt, frame)
end
-- the bus has its own lamps again, and they are on
function Lamps.whole(self: any)
	for _, e in self.eyes do
		if e.lens then
			e.lens.Transparency = 0
		end
		for _, x in { e.bowl, e.ring, e.pane, e.newFoot, e.newBall } do
			x.hidden = x.hidden or x.on
		end
		e.light.Brightness = 0
	end
	Hurt.set(self.bus, "lamps", false, true)
end
function Lamps.leave(self: any)
	self.left = true
	for _, f in self.fence or {} do
		f:Destroy()
	end
	if not self.built then
		return
	end
	self.crate.hidden = true
	if self.over then
		return
	end
	-- nobody has finished it: what hangs on the bus comes along as the bus itself
	for _, e in self.eyes do
		if e.lens then
			e.lens.Transparency = 0
		end
		for _, x in { e.bowl, e.ring, e.pane, e.oldFoot, e.oldBall, e.newFoot, e.newBall, e.thing } do
			x.hidden = x.hidden or x.on
		end
		for _, b in e.tail or {} do
			b.hidden = b.hidden or b.on
		end
		e.light.Brightness = 0
	end
end
function Lamps.destroy(self: any)
	self.gone = true
	self:leave()
end

return Lamps
