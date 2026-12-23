--!strict
--!native
--[[ ShelterCarve: the shapes of the first stop. A small crooked shelter with a tin roof, high grass, a bent tree, stones,
a telephone box, and the land it stands on. Everything is carved once and then copied. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Road = script.Parent.Parent.Road
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Paint = require(Road.Kit.Paint)
local Pools = require(Road.Pools)

local Make = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local sin, cos, pi, noise = math.sin, math.cos, math.pi, math.noise
local c = Color3.fromRGB
local Mat = Enum.Material
local G = BusPlan.GROUND
Make.HOME = cf(34.4, G, -17) -- the foot of the back wall; it is open towards -X, to the bus

local TEAL = { c(70, 136, 130), c(84, 150, 138), c(60, 122, 120), c(98, 160, 146) }
local CREAM, HONEY, DARK, CORAL = c(236, 216, 178), c(190, 122, 76), c(92, 58, 50), c(214, 88, 70)
local BRASS, IRON = c(224, 170, 84), c(52, 50, 72)

-- ---------------------------------------------------------------- pictures
local pictures: { [string]: Content } = {}
local function picture(name: string, w: number, h: number, fn: (number, number) -> (number, number, number, number))
	if not pictures[name] then
		local image = Paint.image(w, h, fn)
		if image then
			pictures[name] = image
		end
	end
	return pictures[name] :: Content?
end
-- brush strokes in greys: grass, leaves, hills. The colours of the mesh come through
function Make.strokes(): Content?
	return picture("strokes", 256, 256, function(x, y)
		local k = 0.86
		for i = 0, 2 do
			local w, h = 32 / (1 + i * 0.6), 58 / (1 + i * 0.6)
			local col = x // w
			local fy = y + math.sin(col * 12.9 + i) * 40
			local row = fy // h
			local s = sin(col * 91.7 + row * 47.3 + i * 13.1) * 9173.1
			s -= math.floor(s)
			local lx, ly = (x % w) / w - 0.3 - s * 0.4, (fy % h) / h - 0.5
			lx += ly * (s - 0.5) * 0.9
			local d = (lx * 3.6) ^ 2 + (ly * 2.1) ^ 2
			if d < 1 then
				k += (1 - d) * (s - 0.35) * 0.42
			end
		end
		return k, k, k, 1
	end)
end
-- what somebody pinned to the wall: the moon over the sea
function Make.poster(): Content?
	return picture("poster", 160, 208, function(x, y)
		local n = Paint.fbm(x * 0.05, y * 0.05, 3, 3) * 0.12
		if x < 9 or x > 151 or y < 9 or y > 199 then
			return 0.94 + n, 0.88 + n, 0.74 + n, 1
		end
		local r, g, b = 0.12, 0.26 + y * 0.0009, 0.42 + y * 0.0008
		local d = math.sqrt((x - 80) ^ 2 + (y - 72) ^ 2)
		if d < 44 then
			r, g, b = 0.98, 0.8, 0.44
		elseif d < 47 then
			r, g, b = 0.94, 0.5, 0.36
		end
		if y > 128 then
			local wave = sin(x * 0.16 + (y // 14) * 1.9) * 3
			local band = ((y + wave) // 14) % 2
			r, g, b = 0.1 + band * 0.1, 0.34 + band * 0.12, 0.46 + band * 0.12
			if math.abs(x - 80) < 30 - (y - 128) * 0.2 and band == 1 then
				r, g, b = 0.94, 0.74, 0.42
			end
		end
		return r + n, g + n, b + n, 1
	end)
end

-- the plate at the stop: a small bus
function Make.sign(): Content?
	return picture("sign", 160, 160, function(x, y)
		local u, v = (x - 80) / 80, (y - 80) / 80
		local function box(cx: number, cy: number, w: number, h: number, r: number): number
			local d = Paint.roundBox(u - cx, v - cy, w, h, r)
			return 1 - Paint.smooth(-0.012, 0.012, d)
		end
		local a =
			math.max(box(0, -0.06, 0.52, 0.46, 0.14), box(-0.3, 0.42, 0.1, 0.12, 0.04), box(0.3, 0.42, 0.1, 0.12, 0.04))
		a -= box(0, -0.12, 0.4, 0.17, 0.05) + box(0, -0.41, 0.28, 0.045, 0.03)
		a -= box(-0.32, 0.24, 0.07, 0.07, 0.07) + box(0.32, 0.24, 0.07, 0.07, 0.07)
		return 1, 0.93, 0.82, math.clamp(a, 0, 1)
	end)
end

-- the whole shelter is a little out of true: the higher, the more it leans
local function crooked(p: Vector3): Vector3
	local k = p.Y / 10
	return v3(p.X - k * k * 0.5, p.Y - p.Z * 0.028 * k, p.Z + k * k * 0.85 + sin(p.X * 0.5) * 0.06)
end

function Make.walls(): Mesh.Builder
	local b = Mesh.new()
	local rng = Random.new(4)
	local function plank(size: Vector3, at: CFrame, col: Color3)
		local worn = rng:NextNumber(0.86, 1.06)
		b:box(
			size,
			0.09,
			at,
			Color3.new(math.min(col.R * worn, 1), math.min(col.G * worn, 1), math.min(col.B * worn, 1))
		)
	end
	-- the back wall, with a small window into the night
	for i = 0, 14 do
		local z = -8.4 + i * 1.2
		local top = 9.2 + rng:NextNumber(-0.1, 0.35)
		local tilt = ang(rng:NextNumber(-0.014, 0.014), 0, rng:NextNumber(-0.01, 0.01))
		local col = if i == 5 then HONEY else TEAL[rng:NextInteger(1, 4)]
		if i >= 10 and i <= 12 then
			plank(v3(0.42, 4.5, 1.14), cf(0, 2.25, z) * tilt, col)
			plank(v3(0.42, top - 7.3, 1.14), cf(0, (top + 7.3) / 2, z) * tilt, col)
		else
			plank(v3(0.42, top, 1.14), cf(0, top / 2, z) * tilt, col)
		end
	end
	for _, y in { 4.5, 7.3 } do
		b:box(v3(0.9, 0.36, 4.2), 0.1, cf(-0.1, y, 4.8), CREAM)
	end
	for _, z in { 2.9, 4.8, 6.7 } do
		b:box(v3(if z == 4.8 then 0.26 else 0.7, 2.8, if z == 4.8 then 0.2 else 0.34), 0.06, cf(-0.1, 5.9, z), CREAM)
	end
	b:box(v3(0.26, 0.2, 3.8), 0.05, cf(-0.1, 6, 4.8), CREAM)
	b:box(v3(0.7, 0.5, 18), 0.12, cf(-0.3, 1, 0), DARK)
	b:box(v3(0.7, 0.5, 18), 0.12, cf(-0.3, 8.7, 0), DARK)
	-- half walls at the sides, a lattice over them
	for _, s in { -1, 1 } do
		for i = 0, 4 do
			plank(v3(1.12, 3.7, 0.4), cf(-0.9 - i * 1.18, 1.85, s * 9), TEAL[(i * 3 + s + 1) % 4 + 1])
		end
		b:box(v3(6.4, 0.44, 0.9), 0.14, cf(-3.1, 3.85, s * 9), CREAM)
		for i = -2, 4 do
			for _, d in { -1, 1 } do
				local x = -0.7 - i * 1.3
				local a, e = v3(x, 4, s * 9), v3(x + d * 4.6, 8.6, s * 9)
				-- only what lies between the posts
				local t0, t1 = 0, 1
				for _, lim in { { -6, -1 }, { -0.4, 1 } } do
					local at0, at1 = (a.X - lim[1]) * lim[2], (e.X - lim[1]) * lim[2]
					if at0 > 0 and at1 > 0 then
						t1 = -1
					elseif at0 > 0 then
						t0 = math.max(t0, at0 / (at0 - at1))
					elseif at1 > 0 then
						t1 = math.min(t1, at0 / (at0 - at1))
					end
				end
				if t1 - t0 > 0.05 then
					b:tube({ a:Lerp(e, t0), a:Lerp(e, t1) }, 0.09, 4, c(210, 188, 150))
				end
			end
		end
		b:box(v3(6.4, 0.34, 0.7), 0.1, cf(-3.1, 8.6, s * 9), CREAM)
		for _, x in { -6.3, 0 } do
			b:lathe({
				v2(0.52, 0),
				v2(0.52, 1.3),
				v2(0.38, 1.6),
				v2(0.42, 3),
				v2(0.32, 5.4),
				v2(0.34, 7.2),
				v2(0.52, 7.5),
				v2(0.52, 9.8),
			}, 10, cf(x, 0, s * 9), CREAM)
		end
		-- curled brackets under the roof
		b:tube(
			Mesh.curve({ v3(-6.3, 6.2, s * 9), v3(-7.7, 6.9, s * 9), v3(-8.7, 8.4, s * 9), v3(-8.4, 9.3, s * 9) }, 4),
			function(t)
				return 0.22 - t * 0.08
			end,
			6,
			CREAM
		)
		b:tube(
			Mesh.curve({ v3(-6.3, 7.4, s * 8.9), v3(-6.2, 8.4, s * 7.7), v3(-6.2, 8.9, s * 6.2) }, 4),
			0.17,
			6,
			CREAM
		)
	end
	b:box(v3(0.7, 0.6, 18.6), 0.14, cf(-6.3, 9.3, 0), CREAM)
	-- a floor of old boards
	for i = 0, 5 do
		plank(v3(1.1, 0.24, 18 - (i % 3) * 0.3), cf(-0.8 - i * 1.13, 0.03, 0.1 * (i % 2)), c(150, 108, 84))
	end
	Carve.warp(b, crooked)
	b:shade({ low = 0.72, high = 1.05, under = 0.25, grain = 0.12, tint = c(27, 42, 92) })
	return b
end

-- bench, and what was left on it: a cushion, a blanket, an umbrella, a pot that catches the drops
function Make.bench(): Mesh.Builder
	local b = Mesh.new()
	for i = 0, 3 do
		b:box(
			v3(0.66, 0.26, 16.4),
			0.09,
			cf(-1.1 - i * 0.74, 1.86 - (i == 3 and 0.05 or 0), 0),
			if i % 2 == 0 then HONEY else c(172, 106, 68)
		)
	end
	for _, z in { -7.4, -2.6, 2.6, 7.4 } do
		b:tube(
			Mesh.curve({ v3(-3.2, 0.1, z), v3(-3.5, 0.9, z), v3(-2.9, 1.7, z), v3(-0.9, 1.7, z), v3(-0.6, 0.1, z) }, 4),
			0.17,
			6,
			IRON
		)
	end
	Carve.cushion(b, v3(2.5, 0.6, 2.8), cf(-2.1, 2.3, -6.3) * ang(0, 0.12, 0), CORAL, 3.4, 22)
	Carve.stitches(b, v3(-3.1, 2.62, -6.3), v3(-1.1, 2.62, -6.3), Vector3.yAxis, CREAM, 0.07, 0.36)
	for i = 0, 2 do
		Carve.cushion(
			b,
			v3(2.3, 0.34, 1.9),
			cf(-2, 2.18 + i * 0.3, 7) * ang(0, i * 0.06, 0),
			({ c(108, 92, 160), CREAM, c(64, 124, 134) })[i + 1],
			6,
			20
		)
	end
	-- the umbrella leans in the corner
	b:tube({ v3(-0.8, 0.3, -8.2), v3(-0.4, 4.3, -8.5) }, function(t)
		return if t < 0.5 then 0.12 else 0.3
	end, 8, c(222, 164, 70))
	b:lathe(
		{ v2(0.04, 0), v2(0.34, 0.9), v2(0.2, 3), v2(0.05, 3.3) },
		9,
		cf(-0.8, 0.6, -8.2) * ang(0.07, 0, -0.1),
		c(222, 164, 70)
	)
	b:tube(
		Mesh.curve({ v3(-0.44, 3.9, -8.45), v3(-0.4, 4.6, -8.5), v3(-0.75, 4.9, -8.5), v3(-1, 4.6, -8.5) }, 4),
		0.08,
		6,
		DARK
	)
	-- geraniums on the half wall, and a milk can with a flower in it
	for i = 0, 2 do
		local at = cf(-1.4 - i * 1.9, 4.05, 9)
		b:lathe({ v2(0.34, 0), v2(0.5, 0.8), v2(0.56, 0.8), v2(0.56, 0.95), v2(0, 0.9) }, 12, at, c(206, 112, 78))
		b:blob(v3(1.3, 0.9, 1.3), 2, at * cf(0, 1.3, 0), c(74, 138, 104), Mesh.rough(0.2, 2.4, i))
		for k = 0, 4 do
			local a = k * 1.26 + i
			b:blob(
				Vector3.one * 0.36,
				1,
				at * cf(cos(a) * 0.46, 1.6 + (k % 2) * 0.22, sin(a) * 0.46),
				if i == 1 then CREAM else CORAL
			)
		end
	end
	Carve.warp(b, crooked)
	b:shade({ low = 0.74, high = 1.06, under = 0.25, grain = 0.08 })
	return b
end

-- a sheet of old tin with waves, bent over the shelter; patches, rust, moss, a gutter and a pipe
function Make.roof(): Mesh.Builder
	local b = Mesh.new()
	local at = cf(-3.7, 10.3, 0) * ang(0, 0, 0.09)
	local function height(x: number, z: number): number
		local bow = -((x + 0.8) / 7) ^ 2 * 1.7
		local edge = math.max(0, -x - 4.6) * 0.1 * (1 + noise(z * 0.5, 3.1) * 2)
		return bow + math.abs(sin(z * 1.9)) * 0.26 - edge + noise(z * 0.14, x * 0.1, 5) * 0.5
	end
	b:sheet(13.4, 22.4, 24, 84, function(x, z)
		local worn = noise(x * 0.32, z * 0.28, 3.3) + noise(x * 0.9, z * 0.9, 1.2) * 0.4
		local col = c(206, 84, 72):Lerp(c(170, 66, 66), math.abs(sin(z * 1.9)))
		if worn > 0.3 then
			col = c(196, 116, 72)
		elseif worn < -0.42 then
			col = c(224, 128, 104)
		end
		return height(x, z), col
	end, at, true)
	-- two sheets that were nailed on later
	for _, q in
		{ { -2.4, 4.4, 4.2, 3.6, c(120, 150, 160), 0.08 }, { 1.6, -5, 3.6, 4.6, c(214, 176, 112), -0.12 } } :: { { any } }
	do
		b:sheet(q[3], q[4], 8, 22, function(x, z)
			return height(x + q[1], z + q[2]) + 0.07, q[5]
		end, at * cf(q[1], 0, q[2]) * ang(0, q[6], 0), false)
	end
	-- moss in cushions, with a little grass
	local rng = Random.new(6)
	for _ = 1, 15 do
		local x, z = rng:NextNumber(-3, 5.4), rng:NextNumber(-10, 10)
		local p = at * v3(x, height(x, z) + 0.05, z)
		local r = rng:NextNumber(0.7, 1.7)
		b:blob(v3(r, r * 0.42, r * 1.2), 2, cf(p), c(86, 138, 96), Mesh.rough(0.16, 2, x))
	end
	-- the gutter hangs a little, its pipe ends over a barrel
	local gutter = {}
	for i = 0, 14 do
		local z = -11 + i * 22 / 14
		gutter[i + 1] = at * v3(-6.95, height(-6.7, z) - 0.24 + sin(i * 0.9) * 0.05, z)
	end
	b:tube(gutter, 0.24, 7, c(112, 128, 142))
	b:tube(
		Mesh.curve(
			{ gutter[15], gutter[15] + v3(0.6, -1.2, 0.3), v3(-7, 6.2, 11), v3(-7, 3.2, 11.1), v3(-7.5, 2.7, 11.1) },
			4
		),
		0.24,
		7,
		c(112, 128, 142)
	)
	b:shade({ low = 0.86, high = 1.05, under = 0.1, grain = 0.09 })
	return b
end

function Make.barrel(): Mesh.Builder
	local b = Mesh.new()
	b:lathe(
		{ v2(1.1, 0), v2(1.36, 1.2), v2(1.3, 2.5), v2(1.2, 2.5), v2(1.1, 2.3), v2(0, 2.3) },
		18,
		nil,
		{ HONEY, HONEY, HONEY, DARK, c(30, 44, 84), c(44, 66, 120) }
	)
	for _, y in { 0.5, 1.9 } do
		b:lathe({ v2(1.3 + y * 0.03, y), v2(1.42, y + 0.05), v2(1.42, y + 0.22), v2(1.3, y + 0.28) }, 18, nil, IRON)
	end
	b:shade({ low = 0.72, high = 1.04, grain = 0.1 })
	return b
end

-- the lamp hangs from its own hook: origin at the hook
function Make.lamp(): Mesh.Builder
	local b = Mesh.new()
	b:tube({ v3(0, 0, 0), v3(0, -1.2, 0) }, 0.06, 5, IRON)
	b:lathe({
		v2(1.5, -2.5),
		v2(1.56, -2.42),
		v2(1.3, -2.05),
		v2(0.7, -1.7),
		v2(0.36, -1.5),
		v2(0.3, -1.1),
		v2(0, -1.05),
	}, 24, nil, { CREAM, c(238, 176, 74), c(238, 176, 74), c(238, 176, 74), BRASS, BRASS, BRASS })
	b:lathe({ v2(0, -1.75), v2(0.7, -1.82), v2(1.3, -2.18), v2(1.5, -2.5) }, 24, nil, CREAM)
	return b
end

-- the sign: a round enamel plate on a bent pole; the plate is a part of its own and swings
function Make.pole(): Mesh.Builder
	local b = Mesh.new()
	b:tube(Mesh.curve({ v3(0, 0, 0), v3(0.12, 4, 0.1), v3(0.4, 8, 0.05), v3(0.2, 11.6, 0) }, 6), 0.22, 9, CREAM)
	b:tube(
		Mesh.curve({ v3(0.2, 11.6, 0), v3(-0.1, 12.4, 0), v3(-0.1, 12.6, -1.4), v3(-0.1, 11.9, -2.4) }, 5),
		0.16,
		7,
		CREAM
	)
	b:blob(v3(0.6, 0.6, 0.6), 2, cf(0.2, 11.9, 0), BRASS)
	b:blob(v3(2.4, 0.9, 2.2), 2, cf(0, 0.05, 0), c(118, 128, 154), Mesh.rough(0.12, 1.4, 5))
	for i = 0, 3 do
		b:lathe(
			{ v2(0.3, 0), v2(0.3, 0.7) },
			9,
			cf(0.02 + i * 0.03, 1 + i * 1.4, 0.03),
			if i % 2 == 0 then CORAL else CREAM
		)
	end
	b:shade({ low = 0.75, high = 1.05, grain = 0.08 })
	return b
end
function Make.plate(): Mesh.Builder
	local b = Mesh.new()
	b:lathe(
		{ v2(0, -0.14), v2(1.62, -0.14), v2(1.8, 0), v2(1.62, 0.14), v2(0, 0.14) },
		32,
		cf(0, -2.1, 0) * ang(0, 0, pi / 2),
		{ CORAL, CORAL, CREAM, CORAL, CORAL }
	)
	b:tube({ v3(0, 0, 0), v3(0, -0.4, 0) }, 0.07, 5, IRON)
	return b
end

-- ---------------------------------------------------------------- what grows
local function blade(
	b: Mesh.Builder,
	foot: Vector3,
	a: number,
	tall: number,
	bend: number,
	wide: number,
	low: Color3,
	high: Color3
)
	local out, side = v3(cos(a), 0, sin(a)), v3(-sin(a), 0, cos(a))
	local ids = {}
	for i = 0, 3 do
		local t = i / 3
		local p = foot + out * bend * t * t + v3(0, tall * (t - 0.12 * t * t * bend), 0)
		local col = low:Lerp(high, t ^ 1.3)
		local w = side * wide * (1 - t) * (0.6 + t * 0.6)
		if i == 3 then
			ids[i] = { b:vert(p, col) }
		else
			ids[i] = { b:vert(p - w, col), b:vert(p + w, col) }
		end
	end
	for i = 0, 1 do
		local p, q = ids[i], ids[i + 1]
		b:quad(p[1], p[2], q[2], q[1])
		b:quad(p[2], p[1], q[1], q[2])
	end
	b:tri(ids[2][1], ids[2][2], ids[3][1])
	b:tri(ids[2][2], ids[2][1], ids[3][1])
	return ids[3][1]
end
function Make.grass(kind: number): Mesh.Builder
	local b = Mesh.new()
	local rng = Random.new(kind * 11)
	local LOW, HIGH = c(20, 52, 64), { c(110, 164, 128), c(134, 178, 140), c(92, 150, 132) }
	for i = 1, 30 do
		local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber() ^ 0.6 * 1.5
		local tall = rng:NextNumber(2, 3.6) * (if kind == 3 then 0.62 else 1)
		blade(
			b,
			v3(cos(a) * r, -0.05, sin(a) * r),
			a + rng:NextNumber(-0.9, 0.9),
			tall,
			rng:NextNumber(0.4, 1.5),
			0.1,
			LOW,
			HIGH[i % 3 + 1]
		)
	end
	if kind == 1 then
		-- plumes that take the light
		for _ = 1, 4 do
			local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber(0, 0.9)
			local foot = v3(cos(a) * r, 0, sin(a) * r)
			local top = foot + v3(cos(a) * 0.9, rng:NextNumber(4, 5.2), sin(a) * 0.9)
			local path = Mesh.curve({ foot, (foot + top) / 2 + v3(0, 0.5, 0), top }, 4)
			b:tube(path, 0.035, 4, c(150, 160, 120))
			for k = 0, 5 do
				local p = top - v3(cos(a) * 0.05, 0.24, sin(a) * 0.05) * k
				b:blob(v3(0.16 + k * 0.04, 0.42, 0.16 + k * 0.04), 1, cf(p), c(232, 214, 176))
			end
		end
	elseif kind == 2 then
		-- white flowers that have closed for the night
		for _ = 1, 5 do
			local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber(0.2, 1.4)
			local foot = v3(cos(a) * r, 0, sin(a) * r)
			local top = foot + v3(cos(a) * 0.4, rng:NextNumber(1.8, 2.8), sin(a) * 0.4)
			b:tube({ foot, top }, 0.03, 4, c(96, 150, 120))
			b:lathe({ v2(0.05, 0), v2(0.17, 0.16), v2(0.13, 0.42), v2(0, 0.56) }, 6, cf(top), c(246, 240, 226))
		end
	end
	return b
end

function Make.tree(): Mesh.Builder
	local b = Mesh.new()
	local BARK = c(116, 82, 78)
	-- the wind always comes from the same side
	b:tube(Mesh.curve({ v3(0, -0.6, 0), v3(-0.6, 4, 0.3), v3(0.6, 8.6, 0), v3(-1.4, 13, -0.6) }, 5), function(t)
		return 1.15 - t * 0.75
	end, 10, BARK)
	b:tube(Mesh.curve({ v3(0.2, 6.6, 0), v3(2.4, 8.6, 1), v3(3.2, 11, 2) }, 4), 0.34, 7, BARK)
	b:tube(Mesh.curve({ v3(0.4, 8, 0), v3(-3, 9.6, -0.6), v3(-6.4, 10, -1) }, 4), 0.3, 7, BARK)
	for i = 0, 3 do
		local a = i / 4 * 2 * pi + 0.4
		b:tube(
			Mesh.curve({
				v3(cos(a) * 0.7, 0.8, sin(a) * 0.7),
				v3(cos(a) * 1.8, 0.2, sin(a) * 1.8),
				v3(cos(a) * 3, -0.3, sin(a) * 3),
			}, 3),
			0.34,
			6,
			BARK
		)
	end
	local LEAF = { c(66, 128, 116), c(84, 148, 122), c(54, 110, 112), c(102, 160, 126) }
	for i, q in
		{
			{ -1.4, 15.4, -0.4, 9 },
			{ -5.6, 13, -1.4, 7.4 },
			{ -9.4, 11.2, -1, 5 },
			{ 3, 13.8, 1.8, 7 },
			{ 1, 12.4, -3.6, 6.4 },
			{ -2.6, 12, 3.4, 6.6 },
			{ 5.8, 11.4, 0.6, 4.4 },
			{ -5, 16.4, 1.4, 5 },
			{ 1.6, 17.6, -0.6, 5.4 },
		}
	do
		b:blob(
			v3(q[4] * 1.15, q[4] * 0.8, q[4]),
			3,
			cf(q[1], q[2], q[3]),
			LEAF[i % 4 + 1],
			Mesh.rough(0.13, 3.2, i * 3)
		)
	end
	b:shade({ low = 0.5, high = 1.16, under = 0.34, grain = 0.12, tint = c(20, 34, 96) })
	return b
end

function Make.stone(kind: number): Mesh.Builder
	local b = Mesh.new()
	b:blob(v3(2.7 + kind * 0.3, 0.62, 2.3), 2, cf(0, -0.12, 0), c(150, 154, 180), function(d)
		return Mesh.rough(0.09, 1.5, kind * 7)(d) * (if d.Y > 0.5 then 0.8 else 1)
	end)
	b:shade({ low = 0.6, high = 1.06, grain = 0.12, tint = c(27, 42, 92) })
	return b
end
function Make.rock(): Mesh.Builder
	local b = Mesh.new()
	b:blob(v3(9, 6.4, 7), 3, cf(0, 2, 0), c(124, 134, 168), Mesh.rough(0.16, 1.2, 21))
	b:blob(v3(4, 2.6, 3.4), 2, cf(4.4, 0.6, 1.8), c(112, 122, 158), Mesh.rough(0.16, 1.4, 4))
	b:blob(v3(5, 1.4, 4), 2, cf(-0.6, 4.7, 0), c(82, 136, 108), Mesh.rough(0.16, 1.8, 9))
	b:shade({ low = 0.55, high = 1.1, grain = 0.1, tint = c(27, 42, 92) })
	return b
end
-- a small lantern on a stick for whoever waits farther away
function Make.lantern(): Mesh.Builder
	local b = Mesh.new()
	b:tube(
		Mesh.curve({ v3(0, -0.4, 0), v3(0.1, 2, 0.1), v3(-0.1, 3.6, 0), v3(-0.6, 4, 0), v3(-0.9, 3.7, 0) }, 4),
		0.09,
		6,
		DARK
	)
	b:lathe({ v2(0.5, 0), v2(0.56, 0.1), v2(0.42, 0.16) }, 10, cf(-0.9, 2.1, 0), IRON)
	b:lathe({ v2(0.5, 0), v2(0.56, 0.1), v2(0.2, 0.5), v2(0.08, 0.7) }, 10, cf(-0.9, 2.95, 0), IRON)
	return b
end
function Make.box(): Mesh.Builder
	-- a telephone box nobody has painted for a while
	local b = Mesh.new()
	local red = c(214, 84, 72)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:box(v3(0.7, 9, 0.7), 0.18, cf(x * 2, 4.5, z * 2), red)
		end
	end
	b:box(v3(5, 1, 5), 0.3, cf(0, 0.4, 0), IRON)
	b:box(v3(5.3, 1.3, 5.3), 0.4, cf(0, 9.2, 0), red)
	b:blob(v3(4.6, 1.8, 4.6), 2, cf(0, 9.9, 0), red)
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			b:box(v3(4, 0.22, 0.28), 0.05, cf(0, 2.2 + i * 1.7, s * 2), red)
			b:box(v3(0.28, 0.22, 4), 0.05, cf(s * 2, 2.2 + i * 1.7, 0), red)
		end
		b:box(v3(0.2, 7, 0.2), 0.05, cf(s * 0.7, 5, 2), red)
		b:box(v3(0.2, 7, 0.2), 0.05, cf(2, 5, s * 0.7), red)
	end
	b:box(v3(1.4, 2, 0.8), 0.2, cf(0, 5, -1.4), IRON)
	b:shade({ low = 0.72, high = 1.05, grain = 0.1 })
	return b
end

-- ---------------------------------------------------------------- the land
Make.NEAR = { x0 = 10, x1 = 66, z0 = -52, z1 = 28 } -- fine ground with water in it; the wide land has a hole there
Make.POOLS = {
	{ 22.6, -16, 14, 10, 0.15 }, -- before the shelter: it shows the whole of it
	{ 17, -29, 9, 5, 0.7 },
	{ 20, -2.5, 9, 4.6, -0.4 },
	{ 33, 3, 9, 5, 0.2 },
	{ 41, -36, 9, 5, 0.5 },
	{ 52, -14, 7, 4, 0.1 },
}
-- height of the land over the ground of the stop
function Make.land(x: number, z: number): number
	local far = math.clamp((math.sqrt(((x - 48) / 74) ^ 2 + ((z + 18) / 78) ^ 2) - 0.9) / 1.3, 0, 1)
	if far <= 0 then
		return 0
	end
	local turn = math.atan2(z + 16, x - 6)
	-- to the left behind the shelter the land opens down to the water
	local open = math.exp(-((turn + 0.44) / 0.28) ^ 2)
	local h = far ^ 1.4 * (17 + noise(x * 0.014, z * 0.014, 2.5) * 34 + math.max(0, z) * 0.12) * (1 - open * 0.94)
	h += far * noise(x * 0.05, z * 0.05, 7) * 3
	-- the bank the big one walks on
	local bank = math.exp(-((x - 236) / 34) ^ 2) * math.clamp((40 - z) / 40, 0, 1)
	h += (3 - h) * bank
	-- and at its edges it goes under water
	local rim =
		math.max((x - 330) / 70, (-z - 168) / 40, (z - 118) / 46, if x < 40 then (math.abs(z + 16) - 96) / 26 else -1)
	return h - math.clamp(rim, 0, 1.4) * (h + 9)
end
local GRASS, GRASS2, PATH = c(52, 104, 98), c(80, 134, 108), c(142, 132, 142)
function Make.soil(x: number, z: number): Color3
	local n = noise(x * 0.09, z * 0.09, 4.4) + noise(x * 0.31, z * 0.31, 8) * 0.4
	local col = GRASS:Lerp(GRASS2, math.clamp(0.4 + n, 0, 1))
	-- where people have walked
	local way = math.abs(z + 16.4 + noise(x * 0.12, 1.7) * 3) - 2.2 - noise(x * 0.3, z * 0.3, 2) * 1.6
	if x < 36 then
		way = math.min(way, math.max(math.abs(z + 17) - 9.5, 25 - x))
		col = col:Lerp(PATH, math.clamp(0.75 - way * 0.4, 0, 0.92))
	end
	return col
end
function Make.ground(): (Mesh.Builder, Mesh.Builder, Mesh.Builder)
	local a = Make.NEAR
	return Pools.floor({ x0 = a.x0, x1 = a.x1, z0 = a.z0, z1 = a.z1, big = 2, paint = Make.soil }, G, Make.POOLS)
end
function Make.wide(): Mesh.Builder
	local b = Mesh.new()
	local a = Make.NEAR
	local S = 8
	local X0, Z0, NX, NZ = 10, -212, 50, 47
	local ids = {}
	for i = 0, NX do
		for k = 0, NZ do
			local x, z = X0 + i * S, Z0 + k * S
			local h = Make.land(x, z)
			local col = Make.soil(x, z)
			local far = math.clamp((x - 90) / 220, 0, 1)
			col = col:Lerp(c(58, 84, 132), far * 0.6)
			if h < -1 then
				col = c(120, 116, 132)
			end
			ids[i * 100 + k] = b:vert(v3(x, G + h - 0.03, z), col)
		end
	end
	for i = 0, NX - 1 do
		for k = 0, NZ - 1 do
			local x, z = X0 + i * S, Z0 + k * S
			if not (x >= a.x0 and x + S <= a.x1 and z >= a.z0 and z + S <= a.z1) then
				b:quad(ids[i * 100 + k], ids[i * 100 + k + 1], ids[i * 100 + 101 + k], ids[i * 100 + 100 + k])
			end
		end
	end
	return b
end

type Recipe = { make: () -> Mesh.Builder, o: Mesh.BuildOptions, dress: boolean? }
Make.RECIPES = {
	walls = { make = Make.walls, o = { smooth = 35, material = Mat.WoodPlanks, uv = 6 } },
	bench = { make = Make.bench, o = { smooth = 55, material = Mat.SmoothPlastic } },
	roof = { make = Make.roof, o = { smooth = 55, material = Mat.Metal, uv = 6 } },
	barrel = { make = Make.barrel, o = { smooth = 40, material = Mat.Wood, uv = 4 } },
	lamp = { make = Make.lamp, o = { smooth = 60, material = Mat.SmoothPlastic } },
	pole = { make = Make.pole, o = { smooth = 50, material = Mat.SmoothPlastic } },
	plate = { make = Make.plate, o = { smooth = 40, material = Mat.SmoothPlastic } },
	tree = { make = Make.tree, o = { smooth = 65, material = Mat.SmoothPlastic, uv = 5 }, dress = true },
	rock = { make = Make.rock, o = { smooth = 45, material = Mat.Slate, uv = 6 } },
	lantern = { make = Make.lantern, o = { smooth = 50, material = Mat.Metal } },
	box = { make = Make.box, o = { smooth = 35, material = Mat.Wood, uv = 6 } },
	wide = { make = Make.wide, o = { smooth = 80, material = Mat.SmoothPlastic, uv = 14 }, dress = true },
} :: { [string]: Recipe }
for i = 1, 3 do
	Make.RECIPES["grass" .. i] = {
		make = function()
			return Make.grass(i)
		end,
		o = { smooth = 180, material = Mat.SmoothPlastic },
	}
	Make.RECIPES["stone" .. i] = {
		make = function()
			return Make.stone(i)
		end,
		o = { smooth = 50, material = Mat.Slate, uv = 5 },
	}
end
-- these are also needed upside down, for the water
Make.UNDER = { "walls", "bench", "roof" }

return Make
