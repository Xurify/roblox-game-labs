--!strict
--!native
--[[ SEA: a stone causeway through water so still that the stars lie in it. The water is a thin dark sheet; under it stands
the same world upside down: the lower half of the sky is painted as a mirror, and every island carries its own reflection.
The big quiet thing: a whale with stars on its back swims under the road and lifts its tail out on the other side. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Paint = require(Kit.Paint)
local Stones = require(Kit.Stones)
local Types = require(script.Parent.Types)

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp = math.pi, math.cos, math.sin, math.clamp

local WATER = -4.4
local WET = Color3.new(0.52, 0.6, 0.82) -- how much of a thing the water gives back
local STONE, MOSS = c(150, 158, 186), c(82, 122, 120)
local WOOD, LAMP = c(120, 84, 70), c(255, 196, 112)
local TILE = 24

local kit: { [string]: MeshPart } = {}

local function finish(name: string, b: Carve.Builder, o: Mesh.BuildOptions?, behind: number?)
	local part = b:build(o or { smooth = 40 })
	if part then
		part.Name = name
		part:SetAttribute("Behind", behind)
		kit[name] = part
	end
end

local ROAD = {
	{ -14.2, -7.5, c(52, 62, 92) },
	{ -12.2, WATER, c(74, 88, 118) },
	{ -11.3, -1.75, c(110, 122, 152) },
	{ -10.6, -1.5, STONE },
	{ -5, -1.44, STONE },
	{ 0, -1.4, c(166, 172, 196) },
	{ 5, -1.44, STONE },
	{ 10.6, -1.5, STONE },
	{ 11.3, -1.75, c(110, 122, 152) },
	{ 12.2, WATER, c(74, 88, 118) },
	{ 14.2, -7.5, c(52, 62, 92) },
}

local function tile(seed: number): Carve.Builder
	local rng = Random.new(seed)
	local b = Mesh.new()
	-- the bed between the stones
	b:box(v3(22.6, 1.4, TILE + 0.8), 0.1, cf(0, -2.36, 0), c(70, 78, 106))
	-- flagstones, laid by hand
	local z = -TILE / 2
	while z < TILE / 2 - 0.5 do
		local deep = math.min(rng:NextNumber(2.6, 4.2), TILE / 2 - z)
		if TILE / 2 - z - deep < 1.4 then
			deep = TILE / 2 - z
		end
		local x = -10.7
		while x < 10.6 do
			local wide = math.min(rng:NextNumber(2.4, 5), 10.7 - x)
			if 10.7 - x - wide < 1.3 then
				wide = 10.7 - x
			end
			local tone = rng:NextNumber(0.72, 1.1)
			local col =
				Color3.new(math.min(STONE.R * tone, 1), math.min(STONE.G * tone, 1), math.min(STONE.B * tone, 1))
			if rng:NextNumber() < 0.14 or math.abs(x + wide / 2) > 8 and rng:NextNumber() < 0.4 then
				col = col:Lerp(MOSS, 0.5)
			end
			b:box(
				v3(wide - 0.16, 0.5, deep - 0.16),
				0.12,
				cf(x + wide / 2, -1.76 + rng:NextNumber(-0.04, 0.05), z + deep / 2)
					* ang(rng:NextNumber(-0.008, 0.008), 0, rng:NextNumber(-0.008, 0.008)),
				col
			)
			x += wide
		end
		z += deep
	end
	-- the wall: big rounded blocks down to the water and, darker, below it
	for _, side in { -1, 1 } do
		local at = -TILE / 2
		while at < TILE / 2 do
			local long = math.min(rng:NextNumber(2.2, 4.4), TILE / 2 - at)
			if TILE / 2 - at - long < 1 then
				long = TILE / 2 - at
			end
			local tone = rng:NextNumber(0.62, 0.95)
			b:box(
				v3(1.7, 3.4, long - 0.1),
				0.4,
				cf(side * (11.5 + rng:NextNumber(-0.15, 0.2)), -3.1, at + long / 2) * ang(0, 0, side * 0.12),
				Color3.new(STONE.R * tone, STONE.G * tone, STONE.B * tone)
			)
			at += long
		end
		-- low kerb stones with gaps
		for i = 0, 3 do
			if rng:NextNumber() < 0.86 then
				b:box(
					v3(1, rng:NextNumber(0.8, 1.1), rng:NextNumber(3.6, 4.8)),
					0.26,
					cf(side * 10.7, -1.2, -TILE / 2 + 3 + i * 6)
						* ang(0, rng:NextNumber(-0.05, 0.05), rng:NextNumber(-0.05, 0.05)),
					c(176, 184, 208)
				)
			end
		end
	end
	b:shade({ low = 0.62, high = 1.04, under = 0.3, grain = 0.12, seed = seed })
	-- the wall again, upside down
	local w = Mesh.new()
	for _, side in { -1, 1 } do
		for i = 0, 5 do
			w:box(
				v3(1.7, 3, 3.9),
				0.4,
				cf(side * 11.5, WATER - 1.35, -10 + i * 4) * ang(0, 0, -side * 0.12),
				c(66, 80, 118)
			)
		end
	end
	b:add(w)
	return b
end

local function lampPost(): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	b:tube(
		Mesh.curve(
			{ v3(0, -5, 0), v3(0.15, 3, 0), v3(-0.1, 9, 0), v3(-0.6, 12.4, 0), v3(-2.2, 13.8, 0), v3(-3.6, 13.1, 0) },
			5
		),
		function(t)
			return 0.42 - t * 0.24
		end,
		9,
		WOOD
	)
	b:lathe({ v2(0.8, -1.7), v2(0.9, -1.2), v2(0.55, -0.7) }, 9, nil, c(92, 100, 128))
	b:tube({ v3(-3.6, 13.1, 0), v3(-3.6, 12.5, 0) }, 0.05, 5, c(60, 60, 80))
	b:lathe({ v2(0.85, 12), v2(0.5, 12.5), v2(0, 12.8) }, 10, cf(-3.6, 0, 0), c(60, 70, 104))
	b:lathe({ v2(0, 10.5), v2(0.5, 10.55), v2(0.62, 10.75) }, 10, cf(-3.6, 0, 0), c(60, 70, 104))
	g:lathe({ v2(0.35, 10.7), v2(0.62, 11), v2(0.62, 11.7), v2(0.4, 12.05) }, 10, cf(-3.6, 0, 0), Color3.new(1, 1, 1))
	b:shade({ low = 0.6, high = 1.05, grain = 0.12 })
	Carve.reflect(b, WATER, WET)
	Carve.reflect(g, WATER, Color3.new(0.55, 0.5, 0.5))
	return b, g
end

-- A mound with whatever stands on it. what: "tree", "house", "church", "arch", "bare"
local function island(what: string, seed: number): (Carve.Builder, Carve.Builder?)
	local rng = Random.new(seed)
	local b = Mesh.new()
	local g: Carve.Builder? = nil
	local rock = c(88, 104, 146)
	local grass = c(64, 110, 122)
	local wide = if what == "church" then 34 else rng:NextNumber(26, 40)
	if what ~= "arch" and what ~= "boat" then
		b:blob(v3(wide, 11, wide * 0.8), 3, cf(0, WATER - 1, 0), rock, Mesh.rough(0.14, 1.6, seed))
		b:paint(function(p, col)
			return if p.Y > WATER + 2.6 + math.noise(p.X * 0.2, p.Z * 0.2, seed) * 1.6 then grass else col
		end)
	end
	local function crooked(x: number, z: number, tall: number)
		local root = v3(x, WATER + 2, z)
		local pts = {
			root,
			root + v3(tall * 0.1, tall * 0.35, 0),
			root + v3(-tall * 0.06, tall * 0.7, tall * 0.05),
			root + v3(tall * 0.1, tall, 0),
		}
		b:tube(Mesh.curve(pts, 4), function(t)
			return tall * (0.055 - t * 0.04)
		end, 7, c(74, 66, 96))
		for i = 1, 7 do
			local t = i / 7
			local a = i * 2.4 + seed
			local r = tall * (0.34 - t * 0.12)
			local at = root
				+ v3(
					cos(a) * r * (if i == 7 then 0.1 else 1),
					tall * (0.62 + t * 0.42),
					sin(a) * r * (if i == 7 then 0.1 else 1)
				)
			b:blob(
				v3(1, 0.72, 1) * tall * (0.46 - t * 0.1),
				2,
				cf(at),
				c(58, 112, 132),
				Mesh.rough(0.16, 2.2, seed + i)
			)
			if i < 7 then
				b:tube({ root + v3(0, tall * 0.55, 0), at }, tall * 0.014, 5, c(74, 66, 96))
			end
		end
	end
	if what == "tree" then
		crooked(0, 0, rng:NextNumber(20, 30))
		crooked(wide * 0.26, 3, 11)
	elseif what == "house" then
		local y = WATER + 3
		local lit = Mesh.new()
		b:box(v3(9, 8, 8), 0.3, cf(0, y + 3.5, 0), c(196, 186, 196))
		-- roof: two boards that lean on each other
		b:loft({
			{ v3(-5.6, y + 7, 5), v3(5.6, y + 7, 5), v3(0.4, y + 14.5, 5) },
			{ v3(-5.6, y + 7, -5), v3(5.6, y + 7, -5), v3(-0.4, y + 14, -5) },
		}, c(186, 82, 74))
		b:box(v3(1.4, 5, 1.4), 0.15, cf(2.6, y + 12.5, 1), c(130, 104, 120))
		for _, q in { { -2.2, 3.6, 4.05, 1.7, 2.2 }, { 2.2, 3.6, 4.05, 1.7, 2.2 }, { 0, 9.4, 5.02, 1.4, 1.6 } } do
			lit:box(v3(q[4], q[5], 0.2), 0.05, cf(q[1], y + q[2], q[3]), Color3.new(1, 1, 1))
			lit:box(v3(q[4], q[5], 0.2), 0.05, cf(q[1], y + q[2], -q[3]), Color3.new(1, 1, 1))
		end
		for _, x in { -4.55, 4.55 } do
			lit:box(v3(0.2, 2.2, 1.7), 0.05, cf(x, y + 3.6, 0), Color3.new(1, 1, 1))
		end
		crooked(-wide * 0.3, 2, 14)
		-- a jetty towards the road
		for i = 0, 5 do
			b:box(v3(3, 0.3, 1.6), 0.08, cf(0, WATER + 1, 12 + i * 1.9), WOOD)
		end
		for i = 0, 2 do
			b:tube({ v3(1.4, WATER - 1, 13 + i * 4), v3(1.4, WATER + 2.2, 13 + i * 4) }, 0.2, 6, WOOD)
		end
		Carve.reflect(lit, WATER, Color3.new(0.6, 0.5, 0.45))
		g = lit
	elseif what == "church" then
		-- a tower that stands up to its windows in the water
		local lit = Mesh.new()
		local lean = ang(0.05, 0.4, -0.07)
		b:box(v3(11, 46, 11), 0.5, lean * cf(0, 14, 0), c(150, 154, 184))
		b:box(v3(12.4, 1.4, 12.4), 0.3, lean * cf(0, 30, 0), c(186, 188, 210))
		b:box(v3(12.8, 1.6, 12.8), 0.3, lean * cf(0, 37.4, 0), c(186, 188, 210))
		b:lathe({ v2(9.2, 38), v2(7, 41), v2(1.6, 60), v2(0, 66) }, 4, lean * ang(0, pi / 4, 0), c(74, 96, 140))
		b:blob(v3(2, 2, 2), 1, lean * cf(0, 66.6, 0), c(226, 180, 96))
		for i = 0, 3 do
			local side = lean * ang(0, i * pi / 2, 0)
			lit:extrude(
				Carve.rounded(-1.7, 1.7, -3, 2.6, 1.6, 4),
				0.3,
				0.05,
				side * cf(0, 34, 5.55),
				Color3.new(1, 1, 1)
			)
			b:box(v3(2.4, 4, 0.3), 0.1, side * cf(0, 18, 5.5), c(50, 58, 96))
		end
		Carve.reflect(lit, WATER, Color3.new(0.6, 0.5, 0.45))
		g = lit
	elseif what == "arch" then
		-- a broken bridge of three arches, far out
		for i = 0, 3 do
			local x = -48 + i * 32
			b:box(v3(8, 40, 10), 0.8, cf(x, WATER + 14, 0), c(116, 126, 164))
			if i < 3 and i ~= 1 then
				local path = {}
				for k = 0, 10 do
					local t = k / 10 * pi
					path[k + 1] = {
						p = v3(x + 16 - cos(t) * 13, WATER + 22 + sin(t) * 11, 0),
						u = v3(-cos(t), sin(t), 0),
						v = v3(0, 0, 1),
					}
				end
				Carve.sweep(b, path, Carve.bar(0, 4.2, -5, 5, 0.6), c(128, 138, 176))
				b:box(v3(33, 3.4, 11), 0.6, cf(x + 16, WATER + 37, 0), c(140, 150, 186))
			end
		end
	elseif what == "boat" then
		local lit = Mesh.new()
		local rings = {}
		for i = 0, 8 do
			local t = i / 8 * 2 - 1
			local w = (1 - math.abs(t) ^ 2.6) * 2.1 + 0.05
			rings[i + 1] = {
				v3(w, WATER + 1.5 + t * t * 1.1, -t * 6),
				v3(w * 0.6, WATER - 0.4 + t * t * 0.9, -t * 6),
				v3(-w * 0.6, WATER - 0.4 + t * t * 0.9, -t * 6),
				v3(-w, WATER + 1.5 + t * t * 1.1, -t * 6),
				v3(-w * 0.8, WATER + 0.9 + t * t * 0.8, -t * 6),
				v3(w * 0.8, WATER + 0.9 + t * t * 0.8, -t * 6),
			}
		end
		b:loft(rings, c(196, 92, 80))
		b:tube({ v3(0, WATER, -1), v3(0.4, WATER + 11, -1) }, 0.18, 6, WOOD)
		b:tube({ v3(0.4, WATER + 9.4, -1), v3(0.2, WATER + 9, 3.4) }, 0.09, 5, WOOD)
		lit:blob(v3(1.5, 1.7, 1.5), 1, cf(0.2, WATER + 7.8, 3.4), Color3.new(1, 1, 1))
		Carve.reflect(lit, WATER, Color3.new(0.6, 0.5, 0.45))
		g = lit
	else
		for _ = 1, 3 do
			b:blob(
				v3(8, 12, 8) * rng:NextNumber(0.6, 1.2),
				2,
				cf(rng:NextNumber(-9, 9), WATER + 3, rng:NextNumber(-7, 7)),
				rock,
				Mesh.rough(0.25, 1.4, seed + 3)
			)
		end
	end
	b:shade({ low = 0.5, high = 1.08, under = 0.3, grain = 0.1, tint = c(30, 40, 96), seed = seed })
	Carve.reflect(b, WATER, WET)
	return b, g
end

local function range(seed: number): Carve.Builder
	-- far hills: one long ragged sheet, standing and lying in the water
	local b = Mesh.new()
	local n = 40
	local top, foot = {}, {}
	for i = 0, n do
		local t = i / n
		local h = (0.5 + math.noise(t * 4.1, seed, 0.3) + math.noise(t * 11, seed, 4) * 0.35) * 110 * sin(t * pi) ^ 0.7
		top[i] = b:vert(v3((t - 0.5) * 900, WATER + math.max(h, 0), 0), c(66, 98, 170))
		foot[i] = b:vert(v3((t - 0.5) * 900, WATER, 0), c(100, 140, 208))
	end
	for i = 0, n - 1 do
		Carve.face(b, foot[i], foot[i + 1], top[i + 1], top[i], v3(0, 0, 1))
	end
	Carve.reflect(b, WATER, Color3.new(0.72, 0.78, 0.9))
	return b
end

-- ---------------------------------------------------------------- the whale
local WHALE = 210
local function whaleParts(): { [string]: Carve.Builder }
	local skin, belly = c(128, 170, 240), c(222, 238, 255)
	local function at(t: number): (number, number) -- width and height of the body at t 0 (snout) to 1 (tail)
		local w: number = math.sin(math.clamp(t * 1.02 + 0.02, 0, 1) ^ 0.55 * pi) ^ 0.72
		return w * 46 + 3, w * 38 + 3
	end
	local out: { [string]: Carve.Builder } = {}
	local cuts = { 0, 0.42, 0.6, 0.76, 0.9, 1 }
	for i = 1, 5 do
		local b = Mesh.new()
		local rings = {}
		local from, to = cuts[i], cuts[i + 1]
		local steps = if i == 1 then 16 else 5
		local pivot = from * WHALE
		for k = 0, steps do
			local t = from + (to - from) * k / steps
			if k == 0 and i > 1 then
				t -= 0.012 -- a little overlap hides the joint
			end
			local w, h = at(t)
			rings[k + 1] = Mesh.ring(cf(0, 0, t * WHALE - pivot) * ang(0, pi, 0), w, h, 22, 2.2)
		end
		b:loft(rings, skin)
		b:paint(function(p, col)
			local under = math.clamp((-p.Y - 3) / 9, 0, 1)
			local groove = if p.Y < -4 and i == 1 then 0.86 + 0.14 * math.sign(sin(p.X * 1.5)) else 1
			local mix = col:Lerp(belly, under)
			return Color3.new(mix.R * groove, mix.G * groove, mix.B * groove)
		end)
		if i == 1 then
			-- mouth line and a sleepy eye
			for _, side in { -1, 1 } do
				local line = {}
				for k = 0, 10 do
					local t = 0.02 + k / 10 * 0.2
					local w = at(t)
					line[k + 1] = v3(side * w * 0.485, -4.4 + sin(k / 10 * pi) * 2.4 + k * 0.1, t * WHALE)
				end
				b:tube(line, 0.55, 6, c(34, 48, 110))
				local w = at(0.25)
				b:blob(v3(3.4, 4.6, 4.6), 2, cf(side * w * 0.47, 0.5, 0.25 * WHALE), c(24, 30, 66))
				b:blob(v3(1.4, 1.5, 1.5), 1, cf(side * w * 0.505, 1.4, 0.25 * WHALE - 0.9), Color3.new(1, 1, 1))
				b:blob(v3(3.8, 2.4, 6), 2, cf(side * w * 0.475, 2.7, 0.25 * WHALE) * ang(0, 0, 0), skin)
			end
		end
		b:shade({ low = 0.75, high = 1.1, under = 0.05, grain = 0.1 })
		out["body" .. i] = b
		-- stars on its back: they glow through the water
		local g = Mesh.new()
		local rng = Random.new(40 + i)
		for _ = 1, if i == 1 then 46 else 12 do
			local t = rng:NextNumber(from + 0.02, to)
			local a = rng:NextNumber(0.12, 0.88) * pi
			local w, h = at(t)
			local p = v3(cos(a) * w * 0.5, sin(a) * h * 0.5, t * WHALE - pivot)
			local size = rng:NextNumber(0.7, 2.3)
			g:blob(Vector3.one * size, 1, cf(p), Color3.new(1, 1, 1))
		end
		out["stars" .. i] = g
	end
	local fin = Mesh.new()
	local rings = {}
	for i = 0, 8 do
		local t = i / 8
		local wide = 13 * (1 - t * 0.55) * (if i == 8 then 0.3 else 1)
		rings[i + 1] = Mesh.ring(
			cf(t * 44, -t * t * 7, t * t * 16) * ang(0, -pi / 2, 0) * ang(0, 0, 0),
			wide,
			2.6 * (1 - t * 0.7),
			12
		)
	end
	fin:loft(rings, skin)
	fin:shade({ low = 0.8, high = 1.1 })
	out.fin = fin
	local fluke = Mesh.new()
	for _, side in { -1, 1 } do
		local r = {}
		for i = 0, 10 do
			local t = i / 10
			local wide = (13 * (1 - t) ^ 0.7 + 1.4) * (1 + sin(t * pi) * 0.35)
			r[i + 1] = Mesh.ring(
				cf(side * t * 31, sin(t * pi) * 1.4, 4 + t ^ 1.4 * 17) * ang(0, -side * (pi / 2 - 0.2), 0),
				wide,
				2.6 * (1 - t * 0.75),
				12
			)
		end
		fluke:loft(r, skin)
	end
	fluke:shade({ low = 0.85, high = 1.1 })
	out.fluke = fluke
	return out
end

-- Fine lines on the water, painted once.
local lines: Content? = nil
local glints: Content? = nil
local slabs: Content? = nil -- the causeway at the fork is painted, not laid stone by stone
local function paintWater(): Content?
	local n = 256
	local tau = pi * 2
	return Paint.image(n, n, function(px: number, py: number)
		-- fine broken lines, drawn so that the picture tiles
		local x, y = px / n * tau, py / n * tau
		local w = sin(y * 11 + sin(x * 2 + 1) * 1.6 + sin(x * 3 + y * 2) * 0.9) * 0.5
			+ sin(y * 17 + sin(x * 3 + 2) * 1.8) * 0.5
		local gap = sin(x * 2 + sin(y * 3) * 1.4) * 0.5 + sin(x * 5 + y * 4) * 0.4
		local a = math.clamp((w - 0.62) * 3, 0, 1) * math.clamp(gap + 0.1, 0, 1)
		return 0.72, 0.82, 1, a * 0.36
	end)
end

local function paintStars(): Content?
	local n = 512
	local rng = Random.new(5)
	local dots: { [number]: { { number } } } = {}
	for _ = 1, 150 do
		local q = {
			rng:NextNumber(6, n - 6),
			rng:NextNumber(6, n - 6),
			rng:NextNumber(0.8, 1.9) ^ 1.4,
			rng:NextNumber(0.5, 1),
		}
		for row = math.floor((q[2] - 6) / 16), math.floor((q[2] + 6) / 16) do
			dots[row] = dots[row] or {}
			table.insert(dots[row], q)
		end
	end
	return Paint.image(n, n, function(px: number, py: number)
		local a = 0
		for _, q in dots[py // 16] or {} do
			local dx, dy = px - q[1], py - q[2]
			local d = dx * dx + dy * dy
			if d < 36 then
				a = math.max(a, math.exp(-d / (q[3] * q[3])) * q[4])
			end
		end
		return 0.86, 0.93, 1, a
	end)
end

local land: Types.Land = {
	name = "SEA",
	sky = {
		zenith = c(7, 10, 44),
		mid = c(22, 40, 116),
		horizon = c(84, 128, 204),
		ground = c(20, 30, 80),
		stars = 2600,
		milky = 1,
		milkyColor = c(150, 150, 255),
		glowAt = v3(-0.62, 0, -1),
		glow = c(150, 178, 240),
		mirror = true,
		seed = 11,
	},
	light = {
		clock = 15,
		latitude = -25,
		moon = 1.7,
		moonColor = c(120, 156, 255),
		ambient = c(66, 64, 96),
		outdoor = c(76, 92, 160),
		exposure = 0.2,
		density = 0.2,
		haze = 0.4,
		air = c(88, 126, 208),
		decay = c(60, 84, 170),
		mist = c(120, 146, 214),
		shine = 1,
		contrast = 0.1,
		saturation = 0.1,
	},
	moon = { dir = v3(-0.62, 0.3, -1), size = 300, water = true },
	road = ROAD,
	post = WOOD,
	dress = function()
		return slabs
	end,
	deep = -7,
	weather = { kind = "mist", rate = 0.6, color = c(150, 176, 240) },
	load = function()
		local jobs: { () -> () } = {}
		table.insert(jobs, function()
			lines = paintWater()
			glints = paintStars()
			slabs = Stones.paint(4, 4, 0.42, 0.98)
		end)
		for i = 1, 3 do
			table.insert(jobs, function()
				finish("road" .. i, tile(i * 5), { smooth = 30 })
			end)
		end
		table.insert(jobs, function()
			local b, g = lampPost()
			finish("post", b)
			finish("glass", g, { material = Enum.Material.Neon, color = Types.AMBER })
		end)
		for i, what in { "tree", "house", "church", "arch", "bare", "boat", "tree" } do
			table.insert(jobs, function()
				local name = if i == 7 then "tree2" else what
				local b, g = island(what, i * 3 + 2)
				finish(name, b, { smooth = 40 }, 500)
				if g then
					finish(name .. "Lit", g, { material = Enum.Material.Neon, color = Types.AMBER }, 500)
				end
			end)
		end
		for i = 1, 2 do
			table.insert(jobs, function()
				finish("range" .. i, range(i * 3.7), { smooth = 80 }, 900)
			end)
		end
		Types.all(jobs)
	end,
	layers = {
		{
			every = TILE,
			ahead = 760,
			behind = 330,
			slot = function(t)
				t.put(
					kit["road" .. t.rng:NextInteger(1, 3)],
					ang(0, if t.i % 2 == 0 then 0 else pi, 0),
					nil,
					nil,
					{ ground = true }
				)
			end,
		},
		{
			every = 132,
			ahead = 760,
			behind = 330,
			slot = function(t)
				local side = if t.i % 2 == 0 then -1 else 1
				local at = cf(side * 12.2, -1.2, 0) * ang(0, if side < 0 then pi else 0, 0)
				local o: Types.Options = { lamp = v3(-3.6, 11, 0), lampColor = LAMP }
				if t.put(kit.post, at, nil, nil, o) then
					t.put(kit.glass, at)
				end
			end,
		},
		{
			every = 170,
			ahead = 1300,
			behind = 420,
			slot = function(t)
				local names = { "tree", "house", "bare", "boat", "tree2", "church", "house", "boat" }
				local name = names[(t.i * 5 + t.rng:NextInteger(0, 1)) % #names + 1]
				local side = if t.i % 2 == 0 then -1 else 1
				local far = if name == "boat"
					then t.rng:NextNumber(46, 120)
					elseif name == "church" then t.rng:NextNumber(170, 260)
					else t.rng:NextNumber(85, 280)
				local at = cf(side * far, 0, t.rng:NextNumber(-40, 40))
					* ang(0, t.rng:NextNumber(-0.6, 0.6) + (if side < 0 then pi / 2 else -pi / 2), 0)
				local scale = if name == "boat" then 1 else 1
				local o: Types.Options = { wide = 26 }
				if t.put(kit[name], at, scale, nil, o) and kit[name .. "Lit"] then
					t.put(kit[name .. "Lit"], at, scale, nil, o)
				end
			end,
		},
		{
			every = 620,
			ahead = 1900,
			behind = 500,
			slot = function(t)
				local side = if t.i % 2 == 0 then -1 else 1
				t.put(
					kit.arch,
					cf(side * t.rng:NextNumber(420, 620), 0, 0) * ang(0, side * -1.1, 0),
					1.6,
					nil,
					{ wide = 90 }
				)
			end,
		},
		{
			every = 700,
			far = true,
			ahead = 2300,
			behind = 700,
			slot = function(t)
				for _, side in { -1, 1 } do
					t.put(
						kit["range" .. t.rng:NextInteger(1, 2)],
						cf(side * t.rng:NextNumber(1050, 1300), 0, 0) * ang(0, side * -(pi / 2 - 0.25), 0),
						t.rng:NextNumber(0.8, 1.3),
						nil,
						{ ground = true }
					)
				end
			end,
		},
	},
	statics = function()
		local folder = Instance.new("Folder")
		folder.Name = "Water"
		local sheet = Carve.part(folder, v3(2048, 0.1, 2048), cf(0, WATER, 0), c(34, 66, 140), "sweet")
		-- the engine leaves the lower half of a sky dark, so the water gives the upper half back by itself
		sheet.Transparency = 0.22
		sheet.Reflectance = 0.9
		sheet.CastShadow = false
		sheet.Name = "Sheet"
		local ripples = Carve.tiles(sheet, Enum.NormalId.Top, lines, 150)
		-- stars in the water: they do not travel with the road, just like the real ones
		local stars = Carve.tiles(sheet, Enum.NormalId.Top, glints, 190)
		return {
			folder = folder,
			step = function(_: CFrame, d: number, _: number, time: number)
				if ripples then
					ripples.OffsetStudsV = (-d + sin(time * 0.2) * 2) % 150
					ripples.OffsetStudsU = (time * 0.7) % 150
				end
				if stars then
					stars.Transparency = 0.12 + sin(time * 2.1) * 0.08
				end
			end,
		}
	end,
	moment = {
		at = 0.52,
		before = 620,
		after = 420,
		build = function()
			local model = Instance.new("Model")
			model.Name = "Whale"
			local parts: { [string]: MeshPart } = {}
			local jobs = {}
			for name, b in whaleParts() do
				table.insert(jobs, function()
					local star = string.sub(name, 1, 5) == "stars"
					local p = b:build({
						smooth = 70,
						name = name,
						material = if star then Enum.Material.Neon else nil,
						color = if star then c(150, 176, 206) else nil,
					})
					if p then
						p.CastShadow = not star
						p.Parent = model
						parts[name] = p
					end
				end)
			end
			Types.all(jobs)
			if parts.fin then
				local other = parts.fin:Clone()
				other.Parent = model
				parts.fin2 = other
			end
			-- water that runs off the tail, and rings where it comes through
			local drip = Carve.part(model, v3(46, 1, 6), cf(0, 0, 0), Color3.new(1, 1, 1))
			drip.Transparency = 1
			local e = Instance.new("ParticleEmitter")
			e.Rate = 0
			e.Lifetime = NumberRange.new(1.2, 2)
			e.Speed = NumberRange.new(0, 2)
			e.Acceleration = v3(0, -26, 0)
			e.EmissionDirection = Enum.NormalId.Bottom
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0.3) })
			e.Transparency = NumberSequence.new(0.35, 1)
			e.LightEmission = 0.5
			e.Color = ColorSequence.new(c(190, 220, 255))
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Parent = drip
			local foam = Mesh.new()
			local ring = {}
			for i = 0, 40 do
				local a = i / 40 * pi * 2
				ring[i + 1] = v3(cos(a), 0, sin(a))
			end
			for k = 1, 3 do
				local pts = {}
				for i, p in ring do
					pts[i] = p * (0.55 + k * 0.17) * (1 + math.noise(i * 0.5, k, 1) * 0.03)
				end
				foam:tube(pts, 0.008, 4, Color3.new(1, 1, 1))
			end
			local rings = foam:build({ name = "Rings", of = "sweet" })
			if rings then
				rings.Transparency = 0.4
				rings.Color = c(170, 204, 255)
				rings.CastShadow = false
				rings.Parent = model
			end
			return { model = model, parts = parts, drip = drip, emitter = e, rings = rings }
		end,
		step = function(big, p, at, time)
			-- its way: how far to the side, how deep, and how far behind (+) or ahead (-) of the bus at that moment. It comes
			-- up on the left, swims along, dives under the road in front of the bus and lifts its tail out on the right
			local ways: { { any } } = {
				{ -0.2, v3(-560, -40, -20) },
				{ 0, v3(-400, -30, -60) },
				{ 0.15, v3(-250, -16, -80) },
				{ 0.3, v3(-150, -5, -70) },
				{ 0.42, v3(-108, -3, -60) },
				{ 0.54, v3(-66, -14, -90) },
				{ 0.64, v3(4, -35, -130) },
				{ 0.76, v3(80, -28, -150) },
				{ 0.88, v3(130, -18, -140) },
				{ 1, v3(170, -24, -100) },
				{ 1.2, v3(230, -60, 60) },
			}
			local function way(u: number): Vector3
				local i = 2
				while i < #ways - 2 and u >= ways[i + 1][1] do
					i += 1
				end
				local from, to = ways[i][1] :: number, ways[i + 1][1] :: number
				local k = clamp((u - from) / (to - from), -1, 1)
				local p0, p1, p2, p3 =
					ways[i - 1][2] :: Vector3,
					ways[i][2] :: Vector3,
					ways[i + 1][2] :: Vector3,
					ways[i + 2][2] :: Vector3
				local q = 0.5
					* (
						2 * p1
						+ (p2 - p0) * k
						+ (2 * p0 - 5 * p1 + 4 * p2 - p3) * k * k
						+ (3 * p1 - p0 - 3 * p2 + p3) * k * k * k
					)
				return q - v3(0, 0, u * 1040 - 620)
			end
			local parts = big.parts :: { [string]: MeshPart }
			local head = p + 0.08
			local cuts = { 0, 0.42, 0.6, 0.76, 0.9, 1 }
			-- near the end the tail comes up out of the water
			local up = clamp((p - 0.74) / 0.1, 0, 1) * clamp((1 - p) / 0.05, 0, 1)
			up = up * up * (3 - 2 * up)
			-- the body is a chain: every joint lies one body part behind the last one, along the way the head took
			local spine: { Vector3 } = {}
			local u = head
			local last = way(u)
			spine[1] = at * (last + v3(0, up * -14, 0))
			for i = 2, 6 do
				local long = (cuts[i] - cuts[i - 1]) * WHALE
				local q = last
				for _ = 1, 60 do
					u -= 0.004
					q = way(u)
					if (q - last).Magnitude >= long then
						break
					end
				end
				last = q
				local beat = sin(time * 1.5 - i * 0.7) * (i - 1) * 1.1 * (1 - up)
				local want = at * (q + v3(0, beat + up * ({ -14, -8, 0, 14, 34, 54 })[i], 0))
				local before = spine[i - 1]
				spine[i] = before + (want - before).Unit * long
			end
			for i = 1, 5 do
				local from, to = spine[i], spine[i + 1]
				if (to - from).Magnitude > 0.1 then
					local pose = CFrame.lookAt(from, from - (to - from))
					for _, name in { "body" .. i, "stars" .. i } do
						local part = parts[name]
						if part then
							part.CFrame = pose * cf(part:GetAttribute("Offset") :: Vector3)
						end
					end
					if i == 1 then
						for k, name in { "fin", "fin2" } do
							local part = parts[name]
							if part then
								local flip = if k == 1 then CFrame.identity else ang(0, 0, pi)
								local hinge = pose
									* cf(if k == 1 then 17 else -17, -8, 72)
									* ang(0, 0, (if k == 1 then -1 else 1) * (0.25 + sin(time * 0.9) * 0.2))
								part.CFrame = hinge * flip * cf(part:GetAttribute("Offset") :: Vector3)
							end
						end
					elseif i == 5 then
						local fluke = parts.fluke :: MeshPart
						local tail = CFrame.lookAt(to, to - (to - from))
							* ang(-sin(time * 1.5 - 4) * 0.3 * (1 - up) + up * 0.55, 0, 0)
						fluke.CFrame = tail * cf(fluke:GetAttribute("Offset") :: Vector3)
						big.drip.CFrame = CFrame.new(to)
						big.emitter.Rate = if up > 0.3 then 90 else 0
						if big.rings then
							-- foam where the back breaks the water, later round the tail
							local beat = (time * 0.35) % 1
							local back = (spine[1] + spine[2]) / 2
							local out = clamp((back.Y + 13) / 8, 0, 1) * 0.5
							local tailed = up > 0.02
							local size = if tailed then 20 + beat * 60 else 30 + beat * 16
							local along = spine[1] - spine[2]
							local mid = if tailed then spine[4] else back
							big.rings.Size = v3(size * 2, 0.6, size * (if tailed then 2 else 5))
							big.rings.CFrame = cf(mid.X, WATER + 0.3, mid.Z) * ang(0, math.atan2(-along.X, -along.Z), 0)
							big.rings.Transparency = 1 - math.max(up * 0.5, out) * sin(beat * pi)
						end
					end
				end
			end
		end,
	},
}

return land
