--!strict
--!native
--[[ Street: the houses of Cedar Lane. No two are alike, because somebody else lives in each of them and you can see who.
Every function gives a House (Kit/House), its door towards +Z. ]]
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local House = require(Kit.House)

local Street = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin = math.pi, math.cos, math.sin
local WHITE = Color3.new(1, 1, 1)
local tone, CREAM, WOOD, IRON, STONE = House.tone, House.CREAM, House.WOOD, House.IRON, House.STONE
type H = House.House

local function side(s: number, x: number, y: number, z: number): CFrame
	return cf(s * x, y, z) * ang(0, s * pi / 2, 0)
end

-- windows in both sides, not in rows: x = the wall, ys = one for each floor
local function flanks(h: H, x: number, ys: { number }, col: Color3?)
	for _, s in { -1, 1 } do
		for i, y in ys do
			local z = if (i + s) % 2 == 0 then -2.6 else 2.4
			House.window(
				h,
				side(s, x + (i - 1) * 0.3, y, z),
				2.6,
				3.4,
				{ glow = if (i * 2 + s) % 3 == 0 then "on" else "dusk", still = if i > 1 then col else nil }
			)
			if i == 1 then
				House.window(h, side(s, x, y, -z), 2, 3, { glow = "off" })
			end
		end
	end
	-- something climbs up at one corner
	for k = 1, 26 do
		local t = k / 26
		h.b:blob(
			v3(0.8, 1.4, 1.4) * h.rng:NextNumber(0.7, 1.25),
			1,
			cf(x + 0.2, t * 13, -6.4 + h.rng:NextNumber(0, 4 * (1 - t * 0.7))),
			tone(c(120, 140, 66), h.rng:NextNumber(0.7, 1.15))
		)
	end
end

-- the baker: a wide glowing window under a striped awning, bread to cool beside the door, a chimney too big for the house
local function baker(): H
	local h = House.new(11, 19)
	local b = h.b
	local wall, roof = c(252, 226, 178), c(196, 88, 64)
	House.wall(b, 17, 15, 0, 10, 0, c(226, 150, 112))
	House.wall(b, 18, 15, 10, 18, 1, wall)
	House.timber(b, cf(0, 10, 8.5), 18, 8)
	House.window(h, cf(3, 5.2, 7.5), 8, 5, { glow = "on", bars = 3, frame = c(120, 62, 56) })
	House.door(h, cf(-5.6, 0, 7.5), 3.6, 7, c(66, 122, 118), { glass = true })
	for i = 0, 8 do
		local x = -1.8 + i * 1.2
		b:box(v3(1.2, 0.2, 4), 0.03, cf(x, 8.6, 9.2) * ang(0.42, 0, 0), if i % 2 == 0 then c(220, 74, 62) else CREAM)
		b:lathe(
			{ v2(0.6, 0), v2(0.6, 0.18), v2(0, 0.18) },
			10,
			cf(x, 7.8, 11) * ang(pi / 2, 0, 0),
			if i % 2 == 0 then c(220, 74, 62) else CREAM
		)
	end
	for i = -1, 1 do
		House.window(h, cf(i * 5.4, 14.2, 8.6), 2.8, 3.8, {
			glow = if i == 0 then "on" else "dusk",
			shutter = c(66, 122, 118),
			box = if i == 1 then c(230, 96, 82) else nil,
		})
	end
	House.roof(h, cf(0, 18, 0.5) * ang(0, pi / 2, 0), 9.6, 20, 9, roof, wall)
	flanks(h, 8.6, { 5, 14 }, c(66, 122, 118))
	-- the pretzel, on an iron arm
	b:tube({ v3(-8, 12, 9), v3(-8, 12.4, 13) }, 0.16, 5, IRON)
	local bow = {}
	for i = 0, 28 do
		local t = i / 28 * pi * 2
		bow[i + 1] = v3(-8 + sin(t * 2) * 0.55, 9.8 + cos(t) * 1.25 - math.abs(sin(t)) * 0.4, 12 + sin(t) * 1.7)
	end
	b:tube(bow, 0.34, 8, c(206, 124, 58))
	-- the oven's chimney runs up the outside
	b:box(v3(5, 14, 5), 0.3, cf(11, 7, -2), c(190, 104, 84))
	b:box(v3(3.6, 18, 3.6), 0.3, cf(11, 21, -2), c(200, 116, 92))
	for i = 0, 16 do
		b:box(
			v3(1.3, 0.6, 0.2),
			0.04,
			cf(10.2 + (i % 2) * 1.6, 1.4 + i * 1.7, if i < 7 then 0.55 else -0.15),
			c(166, 84, 72)
		)
	end
	b:box(v3(4.6, 0.8, 4.6), 0.2, cf(11, 30, -2), c(226, 140, 108))
	h.smoke = v3(11, 32, -2)
	-- loaves on a rack
	for i = 0, 2 do
		b:box(v3(4, 0.16, 1.8), 0.03, cf(4.4, 0.9 + i * 1.3, 9.6), WOOD)
		for k = -1, 1 do
			b:blob(v3(1.15, 0.7, 1.4), 1, cf(4.4 + k * 1.25, 1.36 + i * 1.3, 9.6), c(222, 146, 76))
		end
	end
	for _, x in { 2.5, 6.3 } do
		b:box(v3(0.2, 4, 0.2), 0.02, cf(x, 2, 9.6), WOOD)
	end
	House.finish(h, 27, -0.02)
	return h
end

-- the bee keeper: low, thick straw, hives on a bench, flowers up to the eaves
local function bees(): H
	local h = House.new(23, 22)
	local b = h.b
	local wall = c(250, 240, 214)
	House.wall(b, 20, 13, 0, 9, 0, wall)
	House.door(h, cf(-1, 0, 6.5), 3.6, 6.4, c(92, 138, 190), { arch = true, glass = true })
	House.window(h, cf(-6.4, 4.8, 6.5), 3.2, 3.2, { glow = "on", shutter = c(92, 138, 190), box = c(240, 190, 70) })
	House.window(h, cf(5.6, 4.8, 6.5), 3.6, 3.2, { glow = "dusk", shutter = c(92, 138, 190), box = c(236, 130, 150) })
	House.thatch(b, cf(0, 8.6, 0), 25, 19, 10, c(186, 142, 84))
	House.chimney(h, v3(7, 14, -1), 8, c(214, 190, 170), 1)
	-- hives of straw
	b:box(v3(8.5, 0.4, 2), 0.08, cf(7.6, 1.6, 9), WOOD)
	for _, x in { 4.2, 11 } do
		b:box(v3(0.4, 1.6, 1.8), 0.06, cf(x, 0.8, 9), WOOD)
	end
	for i = 0, 2 do
		for k = 0, 5 do
			local r = 1.25 * sin((1 - k / 6.4) * pi / 2) ^ 0.6
			b:lathe(
				{ v2(r, 0), v2(r + 0.14, 0.24), v2(r, 0.48), v2(0, 0.5) },
				12,
				cf(4.9 + i * 2.7, 1.8 + k * 0.46, 9),
				tone(c(232, 184, 96), 0.86 + (k % 2) * 0.2)
			)
		end
		b:blob(v3(0.6, 0.5, 0.3), 1, cf(4.9 + i * 2.7, 2.2, 10.3), c(80, 52, 52))
	end
	-- roses round the door
	for i = 0, 38 do
		local t = i / 38 * pi
		local x, y = -1 + cos(t) * 3.2, 3 + sin(t) * 6.4
		if i < 8 or i > 30 then
			y = (if i < 8 then i else 38 - i) * 0.6
		end
		b:blob(
			Vector3.one * h.rng:NextNumber(0.7, 1.15),
			1,
			cf(x + h.rng:NextNumber(-0.4, 0.4), y, 7 + h.rng:NextNumber(0, 0.4)),
			if i % 3 == 0 then c(240, 116, 126) else c(116, 146, 70)
		)
	end
	House.finish(h, 18, 0.012)
	return h
end

-- the sailor who came up the hill: his boat is the roof
local function boat(): H
	local h = House.new(37, 17)
	local b = h.b
	local wall = c(132, 182, 200)
	for i = 0, 7 do
		b:box(v3(14.6 + (i % 2) * 0.2, 1.36, 14), 0.1, cf(0, 0.65 + i * 1.3, 0), tone(wall, 0.92 + (i % 3) * 0.06))
	end
	House.door(h, cf(3.4, 0, 7), 3.6, 6.8, c(222, 84, 66), { steps = 2 })
	h.b:lathe({ v2(1, 0), v2(1, 0.3), v2(0, 0.3) }, 14, cf(3.4, 5.2, 7.2) * ang(pi / 2, 0, 0), c(236, 190, 96))
	h.dusk:lathe({ v2(0.7, 0.3), v2(0.7, 0.36), v2(0, 0.36) }, 14, cf(3.4, 5.2, 7.2) * ang(pi / 2, 0, 0), WHITE)
	House.window(h, cf(-3.4, 5, 7), 3.6, 3.8, { glow = "on", shutter = c(248, 236, 212), box = c(240, 120, 90) })
	-- the hull, keel up
	local rings = {}
	for i = 0, 16 do
		local t = i / 16 * 2 - 1
		local full = (1 - math.abs(t) ^ 2.6)
		local w, tall = 1 + 9.4 * full ^ 0.6, 2.5 + 7 * full ^ 0.5
		local ring = {}
		for k = 0, 14 do
			local a = k / 14 * pi
			ring[k + 1] = v3(cos(a) * w, 10.2 + sin(a) ^ 0.75 * tall + t * t * 1.6, t * 12.4)
		end
		rings[i + 1] = ring
	end
	for i = 1, 16 do
		for k = 1, 14 do
			local col = if k <= 3 or k >= 12
				then c(250, 238, 214)
				elseif k == 4 or k == 11 then c(236, 190, 96)
				else c(208, 80, 64)
			col = tone(col, 0.86 + ((k * 5 + i) % 3) * 0.08)
			local p, q, r, w = rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]
			Carve.face(
				b,
				b:vert(p, col),
				b:vert(q, col),
				b:vert(r, col),
				b:vert(w, col),
				(p + r) / 2 - v3(0, 8, (p.Z + r.Z) / 2)
			)
		end
	end
	b:tube(
		Mesh.curve({ v3(0, 13.4, 13), v3(0, 20.2, 9), v3(0, 20.6, 0), v3(0, 20.2, -9), v3(0, 13.4, -13) }, 5),
		0.5,
		6,
		c(120, 72, 62)
	)
	b:box(v3(17, 0.7, 15), 0.2, cf(0, 10.4, 0), c(120, 72, 62))
	-- the bow has a round window, he sleeps up there
	h.b:lathe(
		{ v2(1.9, 0), v2(1.9, 0.5), v2(1.4, 0.6), v2(0, 0.6) },
		18,
		cf(0, 14.4, 11.1) * ang(pi / 2 - 0.36, 0, 0),
		c(236, 190, 96)
	)
	h.lit:lathe({ v2(1.4, 0.6), v2(1.4, 0.68), v2(0, 0.68) }, 18, cf(0, 14.4, 11.1) * ang(pi / 2 - 0.36, 0, 0), WHITE)
	b:tube(Mesh.curve({ v3(7, 0, 5), v3(7.2, 6, 5.4), v3(7.6, 12, 4), v3(7.4, 25, 2) }, 4), 0.3, 7, WOOD)
	h.lit:lathe({ v2(0.4, 0), v2(0.6, 1), v2(0, 1.1) }, 6, cf(7.4, 25.2, 2), WHITE)
	b:lathe({ v2(0.8, 0), v2(0, 0.8) }, 6, cf(7.4, 26.3, 2), IRON)
	b:lathe(
		{ v2(1.5, -0.3), v2(1.9, 0), v2(1.5, 0.3), v2(1.1, 0), v2(1.5, -0.3) },
		16,
		cf(-7.45, 4.6, 7.1) * ang(pi / 2, 0, 0),
		c(250, 238, 214)
	)
	b:tube({ v3(-9, 0, 7.6), v3(-7.6, 9.6, 7.4) }, 0.2, 6, c(222, 180, 120))
	b:box(v3(1, 3, 0.24), 0.06, cf(-7.4, 10.8, 7.4) * ang(0, 0, -0.14), c(222, 84, 66))
	House.finish(h, 20, -0.012)
	return h
end

-- the bird lady: a tall thin house, and more small houses on it than anybody can count
local function birds(): H
	local h = House.new(41, 14)
	local b = h.b
	local wall, roof = c(228, 150, 158), c(92, 98, 140)
	House.wall(b, 12, 13, 0, 9.4, 0, wall)
	House.wall(b, 12.6, 13, 9.4, 17.6, 0.7, tone(wall, 1.05))
	House.wall(b, 13.2, 13, 17.6, 25, 1.4, tone(wall, 1.1))
	for i, y in { 9.4, 17.6 } do
		b:box(v3(13.2 + i * 0.4, 0.7, 0.9), 0.12, cf(0, y, 6.4 + i * 0.7), CREAM)
	end
	House.door(h, cf(-2.8, 0, 6.5), 3.4, 7, c(250, 214, 110), { hood = roof })
	House.window(h, cf(3, 5, 6.5), 3, 4, { glow = "dusk", still = roof })
	House.window(h, cf(-3, 13.6, 7.2), 2.6, 4, { glow = "on", shutter = CREAM, box = c(250, 206, 90) })
	House.window(h, cf(3, 13.6, 7.2), 2.6, 4, { glow = "dusk", shutter = CREAM })
	House.window(h, cf(0, 21.4, 7.9), 4, 3.4, { glow = "on", still = roof, bars = 2 })
	House.roof(h, cf(0, 25, 0.7), 8.4, 16.4, 13, roof, tone(wall, 1.12), 1.5)
	local cols = { c(250, 238, 214), c(236, 110, 84), c(112, 170, 176), c(250, 204, 92), c(150, 184, 112) }
	local n = 0
	local function nest(at: CFrame, k: number)
		n += 1
		local col = cols[n % 5 + 1]
		b:box(v3(1.5, 1.7, 1.3) * k, 0.05, at, col)
		for _, s in { -1, 1 } do
			b:box(
				v3(1.3, 0.2, 1.8) * k,
				0.03,
				at * cf(s * 0.42 * k, 1.1 * k, 0.1) * ang(0, 0, -s * 0.75),
				tone(roof, 0.8 + (n % 3) * 0.2)
			)
		end
		b:blob(v3(0.6, 0.6, 0.2) * k, 1, at * cf(0, 0.16 * k, 0.66 * k), c(62, 42, 60))
		b:tube({ at * v3(0, -0.4 * k, 0.6 * k), at * v3(0, -0.4 * k, 1.2 * k) }, 0.07, 4, WOOD)
	end
	for i, p in
		{
			{ 0, 17.9, 7.6 },
			{ 5.6, 9.6, 7 },
			{ -5.5, 10.2, 7 },
			{ 5.4, 19, 7.8 },
			{ -5.6, 18.4, 7.8 },
			{ 0.2, 10.6, 7.2 },
			{ 0, 29, 8.4 },
			{ -2.2, 26.6, 8.4 },
			{ 2.3, 26.8, 8.4 },
		}
	do
		nest(cf(p[1], p[2], p[3]) * ang(0, 0, sin(i * 2) * 0.08), 0.95 + (i % 3) * 0.16)
	end
	for i = 0, 5 do
		nest(side(1, 6.9, 6 + i * 2.6, 3 - (i % 3) * 3), 1)
		nest(side(-1, 6.9, 7 + i * 2.5, -3 + (i % 3) * 3), 1)
	end
	-- the big dovecote on the ridge
	b:box(v3(0.7, 5, 0.7), 0.1, cf(0, 39, -2), WOOD)
	nest(cf(0, 42.4, -2), 2.4)
	House.chimney(h, v3(4, 29, -3), 7, c(170, 100, 92), 1)
	House.finish(h, 38, 0.03)
	return h
end

-- the tree was here first. The house was built round it
local function tree(): H
	local h = House.new(53, 20)
	local b = h.b
	local wall, roof = c(246, 214, 136), c(150, 82, 96)
	House.wall(b, 16, 14, 0, 9.6, 0, STONE)
	for i = 0, 20 do
		b:box(
			v3(h.rng:NextNumber(1.2, 2.4), 0.9, 0.3),
			0.14,
			cf(h.rng:NextNumber(-7, 7), 0.8 + (i % 7) * 1.25, 7),
			tone(STONE, h.rng:NextNumber(0.8, 1.12))
		)
	end
	House.wall(b, 16.6, 14, 9.6, 17, 0.8, wall)
	House.timber(b, cf(0, 9.6, 7.8), 16.6, 7.4)
	House.door(h, cf(0.4, 0, 7), 3.6, 6.6, c(84, 128, 84), { arch = true, steps = 2, glass = true })
	House.window(h, cf(-5, 5, 7), 3, 3.6, { glow = "on", still = c(84, 128, 84) })
	House.window(h, cf(5.6, 5, 7), 3, 3.6, { glow = "dusk", still = c(84, 128, 84) })
	House.window(h, cf(-4.6, 13.3, 7.8), 2.7, 3.6, { glow = "dusk", shutter = c(84, 128, 84), box = c(236, 120, 96) })
	House.window(h, cf(4.6, 13.3, 7.8), 2.7, 3.6, { glow = "on", shutter = c(84, 128, 84) })
	House.roof(h, cf(0, 17, 0.4) * ang(0, pi / 2, 0), 9, 18.6, 8, roof, wall)
	flanks(h, 8, { 5, 13 }, c(84, 128, 84))
	-- trunk, branches, crown
	local bark = c(126, 84, 70)
	b:tube(Mesh.curve({ v3(-1, 8, -2), v3(-1.4, 20, -2), v3(0.6, 30, -1.4), v3(0.2, 38, -1) }, 5), function(t)
		return 2.7 - t * 1.3
	end, 10, bark)
	for _, q in { { 9, 34, 2 }, { -9.4, 32, 1 }, { 3, 37, 7 }, { -3, 36, -8 } } do
		b:tube(Mesh.curve({ v3(0, 27, -1.4), v3(q[1] * 0.5, 30, q[3] * 0.5), v3(q[1], q[2], q[3]) }, 4), function(t)
			return 1.1 - t * 0.6
		end, 7, bark)
	end
	local leaf = c(226, 142, 58)
	for i, q in
		{
			{ 0, 42, 0, 9 },
			{ 9, 37, 2, 6.6 },
			{ -9.6, 35.4, 1, 6.8 },
			{ 3, 39, 7.6, 6 },
			{ -3, 39, -8, 6.4 },
			{ -5, 44, 3, 5.6 },
			{ 6, 43.6, -3, 5.8 },
		}
	do
		local at, r = v3(q[1], q[2], q[3]), q[4]
		b:blob(Vector3.one * r * 1.7, 1, cf(at), tone(leaf, 0.72), Mesh.rough(0.1, 2, i))
		for k = 1, 9 do
			local y = 1 - (k - 0.5) / 9 * 1.7
			local f, a = math.sqrt(math.max(0, 1 - y * y)), k * 2.4 + i
			b:blob(
				Vector3.one * r * 0.74,
				1,
				cf(at + v3(cos(a) * f, y * 0.9, sin(a) * f) * r * 0.78),
				tone(leaf, 0.86 + (y + 1) * 0.14 + (k % 3) * 0.05)
			)
		end
	end
	-- somebody small lives up there
	local hut = cf(8.6, 28.4, 4.4) * ang(0, 0.1, 0.05)
	b:box(v3(6, 0.4, 5.6), 0.08, hut * cf(0, -2.2, 0), WOOD)
	b:box(v3(4.6, 4, 4.2), 0.1, hut, c(196, 132, 92))
	for _, s in { -1, 1 } do
		b:box(v3(3.6, 0.3, 5.4), 0.06, hut * cf(s * 1.4, 2.8, 0) * ang(0, 0, -s * 0.7), c(92, 138, 150))
	end
	House.window(h, hut * cf(0, 0.2, 2.1), 1.8, 1.8, { glow = "on" })
	for i = 0, 12 do
		b:box(v3(1.7, 0.2, 0.3), 0.03, cf(8.6 + sin(i) * 0.1, 25.4 - i * 1.95, 7.3 + sin(i * 0.5) * 0.2), WOOD)
	end
	for _, s in { -0.7, 0.7 } do
		b:tube({ v3(8.6 + s, 26, 7.3), v3(8.6 + s, 13, 7.6), v3(8.6 + s, 1, 7.3) }, 0.08, 4, CREAM)
	end
	House.finish(h, 40, -0.006, 0.76)
	return h
end

-- the gardener: half of the house is glass, and it is always warm in there
local function glass(): H
	local h = House.new(61, 21)
	local b = h.b
	local wall, roof = c(206, 220, 190), c(206, 122, 74)
	House.wall(b, 10, 14, 0, 9.6, 0, wall)
	House.wall(b, 10.6, 14, 9.6, 17, 0.7, tone(wall, 1.05))
	b.p, b.c, b.f = b.p, b.c, b.f
	Carve.warp(b, function(p)
		return p - v3(5, 0, 0)
	end)
	House.door(h, cf(-7, 0, 7), 3.4, 6.8, c(214, 100, 72), { hood = roof })
	House.window(h, cf(-3, 5, 7), 2.6, 3.6, { glow = "dusk", box = c(250, 206, 90) })
	House.window(
		h,
		cf(-5, 13.4, 7.7),
		4,
		3.8,
		{ glow = "on", shutter = c(92, 132, 96), bars = 2, box = c(226, 90, 86) }
	)
	House.roof(h, cf(-5, 17, 0.4), 7.4, 16.6, 9.6, roof, wall)
	House.chimney(h, v3(-7.6, 21, -3), 8, c(186, 110, 90), 2)
	-- the glass house
	local iron = c(246, 246, 232)
	b:box(v3(11.6, 2, 13), 0.2, cf(6.4, 1, 0), c(190, 112, 92))
	for i = 0, 5 do
		b:box(v3(0.3, 7.6, 0.3), 0.05, cf(0.8 + i * 2.24, 5.8, 6.3), iron)
		b:tube(
			{ v3(0.8 + i * 2.24, 9.6, 6.3), v3(0.8 + i * 2.24, 13.4, 0), v3(0.8 + i * 2.24, 9.6, -6.3) },
			0.16,
			5,
			iron
		)
	end
	for i = 0, 4 do
		b:box(v3(0.3, 7.6, 0.3), 0.05, cf(12, 5.8, -6 + i * 3), iron)
	end
	for _, y in { 2.2, 5.8, 9.6 } do
		b:box(v3(11.6, 0.3, 0.3), 0.05, cf(6.4, y, 6.3), iron)
		b:box(v3(0.3, 0.3, 12.6), 0.05, cf(12, y, 0), iron)
	end
	b:box(v3(11.8, 0.4, 0.5), 0.08, cf(6.4, 13.5, 0), iron)
	h.lit:box(v3(11, 7.2, 0.1), 0.01, cf(6.4, 5.9, 1), tone(WHITE, 0.74))
	h.lit:box(v3(0.1, 7.2, 10), 0.01, cf(9, 5.9, 0), tone(WHITE, 0.74))
	for _, s in { -1, 1 } do
		Carve.face(
			h.lit,
			h.lit:vert(v3(0.9, 9.5, s * 5.6), tone(WHITE, 0.6)),
			h.lit:vert(v3(11.9, 9.5, s * 5.6), tone(WHITE, 0.6)),
			h.lit:vert(v3(11.9, 13.1, 0), WHITE),
			h.lit:vert(v3(0.9, 13.1, 0), WHITE),
			v3(0, 1, s)
		)
	end
	-- it is full in there
	for i = 0, 15 do
		local x, z = 1.8 + (i * 1.9) % 10, if i % 2 == 0 then 4.6 else 2.8
		local tall = h.rng:NextNumber(2, 6)
		b:tube({ v3(x, 2, z), v3(x + 0.3, 2 + tall, z) }, 0.12, 4, c(98, 132, 70))
		for k = 0, 3 do
			b:blob(
				v3(1.8, 1.1, 1.4),
				1,
				cf(x + sin(k * 2 + i) * 0.7, 2.6 + tall * k / 3.4, z) * ang(0, k, 0.4),
				tone(c(110, 158, 76), 0.8 + (i + k) % 3 * 0.18)
			)
		end
		if i % 3 == 0 then
			b:blob(Vector3.one * 0.9, 1, cf(x + 0.6, 2.6 + tall * 0.6, z + 0.7), c(230, 78, 58))
		end
	end
	-- pots and a barrow in front
	for i = 0, 3 do
		b:lathe({ v2(0.6, 0), v2(0.85, 1.2), v2(0.95, 1.4), v2(0, 1.3) }, 9, cf(2 + i * 2.2, 0, 8), c(206, 116, 82))
		b:blob(
			Vector3.one * 1.9,
			1,
			cf(2 + i * 2.2, 2.1, 8),
			if i % 2 == 0 then c(240, 124, 140) else c(130, 164, 82),
			Mesh.rough(0.2, 3, i)
		)
	end
	House.finish(h, 27, 0.016)
	return h
end

-- somebody who looks at stars: a round tower, stairs around it, a dome that is open by a hand's breadth
local function stars(): H
	local h = House.new(71, 17)
	local b = h.b
	local wall, dome = c(236, 232, 238), c(70, 112, 148)
	b:lathe(
		{ v2(7.6, 0), v2(7, 1), v2(6.6, 8), v2(6.2, 17), v2(6.4, 24), v2(7.2, 25), v2(7.2, 25.8), v2(6.4, 26) },
		22,
		nil,
		{ STONE, STONE, wall, wall, wall, CREAM, CREAM, CREAM }
	)
	-- the dome in slices, one is missing
	local n = 14
	for i = 0, n - 1 do
		if i ~= 3 then
			local a0, a1 = i / n * pi * 2, (i + 1) / n * pi * 2 - 0.02
			for k = 0, 5 do
				local t0, t1 = k / 6 * pi / 2, (k + 1) / 6 * pi / 2
				local function p(a: number, t: number): Vector3
					return v3(cos(a) * cos(t) * 6.6, 26 + sin(t) * 6.8, sin(a) * cos(t) * 6.6)
				end
				local col = tone(dome, 0.84 + (i % 2) * 0.2 + k * 0.03)
				Carve.face(
					b,
					b:vert(p(a0, t0), col),
					b:vert(p(a1, t0), col),
					b:vert(p(a1, t1), col),
					b:vert(p(a0, t1), col),
					p((a0 + a1) / 2, (t0 + t1) / 2) - v3(0, 25, 0)
				)
			end
		end
	end
	h.lit:blob(v3(9, 8, 9), 2, cf(0, 27, 0), tone(WHITE, 0.7))
	local eye = 3.5 / n * pi * 2
	local dir = v3(cos(eye) * 0.72, 0.7, sin(eye) * 0.72)
	b:tube({ v3(0, 27.4, 0), v3(0, 27.4, 0) + dir * 8 }, 1.1, 12, c(236, 190, 96))
	b:tube({ v3(0, 27.4, 0) + dir * 8, v3(0, 27.4, 0) + dir * 12 }, 0.8, 12, c(210, 150, 80))
	b:tube({ v3(0, 27.4, 0) + dir * 11.6, v3(0, 27.4, 0) + dir * 12.6 }, 1.05, 12, c(236, 190, 96))
	House.door(h, cf(0, 0, 7), 3.5, 6.8, c(196, 84, 78), { arch = true, steps = 2, glass = true })
	for i, q in
		{ { -0.75, 12, "on" }, { 0.8, 13.6, "dusk" }, { 0.1, 19.4, "on" }, { -1.4, 7, "dusk" }, { 1.5, 6.4, "on" } }
	do
		local a = q[1] :: number
		House.window(
			h,
			ang(0, a, 0) * cf(0, q[2] :: number, 6.5),
			2.2,
			3,
			{ glow = q[3] :: any, arch = true, still = if i % 2 == 0 then c(70, 112, 148) else nil }
		)
	end
	-- stairs round the outside
	for i = 0, 26 do
		local a = 0.9 + i * 0.19
		b:box(
			v3(2.6, 0.4, 1.7),
			0.08,
			ang(0, a, 0) * cf(0, 1 + i * 0.86, 7.7) * ang(0, pi / 2, 0) * cf(0, 0, 0),
			tone(STONE, 0.9 + (i % 2) * 0.12)
		)
		if i % 2 == 0 then
			local p = ang(0, a, 0) * v3(0, 1 + i * 0.86, 8.9)
			b:tube({ p, p + v3(0, 2.2, 0) }, 0.1, 4, IRON)
		end
	end
	local rail = {}
	for i = 0, 26 do
		rail[i + 1] = ang(0, 0.9 + i * 0.19, 0) * v3(0, 3.2 + i * 0.86, 8.9)
	end
	b:tube(rail, 0.13, 5, IRON)
	House.finish(h, 32, 0.022, 0.78)
	return h
end

-- the band master: the chimney is a horn
local function horn(): H
	local h = House.new(83, 18)
	local b = h.b
	local wall, trim = c(240, 172, 92), c(250, 238, 214)
	House.wall(b, 16, 14, 0, 10, 0, wall)
	House.wall(b, 16, 14, 10, 18.4, 0, tone(wall, 1.06))
	b:box(v3(16.6, 0.7, 0.7), 0.12, cf(0, 10, 7.2), trim)
	-- a gable like a frame round a picture
	local out = {}
	local half =
		{ { 8.6, 0 }, { 8.6, 2 }, { 7, 2.6 }, { 6.6, 5 }, { 4.4, 6 }, { 4, 9 }, { 2.4, 9.6 }, { 2, 12 }, { 0, 13 } }
	for i, q in half do
		out[i] = v2(q[1], q[2])
	end
	for i = #half - 1, 1, -1 do
		table.insert(out, v2(-half[i][1], half[i][2]))
	end
	b:extrude(out, 1.4, 0.2, cf(0, 18.2, 6.6), trim)
	local inner = {}
	for i, q in out do
		inner[i] = v2(q.X * 0.86, q.Y * 0.9 + 0.1)
	end
	b:extrude(inner, 0.4, 0.05, cf(0, 18.4, 7.4), tone(wall, 1.1))
	House.roof(h, cf(0, 18.4, -0.8), 9, 13.4, 9, c(120, 84, 116), wall)
	flanks(h, 8, { 5, 14 }, c(150, 66, 76))
	House.door(h, cf(0, 0, 7), 4.4, 7, c(150, 66, 76), { arch = true, steps = 3, glass = true })
	for _, s in { -1, 1 } do
		House.window(
			h,
			cf(s * 5.4, 5.2, 7),
			2.8,
			4,
			{ glow = if s < 0 then "on" else "dusk", still = c(150, 66, 76), arch = true }
		)
		House.window(
			h,
			cf(s * 5, 14, 7),
			2.8,
			4,
			{ glow = if s > 0 then "on" else "dusk", shutter = c(150, 66, 76), box = c(110, 160, 200) }
		)
	end
	House.window(h, cf(0, 14, 7), 2.8, 4.4, { glow = "on", arch = true })
	b:lathe({ v2(1.7, 0), v2(1.7, 0.4), v2(1.2, 0.5), v2(0, 0.5) }, 18, cf(0, 23.6, 7.6) * ang(pi / 2, 0, 0), trim)
	h.lit:lathe({ v2(1.2, 0.5), v2(1.2, 0.6), v2(0, 0.6) }, 18, cf(0, 23.6, 7.6) * ang(pi / 2, 0, 0), WHITE)
	-- the horn, brass, looking at the road
	local brass = c(206, 146, 66)
	local path = Mesh.curve(
		{ v3(5, 18, -3), v3(5.4, 28, -3.4), v3(4.6, 34, -4), v3(3, 36.4, -1), v3(3, 35.6, 3.4), v3(3, 35, 7) },
		5
	)
	b:tube(path, function(t)
		return 0.85 + 4.2 * math.max(0, t - 0.55) ^ 2.2 / 0.45 ^ 2.2
	end, 20, brass)
	b:lathe(
		{ v2(4.8, 0), v2(5.3, 0.2), v2(4.8, 0.5) },
		20,
		CFrame.lookAt(v3(3, 35, 6.8), v3(3, 34.4, 12)) * ang(-pi / 2, 0, 0),
		tone(brass, 1.1)
	)
	h.lit:blob(v3(3, 3, 1), 1, cf(3, 35.2, 5.6), tone(WHITE, 0.5))
	h.smoke = v3(3, 36, 8)
	House.finish(h, 34, -0.014)
	return h
end

-- two thin ones that lean on each other
local function twins(): H
	local h = House.new(97, 19)
	local b = h.b
	local one, two = c(240, 158, 150), c(124, 178, 178)
	for i, wall in { one, two } do
		local x = if i == 1 then -4.6 else 4.6
		local from, q0, r, u = #b.p, #h.lit.p, #h.dusk.p, #h.hinges
		local tall = if i == 1 then 25 else 21
		b:box(v3(8.4, tall, 13), 0.14, cf(x, tall / 2, 0), wall)
		House.door(
			h,
			cf(x - 1.6, 0, 6.5),
			3,
			6.6,
			if i == 1 then c(80, 104, 150) else c(238, 180, 74),
			{ steps = 2, glass = i == 2 }
		)
		House.window(h, cf(x + 2.1, 4.8, 6.5), 1.9, 3.4, { glow = if i == 1 then "dusk" else "on" })
		for k = 1, if i == 1 then 2 else 1 do
			House.window(h, cf(x - 1.9, 5.4 + k * 7.4, 6.5), 2, 4, {
				glow = if (k + i) % 2 == 0 then "on" else "dusk",
				shutter = if i == 1 then c(80, 104, 150) else CREAM,
			})
			House.window(
				h,
				cf(x + 1.9, 5.4 + k * 7.4, 6.5),
				2,
				4,
				{ glow = "dusk", box = if k == 1 then c(250, 214, 110) else nil }
			)
		end
		local s = if i == 1 then -1 else 1
		for q = 0, 2 do
			House.window(
				h,
				side(s, 8.8, 5 + q * 7.2, if q % 2 == 0 then -2 else 2.4),
				2.4,
				3.6,
				{ glow = if q == 1 then "on" else "dusk", still = if i == 1 then c(80, 104, 150) else CREAM }
			)
		end
		House.roof(
			h,
			cf(x, tall, 0),
			5.8,
			15.4,
			if i == 1 then 10 else 12.6,
			if i == 1 then c(96, 90, 132) else c(200, 92, 70),
			wall,
			1.15,
			8
		)
		House.window(h, cf(x, tall + 2.6, 6.8), 1.8, 2.4, { glow = "on" })
		-- they lean towards each other
		local lean = if i == 1 then 0.03 else -0.035
		local function tip(p: Vector3): Vector3
			return p + v3(p.Y * lean * (0.5 + p.Y / 60) + (if i == 1 then -1.4 else 1.6), 0, 0)
		end
		Carve.warp(b, tip, from + 1)
		Carve.warp(h.lit, tip, q0 + 1)
		Carve.warp(h.dusk, tip, r + 1)
		for k = u + 1, #h.hinges do
			local g = h.hinges[k]
			g.at = g.at - g.at.Position + tip(g.at.Position)
		end
	end
	b:tube({ v3(-12.6, 0, 2), v3(-8.4, 13, 2) }, 0.45, 6, WOOD)
	House.chimney(h, v3(-3.6, 30, -2.5), 7, c(190, 108, 90), 2)
	House.finish(h, 34, 0)
	return h
end

-- who knits: the roof is a blanket, and the wool is still attached to it
local function wool(): H
	local h = House.new(103, 19)
	local b = h.b
	local wall = c(250, 236, 220)
	House.wall(b, 17, 14, 0, 10.4, 0, wall)
	House.door(h, cf(-4.6, 0, 7), 3.6, 6.8, c(170, 92, 138), { hood = c(238, 176, 74), glass = true })
	House.window(
		h,
		cf(3.6, 5.2, 7),
		5.4,
		4,
		{ glow = "on", shutter = c(170, 92, 138), box = c(240, 130, 150), bars = 2 }
	)
	-- squares sewn together, thick, hanging down over the walls
	local cloth = {
		c(222, 88, 74),
		c(250, 222, 168),
		c(104, 158, 164),
		c(240, 178, 70),
		c(170, 104, 148),
		c(150, 176, 94),
		c(246, 160, 130),
	}
	local nx, nz = 8, 10
	local function skin(u: number, t: number): Vector3
		-- u along the ridge, t from the eaves in front over the top to the back
		local z = cos(t * pi) * 10.6
		local y = 9.4 + sin(t * pi) ^ 0.8 * 11.6
		local drop = if t < 0.06 or t > 0.94 then -0.6 else 0
		return v3((u - 0.5) * 20.6, y + drop + sin(u * pi * 5 + t * 9) * 0.24, z)
	end
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local col = cloth[(i * 3 + k * 5 + (i * k) % 4) % 7 + 1]
			local ids: { { number } } = {}
			for q = 0, 4 do
				ids[q] = {}
				for w = 0, 4 do
					local u, t = (i + q / 4) / nx, (k + w / 4) / nz
					local puff = (sin(q / 4 * pi) * sin(w / 4 * pi)) ^ 0.5
					local p = skin(u, t)
					local n = v3(0, sin(t * pi), cos(t * pi)).Unit
					ids[q][w] = b:vert(
						p + n * puff * 0.7,
						tone(col, 0.66 + 0.42 * puff + (if (w + q) % 2 == 0 then 0.06 else 0))
					)
				end
			end
			for q = 0, 3 do
				for w = 0, 3 do
					Carve.face(
						b,
						ids[q][w],
						ids[q][w + 1],
						ids[q + 1][w + 1],
						ids[q + 1][w],
						skin((i + 0.5) / nx, (k + 0.5) / nz) - v3(0, 9, 0)
					)
				end
			end
		end
	end
	for _, s in { -1, 1 } do
		-- a thick crocheted hem at the ends, and the wall right up to the blanket: single threads looked like ribs with
		-- the sky behind them
		local hem = {}
		for i = 0, 26 do
			hem[i + 1] = skin(if s < 0 then 0 else 1, i / 26) + v3(0, -0.1, 0)
		end
		b:tube(hem, 0.62, 7, c(250, 240, 220))
		for i = 1, 25 do
			b:blob(Vector3.one * 1.15, 1, cf(hem[i + 1] + v3(s * 0.3, -0.34, 0)), c(252, 232, 206))
		end
		local x = s * 8.2
		for i = 0, 11 do
			local p, q = skin(0.5, i / 12), skin(0.5, (i + 1) / 12)
			Carve.face(
				b,
				b:vert(v3(x, 9.8, p.Z * 0.96), wall),
				b:vert(v3(x, 9.8, q.Z * 0.96), wall),
				b:vert(v3(x, math.max(9.8, q.Y + 0.1), q.Z * 0.96), wall),
				b:vert(v3(x, math.max(9.8, p.Y + 0.1), p.Z * 0.96), wall),
				v3(s, 0, 0)
			)
		end
		House.window(h, side(s, 8.5, 13.4, 0), 2.6, 3, { glow = if s < 0 then "on" else "dusk" })
	end
	-- the ball, as tall as a kid's father, and two needles
	local ball = c(222, 88, 74)
	b:blob(Vector3.one * 6.4, 2, cf(11.4, 3, 7), tone(ball, 0.8))
	for i = 0, 8 do
		local ring = {}
		for k = 0, 20 do
			ring[k + 1] = cf(11.4, 3, 7)
				* ang(i * 0.7, i * 1.1, i * 0.4)
				* v3(cos(k / 20 * pi * 2) * 3.2, sin(i) * 0.7, sin(k / 20 * pi * 2) * 3.2)
		end
		b:tube(ring, 0.36, 5, tone(ball, 0.92 + (i % 3) * 0.1))
	end
	for _, s in { -1, 1 } do
		b:tube({ v3(11.4 - s * 1.4, 1.6, 7), v3(11.4 + s * 3.4, 12, 6.4) }, 0.26, 7, c(240, 200, 130))
		b:blob(Vector3.one * 1, 1, cf(11.4 + s * 3.5, 12.4, 6.4), c(104, 158, 164))
	end
	b:tube(
		Mesh.curve({ v3(10.3, 9.4, 9.6), v3(10.8, 6, 10.4), v3(9.4, 0.5, 10.6), v3(11, 0.3, 11), v3(13.6, 2, 9.6) }, 6),
		0.26,
		5,
		ball
	)
	House.chimney(h, v3(-5.4, 17, -4), 8, c(196, 120, 100), 2)
	House.finish(h, 21, 0.01)
	return h
end

-- somebody climbed out of the window last night, with sheets tied together. The suitcase is still there
local function runaway(): H
	local h = House.new(109, 16)
	local b = h.b
	local wall, roof = c(170, 160, 206), c(70, 84, 124)
	House.wall(b, 14, 14, 0, 9.6, 0, wall)
	House.wall(b, 14.6, 14, 9.6, 18, 0.8, tone(wall, 1.05))
	House.wall(b, 15.2, 14, 18, 25, 1.6, tone(wall, 1.1))
	for i, y in { 9.6, 18 } do
		b:box(v3(15 + i * 0.4, 0.6, 0.8), 0.1, cf(0, y, 6.9 + i * 0.8), WOOD)
		for k = -2, 2 do
			b:box(v3(0.5, 0.6, 1), 0.08, cf(k * 3, y - 0.5, 6.8 + i * 0.8), WOOD)
		end
	end
	House.door(h, cf(3.4, 0, 7), 3.4, 7, c(236, 178, 76), { hood = roof, steps = 2 })
	House.window(h, cf(-3.2, 5, 7), 4, 3.8, { glow = "dusk", shutter = c(236, 226, 206), bars = 2 })
	House.window(h, cf(-3.6, 14, 7.8), 2.8, 4, { glow = "dusk", shutter = c(236, 226, 206) })
	House.window(h, cf(3.6, 14, 7.8), 2.8, 4, { glow = "dusk", shutter = c(236, 226, 206) })
	flanks(h, 7, { 5, 13.6, 21 }, c(236, 226, 206))
	House.roof(h, cf(0, 25, 0.8) * ang(0, pi / 2, 0), 9.6, 17.4, 9.4, roof, wall)
	-- the open window, still lit
	local at = cf(3.4, 21.8, 8.6)
	b:box(v3(3.6, 4.6, 0.4), 0.09, at, CREAM)
	House.card(h.lit, at * cf(0, 0, 0.24), 2.8, 3.8, tone(WHITE, 0.8), WHITE)
	House.card(b, at * cf(0, 0, 0.22), 2.8, 3.8, CREAM, CREAM)
	for _, s in { -1, 1 } do
		b:box(v3(1.4, 3.8, 0.2), 0.04, at * cf(s * 2.3, 0, 1) * ang(0, s * 1, 0), CREAM)
	end
	-- sheets with knots
	local cols = { c(250, 244, 230), c(240, 150, 150), c(250, 244, 230), c(140, 190, 200), c(250, 214, 120) }
	local p = v3(3.4, 20, 9.2)
	for i, col in cols do
		local q = p + v3(sin(i * 1.7) * 0.5, -3.5, 0.24)
		b:tube(Mesh.curve({ p, p:Lerp(q, 0.5) + v3(sin(i) * 0.4, 0, 0.3), q }, 4), function(t)
			return 0.32 + sin(t * pi) * 0.42
		end, 7, col)
		b:blob(Vector3.one * 1.05, 1, cf(q), tone(col, 0.86))
		p = q
	end
	b:box(v3(2.8, 1.9, 1), 0.2, cf(6.6, 1, 10) * ang(0, 0.3, 0), c(166, 98, 70))
	b:box(v3(0.4, 2, 1.1), 0.05, cf(6, 1, 10.1) * ang(0, 0.3, 0), CREAM)
	b:tube({ v3(6.2, 1.9, 10.1), v3(6.6, 2.4, 10), v3(7, 1.9, 9.9) }, 0.1, 4, IRON)
	House.chimney(h, v3(-4, 28, -3), 8, c(176, 104, 96), 2)
	House.finish(h, 34, 0.02)
	return h
end

-- the inn: wide, a gallery with flowers, a gate for carts, lanterns
local function inn(): H
	local h = House.new(127, 27)
	local b = h.b
	local wall, roof = c(252, 240, 216), c(176, 74, 60)
	House.wall(b, 24, 15, 0, 9.8, 0, c(204, 186, 172))
	for i = 0, 24 do
		b:box(
			v3(h.rng:NextNumber(1.2, 2.6), 0.9, 0.3),
			0.14,
			cf(h.rng:NextNumber(-11, 11), 0.8 + (i % 7) * 1.25, 7.5),
			tone(STONE, h.rng:NextNumber(0.84, 1.16))
		)
	end
	House.wall(b, 25, 15, 9.8, 18, 1, wall)
	House.timber(b, cf(0, 9.8, 8.5), 25, 8.2, c(130, 70, 60))
	-- the gate, warm light far inside
	House.door(h, cf(-7, 0, 7.5), 5.6, 6.2, c(124, 72, 60), { arch = true, frame = STONE })
	House.door(h, cf(2, 0, 7.5), 3.6, 6.8, c(72, 118, 102), { glass = true, steps = 2 })
	House.window(h, cf(7.6, 5, 7.5), 5.4, 4, { glow = "on", bars = 3, still = c(72, 118, 102) })
	for i = 0, 3 do
		House.window(
			h,
			cf(-9 + i * 6, 14.2, 8.5),
			2.6,
			4,
			{ glow = if i % 2 == 0 then "on" else "dusk", shutter = c(72, 118, 102) }
		)
	end
	flanks(h, 12.2, { 5, 14 }, c(72, 118, 102))
	-- the gallery
	b:box(v3(26, 0.5, 3.4), 0.1, cf(0, 10.2, 10), WOOD)
	b:box(v3(26, 0.4, 0.4), 0.08, cf(0, 13.2, 11.5), WOOD)
	for i = 0, 18 do
		b:box(v3(0.24, 3, 0.24), 0.03, cf(-12.8 + i * 1.42, 11.8, 11.5), if i % 9 == 0 then WOOD else c(166, 104, 78))
	end
	for i = 0, 3 do
		b:tube({ v3(-12 + i * 8, 7.4, 7.6), v3(-12 + i * 8, 10, 11) }, 0.3, 5, WOOD)
	end
	for i = 0, 22 do
		b:blob(
			v3(1.6, 1.1, 1.2),
			1,
			cf(-12.4 + i * 1.12, 13.3 + sin(i * 2.1) * 0.3, 11.9 + cos(i * 3.3) * 0.3),
			if i % 3 == 0 then c(112, 150, 72) elseif i % 3 == 1 then c(230, 80, 74) else c(248, 150, 150)
		)
	end
	House.lantern(h, cf(-3.2, 8, 7.6))
	House.lantern(h, cf(4.8, 8, 7.6))
	House.roof(h, cf(0, 18, 0.5) * ang(0, pi / 2, 0), 10.4, 28, 10, roof, wall, 1.4, 8)
	for _, x in { -7, 1, 9 } do
		b:box(v3(3.8, 4, 5), 0.1, cf(x, 21.4, 5), wall)
		House.window(h, cf(x, 21.6, 7.5), 2.2, 2.4, { glow = if x > 0 then "on" else "dusk" })
		for _, s in { -1, 1 } do
			b:box(v3(3.2, 0.36, 6), 0.08, cf(x + s * 1.2, 24.1, 5.2) * ang(0, 0, -s * 0.66), tone(roof, 1.08))
		end
	end
	for i = 0, 3 do
		b:lathe(
			{ v2(0.9, 0), v2(1.15, 1.2), v2(0.9, 2.4), v2(0, 2.4) },
			10,
			cf(11 - (i % 2) * 1.6, (i // 2) * 2.4, 10 - (i % 2) * 0.8),
			c(186, 118, 78)
		)
	end
	House.chimney(h, v3(-9, 23, -3), 9, c(190, 108, 90), 3)
	House.finish(h, 28, -0.008)
	return h
end

Street.ALL = { baker, birds, bees, horn, boat, twins, tree, runaway, glass, stars, wool, inn } :: { () -> H }

return Street
