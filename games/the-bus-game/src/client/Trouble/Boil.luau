--!strict
--!native
--[[ Boil: under the hood of this bus sits a kettle, and it has had enough. The hood jumps open, the kettle slides out, whistling and
red. Between the two workers stands an old fire pump with a handle at each end: they pump in turn, the water runs up the hose in
lumps, the kettle turns from red to copper, the needle comes down. At the end one smoke ring, and the hood falls shut.
  Boil.new(kit, box, seed) -> t: set(done, busy, pair), leave(), step(dt, frame), destroy() ]]
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Paints = require(script.Parent.Parent.Bus.Paints)
local Skin = require(script.Parent.Parent.Bus.Skin)
local Fx = require(script.Parent.Fx)
local Props = require(script.Parent.Props)
local Tools = require(script.Parent.Tools)

local Boil = {}
Boil.__index = Boil
local v3, v2, cf, ang, c = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local C = Paints.colour
type B = Mesh.Builder

local GROUND = -1.5
local COPPER, STEEL = c(206, 118, 72), c(112, 114, 136)
local WIDE, LOW, TOP = 2.55, 1.5, 3.86 -- the hatch in the nose, between the eyes, over the smile
local PUMP = cf(0, GROUND, -28.3)
local BEAM = v3(0, 2.75, 0) -- where the beam of the pump turns

local skin: any = nil
local function nose(x: number, v: number, out: number): Vector3
	local p, n = skin:at(skin:front(x), v)
	return p + n * out
end
local function hinge(): CFrame
	return cf(nose(0, TOP + 0.06, 0.12))
end
local IN, OUT = cf(0, 2.55, -24.6), cf(0, 2.62, -25.75)

-- the lid of the hood, a piece of the nose with the badge on it. Seen from its hinge
local function hood(): B
	local b = Mesh.new()
	local home = hinge():Inverse()
	local grid: { { { number } } } = {}
	for side = 1, 2 do
		grid[side] = {}
		for i = 0, 10 do
			grid[side][i] = {}
			for k = 0, 5 do
				local x = (i / 10 * 2 - 1) * WIDE
				local v = LOW + (TOP - LOW) * k / 5
				-- round corners below
				local cut = math.max(0, math.abs(x) - WIDE + 0.7) / 0.7
				v = math.max(v, LOW + (1 - math.sqrt(1 - cut * cut)) * 0.7)
				grid[side][i][k] = b:vert(
					home * nose(x, v, if side == 1 then 0.3 else 0.14),
					if side == 1 then C.cream else c(120, 92, 84)
				)
			end
		end
	end
	for i = 0, 9 do
		for k = 0, 4 do
			local g, h = grid[1], grid[2]
			-- x grows to the right as the bus sees it, so from outside it is mirrored
			b:quad(g[i][k], g[i][k + 1], g[i + 1][k + 1], g[i + 1][k])
			b:quad(h[i][k], h[i + 1][k], h[i + 1][k + 1], h[i][k + 1])
		end
	end
	local edge = {}
	for i = 0, 40 do
		local t = i / 40
		local x, v
		if t < 0.2 then
			x, v = -WIDE, TOP - (TOP - LOW - 0.7) * t / 0.2
		elseif t < 0.3 then
			local a = (t - 0.2) / 0.1 * pi / 2
			x, v = -WIDE + 0.7 - cos(a) * 0.7, LOW + 0.7 - sin(a) * 0.7
		elseif t < 0.7 then
			x, v = -WIDE + 0.7 + (WIDE - 0.7) * 2 * (t - 0.3) / 0.4, LOW
		elseif t < 0.8 then
			local a = (1 - (t - 0.7) / 0.1) * pi / 2
			x, v = WIDE - 0.7 + cos(a) * 0.7, LOW + 0.7 - sin(a) * 0.7
		else
			x, v = WIDE, TOP - (TOP - LOW - 0.7) * (1 - t) / 0.2
		end
		edge[i + 1] = home * nose(x, v, 0.22)
	end
	b:tube(edge, 0.13, 7, C.brass)
	b:tube({ home * nose(-WIDE, TOP, 0.2), home * nose(0, TOP, 0.2), home * nose(WIDE, TOP, 0.2) }, 0.16, 8, C.brass)
	-- the badge comes along
	local at = home * cf(nose(0, 2.8, 0.3)) * ang(-pi / 2, 0, 0)
	b:lathe({ v2(0.86, -0.1), v2(0.9, 0.08), v2(0.8, 0.2), v2(0.7, 0.12), v2(0, 0.14) }, 26, at, C.brass)
	b:lathe({ v2(0.7, 0.13), v2(0, 0.17) }, 26, at, C.teal)
	for i, q in { v2(0, 0.14), v2(-0.34, -0.18), v2(0, -0.34), v2(0.34, -0.18) } do
		local r = if i == 1 then 0.29 else 0.14
		b:lathe({ v2(r, 0.12), v2(r * 0.9, 0.23), v2(0, 0.27) }, 12, at * cf(q.X, 0, q.Y), C.cream)
	end
	b:shade({ low = 0.88, high = 1.05, under = 0.15, grain = 0.05 })
	return b
end
-- what one sees when it is open: a dark box with two pipes, a cork board of a gauge, and a sock that dries there
local function bay(): B
	local b = Mesh.new()
	local ids: { { number } } = {}
	for i = 0, 10 do
		ids[i] = {}
		for k = 0, 4 do
			local x, v = (i / 10 * 2 - 1) * (WIDE + 0.06), LOW - 0.04 + (TOP - LOW + 0.08) * k / 4
			local deep = math.min(1, (WIDE - math.abs(x)) / 0.9 + 0.2) * math.min(1, (0.5 + k) * 0.4)
			ids[i][k] = b:vert(nose(x, v, 0.3 * 0.25 + 0.03), c(92, 54, 44):Lerp(c(34, 24, 34), deep))
		end
	end
	for i = 0, 9 do
		for k = 0, 3 do
			b:quad(ids[i][k], ids[i][k + 1], ids[i + 1][k + 1], ids[i + 1][k])
		end
	end
	local frame = {}
	for i = 0, 32 do
		local a = i / 32 * 2 * pi
		local x = math.clamp(cos(a) * 3.4, -WIDE, WIDE)
		local v = math.clamp((LOW + TOP) / 2 + sin(a) * 1.7, LOW, TOP)
		frame[i + 1] = nose(x, v, 0.12)
	end
	b:tube(frame, 0.12, 7, C.brass:Lerp(C.dark, 0.3))
	for _, s in { -1, 1 } do
		b:tube(
			Mesh.curve({
				nose(2.2 * s, 3.6, 0.06),
				nose(2.12 * s, 3, 0.14),
				nose(1.95 * s, 2.15, 0.14),
				nose(1.2 * s, 1.75, 0.1),
			}, 5),
			0.13,
			8,
			if s < 0 then COPPER else STEEL
		)
		b:lathe({ v2(0.14, -0.1), v2(0.16, 0), v2(0.14, 0.1) }, 10, cf(nose(2.04 * s, 2.55, 0.13)), C.brass)
		-- the rails on which the kettle comes out
		b:box(v3(0.16, 0.16, 1.7), 0.05, cf(0.6 * s, 1.62, -25.2), STEEL)
	end
	b:shade({ low = 0.8, high = 1.08, under = 0.2, grain = 0.06 })
	return b
end
-- two engines: the copper kettle of the first years, and the blue enamel coffee pot somebody put in later. They look along -Z
local function engine(kind: number): (B, B)
	local b, lid = Mesh.new(), Mesh.new()
	local body = if kind == 1 then COPPER else c(74, 116, 168)
	local trim = if kind == 1 then C.brass else C.cream
	local belly = if kind == 1
		then { v2(0, -0.92), v2(0.86, -0.9), v2(1.12, -0.6), v2(1.16, -0.2), v2(1, 0.3), v2(0.66, 0.62), v2(0.6, 0.66) }
		else {
			v2(0, -0.92),
			v2(1.06, -0.9),
			v2(1.1, -0.8),
			v2(0.98, -0.1),
			v2(0.8, 0.5),
			v2(0.66, 0.66),
			v2(0.6, 0.7),
		}
	b:lathe(belly, 26, nil, body)
	for _, q in { { 1.13, -0.74 }, { 0.66, 0.6 } } do
		b:lathe({ v2(q[1] - 0.06, q[2] - 0.07), v2(q[1] + 0.05, q[2]), v2(q[1] - 0.06, q[2] + 0.07) }, 26, nil, trim)
	end
	if kind == 2 then
		for i = 1, 26 do
			local a, y = i * 2.4, -0.7 + (i * 7 % 12) * 0.1
			local r = 1.1 + (y + 0.8) * -0.24
			b:blob(v3(0.05, 0.05, 0.05), 1, cf(cos(a) * r, y, sin(a) * r), C.cream)
		end
	end
	-- the spout, up to the left, with a brass whistle in it
	b:tube(
		Mesh.curve({ v3(-0.8, -0.35, -0.1), v3(-1.35, -0.1, -0.15), v3(-1.5, 0.45, -0.2), v3(-1.72, 0.84, -0.22) }, 6),
		function(t)
			return 0.3 - t * 0.12
		end,
		10,
		body
	)
	b:lathe(
		{ v2(0.2, -0.08), v2(0.27, 0), v2(0.24, 0.16), v2(0.1, 0.24), v2(0.1, 0.4), v2(0.17, 0.46), v2(0, 0.47) },
		12,
		cf(-1.74, 0.88, -0.22) * ang(0, 0, 0.24),
		C.brass
	)
	-- the handle over it
	local loop = {}
	for i = 0, 14 do
		local a = i / 14 * pi
		loop[i + 1] = v3(cos(a) * 0.92, 0.36 + sin(a) * 1.02, 0.1)
	end
	b:tube(loop, 0.09, 8, STEEL)
	b:tube({ loop[6], loop[8], loop[10] }, 0.15, 9, C.teal)
	-- the funnel for the water, up to the right
	b:tube({ v3(0.7, 0.3, -0.2), v3(1.12, 0.62, -0.32) }, 0.13, 8, trim)
	b:lathe({ v2(0.12, 0), v2(0.4, 0.34), v2(0.44, 0.36), v2(0.36, 0.32), v2(0, 0.02) }, 14, cf(1.12, 0.6, -0.32), trim)
	-- the dial: green, honey, red
	local face = cf(0, -0.22, -1.1) * ang(-pi / 2 + (if kind == 1 then 0.12 else 0.16), 0, 0)
	b:lathe({ v2(0.44, -0.14), v2(0.5, 0.02), v2(0.46, 0.1), v2(0.4, 0.06) }, 22, face, C.brass)
	b:lathe({ v2(0.41, 0.06), v2(0, 0.065) }, 22, face, c(248, 238, 214))
	for i = 0, 8 do
		local a = -2.2 + i * 0.55
		local col = if i < 4 then c(96, 156, 104) elseif i < 6 then C.mustard else C.coral
		b:box(v3(0.06, 0.02, 0.12), 0.005, face * ang(0, -a, 0) * cf(0, 0.075, -0.31), col)
	end
	b:shade({ low = 0.72, high = 1.1, under = 0.25, grain = 0.05 })
	lid:lathe({
		v2(0.62, 0),
		v2(0.6, 0.08),
		v2(0.34, 0.22),
		v2(0.1, 0.27),
		v2(0.1, 0.36),
		v2(0.19, 0.44),
		v2(0.13, 0.56),
		v2(0, 0.58),
	}, 20, nil, trim)
	lid:lathe({ v2(0, 0), v2(0.62, 0) }, 20, nil, body)
	lid:shade({ low = 0.86, high = 1.08, grain = 0.04 })
	return b, lid
end
-- the pump of a fire brigade of mice: a barrel on two wheels, a pillar, a beam with a handle at each end
local function pump(): B
	local b = Mesh.new()
	b:lathe(
		{ v2(0, 0.42), v2(0.94, 0.42), v2(1.12, 1), v2(1.12, 1.4), v2(0.96, 2.02), v2(0.86, 2.02), v2(0.88, 1.5) },
		20,
		nil,
		C.coral
	)
	for _, y in { 0.66, 1.76 } do
		b:lathe({ v2(1.0, y - 0.12), v2(1.1, y - 0.08), v2(1.1, y + 0.08), v2(1.0, y + 0.12) }, 20, nil, C.brass)
	end
	for _, s in { -1, 1 } do
		-- wheels in front and behind, so they are not where the workers stand
		local w = cf(0, 0.62, 1.16 * s) * ang(pi / 2, 0, 0)
		b:lathe({ v2(0.44, -0.1), v2(0.62, -0.1), v2(0.62, 0.1), v2(0.44, 0.1), v2(0.44, -0.1) }, 18, w, C.wood)
		b:lathe({ v2(0.16, -0.16), v2(0.16, 0.16), v2(0, 0.17) }, 10, w * ang(if s < 0 then 0 else pi, 0, 0), C.brass)
		for i = 0, 5 do
			local d = ang(0, i * pi / 3, 0) * v3(0.46, 0, 0)
			b:tube({ w * v3(0, 0, 0), w * d }, 0.05, 5, C.honey)
		end
		-- the pillar stands on the rim of the barrel
		b:tube({ v3(0, 1.98, 0.9 * s), v3(0, 2.4, 0.5 * s), v3(0, BEAM.Y, 0.2 * s) }, 0.11, 8, STEEL)
	end
	b:tube({ v3(0, BEAM.Y, -0.34), v3(0, BEAM.Y, 0.34) }, 0.14, 9, C.brass)
	b:shade({ low = 0.74, high = 1.08, under = 0.25, grain = 0.05 })
	return b
end
local function beam(): B
	local b = Mesh.new()
	b:tube({ v3(-2.5, 0.12, 0), v3(-1, 0.06, 0), v3(0, 0, 0), v3(1, 0.06, 0), v3(2.5, 0.12, 0) }, function(t)
		return 0.15 - math.abs(t - 0.5) * 0.1
	end, 8, C.honey)
	b:lathe({ v2(0.2, -0.2), v2(0.24, 0), v2(0.2, 0.2) }, 12, ang(pi / 2, 0, 0), C.brass)
	for _, s in { -1, 1 } do
		b:tube({ v3(2.46 * s, 0.12, -0.62), v3(2.46 * s, 0.12, 0.62) }, 0.12, 9, C.teal)
		for _, z in { -0.64, 0.64 } do
			b:blob(Vector3.one * 0.16, 1, cf(2.46 * s, 0.12, z), C.brass)
		end
		-- the rods that go down into the barrel
	end
	b:shade({ low = 0.88, high = 1.06, grain = 0.05 })
	return b
end
local function duck(): B
	local b = Mesh.new()
	local y = c(250, 198, 62)
	b:blob(v3(0.3, 0.22, 0.38), 2, cf(0, 0.12, 0), y)
	b:blob(Vector3.one * 0.21, 2, cf(0, 0.42, -0.2), y)
	b:tube({ v3(0, 0.16, 0.3), v3(0, 0.32, 0.48) }, function(t)
		return 0.13 - t * 0.09
	end, 7, y)
	b:lathe(
		{ v2(0.1, 0), v2(0.09, 0.1), v2(0.02, 0.17), v2(0, 0.17) },
		9,
		cf(0, 0.39, -0.36) * ang(-pi / 2, 0, 0),
		C.coral
	)
	for _, s in { -1, 1 } do
		b:blob(Vector3.one * 0.04, 1, cf(0.1 * s, 0.48, -0.375), c(40, 32, 40))
	end
	b:shade({ low = 0.84, high = 1.05, grain = 0.02 })
	return b
end
local function boat(): B
	local b = Mesh.new()
	local w = c(248, 240, 224)
	-- folded out of homework: a hull and a peak, seen from both sides
	local p = {
		v3(0, 0.02, -0.5),
		v3(0.2, 0.26, 0),
		v3(0, 0.02, 0.5),
		v3(-0.2, 0.26, 0),
		v3(0, 0.3, -0.62),
		v3(0, 0.3, 0.62),
		v3(0, 0.62, 0),
		v3(0, 0, 0),
	}
	for _, t in
		{
			{ 1, 2, 8 },
			{ 8, 2, 3 },
			{ 3, 4, 8 },
			{ 8, 4, 1 },
			{ 5, 2, 1 },
			{ 3, 2, 6 },
			{ 6, 4, 3 },
			{ 1, 4, 5 },
			{ 7, 2, 4 },
			{ 5, 7, 4 },
			{ 6, 4, 7 },
		}
	do
		local i, j, k = b:vert(p[t[1]], w), b:vert(p[t[2]], w), b:vert(p[t[3]], c(222, 214, 206))
		b:tri(i, j, k)
		b:tri(i, k, j)
	end
	return b
end

local kit: { [string]: MeshPart } = {}
local loading, loaded = false, false
function Boil.load()
	if loading then
		while not loaded do
			task.wait()
		end
		return
	end
	loading = true
	Tools.load()
	skin = Skin.new(0, BusPlan.ROOF_Y - 0.1, 0.5, 1.7) -- as in Bus/Shell
	local function build(name: string, b: B, o: any?)
		local opt = o or {}
		opt.smooth, opt.name = opt.smooth or 50, name
		kit[name] = b:build(opt) :: any
	end
	build("hood", hood(), { smooth = 40, reflectance = 0.03 })
	build("bay", bay())
	for i = 1, 2 do
		local b, l = engine(i)
		build("engine" .. i, b, { reflectance = if i == 1 then 0.1 else 0.05 })
		build("lid" .. i, l, { reflectance = 0.06 })
	end
	build("pump", pump())
	build("beam", beam())
	build("swims1", duck(), { smooth = 70 })
	build("swims2", boat(), { smooth = 0 })
	local n = Mesh.new()
	n:tube({ v3(0, 0, 0.1), v3(0, 0, -0.33) }, function(t)
		return 0.05 - t * 0.035
	end, 6, C.dark)
	n:blob(Vector3.one * 0.08, 1, nil, C.brass)
	build("needle", n)
	local w = Mesh.new()
	w:lathe({ v2(0.88, 0), v2(0.6, 0.02), v2(0, 0.03) }, 20, nil, c(120, 190, 206))
	build("water", w, { smooth = 80, reflectance = 0.35 })
	local r = Mesh.new()
	local ring: { Vector3 } = {}
	for i = 0, 28 do
		local a = i / 28 * 2 * pi
		ring[i + 1] = v3(cos(a), 0, sin(a))
	end
	r:tube(ring, 0.22, 10, c(246, 238, 226))
	build("ring", r, { smooth = 180 })
	loaded = true
end

function Boil.new(o: any, box: Instance, seed: number): any
	local self: any = setmetatable({}, Boil)
	self.kit, self.box = o, box
	self.k, self.want, self.t = 0, 0, 0
	self.stroke, self.puff, self.lump, self.lumps = 0, 0, 0, {}
	self.kind = seed % 2 + 1
	self.pal = (seed // 2) % 2 + 1
	self.props = Props.new(box)
	self.open_, self.slide = 0, 0
	task.spawn(function()
		Boil.load()
		Fx.load()
		if not self.gone then
			self:build()
		end
	end)
	return self
end
-- the way of the hose, in studs of the standing bus
local function hose(k: number): { Vector3 }
	local sag = sin(k * 6) * 0.05
	return Mesh.curve({
		PUMP * v3(0.7, 1.7, 0.7),
		PUMP * v3(1.35, 2.5 + sag, 0.95),
		PUMP * v3(1.62, 3.9 + sag, 1.4),
		PUMP * v3(1.42, 5.0, 1.95),
		PUMP * v3(1.12, 4.96, 2.2),
	}, 5)
end
function Boil.build(self: any)
	local p = self.props
	self.fence = Tools.fence(self.box, { { v3(9, 7, 3.2), v3(0, 2, -25.4) } })
	self.hinge = hinge()
	self.bay = p:add(kit.bay, CFrame.identity, true)
	self.hood = p:add(kit.hood, self.hinge, true)
	self.engine = p:add(kit["engine" .. self.kind], IN, true)
	self.lid = p:add(kit["lid" .. self.kind], IN, true)
	self.needle = p:add(kit.needle, IN, true)
	self.pump = p:add(kit.pump, PUMP * cf(0, 0, -30))
	self.beam = p:add(kit.beam, PUMP * cf(0, 0, -30))
	self.water = p:add(kit.water, PUMP * cf(0, 0, -30))
	self.pet = p:add(kit["swims" .. self.pal], PUMP * cf(0, 0, -30))
	-- the hose is a row of short pieces, so that lumps of water can run through it
	self.hose = {}
	for i = 1, 14 do
		local q = Fx.part(self.box, v3(0.3, 0.3, 0.3), cf(0, -400, 0), if i % 4 == 0 then C.cream else C.teal)
		q.Shape = Enum.PartType.Cylinder
		self.hose[i] = { part = q, off = Vector3.zero, whole = Vector3.one, at = cf(0, -400, 0), on = false }
	end
	self.ring = p:add(kit.ring, IN, true)
	self.ring.hidden = true
	-- red light out of the hood, that gets calmer with it
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = c(255, 122, 62), 13, 0, false
	l.Parent = self.engine.part
	self.light = l
	self.lamp = Tools.light(p, cf(-4.6, GROUND, -26.2))
	self.built = true
	self.arrive = 0
	self:snd("boil_open", v3(0, 3, -25))
	Fx.fling(self.box, {
		n = 16,
		at = v3(0, 2.8, -25.6),
		spread = v3(4, 1, 0.5),
		dir = v3(0, 0.7, -1),
		speed = { 6, 14 },
		cone = 0.6,
		size = { 0.8, 1.7 },
		color = { c(246, 240, 232), c(222, 214, 216) },
		life = { 0.8, 1.5 },
		drag = 2.4,
		grow = 1.8,
		clear = 0.2,
		shape = "smoke",
	})
end
function Boil.snd(self: any, name: string, at: Vector3, k: number?)
	self.kit.sound(name, at, k)
end
function Boil.set(self: any, done: number, busy: boolean, pair: boolean)
	self.want, self.busy, self.pair = done, busy, pair
end

function Boil.step(self: any, dt: number, frame: CFrame)
	self.t += dt
	if not self.built then
		return
	end
	local p, t = self.props, self.t
	self.k += math.clamp(self.want - self.k, -1, dt * 0.24)
	local k: number = self.k
	local over = k >= 0.99
	if over and not self.endAt then
		self.endAt = t
		self:snd("boil_done", v3(0, 4, -26))
	end
	local e: number = if self.endAt then t - self.endAt else -1
	self.lamp.step(dt, if self.left then 0 else 0.4)
	local heat = 1 - math.clamp(k * 1.06, 0, 1)

	-- the hood: thrown open, trembles; falls shut at the end and bounces once
	local open = Fx.over(self.t / 0.55, 1.6)
	if e > 1.5 then
		local s = math.min(1, (e - 1.5) / 0.32)
		open = 1 - s * s
		if s >= 1 then
			open = math.max(0, sin((e - 1.82) * 16)) * 0.1 * math.max(0, 1 - (e - 1.82) * 3.4)
			if not self.shut then
				self.shut = true
				for _, x in { self.bay, self.engine, self.lid, self.needle } do
					x.hidden = true
				end
				self:snd("boil_shut", v3(0, 3, -25))
				Tools.glint(self.box, v3(0, 3.2, -25.8), 18, v3(0, 0.6, -1))
			end
		end
	end
	self.hood.at = self.hinge * ang(-open * 1.98 - (if e < 0 then sin(t * 31) * 0.02 * heat else 0), 0, 0)
	-- the kettle comes out on its rails, shakes while it is hot, and goes back in
	local s = Fx.over((self.t - 0.3) / 0.6, 1.4)
	if e > 0.95 then
		s = 1 - Fx.ease((e - 0.95) / 0.5)
	end
	local shake = heat * (0.03 + 0.02 * noise(t * 3, 1))
	local at = IN:Lerp(OUT, s)
		* cf(sin(t * 47) * shake, math.abs(sin(t * 29)) * shake, 0)
		* ang(0, 0, sin(t * 37) * shake * 0.9)
	self.engine.at = at
	-- its lid hops, higher the hotter
	local hop = math.abs(sin(t * 13)) * 0.3 * heat * (0.6 + noise(t * 2, 5) * 0.8)
	self.lid.at = at
		* cf(0, 0.66 + math.max(0, hop), 0)
		* ang(sin(t * 13) * 0.16 * heat, t * 2 * heat, sin(t * 17) * 0.12 * heat)
	self.engine.part.Color = Color3.new(1, 1 - 0.42 * heat, 1 - 0.56 * heat)
	self.lid.part.Color = Color3.new(1, 1 - 0.3 * heat, 1 - 0.4 * heat)
	self.light.Brightness = heat * (2.4 + noise(t * 6, 2)) * (if self.left then 0 else 1)
	local dial = -2.2 + 4.4 * heat + sin(t * 40) * 0.07 * heat
	self.needle.at = at
		* cf(0, -0.22, -1.1)
		* ang(-pi / 2 + (if self.kind == 1 then 0.12 else 0.16), 0, 0)
		* cf(0, 0.1, 0)
		* ang(0, -dial, 0)

	-- steam: out of the whistle a sharp jet, from under the lid heaps
	self.puff -= dt
	if self.puff < 0 and e < 0.4 and not self.left then
		self.puff = 0.055 + (1 - heat) * 0.3
		local n = (self.n or 0) + 1
		self.n = n
		local jet = n % 2 == 0
		Fx.fling(self.box, {
			n = 1,
			at = at * (if jet then v3(-1.84, 1.3, -0.22) else v3(noise(t, 3) * 0.8, 0.8, -0.2)),
			dir = if jet then v3(-0.34, 1, -0.16) else v3(noise(t * 2, 7) * 0.8, 1, -0.5),
			speed = if jet then { 9 + 6 * heat, 13 + 8 * heat } else { 3, 6 + 3 * heat },
			cone = 0.13,
			size = if jet then { 0.3, 0.5 } else { 0.6, 0.7 + 0.8 * heat },
			color = { c(248, 242, 234), c(230, 222, 224), c(255, 226, 200) },
			life = { 0.7, 0.9 + 0.5 * heat },
			drag = 1.5,
			grow = 2.6,
			clear = 0.22,
			shape = "smoke",
		})
	end

	-- the pump rolls up, then the beam goes up and down
	self.arrive = math.min(1, self.arrive + dt * 1.5)
	local roll = (1 - Fx.ease(self.arrive)) * 9
	local base = PUMP * cf(roll, math.abs(sin(roll * 2)) * 0.1, 0)
	self.pump.at = base
	local pumping = self.busy and not over
	self.stroke += dt * (if pumping then (if self.pair then 8.4 else 5.4) else 0)
	local a = sin(self.stroke) * 0.26
	self.beam.at = base * cf(BEAM) * ang(0, 0, a)
	local level = 1.88 - 0.3 * k
	self.water.at = base * cf(0, level + sin(t * 3) * 0.02, 0)
	self.pet.at = base
		* cf(sin(t * 0.7) * 0.35, level + 0.02 + sin(t * 3.1) * 0.04, cos(t * 0.6) * 0.3)
		* ang(sin(t * 2.7) * 0.1, t * 0.4, sin(t * 2.1 + 1) * 0.12)
	if pumping and math.floor(self.stroke / pi) ~= self.lump then
		self.lump = math.floor(self.stroke / pi)
		table.insert(self.lumps, 0)
		self:snd("boil_pump", PUMP.Position + v3(0, 2, 0), 0.7)
	end
	local path = hose(t)
	for i = #self.lumps, 1, -1 do
		self.lumps[i] += dt * 2.6
		if self.lumps[i] > 1 then
			table.remove(self.lumps, i)
			-- in it goes: hiss
			local mouth = at * v3(1.12, 0.95, -0.32)
			self:snd("boil_hiss", mouth, 0.6 + heat * 0.4)
			Fx.fling(self.box, {
				n = 5,
				at = mouth,
				speed = { 3, 6 },
				cone = 0.6,
				size = { 0.1, 0.2 },
				color = { c(150, 208, 222), c(206, 236, 240) },
				life = { 0.35, 0.6 },
				fall = 22,
				shape = "drop",
			})
			Fx.fling(self.box, {
				n = if heat > 0.5 then 3 else 1,
				at = mouth,
				speed = { 3, 7 },
				cone = 0.5,
				size = { 0.5, 1 },
				color = { c(248, 242, 234) },
				life = { 0.5, 0.9 },
				drag = 2,
				grow = 2,
				clear = 0.25,
				shape = "smoke",
			})
		end
	end
	local parts, frames = {}, {}
	local n = #path
	for i, q in self.hose do
		local f = (i - 0.5) / #self.hose
		local x = 1 + f * (n - 1)
		local j = math.min(n - 1, math.floor(x))
		local here = path[j]:Lerp(path[j + 1], x - j)
		local x2 = math.min(n, x + 0.6)
		local j2 = math.min(n - 1, math.floor(x2))
		local there = path[j2]:Lerp(path[j2 + 1], x2 - j2)
		if (there - here).Magnitude < 0.01 then
			there = here + (here - path[n - 2])
		end
		local fat = 0
		for _, l in self.lumps do
			fat = math.max(fat, 1 - math.abs(l - f) * 7)
		end
		q.part.Size = v3(0.62, 0.3 + fat * 0.26, 0.3 + fat * 0.26)
		local show = self.arrive >= 1 and not self.left and e < 0.9
		parts[i] = q.part
		frames[i] = if show then CFrame.lookAt(here, there) * ang(0, pi / 2, 0) else cf(0, -400, 0)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	-- the last word: one ring out of the whistle
	if e > 0.25 and e < 2.6 then
		if not self.rang then
			self.rang = true
			self:snd("boil_ring", v3(-1.8, 4, -26))
		end
		local q = (e - 0.25) / 2.35
		self.ring.hidden = false
		local wide = 0.2 + q * 1.5
		self.ring.size = v3(wide, (0.5 + q * 0.6) * math.min(1, (1 - q) * 3), wide)
		self.ring.at = cf(-1.9 - q * 1.2, 4 + q * 3.2, -26.2 - q) * ang(0.16 + q * 0.3, 0, 0.2)
	else
		self.ring.hidden = true
	end
	p:step(dt, frame)
end
function Boil.leave(self: any)
	self.left = true
	for _, f in self.fence or {} do
		f:Destroy()
	end
	if self.built then
		for _, x in
			{
				self.bay,
				self.hood,
				self.engine,
				self.lid,
				self.needle,
				self.pump,
				self.beam,
				self.water,
				self.pet,
				self.ring,
			}
		do
			x.hidden = true
		end
	end
end
function Boil.destroy(self: any)
	self.gone = true
	self:leave()
end

return Boil
