--!strict
--!optimize 2
-- Props: every hiding shape in Willow House, sculpted once and cloned everywhere.
-- Origin is the bottom centre, the front faces -Z. `face` is where a hiding toy's eyes sit, `feet` is how
-- far apart its shoes are.
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Props = {}

export type Face = { y: number, z: number, gap: number, size: number, feet: number, h: number }

local C = Color3.fromRGB
local V2, V3 = Vector2.new, Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad

local CREAM, BUTTER, CORAL, MINT = C(255, 240, 216), C(255, 210, 120), C(248, 124, 104), C(140, 214, 184)
local PLUM, LAV, SKY, WOOD = C(96, 66, 136), C(178, 160, 232), C(118, 170, 232), C(186, 120, 74)
local DARKWOOD, BRASS, INK, ROSE = C(122, 72, 52), C(232, 176, 82), C(52, 38, 72), C(238, 150, 170)
local LEAF, LEAF2, PINE, TERRA = C(112, 188, 112), C(158, 214, 120), C(62, 130, 104), C(224, 122, 84)

local function v(list: { { number } }): { Vector2 }
	local out = {}
	for i, p in list do
		out[i] = V2(p[1], p[2])
	end
	return out
end

local function star(n: number, r1: number, r2: number): { Vector2 }
	local out = {}
	for i = 0, n * 2 - 1 do
		local a = i / (n * 2) * math.pi * 2 + math.pi / 2
		local r = if i % 2 == 0 then r1 else r2
		table.insert(out, V2(math.cos(a) * r, math.sin(a) * r))
	end
	return out
end
Props.star = star

local function disc(n: number, r: number): { Vector2 }
	return star(n, r, r)
end

type B = Mesh.Builder

local function leaf(b: B, at: CFrame, len: number, wide: number, color: Color3)
	local rings = {}
	for i = 0, 6 do
		local t = i / 6
		local w = math.max(0.02, math.sin(math.pi * (0.06 + t * 0.94)) * wide)
		rings[i + 1] = Mesh.ring(
			at * CF(0, math.sin(t * 2.4) * len * 0.28, -t * len) * ANG(rad(-20 + t * 50), 0, 0),
			w,
			0.12,
			8,
			2
		)
	end
	b:loft(rings, color)
end

local build: { [string]: (b: B) -> () } = {}

function build.Teapot(b)
	b:lathe(
		v({
			{ 0, 0 },
			{ 0.8, 0 },
			{ 0.92, 0.12 },
			{ 0.86, 0.26 },
			{ 1.24, 0.6 },
			{ 1.42, 1.1 },
			{ 1.36, 1.6 },
			{ 1.06, 2.05 },
			{ 0.8, 2.24 },
			{ 0, 2.24 },
		}),
		26,
		nil,
		{ BRASS, BRASS, BRASS, CORAL, CORAL, CREAM, CREAM, CORAL, CORAL, CORAL }
	)
	b:lathe(
		v({
			{ 0, 2.2 },
			{ 0.92, 2.2 },
			{ 0.94, 2.32 },
			{ 0.66, 2.6 },
			{ 0.2, 2.74 },
			{ 0.14, 2.84 },
			{ 0.28, 3 },
			{ 0.22, 3.2 },
			{ 0, 3.26 },
		}),
		22,
		nil,
		{ BRASS, BRASS, CORAL, CORAL, CORAL, BRASS, BRASS, BRASS, BRASS }
	)
	b:tube(Mesh.curve({ V3(1.15, 0.8, 0), V3(1.75, 1.05, 0), V3(1.95, 1.7, 0), V3(2.4, 2.15, 0) }, 5), function(t)
		return 0.34 - t * 0.16
	end, 12, CORAL)
	b:tube(
		Mesh.curve({ V3(-1.1, 1.9, 0), V3(-1.8, 2.1, 0), V3(-2, 1.4, 0), V3(-1.6, 0.8, 0), V3(-1.15, 0.8, 0) }, 5),
		0.15,
		9,
		BRASS
	)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b:blob(V3(0.22, 0.22, 0.12), 1, CF(math.sin(a) * 1.36, 1.62, math.cos(a) * 1.36) * ANG(0, a, 0), CORAL)
	end
end

function build.Kettle(b)
	b:lathe(
		v({ { 0, 0 }, { 1.15, 0 }, { 1.3, 0.14 }, { 1.34, 0.7 }, { 1.1, 1.36 }, { 0.62, 1.66 }, { 0, 1.7 } }),
		24,
		nil,
		{ INK, INK, MINT, MINT, MINT, MINT, MINT }
	)
	b:lathe(
		v({ { 0, 1.62 }, { 0.6, 1.62 }, { 0.56, 1.78 }, { 0.16, 1.88 }, { 0.2, 2.06 }, { 0, 2.12 } }),
		16,
		nil,
		{ MINT, CREAM, CREAM, INK, INK, INK }
	)
	b:tube(
		Mesh.curve({ V3(-0.95, 1.3, 0), V3(-0.8, 2.3, 0), V3(0, 2.66, 0), V3(0.8, 2.3, 0), V3(0.95, 1.3, 0) }, 5),
		0.13,
		8,
		WOOD
	)
	b:tube(Mesh.curve({ V3(1.1, 0.7, 0), V3(1.55, 0.95, 0), V3(1.85, 1.5, 0) }, 4), function(t)
		return 0.26 - t * 0.12
	end, 10, MINT)
end

function build.Mug(b)
	b:lathe(
		v({
			{ 0, 0 },
			{ 0.68, 0 },
			{ 0.78, 0.1 },
			{ 0.8, 1.86 },
			{ 0.76, 2 },
			{ 0.68, 1.96 },
			{ 0.66, 1.6 },
			{ 0, 1.6 },
		}),
		22,
		nil,
		{ SKY, SKY, SKY, CREAM, CREAM, CREAM, C(110, 62, 44), C(110, 62, 44) }
	)
	b:tube(Mesh.curve({ V3(0.72, 1.5, 0), V3(1.25, 1.5, 0), V3(1.3, 0.8, 0), V3(0.74, 0.55, 0) }, 5), 0.14, 8, SKY)
	b:extrude(star(5, 0.36, 0.18), 0.12, 0.03, CF(0, 1, -0.8), BUTTER)
end

function build.Chair(b)
	for _, s in { -1, 1 } do
		b:lathe(
			v({ { 0, 0 }, { 0.2, 0 }, { 0.22, 0.2 }, { 0.14, 0.5 }, { 0.24, 1.3 }, { 0.16, 2.1 }, { 0, 2.1 } }),
			9,
			CF(s * 1.1, 0, -1.05),
			WOOD
		)
		b:tube({ V3(s * 1.1, 0, 1.05), V3(s * 1.12, 2.4, 1.15), V3(s * 1.2, 5, 1.55) }, 0.19, 8, WOOD)
		b:blob(V3(0.6, 0.6, 0.6), 1, CF(s * 1.2, 5.1, 1.56), BRASS)
	end
	b:box(V3(2.9, 0.42, 2.7), 0.16, CF(0, 2.2, 0), WOOD)
	b:blob(V3(2.7, 0.8, 2.5), 2, CF(0, 2.5, -0.05), CORAL)
	for i = -1, 1 do
		b:tube({ V3(i * 0.55, 2.4, 1.18), V3(i * 0.6, 4.5, 1.45) }, 0.11, 7, WOOD)
	end
	b:box(V3(2.7, 0.8, 0.3), 0.12, CF(0, 4.6, 1.5) * ANG(rad(8), 0, 0), WOOD)
	b:extrude(star(5, 0.3, 0.15), 0.12, 0.02, CF(0, 4.62, 1.3) * ANG(rad(8), 0, 0), BUTTER)
end

function build.Stool(b)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + 0.5
		b:tube(
			{ V3(math.cos(a) * 1.15, 0, math.sin(a) * 1.15), V3(math.cos(a) * 0.7, 2.3, math.sin(a) * 0.7) },
			0.18,
			8,
			WOOD
		)
	end
	b:lathe(v({ { 0, 2.1 }, { 1.2, 2.1 }, { 1.3, 2.25 }, { 1.25, 2.42 }, { 0, 2.45 } }), 20, nil, WOOD)
	b:lathe(
		v({ { 0, 2.4 }, { 1.22, 2.4 }, { 1.28, 2.6 }, { 1, 2.8 }, { 0, 2.86 } }),
		20,
		nil,
		{ MINT, MINT, MINT, CREAM, MINT }
	)
end

function build.Barrel(b)
	b:lathe(
		v({
			{ 0, 0 },
			{ 1.25, 0 },
			{ 1.36, 0.4 },
			{ 1.42, 0.42 },
			{ 1.5, 0.8 },
			{ 1.45, 0.84 },
			{ 1.6, 2.1 },
			{ 1.45, 3.34 },
			{ 1.5, 3.38 },
			{ 1.42, 3.76 },
			{ 1.36, 3.8 },
			{ 1.25, 4.2 },
			{ 1.1, 4.2 },
			{ 1.08, 4 },
			{ 0, 4 },
		}),
		22,
		nil,
		{ WOOD, WOOD, WOOD, INK, INK, WOOD, WOOD, WOOD, INK, INK, WOOD, WOOD, DARKWOOD, DARKWOOD, WOOD }
	)
	b:lathe(v({ { 0, 0 }, { 0.28, 0 }, { 0.2, 0.3 }, { 0, 0.3 } }), 10, CF(0, 2.1, -1.55) * ANG(rad(-90), 0, 0), BRASS)
end

function build.Crate(b)
	b:box(V3(3.2, 3.2, 3.2), 0.1, CF(0, 1.8, 0), C(214, 150, 92))
	for _, y in { 0.35, 3.25 } do
		for _, s in { -1, 1 } do
			b:box(V3(3.7, 0.6, 0.36), 0.12, CF(0, y, s * 1.65), WOOD)
			b:box(V3(0.36, 0.6, 3.7), 0.12, CF(s * 1.65, y, 0), WOOD)
		end
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:box(V3(0.5, 3.1, 0.5), 0.12, CF(x * 1.6, 1.8, z * 1.6), DARKWOOD)
		end
	end
	for _, s in { 0, 1 } do
		b:extrude(
			star(5, 0.8, 0.4),
			0.2,
			0.05,
			ANG(0, math.pi * s, 0) * CF(0, 1.8, -1.62),
			if s == 0 then BUTTER else CORAL
		)
	end
end

function build.Lamp(b)
	b:lathe(
		v({
			{ 0, 0 },
			{ 0.95, 0 },
			{ 1, 0.16 },
			{ 0.62, 0.34 },
			{ 0.26, 0.6 },
			{ 0.5, 1.1 },
			{ 0.62, 1.7 },
			{ 0.3, 2.5 },
			{ 0.14, 3.1 },
			{ 0.14, 3.6 },
			{ 0, 3.6 },
		}),
		20,
		nil,
		{ BRASS, BRASS, BRASS, BRASS, PLUM, PLUM, LAV, PLUM, BRASS, BRASS, BRASS }
	)
	b:lathe(
		v({ { 0.2, 3.3 }, { 1.5, 3.2 }, { 1.56, 3.34 }, { 1.24, 4.3 }, { 0.72, 5.3 }, { 0.68, 5.4 }, { 0.2, 5.36 } }),
		22,
		nil,
		{ BUTTER, BUTTER, CORAL, BUTTER, BUTTER, CORAL, BUTTER }
	)
	for i = 0, 10 do
		local a = i / 11 * math.pi * 2
		b:blob(V3(0.24, 0.34, 0.24), 1, CF(math.cos(a) * 1.5, 3.1, math.sin(a) * 1.5), CORAL)
	end
	b:blob(V3(0.32, 0.36, 0.32), 1, CF(0, 5.5, 0), BRASS)
end

local function pot(b: B, k: number, color: Color3)
	b:lathe(
		v({
			{ 0, 0 },
			{ 0.8 * k, 0 },
			{ 1.12 * k, 1.3 * k },
			{ 1.26 * k, 1.32 * k },
			{ 1.28 * k, 1.68 * k },
			{ 1.1 * k, 1.7 * k },
			{ 1.05 * k, 1.46 * k },
			{ 0, 1.5 * k },
		}),
		20,
		nil,
		{ color, color, color, color, color, color, DARKWOOD, DARKWOOD }
	)
end

function build.Plant(b)
	pot(b, 1.05, TERRA)
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2
		leaf(
			b,
			CF(0, 1.5, 0) * ANG(0, a, 0) * ANG(rad(48 - (i % 3) * 14), 0, 0),
			2.6 + (i % 3) * 0.5,
			1.05,
			if i % 2 == 0 then LEAF else LEAF2
		)
	end
	leaf(b, CF(0, 1.6, 0) * ANG(rad(82), 0, 0), 3.4, 1.1, LEAF)
end

function build.Bucket(b)
	b:lathe(
		v({
			{ 0, 0 },
			{ 0.95, 0 },
			{ 1, 0.1 },
			{ 1.3, 2.2 },
			{ 1.42, 2.24 },
			{ 1.42, 2.4 },
			{ 1.24, 2.4 },
			{ 1.05, 0.9 },
			{ 0, 0.9 },
		}),
		22,
		nil,
		{ CORAL, CORAL, CORAL, CORAL, CREAM, CREAM, CREAM, CORAL, BUTTER }
	)
	b:tube(
		Mesh.curve({ V3(-1.35, 2.3, 0), V3(-1, 3.1, -0.5), V3(0, 3.4, -0.7), V3(1, 3.1, -0.5), V3(1.35, 2.3, 0) }, 5),
		0.09,
		7,
		INK
	)
	b:extrude(star(5, 0.5, 0.25), 0.12, 0.03, CF(0, 1.3, -1.2) * ANG(rad(-8), 0, 0), BUTTER)
end

function build.Cone(b) -- a party hat, because this is a toy house
	b:lathe(
		v({
			{ 0, 0 },
			{ 1.25, 0 },
			{ 1.3, 0.1 },
			{ 0.9, 0.94 },
			{ 0.86, 1 },
			{ 0.52, 1.84 },
			{ 0.48, 1.9 },
			{ 0.1, 2.8 },
			{ 0, 2.82 },
		}),
		22,
		nil,
		{ SKY, SKY, SKY, SKY, CREAM, CREAM, SKY, SKY, SKY }
	)
	b:blob(V3(0.75, 0.75, 0.75), 2, CF(0, 3, 0), CORAL, Mesh.rough(0.14, 4, 2))
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		b:blob(V3(0.42, 0.36, 0.42), 1, CF(math.cos(a) * 1.25, 0.14, math.sin(a) * 1.25), BUTTER)
	end
end

function build.Ball(b)
	b:blob(V3(2.6, 2.6, 2.6), 3, CF(0, 1.3, 0), CREAM)
	b:paint(function(p)
		local d = p - V3(0, 1.3, 0)
		if math.abs(d.Y) < 0.26 then
			return BUTTER
		end
		local k = math.floor((math.atan2(d.Z, d.X) / math.pi + 1) * 3) % 3
		return if k == 0 then CORAL elseif k == 1 then CREAM else SKY
	end)
end

function build.Books(b)
	local y = 0
	for i, s in { { 2.7, 0.62, 2, PLUM }, { 2.4, 0.5, 1.8, CORAL }, { 2.5, 0.7, 1.7, MINT } } do
		local w, h, d, c = s[1] :: number, s[2] :: number, s[3] :: number, s[4] :: any
		local at = CF(0, y + h / 2, 0) * ANG(0, rad((i - 2) * 11), 0)
		b:box(V3(w - 0.16, h - 0.16, d - 0.1), 0.03, at * CF(0.06, 0, 0.02), C(232, 204, 164))
		b:box(V3(w, 0.1, d), 0.04, at * CF(0, h / 2 - 0.05, 0), c)
		b:box(V3(w, 0.1, d), 0.04, at * CF(0, -h / 2 + 0.05, 0), c)
		b:box(V3(0.14, h, d), 0.05, at * CF(-w / 2 + 0.05, 0, 0), c)
		b:box(V3(0.17, h * 0.5, 0.2), 0.03, at * CF(-w / 2 + 0.05, 0, 0.4), BRASS)
		y += h
	end
end

function build.Toaster(b)
	b:box(V3(2.6, 1.6, 1.5), 0.42, CF(0, 0.95, 0), MINT)
	b:box(V3(2.7, 0.24, 1.56), 0.1, CF(0, 0.2, 0), INK)
	for _, z in { -0.32, 0.32 } do
		b:box(V3(1.5, 0.9, 0.26), 0.12, CF(0, 1.86, z), C(222, 160, 92))
		b:box(V3(1.2, 0.6, 0.29), 0.1, CF(0, 1.86, z), C(255, 226, 170))
	end
	b:box(V3(0.2, 0.2, 0.5), 0.06, CF(1.4, 1.2, 0), CORAL)
	b:lathe(
		v({ { 0, 0 }, { 0.2, 0 }, { 0.16, 0.12 }, { 0, 0.12 } }),
		10,
		CF(0.8, 0.9, -0.75) * ANG(rad(-90), 0, 0),
		CREAM
	)
end

function build.Pot(b)
	b:lathe(
		v({ { 0, 0 }, { 1.15, 0 }, { 1.28, 0.14 }, { 1.3, 1.4 }, { 1.4, 1.46 }, { 1.38, 1.6 }, { 0, 1.6 } }),
		24,
		nil,
		{ SKY, SKY, SKY, SKY, CREAM, CREAM, SKY }
	)
	b:lathe(
		v({
			{ 0, 1.58 },
			{ 1.3, 1.58 },
			{ 1.2, 1.8 },
			{ 0.7, 2.06 },
			{ 0.16, 2.12 },
			{ 0.14, 2.22 },
			{ 0.3, 2.36 },
			{ 0, 2.46 },
		}),
		22,
		nil,
		{ CREAM, CREAM, SKY, SKY, SKY, INK, INK, INK }
	)
	for _, s in { -1, 1 } do
		b:tube(
			Mesh.curve(
				{ V3(s * 1.25, 1.2, -0.4), V3(s * 1.7, 1.2, -0.3), V3(s * 1.7, 1.2, 0.3), V3(s * 1.25, 1.2, 0.4) },
				4
			),
			0.12,
			7,
			INK
		)
	end
end

local DELFT = C(74, 104, 186)
function build.Vase(b)
	b:lathe(
		v({
			{ 0, 0 },
			{ 0.62, 0 },
			{ 0.7, 0.14 },
			{ 0.95, 0.9 },
			{ 1.06, 1.5 },
			{ 0.9, 2.2 },
			{ 0.5, 2.7 },
			{ 0.42, 3 },
			{ 0.64, 3.3 },
			{ 0.5, 3.3 },
			{ 0.36, 3 },
			{ 0, 3 },
		}),
		24,
		nil,
		{ DELFT, DELFT, SKY, SKY, CREAM, SKY, SKY, DELFT, DELFT, DELFT, INK, INK }
	)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		local tip = V3(math.cos(a) * 0.7, 4 + i * 0.15, math.sin(a) * 0.7)
		b:tube(Mesh.curve({ V3(0, 2.8, 0), V3(math.cos(a) * 0.2, 3.5, math.sin(a) * 0.2), tip }, 3), 0.07, 6, LEAF)
		for k = 0, 4 do
			local q = k / 5 * math.pi * 2
			b:blob(
				V3(0.42, 0.3, 0.42),
				1,
				CF(tip + V3(math.cos(q) * 0.28, 0, math.sin(q) * 0.28)),
				if i == 1 then CORAL else ROSE
			)
		end
		b:blob(V3(0.32, 0.36, 0.32), 1, CF(tip + V3(0, 0.08, 0)), BUTTER)
	end
end

function build.Cushion(b)
	local r = {}
	for i = 0, 8 do
		local t = i / 8
		local k = math.sin(math.pi * (0.04 + t * 0.92)) ^ 0.32
		r[i + 1] = Mesh.ring(CF(0, t * 1.3, 0) * ANG(rad(90), 0, 0), 3 * k, 3 * k, 28, 3.4)
	end
	b:loft(r, ROSE)
	b:paint(function(p)
		return if (math.floor(p.X * 1.5 + 60.5) + math.floor(p.Z * 1.5 + 60.5)) % 2 == 0 then ROSE else CREAM
	end)
	b:lathe(v({ { 0, 1.28 }, { 0.3, 1.28 }, { 0.26, 1.42 }, { 0, 1.42 } }), 12, nil, BUTTER)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:blob(V3(0.5, 0.4, 0.5), 1, CF(x * 1.32, 0.65, z * 1.32), BUTTER)
		end
	end
end

function build.Clock(b) -- a little cuckoo-topped mantel clock
	b:box(V3(2, 0.36, 1.5), 0.12, CF(0, 0.18, 0), DARKWOOD)
	b:box(V3(1.6, 3.2, 1.15), 0.14, CF(0, 1.9, 0), WOOD)
	b:extrude({ V2(-1.15, 0), V2(1.15, 0), V2(0, 1.2) }, 1.5, 0.08, CF(0, 3.45, 0), CORAL)
	b:lathe(
		v({ { 0, 0 }, { 0.66, 0 }, { 0.62, 0.14 }, { 0, 0.14 } }),
		22,
		CF(0, 2.6, -0.55) * ANG(rad(-90), 0, 0),
		{ BRASS, BRASS, CREAM, CREAM }
	)
	b:box(V3(0.09, 0.44, 0.06), 0.02, CF(0, 2.78, -0.74), INK)
	b:box(V3(0.34, 0.09, 0.06), 0.02, CF(0.13, 2.6, -0.74), INK)
	b:tube({ V3(0, 1.7, -0.62), V3(0.12, 1, -0.62) }, 0.05, 6, BRASS)
	b:lathe(
		v({ { 0, 0 }, { 0.26, 0 }, { 0.2, 0.1 }, { 0, 0.1 } }),
		12,
		CF(0.14, 0.9, -0.6) * ANG(rad(-90), 0, 0),
		BRASS
	)
	b:blob(V3(0.5, 0.5, 0.5), 1, CF(0, 4.75, 0), BRASS)
end

function build.Tv(b)
	b:box(V3(3.6, 2.7, 1.9), 0.34, CF(0, 1.9, 0), WOOD)
	b:box(V3(2.3, 1.9, 0.3), 0.3, CF(-0.4, 1.95, -0.92), INK)
	b:box(V3(2, 1.6, 0.3), 0.28, CF(-0.4, 1.95, -0.98), C(150, 226, 214))
	for i, c in { CORAL, BUTTER } do
		b:lathe(
			v({ { 0, 0 }, { 0.24, 0 }, { 0.18, 0.18 }, { 0, 0.18 } }),
			12,
			CF(1.32, 2.9 - i * 0.6, -0.92) * ANG(rad(-90), 0, 0),
			c
		)
	end
	for _, s in { -1, 1 } do
		b:tube({ V3(s * 0.2, 3.2, 0), V3(s * 0.95, 4.6, 0) }, 0.05, 6, INK)
		b:blob(V3(0.26, 0.26, 0.26), 1, CF(s * 0.95, 4.65, 0), CORAL)
		b:tube({ V3(s * 1.2, 0.7, 0), V3(s * 1.45, 0, 0) }, 0.14, 7, DARKWOOD)
	end
end

function build.Bin(b)
	b:lathe(
		v({ { 0, 0 }, { 0.95, 0 }, { 1.2, 2.5 }, { 1.3, 2.54 }, { 1.3, 2.7 }, { 0, 2.7 } }),
		20,
		nil,
		{ MINT, MINT, MINT, CREAM, CREAM, CREAM }
	)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		b:tube(
			{ V3(math.cos(a) * 1, 0.15, math.sin(a) * 1), V3(math.cos(a) * 1.22, 2.4, math.sin(a) * 1.22) },
			0.07,
			5,
			PINE
		)
	end
	b:lathe(v({ { 1.3, 2.68 }, { 1.2, 2.9 }, { 0.6, 3.1 }, { 0, 3.14 } }), 20, nil, MINT)
	b:tube(Mesh.curve({ V3(-0.35, 3.05, 0), V3(0, 3.4, 0), V3(0.35, 3.05, 0) }, 4), 0.09, 7, INK)
end

function build.Teddy(b)
	local fur, soft = C(206, 142, 92), C(246, 208, 160)
	b:blob(V3(2, 2.1, 1.7), 2, CF(0, 1.15, 0.05), fur)
	b:blob(V3(1.2, 1.3, 0.5), 2, CF(0, 1.1, -0.68), soft)
	b:blob(V3(1.9, 1.7, 1.7), 2, CF(0, 2.75, -0.05), fur)
	for _, s in { -1, 1 } do
		b:blob(V3(0.7, 0.7, 0.4), 2, CF(s * 0.72, 3.5, 0), fur)
		b:blob(V3(0.42, 0.42, 0.2), 1, CF(s * 0.72, 3.5, -0.18), soft)
		b:blob(V3(0.7, 1.3, 0.7), 2, CF(s * 1.05, 1.5, -0.25) * ANG(rad(-30), 0, rad(s * 28)), fur)
		b:blob(V3(0.85, 0.85, 1.3), 2, CF(s * 0.68, 0.45, -0.75), fur)
		b:blob(V3(0.56, 0.56, 0.14), 1, CF(s * 0.68, 0.48, -1.38), soft)
	end
	b:blob(V3(0.9, 0.66, 0.5), 2, CF(0, 2.45, -0.85), soft)
	b:blob(V3(0.3, 0.22, 0.2), 1, CF(0, 2.62, -1.1), INK)
	for _, s in { -1, 1 } do
		b:blob(V3(0.6, 0.44, 0.24), 1, CF(s * 0.32, 1.98, -0.85) * ANG(0, 0, rad(s * 18)), CORAL)
	end
	b:blob(V3(0.24, 0.24, 0.24), 1, CF(0, 1.98, -0.92), BUTTER)
end

function build.Blocks(b)
	b:box(V3(1.55, 1.55, 1.55), 0.16, CF(-0.72, 0.78, 0) * ANG(0, rad(8), 0), CORAL)
	b:box(V3(1.45, 1.45, 1.45), 0.16, CF(0.85, 0.73, 0.15) * ANG(0, rad(-14), 0), MINT)
	b:box(V3(1.4, 1.4, 1.4), 0.16, CF(0.05, 2.2, 0.05) * ANG(0, rad(24), 0), BUTTER)
	b:extrude(star(5, 0.5, 0.24), 0.1, 0.02, CF(-0.72, 0.78, 0) * ANG(0, rad(8), 0) * CF(0, 0, -0.79), CREAM)
	b:extrude(disc(14, 0.42), 0.1, 0.02, CF(0.85, 0.73, 0.15) * ANG(0, rad(-14), 0) * CF(0, 0, -0.74), CREAM)
	b:extrude(
		{ V2(-0.45, -0.38), V2(0.45, -0.38), V2(0, 0.46) },
		0.1,
		0.02,
		CF(0.05, 2.2, 0.05) * ANG(0, rad(24), 0) * CF(0, 0, -0.71),
		PLUM
	)
end

function build.Drum(b)
	b:lathe(
		v({
			{ 0, 0 },
			{ 1.4, 0 },
			{ 1.46, 0.08 },
			{ 1.46, 0.36 },
			{ 1.36, 0.4 },
			{ 1.36, 1.9 },
			{ 1.46, 1.94 },
			{ 1.46, 2.22 },
			{ 1.36, 2.3 },
			{ 0, 2.34 },
		}),
		26,
		nil,
		{ BUTTER, BUTTER, BUTTER, BUTTER, CORAL, CORAL, BUTTER, BUTTER, CREAM, CREAM }
	)
	for i = 0, 11 do
		local a, a2 = i / 12 * math.pi * 2, (i + 1) / 12 * math.pi * 2
		local y1, y2 = if i % 2 == 0 then 0.4 else 1.9, if i % 2 == 0 then 1.9 else 0.4
		b:tube(
			{ V3(math.cos(a) * 1.4, y1, math.sin(a) * 1.4), V3(math.cos(a2) * 1.4, y2, math.sin(a2) * 1.4) },
			0.06,
			5,
			CREAM
		)
	end
	for _, s in { -1, 1 } do
		b:tube({ V3(s * 0.9, 2.45, 0.7), V3(-s * 0.7, 2.5, -0.6) }, 0.08, 6, WOOD)
		b:blob(V3(0.32, 0.32, 0.32), 1, CF(-s * 0.7, 2.52, -0.6), WOOD)
	end
end

function build.Toolbox(b) -- the sewing box
	b:box(V3(3.2, 1.5, 1.8), 0.14, CF(0, 0.8, 0), PLUM)
	b:box(V3(3.4, 0.5, 2), 0.16, CF(0, 1.7, 0), LAV)
	b:tube(Mesh.curve({ V3(-0.8, 1.9, 0), V3(-0.7, 2.5, 0), V3(0.7, 2.5, 0), V3(0.8, 1.9, 0) }, 4), 0.12, 7, BRASS)
	b:box(V3(0.5, 0.6, 0.2), 0.06, CF(0, 1.4, -0.98), BRASS)
	for _, s in { -1, 1 } do
		b:lathe(
			v({ { 0, 0 }, { 0.3, 0 }, { 0.24, 0.12 }, { 0, 0.12 } }),
			12,
			CF(s * 1, 0.75, -0.9) * ANG(rad(-90), 0, 0),
			if s < 0 then CORAL else BUTTER
		)
	end
end

function build.Tire(b) -- a cotton reel on its side is dull; this is a stripy pool ring
	local pts = {}
	for i = 0, 24 do
		local a = i / 24 * math.pi * 2
		pts[i + 1] = V3(math.cos(a) * 1.15, 0.55, math.sin(a) * 1.15)
	end
	b:tube(pts, 0.55, 14, CREAM)
	b:paint(function(p)
		return if math.floor((math.atan2(p.Z, p.X) / math.pi + 1) * 5) % 2 == 0 then CORAL else CREAM
	end)
end

function build.PaintCan(b) -- a fat spool of thread
	b:lathe(
		v({
			{ 0, 0 },
			{ 1.1, 0 },
			{ 1.14, 0.12 },
			{ 1.05, 0.34 },
			{ 0.8, 0.42 },
			{ 0.92, 0.5 },
			{ 0.92, 1.7 },
			{ 0.8, 1.8 },
			{ 1.05, 1.88 },
			{ 1.14, 2.1 },
			{ 1.1, 2.22 },
			{ 0.3, 2.22 },
			{ 0.26, 2 },
			{ 0, 2 },
		}),
		22,
		nil,
		{ WOOD, WOOD, WOOD, WOOD, WOOD, CORAL, CORAL, WOOD, WOOD, WOOD, WOOD, DARKWOOD, DARKWOOD, DARKWOOD }
	)
	for i = 0, 5 do
		b:lathe(
			v({ { 0.9, 0.54 + i * 0.2 }, { 0.99, 0.62 + i * 0.2 }, { 0.9, 0.7 + i * 0.2 } }),
			20,
			nil,
			if i % 2 == 0 then C(255, 150, 128) else CORAL
		)
	end
	b:tube(
		Mesh.curve({ V3(0.9, 1.6, -0.2), V3(1.5, 1, -0.3), V3(1.4, 0.2, -0.6), V3(1.9, 0.05, -1) }, 5),
		0.05,
		5,
		CORAL
	)
end

function build.Pumpkin(b)
	b:blob(V3(3, 2.4, 3), 3, CF(0, 1.2, 0), C(246, 146, 66), function(d)
		local a = math.atan2(d.Z, d.X)
		return 1 + math.abs(math.cos(a * 4)) * 0.12 * (1 - math.abs(d.Y)) - math.max(0, math.abs(d.Y) - 0.82) * 0.8
	end)
	b:tube(Mesh.curve({ V3(0, 2.1, 0), V3(0.05, 2.5, 0), V3(0.36, 2.9, 0) }, 4), function(t)
		return 0.24 - t * 0.08
	end, 8, PINE)
	leaf(b, CF(0, 2.35, 0) * ANG(0, 1, 0), 1.3, 0.8, LEAF)
end

function build.Candelabra(b)
	b:lathe(
		v({
			{ 0, 0 },
			{ 0.9, 0 },
			{ 0.95, 0.14 },
			{ 0.4, 0.36 },
			{ 0.16, 0.7 },
			{ 0.3, 1 },
			{ 0.14, 1.3 },
			{ 0.14, 2.9 },
			{ 0.32, 3 },
			{ 0, 3 },
		}),
		16,
		nil,
		BRASS
	)
	b:tube(
		Mesh.curve({ V3(-1, 2.5, 0), V3(-0.8, 1.9, 0), V3(0, 1.7, 0), V3(0.8, 1.9, 0), V3(1, 2.5, 0) }, 5),
		0.11,
		7,
		BRASS
	)
	for _, x in { -1, 0, 1 } do
		local y = if x == 0 then 3 else 2.5
		b:lathe(
			v({ { 0, 0 }, { 0.34, 0 }, { 0.36, 0.14 }, { 0.18, 0.14 }, { 0.18, 0.8 }, { 0, 0.84 } }),
			12,
			CF(x, y, 0),
			{ BRASS, BRASS, BRASS, CREAM, CREAM, CREAM }
		)
		b:lathe(
			v({ { 0, 0 }, { 0.12, 0.12 }, { 0.09, 0.3 }, { 0, 0.55 } }),
			8,
			CF(x, y + 0.86, 0),
			{ C(255, 170, 70), C(255, 200, 90), C(255, 230, 140), C(255, 250, 210) }
		)
	end
end

function build.Bust(b) -- a marble cat, gravely serious
	local m = C(226, 218, 238)
	b:box(V3(1.8, 0.5, 1.6), 0.12, CF(0, 0.25, 0), PLUM)
	b:lathe(v({ { 0, 0.4 }, { 0.8, 0.5 }, { 0.9, 1.2 }, { 0.55, 2.1 }, { 0.4, 2.4 }, { 0, 2.4 } }), 16, nil, m)
	b:blob(V3(1.7, 1.45, 1.5), 2, CF(0, 3, -0.1), m)
	for _, s in { -1, 1 } do
		b:lathe(v({ { 0, 0 }, { 0.38, 0 }, { 0, 0.8 } }), 6, CF(s * 0.5, 3.5, -0.05) * ANG(0, 0, rad(-s * 12)), m)
		for k = -1, 1 do
			b:tube({ V3(s * 0.4, 2.8 + k * 0.05, -0.8), V3(s * 1.1, 2.85 + k * 0.16, -0.75) }, 0.025, 4, PLUM)
		end
	end
	b:blob(V3(0.24, 0.18, 0.2), 1, CF(0, 2.9, -0.86), ROSE)
end

function build.Globe(b)
	b:lathe(
		v({ { 0, 0 }, { 0.95, 0 }, { 1, 0.16 }, { 0.5, 0.34 }, { 0.16, 0.6 }, { 0.16, 0.9 }, { 0, 0.9 } }),
		18,
		nil,
		DARKWOOD
	)
	b:blob(V3(2.4, 2.4, 2.4), 3, CF(0, 2.15, 0), SKY)
	b:paint(function(p, c)
		if c ~= SKY then
			return c
		end
		local n = math.noise(p.X * 0.9 + 3, p.Y * 0.9, p.Z * 0.9 + 7)
		return if n > 0.06 then LEAF2 elseif n > -0.04 then BUTTER else SKY
	end)
	local arc = {}
	for i = 0, 12 do
		local a = -math.pi / 2 - 0.35 + i / 12 * math.pi * 1.12
		arc[i + 1] = V3(math.cos(a) * 1.4, 2.15 + math.sin(a) * 1.4, 0)
	end
	b:tube(arc, 0.1, 7, BRASS)
	b:blob(V3(0.3, 0.3, 0.3), 1, CF(0, 3.5, 0), BRASS)
end

local EYES: { [string]: { number } } = {
	-- y, z (front surface), gap, size, feet gap
	Teapot = { 1.3, -1.34, 0.44, 0.56, 0.6 },
	Kettle = { 0.95, -1.24, 0.42, 0.54, 0.6 },
	Mug = { 1.45, -0.74, 0.3, 0.42, 0.36 },
	Chair = { 3.5, 1.22, 0.42, 0.5, 1.1 },
	Stool = { 2.55, -1.2, 0.42, 0.46, 0.8 },
	Barrel = { 2.75, -1.48, 0.46, 0.6, 0.65 },
	Crate = { 2.5, -1.62, 0.56, 0.66, 0.85 },
	Lamp = { 4.05, -1.26, 0.42, 0.54, 0.45 },
	Plant = { 1.05, -1.1, 0.42, 0.5, 0.45 },
	Bucket = { 1.55, -1.18, 0.44, 0.56, 0.5 },
	Cone = { 1.25, -0.78, 0.32, 0.46, 0.6 },
	Ball = { 1.75, -1.18, 0.42, 0.58, 0.55 },
	Books = { 1.5, -0.86, 0.42, 0.5, 0.7 },
	Toaster = { 1.15, -0.72, 0.42, 0.52, 0.7 },
	Pot = { 0.9, -1.24, 0.42, 0.56, 0.65 },
	Vase = { 1.7, -0.98, 0.36, 0.48, 0.36 },
	Cushion = { 0.75, -1.44, 0.48, 0.5, 0.8 },
	Clock = { 2.65, -0.66, 0.3, 0.42, 0.45 },
	Tv = { 2.05, -1.1, 0.4, 0.6, 1 },
	Bin = { 1.9, -1.1, 0.42, 0.54, 0.5 },
	Teddy = { 2.9, -0.82, 0.38, 0.4, 0.68 },
	Blocks = { 2.35, -0.72, 0.32, 0.44, 0.75 },
	Drum = { 1.2, -1.36, 0.46, 0.58, 0.7 },
	Toolbox = { 1, -0.92, 0.46, 0.52, 0.8 },
	Tire = { 0.6, -1.66, 0.42, 0.44, 0.8 },
	PaintCan = { 1.15, -0.96, 0.38, 0.52, 0.55 },
	Pumpkin = { 1.4, -1.42, 0.5, 0.62, 0.6 },
	Candelabra = { 1.05, -0.36, 0.2, 0.34, 0.4 },
	Bust = { 3.15, -0.78, 0.36, 0.42, 0.5 },
	Globe = { 2.4, -1.12, 0.4, 0.54, 0.45 },
}

Props.heights = {
	Teapot = 3.3,
	Kettle = 2.7,
	Mug = 2,
	Chair = 5.4,
	Stool = 2.9,
	Barrel = 4.2,
	Crate = 3.6,
	Lamp = 5.7,
	Plant = 5,
	Bucket = 3.4,
	Cone = 3.4,
	Ball = 2.6,
	Books = 1.9,
	Toaster = 2.3,
	Pot = 2.5,
	Vase = 4.5,
	Cushion = 1.4,
	Clock = 5,
	Tv = 4.7,
	Bin = 3.4,
	Teddy = 3.9,
	Blocks = 2.9,
	Drum = 2.6,
	Toolbox = 2.6,
	Tire = 1.1,
	PaintCan = 2.3,
	Pumpkin = 3,
	Candelabra = 4.4,
	Bust = 4.3,
	Globe = 3.7,
} :: { [string]: number }

function Props.face(kind: string): Face
	local e = EYES[kind] or EYES.Crate
	return { y = e[1], z = e[2], gap = e[3], size = e[4], feet = e[5], h = Props.heights[kind] or 3.6 }
end

local templates: { [string]: MeshPart } = {}
Props.templates = templates

function Props.kinds(): { string }
	local out = {}
	for kind in build do
		table.insert(out, kind)
	end
	table.sort(out)
	return out
end

local waiting: { [string]: { thread } } = {}

-- Returns the finished template, sculpting it on first use. Yields. Nil if the engine refuses.
function Props.get(kind: string): MeshPart?
	if templates[kind] then
		return templates[kind]
	end
	local make = build[kind]
	if not make then
		return nil
	end
	if waiting[kind] then
		table.insert(waiting[kind], coroutine.running())
		coroutine.yield()
		return templates[kind]
	end
	waiting[kind] = {}
	Mesh.turn()
	local ok, part = pcall(function(): MeshPart?
		local b = Mesh.new()
		make(b)
		b:shade({ low = 0.72, high = 1.06, under = 0.3, grain = 0.025, tint = C(74, 44, 110) })
		return b:build({ smooth = 48, material = Enum.Material.SmoothPlastic, name = kind, reflectance = 0 })
	end)
	if ok and part then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = true
		templates[kind] = part
	end
	local list = waiting[kind]
	waiting[kind] = nil :: any
	for _, thread in list do
		task.spawn(thread)
	end
	return templates[kind]
end

return Props
