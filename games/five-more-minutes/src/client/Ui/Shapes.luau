--!strict
--[[ The outline of every thing, as lines to sew along. A box from -1 to 1, y up.
  Shapes.of(id) -> { { Vector2 } } ]]
local Shapes = {}

type Line = { Vector2 }
local V = Vector2.new

local function L(...: number): Line
	local v, out = { ... }, {}
	for i = 1, #v, 2 do
		table.insert(out, V(v[i], v[i + 1]))
	end
	return out
end
local function O(x: number, y: number, rx: number, ry: number?, from: number?, to: number?): Line
	local a0, a1, out = from or 0, to or 360, {}
	local n = math.max(6, math.floor(math.abs(a1 - a0) / 12))
	for k = 0, n do
		local a = math.rad(a0 + (a1 - a0) * k / n)
		table.insert(out, V(x + math.cos(a) * rx, y + math.sin(a) * (ry or rx)))
	end
	return out
end
local function J(...: Line): Line
	local out = {}
	for _, s in { ... } do
		table.move(s, 1, #s, #out + 1, out)
	end
	return out
end
-- a soft line through these points
local function S(shut: boolean, ...: number): Line
	local p = L(...)
	local n, out = #p, {}
	local function at(i: number): Vector2
		return if shut then p[(i - 1) % n + 1] else p[math.clamp(i, 1, n)]
	end
	for i = 1, if shut then n else n - 1 do
		local a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
		for k = 0, 5 do
			local t = k / 6
			local t2, t3 = t * t, t * t * t
			table.insert(
				out,
				(b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t2 + (b * 3 - a - c * 3 + d) * t3) * 0.5
			)
		end
	end
	table.insert(out, at(if shut then 1 else n))
	return out
end

local function rays(n: number, r0: number, r1: number): { Line }
	local out: { Line } = {}
	for i = 1, n do
		local a = i / n * 2 * math.pi
		table.insert(out, { V(math.cos(a) * r0, math.sin(a) * r0), V(math.cos(a) * r1, math.sin(a) * r1) })
	end
	return out
end
local sun = rays(10, 0.68, 0.98)
table.insert(sun, 1, O(0, 0, 0.5))

local all: { [string]: { Line } } = {
	sock = {
		S(
			false,
			-0.35,
			0.95,
			-0.36,
			0.1,
			-0.5,
			-0.2,
			-0.75,
			-0.6,
			-0.5,
			-0.92,
			0.1,
			-0.85,
			0.75,
			-0.75,
			0.86,
			-0.4,
			0.55,
			-0.18,
			0.3,
			0,
			0.32,
			0.95
		),
		L(-0.36, 0.95, 0.33, 0.95),
		L(-0.36, 0.62, 0.32, 0.62),
	},
	button = {
		O(0, 0, 0.86),
		O(0, 0, 0.6),
		O(0.2, 0.2, 0.07),
		O(-0.2, 0.2, 0.07),
		O(0.2, -0.2, 0.07),
		O(-0.2, -0.2, 0.07),
	},
	sheep = {
		J(
			O(0.62, 0.05, 0.3, 0.3, -70, 90),
			O(0.3, 0.42, 0.3, 0.26, 10, 170),
			O(-0.2, 0.48, 0.28, 0.26, 20, 190),
			O(-0.45, 0.02, 0.2, 0.28, 120, 250),
			O(-0.1, -0.32, 0.3, 0.2, 200, 340),
			O(0.42, -0.28, 0.32, 0.2, 200, 330)
		),
		S(true, -0.5, 0.3, -0.72, 0.36, -0.95, 0.08, -0.86, -0.22, -0.62, -0.16),
		L(-0.2, -0.5, -0.2, -0.88),
		L(0.42, -0.5, 0.42, -0.88),
	},
	sea = {
		J(O(0, 0.1, 0.78, 0.78, 200, 340), L(0.73, 0.4), O(0, 0.1, 0.78, 0.78, 22, 158), L(-0.73, -0.16)),
		S(false, -0.74, 0.1, -0.5, 0.28, -0.25, 0.1, 0, 0.28, 0.25, 0.1, 0.5, 0.28, 0.74, 0.1),
		L(-0.45, -0.66, -0.55, -0.92, 0.55, -0.92, 0.45, -0.66),
	},
	cloud = {
		J(
			O(-0.52, 0.18, 0.36, 0.32, 270, 95),
			O(-0.1, 0.46, 0.38, 0.36, 165, 25),
			O(0.48, 0.24, 0.38, 0.36, 100, -90),
			L(-0.52, -0.14)
		),
		L(-0.4, -0.4, -0.5, -0.72),
		L(0.05, -0.4, -0.05, -0.72),
		L(0.5, -0.4, 0.4, -0.72),
	},
	teapot = {
		J(O(0, -0.2, 0.58, 0.54, 130, 410), L(-0.36, 0.22)),
		O(0.56, -0.12, 0.34, 0.34, -60, 75),
		S(false, -0.55, -0.25, -0.78, -0.05, -0.8, 0.25, -0.98, 0.36),
		J(L(-0.4, 0.26), O(0, 0.26, 0.38, 0.2, 170, 10)),
		O(0, 0.56, 0.1),
	},
	moon = { J(O(0.05, 0, 0.86, 0.9, 62, 298), O(0.46, 0, 0.6, 0.8, 268, 92)) },
	door = {
		J(L(-0.5, -0.95, -0.5, 0.5), O(0, 0.5, 0.5, 0.45, 180, 0), L(0.5, -0.95, -0.5, -0.95)),
		J(L(-0.3, -0.75, -0.3, 0.42), O(0, 0.42, 0.3, 0.3, 180, 0), L(0.3, -0.75, -0.3, -0.75)),
		O(0.17, -0.2, 0.06),
	},
	whale = {
		S(
			false,
			0.5,
			0.02,
			0.72,
			0.18,
			0.66,
			0.46,
			0.92,
			0.36,
			0.98,
			0.6,
			0.98,
			0.1,
			0.74,
			-0.26,
			0.2,
			-0.52,
			-0.45,
			-0.5,
			-0.88,
			-0.28,
			-0.94,
			0.08,
			-0.62,
			0.38,
			-0.1,
			0.36,
			0.5,
			0.02
		),
		O(-0.55, 0.02, 0.1, 0.08, 200, 340),
		S(false, -0.36, 0.5, -0.36, 0.72, -0.55, 0.84),
		S(false, -0.36, 0.72, -0.2, 0.86, -0.12, 0.76),
	},
	train = {
		J(L(-0.8, -0.35, -0.8, 0.14, -0.05, 0.14, -0.05, 0.62, 0.72, 0.62, 0.72, -0.35, -0.8, -0.35)),
		L(-0.62, 0.16, -0.66, 0.56, -0.38, 0.56, -0.42, 0.16),
		L(0.15, 0.14, 0.15, 0.42, 0.52, 0.42, 0.52, 0.14, 0.15, 0.14),
		O(-0.48, -0.58, 0.22),
		O(0.4, -0.58, 0.22),
	},
	sun = sun,
	tree = {
		J(O(0, -0.28, 0.62, 0.6, 72, -252)),
		L(-0.17, 0.3, -0.13, 0.84),
		L(0.17, 0.3, 0.13, 0.84),
		S(false, -0.6, 0.95, -0.3, 0.9, -0.13, 0.78, 0, 0.96, 0.13, 0.78, 0.3, 0.9, 0.6, 0.95),
	},
	rainbow = { O(0, -0.5, 0.94, 1.2, 0, 180), O(0, -0.5, 0.68, 0.9, 0, 180), O(0, -0.5, 0.42, 0.6, 0, 180) },
	clock = {
		O(0, 0, 0.74),
		L(0, 0, 0, 0.5),
		L(0, 0, -0.32, 0.12),
		L(-0.46, -0.64, -0.66, -0.92),
		L(0.46, -0.64, 0.66, -0.92),
		O(-0.5, 0.78, 0.2, 0.18, 20, 220),
		O(0.5, 0.78, 0.2, 0.18, -40, 160),
	},
	light = {
		J(L(-0.62, -0.05), O(0, -0.05, 0.62, 0.8, 180, 0), L(-0.62, -0.05)),
		L(-0.2, -0.1, -0.26, -0.75),
		L(0.2, -0.1, 0.26, -0.75),
		L(-0.5, -0.85, 0.5, -0.85),
	},
}

function Shapes.of(id: string): { Line }
	return all[id] or { O(0, 0, 0.7) }
end

return Shapes
