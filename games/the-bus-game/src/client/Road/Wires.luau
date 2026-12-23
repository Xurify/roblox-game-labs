--!strict
--!native
--[[ WIRES: fields without an end, sewn together like a quilt, and one line of crooked poles that goes along with the bus.
Birds sit on the wires and fly up. Far off a storm flashes without a sound. The big quiet thing: a beast as tall as a
church tower, with straw on its back, that wades through the corn beside the road and turns its head. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Paint = require(Kit.Paint)
local Types = require(script.Parent.Types)

local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp = math.pi, math.cos, math.sin, math.clamp
local WHITE = Color3.new(1, 1, 1)

local GROUND = -1.95
local EARTH, GRASS = c(176, 134, 98), c(136, 146, 84)
local WOOD, STRAW = c(128, 92, 76), c(255, 200, 98)
local LAMP = c(255, 190, 104)
local TILE = 24
local GAP = 62 -- from pole to pole
local HIDDEN = cf(0, -9000, 0)

local kit: { [string]: MeshPart } = {}

local function finish(name: string, b: Carve.Builder, o: Mesh.BuildOptions?, behind: number?)
	local part = b:build(o or { smooth = 40 })
	if part then
		part.Name = name
		part:SetAttribute("Behind", behind)
		kit[name] = part
	end
end
local function tone(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end

local ROAD = {
	{ -16, GROUND - 0.1, GRASS },
	{ -12.6, -1.55, GRASS },
	{ -11, -1.4, tone(EARTH, 0.86) },
	{ -7.4, -1.42, EARTH },
	{ -5, -1.5, c(206, 166, 124) },
	{ -2.6, -1.42, EARTH },
	{ 0, -1.34, c(150, 140, 84) },
	{ 2.6, -1.42, EARTH },
	{ 5, -1.5, c(206, 166, 124) },
	{ 7.4, -1.42, EARTH },
	{ 11, -1.4, tone(EARTH, 0.86) },
	{ 12.6, -1.55, GRASS },
	{ 16, GROUND - 0.1, GRASS },
}

local function tile(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	local poses = {}
	for i = 0, 6 do
		poses[i + 1] = cf(0, 0, (i / 6 - 0.5) * TILE)
	end
	Carve.ribbon(b, poses, ROAD, 0.1)
	-- pebbles and tufts, more in the middle and at the edges
	for _ = 1, 16 do
		local x = rng:NextNumber(-11, 11)
		b:blob(
			v3(rng:NextNumber(0.3, 0.8), 0.3, rng:NextNumber(0.3, 0.7)),
			1,
			cf(x, -1.42, rng:NextNumber(-11, 11)),
			tone(c(196, 172, 150), rng:NextNumber(0.7, 1))
		)
	end
	for i = 1, 46 do
		local mid = i % 3 == 0
		local x = if mid then rng:NextNumber(-1, 1) else (if i % 2 == 0 then 1 else -1) * rng:NextNumber(11.2, 14.5)
		local z = rng:NextNumber(-11.6, 11.6)
		local col = tone(if mid then c(168, 164, 92) else c(150, 158, 88), rng:NextNumber(0.75, 1.15))
		for k = 1, 3 do
			local a = rng:NextNumber(0, 6)
			local h = rng:NextNumber(0.5, 1.1) * (if mid then 0.6 else 1.2)
			local p = v3(x, -1.6, z)
			local side = v3(cos(a), 0, sin(a)) * 0.12
			local tip = p + v3(cos(a + k) * 0.35, h, sin(a + k) * 0.35)
			for _, f in { 1, -1 } do
				Carve.tri(
					b,
					b:vert(p - side, tone(col, 0.6)),
					b:vert(p + side, tone(col, 0.6)),
					b:vert(tip, col),
					v3(-side.Z, 0.2, side.X) * f
				)
			end
		end
	end
	return b
end

-- A row of corn, as long as the gap to the next row.
local function wheat(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 1, 74 do
		local p = v3(rng:NextNumber(-2.6, 2.6), 0, (i / 74 - 0.5) * 11 + rng:NextNumber(-0.4, 0.4))
		local h = rng:NextNumber(3, 4.6)
		local bow = v3(rng:NextNumber(-0.7, 0.7), 0, rng:NextNumber(-0.7, 0.7))
		local a = rng:NextNumber(0, 6)
		local side = v3(cos(a), 0, sin(a))
		local col = tone(STRAW, rng:NextNumber(0.7, 1.1))
		local low = tone(c(150, 128, 70), rng:NextNumber(0.4, 0.55))
		local mid, top = p + bow * 0.4 + v3(0, h * 0.7, 0), p + bow + v3(0, h, 0)
		for _, f in { 1, -1 } do
			local out = v3(-side.Z, 0.1, side.X) * f
			Carve.face(
				b,
				b:vert(p - side * 0.09, low),
				b:vert(p + side * 0.09, low),
				b:vert(mid + side * 0.07, col),
				b:vert(mid - side * 0.07, col),
				out
			)
			-- the ear
			Carve.face(
				b,
				b:vert(mid - bow * 0.02, col),
				b:vert(mid:Lerp(top, 0.5) + side * 0.24, tone(col, 1.1)),
				b:vert(top + bow * 0.2, tone(col, 1.2)),
				b:vert(mid:Lerp(top, 0.5) - side * 0.24, tone(col, 1.1)),
				out
			)
		end
	end
	return b
end

local POLE = 21
local function pole(seed: number, lamp: boolean): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	b:tube(Mesh.curve({ v3(0, -2, 0), v3(0.2, 6, 0.1), v3(-0.15, 14, 0), v3(0, POLE + 2, 0) }, 3), function(t)
		return 0.55 - t * 0.2
	end, 8, WOOD)
	for i, y in { POLE, POLE - 2.4 } do
		local w = if i == 1 then 3.4 else 2.4
		b:box(v3(w * 2, 0.4, 0.4), 0.08, cf(0, y, 0.3) * ang(0, 0, if seed == 1 then 0.03 else -0.04), WOOD)
		for _, x in { -w + 0.4, w - 0.4 } do
			b:lathe(
				{ v2(0.12, 0), v2(0.26, 0.2), v2(0.18, 0.4), v2(0.24, 0.6), v2(0, 0.75) },
				8,
				cf(x, y + 0.2, 0.3),
				c(196, 222, 214)
			)
		end
	end
	b:tube({ v3(0, POLE - 5, 0), v3(2.4, POLE - 2.4, 0.3) }, 0.1, 5, WOOD)
	-- pegs to climb
	for i = 1, 6 do
		b:tube({ v3(-0.7, 3 + i * 2, 0), v3(0.7, 3 + i * 2, 0) }, 0.07, 5, c(90, 84, 100))
	end
	b:lathe({ v2(1, -1.9), v2(0.8, -1.2), v2(0.4, -0.9) }, 8, nil, c(120, 126, 84))
	if lamp then
		b:tube(Mesh.curve({ v3(0, 12, 0), v3(2, 14, 0), v3(4, 13.2, 0) }, 5), 0.12, 6, c(80, 74, 92))
		b:lathe({ v2(1.5, 11.6), v2(1.1, 12.3), v2(0.3, 12.8), v2(0, 13.3) }, 12, cf(4, 0, 0), c(70, 110, 108))
		g:blob(v3(1.3, 1.5, 1.3), 2, cf(4, 11.7, 0), WHITE)
	end
	b:shade({ low = 0.62, high = 1.06, grain = 0.12, seed = seed })
	return b, g
end

local function wires(): Carve.Builder
	-- four wires from pole to pole, along -Z
	local b = Mesh.new()
	for i, y in { POLE, POLE, POLE - 2.4, POLE - 2.4 } do
		local x = (if i <= 2 then 3 else 2) * (if i % 2 == 0 then 1 else -1)
		local pts = {}
		for k = 0, 12 do
			local t = k / 12
			pts[k + 1] = v3(x, y + 0.85 - sin(t * pi) * (2.1 + i * 0.12), 0.3 - t * GAP)
		end
		b:tube(pts, 0.075, 4, c(44, 40, 62))
	end
	return b
end

local function bird(): (Carve.Builder, Carve.Builder)
	local b, w = Mesh.new(), Mesh.new()
	local col = c(52, 50, 84)
	b:blob(v3(0.8, 0.85, 1.4), 2, cf(0, 0.45, 0), col)
	b:blob(v3(0.62, 0.62, 0.62), 2, cf(0, 1, -0.55), col)
	b:lathe({ v2(0.12, 0), v2(0, 0.4) }, 6, cf(0, 0.98, -0.82) * ang(-pi / 2, 0, 0), c(240, 172, 80))
	b:box(v3(0.4, 0.08, 1), 0.03, cf(0, 0.35, 1) * ang(0.2, 0, 0), tone(col, 0.8))
	b:blob(v3(0.55, 0.5, 0.8), 1, cf(0, 0.34, -0.22), c(210, 196, 190))
	for _, s in { -1, 1 } do
		b:blob(Vector3.one * 0.13, 1, cf(s * 0.24, 1.08, -0.76), WHITE)
	end
	for _, f in { 0.03, -0.03 } do
		local a, d, e = v3(0, f, -0.5), v3(2.1, f + 0.1, 0.3), v3(0, f, 0.6)
		Carve.tri(w, w:vert(a, col), w:vert(d, tone(col, 1.4)), w:vert(e, tone(col, 0.8)), v3(0, f, 0))
	end
	return b, w
end

local function shed(): (Carve.Builder, Carve.Builder)
	local b, g = Mesh.new(), Mesh.new()
	local w, d, tall = 22, 30, 13
	local red = c(176, 74, 58)
	-- boards, one by one
	for _, s in { -1, 1 } do
		for i = 0, 14 do
			b:box(v3(0.5, tall, 1.9), 0.08, cf(s * w / 2, tall / 2, -14 + i * 2), tone(red, 0.82 + (i * 7 % 5) * 0.07))
		end
	end
	local roof = {
		v2(-w / 2 - 1.4, tall - 0.6),
		v2(-w * 0.32, tall + 6),
		v2(0, tall + 9.4),
		v2(w * 0.32, tall + 6),
		v2(w / 2 + 1.4, tall - 0.6),
	}
	for _, s in { -1, 1 } do
		for i = 0, 11 do
			local x = -w / 2 + 0.95 + i * 1.83
			local t = math.abs(x) / (w / 2)
			local h = if t > 0.64 then tall + 6 * (1 - t) / 0.36 else tall + 6 + 3.4 * (1 - t / 0.64)
			b:box(v3(1.75, h, 0.5), 0.08, cf(x, h / 2, s * d / 2), tone(red, 0.8 + (i * 5 % 4) * 0.08))
		end
		-- white frame around a big door
		b:box(v3(9.4, 0.8, 0.4), 0.08, cf(0, 10.4, s * (d / 2 + 0.3)), c(232, 218, 200))
		b:tube({ v3(-4.2, 0.4, s * (d / 2 + 0.4)), v3(4.2, 10, s * (d / 2 + 0.4)) }, 0.35, 4, c(232, 218, 200))
		b:tube({ v3(4.2, 0.4, s * (d / 2 + 0.4)), v3(-4.2, 10, s * (d / 2 + 0.4)) }, 0.35, 4, c(232, 218, 200))
		for _, x in { -4.5, 4.5 } do
			b:box(v3(0.8, 10.6, 0.4), 0.08, cf(x, 5.3, s * (d / 2 + 0.3)), c(232, 218, 200))
		end
		g:box(v3(3, 3, 0.3), 0.05, cf(0, 15.4, s * (d / 2 + 0.25)), WHITE)
		b:box(v3(0.3, 3, 0.4), 0.05, cf(0, 15.4, s * (d / 2 + 0.35)), c(232, 218, 200))
		b:box(v3(3, 0.3, 0.4), 0.05, cf(0, 15.4, s * (d / 2 + 0.35)), c(232, 218, 200))
	end
	for i = 1, 4 do
		local p, q = roof[i], roof[i + 1]
		local mid = (p + q) / 2
		local along = q - p
		b:box(
			v3(along.Magnitude + 0.6, 0.6, d + 3),
			0.12,
			cf(mid.X, mid.Y + 0.4, 0) * ang(0, 0, math.atan2(along.Y, along.X)),
			tone(c(86, 90, 120), if i % 2 == 0 then 1 else 0.86)
		)
	end
	Carve.warp(b, function(p)
		return p + v3(p.Y * 0.05, -math.abs(p.Z) * 0.02 * clamp(p.Y / 14, 0, 1), 0)
	end)
	Carve.warp(g, function(p)
		return p + v3(p.Y * 0.05, 0, 0)
	end)
	b:shade({ low = 0.55, high = 1.05, grain = 0.08 })
	return b, g
end

local function mill(): (Carve.Builder, Carve.Builder, Carve.Builder)
	local b, g, s = Mesh.new(), Mesh.new(), Mesh.new()
	b:blob(v3(60, 12, 60), 3, cf(0, -1, 0), c(130, 142, 86), Mesh.rough(0.08, 1.4, 3))
	b:lathe(
		{ v2(9.5, 3), v2(8.2, 14), v2(6.4, 27), v2(5.9, 30) },
		10,
		nil,
		{ c(222, 206, 186), c(236, 222, 200), c(236, 222, 200) }
	)
	b:lathe({ v2(7.6, 29.4), v2(7.6, 30.6), v2(7, 30.8) }, 10, nil, WOOD)
	b:lathe({ v2(6.8, 30.6), v2(6, 34), v2(3.6, 37.4), v2(0, 39) }, 10, nil, c(172, 82, 66))
	b:tube({ v3(0, 33, 3), v3(0, 33.4, 9) }, 0.8, 8, WOOD)
	b:box(v3(3.4, 6, 0.6), 0.1, cf(0, 7, 9) * ang(-0.1, 0, 0), c(112, 74, 62))
	for _, q in { { 0, 17, 7.9 }, { 0, 25, 6.9 } } do
		g:box(v3(2, 2.4, 0.5), 0.1, cf(q[1], q[2], q[3]) * ang(-0.13, 0, 0), WHITE)
	end
	for _, k in { -1, 1 } do
		g:box(v3(0.5, 2.4, 2), 0.1, cf(k * 7.5, 20, 0), WHITE)
	end
	b:shade({ low = 0.6, high = 1.06, grain = 0.08 })
	-- four sails of cloth, patched
	for i = 0, 3 do
		local at = ang(0, 0, i * pi / 2)
		s:tube({ at * v3(0, 0, 0), at * v3(0, 23, 0) }, 0.32, 5, WOOD)
		local cloth = { c(236, 222, 196), c(214, 120, 88), c(236, 222, 196), c(226, 184, 112) }
		for k = 0, 3 do
			s:box(v3(4.4, 4.5, 0.12), 0.03, at * cf(2.5, 5 + k * 4.7, 0) * ang(0, 0.16, 0), cloth[(k + i) % 4 + 1])
			s:box(v3(5, 0.2, 0.25), 0.04, at * cf(2.4, 2.7 + k * 4.7, 0) * ang(0, 0.16, 0), WOOD)
		end
	end
	s:lathe({ v2(1.2, -0.4), v2(1.2, 0.6), v2(0, 1.2) }, 10, ang(pi / 2, 0, 0), WOOD)
	return b, g, s
end

local function scarecrow(): Carve.Builder
	local b = Mesh.new()
	b:tube({ v3(0, -1, 0), v3(0.2, 8.6, 0) }, 0.24, 6, WOOD)
	b:tube({ v3(-4.4, 6.8, 0), v3(4.4, 6.3, 0) }, 0.2, 6, WOOD)
	b:loft({
		Mesh.ring(cf(0, 7.4, 0) * ang(pi / 2, 0, 0), 3, 1.6, 12),
		Mesh.ring(cf(0, 5, 0) * ang(pi / 2, 0, 0), 3.2, 2, 12),
		Mesh.ring(cf(0, 2.6, 0) * ang(pi / 2, 0, 0), 4.6, 3, 12),
	}, c(96, 120, 158))
	for _, s in { -1, 1 } do
		b:tube({ v3(s * 1.2, 6.9, 0), v3(s * 3.8, 6.6, 0) }, 0.62, 8, c(96, 120, 158))
		b:tube({ v3(s * 3.7, 6.6, 0), v3(s * 4.8, 6.2, 0.1) }, 0.36, 6, STRAW)
		b:blob(Vector3.one * 0.3, 1, cf(s * 0.45, 9.1, -0.95), c(40, 36, 60))
	end
	b:blob(v3(2.2, 2.3, 2.2), 2, cf(0, 8.8, 0), c(232, 206, 164))
	b:tube(Mesh.curve({ v3(-0.55, 8.4, -1), v3(0, 8.15, -1.1), v3(0.55, 8.4, -1) }, 4), 0.06, 5, c(150, 64, 60))
	b:lathe(
		{ v2(2.1, 9.5), v2(2.2, 9.7), v2(1.05, 9.9), v2(0.95, 11.2), v2(0, 11.6) },
		14,
		cf(0.1, 0, 0),
		c(196, 150, 84)
	)
	b:tube({ v3(-1, 7.6, -0.7), v3(0.6, 7.2, -1), v3(0.8, 5.8, -1.2) }, 0.3, 6, c(214, 92, 74))
	b:shade({ low = 0.62, high = 1.05, grain = 0.1 })
	return b
end

local function bale(): Carve.Builder
	local b = Mesh.new()
	b:lathe(
		{ v2(0.4, -2), v2(2.6, -2.1), v2(2.9, -1.7), v2(2.9, 1.7), v2(2.6, 2.1), v2(0.4, 2) },
		20,
		cf(0, 2.7, 0) * ang(0, 0, pi / 2),
		STRAW
	)
	for _, x in { -1, 1 } do
		local ring = {}
		for i = 0, 20 do
			ring[i + 1] = v3(x, 2.7 + cos(i / 10 * pi) * 2.95, sin(i / 10 * pi) * 2.95)
		end
		b:tube(ring, 0.1, 4, c(196, 92, 74))
	end
	for i = 1, 60 do
		local a = i * 2.4
		local p = v3((i % 9 - 4) * 0.42, 2.7 + cos(a) * 2.9, sin(a) * 2.9)
		b:tube({ p, p + v3(0.3 * sin(i), cos(a + 0.4) * 0.5, sin(a + 0.4) * 0.5) }, 0.05, 3, tone(STRAW, 1.15))
	end
	b:shade({ low = 0.6, high = 1.08, grain = 0.14 })
	return b
end

local function oak(seed: number): Carve.Builder
	local b = Mesh.new()
	b:tube(Mesh.curve({ v3(0, -1, 0), v3(0.8, 6, 0), v3(-0.6, 12, 0.5) }, 4), function(t)
		return 1.7 - t * 0.9
	end, 8, c(110, 82, 80))
	for i = 1, 9 do
		local a = i * 2.4 + seed
		local r = if i == 9 then 0 else 6.4
		b:blob(
			v3(9.5, 8, 9.5) * (1 - (i % 3) * 0.1),
			2,
			cf(cos(a) * r, 15 + (i % 3) * 2.6 + (if i == 9 then 4 else 0), sin(a) * r),
			c(142, 172, 104),
			Mesh.rough(0.2, 2.4, seed + i)
		)
	end
	b:shade({ low = 0.62, high = 1.12, under = 0.25, grain = 0.12, tint = c(50, 74, 96), seed = seed })
	return b
end

-- Far hills, sewn out of fields too.
local function hills(seed: number): Carve.Builder
	local b = Mesh.new()
	local colors = { c(206, 168, 92), c(136, 146, 92), c(182, 112, 78), c(112, 132, 104), c(224, 194, 126) }
	local nx, nz = 26, 7
	local grid: { { Vector3 } } = {}
	for i = 0, nx do
		grid[i] = {} :: any
		for k = 0, nz do
			local x, z = (i / nx - 0.5) * 1000, -k / nz * 260
			local env = sin(i / nx * pi) ^ 0.6 * sin(clamp(k / nz * 0.62, 0, 1) * pi)
			grid[i][k] = v3(
				x + math.noise(i, k, seed) * 20,
				(0.55 + math.noise(x * 0.006, z * 0.009, seed) * 1.1) * 78 * env - 1,
				z
			)
		end
	end
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local col = colors[math.floor(math.abs(math.noise((i // 2) * 1.7, k * 2.3, seed * 3.1)) * 37) % 5 + 1]
			local p, q, r, s = grid[i][k], grid[i + 1][k], grid[i + 1][k + 1], grid[i][k + 1]
			Carve.face(
				b,
				b:vert(p, col),
				b:vert(q, col),
				b:vert(r, tone(col, 0.94)),
				b:vert(s, tone(col, 0.94)),
				v3(0, 1, 0.4)
			)
		end
	end
	return b
end

-- ---------------------------------------------------------------- the beast
local LEG = 104
local function fur(
	b: Carve.Builder,
	count: number,
	seed: number,
	spot: (Random) -> (Vector3, Vector3),
	long: number,
	from: Color3,
	to: Color3
)
	local rng = Random.new(seed)
	for _ = 1, count do
		local p, out = spot(rng)
		local down = (v3(0, -1, 0) + out * 0.35 + v3(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2))).Unit
		local l = long * rng:NextNumber(0.7, 1.3)
		local w = l * 0.24
		local side = down:Cross(out)
		if side.Magnitude > 0.05 then
			side = side.Unit * w
			local k = rng:NextNumber(0, 1)
			local root, tip = tone(from:Lerp(to, k), 0.72), from:Lerp(to, k)
			local lift = out * w * 0.7
			local mid = p + down * l * 0.5 + lift
			Carve.tri(b, b:vert(p - side, root), b:vert(p + side, root), b:vert(mid, tip), out)
			Carve.tri(b, b:vert(p + side, root), b:vert(p + down * l, tone(tip, 0.7)), b:vert(mid, tip), out + side)
			Carve.tri(b, b:vert(p - side, root), b:vert(p + down * l, tone(tip, 0.7)), b:vert(mid, tip), out - side)
		end
	end
end

local function beast(): { [string]: Carve.Builder }
	local out: { [string]: Carve.Builder } = {}
	local hide, light = c(108, 96, 110), c(206, 172, 116)
	local body = Mesh.new()
	body:blob(v3(74, 66, 118), 3, nil, hide, Mesh.rough(0.08, 1.6, 4))
	fur(body, 620, 3, function(rng)
		local a, u = rng:NextNumber(0, 2 * pi), rng:NextNumber(-0.55, 0.98)
		local r = math.sqrt(1 - u * u)
		local d = v3(cos(a) * r, u, sin(a) * r)
		return d * v3(37, 33, 59), (d * v3(1, 1, 0.7)).Unit
	end, 17, hide, light)
	-- corn, a tree and a few boulders grew on its back
	for i = 1, 60 do
		local a, r = i * 2.4, math.sqrt(i / 60)
		local x, z = cos(a) * r * 26, sin(a) * r * 44
		local y = 33 * math.sqrt(math.max(0.05, 1 - (x / 37) ^ 2 - (z / 59) ^ 2)) - 1
		body:tube({ v3(x, y, z), v3(x + sin(i) * 1.4, y + 9 + (i % 4) * 2, z + cos(i) * 1.4) }, function(t)
			return 0.35 + sin(clamp(t * 1.4 - 0.5, 0, 1) * pi) * 0.8
		end, 4, STRAW)
	end
	body:add(oak(5), cf(4, 30, 22) * CFrame.identity, nil)
	body:shade({ low = 0.5, high = 1.1, grain = 0.05, tint = c(36, 44, 96) })
	out.body = body
	local function limb(r0: number, r1: number, hair: number): Carve.Builder
		local b = Mesh.new()
		b:tube({ v3(0, 0, 0), v3(0, 0, -LEG * 0.3), v3(0, 0, -LEG * 0.75), v3(0, 0, -LEG) }, function(t)
			return r0 + (r1 - r0) * t
		end, 9, hide)
		b:blob(Vector3.one * r1 * 2.5, 1, cf(0, 0, -LEG), tone(hide, 0.9))
		local rng = Random.new(8)
		for i = 1, hair do
			local a, t = i * 2.4, (i / hair) ^ 1.4 * 0.7
			local r = r0 + (r1 - r0) * t
			local p = v3(cos(a) * r, sin(a) * r, -t * LEG)
			local d = v3(cos(a), sin(a), 0)
			local w = d:Cross(v3(0, 0, 1)) * 2.4
			local tip = p + v3(0, 0, -13) + d * 1.2
			local col = hide:Lerp(light, rng:NextNumber(0, 0.9))
			Carve.tri(b, b:vert(p - w, tone(col, 0.7)), b:vert(p + w, tone(col, 0.7)), b:vert(tip, col), d)
		end
		return b
	end
	out.thigh = limb(10, 5, 70)
	out.shin = limb(5, 3.4, 26)
	local hoof = Mesh.new()
	hoof:lathe({ v2(8.6, -3), v2(8, 1), v2(4.4, 9), v2(3.2, 13) }, 10, nil, c(70, 58, 78))
	out.hoof = hoof
	local neck = Mesh.new()
	neck:tube(Mesh.curve({ v3(0, 0, 0), v3(0, 22, -22), v3(0, 52, -34), v3(0, 78, -36) }, 5), function(t)
		return 15 - t * 8.4
	end, 12, hide)
	fur(neck, 170, 5, function(rng)
		local t, a = rng:NextNumber(0, 1), rng:NextNumber(0, 2 * pi)
		local r = 15 - t * 8.4
		local mid = v3(0, 78 * t, -22 * math.min(t / 0.28, 1) - 14 * clamp((t - 0.28) / 0.5, 0, 1))
		local d = v3(cos(a), 0.15, sin(a)).Unit
		return mid + d * r, d
	end, 13, hide, light)
	neck:shade({ low = 0.75, high = 1.05 })
	out.neck = neck
	local head = Mesh.new()
	head:blob(v3(20, 19, 26), 3, cf(0, 2, -4), hide)
	head:blob(v3(14, 12, 20), 3, cf(0, -2.4, -17), tone(light, 0.95))
	head:blob(v3(4.6, 3, 3), 1, cf(0, 0.8, -26.4), c(60, 44, 66))
	head:tube(Mesh.curve({ v3(-5, -4, -24), v3(0, -5.6, -26.4), v3(5, -4, -24) }, 5), 0.5, 5, c(64, 48, 70))
	for _, s in { -1, 1 } do
		-- soft ears that hang
		head:loft({
			Mesh.ring(cf(s * 8, 8, 2) * ang(0, 0, s * -0.4), 7, 3, 8),
			Mesh.ring(cf(s * 17, 6, 4) * ang(0, 0, s * -0.4), 9, 3, 8),
			Mesh.ring(cf(s * 23, -4, 5) * ang(0, 0, s * -0.4), 7, 2.4, 8),
			Mesh.ring(cf(s * 25, -13, 5) * ang(0, 0, s * -0.4), 1, 1, 8),
		}, tone(hide, 1.1))
		-- antlers like bare trees
		local a = v3(s * 5, 10, 0)
		head:tube(Mesh.curve({ a, a + v3(s * 5, 12, 2), a + v3(s * 6, 24, 0), a + v3(s * 12, 34, 2) }, 4), function(t)
			return 1.5 - t * 1.1
		end, 6, c(196, 170, 150))
		head:tube({ a + v3(s * 5, 14, 2), a + v3(s * 14, 21, 3) }, function(t)
			return 0.9 - t * 0.6
		end, 5, c(196, 170, 150))
		head:tube({ a + v3(s * 6, 23, 0), a + v3(s * 1, 31, -3) }, function(t)
			return 0.8 - t * 0.5
		end, 5, c(196, 170, 150))
	end
	fur(head, 60, 6, function(rng)
		local a = rng:NextNumber(0, pi)
		local d = v3(cos(a), sin(a), 0.3).Unit
		return v3(0, 2, -2) + d * v3(10, 9.5, 12), d
	end, 7, hide, light)
	head:shade({ low = 0.75, high = 1.08 })
	out.head = head
	local eyes = Mesh.new()
	for _, s in { -1, 1 } do
		eyes:blob(v3(3.4, 4.6, 4.6), 2, cf(s * 9.2, 3.4, -10.6), WHITE)
	end
	out.eyes = eyes
	return out
end

-- ---------------------------------------------------------------- the storm
local function thunderhead(): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(12)
	local low, high = Color3.new(0.44, 0.5, 0.68), Color3.new(1, 0.93, 0.96)
	-- three towers that boil up out of one long flat floor
	for _, q in { { -260, 250, 150 }, { 20, 430, 210 }, { 290, 300, 160 } } do
		for i = 0, 8 do
			local t = i / 8
			local size = q[3] * (1.15 - t * 0.45) * rng:NextNumber(0.85, 1.15)
			b:blob(
				v3(size * 1.35, size, size * 0.8),
				2,
				cf(
					q[1] + rng:NextNumber(-60, 60) * (1 - t * 0.5),
					90 + t * q[2],
					rng:NextNumber(-30, 30) + (i % 2) * 24
				),
				low:Lerp(high, t ^ 0.8),
				Mesh.rough(0.22, 2.2, i + q[1])
			)
		end
	end
	for i = 0, 6 do
		b:blob(v3(240, 60, 130), 2, cf(-420 + i * 140, 74 + (i % 2) * 14, 0), low, Mesh.rough(0.14, 2, i))
	end
	-- the flat top drifts away
	for i = 0, 5 do
		b:blob(v3(290, 34, 120), 2, cf(-90 + i * 110, 560 + sin(i) * 10, 0), high, Mesh.rough(0.16, 2, i))
	end
	b:paint(function(p, col)
		return tone(col, 0.7 + 0.4 * clamp(p.Y / 520, 0, 1))
	end)
	return b
end

local function bolt(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	local p = v3(0, 190, 0)
	local pts = { p }
	while p.Y > -10 do
		p += v3(rng:NextNumber(-26, 26), -rng:NextNumber(16, 34), 0)
		table.insert(pts, p)
		if #pts == 4 then
			b:tube({ p, p + v3(34, -30, 0), p + v3(46, -66, 0) }, 1.1, 4, WHITE)
		end
	end
	b:tube(pts, function(t)
		return 2.6 - t * 1.4
	end, 5, WHITE)
	return b
end

-- The ground: a quilt of fields, painted once.
local fields: Content? = nil
local function paintFields(): Content?
	local n = 512
	-- patches of different width in rows of different depth, all of it repeating
	local rows = { 0, 0.17, 0.4, 0.58, 0.82, 1 }
	local cuts = {
		{ 0, 0.28, 0.55, 1 },
		{ 0, 0.16, 0.5, 0.78, 1 },
		{ 0, 0.36, 0.7, 1 },
		{ 0, 0.22, 0.44, 0.8, 1 },
		{ 0, 0.4, 0.66, 1 },
	}
	local colors = {
		{ 0.86, 0.68, 0.34 },
		{ 0.5, 0.56, 0.3 },
		{ 0.72, 0.42, 0.27 },
		{ 0.4, 0.5, 0.4 },
		{ 0.92, 0.8, 0.5 },
		{ 0.58, 0.46, 0.3 },
	}
	return Paint.image(n, n, function(px: number, py: number)
		local x, y = (px + 0.5) / n, (py + 0.5) / n
		local wy = y + sin(x * pi * 2) * 0.012
		local wx = x + sin(y * pi * 4) * 0.008
		wx, wy = wx % 1, wy % 1
		local row = 1
		while wy >= rows[row + 1] do
			row += 1
		end
		local cut = cuts[row]
		local col = 1
		while wx >= cut[col + 1] do
			col += 1
		end
		local id = row * 7 + col * 3
		local base = colors[id % 6 + 1]
		local ex = math.min(wx - cut[col], cut[col + 1] - wx) * n
		local ey = math.min(wy - rows[row], rows[row + 1] - wy) * n
		local e = math.min(ex, ey)
		-- furrows run one way in one field and the other way in the next
		local f = if id % 2 == 0 then px else py
		local k = 0.9 + 0.12 * sin(f / n * pi * 2 * 64) + math.noise(px * 0.05, py * 0.05, id) * 0.12
		local r, g, b = base[1] * k, base[2] * k, base[3] * k
		if e < 2 then
			r, g, b = r * 0.45, g * 0.45, b * 0.5
		elseif e < 7 and e > 4.4 then
			local along = if ex < ey then py else px
			if along % 12 < 7 then
				r, g, b = 0.96, 0.9, 0.76
			end
		end
		return r, g, b, 1
	end)
end

local land: Types.Land = {
	name = "WIRES",
	sky = {
		zenith = c(10, 22, 58),
		mid = c(30, 72, 112),
		horizon = c(150, 178, 158),
		ground = c(78, 78, 66),
		stars = 1500,
		starColor = c(240, 240, 220),
		milky = 0.5,
		milkyColor = c(150, 200, 230),
		clouds = 0.42,
		cloudLight = c(112, 142, 168),
		cloudDark = c(36, 58, 98),
		glowAt = v3(-0.8, 0, -1),
		glow = c(236, 206, 146),
		seed = 37,
	},
	light = {
		clock = 15,
		latitude = -20,
		moon = 1.6,
		moonColor = c(188, 206, 236),
		ambient = c(66, 64, 78),
		outdoor = c(96, 112, 138),
		exposure = 0.12,
		density = 0.22,
		haze = 1.2,
		air = c(134, 160, 160),
		decay = c(66, 96, 128),
		mist = c(160, 176, 172),
		contrast = 0.1,
		saturation = 0.14,
	},
	moon = { dir = v3(-0.8, 0.42, -1), size = 210 },
	road = ROAD,
	post = WOOD,
	deep = -4,
	weather = { kind = "none" },
	load = function()
		local jobs: { () -> () } = {}
		for i = 1, 3 do
			table.insert(jobs, function()
				finish("road" .. i, tile(i * 5))
				finish("wheat" .. i, wheat(i), { smooth = 20 })
			end)
		end
		table.insert(jobs, function()
			local b = pole(1, false)
			finish("pole1", b)
			local b2, g2 = pole(2, true)
			finish("pole2", b2)
			finish("pole2Lit", g2, { material = Enum.Material.Neon, color = Types.AMBER })
			finish("wires", wires())
			local body, wing = bird()
			finish("bird", body)
			finish("wing", wing)
			local spark = Mesh.new()
			spark:blob(Vector3.one * 0.26, 1, nil, WHITE)
			finish("spark", spark, { material = Enum.Material.Neon, color = c(160, 140, 74) })
		end)
		table.insert(jobs, function()
			local b, g = shed()
			finish("shed", b, { smooth = 30 }, 520)
			finish("shedLit", g, { material = Enum.Material.Neon, color = Types.AMBER }, 520)
		end)
		table.insert(jobs, function()
			local b, g, s = mill()
			finish("mill", b, nil, 620)
			finish("millLit", g, { material = Enum.Material.Neon, color = Types.AMBER }, 620)
			finish("sails", s, { smooth = 20 }, 620)
		end)
		table.insert(jobs, function()
			finish("scarecrow", scarecrow())
			finish("bale", bale())
			finish("oak", oak(2), { smooth = 80 }, 520)
		end)
		table.insert(jobs, function()
			fields = paintFields()
			finish("storm", thunderhead(), { smooth = 180 })
			for i = 1, 3 do
				finish("bolt" .. i, bolt(i), { smooth = 30, material = Enum.Material.Neon, color = c(150, 150, 176) })
			end
		end)
		for i = 1, 2 do
			table.insert(jobs, function()
				finish("hills" .. i, hills(i * 3.3), { smooth = 60, material = Enum.Material.Plaster }, 900)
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
			-- poles on the left, wires from each to the next
			every = GAP,
			ahead = 1100,
			behind = 420,
			slot = function(t)
				local lit = t.i % 3 == 0
				local here = cf(-20, GROUND, 0)
				local lean = ang(0, 0, sin(t.i * 2.1) * 0.03)
				local o: Types.Options = { ground = true }
				if lit then
					t.put(kit.pole2, here * lean, nil, nil, { ground = true, lamp = v3(4, 11, 0), lampColor = LAMP })
					t.put(kit.pole2Lit, here * lean, nil, nil, o)
				else
					t.put(kit.pole1, here * lean, nil, nil, o)
				end
				local from = t.pose(t.s)
				local a, z = from * here, t.pose(t.s + GAP) * here
				local way = CFrame.lookAt(a.Position, z.Position)
				t.put(kit.wires, from:ToObjectSpace(way), nil, nil, o)
				-- birds on the top wires: they go when the bus comes
				if t.rng:NextNumber() < 0.42 then
					for _ = 1, t.rng:NextInteger(2, 5) do
						local k = t.rng:NextNumber(0.12, 0.88)
						local x = if t.rng:NextNumber() < 0.5 then 3 else -3
						local seat = from:ToObjectSpace(way)
							* cf(x, POLE + 0.95 - sin(k * pi) * 2.25, 0.3 - k * GAP)
							* ang(
								0,
								(if t.rng:NextNumber() < 0.5 then 1 else -1) * pi / 2 + t.rng:NextNumber(-0.3, 0.3),
								0
							)
						local start, phase = t.rng:NextNumber(70, 130), t.rng:NextNumber(0, 6)
						local turn = t.rng:NextNumber(-0.8, 0.8)
						local function fly(ahead: number, time: number, wing: number): CFrame
							local gone = start - (ahead + k * GAP)
							if gone <= 0 then
								if wing ~= 0 then
									return HIDDEN
								end
								local hop = math.max(0, sin(time * 0.9 + phase) - 0.97) * 6
								return cf(0, hop, 0) * ang(0, math.floor(sin(time * 0.4 + phase) * 2) * 0.2, 0)
							end
							local rise = gone * 0.42 + sin(gone * 0.05 + phase) * 3
							local at = ang(0, turn * clamp(gone / 40, 0, 1), 0)
								* cf(sin(gone * 0.03 + phase) * 8, rise, -gone * 0.9)
								* ang(0.35, 0, 0)
							if wing ~= 0 then
								local beat = sin(time * 17 + phase) * 0.9
								at = at
									* cf(wing * 0.25, 0.7, 0)
									* (if wing > 0 then ang(0, 0, beat) else ang(0, pi, 0) * ang(0, 0, beat))
							end
							return at
						end
						for _, wing in { 0, -1, 1 } do
							t.put(if wing == 0 then kit.bird else kit.wing, seat, 1.5, nil, {
								ground = true,
								move = function(ahead: number, time: number): CFrame
									return fly(ahead, time, wing)
								end,
							})
						end
					end
				end
			end,
		},
		{
			-- corn along both sides, bending in the wind of the bus
			every = 11,
			ahead = 330,
			behind = 130,
			slot = function(t)
				for _, side in { -1, 1 } do
					local gap = math.noise(t.s * 0.008, side * 3, 1) > -0.18
					if gap then
						local phase = t.s * 0.05
						t.put(
							kit["wheat" .. t.rng:NextInteger(1, 3)],
							cf(side * (17.4 + t.rng:NextNumber(-0.5, 1.4)), GROUND - 0.1, 0)
								* ang(0, if t.i % 2 == 0 then 0 else pi, 0),
							v3(1, 1, 1).X * t.rng:NextNumber(0.9, 1.25),
							nil,
							{
								wide = 3,
								move = function(ahead: number, time: number): CFrame
									local rush = math.exp(-((ahead + 4) / 26) ^ 2) * 0.2
									return ang(
										0,
										0,
										sin(time * 1.3 + phase) * 0.05 + rush * side * (if t.i % 2 == 0 then -1 else 1)
									)
								end,
							}
						)
						if t.i % 2 == 0 then
							t.put(
								kit["wheat" .. t.rng:NextInteger(1, 3)],
								cf(side * t.rng:NextNumber(24, 34), GROUND - 0.1, 5),
								1.3,
								nil,
								{ wide = 3 }
							)
						end
					end
				end
			end,
		},
		{
			every = 58,
			ahead = 820,
			behind = 330,
			slot = function(t)
				local rng = t.rng
				local side = if t.i % 2 == 0 then -1 else 1
				local k = t.i % 9
				if k == 4 then
					t.put(
						kit.scarecrow,
						cf(side * rng:NextNumber(26, 38), GROUND, 0) * ang(0, side * -rng:NextNumber(0.4, 1.2) + pi, 0),
						1.25,
						nil,
						{ wide = 5 }
					)
				elseif k == 1 or k == 6 then
					t.put(
						kit.oak,
						cf(side * rng:NextNumber(44, 120), GROUND, 0) * ang(0, rng:NextNumber(0, 6), 0),
						rng:NextNumber(1, 1.7),
						nil,
						{ wide = 14 }
					)
				else
					for _ = 1, rng:NextInteger(1, 3) do
						t.put(
							kit.bale,
							cf(side * rng:NextNumber(30, 130), GROUND, rng:NextNumber(-22, 22))
								* ang(0, rng:NextNumber(0, 6), 0),
							rng:NextNumber(1, 1.3),
							nil,
							{ wide = 4 }
						)
					end
				end
			end,
		},
		{
			every = 330,
			ahead = 1500,
			behind = 520,
			slot = function(t)
				local side = if (t.i // 2) % 2 == 0 and math.abs(t.near) > 480 then -1 else 1
				local x = t.rng:NextNumber(120, 210)
				local o: Types.Options = { wide = 40 }
				if t.i % 2 == 0 then
					local at = cf(side * x, GROUND, 0) * ang(0, -side * 0.9, 0)
					if t.put(kit.mill, at, 1.4, nil, o) then
						t.put(kit.millLit, at, 1.4, nil, o)
						t.put(kit.sails, at * cf(0, 33.5 * 1.4, 9.6 * 1.4), 1.4, nil, {
							wide = 40,
							move = function(_: number, time: number): CFrame
								return ang(0, 0, time * 0.35 + t.i)
							end,
						})
					end
				else
					local at = cf(side * x * 0.8, GROUND, 0) * ang(0, t.rng:NextNumber(-0.6, 0.6), 0)
					if t.put(kit.shed, at, 1.2, nil, o) then
						t.put(kit.shedLit, at, 1.2, nil, o)
					end
				end
			end,
		},
		{
			every = 620,
			far = true,
			ahead = 2300,
			behind = 800,
			slot = function(t)
				for _, side in { -1, 1 } do
					t.put(
						kit["hills" .. t.rng:NextInteger(1, 2)],
						cf(side * t.rng:NextNumber(780, 900), GROUND - 2, 0) * ang(0, -side * (pi / 2 - 0.15), 0),
						t.rng:NextNumber(0.9, 1.3),
						nil,
						{ ground = true }
					)
				end
			end,
		},
		{
			-- fireflies over the corn
			every = 19,
			ahead = 240,
			behind = 100,
			slot = function(t)
				local side = if t.rng:NextNumber() < 0.5 then -1 else 1
				local phase = t.rng:NextNumber(0, 40)
				t.put(kit.spark, cf(side * t.rng:NextNumber(14, 30), t.rng:NextNumber(1.5, 5), 0), nil, nil, {
					ground = true,
					move = function(_: number, time: number): CFrame
						local q = time * 0.5 + phase
						if sin(q * 2.2) < -0.35 then
							return HIDDEN
						end
						return cf(sin(q) * 2.4, sin(q * 1.7) * 1.2, cos(q * 0.8) * 2.4)
					end,
				})
			end,
		},
	},
	statics = function()
		local folder = Instance.new("Folder")
		folder.Name = "Fields"
		local sheet = Carve.part(folder, v3(2048, 0.1, 2048), cf(0, GROUND - 0.1, 0), c(150, 138, 86))
		sheet.CastShadow = false
		sheet.Name = "Quilt"
		sheet.Material = Enum.Material.Plaster -- smooth plastic shone like a wet floor
		local studs = 240
		local quilt = Carve.tiles(sheet, Enum.NormalId.Top, fields, studs)
		-- the storm stands far away and turns with the sky
		local storm: MeshPart? = kit.storm
		local bolts: { MeshPart } = {}
		for i = 1, 3 do
			local template = kit["bolt" .. i]
			if not template then
				continue
			end
			local p = template:Clone()
			p.CastShadow = false
			p.Transparency = 1
			p.Parent = folder
			table.insert(bolts, p)
		end
		if storm then
			storm.CastShadow = false
			storm.Parent = folder
		end
		local rng = Random.new(77)
		local wait, flash, which, x = 3, 0, 1, 0
		local dark, bright = c(150, 162, 190), c(255, 255, 255)
		return {
			folder = folder,
			step = function(frame: CFrame, d: number, dt: number)
				if quilt then
					quilt.OffsetStudsV = -d % studs
					quilt.OffsetStudsU = -frame.X % studs
				end
				wait -= dt
				if wait <= 0 then
					wait = rng:NextNumber(1.6, 6)
					flash = 1
					which = rng:NextInteger(1, 4)
					x = rng:NextNumber(-300, 300)
				end
				flash = math.max(0, flash - dt * 2.2)
				local look = frame.LookVector
				local turn = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
				local at = turn * ang(0, -0.78, 0) * cf(0, -30, -1320)
				if storm then
					storm.CFrame = at * cf(storm:GetAttribute("Offset") :: Vector3)
					local k = flash * (0.6 + 0.4 * sin(flash * 34))
					storm.Color = dark:Lerp(bright, k)
				end
				for i, p in bolts do
					local on = i == which and flash > 0.62
					p.Transparency = if on then 0.05 else 1
					if on then
						p.CFrame = at * cf(x, 0, 90) * cf(p:GetAttribute("Offset") :: Vector3)
					end
				end
			end,
		}
	end,
	moment = {
		at = 0.52,
		before = 640,
		after = 420,
		build = function()
			local model = Instance.new("Model")
			model.Name = "Beast"
			local parts: { [string]: MeshPart } = {}
			local jobs = {}
			for name, b in beast() do
				table.insert(jobs, function()
					local p = b:build({
						smooth = if name == "eyes" then 90 else 35,
						name = name,
						material = if name == "eyes" then Enum.Material.Neon else nil,
						color = if name == "eyes" then c(156, 128, 92) else nil,
					})
					if p then
						p.CastShadow = false
						parts[name] = p
					end
				end)
			end
			Types.all(jobs)
			local legs = {}
			for i = 1, 4 do
				local leg = {}
				for _, name in { "thigh", "shin", "hoof" } do
					local template = parts[name]
					if template then
						local p = template:Clone()
						p.Parent = model
						leg[name] = p
					end
				end
				legs[i] = leg
			end
			for _, name in { "body", "neck", "head", "eyes" } do
				if parts[name] then
					parts[name].Parent = model
				end
			end
			return { model = model, parts = parts, legs = legs, turn = 0 }
		end,
		step = function(big, p, at, time)
			local parts = big.parts :: { [string]: MeshPart }
			local function set(part: MeshPart?, pose: CFrame)
				if part then
					part.CFrame = pose * cf(part:GetAttribute("Offset") :: Vector3)
				end
			end
			local function ease(a: number, b: number): number
				local t = clamp((p - a) / (b - a), 0, 1)
				return t * t * (3 - 2 * t)
			end
			-- it walks the way the bus drives, only slower; every step is 96 studs
			local way = p * 430
			local stride = 96
			local walk = way / stride
			local root = at * cf(-640, GROUND, 230 - way) * ang(0, -0.12, 0)
			local bob = sin(walk * 4 * pi) * 3 + sin(time * 0.8) * 0.8
			local high = 215 + bob
			local body = root
				* cf(sin(walk * 2 * pi) * 4, high, 0)
				* ang(sin(walk * 4 * pi + 1) * 0.02, 0, sin(walk * 2 * pi) * 0.035)
			set(parts.body, body)
			for i, leg in big.legs do
				local front, side = i <= 2, if i % 2 == 0 then 1 else -1
				local hip = (body * cf(side * 24, -12, if front then -38 else 38)).Position
				local u = (walk + ({ 0, 0.5, 0.75, 0.25 })[i]) % 1
				local z, lift
				if u < 0.68 then
					z, lift = (u / 0.68 - 0.5) * 0.68 * stride, 0
				else
					local k = (u - 0.68) / 0.32
					local e = k * k * (3 - 2 * k)
					z, lift = (0.5 - e) * 0.68 * stride, sin(k * pi) * 34
				end
				local foot = (root * cf(side * 27, 9 + lift, (if front then -38 else 38) + z)).Position
				-- two bones: the knee goes forward in front and back behind
				local to = foot - hip
				local far = math.min(to.Magnitude, LEG * 1.99)
				local a = far / 2
				local h = math.sqrt(math.max(LEG * LEG - a * a, 0))
				local forward = root.LookVector * (if front then 1 else -1)
				local out = (forward - to.Unit * forward:Dot(to.Unit)).Unit
				local knee = hip + to.Unit * a + out * h
				set(leg.thigh, CFrame.lookAt(hip, knee))
				set(leg.shin, CFrame.lookAt(knee, foot))
				set(leg.hoof, CFrame.new(foot - v3(0, 9, 0)) * root.Rotation * ang(-lift * 0.012, 0, 0))
			end
			-- the head comes round to the bus, stays, and goes back
			local look = ease(0.3, 0.44) * (1 - ease(0.78, 0.9))
			local neck = body * cf(0, 16, -50) * ang(look * 0.08 + sin(time * 0.7) * 0.015, -look * 0.5, 0)
			set(parts.neck, neck)
			local top = (neck * cf(0, 80, -37)).Position
			local ahead = root.LookVector
			local bus = (v3(0, 40, 0) - top).Unit
			local dir = ahead:Lerp(bus, look)
			local head = CFrame.lookAt(top, top + dir)
				* ang(-0.06 + look * 0.04, 0, sin(time * 0.5) * 0.03 + look * 0.1)
			set(parts.head, head)
			if parts.eyes then
				local shut = clamp(1 - math.abs((time * 0.23) % 1 - 0.5) / 0.02, 0, 1)
				parts.eyes.Transparency = if shut > 0.4 then 1 else 0
				set(parts.eyes, head)
			end
		end,
	},
}

return land
