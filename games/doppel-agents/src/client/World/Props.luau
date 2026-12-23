--!strict
-- Furniture, treasures, planting, pictures and lamps. One sculpted mesh per kind, shared by every room.
local RunService = game:GetService("RunService")

local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local P = require(script.Parent.Parent.Palette)
local Paints = require(script.Parent.Paints)
local Shell = require(script.Parent.Shell)
local Themes = require(script.Parent.Themes)

local Props = {}

local C = Color3.fromRGB
local V2, V3, CF, Ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local STEEL = C(120, 122, 134)
local GLASS = C(196, 226, 226)
local root = Shell.root
local deco = Shell.deco

local kinds: { [string]: MeshPart } = {}
local spinning: { { part: BasePart, base: CFrame, axis: Vector3, speed: number } } = {}
local swaying: { { part: BasePart, base: CFrame, seed: number } } = {}

local function lathe(b: any, pts: { { number } }, sides: number, cf: CFrame?, color: any)
	local prof = {}
	for i, p in pts do
		prof[i] = V2(p[1], p[2])
	end
	b:lathe(prof, sides, cf, color)
end

local function leg(b: any, x: number, z: number, h: number, color: Color3, r: number?)
	local q = r or 0.13
	b:tube({ V3(x, 0, z), V3(x * 0.96, h, z * 0.96) }, function(t: number)
		return q * (0.6 + t * 0.6)
	end, 8, color)
end

local function flute(b: any, at: CFrame, scale: number)
	local s = scale
	lathe(b, {
		{ 0, 0 },
		{ 0.15 * s, 0 },
		{ 0.03 * s, 0.05 * s },
		{ 0.025 * s, 0.34 * s },
		{ 0.1 * s, 0.44 * s },
		{ 0.13 * s, 0.68 * s },
		{ 0, 0.68 * s },
	}, 7, at, { GLASS, GLASS, GLASS, C(240, 196, 92), C(246, 206, 104), C(255, 236, 170) })
end

local function bottle(b: any, at: CFrame, color: Color3)
	lathe(b, {
		{ 0, 0 },
		{ 0.17, 0 },
		{ 0.17, 0.62 },
		{ 0.07, 0.8 },
		{ 0.07, 1.05 },
		{ 0, 1.05 },
	}, 8, at, color)
	b:box(V3(0.36, 0.26, 0.05), 0.02, at * CF(0, 0.34, -0.16), P.ivory)
end

local function book(b: any, at: CFrame, w: number, h: number, d: number, color: Color3)
	b:box(V3(w, h, d), 0.03, at * CF(0, h / 2, 0), color)
	b:box(V3(w + 0.01, 0.05, d * 0.98), 0.01, at * CF(0, h * 0.8, -0.02), P.brass)
end

local function finish(b: any, name: string, smooth: number?): MeshPart?
	b:shade({ low = 0.68, high = 1.08, under = 0.35, grain = 0.03, tint = C(90, 56, 100) })
	return b:build({ smooth = smooth or 40, name = name })
end

local J: { [string]: () -> MeshPart? } = {}

function J.sofa()
	local b = Mesh.new()
	local v, d = P.teal, P.deepTeal
	b:box(V3(6.6, 0.7, 2.6), 0.18, CF(0, 0.85, 0), d)
	for i = -1, 1 do
		b:box(V3(1.95, 0.55, 2.1), 0.2, CF(i * 1.98, 1.4, -0.2), v)
	end
	-- Channelled shell back.
	for i = -5, 5 do
		local h = 3.1 - math.abs(i) * 0.12
		b:tube({ V3(i * 0.58, 0.9, 0.9), V3(i * 0.62, h, 1.25) }, 0.36, 8, v)
	end
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve({
				V3(s * 3.2, 0.7, -1.1),
				V3(s * 3.35, 1.9, -1.15),
				V3(s * 3.35, 2.1, 0.2),
				V3(s * 3.3, 2.5, 1.1),
			}, 4),
			0.36,
			9,
			v
		)
		for z = -1, 1, 2 do
			leg(b, s * 2.9, z, 0.55, P.brass)
		end
	end
	b:box(V3(6.7, 0.12, 2.7), 0.04, CF(0, 0.55, 0), P.brass)
	b:box(V3(0.95, 0.95, 0.35), 0.15, CF(2.3, 2, 0.35) * Ang(-0.3, 0, 0.2), P.ochre)
	b:box(V3(0.95, 0.95, 0.35), 0.15, CF(-2.4, 2, 0.35) * Ang(-0.3, 0, -0.15), P.burgundy)
	return finish(b, "sofa", 50)
end

function J.plantpot()
	local b = Mesh.new()
	lathe(b, {
		{ 0, 0 },
		{ 0.75, 0 },
		{ 0.8, 0.2 },
		{ 0.62, 0.4 },
		{ 1.05, 1.3 },
		{ 1.15, 1.6 },
		{ 1, 1.62 },
		{ 0.95, 1.45 },
		{ 0, 1.45 },
	}, 18, nil, { P.brass, P.brass, P.brass, P.burgundy, P.burgundy, P.brass, P.brass, C(52, 34, 28) })
	b:tube(Mesh.curve({ V3(0, 1.3, 0), V3(0.12, 2.6, 0.05), V3(-0.05, 4.1, 0) }, 5), function(t: number)
		return 0.2 - t * 0.07
	end, 8, C(116, 80, 52))
	return finish(b, "plantpot")
end

function J.palm()
	-- Fronds only, so the crown can sway on its trunk. Origin at the crown.
	local b = Mesh.new()
	local n = 13
	for i = 1, n do
		local a = i / n * 2 * pi * 2.4
		local lift = 0.5 + (i % 4) * 0.42
		local reach = 2.5 - (i % 4) * 0.22
		local out = V3(cos(a), 0, sin(a))
		local side = V3(-sin(a), 0, cos(a))
		local steps = 9
		local prev: { number }? = nil
		local dark, light = C(34, 82, 58), C(82, 140, 82)
		for k = 0, steps do
			local t = k / steps
			local at = out * (reach * t) + V3(0, lift * 2.2 * t - (lift + 1.4) * 1.35 * t * t, 0)
			local w = (sin(math.min(1, t * 1.1 + 0.08) * pi) * 0.42 + 0.02) * (if k % 2 == 0 then 0.62 else 1)
			local c = dark:Lerp(light, t)
			local l = b:vert(at + side * w - V3(0, w * 0.55, 0), c)
			local m = b:vert(at, light)
			local r = b:vert(at - side * w - V3(0, w * 0.55, 0), c)
			if prev then
				b:quad(prev[1], prev[2], m, l)
				b:quad(prev[2], prev[3], r, m)
				b:quad(l, m, prev[2], prev[1])
				b:quad(m, r, prev[3], prev[2])
			end
			prev = { l, m, r }
		end
	end
	return b:build({ smooth = 30, name = "palm" })
end

function J.desk()
	local b = Mesh.new()
	local w = C(112, 62, 38)
	b:box(V3(6.4, 0.24, 2.8), 0.08, CF(0, 3, 0), w)
	b:box(V3(5.4, 0.06, 2), 0.02, CF(0, 3.13, 0), P.deepTeal)
	for s = -1, 1, 2 do
		b:box(V3(1.7, 2.8, 2.5), 0.08, CF(s * 2.2, 1.45, 0), w)
		for i = 0, 2 do
			b:box(V3(1.4, 0.72, 0.1), 0.05, CF(s * 2.2, 0.6 + i * 0.85, 1.28), C(136, 78, 46))
			b:box(V3(0.5, 0.1, 0.12), 0.03, CF(s * 2.2, 0.6 + i * 0.85, 1.38), P.brass)
		end
		b:box(V3(1.4, 2.2, 0.1), 0.05, CF(s * 2.2, 1.45, -1.28), C(136, 78, 46))
	end
	b:box(V3(2.8, 1.6, 0.2), 0.05, CF(0, 2, -1), w)
	b:box(V3(1.3, 0.05, 0.95), 0.01, CF(-0.9, 3.2, -0.2) * Ang(0, 0.2, 0), P.manila)
	b:box(V3(1, 0.04, 0.8), 0.01, CF(-0.8, 3.25, -0.2) * Ang(0, -0.1, 0), P.ivory)
	-- Rotary telephone.
	b:box(V3(0.9, 0.4, 0.8), 0.14, CF(1.7, 3.35, 0.1), P.red)
	lathe(b, { { 0, 0 }, { 0.28, 0 }, { 0.26, 0.1 }, { 0, 0.1 } }, 12, CF(1.7, 3.54, -0.06) * Ang(-0.3, 0, 0), P.ivory)
	b:tube({ V3(1.2, 3.8, 0.2), V3(1.45, 3.75, 0.2), V3(1.95, 3.75, 0.2), V3(2.2, 3.8, 0.2) }, 0.12, 8, P.red)
	lathe(
		b,
		{ { 0, 0 }, { 0.4, 0 }, { 0.35, 0.1 }, { 0.06, 0.16 }, { 0.06, 1 }, { 0, 1 } },
		12,
		CF(-2.3, 3.12, 0.4),
		P.brass
	)
	b:box(V3(1.3, 0.4, 0.62), 0.16, CF(-2.3, 4.2, 0.4), C(40, 120, 92))
	return finish(b, "desk", 35)
end

function J.table()
	-- Baccarat table: green baize, cards and chips.
	local b = Mesh.new()
	lathe(
		b,
		{
			{ 0, 0 },
			{ 1, 0 },
			{ 0.9, 0.2 },
			{ 0.3, 0.45 },
			{ 0.24, 1.9 },
			{ 0.5, 2.5 },
			{ 1.55, 2.62 },
			{ 1.75, 2.75 },
			{ 1.75, 3 },
			{ 1.5, 3.06 },
			{ 1.45, 2.98 },
			{ 0, 2.98 },
		},
		28,
		nil,
		{
			P.brass,
			P.brass,
			P.walnut,
			P.walnut,
			P.walnut,
			P.walnut,
			C(104, 58, 36),
			C(104, 58, 36),
			C(120, 70, 42),
			P.brass,
			C(32, 104, 74),
		}
	)
	for i = 0, 3 do
		local a = i / 4 * 2 * pi + 0.3
		for k = -1, 1 do
			b:box(
				V3(0.28, 0.02, 0.42),
				0.005,
				Ang(0, a + k * 0.16, 0) * CF(0, 3.01 + k * 0.012, -1 + math.abs(k) * 0.05) * Ang(0, -k * 0.3, 0),
				if (i + k) % 2 == 0 then P.ivory else P.red
			)
		end
		lathe(
			b,
			{ { 0, 0 }, { 0.12, 0 }, { 0.12, 0.12 + (i % 3) * 0.1 }, { 0, 0.12 + (i % 3) * 0.1 } },
			10,
			Ang(0, a + 0.65, 0) * CF(0, 2.99, -0.7),
			({ P.red, P.ochre, P.teal, P.ink })[i + 1]
		)
	end
	flute(b, CF(0.95, 2.98, 0.95), 1)
	return finish(b, "table")
end

function J.champagne()
	local b = Mesh.new()
	-- Draped cloth with folds, then a three-tier tower of glasses.
	local rings, cols = {}, {}
	for r, row in { { 0.02, 2.08, 0.14 }, { 1.4, 1.9, 0.09 }, { 2.7, 1.78, 0.01 }, { 2.82, 1.7, 0 }, { 2.82, 0.02, 0 } } do
		local ring = {}
		for k = 0, 39 do
			local a = -(k + 0.5) / 40 * 2 * pi
			local m = row[2] * (1 + sin(a * 10) * row[3] * 0.6)
			ring[k + 1] = V3(cos(a) * m, row[1], sin(a) * m)
		end
		rings[r] = ring
		cols[r] = if r == 1 then C(206, 188, 160) else P.ivory
	end
	b:loft(rings, cols)
	for tier = 0, 3 do
		local n = 9 - tier * 3
		for i = 1, math.max(n, 1) do
			local a = i / math.max(n, 1) * 2 * pi + tier * 0.4
			local r = if n <= 0 then 0 else 0.92 - tier * 0.3
			flute(b, CF(cos(a) * r, 2.82 + tier * 0.7, sin(a) * r), 1.02)
		end
	end
	for i = 0, 1 do
		bottle(b, CF(1.35 - i * 2.7, 2.82, 0.75 - i * 1.4), C(26, 74, 54))
	end
	return finish(b, "champagne")
end

function J.piano()
	local b = Mesh.new()
	local ink = C(34, 28, 38)
	local outline = {
		V2(-2.6, -2.2),
		V2(2.6, -2.2),
		V2(2.7, -0.4),
		V2(2.2, 0.8),
		V2(1.0, 1.6),
		V2(0.4, 2.8),
		V2(-0.7, 3.4),
		V2(-2.0, 3.3),
		V2(-2.6, 2.6),
	}
	-- Extrude runs along z; lay it flat.
	b:extrude(outline, 0.9, 0.08, CF(0, 2.75, 0) * Ang(pi / 2, 0, 0), ink)
	b:extrude(
		outline,
		0.12,
		0.03,
		CF(-2.6, 3.4, 0) * Ang(0, 0, 0.62) * CF(2.6, 0, 0) * Ang(pi / 2, 0, 0),
		C(48, 40, 52)
	)
	b:extrude(outline, 0.05, 0.01, CF(0, 3.24, 0) * Ang(pi / 2, 0, 0) * CFrame.new(0, 0, 0), P.brass)
	b:box(V3(4.9, 0.14, 0.8), 0.03, CF(0, 2.95, -2.55), P.ivory)
	b:box(V3(5.2, 0.3, 1.1), 0.06, CF(0, 2.72, -2.6), ink)
	for i = 0, 23 do
		if i % 7 ~= 2 and i % 7 ~= 6 then
			b:box(V3(0.11, 0.1, 0.46), 0.02, CF(-2.3 + i * 0.2, 3.06, -2.4), ink)
		end
	end
	b:box(V3(2.4, 1, 0.08), 0.03, CF(0, 3.85, -1.7) * Ang(-0.25, 0, 0), ink)
	b:box(V3(0.9, 0.75, 0.04), 0.01, CF(-0.5, 3.85, -1.78) * Ang(-0.25, 0, 0), P.ivory)
	b:box(V3(0.9, 0.75, 0.04), 0.01, CF(0.5, 3.85, -1.78) * Ang(-0.25, 0, 0), P.ivory)
	for _, p in { V3(-2.2, 0, -1.7), V3(2.2, 0, -1.7), V3(-1.2, 0, 2.6) } do
		leg(b, p.X, p.Z, 2.4, ink, 0.24)
	end
	b:box(V3(2.4, 0.35, 1), 0.12, CF(0, 1.75, -4), P.burgundy)
	for s = -1, 1, 2 do
		leg(b, s, -4.3, 1.6, ink)
		leg(b, s, -3.7, 1.6, ink)
	end
	return finish(b, "piano", 30)
end

local function plinth(b: any, h: number, r: number, c: Color3)
	b:box(V3(r * 2.3, 0.35, r * 2.3), 0.08, CF(0, 0.18, 0), c)
	b:box(V3(r * 1.8, h - 0.6, r * 1.8), 0.08, CF(0, h / 2, 0), c)
	b:box(V3(r * 2.2, 0.3, r * 2.2), 0.08, CF(0, h - 0.15, 0), c)
	b:box(V3(r * 1.86, 0.1, r * 1.86), 0.02, CF(0, h - 0.4, 0), P.brass)
end

-- Four treasures for the cases.
local TREASURES: { (any) -> () } = {
	function(b)
		-- Crown.
		local at = CF(0, 3.1, 0)
		lathe(b, { { 0.5, 0 }, { 0.62, 0 }, { 0.62, 0.22 }, { 0.5, 0.22 } }, 20, at, P.brass)
		for i = 1, 8 do
			local a = i / 8 * 2 * pi
			local p = V3(cos(a) * 0.58, 0.2, sin(a) * 0.58)
			b:tube({ at * p, at * (p * 1.16 + V3(0, if i % 2 == 0 then 0.55 else 0.3, 0)) }, function(t: number)
				return 0.11 * (1 - t) + 0.02
			end, 6, P.ochre)
			b:blob(
				V3(0.17, 0.17, 0.17),
				1,
				at * CF(p * 1.18 + V3(0, if i % 2 == 0 then 0.62 else 0.34, 0)),
				if i % 2 == 0 then P.red else P.teal
			)
		end
		b:box(V3(1.7, 0.4, 1.7), 0.2, CF(0, 2.9, 0), P.burgundy)
	end,
	function(b)
		-- Amphora.
		lathe(b, {
			{ 0, 0 },
			{ 0.3, 0 },
			{ 0.2, 0.15 },
			{ 0.62, 0.85 },
			{ 0.55, 1.25 },
			{ 0.2, 1.5 },
			{ 0.2, 1.75 },
			{ 0.34, 1.85 },
			{ 0, 1.8 },
		}, 20, CF(0, 2.75, 0), { P.ink, P.ink, C(190, 96, 52), P.ink, C(190, 96, 52), P.ink, P.ink, P.ink })
		for s = -1, 1, 2 do
			b:tube(Mesh.curve({ V3(s * 0.2, 4.4, 0), V3(s * 0.62, 4.35, 0), V3(s * 0.55, 3.95, 0) }, 5), 0.06, 6, P.ink)
		end
	end,
	function(b)
		-- Cat idol.
		local g = C(46, 40, 54)
		b:blob(V3(0.95, 1.3, 1), 2, CF(0, 3.35, 0.1), g)
		b:blob(V3(0.62, 0.55, 0.62), 2, CF(0, 4.15, -0.12), g)
		for s = -1, 1, 2 do
			b:tube({ V3(s * 0.18, 4.32, -0.1), V3(s * 0.24, 4.66, -0.08) }, function(t: number)
				return 0.12 * (1 - t) + 0.015
			end, 6, g)
			b:tube({ V3(s * 0.2, 3.5, -0.3), V3(s * 0.2, 2.8, -0.45) }, 0.13, 7, g)
			b:blob(V3(0.1, 0.07, 0.05), 1, CF(s * 0.13, 4.2, -0.42), P.ochre)
		end
		lathe(b, { { 0.24, 0 }, { 0.32, 0.02 }, { 0.32, 0.14 }, { 0.24, 0.16 } }, 14, CF(0, 3.84, -0.04), P.brass)
	end,
	function(b)
		-- Cut jewel on a claw.
		local at = CF(0, 3.05, 0)
		lathe(b, { { 0, 0 }, { 0.5, 0.62 }, { 0.62, 0.8 }, { 0.42, 1.05 }, { 0, 1.05 } }, 8, at, {
			C(40, 150, 146),
			C(90, 206, 196),
			C(190, 246, 236),
			C(140, 226, 216),
		})
		for i = 1, 4 do
			local a = i / 4 * 2 * pi
			b:tube(
				Mesh.curve(
					{ V3(0, 2.75, 0), V3(cos(a) * 0.5, 3.2, sin(a) * 0.5), V3(cos(a) * 0.62, 3.8, sin(a) * 0.62) },
					4
				),
				0.05,
				6,
				P.brass
			)
		end
	end,
}
for i, treasure in TREASURES do
	J["case" .. i] = function()
		local b = Mesh.new()
		b:box(V3(2.9, 0.4, 2.1), 0.08, CF(0, 0.2, 0), P.walnut)
		b:box(V3(2.6, 2, 1.8), 0.08, CF(0, 1.4, 0), C(112, 62, 38))
		b:box(V3(2, 1.3, 0.1), 0.04, CF(0, 1.4, -0.9), P.burgundy)
		b:box(V3(0.8, 0.3, 0.06), 0.02, CF(0, 1.5, -0.97), P.brass)
		b:box(V3(2.9, 0.3, 2.1), 0.08, CF(0, 2.55, 0), P.brass)
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				b:box(V3(0.09, 2.3, 0.09), 0.02, CF(sx * 1.36, 3.8, sz * 0.96), P.brass)
			end
		end
		b:box(V3(2.9, 0.16, 2.1), 0.05, CF(0, 5, 0), P.brass)
		b:box(V3(2.2, 0.16, 1.5), 0.05, CF(0, 5.14, 0), P.brass)
		treasure(b)
		return finish(b, "case")
	end
end

function J.bust()
	local b = Mesh.new()
	plinth(b, 3.6, 1.1, C(96, 52, 42))
	local m = C(222, 208, 184)
	lathe(b, { { 0, 0 }, { 0.6, 0 }, { 0.5, 0.25 }, { 0.3, 0.5 }, { 0, 0.5 } }, 18, CF(0, 3.6, 0), m)
	b:blob(V3(2.1, 1.3, 1.2), 3, CF(0, 4.7, 0), m, function(d: Vector3)
		return if d.Y < -0.2 then 1 - (-0.2 - d.Y) * 0.35 else 1
	end)
	lathe(b, { { 0.42, 0 }, { 0.33, 0.4 }, { 0.36, 0.8 } }, 14, CF(0, 5.1, 0) * Ang(-0.1, 0, 0), m)
	b:blob(V3(1, 1.35, 1.15), 3, CF(0, 6.3, -0.05), m)
	b:blob(V3(1.12, 0.95, 1.2), 3, CF(0, 6.72, 0.1), C(204, 188, 160), Mesh.rough(0.12, 6, 4))
	b:tube({ V3(0, 6.42, -0.58), V3(0, 6.12, -0.74) }, function(t: number)
		return 0.06 + t * 0.05
	end, 6, m)
	for i = -4, 4 do
		if i ~= 0 then
			local a = i * 0.32
			b:blob(
				V3(0.12, 0.3, 0.2),
				1,
				CF(sin(a) * 0.6, 6.95 - math.abs(i) * 0.05, -cos(a) * 0.55) * Ang(0, -a, i * 0.15),
				P.brass
			)
		end
	end
	return finish(b, "bust", 60)
end

function J.bench()
	local b = Mesh.new()
	for i = -2, 2 do
		b:box(V3(1.12, 0.42, 1.8), 0.16, CF(i * 1.14, 1.55, 0), P.burgundy)
		b:blob(V3(0.14, 0.08, 0.14), 1, CF(i * 1.14, 1.77, 0), P.brass)
	end
	b:box(V3(5.8, 0.3, 1.9), 0.06, CF(0, 1.22, 0), P.walnut)
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve({ V3(s * 2.1, 0.08, -0.8), V3(s * 2.4, 1.1, 0), V3(s * 2.1, 0.08, 0.8) }, 6),
			0.12,
			7,
			P.brass
		)
	end
	return finish(b, "bench")
end

function J.counter()
	local b = Mesh.new()
	b:box(V3(7, 0.3, 2.8), 0.08, CF(0, 3.1, 0), P.marble)
	b:box(V3(6.6, 2.8, 2.4), 0.06, CF(0, 1.5, 0), P.deepTeal)
	for i = -1, 1 do
		b:box(V3(1.9, 2.1, 0.12), 0.05, CF(i * 2.1, 1.6, -1.2), P.teal)
		b:box(V3(0.6, 0.12, 0.15), 0.03, CF(i * 2.1, 2.3, -1.32), P.brass)
	end
	-- Cake, cloche and canapes.
	for t = 0, 2 do
		lathe(
			b,
			{ { 0, 0 }, { 1 - t * 0.28, 0 }, { 1 - t * 0.28, 0.5 }, { 0, 0.5 } },
			20,
			CF(-2.2, 3.3 + t * 0.5, 0),
			P.ivory
		)
		lathe(
			b,
			{ { 0.9 - t * 0.28, 0 }, { 1.04 - t * 0.28, 0 }, { 1.04 - t * 0.28, 0.12 }, { 0.9 - t * 0.28, 0.12 } },
			20,
			CF(-2.2, 3.3 + t * 0.5, 0),
			P.burgundy
		)
	end
	b:blob(V3(0.28, 0.28, 0.28), 1, CF(-2.2, 4.9, 0), P.red)
	lathe(
		b,
		{ { 0, 0 }, { 0.95, 0 }, { 0.85, 0.5 }, { 0.5, 0.85 }, { 0.08, 0.95 }, { 0.12, 1.15 }, { 0, 1.2 } },
		20,
		CF(0.3, 3.3, 0),
		C(206, 206, 214)
	)
	b:box(V3(1.7, 0.08, 1.2), 0.03, CF(2.5, 3.32, 0), C(206, 206, 214))
	for i = 0, 7 do
		b:blob(
			V3(0.24, 0.2, 0.24),
			1,
			CF(1.95 + (i % 4) * 0.36, 3.46, (i // 4) * 0.5 - 0.25),
			if i % 2 == 0 then P.red else P.ochre
		)
	end
	return finish(b, "counter")
end

function J.stove()
	local b = Mesh.new()
	b:box(V3(6, 3.1, 3), 0.12, CF(0, 1.65, 0), C(52, 48, 58))
	b:box(V3(6.1, 0.2, 3.1), 0.05, CF(0, 3.2, 0), STEEL)
	for s = -1, 1, 2 do
		b:box(V3(2.5, 1.7, 0.12), 0.06, CF(s * 1.4, 1.4, -1.5), P.ink)
		b:tube({ V3(s * 1.4 - 1, 2.4, -1.7), V3(s * 1.4 + 1, 2.4, -1.7) }, 0.08, 6, P.brass)
		b:box(V3(1.6, 0.8, 0.06), 0.02, CF(s * 1.4, 1.35, -1.57), C(230, 124, 40))
	end
	for i = -2, 2 do
		lathe(
			b,
			{ { 0, 0 }, { 0.16, 0 }, { 0.14, 0.14 }, { 0, 0.14 } },
			10,
			CF(i * 0.9, 2.86, -1.5) * Ang(-pi / 2, 0, 0),
			P.brass
		)
	end
	local copper = C(196, 108, 62)
	lathe(
		b,
		{ { 0, 0 }, { 0.8, 0 }, { 0.84, 1.1 }, { 0.72, 1.1 }, { 0.7, 0.9 }, { 0, 0.9 } },
		18,
		CF(-1.7, 3.3, 0.1),
		{ copper, copper, copper, copper, C(206, 90, 50) }
	)
	lathe(b, { { 0, 0 }, { 0.75, 0 }, { 0.95, 0.4 }, { 0.8, 0.4 }, { 0, 0.15 } }, 18, CF(1.5, 3.3, 0.3), P.ink)
	b:tube({ V3(1.5, 3.6, -0.5), V3(1.4, 3.8, -1.9) }, 0.09, 6, P.walnut)
	return finish(b, "stove")
end

function J.bar()
	local b = Mesh.new()
	b:box(V3(9, 0.28, 2.6), 0.1, CF(0, 3.5, 0), C(130, 74, 42))
	b:box(V3(8.6, 3.3, 1.9), 0.06, CF(0, 1.7, 0.2), P.walnut)
	for i = -7, 7 do
		b:tube({ V3(i * 0.58, 0.45, -0.78), V3(i * 0.58, 3.2, -0.78) }, 0.27, 8, C(120, 66, 40))
	end
	b:box(V3(8.8, 0.16, 0.3), 0.04, CF(0, 3.24, -1), P.brass)
	b:tube({ V3(-4.3, 0.5, -1.35), V3(4.3, 0.5, -1.35) }, 0.09, 8, P.brass)
	-- Shaker, glasses, bottles, a bowl of lemons.
	lathe(
		b,
		{ { 0, 0 }, { 0.2, 0 }, { 0.27, 0.7 }, { 0.14, 0.9 }, { 0.12, 1.12 }, { 0, 1.15 } },
		12,
		CF(-1.2, 3.64, 0.1),
		C(210, 210, 220)
	)
	for i = 0, 3 do
		flute(b, CF(0.2 + i * 0.42, 3.64, -0.4 + (i % 2) * 0.3), 1)
	end
	local tones = { C(26, 74, 54), C(160, 84, 34), P.burgundy, P.teal, C(210, 170, 90) }
	for i = 0, 4 do
		bottle(b, CF(-3.9 + i * 0.44, 3.64, 0.5), tones[i + 1])
	end
	lathe(b, { { 0, 0 }, { 0.35, 0 }, { 0.7, 0.36 }, { 0.62, 0.36 }, { 0, 0.1 } }, 14, CF(3.2, 3.64, 0), P.brass)
	for i = 0, 4 do
		b:blob(
			V3(0.36, 0.28, 0.28),
			1,
			CF(3.2 + cos(i * 1.3) * 0.3, 3.95 + (i % 2) * 0.12, sin(i * 1.3) * 0.3),
			P.ochre
		)
	end
	return finish(b, "bar")
end

function J.lockers()
	local b = Mesh.new()
	for i = -1, 1 do
		local c = if i == 0 then P.teal else C(38, 100, 98)
		b:box(V3(1.94, 6.8, 1.9), 0.06, CF(i * 1.98, 3.5, 0), P.deepTeal)
		b:box(V3(1.7, 6.3, 0.14), 0.05, CF(i * 1.98, 3.5, -0.95), c)
		for k = 0, 3 do
			b:box(V3(1, 0.08, 0.08), 0.02, CF(i * 1.98, 5.6 - k * 0.24, -1.05), P.ink)
		end
		b:box(V3(0.14, 0.6, 0.16), 0.03, CF(i * 1.98 + 0.6, 3.5, -1.06), P.brass)
		b:box(V3(0.7, 0.3, 0.06), 0.01, CF(i * 1.98, 6.2, -1.03), P.ivory)
	end
	-- A coat and a cap left hanging.
	b:box(V3(1.1, 2.8, 0.4), 0.18, CF(1.98, 3, -1.25), P.burgundy)
	return finish(b, "lockers", 30)
end

function J.monitors()
	-- Security desk: a wall of round-cornered sets on a walnut console.
	local b = Mesh.new()
	b:box(V3(6, 2.6, 2), 0.1, CF(0, 1.3, 0), P.walnut)
	b:box(V3(6, 0.2, 1.2), 0.05, CF(0, 2.75, -0.7) * Ang(0.3, 0, 0), C(56, 50, 60))
	for i = 0, 11 do
		b:blob(
			V3(0.16, 0.1, 0.16),
			1,
			CF(-2.6 + i * 0.47, 2.92, -0.75),
			({ P.red, P.ochre, P.teal, P.ivory })[i % 4 + 1]
		)
	end
	for r = 0, 1 do
		for i = -1, 1 do
			local at = CF(i * 1.96, 3.7 + r * 1.55, 0.25) * Ang(0.04, i * -0.12, 0)
			b:box(V3(1.86, 1.48, 1.4), 0.18, at, C(58, 50, 56))
			b:box(
				V3(1.5, 1.1, 0.08),
				0.03,
				at * CF(0, 0, -0.7),
				if (r + i) % 2 == 0 then C(128, 196, 186) else C(92, 160, 156)
			)
			b:box(V3(0.3, 0.7, 0.05), 0.02, at * CF(0.3 * i, -0.15, -0.75), P.ink)
			b:blob(V3(0.26, 0.26, 0.05), 1, at * CF(0.3 * i, 0.3, -0.75), P.ink)
		end
	end
	return finish(b, "monitors", 35)
end

function J.rack()
	-- A tape-reel computer cabinet. The reels are separate so they can turn.
	local b = Mesh.new()
	b:box(V3(4, 7.4, 2.4), 0.12, CF(0, 3.75, 0), C(196, 188, 170))
	b:box(V3(3.6, 3.2, 0.12), 0.05, CF(0, 5.4, -1.2), P.ink)
	b:box(V3(3.6, 0.5, 0.14), 0.04, CF(0, 3.45, -1.2), P.teal)
	for i = 0, 17 do
		b:blob(
			V3(0.16, 0.16, 0.1),
			1,
			CF(-1.3 + (i % 6) * 0.52, 2.8 - (i // 6) * 0.42, -1.24),
			if (i * 7) % 5 < 2 then P.ochre elseif (i * 7) % 5 < 4 then P.red else P.teal
		)
	end
	b:box(V3(3, 0.9, 0.1), 0.03, CF(0, 1, -1.22), C(150, 142, 128))
	return finish(b, "rack", 30)
end

function J.reel()
	local b = Mesh.new()
	lathe(b, { { 0, 0 }, { 0.76, 0 }, { 0.76, 0.12 }, { 0, 0.12 } }, 22, Ang(-pi / 2, 0, 0), C(206, 200, 190))
	for i = 1, 3 do
		local a = i / 3 * 2 * pi
		lathe(
			b,
			{ { 0, 0 }, { 0.2, 0 }, { 0.2, 0.05 }, { 0, 0.05 } },
			10,
			CF(cos(a) * 0.42, sin(a) * 0.42, -0.1) * Ang(-pi / 2, 0, 0),
			P.ink
		)
	end
	lathe(b, { { 0, 0 }, { 0.14, 0 }, { 0.14, 0.12 }, { 0, 0.12 } }, 10, CF(0, 0, -0.1) * Ang(-pi / 2, 0, 0), P.red)
	return b:build({ smooth = 40, name = "reel" })
end

function J.shelf()
	local b = Mesh.new()
	local w = C(104, 58, 36)
	b:box(V3(6, 8, 0.2), 0.04, CF(0, 4, 0.7), P.walnut)
	for s = -1, 1, 2 do
		b:box(V3(0.3, 8, 1.6), 0.06, CF(s * 2.85, 4, 0), w)
	end
	b:box(V3(6.4, 0.35, 1.9), 0.1, CF(0, 8, 0), w)
	b:box(V3(6.2, 0.6, 1.7), 0.06, CF(0, 0.3, 0), w)
	local tones = { P.burgundy, P.deepTeal, P.ochre, C(62, 56, 84), P.ivory, C(150, 62, 46), P.teal }
	local n = 0
	for r = 0, 4 do
		local y = 0.7 + r * 1.46
		b:box(V3(5.6, 0.14, 1.4), 0.03, CF(0, y, 0), w)
		local x = -2.55
		while x < 2.4 do
			n += 1
			local bw = 0.2 + (n * 37 % 7) * 0.03
			if n % 13 == 0 then
				lathe(
					b,
					{ { 0, 0 }, { 0.22, 0 }, { 0.36, 0.4 }, { 0.12, 0.8 }, { 0.2, 0.95 }, { 0, 0.95 } },
					10,
					CF(x + 0.4, y + 0.07, -0.1),
					P.brass
				)
				x += 0.95
			else
				local lean = if n % 11 == 0 then 0.16 else 0
				book(
					b,
					CF(x + bw / 2, y + 0.07, 0) * Ang(0, 0, lean),
					bw,
					0.85 + (n * 13 % 5) * 0.07,
					1,
					tones[n * 5 % 7 + 1]
				)
				x += bw + 0.02 + lean
			end
		end
	end
	return finish(b, "shelf", 25)
end

function J.globestand()
	local b = Mesh.new()
	for i = 1, 3 do
		local a = i / 3 * 2 * pi
		b:tube(
			Mesh.curve({
				V3(cos(a) * 1.9, 0, sin(a) * 1.9),
				V3(cos(a) * 0.7, 1.2, sin(a) * 0.7),
				V3(cos(a) * 2, 3.2, sin(a) * 2),
			}, 5),
			0.16,
			8,
			P.walnut
		)
	end
	b:lathe({ V2(1.95, 3.3), V2(2.25, 3.3), V2(2.25, 3.48), V2(1.95, 3.48) }, 30, nil, P.brass)
	return finish(b, "globestand")
end

function J.globeball()
	local b = Mesh.new()
	b:blob(V3(3.7, 3.7, 3.7), 3, nil, P.teal)
	b:paint(function(pos: Vector3)
		local d = pos.Unit
		local n = math.noise(d.X * 2.1 + 4, d.Y * 2.1, d.Z * 2.1)
		return if n > 0.06 then P.ochre elseif n > 0 then P.ivory else P.deepTeal:Lerp(P.teal, 0.5 + d.Y * 0.5)
	end)
	return b:build({ smooth = 60, name = "globeball" })
end

function J.telescope()
	local b = Mesh.new()
	for i = 1, 3 do
		local a = i / 3 * 2 * pi + 0.5
		b:tube({ V3(cos(a) * 1.7, 0, sin(a) * 1.7), V3(0, 3.4, 0) }, 0.13, 7, P.walnut)
	end
	b:blob(V3(0.8, 0.8, 0.8), 2, CF(0, 3.5, 0), P.brass)
	-- Tube points up and out toward the back wall.
	local at = CF(0, 4.1, 0) * Ang(0.55, 0, 0)
	b:lathe(
		{
			V2(0, -2),
			V2(0.2, -2),
			V2(0.2, -1.5),
			V2(0.32, -1.45),
			V2(0.32, 0),
			V2(0.45, 0.05),
			V2(0.45, 1.9),
			V2(0.6, 1.95),
			V2(0.6, 2.4),
			V2(0, 2.3),
		},
		18,
		at,
		{
			P.ink,
			P.ink,
			P.brass,
			P.brass,
			P.brass,
			P.burgundy,
			P.brass,
			P.brass,
			GLASS,
		}
	)
	return finish(b, "telescope")
end

function J.quartetset()
	-- Stage, chairs, stands and a double bass waiting on its peg.
	local b = Mesh.new()
	b:box(V3(8.4, 0.5, 6.4), 0.1, CF(0, 0.25, 0), P.burgundy)
	b:box(V3(8.6, 0.14, 6.6), 0.04, CF(0, 0.5, 0), P.brass)
	b:box(V3(8.2, 0.1, 6.2), 0.03, CF(0, 0.54, 0), C(112, 66, 40))
	for i = -1, 1 do
		local at = CF(i * 2.5, 0.58, 0.9 + math.abs(i) * -0.7) * Ang(0, i * 0.45, 0)
		b:box(V3(1.5, 0.22, 1.4), 0.09, at * CF(0, 1.5, 0.3), P.burgundy)
		b:box(V3(1.4, 1.5, 0.16), 0.06, at * CF(0, 2.6, 1), P.walnut)
		for sx = -1, 1, 2 do
			for z = -1, 1, 2 do
				b:tube(
					{ at * V3(sx * 0.62, 0, 0.3 + z * 0.6), at * V3(sx * 0.6, 1.45, 0.3 + z * 0.55) },
					0.07,
					6,
					P.walnut
				)
			end
		end
		local st = at * CF(0, 0, -1.7)
		b:tube({ st * V3(0, 0, 0), st * V3(0, 2.6, 0) }, 0.05, 6, P.brass)
		b:box(V3(1.3, 0.9, 0.06), 0.02, st * CF(0, 2.9, 0) * Ang(0.35, 0, 0), P.ink)
		b:box(V3(1.1, 0.75, 0.03), 0.01, st * CF(0, 2.92, 0.06) * Ang(0.35, 0, 0), P.ivory)
	end
	return finish(b, "quartetset")
end

local function fiddle(b: any, at: CFrame, s: number, wood: Color3)
	-- Body lies in the xy plane, neck toward +y, strings on -z.
	local rows =
		{ { 0, 0.05 }, { 0.12, 0.42 }, { 0.42, 0.52 }, { 0.75, 0.3 }, { 1.02, 0.42 }, { 1.24, 0.3 }, { 1.32, 0.05 } }
	local pts = {}
	for i = 1, #rows do
		table.insert(pts, V2(rows[i][2] * s, (rows[i][1] - 0.66) * s))
	end
	for i = #rows, 1, -1 do
		table.insert(pts, V2(-rows[i][2] * s, (rows[i][1] - 0.66) * s))
	end
	b:extrude(pts, 0.24 * s, 0.05 * s, at, wood)
	b:box(V3(0.12, 1.5, 0.1) * s, 0.02, at * CF(0, 1 * s, -0.14 * s), P.ink)
	b:blob(V3(0.2, 0.26, 0.24) * s, 1, at * CF(0, 1.78 * s, -0.1 * s), wood)
	b:box(V3(0.34, 0.06, 0.12) * s, 0.01, at * CF(0, -0.12 * s, -0.17 * s), P.ivory)
end

function J.violin()
	local b = Mesh.new()
	fiddle(b, CFrame.identity, 0.9, C(170, 84, 40))
	b:shade({ low = 0.8, high = 1.1, grain = 0.04 })
	return b:build({ smooth = 30, name = "violin" })
end
function J.bass()
	local b = Mesh.new()
	fiddle(b, CF(0, 2.6, 0), 3, C(150, 72, 36))
	b:tube({ V3(0, 0, 0), V3(0, 0.7, 0) }, 0.07, 6, P.ink)
	b:shade({ low = 0.75, high = 1.1, grain = 0.04 })
	return b:build({ smooth = 30, name = "bass" })
end

function J.frame()
	-- Gilded 3 x 3.75 picture frame, canvas sits just behind the lip.
	local b = Mesh.new()
	for s = -1, 1, 2 do
		b:box(V3(0.42, 4.6, 0.36), 0.12, CF(s * 1.7, 0, 0), P.brass)
		b:box(V3(3.8, 0.42, 0.36), 0.12, CF(0, s * 2.08, 0), P.brass)
		b:box(V3(0.1, 3.9, 0.3), 0.03, CF(s * 1.5, 0, -0.06), P.darkBrass)
		b:box(V3(3, 0.1, 0.3), 0.03, CF(0, s * 1.88, -0.06), P.darkBrass)
		for t = -1, 1, 2 do
			b:box(V3(0.66, 0.66, 0.42), 0.14, CF(s * 1.7, t * 2.08, -0.03) * Ang(0, 0, pi / 4), C(224, 180, 96))
		end
	end
	b:shade({ low = 0.75, high = 1.1, grain = 0.03 })
	return b:build({ smooth = 30, name = "frame" })
end

function J.sconce()
	local b = Mesh.new()
	b:box(V3(0.5, 1.5, 0.2), 0.08, CF(0, -0.4, 0), P.brass)
	b:tube(Mesh.curve({ V3(0, -0.8, -0.1), V3(0, -0.9, -0.6), V3(0, -0.35, -0.75) }, 5), 0.07, 6, P.brass)
	-- A folded-paper fan shade.
	for i = -3, 3 do
		b:box(
			V3(0.3, 1.1 - math.abs(i) * 0.1, 0.06),
			0.02,
			CF(0, -0.3, -0.75) * Ang(0, 0, -i * 0.2) * CF(0, 0.65, math.abs(i) * 0.05),
			C(255, 226, 168)
		)
	end
	return b:build({ smooth = 30, name = "sconce" })
end

function J.pendant()
	local b = Mesh.new()
	b:tube({ V3(0, 1.6, 0), V3(0, 3.5, 0) }, 0.07, 6, P.brass)
	for t = 0, 2 do
		local r = 2.3 - t * 0.7
		b:lathe(
			{ V2(r - 0.12, t * 0.6), V2(r, t * 0.6), V2(r, t * 0.6 + 0.42), V2(r - 0.12, t * 0.6 + 0.42) },
			28,
			nil,
			C(255, 232, 184)
		)
		b:lathe(
			{ V2(r - 0.16, t * 0.6 - 0.1), V2(r + 0.08, t * 0.6 - 0.1), V2(r + 0.08, t * 0.6), V2(r - 0.16, t * 0.6) },
			28,
			nil,
			P.brass
		)
	end
	for i = 1, 6 do
		local a = i / 6 * 2 * pi
		b:tube({ V3(cos(a) * 2.2, 0, sin(a) * 2.2), V3(0, 1.7, 0) }, 0.05, 5, P.brass)
	end
	return b:build({ smooth = 40, name = "pendant" })
end

function J.post()
	-- Velvet rope post.
	local b = Mesh.new()
	b:lathe({
		V2(0, 0),
		V2(0.62, 0),
		V2(0.6, 0.12),
		V2(0.2, 0.24),
		V2(0.1, 0.5),
		V2(0.1, 2.7),
		V2(0.18, 2.76),
		V2(0.1, 2.86),
		V2(0.26, 3.1),
		V2(0.18, 3.3),
		V2(0, 3.36),
	}, 14, nil, P.brass)
	b:shade({ low = 0.75, high = 1.12, grain = 0 })
	return b:build({ smooth = 50, name = "post" })
end
function J.rope()
	-- Four studs long, hanging along x.
	local b = Mesh.new()
	b:tube(
		Mesh.curve({ V3(-2, 2.7, 0), V3(-1, 2.05, 0), V3(0, 1.85, 0), V3(1, 2.05, 0), V3(2, 2.7, 0) }, 4),
		0.12,
		8,
		C(150, 28, 44)
	)
	b:shade({ low = 0.7, high = 1.1, grain = 0.04 })
	return b:build({ smooth = 60, name = "rope" })
end

local function place(kind: string, cf: CFrame): MeshPart?
	local template = kinds[kind]
	if not template then
		return nil
	end
	local p = Mesh.place(template, cf, root)
	return p
end
Props.place = place

function Props.bulb(at: Vector3, size: number, color: Color3?): Part
	local p = deco(Vector3.one * size, CF(at), color or C(255, 222, 158), Enum.Material.Neon)
	p.Shape = Enum.PartType.Ball
	return p
end

function Props.prepare()
	for name, part in Mesh.all(J) do
		if name == "frame" or name == "sconce" or name == "pendant" then
			part.CastShadow = false
		end
		kinds[name] = part
	end
end

local SIDES: { [string]: CFrame } = {
	north = CF(0, 0, -19.4) * Ang(0, pi, 0),
	south = CF(0, 0, 19.4),
	west = CF(-19.4, 0, 0) * Ang(0, -pi / 2, 0),
	east = CF(19.4, 0, 0) * Ang(0, pi / 2, 0),
}

function Props.picture(cf: CFrame, index: number, keep: (any) -> any)
	local canvas = keep(deco(V3(3.1, 3.9, 0.12), cf, P.ivory)) :: Part
	Shell.picture(canvas, Enum.NormalId.Front, Paints.canvas((index - 1) % 15 + 1))
	keep(place("frame", cf * CF(0, 0, -0.1)))
end

function Props.install()
	Dress.on("DA_Poi", function(inst, keep)
		local anchor = inst :: BasePart
		local kind = anchor:GetAttribute("Kind") :: string
		local seed = (anchor:GetAttribute("Seed") :: number?) or 1
		local cf = anchor.CFrame * CF(0, -anchor.Size.Y / 2, 0)
		local at = cf.Position
		if kind == "plant" then
			keep(place("plantpot", cf))
			local crown = keep(place("palm", cf * CF(-0.05, 4.05, 0) * Ang(0, seed, 0))) :: BasePart?
			if crown then
				table.insert(swaying, { part = crown, base = crown.CFrame, seed = seed + at.X })
			end
		elseif kind == "art" then
			local which = (math.floor(math.abs(at.X * 0.7 + at.Z * 0.3)) + seed) % 4 + 1
			keep(place("case" .. which, cf))
			local glass = keep(deco(V3(2.7, 2.24, 1.86), cf * CF(0, 3.8, 0), GLASS, Enum.Material.Glass)) :: Part
			glass.Transparency = 0.86
			keep(Props.bulb((cf * CF(0, 4.8, 0)).Position, 0.22))
			-- Ropes keep the public at a respectful distance.
			for s = -1, 1, 2 do
				keep(place("post", cf * CF(s * 2, 0, -1.9)))
			end
			keep(place("rope", cf * CF(0, 0, -1.9)))
		elseif kind == "statue" then
			keep(place("bust", cf))
		elseif kind == "globe" then
			keep(place("globestand", cf))
			local ball = keep(place("globeball", cf * CF(0, 3.5, 0) * Ang(0, 0, 0.4))) :: BasePart?
			if ball then
				table.insert(spinning, { part = ball, base = ball.CFrame, axis = V3(0, 1, 0), speed = 0.35 })
			end
		elseif kind == "rack" then
			keep(place("rack", cf))
			for s = -1, 1, 2 do
				local reel = keep(place("reel", cf * CF(s * 0.88, 5.4, -1.3))) :: BasePart?
				if reel then
					table.insert(
						spinning,
						{ part = reel, base = reel.CFrame, axis = V3(0, 0, 1), speed = 2.2 + s * 0.4 }
					)
				end
			end
		elseif kind == "quartet" then
			keep(place("quartetset", cf))
			keep(place("bass", cf * CF(3.3, 0.55, 2.2) * Ang(-0.14, 0.5, 0.12)))
		elseif kind == "desk" then
			keep(place("desk", cf))
			keep(Props.bulb((cf * CF(-2.3, 4.02, 0.4)).Position, 0.3))
		elseif kind == "stove" then
			keep(place("stove", cf))
		else
			keep(place(kind, cf))
		end
	end)

	Dress.on("DA_Pendant", function(inst, keep)
		local at = (inst :: BasePart).Position
		keep(place("pendant", CF(at)))
		keep(Props.bulb(at + V3(0, 0.6, 0), 1.1))
	end)

	Dress.on("DA_Room", function(inst, keep)
		local origin = inst:GetAttribute("Origin")
		if typeof(origin) ~= "Vector3" then
			return
		end
		local theme = Themes.of(inst:GetAttribute("Theme"))
		local blocked: { [string]: boolean } = {}
		for _, s in string.split((inst:GetAttribute("Stairs") :: string?) or "", ",") do
			blocked[s] = true
		end
		local doors: { [string]: boolean } = {}
		for _, s in string.split((inst:GetAttribute("Doors") :: string?) or "", ",") do
			doors[s] = true
		end
		local id = #((inst:GetAttribute("RoomId") :: string?) or "")
			+ math.floor(math.abs(origin.X * 3 + origin.Z + origin.Y))
		local n = id
		for side, cf in SIDES do
			if blocked[side] then
				continue
			end
			local wall = CF(origin) * cf
			for _, x in if doors[side] then { -12.5, 12.5 } else { -12, 0, 12 } do
				n += 1
				Props.picture(wall * CF(x, 7.4, 0), n, keep)
			end
			for _, x in if doors[side] then { -8, 8 } else { -6, 6 } do
				keep(place("sconce", wall * CF(x, 7.6, 0)))
				keep(Props.bulb((wall * CF(x, 7.5, -0.62)).Position, 0.36))
			end
		end
		local rug = theme.rug
		if rug then
			local mat =
				keep(deco(V3(18, 0.1, 12), CF(origin + V3(0, 0.05, 0)) * Ang(0, id % 2 * pi / 2, 0), rug[1])) :: Part
			Shell.picture(
				mat,
				Enum.NormalId.Top,
				Paints.rug(inst:GetAttribute("Theme") :: string, rug[1], rug[2], rug[3], 1.5)
			)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if #spinning == 0 and #swaying == 0 then
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local t = os.clock()
		local eye = cam.CFrame.Position
		for i = #spinning, 1, -1 do
			local s = spinning[i]
			if not s.part.Parent then
				table.remove(spinning, i)
			else
				local d = s.base.Position - eye
				if d.X * d.X + d.Y * d.Y + d.Z * d.Z < 4900 then
					s.part.CFrame = s.base * CFrame.fromAxisAngle(s.axis, t * s.speed)
				end
			end
		end
		for i = #swaying, 1, -1 do
			local s = swaying[i]
			if not s.part.Parent then
				table.remove(swaying, i)
			else
				local d = s.base.Position - eye
				if d.X * d.X + d.Y * d.Y + d.Z * d.Z < 3600 then
					s.part.CFrame = s.base * Ang(sin(t * 0.9 + s.seed) * 0.035, 0, sin(t * 0.7 + s.seed * 2) * 0.04)
				end
			end
		end
	end)
end

return Props
