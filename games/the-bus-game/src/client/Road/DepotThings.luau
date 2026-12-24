--!strict
--!native
--[[ DepotThings: what stands in the hall. Buses asleep under covers, the stove with the cat, the workshop, lost luggage,
a booth with a lit window, the big clock, the timetable, lamps and puddles. Each builder makes its own few meshes.
What moves by itself is returned by name and handled in DepotLife. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Paint = require(Kit.Paint)
local Hall = require(script.Parent.DepotHall)
local Types = require(script.Parent.Types)

local Things = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, cos, sin = math.pi, math.cos, math.sin
local c = Color3.fromRGB
local Mat = Enum.Material
local F = Hall.FLOOR
local AMBER = Types.AMBER
local WOOD, HONEY, DARK = c(122, 74, 50), c(176, 112, 66), c(62, 40, 38)
local BRASS, IRON, CREAM = c(222, 166, 80), c(48, 50, 70), c(238, 220, 184)
local CORAL, TEAL, MUSTARD, PLUM = c(206, 78, 62), c(44, 118, 120), c(226, 156, 58), c(104, 74, 130)

export type Moving = { [string]: any }

-- the engine's own Fabric swallows colour, so cloth gets a woven picture of its own
local weave: Content? = nil
local function woven(p: MeshPart?): MeshPart?
	if p and p.Material == Mat.Fabric and weave then
		(p :: any).TextureContent = weave
	end
	return p
end

-- ---------------------------------------------------------------- buses asleep under covers
type Sleeper = {
	at: CFrame,
	size: Vector3, -- of the bus underneath
	cloth: Color3,
	paint: Color3,
	seed: number,
	deck: boolean?, -- a second floor
}
local SLEEPERS: { Sleeper } = {
	{
		at = cf(-25, F, -21) * ang(0, -0.5, 0),
		size = v3(11, 10, 25),
		cloth = c(112, 126, 176),
		paint = c(226, 150, 66),
		seed = 3,
	},
	{
		at = cf(-26, F, 12) * ang(0, -0.34, 0),
		size = v3(12, 17.5, 28),
		cloth = c(150, 122, 158),
		paint = c(190, 74, 66),
		seed = 9,
		deck = true,
	},
	{
		at = cf(-26, F, 42) * ang(0, -0.2, 0),
		size = v3(11, 9.4, 22),
		cloth = c(110, 146, 150),
		paint = c(74, 130, 112),
		seed = 14,
	},
}

local function cover(s: Sleeper): Mesh.Builder
	local b = Mesh.new()
	local W, H, D = s.size.X + 0.9, s.size.Y + 0.4, s.size.Z + 1
	local n = 120
	-- how high the hem hangs: lifted at the nose, so that the lamps look out
	local function hem(z: number, a: number): number
		local nose = math.clamp((-z / D - 0.36) / 0.1, 0, 1)
		return 0.7 + math.noise(a * 3 + s.seed, 1.7) * 0.7 + nose * 3.3
	end
	local levels = { 0, 0.12, 0.28, 0.46, 0.64, 0.8, 0.9, 0.96, 0.99, 1 }
	local rings: { { number } } = {}
	for r, l in levels do
		rings[r] = {}
		local pull = if l > 0.8 then (l - 0.8) / 0.2 else 0
		local inset = 1 - (1 - math.sqrt(math.max(0, 1 - pull * pull * 0.96))) * 0.42
		for i = 1, n do
			local a = -(i / n) * 2 * pi
			local x, z = cos(a), sin(a)
			local e = 2 / 7
			x, z = math.sign(x) * math.abs(x) ^ e, math.sign(z) * math.abs(z) ^ e
			-- folds: none on top, deep at the hem
			local loose = (1 - l) ^ 1.3
			local fold = math.sin(a * 23 + math.noise(a * 2, s.seed) * 9) * 0.32 * loose
				+ math.sin(a * 9 + s.seed) * 0.35 * loose
			local px = x * (W / 2 * inset + fold + loose * 0.4)
			local pz = z * (D / 2 * inset + fold + loose * 0.4)
			local low = hem(z * D / 2, a)
			local y = low + (H - low) * l
			if l > 0.7 then
				-- it sags between the ribs of the roof
				y -= (math.sin(pz * 0.9 + s.seed) * 0.12 + math.noise(px * 0.3, pz * 0.3, s.seed) * 0.5) * (l - 0.7) * 3
			end
			local shade = 0.94 + fold * 0.42 + math.noise(px * 0.2, y * 0.3, pz * 0.2) * 0.2
			local col = Color3.new(
				math.min(s.cloth.R * shade, 1),
				math.min(s.cloth.G * shade, 1),
				math.min(s.cloth.B * shade, 1)
			)
			if r == 1 then
				col = col:Lerp(CREAM, 0.55)
			end
			rings[r][i] = b:vert(v3(px, y, pz), col)
		end
	end
	for r = 1, #rings - 1 do
		for i = 1, n do
			local j = i % n + 1
			b:quad(rings[r][i], rings[r][j], rings[r + 1][j], rings[r + 1][i])
			b:quad(rings[r + 1][i], rings[r + 1][j], rings[r][j], rings[r][i])
		end
	end
	local mid = b:vert(v3(0, H - 0.3, 0), s.cloth)
	local top = rings[#rings]
	for i = 1, n do
		b:tri(mid, top[i], top[i % n + 1])
	end
	b:shade({ low = 0.6, high = 1.08, under = 0.2, grain = 0.05, tint = c(30, 34, 80) })
	-- patches, sewn on, and two ropes round the whole thing
	local rng = Random.new(s.seed)
	for i = 1, 4 do
		local side = if i % 2 == 0 then -1 else 1
		local at = cf(side * (W / 2 + 0.18), H * rng:NextNumber(0.42, 0.7), rng:NextNumber(-0.3, 0.3) * D)
			* ang(0, side * pi / 2, 0)
			* ang(0, 0, rng:NextNumber(-0.3, 0.3))
		local w, h = rng:NextNumber(1.8, 2.8), rng:NextNumber(1.6, 2.4)
		b:box(v3(w, h, 0.14), 0.06, at, ({ CORAL, MUSTARD, TEAL, CREAM })[i])
	end
	for _, z in { -0.2, 0.24 } do
		local path = {}
		for k = 0, 16 do
			local t = k / 16
			local a = t * pi
			local x = -cos(a)
			path[k + 1] = v3(
				math.sign(x) * math.abs(x) ^ 0.28 * (W / 2 + 0.3),
				1.4 + (H - 1.4) * math.min(1, sin(a) ^ 0.34) + 0.12,
				z * D + sin(a) * 0.4
			)
		end
		b:tube(path, 0.13, 6, c(206, 184, 140))
	end
	return b
end

local function sleeperBody(s: Sleeper): (Mesh.Builder, Mesh.Builder)
	local b, glass = Mesh.new(), Mesh.new()
	local W, D = s.size.X, s.size.Z
	-- only what the lifted hem shows: a nose with closed eyes, a bumper, wheels
	local rings = {}
	for i, q in { { D / 2, 0.9 }, { -D / 2 + 3, 1 }, { -D / 2 + 0.9, 0.97 }, { -D / 2 + 0.2, 0.9 }, { -D / 2, 0.72 } } do
		rings[i] = Mesh.ring(cf(0, 3.1, q[1]), W * 0.88 * q[2], 4.6 * (0.55 + 0.45 * q[2]), 28, 5)
	end
	b:loft(rings, s.paint)
	b:box(v3(W * 0.94, 0.7, 0.9), 0.3, cf(0, 1.15, -D / 2 - 0.1), CREAM)
	for _, x in { -1, 1 } do
		local at = cf(x * W * 0.29, 3, -D / 2 - 0.02) * ang(-pi / 2, 0, 0)
		b:lathe({ v2(1.1, -0.4), v2(1.22, 0.2), v2(1.1, 0.42), v2(0.95, 0.3) }, 22, at, BRASS)
		glass:lathe({ v2(0.98, 0.1), v2(0.7, 0.36), v2(0, 0.5) }, 20, at, c(60, 66, 84))
		-- the lid is closed, with a line of lashes
		b:lathe(
			{ v2(1.04, 0.16), v2(0.96, 0.44), v2(0.62, 0.62), v2(0, 0.68) },
			22,
			at * cf(0, 0.02, -0.2),
			s.paint:Lerp(Color3.new(0, 0, 0), 0.12)
		)
		local lash = {}
		for k = 0, 8 do
			local t = (k / 8 - 0.5) * 1.7
			lash[k + 1] = cf(x * W * 0.29, 3, -D / 2 - 0.02) * v3(sin(t) * 0.95, -0.12 - cos(t) * 0.5, -0.62)
		end
		b:tube(lash, 0.07, 5, DARK)
		for _, z in { -D * 0.3, D * 0.3 } do
			b:lathe(
				{ v2(0, 0.5), v2(0.8, 0.5), v2(0.9, 0.62), v2(1.5, 0.6), v2(1.75, 0.3), v2(1.75, -0.4), v2(0, -0.4) },
				22,
				cf(x * W * 0.45, 1.75, z) * ang(0, 0, -x * pi / 2),
				{ BRASS, CREAM, IRON, c(34, 34, 48), c(34, 34, 48), c(28, 28, 40), c(28, 28, 40) }
			)
		end
	end
	-- a small content mouth
	local mouth = {}
	for k = 0, 8 do
		local t = k / 8 * 2 - 1
		mouth[k + 1] = v3(t * 1.1, 2.1 + t * t * 0.35, -D / 2 - 0.16)
	end
	b:tube(mouth, 0.11, 5, DARK)
	b:shade({ low = 0.7, high = 1, under = 0.3, grain = 0.06 })
	return b, glass
end

-- ---------------------------------------------------------------- the warm corner
Things.STOVE = cf(31, F, 6)
local STOVE = Things.STOVE

local function stove(): Mesh.Builder
	local b = Mesh.new()
	local I2 = c(70, 70, 94)
	-- a tiled hearth
	for i = -3, 3 do
		for k = -3, 3 do
			if i * i + k * k < 13 then
				b:box(
					v3(1.5, 0.22, 1.5),
					0.06,
					STOVE * cf(i * 1.55, 0.1, k * 1.55),
					if (i + k) % 2 == 0 then c(208, 190, 164) else c(70, 112, 122)
				)
			end
		end
	end
	local body = Mesh.new()
	body:lathe(
		{
			v2(1.5, 1),
			v2(2.05, 1.3),
			v2(2.25, 2.6),
			v2(2.2, 4),
			v2(2.35, 4.2),
			v2(2.35, 4.5),
			v2(1.8, 5),
			v2(1.7, 7),
			v2(1.95, 7.2),
			v2(1.95, 7.5),
			v2(1.2, 8),
			v2(0.62, 8.4),
			v2(0.58, 13),
			v2(0.72, 13),
			v2(0.72, 13.4),
			v2(0.58, 13.4),
			v2(0.58, 24),
		},
		24,
		nil,
		{ IRON, IRON, I2, I2, BRASS, BRASS, IRON, IRON, BRASS, BRASS, IRON, IRON, IRON, BRASS, BRASS, IRON, IRON }
	)
	for k = 0, 2 do
		local a = k / 3 * 2 * pi + 0.5
		body:tube(
			Mesh.curve({
				v3(cos(a) * 1.5, 1.5, sin(a) * 1.5),
				v3(cos(a) * 2.2, 0.8, sin(a) * 2.2),
				v3(cos(a) * 2, 0.15, sin(a) * 2),
			}, 3),
			0.24,
			6,
			IRON
		)
	end
	b:add(body, STOVE)
	-- the door, with a window of glowing bars, towards the bus
	local door = STOVE * ang(0, pi / 2 + 0.35, 0) * cf(0, 2.75, -2.2)
	b:box(v3(2.3, 2, 0.35), 0.3, door, IRON)
	for i = -2, 2 do
		b:box(v3(0.16, 1.4, 0.2), 0.05, door * cf(i * 0.36, 0, -0.24), I2)
	end
	b:tube({ door * v3(1.3, 0.3, -0.3), door * v3(1.7, 0.1, -0.5) }, 0.1, 5, BRASS)
	-- a kettle, a pan of milk, wood in a basket
	b:lathe(
		{ v2(0.7, 0), v2(0.95, 0.35), v2(0.85, 0.9), v2(0.4, 1.2), v2(0.12, 1.3), v2(0.16, 1.45), v2(0, 1.5) },
		16,
		STOVE * cf(1.1, 4.6, -1.7),
		CORAL
	)
	b:lathe({ v2(1.5, 0), v2(1.75, 1.6), v2(1.6, 1.6), v2(1.4, 0.3), v2(0, 0.3) }, 14, STOVE * cf(3.6, 0.2, 3.4), HONEY)
	for i = 0, 5 do
		b:lathe(
			{ v2(0, 0), v2(0.36, 0), v2(0.36, 3), v2(0, 3) },
			8,
			STOVE * cf(3.6 + (i % 3 - 1) * 0.6, 0.5, 3.4 + (i // 3 - 0.5) * 0.8) * ang(0.14 * (i % 3 - 1), i, 0.12),
			{ c(214, 170, 118), WOOD, WOOD, c(214, 170, 118) }
		)
	end
	b:shade({ low = 0.72, high = 1.06, under = 0.25, grain = 0.08 })
	return b
end

-- an old armchair, a round rug, a small table with a cup and a lamp
local function chair(): Mesh.Builder
	local b = Mesh.new()
	local rug = cf(24.2, F + 0.03, 5.6)
	for i, r in { 6.2, 5.2, 4.4, 3.2, 2.2, 1 } do
		b:lathe(
			{ v2(r, 0), v2(r, 0.05 + i * 0.012), v2(0, 0.06 + i * 0.012) },
			40,
			rug,
			({ c(158, 62, 66), CREAM, c(48, 98, 112), c(196, 132, 62), c(158, 62, 66), CREAM })[i]
		)
	end
	for i = 0, 47 do
		local a = i / 48 * 2 * pi
		b:box(v3(0.7, 0.06, 0.12), 0.02, rug * ang(0, a, 0) * cf(6.45, 0.03, 0), CREAM)
	end
	local at = cf(29.4, F, 14.6) * ang(0, 0.55, 0)
	local cloth = c(56, 118, 112)
	Carve.cushion(b, v3(5.6, 1.6, 4.8), at * cf(0, 1.6, 0), cloth, 6, 24)
	Carve.cushion(b, v3(4.4, 1.2, 4.2), at * cf(0, 2.7, -0.4), c(74, 140, 128), 4, 24)
	Carve.cushion(b, v3(5.4, 5.4, 1.6), at * cf(0, 4.4, 2) * ang(0.18, 0, 0), cloth, 4, 24)
	for _, x in { -2.7, 2.7 } do
		Carve.cushion(b, v3(1.3, 2.4, 4.6), at * cf(x, 2.6, 0), cloth, 4, 20)
		b:lathe({ v2(0.25, 0), v2(0.4, 0.3), v2(0.3, 0.8) }, 10, at * cf(x, 0, -1.8), HONEY)
	end
	Carve.cushion(b, v3(2.4, 2.2, 0.9), at * cf(0.6, 4, 0.7) * ang(0.3, 0, 0.3), CORAL, 3, 20)
	b:box(v3(1.5, 1.4, 0.16), 0.05, at * cf(-2.7, 3, -1.2) * ang(0, pi / 2, 0.2), MUSTARD)
	local table_ = cf(34.6, F, 12.2)
	b:lathe(
		{ v2(1.3, 0), v2(0.4, 0.5), v2(0.26, 1.2), v2(0.34, 2.6), v2(1.7, 2.9), v2(1.75, 3.1), v2(0, 3.1) },
		20,
		table_,
		HONEY
	)
	b:lathe(
		{ v2(0.3, 0), v2(0.42, 0.7), v2(0.36, 0.7), v2(0.24, 0.1), v2(0, 0.1) },
		12,
		table_ * cf(-0.7, 3.1, -0.5),
		CREAM
	)
	b:box(v3(1.3, 0.24, 1), 0.06, table_ * cf(0.4, 3.24, -0.6) * ang(0, 0.4, 0), CORAL)
	b:box(v3(1.2, 0.2, 0.9), 0.06, table_ * cf(0.4, 3.45, -0.6) * ang(0, 0.1, 0), TEAL)
	b:shade({ low = 0.72, high = 1.05, under = 0.25, grain = 0.06 })
	return b
end

-- the cat sleeps on a cushion before the stove: body, head and tail are three parts, they move by themselves
Things.CAT = cf(26.4, F + 0.55, 4.4) * ang(0, 1.15, 0)
local GINGER, GINGER2, MILK = c(222, 134, 62), c(178, 88, 40), c(246, 228, 200)
local function stripes(p: Vector3, col: Color3): Color3
	if col ~= GINGER then
		return col
	end
	local s = math.sin(p.Z * 5.4 + math.noise(p.X * 1.4, p.Y * 1.4) * 2.4)
	return if s > 0.45 and p.Y > 0.25 then GINGER2 else col
end
local function catBody(): Mesh.Builder
	local b = Mesh.new()
	Carve.cushion(b, v3(4.4, 0.7, 3.6), cf(0, -0.25, 0), c(120, 84, 146), 3, 24)
	b:blob(v3(2.1, 1.7, 3), 3, cf(0, 0.85, 0.1), GINGER, function(d)
		return 1 + math.max(0, d.Z) * 0.1 - math.max(0, -d.Y) * 0.1
	end)
	b:blob(v3(1.5, 1.2, 1.4), 2, cf(0.35, 0.65, 0.95), GINGER)
	b:blob(v3(1.3, 0.9, 1), 2, cf(0, 0.55, -1.1), MILK)
	for _, x in { -0.42, 0.42 } do
		b:blob(v3(0.5, 0.42, 1), 2, cf(x, 0.32, -1.55), MILK)
	end
	b:paint(stripes)
	b:shade({ low = 0.74, high = 1.06, under = 0.2, grain = 0.05 })
	return b
end
local function catHead(): Mesh.Builder
	local b = Mesh.new()
	b:blob(v3(1.5, 1.24, 1.25), 3, nil, GINGER)
	b:blob(v3(0.86, 0.56, 0.6), 2, cf(0, -0.24, -0.42), MILK)
	b:blob(v3(0.2, 0.14, 0.12), 1, cf(0, -0.08, -0.72), c(214, 104, 104))
	for _, x in { -1, 1 } do
		b:loft({
			{ v3(x * 0.72, 0.2, 0), v3(x * 0.4, 0.3, 0.16), v3(x * 0.16, 0.5, 0), v3(x * 0.4, 0.3, -0.16) },
			{ v3(x * 0.6, 0.98, 0), v3(x * 0.58, 0.98, 0.02), v3(x * 0.56, 0.98, 0), v3(x * 0.58, 0.98, -0.02) },
		}, GINGER2)
		b:loft({
			{ v3(x * 0.16, 0.5, 0), v3(x * 0.4, 0.3, 0.16), v3(x * 0.72, 0.2, 0), v3(x * 0.4, 0.3, -0.16) },
			{ v3(x * 0.56, 0.98, 0), v3(x * 0.58, 0.98, 0.02), v3(x * 0.6, 0.98, 0), v3(x * 0.58, 0.98, -0.02) },
		}, GINGER2)
		-- closed eyes, two bows
		local lid = {}
		for k = 0, 5 do
			local t = k / 5 * 2 - 1
			lid[k + 1] = v3(x * 0.33 + t * 0.15, 0.1 + t * t * 0.07 - 0.06, -0.575 + math.abs(t) * 0.03)
		end
		b:tube(lid, 0.035, 5, DARK)
		for k = -1, 1 do
			b:tube({ v3(x * 0.3, -0.2 + k * 0.05, -0.66), v3(x * 1.02, -0.16 + k * 0.17, -0.5) }, 0.014, 3, MILK)
		end
	end
	b:paint(function(p, col)
		return if col == GINGER and p.Y > 0.3 and math.abs(math.sin(p.X * 9)) > 0.75 then GINGER2 else col
	end)
	b:shade({ low = 0.8, high = 1.06, under = 0.15, grain = 0.04 })
	return b
end
local function catTail(): Mesh.Builder
	local b = Mesh.new()
	local path =
		Mesh.curve({ v3(0, 0, 0), v3(0.7, -0.1, 0.5), v3(1.3, -0.12, -0.2), v3(1.2, -0.1, -1.2), v3(0.6, 0, -1.7) }, 5)
	b:tube(path, function(t)
		return 0.26 - t * 0.06
	end, 9, GINGER)
	b:paint(function(p, col)
		return if p.Z < -1.35 then MILK elseif math.sin(p.Z * 6 + p.X * 3) > 0.5 then GINGER2 else col
	end)
	return b
end

-- ---------------------------------------------------------------- the workshop, back right
local function workshop(): (Mesh.Builder, Mesh.Builder)
	local b, w = Mesh.new(), Mesh.new()
	local at = cf(40.4, F, 34) * ang(0, pi / 2, 0) -- looks into the hall, along its own +Z turned to -X
	-- the bench
	w:box(v3(19, 0.6, 4), 0.12, at * cf(0, 3.5, 0), HONEY)
	for i = -2, 2 do
		w:box(v3(0.6, 3.4, 3.4), 0.1, at * cf(i * 4.4, 1.7, 0), WOOD)
	end
	w:box(v3(18, 0.4, 3.4), 0.08, at * cf(0, 0.9, 0), WOOD)
	for i = 0, 3 do
		local x = -6.6 + i * 4.4
		w:box(v3(3.6, 1, 0.3), 0.1, at * cf(x, 2.7, -1.7), if i % 2 == 0 then WOOD else HONEY)
		b:lathe({ v2(0, 0.16), v2(0.16, 0.12), v2(0.16, 0) }, 8, at * cf(x, 2.7, -1.86) * ang(-pi / 2, 0, 0), BRASS)
	end
	-- the board with tools, each on its painted shadow
	w:box(v3(17, 6, 0.4), 0.12, at * cf(0, 8.2, 1.9), c(70, 104, 112))
	w:box(v3(17.6, 0.5, 0.7), 0.1, at * cf(0, 11.4, 1.8), WOOD)
	local board = at * cf(0, 8.2, 1.66)
	local STEEL = c(176, 184, 204)
	for i = 0, 6 do
		local x = -7.6 + i * 1.15
		local long = 3.4 - i * 0.34
		b:box(v3(0.34, long, 0.14), 0.05, board * cf(x, 0.6, 0), STEEL)
		for _, e in { -1, 1 } do
			local ring = {}
			for k = 0, 8 do
				local t = (k / 8) * 1.5 * pi + (if e > 0 then pi * 0.75 else -pi * 0.25)
				ring[k + 1] = board * v3(x + cos(t) * 0.34, 0.6 + e * (long / 2 + 0.2) + sin(t) * 0.34, 0)
			end
			b:tube(ring, 0.12, 5, STEEL)
		end
	end
	for i = 0, 2 do
		local x = 1.6 + i * 1.5
		b:box(v3(0.34, 3.2, 0.3), 0.1, board * cf(x, 0.1, 0), HONEY)
		b:box(v3(1.3, 0.7, 0.5), 0.14, board * cf(x, 1.7, 0), if i == 1 then CORAL else STEEL)
	end
	b:extrude(
		{ v2(-1.7, -0.6), v2(1.8, -0.2), v2(1.8, 0.35), v2(-1.7, 0.75) },
		0.08,
		0.02,
		board * cf(6.2, 1.4, 0) * ang(0, 0, 0.12),
		STEEL
	)
	b:box(v3(1.2, 1.4, 0.3), 0.2, board * cf(4.6, 1.2, 0), CORAL)
	-- on the bench: a vise, a red box, an engine in pieces, jars
	b:box(v3(1.3, 1.1, 1.5), 0.2, at * cf(-7.6, 4.3, -1.2), TEAL)
	b:box(v3(1.5, 0.5, 0.5), 0.12, at * cf(-7.6, 4.8, -2.1), STEEL)
	b:tube({ at * v3(-7.6, 4.4, -2.2), at * v3(-7.6, 4.4, -3.2) }, 0.12, 6, STEEL)
	b:box(v3(3, 1.4, 1.6), 0.16, at * cf(-3.4, 4.5, 0.2), CORAL)
	b:tube(Mesh.curve({ at * v3(-4.4, 5.2, 0.2), at * v3(-3.4, 6, 0.2), at * v3(-2.4, 5.2, 0.2) }, 5), 0.12, 6, STEEL)
	for i = 0, 5 do
		b:lathe(
			{ v2(0.34, 0), v2(0.38, 0.1), v2(0.38, 0.9), v2(0.28, 1), v2(0.32, 1), v2(0.32, 1.2), v2(0, 1.2) },
			10,
			at * cf(4 + i * 0.95, 3.8, 0.9),
			({ CORAL, MUSTARD, TEAL, PLUM, c(90, 150, 100), CREAM })[i + 1]
		)
	end
	b:lathe(
		{ v2(0.9, 0), v2(0.9, 0.5), v2(0.5, 0.6), v2(0.5, 1.4), v2(0.8, 1.5), v2(0.8, 1.8), v2(0, 1.8) },
		14,
		at * cf(1.6, 3.8, -0.6) * ang(0, 0, 0),
		STEEL
	)
	-- a stack of tyres and one that leans
	for i = 0, 4 do
		b:lathe(
			{ v2(1, 0), v2(1.9, 0.08), v2(2.15, 0.5), v2(1.9, 0.95), v2(1, 1.02), v2(0.9, 0.5) },
			22,
			cf(37.6 + sin(i * 2.4) * 0.16, F + i * 1.03, 48.6 + cos(i * 1.7) * 0.16),
			c(44, 44, 60)
		)
	end
	b:lathe(
		{ v2(0, 0.34), v2(0.9, 0.34), v2(1.2, 0.5), v2(2, 0.5), v2(2.3, 0.2), v2(2.3, -0.5), v2(0, -0.5) },
		24,
		cf(33.2, F + 2.2, 50) * ang(0, 0.5, 0) * ang(pi / 2 - 0.2, 0, 0),
		{ BRASS, BRASS, IRON, c(44, 44, 60), c(44, 44, 60), c(38, 38, 52), c(38, 38, 52) }
	)
	-- the hoist: three legs, a chain, an engine
	local h = v3(27, F, 36)
	for i = 0, 2 do
		local a = i / 3 * 2 * pi + 0.4
		b:tube({ h + v3(cos(a) * 4.6, 0, sin(a) * 4.6), h + v3(cos(a) * 0.3, 14.6, sin(a) * 0.3) }, 0.26, 7, MUSTARD)
		b:lathe({ v2(0.6, 0), v2(0.6, 0.2), v2(0.3, 0.5) }, 10, cf(h + v3(cos(a) * 4.6, 0, sin(a) * 4.6)), IRON)
	end
	b:blob(v3(1.4, 1.2, 1.4), 2, cf(h + v3(0, 14.6, 0)), IRON)
	for i = 0, 9 do
		local ring = {}
		for k = 0, 8 do
			local t = k / 8 * 2 * pi
			local p = v3(cos(t) * 0.2, sin(t) * 0.36, 0)
			ring[k + 1] = h + v3(0, 13.4 - i * 0.6, 0) + (if i % 2 == 0 then p else v3(0, p.Y, p.X))
		end
		b:tube(ring, 0.07, 4, STEEL)
	end
	local e = cf(h + v3(0, 5.6, 0)) * ang(0, 0.5, 0.05)
	b:box(v3(4.4, 2.4, 2.4), 0.35, e, c(74, 120, 116))
	b:box(v3(4.8, 0.5, 2.7), 0.15, e * cf(0, 1.35, 0), STEEL)
	for i = 0, 3 do
		b:lathe(
			{ v2(0.42, 0), v2(0.42, 0.7), v2(0.2, 0.8), v2(0.16, 1.3), v2(0, 1.3) },
			10,
			e * cf(-1.5 + i, 1.5, 0),
			if i % 2 == 0 then BRASS else CREAM
		)
		b:tube(
			Mesh.curve(
				{ e * v3(-1.5 + i, 0.6, -1.2), e * v3(-1.5 + i, 0.4, -2), e * v3(-1.5 + i * 0.7, -0.6, -2.1) },
				4
			),
			0.2,
			7,
			CORAL
		)
	end
	b:lathe(
		{ v2(0, 0.3), v2(1.15, 0.3), v2(1.3, 0), v2(1.15, -0.3), v2(0, -0.3) },
		20,
		e * cf(2.6, 0, 0) * ang(0, 0, pi / 2),
		STEEL
	)
	-- a ladder against the wall, a rolling board for lying under a bus
	for _, x in { -0.9, 0.9 } do
		w:tube({ v3(42.4, 12.6, 21.6 + x), v3(38, F, 21.6 + x) }, 0.18, 6, HONEY)
	end
	for i = 1, 9 do
		local t = i / 10
		w:tube({ v3(38 + 4.4 * t, F + 14.1 * t, 20.8), v3(38 + 4.4 * t, F + 14.1 * t, 22.4) }, 0.13, 5, HONEY)
	end
	b:shade({ low = 0.75, high = 1.04, under = 0.25, grain = 0.08 })
	w:shade({ low = 0.72, high = 1.03, under = 0.25, grain = 0.12 })
	return b, w
end

-- ---------------------------------------------------------------- front corners
local function case(b: Mesh.Builder, at: CFrame, size: Vector3, col: Color3)
	b:box(size, 0.28, at, col)
	for _, x in { -0.3, 0.3 } do
		b:box(v3(0.3, size.Y + 0.1, size.Z + 0.1), 0.06, at * cf(x * size.X, 0, 0), WOOD)
		b:box(v3(0.4, 0.4, 0.1), 0.05, at * cf(x * size.X, size.Y * 0.1, -size.Z / 2 - 0.08), BRASS)
	end
	b:tube(
		Mesh.curve({
			at * v3(-0.5, size.Y / 2, 0),
			at * v3(-0.4, size.Y / 2 + 0.4, 0),
			at * v3(0.4, size.Y / 2 + 0.4, 0),
			at * v3(0.5, size.Y / 2, 0),
		}, 3),
		0.1,
		5,
		WOOD
	)
end
-- what people forgot in the bus
local function luggage(): Mesh.Builder
	local b = Mesh.new()
	local rng = Random.new(5)
	local COLS = { CORAL, TEAL, MUSTARD, PLUM, c(94, 134, 98), HONEY, c(170, 92, 104) }
	local y = { 0, 2.8, 5.4, 7.6 }
	for level = 1, 4 do
		for i = 1, 5 - level do
			local size = v3(rng:NextNumber(3.6, 5), rng:NextNumber(2, 2.7), rng:NextNumber(2, 2.8))
			case(
				b,
				cf(-31 + (i - (5 - level) / 2) * 4.6 + rng:NextNumber(-0.4, 0.4), F + y[level] + size.Y / 2, -53)
					* ang(0, rng:NextNumber(-0.25, 0.25), 0),
				size,
				COLS[rng:NextInteger(1, #COLS)]
			)
		end
	end
	-- a globe, a bird cage, an umbrella stand, a gramophone horn
	b:lathe({ v2(1, 0), v2(0.3, 0.3), v2(0.2, 1.4) }, 12, cf(-21, F, -52), HONEY)
	b:blob(v3(2.8, 2.8, 2.8), 3, cf(-21, F + 2.8, -52), c(76, 126, 168), function(d)
		return 1 + (if math.noise(d.X * 1.6, d.Y * 1.6, d.Z * 1.6 + 4) > 0.08 then 0.03 else 0)
	end)
	local bowl = {}
	for k = 0, 16 do
		local t = k / 16 * 1.3 * pi - 0.6 * pi
		bowl[k + 1] = v3(-21 + cos(t) * 1.65, F + 2.8 + sin(t) * 1.65, -52)
	end
	b:tube(bowl, 0.1, 5, BRASS)
	for i = 0, 9 do
		local a = i / 10 * 2 * pi
		b:tube(
			Mesh.curve({
				v3(-39.5 + cos(a) * 1.3, F, -48 + sin(a) * 1.3),
				v3(-39.5 + cos(a) * 1.3, F + 3, -48 + sin(a) * 1.3),
				v3(-39.5 + cos(a) * 0.8, F + 4, -48 + sin(a) * 0.8),
				v3(-39.5, F + 4.4, -48),
			}, 3),
			0.06,
			4,
			BRASS
		)
	end
	b:lathe({ v2(0.9, 0), v2(1.1, 2.6), v2(0.96, 2.6), v2(0.8, 0.2), v2(0, 0.2) }, 14, cf(-17.6, F, -57), TEAL)
	for i = 0, 3 do
		local a = i * 1.7
		b:tube(
			Mesh.curve({
				v3(-17.6, F + 0.5, -57),
				v3(-17.6 + cos(a) * 0.7, F + 4, -57 + sin(a) * 0.7),
				v3(-17.6 + cos(a) * 1, F + 4.7, -57 + sin(a) * 1),
				v3(-17.6 + cos(a) * 1.6, F + 4.4, -57 + sin(a) * 1.6),
			}, 3),
			function(t)
				return if t < 0.62 then 0.1 + t * 0.34 else 0.09
			end,
			7,
			COLS[i + 1]
		)
	end
	b:shade({ low = 0.7, high = 1.06, under = 0.25, grain = 0.07 })
	return b
end

-- a small booth with a lit window and a striped awning
local function booth(): (Mesh.Builder, Mesh.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local at = cf(31, F, -52) * ang(0, -0.62, 0) -- its front looks at the bus
	local W, H, D = 10, 9, 7
	for i = 0, 9 do
		local x = -W / 2 + 0.5 + i
		b:box(v3(0.94, 3.4, 0.4), 0.08, at * cf(x, 1.9, D / 2), if i % 2 == 0 then c(150, 60, 62) else c(168, 72, 68))
	end
	for _, s in { -1, 1 } do
		b:box(v3(0.4, H, D), 0.1, at * cf(s * W / 2, H / 2, 0), c(150, 60, 62))
		b:box(v3(0.8, H, 0.8), 0.14, at * cf(s * W / 2, H / 2, D / 2), CREAM)
		b:box(v3(0.8, H, 0.8), 0.14, at * cf(s * W / 2, H / 2, -D / 2), CREAM)
	end
	b:box(v3(W, H, 0.4), 0.1, at * cf(0, H / 2, -D / 2), c(150, 60, 62))
	b:box(v3(W, 1.4, 0.5), 0.1, at * cf(0, H - 0.7, D / 2), c(150, 60, 62))
	b:box(v3(W + 1.2, 0.5, 2), 0.14, at * cf(0, 3.7, D / 2 + 0.5), HONEY)
	for i = -1, 1 do
		b:box(v3(0.24, 4, 0.3), 0.05, at * cf(i * 2.4, 5.8, D / 2), CREAM)
	end
	-- the awning, scalloped
	for i = 0, 11 do
		local x = -W / 2 - 0.6 + (i + 0.5) * (W + 1.2) / 12
		local col = if i % 2 == 0 then CREAM else CORAL
		b:box(v3(0.95, 0.14, 3.4), 0.04, at * cf(x, 8.9, D / 2 + 1.5) * ang(0.34, 0, 0), col)
		b:lathe(
			{ v2(0.47, -0.06), v2(0.47, 0.06), v2(0, 0.06) },
			12,
			at * cf(x, 8.2, D / 2 + 3.1) * ang(pi / 2, 0, 0),
			col
		)
	end
	-- a tin roof with a small chimney, a bell
	for i = 0, 5 do
		b:box(v3(W + 1.6 - i * 1.7, 0.4, D + 1.2 - i * 1.15), 0.12, at * cf(0, H + 0.3 + i * 0.38, 0), c(58, 82, 104))
	end
	g:box(v3(W - 1, 4, 0.1), 0.02, at * cf(0, 5.8, D / 2 - 0.5), Color3.new(1, 1, 1))
	b:shade({ low = 0.72, high = 1.05, under = 0.25, grain = 0.08 })
	return b, g
end

-- ---------------------------------------------------------------- clocks and lamps
Things.CLOCK = cf(21.5, 20.4, -2) -- the middle of the hanging clock; it has a face on both sides, -Z and +Z
Things.GABLE = cf(0, 28, Hall.BACK - 0.2)
local function clockCase(r: number, deep: number): Mesh.Builder
	local b = Mesh.new()
	b:lathe({
		v2(r * 0.93, deep),
		v2(r * 1.02, deep + 0.12),
		v2(r * 1.1, deep * 0.6),
		v2(r * 1.12, 0),
		v2(r * 1.1, -deep * 0.6),
		v2(r * 1.02, -deep - 0.12),
		v2(r * 0.93, -deep),
	}, 44, ang(pi / 2, 0, 0), { BRASS, BRASS, TEAL, TEAL, TEAL, BRASS, BRASS })
	for _, s in { -1, 1 } do
		for i = 0, 59 do
			local a = i / 60 * 2 * pi
			local hour = i % 5 == 0
			local quarter = i % 15 == 0
			local long = if quarter then 0.2 elseif hour then 0.13 else 0.045
			b:box(
				v3(r * (if quarter then 0.07 elseif hour then 0.05 else 0.02), r * long, 0.08),
				0.02,
				ang(0, 0, a) * cf(0, r * (0.88 - long / 2), s * (deep - 0.02)),
				c(46, 36, 66)
			)
		end
	end
	return b
end
local function hand(r: number, wide: number): Mesh.Builder
	local b = Mesh.new()
	b:extrude({
		v2(-wide * 0.5, -r * 0.18),
		v2(wide * 0.5, -r * 0.18),
		v2(wide * 0.42, r * 0.5),
		v2(wide * 0.9, r * 0.66),
		v2(0, r),
		v2(-wide * 0.9, r * 0.66),
		v2(-wide * 0.42, r * 0.5),
	}, 0.1, 0.03, nil, c(46, 36, 66))
	b:lathe({ v2(0, -0.1), v2(wide * 0.9, -0.08), v2(wide * 0.9, 0.08), v2(0, 0.1) }, 14, ang(pi / 2, 0, 0), BRASS)
	return b
end
local function clockArms(): Mesh.Builder
	local b = Mesh.new()
	local at = Things.CLOCK.Position
	for _, x in { -2.6, 2.6 } do
		b:tube(
			{ at + v3(x, 4, 0), v3(at.X + x, Hall.arch(math.acos(-(at.X + x) / Hall.HALF) / pi, 0, -3).Y, at.Z) },
			0.16,
			6,
			IRON
		)
	end
	b:tube(
		Mesh.curve({ at + v3(-2.6, 5.4, 0), at + v3(-1, 6.6, 0), at + v3(1, 6.6, 0), at + v3(2.6, 5.4, 0) }, 5),
		0.16,
		6,
		BRASS
	)
	b:blob(v3(1, 1.2, 1), 2, cf(at + v3(0, 6.9, 0)), BRASS)
	return b
end

-- a big enamel shade; its cable is a tube of its own length
local function shade(): (Mesh.Builder, Mesh.Builder)
	local b, g = Mesh.new(), Mesh.new()
	b:lathe({
		v2(2.5, 0),
		v2(2.62, 0.1),
		v2(2.3, 0.62),
		v2(1.2, 1.2),
		v2(0.6, 1.5),
		v2(0.5, 2.3),
		v2(0.22, 2.5),
		v2(0, 2.5),
	}, 26, nil, { CREAM, TEAL, TEAL, TEAL, BRASS, BRASS, BRASS, BRASS })
	b:lathe({ v2(0, 1.2), v2(1.1, 1.08), v2(2.2, 0.5), v2(2.48, 0) }, 26, nil, CREAM)
	g:lathe({ v2(0, -0.5), v2(0.6, -0.36), v2(0.86, 0.1), v2(0.7, 0.6), v2(0, 0.8) }, 14, nil, Color3.new(1, 1, 1))
	return b, g
end
Things.LAMPS = {
	v3(-19, 15.5, -42),
	v3(17, 15.5, -42),
	v3(-19, 15.5, -2),
	v3(27, 15.5, -23),
	v3(17, 15.5, 18),
	v3(-19, 15.5, 38),
	v3(17, 15.5, 48),
}
local function cables(): Mesh.Builder
	local b = Mesh.new()
	for _, p in Things.LAMPS do
		b:tube(
			{ p + v3(0, 2.4, 0), v3(p.X, Hall.arch(math.acos(-p.X / Hall.HALF) / pi, 0, -0.6).Y, p.Z) },
			0.07,
			5,
			IRON
		)
	end
	return b
end

-- ---------------------------------------------------------------- the timetable
Things.BOARD = cf(43, 6.6, -13) * ang(0, pi / 2, 0) -- its face looks along -Z of this place, at the bus door
local function board(): Mesh.Builder
	local b = Mesh.new()
	local at = Things.BOARD
	b:box(v3(19.4, 10.4, 0.9), 0.3, at * cf(0, 0, 0.3), WOOD)
	b:box(v3(18, 9, 0.5), 0.1, at * cf(0, 0, -0.06), c(26, 26, 44))
	b:box(v3(20.6, 0.6, 2.2), 0.16, at * cf(0, 5.6, -0.3) * ang(-0.12, 0, 0), HONEY)
	b:box(v3(20, 0.5, 1.4), 0.12, at * cf(0, -5.3, -0.1), HONEY)
	for _, x in { -6, 0, 6 } do
		b:tube(
			Mesh.curve({ at * v3(x, 6, -0.4), at * v3(x, 7, -1.2), at * v3(x, 6.8, -2.6), at * v3(x, 6.2, -3) }, 4),
			0.1,
			5,
			BRASS
		)
		b:lathe(
			{ v2(0.9, 0), v2(0.7, 0.4), v2(0.2, 0.8), v2(0, 0.8) },
			14,
			at * cf(x, 5.6, -3.1) * ang(-0.5, 0, 0),
			TEAL
		)
	end
	-- a bench under it, with a bag somebody will come back for
	local s = cf(39.6, F, -13) * ang(0, pi / 2, 0)
	for i = 0, 2 do
		b:box(v3(13, 0.3, 0.8), 0.1, s * cf(0, 2.1, -0.9 + i * 0.9), HONEY)
	end
	for i = 0, 1 do
		b:box(v3(13, 0.7, 0.26), 0.1, s * cf(0, 3.2 + i * 1, 1.5) * ang(0.14, 0, 0), HONEY)
	end
	for _, x in { -5.4, 0, 5.4 } do
		b:tube(
			Mesh.curve({ s * v3(x, 0, -1.2), s * v3(x, 1.9, -1), s * v3(x, 2, 1), s * v3(x, 4.8, 1.8) }, 4),
			0.2,
			6,
			IRON
		)
		b:tube({ s * v3(x, 0, 1.4), s * v3(x, 1.9, 0.8) }, 0.2, 6, IRON)
	end
	case(b, s * cf(-3.6, 3.2, 0) * ang(0, 0.2, 0), v3(2.8, 2, 1.4), MUSTARD)
	b:shade({ low = 0.74, high = 1.04, under = 0.25, grain = 0.09 })
	return b
end

-- standing water, for Pools: x, z, long, wide, turn
Things.PUDDLES = {
	{ 2.6, -35, 16, 7, 0.08 }, -- here the camera of the title sees both lamps of the bus
	{ 14.5, -39, 10, 6, 0.5 },
	{ -10.5, -31, 9, 6, -0.4 },
	{ -3, -49, 15, 6.5, 0.1 },
	{ 15, -52, 8, 5, 1 },
	{ 18, -7, 9, 5, 0.6 },
	{ -15, -52, 8, 4.4, 0.2 },
	{ 14, 24, 10, 5, -0.3 },
}

function Things.build(model: Model): Moving
	local moving: Moving = { covers = {}, hands = {}, bulbs = {} }
	local function set(b: Mesh.Builder, name: string, o: Mesh.BuildOptions): MeshPart?
		o.name = name
		return woven(Carve.set(b, model, CFrame.identity, o))
	end
	-- a part that DepotLife moves: its origin sits at `at`
	local function own(
		b: Mesh.Builder,
		name: string,
		at: CFrame,
		o: Mesh.BuildOptions
	): { part: MeshPart, at: CFrame, off: CFrame }?
		o.name = name
		local p = woven(Carve.set(b, model, at, o))
		if not p then
			return nil
		end
		p:SetAttribute("Own", true)
		return { part = p, at = at, off = cf(p:GetAttribute("Offset") :: Vector3) }
	end
	local jobs: { () -> () } = {
		function()
			set(stove(), "Stove", { smooth = 45, material = Mat.Metal })
		end,
		function()
			set(chair(), "Chair", { smooth = 60, material = Mat.Fabric, uv = 3 })
		end,
		function()
			moving.cat = own(catBody(), "Cat", Things.CAT, { smooth = 70, material = Mat.Fabric, uv = 2 })
			moving.head = own(
				catHead(),
				"CatHead",
				Things.CAT * cf(-0.1, 1.05, -1.35) * ang(0.1, 0.25, 0.12),
				{ smooth = 70, material = Mat.Fabric, uv = 2 }
			)
			moving.tail = own(
				catTail(),
				"CatTail",
				Things.CAT * cf(0.55, 0.42, 1.45),
				{ smooth = 70, material = Mat.Fabric, uv = 2 }
			)
		end,
		function()
			local b, w = workshop()
			set(b, "Tools", { smooth = 45, material = Mat.SmoothPlastic })
			set(w, "Bench", { smooth = 35, material = Mat.Wood, uv = 6 })
		end,
		function()
			set(luggage(), "Luggage", { smooth = 40, material = Mat.Leather, uv = 4 })
		end,
		function()
			local b, g = booth()
			set(b, "Booth", { smooth = 35, material = Mat.Wood, uv = 6 })
			set(g, "BoothLight", { smooth = 20, material = Mat.Neon, color = AMBER })
		end,
		function()
			set(board(), "Board", { smooth = 40, material = Mat.Wood, uv = 6 })
		end,
		function()
			set(cables(), "Cables", { smooth = 60, material = Mat.Metal })
			set(clockArms(), "ClockArms", { smooth = 60, material = Mat.Metal })
			local small = clockCase(4.6, 0.8):build({ smooth = 40, material = Mat.Metal, name = "Clock" })
			local big = clockCase(8, 0.7):build({ smooth = 40, material = Mat.Metal, name = "GableClock" })
			for i, t in { small, big } :: { MeshPart? } do
				if t then
					Mesh.place(t, if i == 1 then Things.CLOCK else Things.GABLE, model)
				end
			end
			for i, at in { Things.CLOCK, Things.GABLE } do
				local r = if i == 1 then 4.4 else 7.7
				local face = Carve.part(
					model,
					v3(if i == 1 then 1.4 else 1.2, r * 2, r * 2),
					at * ang(0, pi / 2, 0),
					if i == 1 then c(150, 134, 104) else c(120, 116, 118),
					Mat.Neon
				)
				face.Shape = Enum.PartType.Cylinder
				face.Name = "Face"
				face.CastShadow = false
				local long, short = hand(r * 0.86, r * 0.09), hand(r * 0.58, r * 0.12)
				local lt = long:build({ smooth = 30, material = Mat.Metal, name = "Hand" })
				local st = short:build({ smooth = 30, material = Mat.Metal, name = "Hand" })
				for _, s in { -1, 1 } do
					local place = at * ang(0, if s > 0 then 0 else pi, 0) * cf(0, 0, if i == 1 then 0.86 else 0.76)
					for k, t in { lt, st } :: { MeshPart? } do
						if t then
							local p = Mesh.place(t, place, model)
							p:SetAttribute("Own", true)
							table.insert(moving.hands, {
								part = p,
								at = place * cf(0, 0, k * -0.05),
								off = cf(t:GetAttribute("Offset") :: Vector3),
								long = k == 1,
							})
						end
					end
				end
			end
		end,
		function()
			local b, g = shade()
			local st = b:build({ smooth = 60, material = Mat.SmoothPlastic, name = "Shade" })
			local gt = g:build({ smooth = 60, material = Mat.Neon, color = c(178, 138, 96), name = "Bulb" })
			for _, p in Things.LAMPS do
				if st then
					Mesh.place(st, cf(p), model)
				end
				if gt then
					local bulb = Mesh.place(gt, cf(p), model)
					bulb.CastShadow = false
					table.insert(moving.bulbs, bulb)
				end
			end
		end,
	}
	for _, s in SLEEPERS do
		table.insert(jobs, function()
			local rec = own(cover(s), "Cover", s.at, { smooth = 60, material = Mat.Fabric, uv = 7 })
			if rec then
				table.insert(
					moving.covers,
					{ part = rec.part, at = rec.at, off = rec.off, size = rec.part.Size, seed = s.seed }
				)
			end
			local b, g = sleeperBody(s)
			for i, m in { b, g } do
				local p = m:build({
					smooth = 45,
					material = if i == 1 then Mat.SmoothPlastic else Mat.Glass,
					name = "Asleep",
				})
				if p then
					Mesh.place(p, s.at, model)
				end
			end
		end)
	end
	weave = weave
		or Paint.image(128, 128, function(x, y)
			local over = (x // 4 + y // 4) % 2 == 0
			local t = if over then math.abs(x % 4 - 2) else math.abs(y % 4 - 2)
			local k = 0.98 - t * 0.055 + math.noise(x * 0.4, y * 0.05, 2) * 0.1 + math.noise(x * 0.05, y * 0.4, 5) * 0.1
			return k, k, k, 1
		end)
	Types.all(jobs)
	return moving
end

return Things
