--!strict
-- The costume shop: every mannequin mesh, built once and tinted per guest. Origins sit on the joint
-- that carries the piece, in studs. Light vertex colours take the tint; near-black ones stay dark.
local Mesh = require(script.Parent.Kit.Mesh)

local Tailor = {}
local C = Color3.fromRGB
local V2, V3, CF = Vector2.new, Vector3.new, CFrame.new
local pi, sin, cos = math.pi, math.sin, math.cos

local WHITE = C(255, 255, 255)
local SHADE = C(206, 204, 214)
local INK = C(26, 22, 30)
local IVORY = C(246, 238, 220)
local GOLD = C(214, 164, 70)

export type Row = { number } -- y, width, depth, z offset, squareness

-- A soft shell through horizontal rings, bottom to top.
local function body(b: any, rows: { Row }, sides: number, color: any, ripple: ((number, number) -> number)?, x: number?)
	local rings, cols = {}, {}
	for i, r in rows do
		local ring = {}
		local e = 2 / (r[5] or 2.4)
		for k = 0, sides - 1 do
			local a = -(k + 0.5) / sides * 2 * pi
			local cx, cz = cos(a), sin(a)
			local m = if ripple then ripple(a, i) else 1
			ring[k + 1] = V3(
				(x or 0) + math.sign(cx) * math.abs(cx) ^ e * r[2] / 2 * m,
				r[1],
				(r[4] or 0) + math.sign(cz) * math.abs(cz) ^ e * r[3] / 2 * m
			)
		end
		rings[i] = ring
		cols[i] = if type(color) == "function" then (color :: any)(i) else color :: any
	end
	b:loft(rings, cols)
end

local SOFT = { low = 0.78, high = 1.04, under = 0.25, grain = 0.02, tint = C(110, 80, 120) }

local function done(b: any, name: string, smooth: number?): MeshPart?
	b:shade(SOFT)
	return b:build({ smooth = smooth or 50, name = name })
end

local J: { [string]: () -> MeshPart? } = {}

-- Head pieces: origin at the head centre, face toward -z.
function J.head()
	local b = Mesh.new()
	body(b, { { -1.05, 0.42, 0.42, 0.06 }, { -0.62, 0.34, 0.36, 0.06 }, { -0.4, 0.36, 0.4, 0.04 } }, 12, SHADE)
	b:blob(V3(0.92, 1.18, 1), 3, nil, WHITE, function(d)
		local k = 1
		if d.Y < 0 then
			k -= math.abs(d.Y) * 0.13 -- taper to the chin
		end
		return k
	end)
	b:blob(V3(0.13, 0.32, 0.18), 2, CF(0, -0.06, -0.5), WHITE) -- nose
	for s = -1, 1, 2 do
		b:blob(V3(0.13, 0.26, 0.2), 1, CF(s * 0.46, -0.02, 0.04), SHADE) -- ear
		b:blob(V3(0.17, 0.11, 0.08), 2, CF(s * 0.19, 0.07, -0.455) * CFrame.Angles(0, -s * 0.25, s * 0.12), INK)
		b:box(
			V3(0.24, 0.05, 0.06),
			0.015,
			CF(s * 0.2, 0.22, -0.455) * CFrame.Angles(0, -s * 0.3, s * 0.16),
			C(70, 46, 40)
		)
	end
	b:blob(V3(0.24, 0.075, 0.08), 2, CF(0, -0.31, -0.42), C(176, 62, 62))
	return done(b, "head", 60)
end
function J.hairSlick()
	local b = Mesh.new()
	b:blob(V3(1.02, 1.04, 1.1), 3, CF(0, 0.17, 0.08), WHITE, function(d)
		return if d.Z < -0.3 and d.Y < 0.42 then 0.72 elseif d.Y < -0.45 then 0.7 else 1
	end)
	b:blob(V3(0.7, 0.24, 0.6), 2, CF(-0.12, 0.6, -0.26) * CFrame.Angles(0.35, 0, 0.12), WHITE)
	b:shade({ low = 0.7, high = 1.15, grain = 0.03 })
	return b:build({ smooth = 50, name = "hairSlick" })
end
function J.hairSide()
	local b = Mesh.new()
	b:blob(V3(1.04, 0.98, 1.08), 3, CF(0, 0.2, 0.08), WHITE, function(d)
		return if d.Z < -0.3 and d.Y < 0.4 then 0.7 elseif d.Y < -0.4 then 0.72 else 1
	end)
	b:blob(V3(0.92, 0.42, 0.52), 2, CF(0.08, 0.58, -0.3) * CFrame.Angles(0.2, 0.2, -0.22), WHITE)
	b:shade({ low = 0.7, high = 1.15, grain = 0.03 })
	return b:build({ smooth = 50, name = "hairSide" })
end
function J.hairBob()
	local b = Mesh.new()
	b:blob(V3(1.12, 1.06, 1.14), 3, CF(0, 0.16, 0.08), WHITE, function(d)
		return if d.Z < -0.32 and d.Y < 0.45 then 0.7 else 1
	end)
	for s = -1, 1, 2 do
		b:blob(V3(0.32, 0.86, 0.72), 2, CF(s * 0.48, -0.16, 0.04) * CFrame.Angles(0, 0, s * 0.08), WHITE)
	end
	b:blob(V3(0.98, 0.8, 0.46), 2, CF(0, -0.14, 0.4), WHITE)
	b:blob(V3(0.7, 0.26, 0.4), 2, CF(-0.16, 0.5, -0.36) * CFrame.Angles(0.4, 0, 0.3), WHITE)
	b:shade({ low = 0.65, high = 1.15, grain = 0.03 })
	return b:build({ smooth = 50, name = "hairBob" })
end
function J.hairBun()
	local b = Mesh.new()
	b:blob(V3(1.04, 1.04, 1.12), 3, CF(0, 0.16, 0.08), WHITE, function(d)
		return if d.Z < -0.3 and d.Y < 0.42 then 0.72 elseif d.Y < -0.5 then 0.78 else 1
	end)
	b:blob(V3(0.62, 0.58, 0.56), 2, CF(0, 0.62, 0.42), WHITE)
	b:tube({ V3(-0.24, 0.46, 0.34), V3(0, 0.5, 0.62), V3(0.24, 0.46, 0.34) }, 0.07, 6, GOLD)
	b:shade({ low = 0.7, high = 1.15, grain = 0.03 })
	return b:build({ smooth = 50, name = "hairBun" })
end
function J.hairWave()
	local b = Mesh.new()
	b:blob(V3(1.12, 1.06, 1.14), 3, CF(0, 0.17, 0.08), WHITE, function(d)
		return if d.Z < -0.32 and d.Y < 0.45 then 0.7 else 1
	end)
	-- Long waves over one shoulder.
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve(
				{ V3(s * 0.4, 0.3, -0.12), V3(s * 0.58, -0.25, 0), V3(s * 0.46, -0.75, 0.12), V3(s * 0.62, -1.2, 0.06) },
				4
			),
			function(t)
				return 0.24 - t * 0.12
			end,
			8,
			WHITE
		)
	end
	b:tube(Mesh.curve({ V3(0, 0.3, 0.42), V3(0, -0.4, 0.5), V3(0, -1.1, 0.46) }, 4), function(t)
		return 0.46 - t * 0.2
	end, 10, WHITE)
	b:shade({ low = 0.6, high = 1.15, grain = 0.03 })
	return b:build({ smooth = 50, name = "hairWave" })
end

-- Hats. Origin at the head centre.
function J.tophat()
	local b = Mesh.new()
	b:lathe({
		V2(0, 0.42),
		V2(0.84, 0.44),
		V2(0.86, 0.5),
		V2(0.52, 0.54),
		V2(0.5, 1.2),
		V2(0.56, 1.5),
		V2(0.5, 1.54),
		V2(0, 1.54),
	}, 24, nil, INK)
	b:lathe({ V2(0.53, 0.56), V2(0.55, 0.58), V2(0.55, 0.76), V2(0.53, 0.78) }, 24, nil, C(150, 34, 50))
	b:shade({ low = 0.9, high = 1.5, grain = 0 })
	return b:build({ smooth = 35, name = "tophat", reflectance = 0.04 })
end
function J.cap()
	local b = Mesh.new()
	b:lathe(
		{ V2(0.52, 0.34), V2(0.55, 0.36), V2(0.55, 0.56), V2(0.78, 0.8), V2(0.74, 0.9), V2(0, 0.98) },
		24,
		CF(0, 0, 0.06),
		WHITE
	)
	b:lathe({ V2(0.555, 0.38), V2(0.575, 0.4), V2(0.575, 0.52), V2(0.555, 0.54) }, 24, CF(0, 0, 0.06), INK)
	b:blob(V3(0.98, 0.09, 0.6), 2, CF(0, 0.32, -0.52) * CFrame.Angles(-0.32, 0, 0), INK)
	b:blob(V3(0.26, 0.26, 0.1), 2, CF(0, 0.66, -0.6) * CFrame.Angles(0.5, 0, 0), GOLD)
	b:shade({ low = 0.8, high = 1.1, grain = 0.02 })
	return b:build({ smooth = 40, name = "cap" })
end
function J.beret()
	local b = Mesh.new()
	b:blob(V3(1.42, 0.46, 1.36), 3, CF(0.12, 0.62, 0.08) * CFrame.Angles(0, 0, -0.24), WHITE)
	b:tube({ V3(0.18, 0.8, 0.08), V3(0.22, 0.98, 0.08) }, 0.04, 5, SHADE)
	b:shade({ low = 0.7, high = 1.1, grain = 0.03 })
	return b:build({ smooth = 60, name = "beret" })
end
function J.fedora()
	local b = Mesh.new()
	b:lathe({
		V2(0, 0.4),
		V2(0.8, 0.36),
		V2(0.82, 0.42),
		V2(0.56, 0.48),
		V2(0.52, 0.9),
		V2(0.4, 1),
		V2(0.16, 0.92),
		V2(0, 0.9),
	}, 24, CFrame.Angles(0.06, 0, 0.05), WHITE)
	b:lathe({ V2(0.55, 0.5), V2(0.575, 0.52), V2(0.565, 0.64), V2(0.54, 0.66) }, 24, CFrame.Angles(0.06, 0, 0.05), INK)
	b:shade({ low = 0.75, high = 1.1, grain = 0.03 })
	return b:build({ smooth = 40, name = "fedora" })
end
function J.feather()
	local b = Mesh.new()
	b:lathe(
		{ V2(0.5, 0.36), V2(0.54, 0.38), V2(0.53, 0.5), V2(0.49, 0.5) },
		24,
		CF(0, 0, 0.02) * CFrame.Angles(0.1, 0, 0),
		GOLD
	)
	b:blob(V3(0.2, 0.2, 0.12), 2, CF(-0.34, 0.5, -0.4), C(255, 245, 225))
	for i = 0, 2 do
		local a = -0.25 - i * 0.24
		b:tube(
			Mesh.curve(
				{ V3(-0.34, 0.5, -0.36), V3(-0.4 + a * 0.3, 1.1, -0.28), V3(-0.5 + a * 1.1, 1.55 - i * 0.16, 0.05) },
				4
			),
			function(t)
				return 0.03 + sin(t * pi) * 0.13
			end,
			5,
			WHITE
		)
	end
	b:shade({ low = 0.8, high = 1.1, grain = 0.02 })
	return b:build({ smooth = 40, name = "feather" })
end
function J.tiara()
	local b = Mesh.new()
	for i = -3, 3 do
		local a = i * 0.32
		b:lathe(
			{ V2(0.06, 0), V2(0.09, 0.1), V2(0, 0.4 - math.abs(i) * 0.07) },
			5,
			CF(sin(a) * 0.52, 0.44, -cos(a) * 0.5),
			GOLD
		)
		b:blob(Vector3.one * 0.11, 1, CF(sin(a) * 0.54, 0.5, -cos(a) * 0.53), C(255, 250, 235))
	end
	b:shade({ low = 0.9, high = 1.1, grain = 0 })
	return b:build({ smooth = 30, name = "tiara", material = Enum.Material.Metal, reflectance = 0.1 })
end
function J.mask()
	local b = Mesh.new()
	b:blob(V3(1, 0.36, 0.34), 3, CF(0, 0.08, -0.36), WHITE)
	for s = -1, 1, 2 do
		b:blob(V3(0.42, 0.34, 0.16), 2, CF(s * 0.4, 0.2, -0.4) * CFrame.Angles(0, -s * 0.5, s * 0.6), WHITE)
		b:blob(V3(0.2, 0.13, 0.12), 2, CF(s * 0.2, 0.08, -0.5) * CFrame.Angles(0, -s * 0.2, s * 0.15), INK)
	end
	b:shade({ low = 0.85, high = 1.1, grain = 0 })
	return b:build({ smooth = 50, name = "mask" })
end

-- Torso pieces: origin at the torso centre, floor at -3.1.
local COAT: { Row } = {
	{ -1.32, 1.2, 0.86, 0.06 },
	{ -1.0, 1.16, 0.84, 0.04 },
	{ -0.62, 1.04, 0.76, 0.02 },
	{ -0.2, 0.96, 0.7, 0 },
	{ 0.2, 1.1, 0.78, 0 },
	{ 0.6, 1.32, 0.84, 0.01 },
	{ 0.86, 1.34, 0.76, 0.03 },
	{ 1.02, 1.02, 0.62, 0.05 },
	{ 1.14, 0.5, 0.48, 0.06 },
}
function J.coat()
	local b = Mesh.new()
	body(b, COAT, 22, function(i)
		return if i == 1 then SHADE else WHITE
	end)
	-- Tails.
	for s = -1, 1, 2 do
		b:loft({
			Mesh.ring(CF(s * 0.26, -0.7, 0.42) * CFrame.Angles(-pi / 2, 0, 0), 0.5, 0.1, 8, 4),
			Mesh.ring(CF(s * 0.28, -1.5, 0.52) * CFrame.Angles(-pi / 2, 0, 0), 0.46, 0.08, 8, 4),
			Mesh.ring(CF(s * 0.26, -2.05, 0.5) * CFrame.Angles(-pi / 2, 0, 0), 0.3, 0.07, 8, 4),
		}, { SHADE, WHITE, WHITE })
		b:blob(Vector3.one * 0.09, 1, CF(s * 0.24, -0.42, -0.37), GOLD)
		b:blob(Vector3.one * 0.09, 1, CF(s * 0.26, -0.68, -0.4), GOLD)
	end
	-- Pocket square.
	b:box(V3(0.22, 0.12, 0.05), 0.02, CF(-0.42, 0.5, -0.39) * CFrame.Angles(0, 0, 0.15), IVORY)
	return done(b, "coat")
end
function J.lapels()
	local b = Mesh.new()
	for s = -1, 1, 2 do
		b:extrude(
			{
				V2(0, -0.62),
				V2(0.24, 0.1),
				V2(0.42, 0.28),
				V2(0.3, 0.42),
				V2(0.34, 0.66),
				V2(0.2, 0.7),
				V2(0.05, 0.0),
			},
			0.06,
			0.015,
			CF(s * 0.02, 0.28, -0.42) * CFrame.Angles(0, if s < 0 then pi else 0, 0) * CFrame.Angles(0.07, 0, 0),
			WHITE
		)
	end
	b:shade({ low = 0.9, high = 1.1, grain = 0 })
	return b:build({ smooth = 20, name = "lapels", reflectance = 0.05 })
end
function J.shirt()
	local b = Mesh.new()
	b:extrude(
		{ V2(0, -0.42), V2(0.3, 0.7), V2(0.16, 0.9), V2(-0.16, 0.9), V2(-0.3, 0.7) },
		0.1,
		0.02,
		CF(0, 0.16, -0.375) * CFrame.Angles(0.07, 0, 0),
		IVORY
	)
	b:lathe({ V2(0.22, 0.98), V2(0.26, 1.0), V2(0.25, 1.24), V2(0.21, 1.24) }, 14, CF(0, 0, 0.05), IVORY)
	for i = 0, 1 do
		b:blob(Vector3.one * 0.06, 1, CF(0, 0.3 + i * 0.24, -0.435), INK)
	end
	return done(b, "shirt", 25)
end
function J.bowtie()
	local b = Mesh.new()
	for s = -1, 1, 2 do
		b:extrude(
			{ V2(0, -0.05), V2(0.24, -0.14), V2(0.28, 0), V2(0.24, 0.14), V2(0, 0.05) },
			0.08,
			0.02,
			CF(0, 0.98, -0.36) * CFrame.Angles(0, if s < 0 then pi else 0, 0),
			WHITE
		)
	end
	b:box(V3(0.1, 0.13, 0.12), 0.03, CF(0, 0.98, -0.37), SHADE)
	return b:build({ smooth = 25, name = "bowtie" })
end
function J.vest()
	-- Waiter: short waistcoat over shirt, with an apron.
	local b = Mesh.new()
	body(b, {
		{ -0.92, 1.26, 0.95, 0.03 },
		{ -0.55, 1.12, 0.84, 0.02 },
		{ -0.2, 1.04, 0.78, 0 },
		{ 0.2, 1.18, 0.86, 0 },
		{ 0.52, 1.36, 0.92, 0.01 },
		{ 0.6, 1.3, 0.82, 0.01 },
	}, 20, INK)
	body(b, {
		{ -1.95, 1.42, 1.1, 0.05 },
		{ -1.3, 1.36, 1.06, 0.05 },
		{ -0.8, 1.28, 0.98, 0.03 },
		{ -0.74, 1.2, 0.9, 0.02 },
	}, 20, IVORY)
	for i = 0, 2 do
		b:blob(Vector3.one * 0.08, 1, CF(0, -0.1 + i * 0.24, -0.44), GOLD)
	end
	return done(b, "vest")
end
function J.belt()
	-- Guard: belt, cross strap, epaulettes, badge.
	local b = Mesh.new()
	body(
		b,
		{ { -0.52, 1.08, 0.8, 0.01 }, { -0.5, 1.12, 0.84, 0.01 }, { -0.3, 1.08, 0.82, 0 }, { -0.28, 1.02, 0.76, 0 } },
		20,
		INK
	)
	b:box(V3(0.24, 0.24, 0.08), 0.03, CF(0, -0.4, -0.43), GOLD)
	b:tube(
		Mesh.curve({ V3(0.5, -0.3, -0.32), V3(0.08, 0.3, -0.45), V3(-0.42, 0.86, -0.32) }, 4),
		0.07,
		6,
		C(70, 34, 30)
	)
	for s = -1, 1, 2 do
		b:box(V3(0.4, 0.07, 0.34), 0.03, CF(s * 0.6, 0.98, 0.02) * CFrame.Angles(0, 0, -s * 0.3), GOLD)
	end
	b:extrude(
		{ V2(0, -0.14), V2(0.12, 0), V2(0.12, 0.12), V2(-0.12, 0.12), V2(-0.12, 0) },
		0.06,
		0.02,
		CF(0.34, 0.5, -0.43),
		GOLD
	)
	b:shade({ low = 0.9, high = 1.1, grain = 0 })
	return b:build({ smooth = 30, name = "belt" })
end
function J.sash()
	local b = Mesh.new()
	b:tube(
		Mesh.curve({ V3(-0.6, 0.94, -0.1), V3(-0.4, 0.7, -0.42), V3(0.05, 0.1, -0.46), V3(0.46, -0.5, -0.36) }, 5),
		0.1,
		6,
		WHITE
	)
	b:blob(V3(0.26, 0.26, 0.1), 2, CF(-0.4, 0.34, -0.45), GOLD)
	b:shade({ low = 0.9, high = 1.1, grain = 0 })
	return b:build({ smooth = 40, name = "sash" })
end
function J.bodice()
	local b = Mesh.new()
	body(b, {
		{ -0.62, 1.06, 0.8, 0.02 },
		{ -0.42, 0.88, 0.68, 0.01 },
		{ -0.12, 0.8, 0.62, 0 },
		{ 0.2, 0.94, 0.74, -0.03 },
		{ 0.46, 1.04, 0.84, -0.05 },
		{ 0.62, 1.02, 0.76, -0.03 },
		{ 0.64, 0.9, 0.62, 0 },
	}, 22, WHITE)
	body(
		b,
		{ { -0.4, 0.92, 0.71, 0.01 }, { -0.36, 0.95, 0.74, 0.01 }, { -0.2, 0.91, 0.7, 0 }, { -0.16, 0.84, 0.64, 0 } },
		20,
		SHADE
	)
	return done(b, "bodice", 60)
end
function J.shoulders()
	-- Bare shoulders and collarbones above a gown.
	local b = Mesh.new()
	body(b, {
		{ 0.4, 0.9, 0.62, 0.02 },
		{ 0.66, 1.1, 0.62, 0.02 },
		{ 0.86, 1.12, 0.54, 0.04 },
		{ 1.0, 0.76, 0.46, 0.05 },
		{ 1.12, 0.42, 0.4, 0.06 },
	}, 18, WHITE)
	return done(b, "shoulders", 60)
end
function J.pearls()
	local b = Mesh.new()
	for i = 0, 12 do
		local a = (i / 12 - 0.5) * 3.6
		b:blob(Vector3.one * 0.1, 1, CF(sin(a) * 0.3, 0.98 - cos(a) * 0.12, 0.04 - cos(a) * 0.32), C(255, 246, 228))
	end
	return b:build({ smooth = 60, name = "pearls", reflectance = 0.1 })
end
local function skirt(name: string, hem: number, folds: number): MeshPart?
	-- Origin at the waist so the whole skirt can sway.
	local b = Mesh.new()
	local depth = { 0.13, 0.12, 0.1, 0.06, 0.03, 0 }
	body(
		b,
		{
			{ -2.62, hem, hem * 0.96, 0.1, 2 },
			{ -2.3, hem * 0.93, hem * 0.88, 0.08, 2 },
			{ -1.6, hem * 0.76, hem * 0.72, 0.05, 2 },
			{ -0.85, 1.42, 1.16, 0.02, 2 },
			{ -0.3, 1.16, 0.88, 0.02, 2.2 },
			{ 0.02, 0.98, 0.76, 0.01, 2.4 },
		},
		54,
		function(i)
			return if i <= 1 then SHADE else WHITE
		end,
		function(a, i)
			return 1 + sin(a * folds) * (depth[i] or 0)
		end
	)
	b:shade({ low = 0.62, high = 1.05, under = 0.2, grain = 0.02, tint = C(100, 60, 110) })
	return b:build({ smooth = 60, name = name })
end
function J.skirtBell()
	return skirt("skirtBell", 2.7, 9)
end
function J.skirtColumn()
	return skirt("skirtColumn", 1.9, 6)
end

-- Limbs hang along -y from their joint.
local function limb(name: string, rows: { Row }, color: Color3, extra: ((any) -> ())?): MeshPart?
	local b = Mesh.new()
	body(b, rows, 12, color)
	if extra then
		extra(b)
	end
	return done(b, name)
end
function J.upperArm()
	return limb("upperArm", {
		{ -0.98, 0.35, 0.37, 0, 2 },
		{ -0.5, 0.4, 0.42, 0, 2 },
		{ -0.1, 0.46, 0.5, 0, 2 },
		{ 0.12, 0.38, 0.42, 0, 2 },
		{ 0.2, 0.18, 0.2, 0, 2 },
	}, WHITE)
end
function J.bareArm()
	return limb("bareArm", {
		{ -0.98, 0.25, 0.26, 0, 2 },
		{ -0.5, 0.28, 0.3, 0, 2 },
		{ -0.05, 0.33, 0.36, 0, 2 },
		{ 0.12, 0.26, 0.28, 0, 2 },
		{ 0.18, 0.1, 0.1, 0, 2 },
	}, WHITE)
end
function J.foreArm()
	return limb(
		"foreArm",
		{
			{ -0.82, 0.31, 0.33, 0, 2 },
			{ -0.4, 0.34, 0.36, 0, 2 },
			{ 0.02, 0.35, 0.37, 0, 2 },
			{ 0.12, 0.22, 0.24, 0, 2 },
		},
		WHITE,
		function(b)
			body(b, { { -0.92, 0.29, 0.3, 0, 2 }, { -0.9, 0.33, 0.34, 0, 2 }, { -0.8, 0.33, 0.34, 0, 2 } }, 12, IVORY)
		end
	)
end
function J.gloveArm()
	return limb(
		"gloveArm",
		{ { -0.9, 0.22, 0.22, 0, 2 }, { -0.4, 0.27, 0.28, 0, 2 }, { 0.1, 0.3, 0.31, 0, 2 }, { 0.16, 0.26, 0.27, 0, 2 } },
		WHITE
	)
end
function J.hand()
	-- Origin at the elbow; the glove sits at the wrist.
	local b = Mesh.new()
	b:blob(V3(0.2, 0.34, 0.3), 2, CF(0, -1.06, 0), WHITE)
	b:blob(V3(0.15, 0.3, 0.24), 2, CF(0, -1.24, -0.04) * CFrame.Angles(0.25, 0, 0), WHITE)
	b:tube({ V3(0, -1.0, -0.1), V3(0, -1.12, -0.2), V3(0, -1.24, -0.2) }, 0.05, 6, SHADE)
	return done(b, "hand", 60)
end
function J.thigh()
	return limb("thigh", {
		{ -1.08, 0.4, 0.44, 0, 2.2 },
		{ -0.5, 0.48, 0.54, 0, 2.2 },
		{ 0, 0.54, 0.62, 0, 2.2 },
		{ 0.2, 0.4, 0.5, 0, 2 },
	}, WHITE)
end
function J.shin()
	return limb(
		"shin",
		{
			{ -1.0, 0.33, 0.4, 0.02, 2.2 },
			{ -0.5, 0.38, 0.45, 0.01, 2.2 },
			{ 0.02, 0.4, 0.44, 0, 2.2 },
			{ 0.1, 0.3, 0.34, 0, 2 },
		},
		WHITE,
		function(b)
			-- Polished shoe.
			b:blob(V3(0.34, 0.26, 0.5), 2, CF(0, -1.05, 0.02), INK)
			b:blob(V3(0.33, 0.2, 0.52), 2, CF(0, -1.09, -0.3), INK)
			b:box(V3(0.3, 0.08, 0.82), 0.03, CF(0, -1.155, -0.14), C(44, 30, 28))
		end
	)
end

-- Things in hands; origin at the elbow, the hand is at y -1.15.
function J.flute()
	local b = Mesh.new()
	b:lathe(
		{ V2(0.13, 0), V2(0.02, 0.03), V2(0.018, 0.28), V2(0.07, 0.36), V2(0.1, 0.62), V2(0.09, 0.66), V2(0, 0.6) },
		10,
		CF(0, -1.18, -0.16) * CFrame.Angles(-pi / 2, 0, 0) * CF(0, -0.12, 0),
		C(255, 226, 150)
	)
	return b:build({ smooth = 50, name = "flute", reflectance = 0.15 })
end
function J.torch()
	local b = Mesh.new()
	b:lathe(
		{ V2(0, -0.35), V2(0.08, -0.35), V2(0.08, 0.2), V2(0.15, 0.36), V2(0.15, 0.46), V2(0, 0.46) },
		12,
		CF(0, -1.22, -0.1) * CFrame.Angles(-pi / 2, 0, 0) * CFrame.Angles(pi / 2, 0, 0) * CFrame.Angles(pi, 0, 0),
		INK
	)
	return b:build({ smooth = 35, name = "torch", material = Enum.Material.Metal })
end
function J.tray()
	local b = Mesh.new()
	b:lathe(
		{ V2(0, 0), V2(0.66, 0.02), V2(0.76, 0.1), V2(0.72, 0.11), V2(0.62, 0.05), V2(0, 0.05) },
		24,
		nil,
		C(226, 222, 214)
	)
	for i = 1, 5 do
		local a = i / 5 * 2 * pi
		b:lathe(
			{ V2(0.12, 0), V2(0.02, 0.03), V2(0.018, 0.26), V2(0.07, 0.34), V2(0.09, 0.6), V2(0, 0.56) },
			8,
			CF(cos(a) * 0.42, 0.06, sin(a) * 0.42),
			C(255, 222, 140)
		)
	end
	return b:build({ smooth = 45, name = "tray", material = Enum.Material.SmoothPlastic, reflectance = 0.12 })
end

-- Nested or tiny costume trim sitting inside/flush on silhouette body meshes.
local NO_SHADOW: { [string]: boolean } = {
	shirt = true,
	vest = true,
	lapels = true,
	bowtie = true,
	belt = true,
	sash = true,
	pearls = true,
	shoulders = true,
	hand = true,
	flute = true,
	torch = true,
	tiara = true,
	mask = true,
}

local cache: { [string]: MeshPart } = {}
Tailor.ready = false
function Tailor.prepare()
	for name, part in Mesh.all(J) do
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		if NO_SHADOW[name] then
			part.CastShadow = false
		end
		cache[name] = part
	end
	Tailor.ready = true
end

-- A fresh copy whose centre offset from the piece's joint is returned with it.
function Tailor.cut(name: string, color: Color3?): (MeshPart?, Vector3)
	local t = cache[name]
	if not t then
		return nil, Vector3.zero
	end
	local part = t:Clone()
	part.Name = name
	if color then
		part.Color = color
	end
	return part, (t:GetAttribute("Offset") :: Vector3?) or Vector3.zero
end

return Tailor
