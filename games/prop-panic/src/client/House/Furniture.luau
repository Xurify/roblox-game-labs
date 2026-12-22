--!strict
--!optimize 2
-- Furniture: the big pieces of Willow House. Each builder fits the server's collider of the same name:
-- origin at the bottom centre, front facing +Z (into the room).
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Heirlooms = require(script.Parent.Heirlooms)
local Props = require(script.Parent.Props)

local Furniture = {}

local C = Color3.fromRGB
local V2, V3 = Vector2.new, Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad
type B = Mesh.Builder

local CREAM, BUTTER, CORAL, MINT = C(255, 240, 216), C(255, 210, 120), C(240, 116, 100), C(136, 206, 178)
local PLUM, LAV, SKY, WOOD = C(92, 62, 130), C(176, 158, 230), C(112, 160, 222), C(178, 112, 72)
local DARKWOOD, BRASS, INK, ROSE = C(116, 68, 54), C(230, 174, 84), C(50, 36, 70), C(236, 146, 164)
local PINE = C(70, 128, 110)
local SPINES = { CORAL, MINT, PLUM, BUTTER, SKY, ROSE, PINE, LAV, C(214, 132, 78) }

local function v(list: { { number } }): { Vector2 }
	local out = {}
	for i, p in list do
		out[i] = V2(p[1], p[2])
	end
	return out
end

local star = Props.star

local function sewingButton(b: B, at: CFrame, r: number, color: Color3)
	b:lathe(
		v({ { 0, 0 }, { r, 0 }, { r, r * 0.18 }, { r * 0.82, r * 0.3 }, { r * 0.7, r * 0.18 }, { 0, r * 0.18 } }),
		16,
		at * ANG(rad(90), 0, 0),
		color
	)
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			b:blob(V3(r * 0.24, r * 0.24, 0.05), 1, at * CF(x * r * 0.24, y * r * 0.24, r * 0.19), INK)
		end
	end
end
Furniture.sewingButton = sewingButton

local function books(b: B, x0: number, x1: number, y: number, z: number, h: number, seed: number)
	local rng = Random.new(seed)
	local x = x0
	while x < x1 - 0.5 do
		local w = rng:NextNumber(0.45, 0.95)
		local bh = h * rng:NextNumber(0.68, 0.97)
		local color = SPINES[rng:NextInteger(1, #SPINES)]
		local tilt = if rng:NextNumber() < 0.14 then rng:NextNumber(-9, 9) else 0
		if x + w > x1 then
			break
		end
		b:box(V3(w - 0.06, bh, 2), 0.1, CF(x + w / 2, y + bh / 2, z) * ANG(0, 0, rad(tilt)), color)
		if rng:NextNumber() < 0.5 then
			b:box(V3(w - 0.02, bh * 0.08, 2.04), 0.02, CF(x + w / 2, y + bh * 0.8, z), BUTTER)
		end
		x += w
	end
end

local make: { [string]: (b: B, s: Vector3) -> () } = {}

function make.Bed(b, s)
	local w, d = s.X, s.Z
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:lathe(
				v({ { 0, 0 }, { 0.5, 0 }, { 0.7, 0.8 }, { 0.4, 1.6 }, { 0, 1.6 } }),
				12,
				CF(x * (w / 2 - 0.7), 0, z * (d / 2 - 0.7)),
				WOOD
			)
		end
	end
	b:box(V3(w, 1.6, d), 0.3, CF(0, 2.2, 0), WOOD)
	b:box(V3(w - 0.6, 2, d - 0.8), 0.7, CF(0, 3.9, 0), CREAM)
	-- headboard with a carved moon
	local outline = {}
	for i = 0, 14 do
		local a = i / 14 * math.pi
		table.insert(outline, V2(math.cos(a) * w / 2, math.sin(a) * 4.6 + 6))
	end
	table.insert(outline, V2(-w / 2, 0))
	table.insert(outline, V2(w / 2, 0))
	b:extrude(outline, 1, 0.2, CF(0, 1, -d / 2 + 0.3), WOOD)
	b:extrude(star(5, 1.5, 0.7), 0.4, 0.1, CF(0, 9, -d / 2 + 0.9), BUTTER)
	b:box(V3(w, 4, 0.9), 0.3, CF(0, 3, d / 2 - 0.4), WOOD)
	-- quilt
	b:sheet(w + 0.9, d * 0.66, 18, 16, function(x, z)
		local edge = math.max(0, math.abs(x) - (w / 2 - 0.7))
		local fold = math.sin(z * 1.4 + x * 0.5) * 0.07
		local y = 5.5 + fold - edge * 2.4
		local k = (math.floor((x + 40) / 2.2) + math.floor((z + 40) / 2.2)) % 3
		return y, if k == 0 then CORAL elseif k == 1 then CREAM else LAV
	end, CF(0, 0, d * 0.13), true)
	b:blob(V3(w * 0.62, 1.9, 3.8), 3, CF(0, 5.6, -d / 2 + 3.2), CREAM)
	b:blob(V3(w * 0.36, 1.4, 2.6), 2, CF(1.4, 6.1, -d / 2 + 5) * ANG(rad(14), rad(8), 0), ROSE)
end

function make.ToyShelf(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w, 0.6, d), 0.15, CF(0, 0.3, 0), MINT)
	b:box(V3(w + 0.5, 0.6, d + 0.4), 0.2, CF(0, h - 0.3, 0), MINT)
	b:box(V3(w, 0.5, d), 0.12, CF(0, h * 0.5, 0), CREAM)
	b:box(V3(w, h, 0.4), 0.1, CF(0, h / 2, -d / 2 + 0.2), C(96, 160, 146))
	for i = 0, 3 do
		b:box(V3(0.5, h - 0.4, d), 0.12, CF(-w / 2 + 0.25 + i * (w - 0.5) / 3, h / 2, 0), MINT)
	end
	books(b, -w / 2 + 0.7, -w / 6 - 0.3, 0.6, 0.4, h * 0.42, 3)
	books(b, w / 6 + 0.4, w / 2 - 0.6, h * 0.5 + 0.25, 0.4, h * 0.38, 9)
	b:blob(V3(2.8, 2.8, 2.4), 2, CF(0, 2, 0.4), CORAL)
	b:extrude(star(5, 1.4, 0.65), 0.6, 0.15, CF(-w / 3, h * 0.5 + 1.6, 0.6), BUTTER)
	b:lathe(
		v({ { 0, 0 }, { 1.2, 0 }, { 1.2, 0.5 }, { 0.85, 0.55 }, { 0.85, 1.05 }, { 0.5, 1.1 }, { 0.5, 1.6 }, { 0, 2 } }),
		16,
		CF(w / 3, 0.6, 0.5),
		{ SKY, SKY, SKY, BUTTER, BUTTER, CORAL, CORAL, CORAL }
	)
	b:box(V3(1.9, 1.9, 1.9), 0.2, CF(0, h * 0.5 + 1.2, 0.6) * ANG(0, 0.4, 0), PLUM)
end

function make.BigBlocks(b, _)
	local function cube(at: CFrame, size: number, color: Color3, mark: { Vector2 }, ink: Color3)
		b:box(V3(size, size, size), 0.35, at, color)
		for i = 0, 3 do
			local face = at * ANG(0, i * math.pi / 2, 0) * CF(0, 0, size / 2)
			b:box(V3(size * 0.84, size * 0.84, 0.16), 0.08, face, CREAM)
			b:extrude(mark, 0.26, 0.05, face * CF(0, 0, 0.1), ink)
		end
	end
	cube(CF(-2, 1.9, 0.6) * ANG(0, 0.12, 0), 3.8, CORAL, star(5, 1.2, 0.55), CORAL)
	cube(CF(2.1, 1.8, -0.7) * ANG(0, -0.2, 0), 3.6, SKY, star(18, 1, 1), SKY)
	cube(CF(0.1, 5.4, 0) * ANG(0, 0.5, 0), 3.3, BUTTER, { V2(-1, -0.9), V2(1, -0.9), V2(0, 1) }, PLUM)
end

function make.Tent(b, s)
	local h = s.Y + 1.5
	b:lathe(
		v({ { 4.6, 0 }, { 4.5, 0.2 }, { 3.2, h * 0.32 }, { 1.7, h * 0.68 }, { 0.3, h } }),
		12,
		nil,
		{ CREAM, CREAM, CREAM, CREAM, CREAM }
	)
	b:paint(function(p)
		local k = math.floor((math.atan2(p.Z, p.X) / math.pi + 1) * 6 + 0.01) % 2
		return if k == 0 then CREAM else CORAL
	end)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.5
		b:tube(
			{ V3(math.cos(a) * 0.3, h - 0.6, math.sin(a) * 0.3), V3(-math.cos(a) * 0.9, h + 1.6, -math.sin(a) * 0.9) },
			0.13,
			6,
			WOOD
		)
	end
	b:extrude({ V2(-1.7, 0), V2(1.7, 0), V2(0, 5) }, 0.3, 0.05, CF(0, 0, 4.1) * ANG(rad(-22), 0, 0), INK)
	b:tube({ V3(0, h + 0.8, 0), V3(0, h + 2.4, 0) }, 0.07, 5, WOOD)
	b:extrude({ V2(0, -0.6), V2(1.9, 0), V2(0, 0.6) }, 0.12, 0.03, CF(0, h + 1.9, 0), MINT)
end

local function cupboard(b: B, x: number, w: number, h: number, z: number, color: Color3, y: number?)
	local y0 = y or 0
	b:box(V3(w - 0.3, h - 0.3, 0.3), 0.1, CF(x, y0 + h / 2, z), color)
	b:box(V3(w - 1.1, h - 1.1, 0.24), 0.1, CF(x, y0 + h / 2, z + 0.16), color:Lerp(CREAM, 0.35))
	b:blob(V3(0.42, 0.42, 0.42), 1, CF(x + w / 2 - 0.7, y0 + h * 0.62, z + 0.36), BRASS)
end

function make.Counter(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w, 0.7, d - 0.5), 0.1, CF(0, 0.35, -0.2), INK)
	b:box(V3(w, h - 1.4, d - 0.2), 0.12, CF(0, h / 2, 0), MINT)
	b:box(V3(w + 0.5, 0.7, d + 0.5), 0.24, CF(0, h - 0.35, 0), CREAM)
	for i = 0, 2 do
		local cw = w / 3
		cupboard(b, -w / 2 + cw * (i + 0.5), cw, h - 1.8, d / 2, MINT, 0.8)
	end
	b:lathe(
		v({ { 0, 0 }, { 0.9, 0 }, { 1, 0.2 }, { 1, 2 }, { 0.8, 2.3 }, { 0, 2.4 } }),
		16,
		CF(-4.4, h, -0.6),
		{ CORAL, CORAL, CORAL, CORAL, CREAM, CREAM }
	)
	b:lathe(
		v({ { 0, 0 }, { 0.7, 0 }, { 0.75, 0.2 }, { 0.75, 1.5 }, { 0.6, 1.8 }, { 0, 1.9 } }),
		16,
		CF(-2.3, h, -0.8),
		{ SKY, SKY, SKY, SKY, CREAM, CREAM }
	)
	b:lathe(v({ { 0, 0 }, { 0.8, 0.1 }, { 1.9, 0.8 }, { 1.8, 0.85 }, { 0, 0.4 } }), 20, CF(3.4, h, 0), BUTTER)
	for i = 0, 3 do
		b:blob(
			V3(1, 1, 1),
			2,
			CF(3.4 + math.cos(i * 1.6) * 0.8, h + 1.1, math.sin(i * 1.6) * 0.7),
			if i % 2 == 0 then CORAL else C(170, 206, 96)
		)
	end
end

function make.Stove(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w, h - 1, d), 0.4, CF(0, (h - 1) / 2 + 0.7, 0), PLUM)
	for _, x in { -1, 1 } do
		b:blob(V3(1.3, 1.6, 1.3), 1, CF(x * (w / 2 - 0.8), 0.6, d / 2 - 0.8), BRASS)
	end
	b:box(V3(w + 0.4, 0.6, d + 0.4), 0.2, CF(0, h - 0.4, 0), INK)
	b:box(V3(w - 1.8, 4, 0.5), 0.5, CF(0, 3.6, d / 2), INK)
	b:box(V3(w - 2.8, 2.6, 0.4), 0.4, CF(0, 3.6, d / 2 + 0.16), C(255, 168, 84))
	for i = -2, 2 do
		b:box(V3(0.22, 2.8, 0.3), 0.08, CF(i * 0.95, 3.6, d / 2 + 0.32), INK)
	end
	b:tube({ V3(-w / 2 + 1.2, 6.3, d / 2 + 0.5), V3(w / 2 - 1.2, 6.3, d / 2 + 0.5) }, 0.16, 8, BRASS)
	for i = 0, 3 do
		b:lathe(
			v({ { 0, 0 }, { 0.42, 0 }, { 0.34, 0.3 }, { 0, 0.3 } }),
			12,
			CF(-w / 2 + 1.6 + i * 1.6, 7.4, d / 2) * ANG(rad(90), 0, 0),
			if i == 1 then CORAL else CREAM
		)
	end
	b:lathe(
		v({ { 0, 0 }, { 1.7, 0 }, { 1.9, 0.3 }, { 1.9, 2 }, { 2, 2.1 }, { 0, 2.1 } }),
		20,
		CF(-1.4, h - 0.1, 0),
		SKY
	)
	b:lathe(
		v({ { 0, 0 }, { 1.8, 0 }, { 1.3, 0.5 }, { 0.2, 0.7 }, { 0.3, 1 }, { 0, 1.1 } }),
		20,
		CF(-1.4, h + 2, 0),
		{ SKY, CREAM, CREAM, INK, INK, INK }
	)
	b:tube({ V3(2.4, h, -1.4), V3(2.4, h + 9, -1.4) }, 0.9, 14, INK)
	b:lathe(v({ { 0.9, 0 }, { 1.2, 0.1 }, { 1.2, 0.5 }, { 0.9, 0.6 } }), 14, CF(2.4, h + 4, -1.4), BRASS)
end

function make.Fridge(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w, h - 0.6, d), 0.9, CF(0, h / 2 + 0.3, 0), C(250, 214, 190))
	b:box(V3(w - 0.3, h * 0.62, 0.7), 0.3, CF(0, h * 0.35, d / 2 + 0.1), CORAL)
	b:box(V3(w - 0.3, h * 0.27, 0.7), 0.3, CF(0, h * 0.82, d / 2 + 0.1), CORAL)
	for _, y in { h * 0.5, h * 0.76 } do
		b:tube({ V3(-w / 2 + 1, y - 0.9, d / 2 + 0.7), V3(-w / 2 + 1, y + 0.9, d / 2 + 0.7) }, 0.18, 8, BRASS)
	end
	b:box(V3(2.4, 3, 0.1), 0.03, CF(1, h * 0.42, d / 2 + 0.5) * ANG(0, 0, 0.08), CREAM)
	b:extrude(star(5, 0.7, 0.3), 0.14, 0.03, CF(1, h * 0.42 + 1.5, d / 2 + 0.6), BUTTER)
	b:extrude(star(14, 0.5, 0.5), 0.14, 0.03, CF(-1.4, h * 0.3, d / 2 + 0.5), MINT)
	b:lathe(
		v({ { 0, 0 }, { 1.6, 0 }, { 1.7, 0.2 }, { 1.7, 1.6 }, { 0, 1.7 } }),
		18,
		CF(0.8, h, 0),
		{ CREAM, ROSE, ROSE, ROSE, CREAM }
	)
end

function make.Table(b, s) -- origin is the bottom of the 0.8-thick top, 6.4 up
	local w, d = s.X, s.Z
	b:box(V3(w, 0.8, d), 0.3, CF(0, 0.4, 0), WOOD)
	b:sheet(w * 0.72, d + 1, 14, 16, function(x, z)
		local over = math.max(0, math.abs(z) - d / 2)
		local k = (math.floor((x + 40) / 1.3) + math.floor((z + 40) / 1.3)) % 2
		return 0.92 - over * 3.4, if k == 0 then CREAM else CORAL
	end, nil, true)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:lathe(
				v({
					{ 0, 0 },
					{ 0.45, 0 },
					{ 0.5, 0.6 },
					{ 0.3, 1.2 },
					{ 0.6, 3 },
					{ 0.36, 4.6 },
					{ 0.6, 6 },
					{ 0.6, 6.5 },
					{ 0, 6.5 },
				}),
				12,
				CF(x * 5.2, -6.6, z * 3.7),
				WOOD
			)
		end
	end
	b:lathe(
		v({ { 0, 0 }, { 1.8, 0 }, { 1.8, 0.2 }, { 1.5, 0.2 }, { 1.5, 1.3 }, { 1.4, 1.5 }, { 0, 1.5 } }),
		20,
		CF(-1.6, 0.95, 0.6),
		{ SKY, SKY, SKY, ROSE, ROSE, CREAM, CREAM }
	)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		b:blob(V3(0.5, 0.5, 0.5), 1, CF(-1.6 + math.cos(a) * 1, 2.6, 0.6 + math.sin(a)), CORAL)
	end
end

function make.Dresser(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w, 6, d), 0.3, CF(0, 3.2, 0), SKY)
	for i = -1, 1 do
		cupboard(b, i * w / 3, w / 3, 5, d / 2, SKY, 0.6)
	end
	b:box(V3(w + 0.4, 0.5, d + 0.4), 0.15, CF(0, 6.3, 0), WOOD)
	b:box(V3(w - 0.4, h - 6, 0.4), 0.1, CF(0, 6 + (h - 6) / 2, -d / 2 + 0.3), C(84, 124, 184))
	for _, x in { -1, 1 } do
		b:box(V3(0.5, h - 6, d - 1.4), 0.12, CF(x * (w / 2 - 0.4), 6 + (h - 6) / 2, -0.6), SKY)
	end
	for k = 0, 1 do
		local y = 6.55 + k * 3.7
		if k > 0 then
			b:box(V3(w - 0.4, 0.4, d - 1.2), 0.1, CF(0, y - 0.2, -0.6), WOOD)
		end
		for i = 0, 3 do
			local c = ({ CREAM, ROSE, BUTTER, MINT })[(i + k) % 4 + 1]
			b:lathe(
				v({ { 0, 0 }, { 0.6, 0 }, { 1.2, 0.2 }, { 1.15, 0.26 }, { 0.6, 0.12 }, { 0, 0.1 } }),
				18,
				CF(-4 + i * 2.7, y + 1.25, -1) * ANG(rad(74), 0, 0),
				{ c, c, c, CREAM, CREAM, c }
			)
		end
	end
	b:extrude(
		{ V2(-w / 2 - 0.4, 0), V2(w / 2 + 0.4, 0), V2(w / 2 - 1, 1), V2(0, 1.8), V2(-w / 2 + 1, 1) },
		d - 0.8,
		0.12,
		CF(0, h - 0.2, -0.4),
		SKY
	)
end

function make.Fireplace(b, s)
	local w, h, d = s.X, s.Y, s.Z
	for _, x in { -1, 1 } do
		b:box(V3(2.8, h - 1.4, d), 0.24, CF(x * (w / 2 - 1.4), (h - 1.4) / 2, 0), CREAM)
		b:box(V3(1.6, h - 4, 0.3), 0.12, CF(x * (w / 2 - 1.4), (h - 1.4) / 2, d / 2), LAV)
	end
	b:box(V3(w, 3.4, d), 0.24, CF(0, h - 3, 0), CREAM)
	b:box(V3(w + 1.4, 0.9, d + 1), 0.3, CF(0, h - 0.6, 0.2), WOOD)
	b:box(V3(w - 5, h - 4, 0.6), 0.1, CF(0, (h - 4) / 2, -d / 2 + 0.4), INK)
	b:box(V3(w + 1, 0.5, d + 3), 0.16, CF(0, 0.25, 1.2), C(150, 120, 170))
	b:extrude(star(5, 1.2, 0.55), 0.4, 0.1, CF(0, h - 3, d / 2 + 0.1), BUTTER)
	for i = -1, 1 do
		b:tube({ V3(-2.2, 0.9 + math.abs(i) * 0.1, i * 0.7), V3(2.2, 1 + i * 0.25, i * 0.5) }, 0.5, 8, DARKWOOD)
	end
	for i, f in { { -1.2, 2.6 }, { 0.1, 4 }, { 1.3, 2.9 }, { -0.4, 2.2 }, { 0.8, 2 } } do
		local c = if i == 2 then C(255, 176, 74) elseif i > 3 then C(255, 236, 170) else C(255, 138, 74)
		b:lathe(
			v({ { 0, 0 }, { 0.7, 0.4 }, { 0.62, f[2] * 0.45 }, { 0.2, f[2] * 0.8 }, { 0, f[2] } }),
			7,
			CF(f[1], 1.1, if i > 3 then 0.6 else 0),
			c
		)
	end
	-- mantel: candles, a frame, a stocking
	for _, x in { -4.4, 4.6 } do
		b:lathe(
			v({ { 0, 0 }, { 0.5, 0 }, { 0.5, 0.2 }, { 0.26, 0.24 }, { 0.26, 1.7 }, { 0, 1.75 } }),
			12,
			CF(x, h - 0.1, 0.2),
			{ BRASS, BRASS, BRASS, CREAM, CREAM, CREAM }
		)
	end
	b:tube(
		Mesh.curve({ V3(3.4, h - 1, d / 2 + 0.6), V3(3.4, h - 3, d / 2 + 0.7), V3(4.4, h - 3.8, d / 2 + 0.7) }, 4),
		0.55,
		9,
		CORAL
	)
	b:lathe(v({ { 0, 0 }, { 0.7, 0 }, { 0.7, 0.7 }, { 0, 0.7 } }), 10, CF(3.4, h - 1.5, d / 2 + 0.62), CREAM)
end

local function plushSeat(b: B, w: number, h: number, d: number, color: Color3, seats: number)
	local trim = color:Lerp(CREAM, 0.3)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:lathe(
				v({ { 0, 0 }, { 0.3, 0 }, { 0.45, 0.9 }, { 0, 0.9 } }),
				9,
				CF(x * (w / 2 - 0.9), 0, z * (d / 2 - 0.9)),
				WOOD
			)
		end
	end
	b:box(V3(w, 2, d), 0.6, CF(0, 1.7, 0), color)
	b:box(V3(w - 1.4, h - 2, 1.8), 0.8, CF(0, h * 0.62, -d / 2 + 1) * ANG(rad(-6), 0, 0), color)
	for _, x in { -1, 1 } do
		b:tube(
			{ V3(x * (w / 2 - 0.7), h * 0.62, -d / 2 + 0.7), V3(x * (w / 2 - 0.7), h * 0.62, d / 2) },
			0.95,
			14,
			color
		)
		b:box(V3(1.6, h * 0.5, d - 0.5), 0.4, CF(x * (w / 2 - 0.7), h * 0.36, 0.1), color)
		sewingButton(b, CF(x * (w / 2 - 0.7), h * 0.62, d / 2 + 0.08), 0.5, trim)
	end
	local sw = (w - 3) / seats
	for i = 0, seats - 1 do
		local x = -w / 2 + 1.5 + sw * (i + 0.5)
		b:box(V3(sw - 0.1, 1.3, d - 2), 0.6, CF(x, 3.1, 0.6), trim)
		sewingButton(b, CF(x, h * 0.72, -d / 2 + 2) * ANG(rad(-6), 0, 0), 0.3, BUTTER)
	end
end

function make.Sofa(b, s)
	plushSeat(b, s.X, s.Y, s.Z, C(112, 84, 176), 3)
	b:blob(V3(2.6, 2.4, 1.1), 2, CF(-3.8, 4.7, 0) * ANG(rad(-20), 0.4, 0.3), BUTTER)
	b:blob(V3(2.4, 2.4, 1.1), 2, CF(3.9, 4.6, 0.1) * ANG(rad(-20), -0.4, 0), CORAL)
end

function make.Armchair(b, s)
	plushSeat(b, s.X, s.Y + 1, s.Z, C(226, 118, 104), 1)
end

function make.Gramophone(b, _)
	b:box(V3(4.6, 0.5, 4.6), 0.2, CF(0, 4.75, 0), WOOD)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:tube({ V3(x * 1.9, 0, z * 1.9), V3(x * 1.7, 4.6, z * 1.7) }, 0.24, 8, WOOD)
		end
	end
	b:box(V3(4, 0.4, 4), 0.1, CF(0, 1.6, 0), WOOD)
	b:box(V3(3.2, 1.2, 3.2), 0.2, CF(0, 5.6, 0), DARKWOOD)
	b:lathe(
		v({ { 0, 0 }, { 1.4, 0 }, { 1.4, 0.12 }, { 0.4, 0.14 }, { 0, 0.14 } }),
		22,
		CF(0, 6.2, 0),
		{ INK, INK, INK, CORAL, CORAL }
	)
	b:tube(Mesh.curve({ V3(1, 6.2, -1), V3(1.2, 7.6, -1.2), V3(0.6, 8.6, -0.8), V3(-0.2, 9, 0.2) }, 5), function(t)
		return 0.16 + t * 0.2
	end, 10, BRASS)
	b:lathe(
		v({
			{ 0.3, 0 },
			{ 0.5, 0.8 },
			{ 1, 1.6 },
			{ 1.9, 2.3 },
			{ 2.7, 2.6 },
			{ 2.6, 2.7 },
			{ 1.7, 2.3 },
			{ 0.8, 1.5 },
			{ 0.3, 0.6 },
		}),
		24,
		CF(-0.2, 9, 0.2) * ANG(rad(58), 0, rad(16)),
		{ BRASS, BRASS, BRASS, BUTTER, BUTTER, CORAL, CORAL, CORAL, INK }
	)
end

function make.TallClock(b, s)
	local h = s.Y
	b:box(V3(5, 2.2, 4), 0.3, CF(0, 1.1, 0), DARKWOOD)
	b:box(V3(3.6, h - 8, 3), 0.2, CF(0, 2 + (h - 8) / 2, 0), WOOD)
	b:box(V3(2.2, h - 10, 0.3), 0.1, CF(0, 2 + (h - 8) / 2, 1.5), INK)
	b:box(V3(5, 5, 4), 0.3, CF(0, h - 4, 0), WOOD)
	b:extrude(
		{ V2(-2.8, 0), V2(2.8, 0), V2(1.6, 1.4), V2(0, 2.2), V2(-1.6, 1.4) },
		4.2,
		0.15,
		CF(0, h - 1.7, 0),
		DARKWOOD
	)
	b:lathe(
		v({ { 0, 0 }, { 2, 0 }, { 1.9, 0.3 }, { 0, 0.3 } }),
		26,
		CF(0, h - 4, 1.95) * ANG(rad(90), 0, 0),
		{ BRASS, BRASS, CREAM, CREAM }
	)
	b:box(V3(0.18, 1.4, 0.1), 0.03, CF(0, h - 3.4, 2.35), INK)
	b:box(V3(1, 0.18, 0.1), 0.03, CF(0.4, h - 4, 2.35), INK)
	b:lathe(v({ { 0, 0 }, { 0.7, 0 }, { 0.6, 0.2 }, { 0, 0.2 } }), 16, CF(0.3, 5, 1.6) * ANG(rad(90), 0, 0), BRASS)
	b:box(V3(0.14, 4, 0.1), 0.03, CF(0.15, 7, 1.7), BRASS)
end

function make.Bookcase(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w, h, 0.5), 0.1, CF(0, h / 2, -d / 2 + 0.25), DARKWOOD)
	for _, x in { -1, 1 } do
		b:box(V3(0.8, h, d), 0.2, CF(x * (w / 2 - 0.4), h / 2, 0), WOOD)
	end
	b:box(V3(w + 1, 1, d + 0.6), 0.3, CF(0, h, 0), WOOD)
	b:box(V3(w + 0.6, 1, d + 0.4), 0.24, CF(0, 0.5, 0), WOOD)
	for i = 0, 3 do
		local y = 1 + i * (h - 1.4) / 4
		if i > 0 then
			b:box(V3(w - 1, 0.5, d - 0.4), 0.12, CF(0, y - 0.25, 0), WOOD)
		end
		if i % 2 == 0 then
			books(b, -w / 2 + 0.9, w * 0.2, y, 0.5, 3.4, i * 7 + 1)
			b:blob(V3(2, 2, 2), 2, CF(w * 0.36, y + 1.2, 0.5), if i == 0 then SKY else BUTTER)
		else
			books(b, -w * 0.16, w / 2 - 0.9, y, 0.5, 3.4, i * 7 + 2)
			b:lathe(
				v({ { 0, 0 }, { 0.7, 0 }, { 1, 1 }, { 0.5, 1.8 }, { 0.7, 2.1 }, { 0, 2.1 } }),
				14,
				CF(-w * 0.34, y, 0.5),
				if i == 1 then CORAL else MINT
			)
		end
	end
	b:extrude(star(5, 1, 0.46), 0.5, 0.12, CF(0, h + 1.3, 0), BUTTER)
end

function make.Desk(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w + 0.4, 0.8, d + 0.3), 0.26, CF(0, h - 0.4, 0), WOOD)
	b:box(V3(w - 1, 0.12, d - 1), 0.04, CF(0, h + 0.04, 0), PINE)
	for _, x in { -1, 1 } do
		b:box(V3(3.4, h - 1, d - 0.6), 0.2, CF(x * (w / 2 - 1.9), (h - 1) / 2, 0), WOOD)
		for i = 0, 2 do
			cupboard(b, x * (w / 2 - 1.9), 3.2, 1.9, d / 2 - 0.3, WOOD, 0.3 + i * 1.95)
		end
	end
	-- banker's lamp
	b:lathe(v({ { 0, 0 }, { 1, 0 }, { 1, 0.2 }, { 0.2, 0.4 }, { 0.16, 3 }, { 0, 3 } }), 16, CF(-3.6, h, -1), BRASS)
	b:tube({ V3(-5.4, h + 3.3, -0.8), V3(-1.8, h + 3.3, -0.8) }, 0.8, 12, MINT)
	b:tube({ V3(-5, h + 2.9, -0.8), V3(-2.2, h + 2.9, -0.8) }, 0.6, 10, C(255, 240, 190))
	-- open book and quill
	for _, x in { -1, 1 } do
		b:box(V3(2, 0.3, 2.8), 0.12, CF(1.2 + x * 1, h + 0.3, 0.8) * ANG(0, 0, rad(-x * 8)), CREAM)
	end
	b:lathe(v({ { 0, 0 }, { 0.6, 0 }, { 0.6, 0.7 }, { 0.3, 0.9 }, { 0, 0.9 } }), 12, CF(4.2, h, -1), INK)
	b:tube({ V3(4.2, h + 0.7, -1), V3(5, h + 3.4, -1.6) }, function(t)
		return 0.05 + math.sin(t * 3) * 0.26
	end, 6, CREAM)
end

function make.BookPile(b, _)
	local rng = Random.new(5)
	local y = 0
	for i = 1, 6 do
		local t = rng:NextNumber(1, 1.6)
		local c = SPINES[(i * 4) % #SPINES + 1]
		local at = CF(rng:NextNumber(-0.4, 0.4), y + t / 2, rng:NextNumber(-0.3, 0.3))
			* ANG(0, rng:NextNumber(-0.35, 0.35), 0)
		local w, d = 5.6 - i * 0.25, 4.6 - i * 0.2
		b:box(V3(w - 0.4, t - 0.36, d - 0.3), 0.06, at * CF(0.1, 0, 0), CREAM)
		b:box(V3(w, 0.22, d), 0.08, at * CF(0, t / 2 - 0.11, 0), c)
		b:box(V3(w, 0.22, d), 0.08, at * CF(0, -t / 2 + 0.11, 0), c)
		b:box(V3(0.3, t, d), 0.12, at * CF(-w / 2 + 0.1, 0, 0), c)
		b:box(V3(0.36, t * 0.4, 0.5), 0.05, at * CF(-w / 2 + 0.1, 0, 0.9), BUTTER)
		y += t
	end
	b:lathe(
		v({ { 0, 0 }, { 0.6, 0 }, { 0.6, 0.2 }, { 0.3, 0.24 }, { 0.3, 1.3 }, { 0, 1.35 } }),
		12,
		CF(0, y, 0),
		{ BRASS, BRASS, BRASS, CREAM, CREAM, CREAM }
	)
end

function make.Workbench(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w + 0.4, 1, d + 0.4), 0.2, CF(0, h - 0.5, 0), WOOD)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:box(V3(1.2, h - 1, 1.2), 0.2, CF(x * (w / 2 - 0.9), (h - 1) / 2, z * (d / 2 - 0.9)), DARKWOOD)
		end
	end
	b:box(V3(w - 1.4, 0.5, d - 1.4), 0.1, CF(0, 1.7, 0), WOOD)
	b:box(V3(w, 8, 0.5), 0.15, CF(0, h + 4, -d / 2 + 0.2), PINE)
	-- tools hung on the board
	for i = 0, 3 do
		local x = -w / 2 + 2 + i * 2
		b:tube({ V3(x, h + 3, -d / 2 + 0.7), V3(x, h + 5.4, -d / 2 + 0.7) }, 0.2, 7, WOOD)
		b:box(
			V3(1.4 - i * 0.2, 0.7, 0.5),
			0.14,
			CF(x, h + 5.7, -d / 2 + 0.7),
			if i % 2 == 0 then CORAL else C(180, 190, 214)
		)
	end
	b:lathe(
		v({ { 0, 0 }, { 1.7, 0 }, { 1.7, 0.4 }, { 1.3, 0.44 }, { 0, 0.44 } }),
		24,
		CF(4.4, h + 4.6, -d / 2 + 0.5) * ANG(rad(90), 0, 0),
		{ BRASS, BRASS, BRASS, CREAM, CREAM }
	)
	-- half-finished toy duck
	b:blob(V3(2.8, 1.8, 2), 2, CF(-3, h + 1, 0.4), BUTTER)
	b:blob(V3(1.4, 1.4, 1.4), 2, CF(-4.2, h + 2.2, 0.4), BUTTER)
	b:blob(V3(0.7, 0.3, 0.7), 1, CF(-5, h + 2.1, 0.4), CORAL)
	for i = 0, 2 do
		b:lathe(
			v({ { 0, 0 }, { 0.6, 0 }, { 0.6, 1.2 }, { 0.4, 1.3 }, { 0, 1.3 } }),
			14,
			CF(2 + i * 1.5, h, 1),
			SPINES[i + 1]
		)
	end
end

function make.ToolShelf(b, s)
	local w, h, d = s.X, s.Y, s.Z
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:box(V3(0.6, h, 0.6), 0.14, CF(x * (w / 2 - 0.3), h / 2, z * (d / 2 - 0.3)), PLUM)
		end
	end
	for i = 0, 3 do
		local y = 0.6 + i * (h - 1) / 3
		b:box(V3(w, 0.5, d), 0.12, CF(0, y, 0), WOOD)
		if i < 3 then
			for k = 0, 4 do
				local x = -w / 2 + 1.7 + k * (w - 3.4) / 4
				local c = SPINES[(i * 5 + k * 2) % #SPINES + 1]
				if (i + k) % 3 == 0 then
					b:box(V3(2, 2.2, 2.4), 0.2, CF(x, y + 1.35, 0) * ANG(0, k * 0.3, 0), c)
				elseif (i + k) % 3 == 1 then
					b:lathe(
						v({
							{ 0, 0 },
							{ 0.9, 0 },
							{ 0.9, 0.3 },
							{ 0.6, 0.4 },
							{ 0.6, 1.8 },
							{ 0.9, 1.9 },
							{ 0.9, 2.2 },
							{ 0, 2.2 },
						}),
						14,
						CF(x, y + 0.25, 0),
						{ WOOD, WOOD, WOOD, c, c, WOOD, WOOD, WOOD }
					)
				else
					b:blob(V3(2, 2, 2), 2, CF(x, y + 1.2, 0), c, Mesh.rough(0.03, 5, k))
				end
			end
		end
	end
end

function make.Trunk(b, s)
	local w, h, d = s.X, s.Y, s.Z
	b:box(V3(w, h * 0.6, d), 0.3, CF(0, h * 0.3, 0), C(196, 110, 84))
	b:tube({ V3(-w / 2, h * 0.6, 0), V3(w / 2, h * 0.6, 0) }, d / 2, 22, C(212, 126, 92))
	for _, x in { -0.36, 0, 0.36 } do
		b:tube({ V3(x * w - 0.45, h * 0.6, 0), V3(x * w + 0.45, h * 0.6, 0) }, d / 2 + 0.16, 22, BRASS)
		b:box(V3(0.9, h * 0.6, 0.3), 0.08, CF(x * w, h * 0.3, d / 2 + 0.06), BRASS)
	end
	b:box(V3(1.6, 1.8, 0.5), 0.2, CF(0, h * 0.58, d / 2 + 0.24), BUTTER)
	b:blob(V3(0.4, 0.6, 0.2), 1, CF(0, h * 0.55, d / 2 + 0.52), INK)
end

function make.Rocket(b, s)
	local h = s.Y
	b:lathe(
		v({ { 0, 1.6 }, { 1.4, 1.6 }, { 2.2, 4 }, { 2.4, 7 }, { 1.8, 10.4 }, { 1.7, 10.6 }, { 0.8, 13 }, { 0, h } }),
		22,
		nil,
		{ INK, CREAM, CREAM, CREAM, CREAM, CORAL, CORAL, CORAL }
	)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + 0.52
		b:extrude(
			{ V2(0, 0), V2(2.2, -3.2), V2(2.4, -1.4), V2(0.6, 2.6), V2(0, 2.6) },
			0.5,
			0.15,
			ANG(0, a, 0) * CF(1.4, 3.4, 0),
			CORAL
		)
	end
	b:lathe(
		v({ { 0, 0 }, { 1.05, 0 }, { 1, 0.4 }, { 0.78, 0.4 }, { 0.7, 0.2 }, { 0, 0.2 } }),
		20,
		CF(0, 7.6, 2.1) * ANG(rad(90), 0, 0),
		{ BRASS, BRASS, BRASS, SKY, SKY, SKY }
	)
	b:lathe(v({ { 2.36, 0 }, { 2.5, 0.1 }, { 2.5, 0.6 }, { 2.36, 0.7 } }), 22, CF(0, 5, 0), MINT)
end

function make.Boiler(b, s)
	local h = s.Y
	b:lathe(
		v({
			{ 0, 0.8 },
			{ 3.6, 0.8 },
			{ 3.8, 1.4 },
			{ 3.8, 9 },
			{ 3.2, 10.8 },
			{ 1.2, 11.6 },
			{ 1.2, h + 8 },
			{ 0, h + 8 },
		}),
		22,
		nil,
		{ INK, INK, C(196, 112, 96), C(196, 112, 96), C(196, 112, 96), INK, INK, INK }
	)
	b:box(V3(3.6, 3, 0.8), 0.3, CF(0, 3.6, 3.6), INK)
	b:box(V3(2.6, 2, 0.6), 0.3, CF(0, 3.6, 3.9), C(255, 168, 84))
	for i = -1, 1 do
		b:box(V3(0.2, 2.2, 0.3), 0.06, CF(i * 0.7, 3.6, 4.2), INK)
	end
	for _, y in { 2, 6.4, 8.6 } do
		b:lathe(v({ { 3.8, 0 }, { 4, 0.1 }, { 4, 0.5 }, { 3.8, 0.6 } }), 22, CF(0, y, 0), BRASS)
	end
	b:lathe(
		v({ { 0, 0 }, { 1, 0 }, { 0.9, 0.3 }, { 0, 0.3 } }),
		18,
		CF(0, 7.4, 3.8) * ANG(rad(90), 0, 0),
		{ BRASS, BRASS, CREAM, CREAM }
	)
end

function make.Pillar(b, s)
	local h = s.Y
	b:box(V3(4.6, 1.6, 4.6), 0.3, CF(0, 0.8, 0), C(150, 128, 176))
	b:lathe(v({ { 1.9, 1.5 }, { 1.6, 3 }, { 1.5, h - 4 }, { 2, h - 2 } }), 14, nil, C(176, 154, 200))
	b:box(V3(4.6, 2, 4.6), 0.3, CF(0, h - 1, 0), C(150, 128, 176))
end

function make.Sacks(b, _)
	for i, p in { { -2.4, 0.6, 1 }, { 2.2, 0.4, 0.92 }, { 0.2, -1.6, 1.1 } } do
		local k = p[3]
		local c = ({ C(214, 172, 118), C(196, 150, 110), C(226, 186, 134) })[i]
		b:blob(V3(4 * k, 4.6 * k, 3.6 * k), 2, CF(p[1], 2 * k, p[2]), c, Mesh.rough(0.05, 3, i))
		b:lathe(v({ { 0.7, 0 }, { 0.5, 0.3 }, { 1, 1 }, { 0.8, 1 }, { 0, 0.4 } }), 12, CF(p[1], 4 * k, p[2]), c)
		b:lathe(v({ { 0.62, 0 }, { 0.72, 0.12 }, { 0.62, 0.24 } }), 12, CF(p[1], 4.16 * k, p[2]), CORAL)
	end
	b:extrude(star(5, 0.8, 0.36), 0.14, 0.03, CF(-2.4, 2, 2.5), BUTTER)
end

local cache: { [string]: MeshPart } = {}
local busy: { [string]: boolean } = {}

function Furniture.has(name: string): boolean
	return make[name] ~= nil or Heirlooms[name] ~= nil
end

function Furniture.get(name: string, size: Vector3): MeshPart?
	local key = name .. math.floor(size.X) .. "_" .. math.floor(size.Z)
	while busy[key] do
		task.wait()
	end
	if cache[key] then
		return cache[key]
	end
	local fn = make[name] or Heirlooms[name]
	if not fn then
		return nil
	end
	busy[key] = true
	Mesh.turn()
	local ok, part = pcall(function(): MeshPart?
		local b = Mesh.new()
		fn(b, size)
		b:shade({ low = 0.66, high = 1.05, under = 0.34, grain = 0.03, tint = C(70, 42, 106) })
		return b:build({ smooth = 42, material = Enum.Material.SmoothPlastic, name = name })
	end)
	busy[key] = nil
	if not ok then
		warn("[Prop Panic] furniture " .. name .. ": " .. tostring(part))
		return nil
	end
	if part then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		cache[key] = part
	end
	return part
end

return Furniture
