--!strict
-- Sculpts the beasts: one anatomy, driven by a table per species and stage so each growth has its own outline.
-- Every piece is modelled around its own joint, facing -Z.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)

local BeastMesh = {}

type Station = { number }
export type Leg = {
	hip: Vector3,
	upper: number,
	lower: number,
	ankle: number, -- ankle height above the ground
	back: number, -- ankle offset behind the toes
	thick: number,
	knee: number, -- 1 bends forward, -1 bends back
	toes: number,
}
export type Spec = {
	stand: number,
	body: { Station },
	head: { at: Vector3, len: number, wide: number, tall: number },
	front: Leg,
	back: Leg,
	tail: { at: Vector3, seg: number, count: number, w: number, club: boolean },
	stride: number,
	horns: { { Vector3 } },
	hornR: number,
	spines: { from: number, to: number, n: number, h: number, fan: number },
	light: number,
	wings: number?,
}
export type Look = { hide: Color3, back: Color3, belly: Color3, bone: Color3, tip: Color3, glow: Color3 }

local hex = Color3.fromHex
local v3 = Vector3.new
local pi, cos, sin, abs, exp = math.pi, math.cos, math.sin, math.abs, math.exp

BeastMesh.Looks = {
	Thornmaw = {
		hide = hex("77605C"),
		back = hex("2B252E"),
		belly = hex("B08A6C"),
		bone = hex("F0E2C2"),
		tip = hex("7A4A34"),
		glow = hex("FF5A1F"),
	},
	Gloomwing = {
		hide = hex("6F7F93"),
		back = hex("2B3148"),
		belly = hex("B9C2C4"),
		bone = hex("DDE6DC"),
		tip = hex("4C5A78"),
		glow = hex("4FE3FF"),
	},
} :: { [string]: Look }

BeastMesh.Specs = {
	Thornmaw = {
		-- A lean stalker, all head and tail.
		{
			stand = 3.5,
			body = {
				{ 3.7, 0.45, 0.62, -0.1 },
				{ 2.6, 0.95, 1.2, -0.7 },
				{ 1.2, 0.95, 1.05, -0.8 },
				{ -0.5, 1.2, 1.3, -1.15 },
				{ -2.0, 1.5, 1.7, -1.35 },
				{ -3.2, 1.15, 1.6, -0.8 },
				{ -4.3, 0.85, 1.7, 0.0 },
				{ -5.1, 0.72, 1.7, 0.35 },
			},
			head = { at = v3(0, 1.1, -4.7), len = 3.7, wide = 1, tall = 1 },
			front = {
				hip = v3(1.15, -0.1, -2.1),
				upper = 2,
				lower = 2,
				ankle = 0.7,
				back = 0.3,
				thick = 0.72,
				knee = -1,
				toes = 3,
			},
			back = {
				hip = v3(0.9, 0.2, 2.3),
				upper = 2.2,
				lower = 2,
				ankle = 1.25,
				back = 0.7,
				thick = 0.85,
				knee = 1,
				toes = 3,
			},
			tail = { at = v3(0, 0.25, 3.4), seg = 1.75, count = 5, w = 0.62, club = false },
			stride = 3.4,
			horns = { { v3(0.2, 0.36, -0.02), v3(0.34, 0.52, 0.2), v3(0.4, 0.5, 0.52) } },
			hornR = 0.055,
			spines = { from = -3.8, to = 2.8, n = 8, h = 1.0, fan = 0 },
			light = 0.7,
		},
		-- A humped brute: bull shoulders, forward horns, a fan of plates.
		{
			stand = 6.1,
			body = {
				{ 6.0, 0.8, 0.9, -0.7 },
				{ 4.4, 1.9, 2.0, -1.7 },
				{ 2.0, 2.15, 2.5, -2.2 },
				{ -1.0, 2.8, 3.6, -2.9 },
				{ -4.0, 3.5, 4.7, -3.1 },
				{ -6.4, 2.7, 3.7, -2.2 },
				{ -8.2, 2.0, 2.5, -1.3 },
				{ -9.2, 1.6, 1.9, -0.9 },
			},
			head = { at = v3(0, 0.6, -8.6), len = 5.6, wide = 1.12, tall = 1 },
			front = {
				hip = v3(2.8, -0.2, -4.2),
				upper = 3.6,
				lower = 3.2,
				ankle = 1.0,
				back = 0.4,
				thick = 1.75,
				knee = -1,
				toes = 4,
			},
			back = {
				hip = v3(1.7, 0, 3.9),
				upper = 3.5,
				lower = 2.9,
				ankle = 1.9,
				back = 1.0,
				thick = 1.5,
				knee = 1,
				toes = 3,
			},
			tail = { at = v3(0, 0.2, 5.6), seg = 2.0, count = 4, w = 1.0, club = true },
			stride = 5.6,
			horns = {
				{ v3(0.3, 0.3, -0.05), v3(0.62, 0.42, 0.0), v3(0.86, 0.5, -0.22), v3(0.8, 0.62, -0.55) },
				{ v3(0.0, 0.2, -0.62), v3(0.0, 0.44, -0.7), v3(0, 0.6, -0.92) },
			},
			hornR = 0.1,
			spines = { from = -6.6, to = 4.4, n = 9, h = 2.9, fan = 0.34 },
			light = 1.4,
		},
		-- The titan: chest high, neck raised, a crown of horns that matches the skull at the gate.
		{
			stand = 11.6,
			body = {
				{ 12.0, 1.4, 1.6, -1.3 },
				{ 9.0, 3.2, 3.2, -3.0 },
				{ 4.5, 4.1, 4.3, -4.4 },
				{ -1.0, 5.0, 6.0, -5.2 },
				{ -6.0, 6.4, 8.6, -4.8 },
				{ -10.5, 4.9, 9.0, -2.0 },
				{ -14.0, 3.6, 9.6, 2.0 },
				{ -16.8, 3.0, 10.0, 4.2 },
			},
			head = { at = v3(0, 7.2, -15.4), len = 10.5, wide = 1.05, tall = 1.05 },
			front = {
				hip = v3(5.0, 0.4, -6.2),
				upper = 7.2,
				lower = 6.4,
				ankle = 1.7,
				back = 0.7,
				thick = 3.3,
				knee = -1,
				toes = 4,
			},
			back = {
				hip = v3(3.3, 0, 7.2),
				upper = 6.6,
				lower = 5.6,
				ankle = 3.4,
				back = 1.8,
				thick = 3.0,
				knee = 1,
				toes = 3,
			},
			tail = { at = v3(0, 0.4, 11.4), seg = 4.0, count = 6, w = 1.9, club = false },
			stride = 10,
			horns = {
				{ v3(0.24, 0.36, 0.0), v3(0.5, 0.72, 0.12), v3(0.62, 1.12, -0.06), v3(0.42, 1.4, -0.42) },
				{ v3(0.36, 0.24, 0.04), v3(0.78, 0.42, 0.24), v3(1.12, 0.72, 0.12), v3(1.16, 1.0, -0.2) },
				{ v3(0.38, 0.0, 0.0), v3(0.68, 0.0, 0.18), v3(0.86, -0.1, -0.1), v3(0.8, -0.2, -0.42) },
				{ v3(0.0, 0.2, -0.6), v3(0.0, 0.42, -0.66), v3(0, 0.62, -0.88) },
			},
			hornR = 0.085,
			spines = { from = -13, to = 9.5, n = 11, h = 6.2, fan = 0.2 },
			light = 2.6,
		},
	},
	Gloomwing = {
		{
			stand = 3.7,
			body = {
				{ 3.0, 0.3, 0.5, -0.2 },
				{ 2.0, 0.8, 1.0, -0.8 },
				{ 0.8, 0.95, 1.1, -1.0 },
				{ -0.6, 1.05, 1.4, -1.0 },
				{ -1.8, 1.25, 2.0, -0.7 },
				{ -2.8, 0.95, 2.3, 0.3 },
				{ -3.6, 0.7, 2.5, 1.1 },
				{ -4.1, 0.6, 2.5, 1.3 },
			},
			head = { at = v3(0, 1.9, -3.8), len = 2.9, wide = 0.78, tall = 1.1 },
			front = {
				hip = v3(1.0, 0.2, -1.8),
				upper = 2.4,
				lower = 2.5,
				ankle = 0.6,
				back = 0.2,
				thick = 0.5,
				knee = -1,
				toes = 3,
			},
			back = {
				hip = v3(0.75, 0.1, 1.8),
				upper = 2.3,
				lower = 2.2,
				ankle = 1.2,
				back = 0.6,
				thick = 0.65,
				knee = 1,
				toes = 3,
			},
			tail = { at = v3(0, 0.2, 2.8), seg = 1.6, count = 5, w = 0.4, club = false },
			stride = 3.6,
			horns = { { v3(0.14, 0.4, -0.1), v3(0.34, 0.9, -0.1), v3(0.62, 1.2, 0.2), v3(0.8, 1.2, 0.6) } },
			hornR = 0.04,
			spines = { from = -2.8, to = 1.6, n = 7, h = 0.6, fan = 0 },
			light = 0.7,
			wings = 6,
		},
		{
			stand = 6.6,
			body = {
				{ 5.4, 0.6, 0.9, -0.5 },
				{ 3.8, 1.5, 1.8, -1.6 },
				{ 1.4, 1.8, 2.2, -2.0 },
				{ -1.2, 2.2, 3.0, -2.2 },
				{ -3.6, 2.7, 4.2, -1.6 },
				{ -5.6, 2.0, 4.8, 0.4 },
				{ -7.2, 1.4, 5.0, 1.8 },
				{ -8.0, 1.2, 5.0, 2.4 },
			},
			head = { at = v3(0, 3.8, -7.4), len = 4.6, wide = 0.82, tall = 1.1 },
			front = {
				hip = v3(2.1, 0.4, -3.6),
				upper = 4.2,
				lower = 4.4,
				ankle = 0.9,
				back = 0.3,
				thick = 1.1,
				knee = -1,
				toes = 3,
			},
			back = {
				hip = v3(1.4, 0, 3.3),
				upper = 3.9,
				lower = 3.4,
				ankle = 2.0,
				back = 1.0,
				thick = 1.2,
				knee = 1,
				toes = 3,
			},
			tail = { at = v3(0, 0.3, 5.0), seg = 2.4, count = 5, w = 0.7, club = false },
			stride = 6,
			horns = {
				{ v3(0.14, 0.4, -0.1), v3(0.36, 0.95, -0.1), v3(0.7, 1.3, 0.2), v3(0.95, 1.3, 0.7) },
				{ v3(0.3, 0.2, 0.05), v3(0.6, 0.4, 0.3), v3(0.7, 0.4, 0.7) },
			},
			hornR = 0.05,
			spines = { from = -5.6, to = 3.4, n = 9, h = 1.4, fan = 0 },
			light = 1.4,
			wings = 12,
		},
		{
			stand = 12.4,
			body = {
				{ 10.0, 1.1, 1.5, -1.0 },
				{ 7.4, 2.7, 3.0, -2.8 },
				{ 3.0, 3.4, 4.0, -3.8 },
				{ -2.0, 4.2, 5.8, -4.2 },
				{ -6.0, 5.2, 8.6, -3.2 },
				{ -9.6, 3.8, 10.4, 1.0 },
				{ -12.4, 2.7, 11.6, 5.2 },
				{ -14.0, 2.3, 12.0, 6.8 },
			},
			head = { at = v3(0, 9.6, -13.2), len = 8.4, wide = 0.85, tall = 1.15 },
			front = {
				hip = v3(4.4, 0.8, -6.0),
				upper = 8.2,
				lower = 8.0,
				ankle = 1.5,
				back = 0.6,
				thick = 2.2,
				knee = -1,
				toes = 3,
			},
			back = {
				hip = v3(2.7, 0, 6.2),
				upper = 7.2,
				lower = 6.4,
				ankle = 3.6,
				back = 1.9,
				thick = 2.4,
				knee = 1,
				toes = 3,
			},
			tail = { at = v3(0, 0.6, 9.4), seg = 4.4, count = 6, w = 1.3, club = false },
			stride = 11,
			horns = {
				{ v3(0.14, 0.4, -0.1), v3(0.4, 1.0, -0.1), v3(0.8, 1.5, 0.2), v3(1.1, 1.6, 0.8) },
				{ v3(0.3, 0.2, 0.05), v3(0.7, 0.5, 0.3), v3(1.0, 0.6, 0.8) },
				{ v3(0.3, 0.0, 0.0), v3(0.5, -0.1, 0.3), v3(0.6, -0.1, 0.6) },
			},
			hornR = 0.05,
			spines = { from = -10, to = 7.0, n = 11, h = 3.0, fan = 0 },
			light = 2.6,
			wings = 24,
		},
	},
} :: { [string]: { Spec } }

local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

-- Smooth lookup down a list of stations keyed by their first number (descending z).
local function along(list: { Station }, t: number): Station
	local n = #list - 1
	local i = math.clamp(math.floor(t * n), 0, n - 1)
	local f = t * n - i
	local p0, p1 = list[math.max(i, 1)], list[i + 1]
	local p2, p3 = list[i + 2], list[math.min(i + 3, #list)]
	local out: Station = {}
	for k = 1, #p1 do
		local a, b, c, d = p0[k], p1[k], p2[k], p3[k]
		out[k] = 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f * f * f)
	end
	return out
end

local function tubeCurve(list: { Vector3 }, k: number, side: number): { Vector3 }
	local pts: { Vector3 } = {}
	for i, p in list do
		pts[i] = v3(p.X * side, p.Y, p.Z) * k
	end
	return Mesh.curve(pts, 5)
end

local function spike(b: Mesh.Builder, path: { Vector3 }, r: number, look: Look, sides: number?)
	local colors: { Color3 } = {}
	for i = 1, #path do
		local t = (i - 1) / (#path - 1)
		colors[i] = mix(mix(look.back, look.bone, 0.45 + t * 1.2), look.tip, (t - 0.72) * 2.4)
	end
	b:tube(path, function(t: number): number
		return math.max(r * (1 - t) ^ 0.8 * (1 + sin(t * 40) * 0.05), r * 0.04)
	end, sides or 7, colors)
end

local function hidePaint(look: Look, k: number): (Vector3, Color3) -> Color3
	return function(p: Vector3, c: Color3): Color3
		local q = p / k
		local n = math.noise(q.X * 0.7, q.Y * 0.7, q.Z * 0.7)
		local fine = math.noise(q.X * 2.6 + 5, q.Y * 2.6, q.Z * 2.6)
		local out = mix(c, look.back, n * 0.8 + 0.05)
		return mix(out, look.belly, fine * 0.35)
	end
end

local function bodyMesh(spec: Spec, look: Look): MeshPart?
	local b = Mesh.new()
	local rings, sides = 34, 28
	local k = spec.stand / 3.6
	local loft: { { Vector3 } } = {}
	local z0, z1 = spec.body[1][1], spec.body[#spec.body][1]
	for r = 0, rings do
		local s = along(spec.body, r / rings)
		local z, w, top, bot = s[1], math.max(s[2], 0.05), s[3], s[4]
		local cy, hy = (top + bot) / 2, (top - bot) / 2
		local ring = Mesh.ring(CFrame.new(0, cy, z), w * 2, hy * 2, sides, 2.15)
		local mid = (z - z0) / (z1 - z0)
		for i, p in ring do
			local up = (p.Y - cy) / hy
			local side = abs(p.X) / w
			-- Ribs on the flank, a knuckled spine, and slabs of shoulder.
			local ribs = sin(z / k * 5.2 + up * 0.9) * 0.055 * k * exp(-((mid - 0.42) / 0.2) ^ 2) * side
			local spine = if up > 0.8 then 0.16 * k * (0.6 + 0.4 * sin(z / k * 7)) else 0
			local shoulder = exp(-((mid - 0.62) / 0.09) ^ 2 - ((up - 0.1) / 0.5) ^ 2) * 0.3 * k * side
			local haunch = exp(-((mid - 0.2) / 0.08) ^ 2 - ((up - 0.1) / 0.5) ^ 2) * 0.28 * k * side
			local lump = math.noise(p.X / k * 0.8, p.Y / k * 0.8, p.Z / k * 0.8) * 0.16 * k
			local out = v3(p.X / math.max(w, 0.1), 0, 0) * (ribs + shoulder + haunch + lump)
				+ v3(0, spine + lump * 0.6 * up, 0)
			ring[i] = p + out
		end
		loft[r + 1] = ring
	end
	b:loft(loft, look.hide)
	b:paint(hidePaint(look, k))
	b:paint(function(p: Vector3, c: Color3): Color3
		local s = along(spec.body, math.clamp((p.Z - z0) / (z1 - z0), 0, 1))
		local up = (p.Y - (s[3] + s[4]) / 2) / math.max((s[3] - s[4]) / 2, 0.1)
		local out = mix(c, look.back, (up - 0.05) * 1.5)
		out = mix(out, look.belly, (-0.5 - up) * 1.3)
		-- Torn stripes, like claw marks down the flank.
		local band = sin(p.Z / k * 2.3 + math.noise(p.Y / k, p.Z / k * 0.7, 3) * 4)
		if band > 0.55 and up > -0.45 then
			out = mix(out, look.back, 0.85)
		end
		-- Overlapping scutes down the chest and belly.
		if up < -0.2 then
			out = mix(out, look.back, 0.5 * math.max(sin((p.Z - p.Y * 0.8) / k * 6), 0) ^ 4)
		end
		return out
	end)
	b:shade({ low = 0.62, high = 1.12, under = 0.35, grain = 0.05 })
	-- Bone along the back.
	local sp = spec.spines
	for i = 1, sp.n do
		local t = (i - 1) / (sp.n - 1)
		local z = sp.from + (sp.to - sp.from) * t
		local s = along(spec.body, math.clamp((z - z0) / (z1 - z0), 0, 1))
		local tall = sp.h
			* (0.35 + 0.65 * sin(math.clamp(t * 0.95 + 0.12, 0, 1) * pi))
			* (0.86 + 0.28 * ((i * 7) % 5) / 5)
		for side = -1, 1, 2 do
			if sp.fan == 0 and side == 1 then
				break
			end
			local lean = sp.fan * side
			local base = v3(lean * s[2] * 1.1, s[3] - 0.25 * k, z)
			local tip = base + v3(lean * tall * 1.5, tall, tall * 0.55)
			local bend = base + v3(lean * tall * 0.9, tall * 0.62, tall * 0.12)
			spike(b, Mesh.curve({ base, bend, tip }, 4), tall * 0.17 + 0.05 * k, look, 6)
		end
	end
	return b:build({ material = Enum.Material.Leather, uv = 5 * k, smooth = 50, name = "Body" })
end

local HEAD = {
	{ 0.18, 0.24, 0.3, -0.2 },
	{ 0.02, 0.35, 0.42, -0.24 },
	{ -0.16, 0.37, 0.43, -0.2 },
	{ -0.32, 0.28, 0.33, -0.15 },
	{ -0.5, 0.185, 0.23, -0.11 },
	{ -0.7, 0.145, 0.165, -0.09 },
	{ -0.88, 0.115, 0.13, -0.08 },
	{ -1.0, 0.045, 0.05, -0.05 },
}
local JAW = {
	{ 0.1, 0.27, 0.06, -0.12 },
	{ -0.08, 0.33, 0.05, -0.2 },
	{ -0.3, 0.25, 0.03, -0.19 },
	{ -0.55, 0.16, 0.02, -0.14 },
	{ -0.78, 0.125, 0.03, -0.12 },
	{ -0.9, 0.06, 0.05, -0.06 },
}

local function teeth(b: Mesh.Builder, L: number, wide: number, list: { Station }, up: number, n: number, look: Look)
	for side = -1, 1, 2 do
		for i = 0, n - 1 do
			local t = 0.24 + 0.7 * i / (n - 1)
			local s = along(list, t)
			local long = L * (0.1 + 0.07 * abs(sin(i * 1.9 + 0.6))) * (if i == n - 2 then 1.7 else 1)
			local y = if up > 0 then s[3] * L else s[4] * L * 0.9
			local base = v3(side * s[2] * L * wide * 0.86, y - up * long * 0.15, s[1] * L)
			local tip = base + v3(side * long * 0.16, up * long, long * 0.18)
			b:tube({ base, base:Lerp(tip, 0.55), tip }, function(q: number): number
				return long * 0.17 * (1 - q) + 0.004
			end, 5, { mix(look.bone, look.tip, 0.35), look.bone, Color3.new(1, 0.97, 0.88) })
		end
	end
end

local function headMesh(spec: Spec, look: Look, moth: boolean): MeshPart?
	local b = Mesh.new()
	local L, wide, tall = spec.head.len, spec.head.wide, spec.head.tall
	local loft: { { Vector3 } } = {}
	local rings, sides = 26, 26
	for r = 0, rings do
		local s = along(HEAD, r / rings)
		local w, top, bot = math.max(s[2], 0.02) * wide, s[3] * tall, s[4]
		local cy, hy = (top + bot) / 2, (top - bot) / 2
		local ring = Mesh.ring(CFrame.new(0, cy * L, s[1] * L), w * 2 * L, hy * 2 * L, sides, 2.05)
		for i, p in ring do
			local q = p / L
			local side = abs(q.X) / math.max(w, 0.02)
			local up = (q.Y - cy) / hy
			-- Heavy brow, sunk eyes, wrinkled snout.
			local brow = exp(-((q.Z + 0.2) / 0.09) ^ 2 - ((side - 0.72) / 0.3) ^ 2) * (if up > 0.2 then 1 else 0)
			local eye = exp(-((q.Z + 0.29) / 0.06) ^ 2 - ((up - 0.3) / 0.28) ^ 2) * (if side > 0.5 then 1 else 0)
			local wrinkle = if q.Z < -0.45 and up > 0 then sin(q.Z * 60) * 0.006 else 0
			local cheek = exp(-((q.Z + 0.02) / 0.1) ^ 2 - ((up + 0.2) / 0.4) ^ 2) * 0.05 * side
			local dir = math.sign(q.X)
			ring[i] = (q + v3(dir * (brow * 0.05 + cheek - eye * 0.07), brow * 0.07 + wrinkle, 0)) * L
		end
		loft[r + 1] = ring
	end
	b:loft(loft, look.hide)
	b:paint(hidePaint(look, L / 3.4))
	b:paint(function(p: Vector3, c: Color3): Color3
		local q = p / L
		local out = mix(c, look.back, (q.Y - 0.1) * 3)
		-- A bone mask down the snout: the paint the whole hunt is about.
		local mask = 0.17 - abs(q.X) + (if q.Z < -0.3 then 0.02 else -0.04) + math.noise(q.X * 9, q.Z * 9) * 0.06
		if q.Y > 0.02 then
			out = mix(out, look.bone, mask * 16)
		end
		local eye = exp(-((q.Z + 0.29) / 0.075) ^ 2 - ((q.Y - 0.18) / 0.09) ^ 2)
		if abs(q.X) > 0.12 then
			out = mix(out, hex("120A0C"), eye * 1.5)
		end
		if q.Y < -0.06 then
			out = mix(out, hex("4A1512"), 0.75)
		end
		return out
	end)
	b:shade({ low = 0.7, high = 1.12, under = 0.25, grain = 0.05 })
	teeth(b, L, wide, HEAD, -1, 8, look)
	-- A scowl of bone over each eye, nostril slits, and cheek barbs that sweep back.
	for side = -1, 1, 2 do
		local function at(x: number, y: number, z: number): Vector3
			return v3(x * side * wide, y * tall, z) * L
		end
		local ridge =
			Mesh.curve({ at(0.03, 0.17, -0.58), at(0.13, 0.245, -0.41), at(0.26, 0.3, -0.24), at(0.4, 0.4, 0.05) }, 4)
		b:tube(ridge, function(t: number): number
			return L * (0.014 + 0.046 * sin(math.clamp(t, 0.04, 0.96) * pi))
		end, 7, mix(look.back, look.bone, if moth then 0.75 else 0.22))
		b:blob(v3(0.03, 0.022, 0.07) * L, 1, CFrame.new(at(0.06, 0.115, -0.93)), hex("120A0C"))
		for i = 0, 2 do
			local p = at(0.33, 0.12 - i * 0.12, 0.02 + i * 0.03)
			spike(b, { p, p + at(0.12, 0.03, 0.12), p + at(0.16, 0.08, 0.3 - i * 0.04) }, L * 0.045, look, 6)
		end
	end
	for i, horn in spec.horns do
		local centre = horn[1].X == 0
		for side = -1, 1, 2 do
			if centre and side == 1 then
				break
			end
			local path = tubeCurve(horn, L, side)
			if moth then
				-- Feathered antennae: a stem with a comb of fine barbs.
				b:tube(path, function(t: number): number
					return L * spec.hornR * (1 - t * 0.8)
				end, 5, look.bone)
				for j = 3, #path - 1 do
					local dir = (path[j + 1] - path[j]).Unit
					local out = dir:Cross(v3(0, 0, 1)).Unit
					local long = L * 0.24 * sin(j / #path * pi)
					for s2 = -1, 1, 2 do
						local tip = path[j] + (out * s2 + dir * 0.8) * long
						b:tube({ path[j], tip }, L * 0.012, 4, mix(look.bone, look.glow, 0.35))
					end
				end
			else
				spike(b, path, L * spec.hornR * (if i > 1 then 0.8 else 1), look, 8)
				-- Tines on the crown, only once it is grown.
				if #spec.horns > 3 and i <= 2 then
					for _, j in { 7, 11 } do
						local p = path[j]
						local dir = v3(side * 0.5, 0.8, 0.6).Unit
						spike(b, { p, p + dir * L * 0.14, p + (dir + v3(0, 0.3, -0.2)) * L * 0.26 }, L * 0.04, look, 6)
					end
				end
			end
		end
	end
	return b:build({ material = Enum.Material.Leather, uv = 5, smooth = 48, name = "Head" })
end

local function jawMesh(spec: Spec, look: Look): MeshPart?
	local b = Mesh.new()
	local L, wide = spec.head.len, spec.head.wide
	local loft: { { Vector3 } } = {}
	for r = 0, 16 do
		local s = along(JAW, r / 16)
		local cy, hy = (s[3] + s[4]) / 2, (s[3] - s[4]) / 2
		loft[r + 1] =
			Mesh.ring(CFrame.new(0, cy * L, s[1] * L), math.max(s[2], 0.02) * 2 * wide * L, hy * 2 * L, 18, 2.6)
	end
	b:loft(loft, look.hide)
	b:paint(function(p: Vector3, c: Color3): Color3
		local q = p / L
		if q.Y > -0.02 then
			return hex("5A1A14")
		end
		return mix(mix(c, look.back, 0.35), look.belly, (-q.Y - 0.06) * 7)
	end)
	b:shade({ low = 0.7, high = 1.1, under = 0.3 })
	teeth(b, L, wide, JAW, 1, 7, look)
	-- Chin barbs.
	for side = -1, 1, 2 do
		local at = v3(side * 0.12 * wide, -0.12, -0.7) * L
		spike(
			b,
			{ at, at + v3(side * 0.03, -0.09, 0.06) * L, at + v3(side * 0.04, -0.13, 0.17) * L },
			0.035 * L,
			look,
			5
		)
	end
	return b:build({ material = Enum.Material.Leather, uv = 5, smooth = 48, name = "Jaw" })
end

local function limbMesh(len: number, r0: number, r1: number, look: Look, name: string, spur: boolean): MeshPart?
	local b = Mesh.new()
	local loft: { { Vector3 } } = {}
	for i = 0, 12 do
		local t = i / 12
		local bulge = 1 + 0.42 * exp(-((t - 0.26) / 0.2) ^ 2)
		local joint = 1 + 0.25 * exp(-((t - 1) / 0.12) ^ 2)
		local r = (r0 + (r1 - r0) * t ^ 0.8) * bulge * joint
		if i == 0 then
			r *= 0.55
		end
		loft[i + 1] = Mesh.ring(CFrame.new(0, 0.12 * r, -len * t), r * 1.7, r * 2.1, 12)
	end
	b:loft(loft, look.hide)
	b:paint(hidePaint(look, r0 / 0.7))
	b:paint(function(p: Vector3, c: Color3): Color3
		return mix(c, look.back, 0.15 + (-p.Z / len) * 0.75)
	end)
	b:shade({ low = 0.8, high = 1.08, under = 0.2 })
	if spur then
		local at = v3(0, r0 * 0.1, -len * 0.06)
		spike(b, { at, at + v3(0, r0 * 1.3, 0.2 * r0), at + v3(0, r0 * 2.1, 1.1 * r0) }, r0 * 0.36, look, 6)
	end
	return b:build({ material = Enum.Material.Leather, uv = 4, smooth = 60, name = name })
end

-- Ankle at the origin, ground at y = -ankle, toes forward.
local function footMesh(leg: Leg, look: Look): MeshPart?
	local b = Mesh.new()
	local r = leg.thick * 0.5
	local h = leg.ankle
	local heel = v3(0, -h + r * 0.55, -leg.back)
	b:tube({ v3(0, 0.1 * r, 0.05), heel:Lerp(Vector3.zero, 0.45), heel }, function(t: number): number
		return r * (0.95 + 0.35 * t)
	end, 9, mix(look.back, look.hide, 0.3))
	b:blob(
		v3(r * 3.0, r * 1.3, r * 3.0),
		2,
		CFrame.new(heel + v3(0, -r * 0.05, -r * 0.4)),
		look.back,
		Mesh.rough(0.08, 1.5, 2)
	)
	for i = 1, leg.toes do
		local a = (i - (leg.toes + 1) / 2) / leg.toes * 1.5
		local dir = v3(sin(a), 0, -cos(a))
		local p0 = heel + dir * r * 0.9
		local p1 = p0 + dir * r * 1.3 + v3(0, r * 0.3, 0)
		local p2 = p1 + dir * r * 0.9 + v3(0, -r * 0.55, 0)
		b:tube({ p0, p1, p2 }, function(t: number): number
			return r * (0.5 - 0.12 * t)
		end, 7, look.back)
		spike(
			b,
			{ p2 - dir * r * 0.2, p2 + dir * r * 0.9 + v3(0, r * 0.25, 0), p2 + dir * r * 1.9 - v3(0, r * 0.35, 0) },
			r * 0.4,
			look,
			6
		)
	end
	b:shade({ low = 0.7, high = 1.1, under = 0.3 })
	return b:build({ material = Enum.Material.Leather, uv = 4, smooth = 55, name = "Foot" })
end

local function tailMesh(spec: Spec, look: Look): MeshPart?
	local b = Mesh.new()
	local len, w = spec.tail.seg, spec.tail.w
	local loft: { { Vector3 } } = {}
	for i = 0, 6 do
		local t = i / 6
		local r = w * (1 - 0.2 * t) * (if i == 0 then 0.7 else 1) * (1 + 0.08 * sin(t * pi))
		loft[i + 1] = Mesh.ring(CFrame.new(0, 0, w * 0.4 - (len + w * 0.6) * t), r * 1.7, r * 2, 12)
	end
	b:loft(loft, look.hide)
	b:paint(hidePaint(look, w / 0.6))
	b:paint(function(p: Vector3, c: Color3): Color3
		return mix(mix(c, look.back, 0.25 + p.Y / w), look.belly, (-p.Y / w - 0.45) * 1.2)
	end)
	b:shade({ low = 0.7, high = 1.1, under = 0.3 })
	local at = v3(0, w * 0.75, -len * 0.45)
	spike(b, { at, at + v3(0, w * 0.9, -w * 0.4), at + v3(0, w * 1.5, -w * 1.2) }, w * 0.36, look, 6)
	return b:build({ material = Enum.Material.Leather, uv = 4, smooth = 55, name = "Tail" })
end

local function clubMesh(spec: Spec, look: Look): MeshPart?
	local b = Mesh.new()
	local w = spec.tail.w
	if spec.tail.club then
		b:blob(
			v3(2.6, 1.9, 2.9) * w,
			2,
			CFrame.new(0, 0, -w),
			mix(look.back, look.bone, 0.35),
			Mesh.rough(0.14, 1.6, 4)
		)
		for i = 0, 6 do
			local a = i / 7 * 2 * pi
			local d = v3(cos(a), 0.35 * sin(a * 2), sin(a))
			spike(
				b,
				{ v3(0, 0, -w) + d * w, v3(0, 0, -w) + d * w * 1.8, v3(0, 0.2 * w, -w * 1.4) + d * w * 2.3 },
				w * 0.42,
				look,
				6
			)
		end
	else
		spike(
			b,
			Mesh.curve({ v3(0, 0, w * 0.3), v3(0, 0.3 * w, -1.6 * w), v3(0, 1.3 * w, -3.4 * w) }, 4),
			w * 0.75,
			look,
			8
		)
	end
	b:shade({ low = 0.75, high = 1.1 })
	return b:build({ material = Enum.Material.Leather, uv = 4, smooth = 45, name = "Club" })
end

-- Everything that burns from inside: eyes on the head, gill slits on the throat, cracks along the flank.
local function headGlow(spec: Spec, look: Look): MeshPart?
	local b = Mesh.new()
	local L, wide = spec.head.len, spec.head.wide
	for side = -1, 1, 2 do
		b:blob(
			v3(0.05, 0.07, 0.12) * L,
			1,
			CFrame.new(v3(side * 0.3 * wide, 0.2 * spec.head.tall, -0.29) * L),
			look.glow
		)
		b:blob(
			v3(0.035, 0.045, 0.07) * L,
			1,
			CFrame.new(v3(side * 0.235 * wide, 0.2 * spec.head.tall, -0.42) * L),
			look.glow
		)
	end
	b:blob(v3(0.3 * wide, 0.05, 0.62) * L, 1, CFrame.new(v3(0, -0.1, -0.3) * L), look.glow)
	return b:build({ material = Enum.Material.Neon, name = "HeadGlow" })
end

-- A point on the hide: z along the body, up -1 belly to 1 spine, side -1 or 1.
local function skinOf(spec: Spec): (number, number, number, number) -> Vector3
	local z0, z1 = spec.body[1][1], spec.body[#spec.body][1]
	return function(z: number, up: number, side: number, lift: number): Vector3
		local s = along(spec.body, math.clamp((z - z0) / (z1 - z0), 0, 1))
		local cy, hy = (s[3] + s[4]) / 2, (s[3] - s[4]) / 2
		local e = 2 / 2.15
		local a = up * pi / 2
		return v3(side * (s[2] * abs(cos(a)) ^ e + lift), cy + math.sign(a) * abs(sin(a)) ^ e * (hy + lift), z)
	end
end

local function bodyGlow(spec: Spec, look: Look, stage: number): MeshPart?
	local b = Mesh.new()
	local k = spec.stand / 3.6
	local skin = skinOf(spec)
	for side = -1, 1, 2 do
		-- Throat slits.
		for i = 0, 2 do
			local z = spec.head.at.Z + (0.55 + i * 0.5) * k
			local path = {
				skin(z, 0.35, side, 0.02 * k),
				skin(z + 0.12 * k, -0.1, side, 0.05 * k),
				skin(z - 0.02, -0.6, side, 0.03 * k),
			}
			b:tube(Mesh.curve(path, 4), function(t: number): number
				return 0.07 * k * sin(math.clamp(t, 0.02, 0.98) * pi)
			end, 5, look.glow)
		end
		-- Cracks spread down the flank as it grows.
		for i = 1, (stage - 1) * 4 do
			local z = spec.body[6][1] + (i - 0.5) * (spec.body[2][1] - spec.body[6][1]) / ((stage - 1) * 4)
			local pts: { Vector3 } = {}
			for j = 0, 4 do
				local up = 0.72 - j * 0.24
				local jag = math.noise(i * 3.1, j * 1.7, 2) * 1.0 * k
				pts[j + 1] = skin(z + jag, up, side, 0.03 * k + 0.02 * k * stage)
			end
			b:tube(pts, function(t: number): number
				return 0.055 * k * (1 - t) + 0.008
			end, 4, look.glow)
		end
	end
	return b:build({ material = Enum.Material.Neon, name = "BodyGlow" })
end

-- A moth wing hung from the shoulder: spars, a scalloped edge and eye-spots that burn.
local function wingMesh(spec: Spec, look: Look, side: number): MeshPart?
	local b = Mesh.new()
	local W = spec.wings or 6
	local function height(u: number, v: number): Vector3
		-- u: root to tip, v: leading edge to trailing edge
		local reach = W * (0.35 + 0.65 * cos((v - 0.12) * 1.45)) * (1 + 0.05 * sin(v * 26))
		local fold = 0.12 * W * sin(u * 2.4) + 0.03 * W * sin(v * 18) * u
		return v3(side * u * reach, fold + 0.18 * W * u, -0.18 * W * u + v * W * 0.95 * (0.45 + 0.55 * u))
	end
	local nu, nv = 14, 14
	for face = 1, 2 do
		local base = #b.p
		for i = 0, nu do
			for j = 0, nv do
				local u, v = i / nu, j / nv
				local spot = ((u - 0.62) / 0.16) ^ 2 + ((v - 0.35) / 0.13) ^ 2
				local spar = abs(sin(v * 9 + u * 0.6))
				local col = mix(look.back, look.hide, u * 0.9 + math.noise(u * 6, v * 6) * 0.5)
				col = mix(col, look.bone, (0.16 - spar) * 5)
				if spot < 1 then
					col = if spot < 0.3 then hex("0C1020") else mix(look.glow, look.bone, 0.2)
				elseif spot < 1.6 then
					col = hex("151A2C")
				end
				b:vert(height(u, v), col)
			end
		end
		for i = 0, nu - 1 do
			for j = 0, nv - 1 do
				local a = base + i * (nv + 1) + j + 1
				local c = a + nv + 1
				if (face == 1) == (side == 1) then
					b:quad(a, a + 1, c + 1, c)
				else
					b:quad(a, c, c + 1, a + 1)
				end
			end
		end
	end
	return b:build({ material = Enum.Material.Fabric, uv = 6, smooth = 60, name = "Wing" })
end

export type Set = { [string]: MeshPart }
local cache: { [string]: Set } = {}
local building: { [string]: boolean } = {}

-- Sculpts one creature (about a third of a second, spread over frames) and keeps it.
-- The marks you left on it: three gashes per wound. The open one burns, the rest have healed pale.
local WHERE: { [string]: { number } } = {
	leftShoulder = { 0.66, -1, 0.3 },
	rightShoulder = { 0.66, 1, 0.3 },
	leftFlank = { 0.42, -1, 0.17 },
	rightFlank = { 0.42, 1, 0.17 },
	tail = { 0.14, 0, 0.24 },
}
local wounds: { [string]: MeshPart } = {}
function BeastMesh.wound(species: string, stage: number, zone: string, open: boolean): MeshPart?
	local key = species .. stage .. zone .. tostring(open)
	if wounds[key] then
		return wounds[key]
	end
	local spec = BeastMesh.Specs[species][stage]
	local k = spec.stand / 3.6
	local b = Mesh.new()
	local fat = (if open then 0.17 else 0.09) * k
	local color = if open then hex("FFC447") else hex("E9B9A2")
	local at = WHERE[zone]
	for i = -1, 1 do
		local pts: { Vector3 } = {}
		if at then
			local skin = skinOf(spec)
			local z0, z1 = spec.body[1][1], spec.body[#spec.body][1]
			local z = z0 + (z1 - z0) * at[1] + i * 0.62 * k
			for j = 0, 4 do
				local f = j / 4
				if at[2] == 0 then
					local across = f * 2 - 1
					local side = if across < 0 then -1 else 1
					pts[j + 1] = skin(z + across * 0.5 * k, 1 - abs(across) * 0.55, side, at[3] * k)
				else
					pts[j + 1] = skin(z - (f - 0.5) * 1.1 * k, 0.72 - f * 0.95, at[2], at[3] * k)
				end
			end
		else
			local len = spec.head.len
			for j = 0, 4 do
				local across = j / 2 - 1
				local s = along(HEAD, math.clamp(0.52 + i * 0.1 + across * 0.07, 0, 1))
				pts[j + 1] = v3(
					across * s[2] * len * spec.head.wide * 0.95,
					(s[3] - abs(across) ^ 2 * 0.09) * len * spec.head.tall + 0.03 * k,
					s[1] * len
				)
			end
		end
		b:tube(Mesh.curve(pts, 3), function(t: number): number
			return fat * sin(math.clamp(t, 0.03, 0.97) * pi) * (if i == 0 then 1 else 0.75)
		end, 6, color)
	end
	local part = b:build({
		material = if open then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		name = "Wound",
	})
	if part then
		wounds[key] = part
	end
	return part
end

-- With `calm` the pieces are sculpted one per few frames, unless somebody turns up who needs the beast now.
local hurry: { [string]: boolean } = {}
function BeastMesh.get(species: string, stage: number, calm: boolean?): Set
	local key = species .. stage
	if building[key] and not calm then
		hurry[key] = true
	end
	while building[key] do
		task.wait()
	end
	if cache[key] then
		return cache[key]
	end
	building[key] = true
	local spec = BeastMesh.Specs[species][stage]
	local look = BeastMesh.Looks[species]
	local jobs: { [string]: () -> MeshPart? } = {
		body = function()
			return bodyMesh(spec, look)
		end,
		head = function()
			return headMesh(spec, look, spec.wings ~= nil)
		end,
		jaw = function()
			return jawMesh(spec, look)
		end,
		frontUpper = function()
			return limbMesh(spec.front.upper, spec.front.thick, spec.front.thick * 0.6, look, "FrontUpper", stage > 1)
		end,
		frontLower = function()
			return limbMesh(
				spec.front.lower,
				spec.front.thick * 0.66,
				spec.front.thick * 0.42,
				look,
				"FrontLower",
				true
			)
		end,
		frontFoot = function()
			return footMesh(spec.front, look)
		end,
		backUpper = function()
			return limbMesh(spec.back.upper, spec.back.thick * 1.15, spec.back.thick * 0.62, look, "BackUpper", false)
		end,
		backLower = function()
			return limbMesh(spec.back.lower, spec.back.thick * 0.64, spec.back.thick * 0.4, look, "BackLower", false)
		end,
		backFoot = function()
			return footMesh(spec.back, look)
		end,
		tail = function()
			return tailMesh(spec, look)
		end,
		club = function()
			return clubMesh(spec, look)
		end,
		headGlow = function()
			return headGlow(spec, look)
		end,
		bodyGlow = function()
			return bodyGlow(spec, look, stage)
		end,
	}
	if spec.wings then
		for name, side in { wingL = -1, wingR = 1 } :: { [string]: number } do
			jobs[name] = function()
				return wingMesh(spec, look, side)
			end
		end
	end
	if calm then
		local set: Set = {} :: any
		for name, job in table.clone(jobs) do
			if hurry[key] then
				break
			end
			(set :: any)[name] = Mesh.all({ [name] = job })[name]
			jobs[name] = nil
			task.wait(0.05)
		end
		for name, part in Mesh.all(jobs) do
			(set :: any)[name] = part
		end
		cache[key] = set
	else
		cache[key] = Mesh.all(jobs)
	end
	building[key] = nil
	hurry[key] = nil
	return cache[key]
end

return BeastMesh
