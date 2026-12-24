--!strict
--!native
-- The valley: grass that has grown over the giants of long ago. Every shape is drawn here, and so is where it
-- stands, so the whole place can be looked at outside the engine too. Colours: docs/style-storybook.md.
local Craft = require(script.Parent.Parent.Kit.Craft)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

type B = Mesh.Builder
local at = CFrame.new
local rot = CFrame.Angles
local pi = math.pi
local V = Vector3.new
local V2 = Vector2.new
local form, plate, turn, oct, mul = Craft.form, Craft.plate, Craft.turn, Craft.oct, Craft.mul
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Valley = {}

local STONE, STONE2 = rgb(244, 230, 196), rgb(214, 198, 164)
local ENAMEL, FADED = rgb(250, 240, 212), rgb(128, 194, 190)
local SHADE = rgb(66, 78, 84)
local MOSS, MOSS2 = rgb(158, 196, 82), rgb(84, 140, 66)
local LEAF, LEAF2 = rgb(176, 214, 86), rgb(62, 132, 78)
local BARK, BARK2 = rgb(146, 108, 78), rgb(92, 70, 58)
local GRASS, GRASS2, PATH = rgb(154, 192, 84), rgb(98, 150, 72), rgb(222, 204, 156)

local DOWN = rot(-pi / 2, 0, 0)
local OUT = rot(0, -pi / 2, 0)
local ZFW = rot(-pi / 2, 0, 0)
local XAX = rot(0, 0, -pi / 2)

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- ---------------------------------------------------------------- the lie of the land
-- A bowl with one way out to the north, where the sleeper sits in front of the sky.
function Valley.hill(x: number, z: number): number
	local r = math.max(math.abs(x), math.abs(z)) * 0.55 + math.sqrt(x * x + z * z) * 0.45
	local rise = smooth(150, 420, r)
	if rise <= 0 then
		return 0
	end
	local n = math.noise(x * 0.006, z * 0.006, 3.3) * 0.7 + math.noise(x * 0.017, z * 0.017, 9.1) * 0.22
	local h = rise * (40 + n * 66) + smooth(420, 900, r) * (90 + n * 120)
	local gap = if z < 0
		then math.exp(-((x + 4) / 165) ^ 2) * smooth(-90, -200, z) * (1 - smooth(-560, -900, z) * 0.6)
		else 0
	return math.max(0, h * (1 - gap * 0.98))
end
local hill = Valley.hill

-- Where feet have worn the grass away: from the south, past the middle, to the pool.
local function worn(x: number, z: number): number
	local lane = math.abs(x - math.sin(z * 0.022) * 15) - math.noise(x * 0.05, z * 0.05, 2) * 7
	local way = 1 - smooth(6, 17, lane)
	local ring = 1 - smooth(25, 44, math.sqrt(x * x + (z + 6) * (z + 6)) + math.noise(x * 0.06, z * 0.06, 8) * 16)
	return math.max(way * smooth(-205, -165, z), ring * 0.9)
end

function Valley.ground(x: number, z: number): Color3
	local n = math.noise(x * 0.012, z * 0.012, 1.7) + math.noise(x * 0.045, z * 0.045, 4.4) * 0.45
	local c = GRASS:Lerp(GRASS2, math.clamp(n * 0.9 + 0.42, 0, 1))
	-- broad patches with an edge you can see: sunny moss, and cool clover where the shade was
	c = c:Lerp(rgb(176, 200, 92), smooth(0.16, 0.3, math.noise(x * 0.021, z * 0.021, 6.2)) * 0.6)
	c = c:Lerp(rgb(80, 134, 72), smooth(0.14, 0.26, math.noise(x * 0.026 + 9, z * 0.026, 2.8)) * 0.65)
	c = c:Lerp(PATH, worn(x, z) * 0.8)
	-- damp and darker round the pool
	local pool = math.sqrt((x + 4) ^ 2 + ((z + 205) * 1.2) ^ 2)
	return c:Lerp(rgb(104, 156, 92), (1 - smooth(48, 90, pool)) * 0.7)
end

-- ---------------------------------------------------------------- growing things
local function normalsOf(b: B): { Vector3 }
	local out = table.create(#b.p, Vector3.zero)
	for i = 1, #b.f, 3 do
		local a, c, d = b.f[i], b.f[i + 1], b.f[i + 2]
		local n = (b.p[c] - b.p[a]):Cross(b.p[d] - b.p[a])
		out[a] += n
		out[c] += n
		out[d] += n
	end
	return out
end
-- Moss wherever rain would stay: the more a face looks up, the greener. Also rain streaks down the sides.
local function grown(b: B, much: number, seed: number, scale: number?)
	local k = 1 / (scale or 1)
	for i, n in normalsOf(b) do
		local p = b.p[i] * k
		local up = if n.Magnitude > 1e-6 then n.Unit.Y else 0
		local wild = math.noise(p.X * 0.35 + seed, p.Y * 0.35, p.Z * 0.35)
			+ math.noise(p.X * 1.1, p.Y * 1.1 + seed, p.Z * 1.1) * 0.4
		local t = smooth(0.5 - much * 0.5, 0.86 - much * 0.5, up * 0.75 + wild * 0.6)
		local c = b.c[i]
		if up < 0.5 then
			local streak = math.clamp(math.noise(p.X * 1.6 + seed, p.Y * 0.12, p.Z * 1.6) * 1.6 - 0.2, 0, 1)
			c = c:Lerp(Color3.new(c.R * 0.72, c.G * 0.78, c.B * 0.7), streak * 0.7)
		end
		local lum = (c.R + c.G + c.B) / 3
		local g = MOSS2:Lerp(MOSS, math.clamp(0.45 + wild * 0.9 + up * 0.25, 0, 1))
		b.c[i] = c:Lerp(Craft.mul(g, 0.45 + lum * 0.65), t * 0.96)
	end
end
-- `out` is the way its good side should look
local function leaf(b: B, p: Vector3, along: Vector3, side: Vector3, size: number, c: Color3, out: Vector3?)
	-- an ivy leaf: broad shoulders, a long point and a fold down the middle
	local fold = (out or V(0, 1, 0)) * size * 0.1
	local a, m = b:vert(p, mul(c, 0.7)), b:vert(p + along * size * 0.45 - fold, mul(c, 0.86))
	local l, r =
		b:vert(p + along * size * 0.26 + side * size * 0.42, c), b:vert(p + along * size * 0.26 - side * size * 0.42, c)
	local t = b:vert(p + along * size * 1.15, mul(c, 1.14))
	if out and side:Cross(along):Dot(out) > 0 then
		l, r = r, l
	end
	b:tri(a, r, m)
	b:tri(r, t, m)
	b:tri(t, l, m)
	b:tri(l, a, m)
end
-- Cushions of moss: {x, y, z, width, height, depth}. A soft dome with a lobed edge that droops.
local PROFILE = { { 0.34, 0.97 }, { 0.62, 0.84 }, { 0.84, 0.58 }, { 0.98, 0.18 }, { 1, -0.3 }, { 0.86, -0.75 } }
local function cushions(b: B, list: { { number } }, seed: number)
	for i, c in list do
		local mid, w, h, d = V(c[1], c[2] - c[5] * 0.12, c[3]), c[4] / 2, c[5] * 0.7, c[6] / 2
		local n = 16
		local top = b:vert(mid + V(0, h, 0), MOSS)
		local last: { number } = {}
		for row, q in PROFILE do
			local ids = table.create(n, 0)
			for k = 1, n do
				local a = k / n * 2 * pi
				local lobes = 1
					+ (math.sin(a * 3 + seed + i) * 0.1 + math.sin(a * 5 + i * 2.3) * 0.08) * (0.3 + q[1] * 0.7)
				local x, z = math.cos(a) * q[1] * lobes, math.sin(a) * q[1] * lobes
				local bump = math.noise(x * 2.4 + seed, i * 3.1, z * 2.4) * 0.3
				local t = math.clamp(q[2] + bump, 0, 1)
				ids[k] = b:vert(mid + V(x * w, (q[2] + bump * q[2]) * h, z * d), MOSS2:Lerp(MOSS, 0.15 + t * 0.85))
			end
			for k = 1, n do
				local j = k % n + 1
				if row == 1 then
					b:tri(top, ids[j], ids[k])
				else
					b:quad(last[k], last[j], ids[j], ids[k])
				end
			end
			last = ids
		end
		-- small leaves that break up the edge
		local r = Random.new(seed * 10 + i)
		for k = 1, 14 do
			local a = k / 14 * 2 * pi + r:NextNumber(-0.2, 0.2)
			local way = V(math.cos(a), 0, math.sin(a))
			local spot = mid + V(way.X * w * 0.9, h * r:NextNumber(0.2, 0.7), way.Z * d * 0.9)
			local go = (way + V(0, r:NextNumber(-0.7, 0.4), 0)).Unit
			leaf(
				b,
				spot,
				go,
				V(-way.Z, 0.3, way.X).Unit,
				r:NextNumber(0.7, 1.15),
				MOSS2:Lerp(MOSS, r:NextNumber(0.3, 1)),
				V(way.X * 0.4, 1, way.Z * 0.4)
			)
		end
	end
end
-- Ivy that hangs down a face: one stem, leaves in pairs that get smaller towards the end.
local function strand(b: B, from: Vector3, out: Vector3, len: number, seed: number, fat: number)
	local r = Random.new(seed)
	local pts = {}
	local across = out:Cross(Vector3.yAxis).Unit
	local n = math.max(4, math.floor(len / 0.8))
	for i = 0, n do
		local t = i / n
		table.insert(
			pts,
			from
				+ V(0, -len * t, 0)
				+ across * (math.sin(i * 0.8 + seed) * 0.35 + t * math.sin(seed * 2.3) * 1.2)
				+ out * (0.3 + 0.08 * math.sin(i * 1.7))
		)
	end
	b:tube(pts, 0.09, 4, MOSS2)
	for i = 1, #pts do
		local fall = 1 - (i - 1) / #pts * 0.45
		for s = -1, 1, 2 do
			leaf(
				b,
				pts[i] + out * 0.08,
				(across * s * r:NextNumber(0.6, 1.2) + V(0, r:NextNumber(-0.9, -0.2), 0) + out * 0.25).Unit,
				(across * s * 0.5 + V(0, 0.9, 0) + out * 0.2).Unit,
				r:NextNumber(0.75, 1.5) * fall * fat,
				LEAF2:Lerp(LEAF, r:NextNumber(0.25, 0.95)),
				out
			)
		end
	end
end
-- Three strands of different length that cross each other.
local function vine(b: B, from: Vector3, out: Vector3, len: number, seed: number)
	local across = out:Cross(Vector3.yAxis).Unit
	strand(b, from, out, len, seed, 1.1)
	strand(b, from + across * 0.9, out, len * 0.62, seed + 31, 0.95)
	if len < 6 then
		return
	end
	strand(b, from - across * 1.1 + V(0, 0.1, 0), out, len * 0.42, seed + 57, 0.85)
end
-- A flower: petals around a button, facing up and a little to one side.
local function flower(b: B, foot: Vector3, h: number, size: number, c: Color3, r: Random)
	local top = foot + V(r:NextNumber(-0.3, 0.3), h, r:NextNumber(-0.3, 0.3))
	b:tube({ foot, foot:Lerp(top, 0.5) + V(0.06, 0, 0.05), top }, 0.05, 3, MOSS2)
	local f = at(top) * rot(r:NextNumber(-0.5, 0.5), r:NextNumber(-3, 3), r:NextNumber(-0.5, 0.5))
	local mid = b:vert(f * V(0, 0.06, 0), rgb(255, 214, 90))
	for i = 0, 4 do
		local a = i / 5 * 2 * pi
		local p = b:vert(f * V(math.cos(a - 0.5) * size, 0.1, math.sin(a - 0.5) * size), c)
		local q = b:vert(f * V(math.cos(a + 0.5) * size, 0.1, math.sin(a + 0.5) * size), mul(c, 0.9))
		b:tri(mid, q, p)
	end
end
local function tuft(seed: number, blades: number, blooms: number, reach: number): B
	local b, r = Mesh.new(), Random.new(seed)
	for _ = 1, blades do
		local a, d = r:NextNumber(0, 2 * pi), math.sqrt(r:NextNumber()) * reach
		local p = V(math.cos(a) * d, -0.15, math.sin(a) * d)
		local h = r:NextNumber(0.9, 1.9) * (1.15 - d / reach * 0.5)
		local yaw = r:NextNumber(0, 2 * pi)
		local side, lean =
			V(math.cos(yaw), 0, math.sin(yaw)) * 0.17, V(-math.sin(yaw), 0, math.cos(yaw)) * h * r:NextNumber(0.1, 0.5)
		local c = GRASS2:Lerp(LEAF, r:NextNumber())
		local v1, v2 = b:vert(p - side, mul(c, 0.72)), b:vert(p + side, mul(c, 0.72))
		local v3, v4 =
			b:vert(p - side * 0.8 + lean * 0.35 + V(0, h * 0.6, 0), c),
			b:vert(p + side * 0.8 + lean * 0.35 + V(0, h * 0.6, 0), c)
		local v5 = b:vert(p + lean + V(0, h, 0), mul(c, 1.2))
		b:quad(v1, v2, v4, v3)
		b:tri(v3, v4, v5)
	end
	local tones = { rgb(255, 250, 238), rgb(255, 224, 120), rgb(246, 170, 196), rgb(176, 190, 255) }
	for i = 1, blooms do
		local a, d = r:NextNumber(0, 2 * pi), math.sqrt(r:NextNumber()) * reach * 0.8
		flower(
			b,
			V(math.cos(a) * d, 0, math.sin(a) * d),
			r:NextNumber(1.2, 2.1),
			r:NextNumber(0.16, 0.26),
			tones[(seed + i // 3) % 4 + 1],
			r
		)
	end
	return b
end

type Clump = { p: Vector3, r: number }
local function crown(b: B, clumps: { Clump }, detail: number, cards: number, seed: number)
	local r = Random.new(seed)
	local lo: number, hi: number = math.huge, -math.huge
	for _, c in clumps do
		lo = math.min(lo, c.p.Y - c.r)
		hi = math.max(hi, c.p.Y + c.r)
	end
	local function tone(p: Vector3, up: number): Color3
		local t = math.clamp(
			(p.Y - lo) / (hi - lo) * 0.62 + up * 0.36 + math.noise(p.X * 0.16, p.Y * 0.16, p.Z * 0.16 + seed) * 0.34,
			0,
			1
		)
		return LEAF2:Lerp(LEAF, t * t * 0.55 + t * 0.45)
	end
	for i, c in clumps do
		local base = #b.p
		b:blob(
			V(c.r * 2, c.r * 1.7, c.r * 2),
			detail,
			at(c.p) * rot(0, i * 1.7, 0),
			nil,
			Mesh.rough(0.13, 2.4, seed + i)
		)
		for k = base + 1, #b.p do
			b.c[k] = tone(b.p[k], (b.p[k] - c.p).Unit.Y)
		end
		for _ = 1, cards do
			local y = r:NextNumber(-0.5, 1)
			local a = r:NextNumber(0, 2 * pi)
			local q = math.sqrt(1 - y * y)
			local d = V(math.cos(a) * q, y, math.sin(a) * q)
			local p = c.p + V(d.X, d.Y * 0.85, d.Z) * c.r * 0.98
			local side = (d:Cross(Vector3.yAxis) + V(0.01, 0, 0)).Unit
			local go = (d * 0.7 + side * r:NextNumber(-0.8, 0.8) + V(0, r:NextNumber(-0.6, 0.3), 0)).Unit
			leaf(b, p, go, side, c.r * r:NextNumber(0.24, 0.38), mul(tone(p, d.Y), r:NextNumber(0.96, 1.16)), d)
		end
	end
end
-- Light on leaves comes from the middle of their crown, not from every little face.
local function softly(clumps: { Clump }, trunk: number): (Vector3, Vector3) -> Vector3
	return function(p: Vector3, n: Vector3): Vector3
		if p.Y < trunk and math.sqrt(p.X * p.X + p.Z * p.Z) < 5 then
			return n
		end
		local best, near = Vector3.yAxis, math.huge
		for _, c in clumps do
			local d = p - c.p
			local k = d.Magnitude / c.r
			if k < near and d.Magnitude > 0.01 then
				best, near = d.Unit, k
			end
		end
		return (best * 0.8 + n * 0.2 + V(0, 0.25, 0)).Unit
	end
end
local OAK: { Clump } = {
	{ p = V(0, 40, 0), r = 11 },
	{ p = V(11, 34, 3), r = 8.5 },
	{ p = V(-11, 35, 2), r = 9 },
	{ p = V(3, 34, -11), r = 8 },
	{ p = V(-3, 33, 11), r = 8.5 },
	{ p = V(5, 47, 2), r = 7.5 },
}
local TREE: { Clump } = {
	{ p = V(0, 21, 0), r = 8 },
	{ p = V(6.5, 17, 2), r = 6 },
	{ p = V(-6, 17.5, -2), r = 6.4 },
	{ p = V(1, 27, 1), r = 5.6 },
}
local FAR: { Clump } = {
	{ p = V(0, 17, 0), r = 9 },
	{ p = V(7, 14, 2), r = 6.5 },
	{ p = V(-6, 15, -3), r = 7 },
	{ p = V(0, 24, 0), r = 6 },
}
local BUSH: { Clump } =
	{ { p = V(0, 1.6, 0), r = 2.6 }, { p = V(2.6, 1.2, 0.6), r = 1.9 }, { p = V(-2.2, 1.1, 1), r = 1.8 } }

local function trunk(b: B, h: number, r0: number, r1: number, seed: number)
	local pts = {}
	for i = 0, 6 do
		local t = i / 6
		table.insert(pts, V(math.sin(t * 2.4 + seed) * r0 * 0.3 * t, h * t, math.cos(t * 2 + seed) * r0 * 0.22 * t))
	end
	b:tube(pts, function(t: number): number
		return r1 + (r0 - r1) * (1 - t) ^ 1.6 + r0 * 0.42 * math.max(0, 1 - t * 7)
	end, 10, BARK)
	for i = 0, 5 do -- roots
		local a = i / 6 * 2 * pi + seed
		local d = V(math.cos(a), 0, math.sin(a))
		b:tube(
			{ d * r0 * 0.6 + V(0, r0 * 1.3, 0), d * r0 * 1.2 + V(0, r0 * 0.5, 0), d * r0 * 1.9 + V(0, -0.3, 0) },
			function(t: number): number
				return r0 * (0.42 - 0.26 * t)
			end,
			6,
			BARK
		)
	end
	b:paint(function(p: Vector3, c: Color3): Color3
		local a = math.atan2(p.Z, p.X)
		local ridge = math.noise(math.cos(a) * 3, p.Y * 0.12, math.sin(a) * 3 + seed)
		return c:Lerp(BARK2, math.clamp(ridge * 1.4 + 0.35, 0, 1))
	end)
end

-- ---------------------------------------------------------------- what the giants left behind
-- A piece of arm armour, 10 x 10 x 24, lying where it fell. Origin at the foot.
local function casing(b: B)
	form(b, at(0, 5, 12), {
		{ 0, 9.2, 9.4 },
		{ 1.4, 10, 10 },
		{ 11, 10.2, 10.2 },
		{ 21, 10, 10 },
		{ 24, 9, 9.2 },
	}, ENAMEL, { r = 2.4, bevel = 0.7, seg = 3, cuts = { 3.6, 17.4 }, face = 0.93 })
	-- a band of old colour, two hatches, and the open end with its ring
	form(
		b,
		at(0, 5, 7.4),
		{ { 0, 10.36, 10.36 }, { 3.6, 10.44, 10.44 } },
		FADED,
		{ r = 2.5, bevel = 0.12, seg = 3, face = 0.93 }
	)
	for s = -1, 1, 2 do
		plate(
			b,
			at(s * 5.1, 5, -1) * rot(0, -s * pi / 2, 0),
			oct(6.4, 5, 1.2),
			0.5,
			ENAMEL,
			{ bevel = 0.2, line = 0.4, round = 0.6 }
		)
		for i = -1, 1, 2 do
			Craft.rivet(b, at(s * 5.3, 5, -1 + i * 2.4) * rot(0, 0, -s * pi / 2), 0.36, rgb(214, 172, 104))
		end
		turn(b, at(0, 5, s * 11.8) * rot(s * pi / 2, 0, 0), {
			{ 3.4, 0 },
			{ 3.9, 0.3 },
			{ 3.9, 0.9 },
			{ 3.2, 1.0 },
			{ 2.9, 0.3, SHADE },
			{ 0, 0.3, SHADE },
		}, 18, rgb(206, 166, 104))
	end
	for i = 0, 2 do
		Craft.drum(b, at(-1.4 + i * 1.4, 5 + (i % 2) * 1.2 - 0.6, -12.2) * ZFW, 0.6, 1.2, SHADE, rgb(206, 166, 104), 10)
	end
end
-- A course of big cut stones, 10 x 10 x 24.
local function plinth(b: B)
	local r = Random.new(4)
	for row = 0, 2 do
		local y = 1.68 + row * 3.33
		local n = if row % 2 == 0 then 3 else 4
		for i = 1, n do
			local len = 24 / n
			local z = -12 + (i - 0.5) * len
			local tone = STONE:Lerp(STONE2, r:NextNumber(0, 0.7))
			form(b, at(r:NextNumber(-0.15, 0.15), y, z + len / 2 - 0.08), {
				{ 0, 9.9, 3.24 },
				{ len / 2, 10.1, 3.3 },
				{ len - 0.16, 9.9, 3.24 },
			}, tone, { r = 0.5, bevel = 0.36, seg = 1, face = 0.94 })
		end
	end
end
-- One finger of a giant, 6 x 6 x 18.
local function finger(b: B)
	form(
		b,
		at(0, 3, 9),
		{ { 0, 5.0, 5.0 }, { 1, 6, 6 }, { 5.6, 6.1, 6.1 }, { 6.6, 5.2, 5.2 } },
		ENAMEL,
		{ r = 1.9, bevel = 0.6, seg = 3, face = 0.93, cuts = { 1.9 } }
	)
	form(
		b,
		at(0, 3, 2.0),
		{ { 0, 5.2, 5.2 }, { 0.8, 5.9, 5.9 }, { 4.6, 5.8, 5.8 }, { 5.4, 5.0, 5.0 } },
		ENAMEL,
		{ r = 1.9, bevel = 0.5, seg = 3, face = 0.93 }
	)
	form(
		b,
		at(0, 2.9, -3.9),
		{ { 0, 5.0, 5.0 }, { 0.8, 5.7, 5.7 }, { 3.4, 5.4, 5.3 }, { 5.0, 3.8, 3.8, 0, -0.4 } },
		FADED,
		{ r = 2.1, bevel = 0.8, seg = 3, face = 0.93 }
	)
	-- the dark sleeves inside the two knuckles
	form(b, at(0, 3, 3), { { 0, 5.3, 5.3 }, { 1.6, 5.3, 5.3 } }, SHADE, { r = 1.8, bevel = 0.1, seg = 3 })
	form(b, at(0, 3, -2.9), { { 0, 5.1, 5.1 }, { 1.6, 5.1, 5.1 } }, SHADE, { r = 1.8, bevel = 0.1, seg = 3 })
end
-- A knee cap with the ground grown up around it, 6.4 x 4.6 x 13.
local function shield(b: B)
	form(b, at(0, -0.6, 0) * rot(pi / 2, 0, 0), {
		{ 0, 6.6, 13.2 },
		{ 1.8, 6.6, 13 },
		{ 3.8, 5.6, 11.2 },
		{ 5.1, 3.2, 7.4 },
	}, ENAMEL, { r = 2.6, bevel = 0.7, seg = 3, cuts = { 1.6 }, face = 0.93 })
	plate(
		b,
		at(0, 4.5, 0) * rot(pi / 2, 0, 0),
		oct(2.2, 5.6, 0.7),
		0.4,
		FADED,
		{ bevel = 0.16, line = 0.24, round = 0.4 }
	)
end
local BRONZE = rgb(206, 160, 92)
-- A half-buried hand, palm down, 10 x 10 x 24: the giant let go of something here.
local function grasp(b: B)
	form(
		b,
		at(0, 4.3, 12.4),
		{ { 0, 6.6, 7.4 }, { 1, 7.4, 8.2 }, { 3.4, 7.4, 8.2 } },
		SHADE,
		{ r = 3, bevel = 0.4, seg = 3 }
	)
	form(b, at(0, 4.5, 11.4), { { 0, 8.2, 8.8 }, { 1.6, 8.4, 9 } }, BRONZE, { r = 3, bevel = 0.4, seg = 3 })
	form(b, at(0, 4.4, 9.6), {
		{ 0, 8.6, 8.8 },
		{ 2.4, 10, 10.2, 0, 0.2 },
		{ 7.6, 10.4, 10.6, 0, 0.3 },
		{ 10, 9.6, 9.2, 0, 0.1 },
	}, ENAMEL, { r = 3, bevel = 1.0, seg = 3, face = 0.93, cuts = { 1.8 } })
	plate(
		b,
		at(0, 9.7, 4.8) * rot(pi / 2, 0, 0),
		oct(5.6, 5, 1.4),
		0.7,
		FADED,
		{ bevel = 0.24, line = 0.4, round = 0.8 }
	)
	b:blob(V(9, 7, 12), 2, at(0, 0.6, -4), rgb(96, 108, 74)) -- the earth it closed on
	for i = 0, 2 do -- the rods that once moved it
		local a = i / 3 * 2 * pi + 0.5
		b:lathe(
			{ V2(0.9, 0), V2(0.9, 1.1), V2(0.6, 1.3), V2(0, 1.3) },
			10,
			at(math.cos(a) * 1.9, 4.4 + math.sin(a) * 1.9, 12.2) * rot(pi / 2, 0, 0),
			BRONZE
		)
	end
	for i = 0, 3 do
		local x = -3.9 + i * 2.6
		local lift = if i == 0 then -0.5 elseif i == 3 then -0.9 else 0
		b:lathe(
			{ V2(1.2, -1.24), V2(1.7, -1.1), V2(1.7, 1.1), V2(1.2, 1.24) },
			12,
			at(x, 7.6 + lift, -0.6) * XAX,
			BRONZE
		)
		b:box(V(2.5, 3.1, 6.2), 0.8, at(x, 7.8 + lift, -0.6) * rot(0.1, 0, 0) * at(0, 0, -3), Craft.mul(ENAMEL, 0.95))
		b:lathe({ V2(1, -1.24), V2(1.5, -1.1), V2(1.5, 1.1), V2(1, 1.24) }, 12, at(x, 8.2 + lift, -6.9) * XAX, BRONZE)
		form(
			b,
			at(x, 8.0 + lift, -7.0) * rot(-0.95, 0, 0),
			{ { 0, 2.2, 2.6 }, { 1, 2.45, 2.9 }, { 4.6, 2.3, 2.6 } },
			ENAMEL,
			{
				r = 1.0,
				bevel = 0.5,
				seg = 1,
				hard = true,
				face = 0.93,
			}
		)
		form(
			b,
			at(x, 4.2 + lift, -9.6) * rot(-1.35, 0, 0),
			{ { 0, 2.1, 2.4 }, { 1, 2.4, 2.7 }, { 3, 2.2, 2.4 }, { 4.8, 1.2, 1.4 } },
			FADED,
			{
				r = 1.0,
				bevel = 0.5,
				seg = 1,
				hard = true,
				face = 0.93,
			}
		)
	end
	-- the thumb lies along its side
	for s = -1, 1, 2 do
		if s < 0 then
			form(b, at(-5.0, 3.6, 6) * rot(-0.12, 0.3, 0), { { 0, 3, 3.6 }, { 1, 3.4, 4 }, { 5, 3.2, 3.6 } }, ENAMEL, {
				r = 1.4,
				bevel = 0.6,
				seg = 3,
				face = 0.93,
			})
			form(
				b,
				at(-6.4, 2.9, 0.8) * rot(-0.16, -0.12, 0),
				{ { 0, 2.8, 3.2 }, { 1, 3.1, 3.5 }, { 3, 2.8, 3 }, { 5, 1.6, 1.8 } },
				FADED,
				{
					r = 1.3,
					bevel = 0.6,
					seg = 3,
					face = 0.93,
				}
			)
		end
	end
end
-- A bent knee, 10 x 10 x 24, with room on top for the tree that grows out of it.
local function bentKnee(b: B)
	form(b, at(0, 3.6, 13) * rot(0.16, 0, 0), {
		{ 0, 7.4, 7 },
		{ 1.4, 8.8, 8.2 },
		{ 7.4, 9.4, 8.6 },
		{ 9.4, 8.4, 7.8 },
	}, ENAMEL, { r = 3, bevel = 0.9, seg = 3, face = 0.93, cuts = { 6.6 } })
	form(b, at(0, 5.2, -3) * rot(-0.22, 0, 0), {
		{ 0, 8.4, 7.8 },
		{ 2, 9.4, 8.6 },
		{ 7, 8.6, 7.6 },
		{ 9.4, 6.6, 5.4 },
	}, FADED, { r = 3, bevel = 0.9, seg = 3, face = 0.93, cuts = { 2.4 } })
	Craft.hinge(b, at(0, 5, 0) * XAX, 4.8, 10.4)
	for s = -1, 1, 2 do
		for i = 0, 5 do
			local a = i / 6 * 2 * pi
			Craft.rivet(b, at(s * 5.2, 5 + math.sin(a) * 3.3, math.cos(a) * 3.3) * rot(0, 0, -s * pi / 2), 0.4, BRONZE)
		end
	end
	-- the cap, split where the roots came through
	form(
		b,
		at(0, 8.2, 3.6) * rot(0.1, 0.06, 0.05),
		{ { 0, 6.4, 2.4 }, { 1, 7.4, 3 }, { 3, 7.4, 3 }, { 3.6, 6.8, 2.6 } },
		ENAMEL,
		{
			r = 1.2,
			bevel = 0.5,
			face = 0.93,
		}
	)
	form(
		b,
		at(0, 8.0, -1.2) * rot(-0.24, -0.08, 0),
		{ { 0, 6.8, 2.6 }, { 0.6, 7.4, 3 }, { 2.6, 7, 2.8 }, { 3.6, 5.6, 2 } },
		ENAMEL,
		{
			r = 1.2,
			bevel = 0.5,
			face = 0.93,
		}
	)
	for i = 0, 6 do
		local a = i / 7 * 2 * pi + 0.3
		b:tube(
			Mesh.curve({
				V(0, 11, 0.6),
				V(math.cos(a) * 2, 10, 0.6 + math.sin(a) * 2.2),
				V(math.cos(a) * 4.6, 7.4 + (i % 2), math.sin(a) * 5),
				V(math.cos(a) * 5.7, 2.4, math.sin(a) * 6.4),
			}, 3),
			function(t: number): number
				return 0.75 - t * 0.5
			end,
			6,
			BARK
		)
	end
end
-- A head sunk to the chin in the grass, asleep. 10 deep, 20 tall, 24 wide; it looks to -X.
local function dreamer(b: B)
	local f = at(0.2, 0, 0) * rot(0, pi / 2, 0) * rot(-0.06, 0, 0.1)
	form(b, f * at(0, 7.4, 4.8), {
		{ 0, 15, 17 },
		{ 2, 20.5, 22 },
		{ 6, 22.4, 23.6 },
		{ 8.6, 21, 22 },
		{ 9.8, 18, 19 },
	}, ENAMEL, { r = 8, bevel = 1.4, seg = 4, face = 0.93, cuts = { 2.6 } })
	form(b, f * at(0, 9.6, -3.9), { { 0, 17.6, 7 }, { 1.3, 16.6, 6.2 } }, SHADE, { r = 2.8, bevel = 0.5, seg = 3 })
	form(b, f * at(0, 14.4, -2.6) * rot(-0.14, 0, 0), {
		{ 0, 20.4, 3.4 },
		{ 1.4, 20, 4 },
		{ 3, 18, 3 },
	}, FADED, { r = 1.6, bevel = 0.8, seg = 3, face = 0.93 })
	form(b, f * at(0, 3.6, -3.4), { { 0, 15, 5 }, { 1.4, 14.6, 5 }, { 2.4, 12.6, 3.8 } }, ENAMEL, {
		r = 1.8,
		bevel = 0.7,
		seg = 3,
		face = 0.93,
	})
	local smile = {}
	for i = 0, 8 do
		local t = i / 8 * 2 - 1
		table.insert(smile, f * V(t * 3.6, 3.0 + t * t * 1.1, -5.75))
	end
	b:tube(smile, 0.3, 7, SHADE)
	for s = -1, 1, 2 do
		Craft.drum(b, f * at(s * 11.2, 9, 0) * rot(0, 0, -s * pi / 2), 4, 2.4, BRONZE, FADED, 24)
		local lid = {}
		for i = 0, 10 do
			local t = i / 10 * 2 - 1
			table.insert(lid, f * V(s * 4.3 + t * 2.9, 8.5 + t * t * 1.5, -5.35))
		end
		b:tube(lid, 0.42, 8, rgb(255, 236, 190))
	end
	turn(
		b,
		f * at(0, 18.2, 0.4),
		{ { 2.6, 0 }, { 2.7, 0.5 }, { 1.6, 1.2 }, { 0.7, 1.5 }, { 0.7, 2.4 }, { 0, 2.6 } },
		18,
		BRONZE
	)
end
-- One boot of a giant, 10 x 20 x 24, its toe to the south.
local function boot(b: B)
	form(
		b,
		at(0, 1.1, 12),
		{ { 0, 8, 2.4 }, { 2, 10.2, 2.6 }, { 21, 10.8, 2.6 }, { 24, 7.4, 2.2 } },
		SHADE,
		{ r = 0.8, bevel = 0.4 }
	)
	form(b, at(0, 5.2, 11.4), {
		{ 0, 7.6, 7 },
		{ 2, 9.6, 8.8 },
		{ 9, 10, 9.4, 0, 0.2 },
		{ 14, 10, 7.6, 0, -0.5 },
		{ 17, 10, 6.4, 0, -1 },
	}, ENAMEL, { r = 2.8, bevel = 1, seg = 3, face = 0.93 })
	form(b, at(0, 4.4, -4.6), {
		{ 0, 10.2, 6.6 },
		{ 2, 10.6, 6.8 },
		{ 5, 9.6, 5.6, 0, -0.4 },
		{ 7.2, 6.6, 3.8, 0, -1.1 },
	}, FADED, { r = 2.6, bevel = 1.1, seg = 3, face = 0.93 })
	form(b, at(0, 4.6, -4.2), { { 0, 10.6, 7.2 }, { 1.2, 10.7, 7.1 } }, BRONZE, { r = 2.7, bevel = 0.3, seg = 3 })
	Craft.hinge(b, at(0, 9.2, 5) * XAX, 2.9, 10.6)
	form(b, at(0, 19.6, 5.2) * rot(0.05, 0, 0.03) * DOWN, {
		{ 0, 8.2, 9 },
		{ 1.2, 9.6, 10.4 },
		{ 6, 9.2, 10 },
		{ 9.4, 7.8, 8.4 },
	}, ENAMEL, { r = 3.4, bevel = 0.9, seg = 3, face = 0.93, cuts = { 7.6 } })
	turn(b, at(0, 19.2, 5.2) * rot(0.05, 0, 0.03), {
		{ 3.4, 0 },
		{ 4.1, 0.2 },
		{ 4.1, 0.9 },
		{ 3.5, 1.1 },
		{ 3.2, 0.4, SHADE },
		{ 0, 0.3, SHADE },
	}, 24, BRONZE)
end
-- Earth and grass heaped against something that lies there, around a foot of 10 x 24.
local function mound(b: B)
	local n = 44
	local rows: { { number } } = {}
	for i, q in { { 0.86, 2.6 }, { 1.0, 2.1 }, { 1.22, 1.1 }, { 1.5, 0.36 }, { 1.86, -0.12 } } do
		local row = {}
		for k = 1, n do
			local a = k / n * 2 * pi
			local x, z = math.cos(a), math.sin(a)
			local e = 1 / (math.abs(x) ^ 4 + math.abs(z) ^ 4) ^ 0.25
			local wild = 0.62 + math.noise(x * 1.9, z * 1.9, 4.4) * 1.1
			local grow = (q[1] - 1) * 5.4
			local c =
				rgb(122, 116, 72):Lerp(GRASS2, math.clamp((i - 1) / 1.6 + wild * 0.4, 0, 1)):Lerp(GRASS, (i - 1) / 5)
			row[k] = b:vert(V(x * e * (5 + grow), q[2] * wild, z * e * (12 + grow)), c)
		end
		rows[i] = row
	end
	for i = 1, #rows - 1 do
		for k = 1, n do
			local j = k % n + 1
			b:quad(rows[i][j], rows[i + 1][j], rows[i + 1][k], rows[i][k])
		end
	end
end
-- What people built here, so that you see how big you are: a fence as high as a child, 12 long.
local function fence(b: B)
	local r = Random.new(3)
	for i = 0, 4 do
		local x = -6 + i * 3
		b:box(V(0.26, 2.2, 0.26), 0.05, at(x, 0.9, 0) * rot(0, 0, r:NextNumber(-0.08, 0.08)), BARK)
	end
	for y = 0, 1 do
		for i = 0, 3 do
			b:box(
				V(3.1, 0.24, 0.12),
				0.03,
				at(-4.5 + i * 3, 0.9 + y * 0.72, -0.16) * rot(0, 0, r:NextNumber(-0.07, 0.07)),
				BARK:Lerp(PATH, 0.5)
			)
		end
	end
end
-- Small white birds that sit in the grass.
local function flock(b: B)
	local r = Random.new(12)
	for _ = 1, 6 do
		local f = at(r:NextNumber(-3.4, 3.4), 0.42, r:NextNumber(-3, 3)) * rot(0, r:NextNumber(-3, 3), 0)
		b:blob(V(0.46, 0.44, 0.8), 1, f, rgb(255, 252, 244))
		b:blob(V(0.32, 0.32, 0.32), 1, f * at(0, 0.32, -0.34), rgb(255, 252, 244))
		b:box(V(0.08, 0.08, 0.2), 0.01, f * at(0, 0.3, -0.56), rgb(240, 160, 70))
		b:box(V(0.3, 0.06, 0.4), 0.02, f * at(0, 0.06, 0.48) * rot(0.3, 0, 0), rgb(150, 170, 196))
	end
end
local function boulder(b: B, seed: number, size: Vector3)
	b:blob(size, 3, at(0, size.Y * 0.42, 0), STONE, function(d: Vector3): number
		local n = Mesh.rough(0.1, 1.5, seed)(d)
		-- flat faces, as if split along layers
		local q = math.max(math.abs(d.X), math.abs(d.Y) * 1.05, math.abs(d.Z))
		return n * (0.72 + 0.34 / math.max(q, 0.6) * 0.62)
	end)
	b:paint(function(p: Vector3, c: Color3): Color3
		local band = math.noise(p.X * 0.12, p.Y * 0.7 + seed, p.Z * 0.12)
		return c:Lerp(STONE2, math.clamp(band * 1.2 + 0.3, 0, 1))
	end)
end
local function wall(b: B) -- dry stone, 3 x 5 x 14
	local r = Random.new(9)
	for row = 0, 2 do
		local z = -7.1
		local h = 1.62
		while z < 6.4 do
			local len = math.min(r:NextNumber(2.2, 3.8), 7.1 - z)
			if len > 0.8 then
				form(
					b,
					at(r:NextNumber(-0.12, 0.12), 0.84 + row * h, z + len),
					{ { 0, 3.2 - row * 0.3, h }, { len - 0.06, 3.2 - row * 0.3, h } },
					STONE:Lerp(STONE2, r:NextNumber(0, 0.9)),
					{
						r = 0.4,
						bevel = 0.3,
						seg = 1,
						face = 0.94,
					}
				)
			end
			z += len
		end
	end
end
-- A giant's open hand, palm up, wrist to the south. 26 x 20 x 70 in all.
local function hand(b: B)
	form(
		b,
		at(0, 6, 35),
		{ { 0, 13, 11 }, { 3, 15, 13 }, { 18, 17, 14 }, { 21, 15, 12 } },
		ENAMEL,
		{ r = 5, bevel = 1.4, seg = 2, cuts = { 5 }, face = 0.93 }
	)
	turn(
		b,
		at(0, 6, 13.4) * rot(pi / 2, 0, 0),
		{ { 5, -1.6, SHADE }, { 6.4, -1, SHADE }, { 6.4, 1, SHADE }, { 5, 1.6, SHADE } },
		18,
		SHADE
	)
	form(
		b,
		at(0, 4, 11),
		{ { 0, 15, 8 }, { 4, 23, 9 }, { 17, 25, 9 }, { 21, 22, 7 } },
		ENAMEL,
		{ r = 3, bevel = 1.4, seg = 2, face = 0.93 }
	)
	plate(b, at(0, 8.6, 1) * rot(pi / 2, 0, 0), oct(15, 11, 3), 1.2, FADED, { bevel = 0.4, line = 0.8, round = 1.4 })
	for i = 0, 3 do
		local x = -9 + i * 6
		local up = 0.16 + (i % 2) * 0.1
		local f = at(x, 4.6, -9) * rot(up, (1.5 - i) * 0.07, 0)
		form(b, f, { { 0, 5.3, 5.3 }, { 10, 4.9, 4.9 } }, ENAMEL, { r = 1.7, bevel = 0.7, seg = 1, face = 0.93 })
		local g = f * at(0, 0.4, -10.4) * rot(0.62, 0, 0)
		form(b, g, { { 0, 4.9, 4.9 }, { 7, 4.4, 4.4 } }, ENAMEL, { r = 1.6, bevel = 0.6, seg = 1, face = 0.93 })
		form(
			b,
			g * at(0, 0.3, -7.4) * rot(0.6, 0, 0),
			{ { 0, 4.4, 4.4 }, { 1, 4.6, 4.6 }, { 5, 3.4, 3.4 } },
			FADED,
			{ r = 1.6, bevel = 0.8, seg = 1, face = 0.93 }
		)
	end
	local t = at(12, 5, 4) * rot(0.5, -0.8, 0)
	form(b, t, { { 0, 6.2, 6.2 }, { 9, 5.6, 5.6 } }, ENAMEL, { r = 2, bevel = 0.8, seg = 1, face = 0.93 })
	form(
		b,
		t * at(0, 0.3, -9.6) * rot(0.5, 0.2, 0),
		{ { 0, 5, 5 }, { 1.4, 5.4, 5.4 }, { 7, 3.8, 3.8 } },
		FADED,
		{ r = 1.8, bevel = 0.8, seg = 1, face = 0.93 }
	)
end
-- A pillar of cut stone, 8 x 44 x 10, and one arch of an old aqueduct (46 wide, 60 tall).
local function pillar(b: B)
	for i = 0, 7 do
		local w = 8.2 - i * 0.14
		form(
			b,
			at(0, i * 5.2 + 5.1, 0) * rot(0, (i % 3 - 1) * 0.03, 0) * DOWN,
			{ { 0, w, w + 1.6 }, { 5.1, w + 0.2, w + 1.8 } },
			STONE:Lerp(STONE2, (i * 0.37) % 1),
			{
				r = 0.8,
				bevel = 0.4,
				seg = 1,
				face = 0.94,
			}
		)
	end
	form(b, at(0, 44, 0) * DOWN, { { 0, 9.6, 11 }, { 2.4, 9, 10.4 } }, STONE, { r = 0.8, bevel = 0.5, face = 0.94 })
end
local function arch(b: B)
	for s = -1, 1, 2 do
		for i = 0, 3 do
			form(
				b,
				at(s * 19, i * 9 + 8.9, 0) * DOWN,
				{ { 0, 10.6 - i * 0.5, 11 - i * 0.4 }, { 8.8, 11 - i * 0.5, 11.4 - i * 0.4 } },
				STONE:Lerp(STONE2, (i * 0.41 + s * 0.2) % 1),
				{
					r = 0.9,
					bevel = 0.5,
					seg = 1,
					face = 0.94,
				}
			)
		end
	end
	for i = 0, 6 do
		local a = (i + 0.5) / 7 * pi
		form(
			b,
			at(math.cos(a) * 18, 36 + math.sin(a) * 15, 4.8) * rot(0, 0, a - pi / 2),
			{ { 0, 8.4, 6.4 }, { 9.6, 8.4, 6.4 } },
			STONE:Lerp(STONE2, (i * 0.31) % 1),
			{
				r = 0.8,
				bevel = 0.5,
				seg = 1,
				face = 0.94,
			}
		)
	end
	form(
		b,
		at(-24, 57, 0) * OUT,
		{ { 0, 10, 6 }, { 30, 10, 6 }, { 41, 9, 5 } },
		STONE,
		{ r = 0.8, bevel = 0.6, cuts = { 9, 19, 29 }, face = 0.94 }
	)
end
local function pavers(b: B, seed: number)
	local r = Random.new(seed)
	for i = 1, 7 do
		local a = i / 7 * 2 * pi
		local d = if i == 7 then 0 else r:NextNumber(3.6, 4.8)
		local pts = {}
		local size = r:NextNumber(1.5, 2.3)
		for k = 0, 6 do
			local q = k / 7 * 2 * pi
			table.insert(pts, V2(math.cos(q), math.sin(q)) * size * r:NextNumber(0.85, 1.12))
		end
		plate(
			b,
			at(math.cos(a) * d, 0.02, math.sin(a) * d)
				* rot(pi / 2, 0, 0)
				* rot(r:NextNumber(-0.03, 0.03), r:NextNumber(-0.03, 0.03), 0),
			pts,
			0.5,
			STONE:Lerp(STONE2, r:NextNumber(0, 0.8)),
			{
				bevel = 0.16,
				round = 0.5,
				seg = 1,
			}
		)
	end
end

-- ---------------------------------------------------------------- the sleeper, in robot units, facing -Z
local GIANT = 11.5 -- one of its units is this many studs
local function limb(b: B, a: Vector3, c: Vector3, w0: number, w1: number, color: Color3, cut: number?)
	local len = (c - a).Magnitude
	form(
		b,
		CFrame.lookAt(a, c),
		{ { 0, w0 * 0.86, w0 * 0.86 }, { len * 0.18, w0, w0 }, { len * 0.8, w1, w1 }, { len, w1 * 0.86, w1 * 0.86 } },
		color,
		{
			r = math.min(w0, w1) * 0.36,
			bevel = 0.3,
			seg = 3,
			cuts = if cut then { len * cut } else nil,
			face = 0.93,
		}
	)
end
local function sleeperBody(b: B)
	form(b, at(0, 12.6, 0.6) * rot(-0.1, 0, 0) * DOWN, {
		{ 0, 6.0, 4.6 },
		{ 1.2, 8.6, 6.4 },
		{ 4.0, 9.2, 7.4 },
		{ 7.6, 8.4, 7.2 },
		{ 10.6, 7.6, 6.6 },
		{ 12.4, 6.4, 5.6 },
	}, ENAMEL, { r = 2.5, bevel = 0.7, seg = 3, cuts = { 1.7, 8.4 }, face = 0.93 })
	-- the cabin it once had: a round window, dark now
	turn(b, at(0, 9.0, -3.2) * rot(-0.1, 0, 0) * ZFW, {
		{ 2.1, -0.4 },
		{ 2.4, 0.1 },
		{ 2.3, 0.4 },
		{ 1.9, 0.44 },
		{ 1.75, 0.1, SHADE },
		{ 0, 0.1, mul(SHADE, 1.2) },
	}, 24, rgb(214, 172, 104))
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		Craft.rivet(b, at(math.cos(a) * 2.14, 9 + math.sin(a) * 2.14, -3.66) * ZFW, 0.15, rgb(244, 214, 150))
	end
	for s = -1, 1, 2 do
		plate(
			b,
			at(s * 3.2, 5.2, -3.3) * rot(-0.06, s * 0.2, 0),
			oct(2.2, 2.6, 0.5),
			0.5,
			FADED,
			{ bevel = 0.16, line = 0.24, round = 0.4 }
		)
		-- shoulders
		form(b, at(s * 3.6, 10.9, 0.5) * (if s > 0 then OUT else OUT * rot(0, pi, 0)), {
			{ 0, 4.0, 3.6 },
			{ 1, 5.2, 4.7 },
			{ 2.6, 5.2, 4.6 },
			{ 4.0, 3.6, 3.0, 0, -0.4 },
		}, FADED, { r = 1.7, bevel = 0.7, seg = 3, cuts = { 1.1 }, face = 0.93 })
	end
end
local function sleeperHead(b: B)
	turn(b, at(0, 12.2, 0.5), { { 1.7, 0, SHADE }, { 1.7, 1.8, SHADE } }, 16, SHADE)
	local f = at(0, 15.4, -0.4) * rot(-0.24, 0.12, 0.13)
	form(b, f * at(0, -2.0, 0) * rot(pi / 2, 0, 0), {
		{ 0, 3.6, 3.6 },
		{ 0.9, 5.0, 5.0 },
		{ 2.8, 5.2, 5.2 },
		{ 4.0, 4.4, 4.4 },
		{ 4.6, 3.0, 3.0 },
	}, ENAMEL, { r = 1.8, bevel = 0.6, seg = 3, face = 0.93 })
	form(
		b,
		f * at(0, 1.05, -1.1) * rot(-0.16, 0, 0),
		{ { 0, 5.4, 0.9 }, { 1.4, 5.2, 1.1 }, { 2.3, 4.2, 0.7 } },
		FADED,
		{ r = 0.4, bevel = 0.26, face = 0.93 }
	)
	form(b, f * at(0, -0.1, -1.4), { { 0, 4.8, 1.7 }, { 1.36, 4.3, 1.5 } }, SHADE, { r = 0.6, bevel = 0.2 })
	form(
		b,
		f * at(0, -1.5, -1.2),
		{ { 0, 4.4, 1.1 }, { 1.3, 3.9, 1.0 }, { 1.9, 2.8, 0.7 } },
		ENAMEL,
		{ r = 0.4, bevel = 0.26, face = 0.93 }
	)
	for s = -1, 1, 2 do
		Craft.drum(b, f * at(s * 2.8, -0.1, 0.3) * rot(0, 0, -s * pi / 2), 1.35, 0.9, rgb(214, 172, 104), FADED, 18)
		-- closed eyes: heavy lids that curve down
		local lid = {}
		for i = 0, 6 do
			local t = i / 6 * 2 - 1
			table.insert(
				lid,
				f * V(s * 1.1 + t * 0.78, -0.42 + t * t * 0.42, -2.84 + math.abs(s * 1.1 + t * 0.78) * 0.05)
			)
		end
		b:tube(lid, 0.13, 6, rgb(255, 236, 190))
	end
end
local function sleeperArm(b: B, s: number)
	local sh, el, wr = V(s * 6.0, 9.8, 0.4), V(s * 7.0, 5.4, -1.2), V(s * 2.9, 4.4, -5.6)
	limb(b, sh, el, 2.6, 2.3, SHADE)
	b:blob(V(2.9, 2.9, 2.9), 2, at(el), rgb(206, 166, 104))
	limb(b, el:Lerp(wr, 0.1), wr, 3.0, 3.7, ENAMEL, 0.7)
	-- a palm turned up, and four thick fingers that curl to hold the water in
	form(b, CFrame.lookAt(wr + V(0, 0, 0.2), V(s * 2.5, 3.7, -8)) * rot(0, 0, s * 0.3), {
		{ 0, 2.6, 1.8 },
		{ 0.6, 3.4, 1.9 },
		{ 1.8, 3.6, 1.6 },
		{ 2.4, 3.3, 1.2 },
	}, ENAMEL, { r = 0.6, bevel = 0.3, seg = 3, face = 0.93 })
	for i = 0, 3 do
		local x = 1.5 + i * 0.94
		local long = 1 - math.abs(i - 1.3) * 0.1
		local root = V(s * x, 3.55 + i * 0.16, -7.1 + i * 0.12)
		local bend = root + V(s * (i - 1.2) * 0.14, -0.05, -1.5 * long)
		local tip = bend + V(-s * 0.06, 1.05 * long, -0.5)
		form(b, CFrame.lookAt(root + V(0, 0, 0.5), bend), {
			{ 0, 0.86, 0.9 },
			{ 0.4, 1.0, 1.04 },
			{ 1.6, 0.98, 1.0 },
			{ 2.05 * long, 0.86, 0.86 },
		}, ENAMEL, { r = 0.42, bevel = 0.18, seg = 3, face = 0.93 })
		b:blob(V(0.94, 0.94, 0.94), 1, at(bend), FADED)
		form(b, CFrame.lookAt(bend, tip), {
			{ 0, 0.8, 0.8 },
			{ 0.3, 0.96, 0.96 },
			{ 0.9, 0.9, 0.86 },
			{ 1.35 * long, 0.56, 0.54 },
		}, ENAMEL, { r = 0.42, bevel = 0.2, seg = 3, face = 0.93 })
	end
	-- the thumb lies over the edge
	form(b, CFrame.lookAt(V(s * 4.6, 4.7, -6.2), V(s * 3.6, 5.1, -8.0)), {
		{ 0, 0.9, 1.0 },
		{ 0.5, 1.1, 1.14 },
		{ 1.6, 0.98, 0.98 },
		{ 2.1, 0.6, 0.6 },
	}, ENAMEL, { r = 0.44, bevel = 0.2, seg = 3, face = 0.93 })
end
local function sleeperLeg(b: B, s: number)
	local hip, knee, foot = V(s * 2.7, 1.9, -1.6), V(s * 5.2, 6.0, -8.0), V(s * 6.0, 1.2, -11.2)
	limb(b, hip, knee, 3.4, 3.0, SHADE)
	limb(b, hip:Lerp(knee, 0.18), hip:Lerp(knee, 0.8), 3.9, 3.7, ENAMEL, 0.3)
	b:blob(V(3.5, 3.5, 3.5), 2, at(knee), rgb(206, 166, 104))
	form(
		b,
		CFrame.lookAt(knee + V(0, 0.5, -0.4), knee + V(s * 0.1, 1.3, -2.2)),
		{ { 0, 3.2, 3.2 }, { 1.0, 3.0, 3.0 }, { 1.7, 2.0, 2.0 } },
		FADED,
		{ r = 1.1, bevel = 0.5, seg = 3, face = 0.93 }
	)
	limb(b, knee:Lerp(foot, 0.14), foot, 3.3, 4.4, ENAMEL, 0.24)
	form(b, at(s * 6.1, 0.9, -9.4) * rot(0, -s * 0.2, 0), {
		{ 0, 4.0, 2.2 },
		{ 1.4, 4.8, 2.7 },
		{ 4.4, 5.4, 2.6, 0, -0.1 },
		{ 6.4, 5.0, 1.9, 0, -0.36 },
		{ 7.0, 4.2, 1.4, 0, -0.5 },
	}, FADED, { r = 0.9, bevel = 0.5, seg = 3, cuts = { 4.2 }, face = 0.93 })
end
local function sleeperGreen(b: B) -- bushes and hanging ivy on its shoulders, head and knees
	local clumps = {}
	for i, s in
		{
			{ -6.4, 13.4, 0.8, 1.5 },
			{ -5.0, 13.8, 1.4, 1.1 },
			{ 6.6, 13.2, 0.7, 1.1 },
			{ 0.9, 18.2, 0.9, 1.0 },
			{ -5.6, 7.9, -8.2, 0.9 },
			{ 5.0, 7.8, -8.0, 0.7 },
			{ -2.0, 12.9, 2.2, 1.3 },
		}
	do
		clumps[i] = { p = V(s[1], s[2], s[3]), r = s[4] }
	end
	crown(b, clumps, 2, 26, 5)
	for i, s in
		{
			{ -6.3, 13.1, -1.95, 3.6 },
			{ -5.4, 13.2, -1.9, 2.4 },
			{ 6.2, 13.0, -1.95, 3.0 },
			{ 5.0, 13.1, -1.9, 1.8 },
		}
	do
		local m = Mesh.new()
		vine(m, Vector3.zero, V(0, 0, -1), s[4] * 5, i)
		for k, p in m.p do
			m.p[k] = p / 5
		end
		b:add(m, at(s[1], s[2], s[3]))
	end
end
local function sleeperEye(b: B) -- one lid is not quite shut
	local f = at(0, 15.4, -0.4) * rot(-0.24, 0.12, 0.13)
	b:box(V(1.2, 0.2, 0.1), 0.05, f * at(-1.1, -0.3, -2.8), Craft.W)
end

-- ---------------------------------------------------------------- water, clouds
local function water(b: B)
	b:sheet(130, 120, 48, 44, function(x: number, z: number): (number, Color3?)
		local r = math.sqrt((x / 1.08) ^ 2 + z * z) + math.noise(x * 0.04, z * 0.04, 4) * 16
		local deep = 1 - smooth(18, 52, r)
		local c = rgb(150, 224, 212):Lerp(rgb(58, 158, 184), deep)
		c = c:Lerp(rgb(238, 252, 246), smooth(47, 52, r) * 0.8)
		-- rings that run out from under the fall, and foam where it lands
		local fall = math.sqrt((x + 4) ^ 2 + (z + 27) ^ 2 * 1.6)
		c = c:Lerp(rgb(240, 253, 250), (1 - smooth(9, 21, fall + math.noise(x * 0.2, z * 0.2, 1) * 7)) * 0.95)
		c = c:Lerp(rgb(214, 246, 240), math.max(0, math.sin(fall * 0.72)) ^ 3 * (1 - smooth(20, 62, fall)) * 0.6)
		return if r > 54 then -1.5 else 0.3 - smooth(50, 54, r) * 0.6, c
	end)
end
local function falls(b: B) -- from the hands to the pool, in the sleeper's units
	-- three strips, one in front of the other, that start and end at different heights
	for k, s in { { 0, 2.0, 0, 0.0 }, { -0.62, 1.1, -0.24, 0.22 }, { 0.72, 0.9, -0.42, 0.12 } } do
		local r = Random.new(3 + k)
		local z0 = s[3]
		local drop = Mesh.curve({
			V(s[1], 4.0 + s[4], -5.6),
			V(s[1], 4.02 + s[4], -7.4 + z0),
			V(s[1], 3.2, -8.3 + z0),
			V(s[1], 1.6, -8.6 + z0),
			V(s[1], -0.1, -8.7 + z0),
		}, 5)
		local n = 11
		local tone: { [number]: number }, lip: { [number]: number } = {}, {}
		for q = 0, n do
			tone[q], lip[q] = r:NextNumber(), r:NextNumber(-0.14, 0.14)
		end
		local rows: { { number } } = {}
		for i, p in drop do
			local row = {}
			local t = (i - 1) / (#drop - 1)
			for q = 0, n do
				local x = (q / n - 0.5) * s[2] * (1 + t * 0.55) * (1 + math.sin(t * 9 + k) * 0.05)
				local foam = math.clamp(tone[q] * 0.8 + smooth(0.6, 1, t) * 0.8 + (1 - smooth(0, 0.22, t)) * 0.3, 0, 1)
				local c = rgb(112, 196, 220):Lerp(rgb(255, 255, 255), foam)
				local round = -math.cos((q / n - 0.5) * pi) * 0.34
				row[q + 1] = b:vert(p + V(x, lip[q] * (1 - t), round + tone[q] * 0.14), c)
			end
			rows[i] = row
		end
		for i = 1, #rows - 1 do
			for q = 1, n do
				b:quad(rows[i][q], rows[i][q + 1], rows[i + 1][q + 1], rows[i + 1][q])
			end
		end
	end
	-- the splash
	local r = Random.new(8)
	for i = 0, 10 do
		local a = i / 10 * pi
		local k = r:NextNumber(0.5, 0.95)
		b:blob(V(k * 1.3, k * 0.8, k), 2, at(math.cos(a) * 1.7, 0.1, -8.8 - math.sin(a) * 0.75), rgb(250, 255, 254))
	end
end
local PUFFS: { [number]: { { number } } } = {} -- {x, y, z, size} of every puff, by seed
local function cloud(b: B, seed: number)
	local r = Random.new(seed)
	local list: { { number } } = {}
	for i = 1, 9 do
		local x = (i - 5) * 11 + r:NextNumber(-3, 3)
		local big = (1 - math.abs(i - 5) / 5.6) * 19 + r:NextNumber(3, 7)
		local z = r:NextNumber(-5, 5)
		table.insert(list, { x, big * 0.5, z, big })
		b:blob(V(big * 1.9, big * 1.7, big * 1.8), if math.abs(i - 5) < 2 then 3 else 2, at(x, big * 0.5, z), nil)
	end
	PUFFS[seed] = list
	for i, p in b.p do -- a flat bottom
		if p.Y < 0 then
			b.p[i] = V(p.X, p.Y * 0.12, p.Z)
		end
	end
	b:paint(function(p: Vector3): Color3
		return rgb(178, 208, 238):Lerp(rgb(255, 250, 238), smooth(-2, 17, p.Y))
	end)
end
-- One soft light over the whole cloud, so the creases between its puffs melt away.
local function airy(seed: number): (Vector3, Vector3) -> Vector3
	return function(p: Vector3, n: Vector3): Vector3
		local sum = Vector3.zero
		for _, c in PUFFS[seed] or {} do
			local d = p - V(c[1], c[2], c[3])
			sum += d.Unit / math.max(0.2, d.Magnitude / c[4]) ^ 5
		end
		local m = if sum.Magnitude > 1e-4 then sum.Unit else n
		return (m + V(0, 0.5, 0)).Unit
	end
end

-- ---------------------------------------------------------------- the list of templates
export type Recipe = {
	draw: (B) -> (),
	smooth: number,
	uv: number?,
	texture: string?, -- "turf" | "stone"
	normals: ((Vector3, Vector3) -> Vector3)?,
	double: boolean?,
	shine: number?,
	matt: boolean?,
}
local function up(_: Vector3, n: Vector3): Vector3
	return (V(0, 1, 0) + n * 0.15).Unit
end
local function oneSide(draw: (B, number) -> (), s: number): (B) -> ()
	return function(b: B)
		draw(b, s)
	end
end
local function relic(draw: (B) -> (), moss: number, seed: number, scale: number, more: ((B) -> ())?): (B) -> ()
	return function(b: B)
		Craft.unit = math.max(3, scale * 2.4)
		draw(b)
		Craft.unit = 1
		Craft.glaze(b, { low = 0.84, reach = 1.6 * scale, ao = 1.1 })
		grown(b, moss, seed, scale)
		if more then
			more(b)
		end
	end
end
Valley.relic, Valley.cushions, Valley.vine = relic, cushions, vine
Valley.Recipes = {
	casing = {
		draw = relic(casing, 0.42, 3, 1.6, function(b: B)
			cushions(b, {
				{ 1.4, 9.7, 6.5, 6.4, 1.5, 7 },
				{ 3.7, 9.2, 4.6, 3.4, 1.8, 4.4 },
				{ -2.6, 9.8, -4.6, 5.6, 1.3, 6.4 },
				{ -4.3, 8.9, -6.4, 2.6, 2.2, 3.6 },
				{ 1.8, 9.9, -9.6, 4, 1.1, 3 },
			}, 3)
			vine(b, V(5.3, 9, 4), V(1, 0, 0), 6, 1)
			vine(b, V(5.3, 9.2, 5.6), V(1, 0, 0), 4, 2)
			vine(b, V(-5.3, 9, -7), V(-1, 0, 0), 5.4, 3)
			vine(b, V(2.4, 9.2, 12.2), V(0, 0, 1), 4.4, 4)
		end),
		smooth = 50,
		double = true,
		texture = "stone",
		uv = 14,
	},
	plinth = {
		draw = relic(plinth, 0.4, 5, 1.6, function(b: B)
			cushions(b, {
				{ 4.2, 9.6, -5.6, 3, 2, 5 },
				{ -4.4, 9.6, 5.4, 2.8, 2.2, 5.6 },
				{ 1, 9.9, 10.6, 5, 1.6, 2.8 },
				{ -4.9, 3.2, -9, 1.2, 1.2, 3 },
				{ 4.9, 6.4, 7, 1.2, 1.1, 3.4 },
			}, 5)
			vine(b, V(5.2, 9.6, -6), V(1, 0, 0), 7, 5)
			vine(b, V(-5.2, 9.6, 5), V(-1, 0, 0), 6, 6)
		end),
		smooth = 40,
		double = true,
		texture = "stone",
		uv = 10,
	},
	finger = {
		draw = relic(finger, 0.44, 7, 1.4, function(b: B)
			cushions(
				b,
				{ { 0.6, 5.8, 5.4, 3.6, 1, 4.6 }, { -1.4, 5.5, -0.6, 2.8, 1.2, 3 }, { 1.9, 5, -1.6, 1.6, 1.6, 2 } },
				7
			)
		end),
		smooth = 50,
		texture = "stone",
		uv = 14,
	},
	grasp = {
		draw = relic(grasp, 0.4, 12, 1.6, function(b: B)
			cushions(b, {
				{ 1.6, 9.9, 7, 6, 1.4, 5 },
				{ -3.4, 9.2, 5.6, 3, 1.8, 4.4 },
				{ 3.6, 8.6, -4.4, 2.2, 1.4, 3.4 },
				{ -1.2, 9.3, -3, 2.2, 1.0, 3 },
			}, 13)
			vine(b, V(5.4, 9, 5), V(1, 0, 0), 6.5, 14)
			vine(b, V(-5.4, 9.2, 4.4), V(-1, 0, 0), 4, 15)
		end),
		smooth = 50,
		double = true,
		texture = "stone",
		uv = 14,
	},
	knee = {
		draw = relic(bentKnee, 0.44, 15, 1.6, function(b: B)
			cushions(b, {
				{ 0, 10.0, 1.2, 6.4, 1.6, 5 },
				{ 2.2, 8.2, 8, 4, 1.4, 5 },
				{ -2, 7.6, -7, 4.4, 1.5, 4.4 },
			}, 16)
			vine(b, V(5.6, 8.6, 2), V(1, 0, 0), 6, 17)
			vine(b, V(-5.6, 8.8, -2), V(-1, 0, 0), 7, 18)
		end),
		smooth = 50,
		double = true,
		texture = "stone",
		uv = 14,
	},
	dreamer = {
		draw = relic(dreamer, 0.36, 18, 1.8, function(b: B)
			cushions(b, {
				{ 1, 18.2, 4, 6, 1.8, 7 },
				{ 0.4, 17.4, -6, 5.4, 1.8, 5 },
				{ -1.6, 16.6, 7.6, 3, 2, 3.6 },
			}, 19)
			vine(b, V(-3.4, 17, 9), V(-1, 0, 0), 9, 20)
			vine(b, V(-3.0, 16.6, -9.4), V(-1, 0, 0), 6, 21)
			vine(b, V(5, 17, 2), V(1, 0, 0), 11, 22)
		end),
		smooth = 50,
		double = true,
		texture = "stone",
		uv = 18,
	},
	boot = {
		draw = relic(boot, 0.4, 21, 1.8, function(b: B)
			cushions(b, {
				{ 0, 19.6, 5.2, 6.6, 1.8, 7 },
				{ 1.6, 8.8, -1.4, 4.6, 1.5, 4.4 },
				{ -2, 7.4, -7, 3.4, 1.2, 4 },
			}, 23)
			vine(b, V(5, 18.8, 5), V(1, 0, 0), 10, 24)
			vine(b, V(-5, 18.8, 7), V(-1, 0, 0), 13, 25)
			vine(b, V(1.4, 18.8, 0.1), V(0, 0, -1), 7, 26)
		end),
		smooth = 50,
		double = true,
		texture = "stone",
		uv = 18,
	},
	mound = {
		draw = mound,
		smooth = 180,
		matt = true,
		texture = "turf",
		uv = 26,
		normals = function(_: Vector3, n: Vector3): Vector3
			return (V(0, 1, 0) + n * 0.5).Unit
		end,
	},
	fence = { draw = fence, smooth = 30, matt = true },
	flock = { draw = flock, smooth = 60, matt = true },
	shield = { draw = relic(shield, 0.3, 9, 1.4), smooth = 50, texture = "stone", uv = 14 },
	boulder = {
		draw = relic(function(b: B)
			boulder(b, 3, V(9, 9.4, 12.6))
		end, 0.5, 2, 1.6),
		smooth = 30,
		texture = "stone",
		uv = 10,
	},
	rock = {
		draw = relic(function(b: B)
			boulder(b, 8, V(9, 7, 8))
		end, 0.42, 6, 1.6),
		smooth = 30,
		texture = "stone",
		uv = 10,
	},
	wall = {
		draw = relic(wall, 0.42, 4, 1.2, function(b: B)
			cushions(b, {
				{ 0.3, 5.0, -3.6, 2.6, 1, 4.6 },
				{ -0.6, 5.0, 2.6, 2.2, 0.9, 3.4 },
				{ 1.2, 4.4, -3, 1, 1.4, 1.8 },
				{ -1.3, 3.2, 4.8, 0.8, 0.7, 2 },
			}, 4)
		end),
		smooth = 40,
		texture = "stone",
		uv = 8,
	},
	hand = { draw = relic(hand, 0.4, 5, 3), smooth = 50, texture = "stone", uv = 26 },
	pillar = {
		draw = relic(pillar, 0.36, 4, 2, function(b: B)
			vine(b, V(4.3, 40, 1), V(1, 0, 0), 18, 11)
			vine(b, V(-1, 40, 5.2), V(0, 0, 1), 24, 12)
		end),
		smooth = 40,
		double = true,
		texture = "stone",
		uv = 14,
	},
	arch = { draw = relic(arch, 0.42, 8, 3), smooth = 40, texture = "stone", uv = 22 },
	pavers = {
		draw = relic(function(b: B)
			pavers(b, 5)
		end, -0.35, 3, 1),
		smooth = 40,
		texture = "stone",
		uv = 8,
	},
	oak = {
		draw = function(b: B)
			trunk(b, 36, 3.4, 1.7, 1)
			for i = 0, 3 do
				local a = i / 4 * 2 * pi + 0.5
				b:tube(
					{ V(0, 20, 0), V(math.cos(a) * 5, 26, math.sin(a) * 5), V(math.cos(a) * 10, 32, math.sin(a) * 10) },
					function(t: number): number
						return 1.1 - t * 0.6
					end,
					7,
					BARK2
				)
			end
			grown(b, 0.1, 3, 2)
			crown(b, OAK, 2, 60, 2)
		end,
		smooth = 60,
		matt = true,
		normals = softly(OAK, 26),
		double = true,
		texture = "turf",
		uv = 24,
	},
	tree = {
		draw = function(b: B)
			trunk(b, 18, 1.5, 0.8, 3)
			crown(b, TREE, 2, 34, 6)
		end,
		smooth = 60,
		matt = true,
		normals = softly(TREE, 11),
		double = true,
		texture = "turf",
		uv = 24,
	},
	far = {
		draw = function(b: B)
			b:tube({ V(0, 0, 0), V(0, 12, 0) }, 1.1, 6, BARK)
			crown(b, FAR, 1, 8, 9)
		end,
		smooth = 60,
		matt = true,
		normals = softly(FAR, 6),
		double = true,
	},
	bush = {
		draw = function(b: B)
			crown(b, BUSH, 1, 22, 4)
		end,
		smooth = 60,
		matt = true,
		normals = softly(BUSH, -9),
		double = true,
	},
	tuft = {
		draw = function(b: B)
			b:add(tuft(3, 110, 0, 4.5))
		end,
		smooth = 0,
		normals = up,
		double = true,
	},
	blooms = {
		draw = function(b: B)
			b:add(tuft(6, 80, 22, 4))
		end,
		smooth = 0,
		normals = up,
		double = true,
	},
	blooms2 = {
		draw = function(b: B)
			b:add(tuft(9, 76, 24, 4.6))
		end,
		smooth = 0,
		normals = up,
		double = true,
	},
	sleeperBody = { draw = relic(sleeperBody, 0.34, 2, 1), smooth = 50, texture = "stone", uv = 4 },
	sleeperHead = { draw = relic(sleeperHead, 0.26, 6, 1), smooth = 50, texture = "stone", uv = 4 },
	sleeperArm = { draw = relic(oneSide(sleeperArm, -1), 0.3, 4, 1), smooth = 50, texture = "stone", uv = 4 },
	sleeperArm2 = { draw = relic(oneSide(sleeperArm, 1), 0.3, 4, 1), smooth = 50, texture = "stone", uv = 4 },
	sleeperLeg = { draw = relic(oneSide(sleeperLeg, -1), 0.36, 8, 1), smooth = 50, texture = "stone", uv = 4 },
	sleeperLeg2 = { draw = relic(oneSide(sleeperLeg, 1), 0.36, 8, 1), smooth = 50, texture = "stone", uv = 4 },
	sleeperGreen = { draw = sleeperGreen, smooth = 60, double = true },
	sleeperEye = { draw = sleeperEye, smooth = 40 },
	water = { draw = water, smooth = 180, shine = 0.24 },
	falls = { draw = falls, smooth = 60, double = true },
	cloud = {
		draw = function(b: B)
			cloud(b, 3)
		end,
		smooth = 180,
		normals = airy(3),
	},
	cloud2 = {
		draw = function(b: B)
			cloud(b, 11)
		end,
		smooth = 180,
		normals = airy(11),
	},
} :: { [string]: Recipe }

-- The land itself, in quarters so that what lies behind the camera is not drawn.
local QUARTERS = { V2(-1, -1), V2(1, -1), V2(-1, 1), V2(1, 1) }
local YARD, LAND = 190, 1060
for i, q in QUARTERS do
	Valley.Recipes["yard" .. i] = {
		draw = function(b: B)
			local mid = q * YARD / 2
			local s = Mesh.new()
			s:sheet(YARD, YARD, 46, 46, function(x: number, z: number): (number, Color3?)
				return 0, Valley.ground(x + mid.X, z + mid.Y)
			end)
			b:add(s, at(mid.X, 0, mid.Y))
		end,
		smooth = 60,
		uv = 26,
		matt = true,
		texture = "turf",
		normals = function(): Vector3
			return Vector3.yAxis
		end,
	}
	Valley.Recipes["hills" .. i] = {
		draw = function(b: B)
			local mid = q * LAND / 2
			local s = Mesh.new()
			s:sheet(LAND, LAND, 48, 48, function(x: number, z: number): (number, Color3?)
				local wx, wz = x + mid.X, z + mid.Y
				local h = hill(wx, wz)
				local c = Valley.ground(wx, wz)
				local far = smooth(260, 900, math.sqrt(wx * wx + wz * wz))
				c = c:Lerp(rgb(104, 166, 82), smooth(6, 60, h) * 0.5):Lerp(rgb(136, 186, 138), far * 0.6)
				return if math.max(math.abs(wx), math.abs(wz)) < 168 then -3 else h - 0.15, c
			end)
			b:add(s, at(mid.X, 0, mid.Y))
		end,
		smooth = 180,
		matt = true,
		uv = 60,
		texture = "turf",
		normals = function(p: Vector3): Vector3
			local d = 6
			return V(hill(p.X - d, p.Z) - hill(p.X + d, p.Z), 2 * d, hill(p.X, p.Z - d) - hill(p.X, p.Z + d)).Unit
		end,
	}
end

-- ---------------------------------------------------------------- where it all stands
export type Set = (
	name: string,
	cf: CFrame,
	into: Instance,
	scale: number?,
	tint: Color3?,
	shadow: boolean?
) -> MeshPart?
export type Put = (name: string, cf: CFrame, scale: number?, tint: Color3?, shadow: boolean?) -> any

Valley.Sleeper = at(-4, -1, -330) * rot(0, pi + 0.05, 0)
Valley.GiantScale = GIANT

function Valley.backdrop(put: Put, pause: () -> ())
	for i = 1, 4 do
		put("yard" .. i, at(0, 0, 0), 1, nil, false)
		put("hills" .. i, at(0, 0, 0), 1, nil, false)
	end
	for _, name in
		{
			"sleeperBody",
			"sleeperHead",
			"sleeperArm",
			"sleeperArm2",
			"sleeperLeg",
			"sleeperLeg2",
			"sleeperGreen",
		}
	do
		put(name, Valley.Sleeper, GIANT)
	end
	pause()
	-- the old aqueduct leads the eye from the west to the giant
	for i, a in { { -190, -96, 0.95, 0.9 }, { -178, -142, 0.78, 0.92 }, { -156, -188, 0.6, 0.9 } } do
		put("arch", at(a[1], hill(a[1], a[2]) - 3 - i, a[2]) * rot(0, a[3] - 0.5, 0), a[4])
	end
	-- other giants: a hand out of the hill to the east, another by the pool
	put("hand", at(206, hill(206, -150) - 14, -150) * rot(1.15, -0.5, 0.12), 1.25)
	put("finger", at(74, -1, -176) * rot(0.1, 0.7, 0.06), 1.7)
	put("grasp", at(-78, -2.4, -168) * rot(0.05, 0.9, 0.1), 1.35)
	put("shield", at(52, -0.6, -150) * rot(0, 0.4, 0), 1.6)
	put("hand", at(-300, hill(-300, 130) - 10, 130) * rot(0.9, 1.9, 0), 1.5)
	pause()

	local r = Random.new(21)
	local greens = { rgb(255, 255, 255), rgb(236, 248, 214), rgb(214, 238, 220) }
	-- woods in groups, with gaps to look through
	local groups = {
		{ -168, 40, 26, 5 },
		{ -176, 118, 34, 6 },
		{ 172, 30, 26, 5 },
		{ 176, 112, 36, 6 },
		{ 60, 186, 40, 6 },
		{ -70, 190, 40, 6 },
		{ 160, -96, 22, 4 },
		{ -230, -40, 40, 5 },
		{ 236, -40, 40, 5 },
		{ -120, -236, 26, 4 },
		{ 128, -232, 28, 5 },
	}
	for _, g in groups do
		for _ = 1, g[4] do
			local x, z = g[1] + r:NextNumber(-g[3], g[3]), g[2] + r:NextNumber(-g[3], g[3])
			if math.max(math.abs(x), math.abs(z)) > 142 then
				local k = r:NextNumber(0.95, 1.7)
				put(
					"tree",
					at(x, hill(x, z) - 0.6, z) * rot(0, r:NextNumber(-3, 3), 0),
					k,
					greens[r:NextInteger(1, 3)],
					true
				)
			end
		end
		pause()
	end
	local n = 0
	while n < 95 do
		local a, d = r:NextNumber(0, 2 * pi), r:NextNumber(270, 640)
		local x, z = math.cos(a) * d, math.sin(a) * d
		if math.noise(x * 0.01, z * 0.01, 7) > -0.05 and not (z < -120 and math.abs(x + 4) < 170) then
			n += 1
			put(
				"far",
				at(x, hill(x, z) - 1, z) * rot(0, r:NextNumber(-3, 3), 0),
				r:NextNumber(1.4, 2.6),
				greens[r:NextInteger(1, 3)],
				false
			)
			if n % 25 == 0 then
				pause()
			end
		end
	end
	-- rocks and bushes at the edge of the clearing and round the pool
	for i = 1, 46 do
		local a = r:NextNumber(0, 2 * pi)
		local round = i > 30
		local x = if round then -4 + math.cos(a) * r:NextNumber(58, 74) else math.cos(a) * r:NextNumber(142, 215)
		local z = if round then -205 + math.sin(a) * r:NextNumber(48, 60) else math.sin(a) * r:NextNumber(142, 215)
		if round and z > -165 and math.abs(x) < 26 then
			continue -- the path comes in here
		end
		local y = hill(x, z)
		if i % 3 == 0 then
			put("bush", at(x, y, z) * rot(0, a * 3, 0), r:NextNumber(1.2, 2.6), greens[i % 3 + 1], false)
		else
			put("rock", at(x, y - 1, z) * rot(0, a * 5, 0), r:NextNumber(0.5, 1.7), nil, false)
		end
	end
	pause()
	for i = 1, 90 do -- longer grass outside the fighting ground
		local a = r:NextNumber(0, 2 * pi)
		local d = r:NextNumber(128, 184)
		local x, z = math.clamp(math.cos(a) * d * 1.2, -186, 186), math.clamp(math.sin(a) * d * 1.2, -180, 186)
		if math.max(math.abs(x), math.abs(z)) > 118 then
			put(
				if i % 5 == 0 then "blooms" elseif i % 5 == 1 then "blooms2" else "tuft",
				at(x, hill(x, z), z) * rot(0, a * 7, 0),
				r:NextNumber(1.3, 2.3),
				nil,
				false
			)
		end
	end
	for _, c in
		{
			{ -520, 210, -860, 4.4 },
			{ 330, 250, -930, 5.4 },
			{ 860, 200, -330, 4.6 },
			{ -900, 240, -120, 5 },
			{ 700, 230, 620, 5 },
			{ -560, 220, 780, 5.4 },
			{ 80, 330, 960, 4.6 },
			{ -130, 330, -1050, 4 },
		}
	do
		local p = V(c[1], c[2], c[3])
		put(if c[1] > 0 then "cloud" else "cloud2", CFrame.lookAt(p, V(0, p.Y, 0)), c[4], nil, false)
	end
end

-- One piece of cover on its collider: `base` is the middle of its foot. The seed picks what grows around it.
function Valley.prop(kind: string, base: CFrame, size: Vector3, seed: number, put: Put)
	local r = Random.new(seed + 1)
	local flip = if seed % 2 == 0 then rot(0, pi, 0) else CFrame.identity
	-- which side of its yard it lies on; every yard has its own middle
	local west = (base.X + 800) % 1600 < 800
	local south = (base.Z + 6000) % 400 < 200
	if kind == "Container" then
		if west and south then
			put("grasp", base * at(0, -0.5, 0) * rot(0, 0, 0.05))
		elseif west then
			put("knee", base * at(0, -0.4, 0) * flip)
			put("tree", base * at(0.2, 6.6, 0.4) * rot(0.05, seed, -0.06), 0.62, nil, true)
		else
			put("casing", base * at(0, -0.8, 0) * rot(0.045, 0, if south then 0.09 else -0.09) * flip, 1.07)
		end
		put("mound", base * flip, 1, nil, false)
	elseif kind == "Stack2" then
		put(if west then "dreamer" else "boot", base * at(0, -0.5, 0))
		put("mound", base * flip, 1.04, nil, false)
	elseif kind == "Bales" then
		put("boulder", base * flip, 1)
		put("rock", base * at(3.4, -0.6, 5) * rot(0, seed, 0), 0.42)
	elseif kind == "Tyres" then
		put("finger", base * at(0, -0.4, 0) * rot(0.05, 0, 0.08) * flip, 1.05)
		put("mound", base * flip, 0.64, nil, false)
	elseif kind == "Barrier" then
		put("wall", base * flip)
	elseif kind == "Car" then
		put("shield", base * flip)
	elseif kind == "Hand" then
		put("hand", base)
	elseif kind == "Pylon" then
		put("oak", base * rot(0, seed, 0), 1.06)
	elseif kind == "Gate" then
		put("pillar", base)
		if base.X < 0 then
			local mid = at(0, size.Y, base.Z)
			put("casing", mid * at(-18, 0, 0) * rot(0, pi / 2, 0), 1)
			put("casing", mid * at(6, 0.4, 0) * rot(0, -pi / 2, 0.04), 1)
			put("casing", mid * at(24, 0, 0) * rot(0, pi / 2, 0), 0.98)
		end
	elseif kind == "Stall" then
		put("casing", base * rot(0, pi / 2, 0), 1.08)
		put("shield", base * at(-4, 10.6, 0) * rot(0, pi / 2, 0), 1)
	elseif kind == "Refinery" then
		put("plinth", base, 1.06)
		put("boulder", base * at(-6, 0, 0), 1.4)
		put("pillar", base * at(8, -8, 2), 0.72)
	elseif kind == "Banner" then
		for i = -1, 1, 2 do
			put("pillar", base * at(i * 19, 0, 0), 0.42)
		end
		put("wall", base * at(0, 0, 0) * rot(0, pi / 2, 0), 1.6)
	else
		put("pillar", base, size.Y / 46)
	end
	-- flowers and long grass at its foot
	local n = math.clamp(math.floor((size.X + size.Z) / 3.4), 3, 11)
	for i = 1, n do
		local side = if i % 2 == 0 then 1 else -1
		local z = r:NextNumber(-0.5, 0.5) * size.Z
		local x = side * (size.X / 2 + r:NextNumber(-0.4, 1.0))
		if i % 4 == 3 then
			x, z = r:NextNumber(-0.4, 0.4) * size.X, side * (size.Z / 2 + 0.4)
		end
		local name = if i % 3 == 1 then "tuft" elseif (seed + i) % 2 == 0 then "blooms" else "blooms2"
		put(name, base * at(x, 0, z) * rot(0, i * 2.1, 0), r:NextNumber(0.65, 1.15), nil, false)
	end
	if kind == "Bales" then
		put("bush", base * at(-size.X / 2 - 0.6, 0, size.Z * 0.36) * rot(0, seed, 0), 0.8, nil, false)
	end
end

-- What lies on the floor of a yard: old paving that shows the way, and a little grass.
function Valley.floor(put: Put, seed: number, half: number)
	for i = 0, 15 do
		local z = 96 - i * 13
		local x = math.sin(z * 0.022) * 15 + (if i % 2 == 0 then 2.2 else -2.2)
		put("pavers", at(x, 0, z) * rot(0, i * 1.9, 0), 1, nil, false)
	end
	-- grass and flowers grow in drifts along the way and at the edge; the ground you fight on stays calm
	local r = Random.new(seed)
	local drifts = {
		{ -26, 88, 1.3 },
		{ 24, 72, 1.2 },
		{ -20, 34, 0.8 },
		{ 52, 8, 1.1 },
		{ -62, 8, 1.3 },
		{ -96, 84, 1.6 },
		{ 98, 78, 1.6 },
		{ 104, 4, 1.4 },
		{ -104, -6, 1.4 },
		{ -28, -92, 1.3 },
		{ 30, -106, 1.1 },
		{ 100, -96, 1.6 },
		{ -98, -98, 1.6 },
	}
	for k, d in drifts do
		for i = 1, 6 do
			local a, far = r:NextNumber(0, 2 * pi), r:NextNumber(1, 7) * d[3]
			local x, z = d[1] + math.cos(a) * far * 1.5, d[2] + math.sin(a) * far
			if math.max(math.abs(x), math.abs(z)) < half + 6 and worn(x, z) < 0.3 then
				put(
					if (i + k) % 3 == 0 then "blooms" elseif (i + k) % 3 == 1 then "blooms2" else "tuft",
					at(x, 0, z) * rot(0, i * 1.7, 0),
					r:NextNumber(0.7, 1.15),
					nil,
					false
				)
			end
		end
	end
	-- things that are the size of people
	local small: { { any } } = {
		{ "fence", -27, 74, 1.36 },
		{ "fence", -25, 61.6, 1.5 },
		{ "fence", 27, 22, 1.9 },
		{ "fence", 22.6, 10.6, 2.0 },
		{ "fence", -30, -78, 1.2 },
		{ "flock", 16, 84, 0 },
		{ "flock", -40, 60, 1 },
		{ "flock", 44, -34, 2 },
	}
	for _, p in small do
		put(p[1], at(p[2], 0, p[3]) * rot(0, p[4], 0), 1, nil, false)
	end
end

return Valley
