--!strict
--!optimize 2
-- Heirlooms: the big pieces that only live in Moonlit Manor (armour, throne, harpsichord...) and in
-- Attic Nook (rocking horse, telescope, radio...). Same rules as Furniture: origin at the bottom
-- centre, front facing +Z, sized to the server's collider of the same name.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Props = require(script.Parent.Props)

local C = Color3.fromRGB
local V2, V3 = Vector2.new, Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local rad = math.rad
type B = Mesh.Builder

local STEEL, DARKSTEEL, SILVER = C(196, 204, 222), C(122, 130, 168), C(240, 240, 246)
local GOLD, WINE, TEAL, EBONY = C(240, 190, 96), C(168, 50, 88), C(46, 120, 128), C(62, 44, 74)
local MARBLE, INK, IVORY = C(214, 212, 236), C(40, 30, 58), C(252, 240, 216)
local HONEY, OAK, DUST, ROSE = C(214, 148, 84), C(158, 98, 64), C(232, 206, 170), C(226, 132, 138)
local LEAF, SKYB, STRAW, TAN = C(116, 158, 112), C(110, 156, 190), C(246, 214, 142), C(190, 124, 78)

local WHITE = Color3.new(1, 1, 1)

local star = Props.star

local function v(list: { { number } }): { Vector2 }
	local out = {}
	for i, p in list do
		out[i] = V2(p[1], p[2])
	end
	return out
end

local function disc(n: number, r: number): { Vector2 }
	local out = {}
	for i = 1, n do
		local a = i / n * math.pi * 2
		out[i] = V2(math.cos(a) * r, math.sin(a) * r)
	end
	return out
end

-- outlines are drawn clockwise here where that reads better; the builder wants them the other way round
local function flip(list: { Vector2 }): { Vector2 }
	local out = {}
	for i = #list, 1, -1 do
		table.insert(out, list[i])
	end
	return out
end

local SHIELD =
	v({ { 0, -2 }, { 1.2, -1 }, { 1.7, 0.3 }, { 1.7, 1.7 }, { 0, 2 }, { -1.7, 1.7 }, { -1.7, 0.3 }, { -1.2, -1 } })

local function candle(b: B, at: Vector3, h: number)
	b:lathe(v({ { 0, 0 }, { 0.7, 0.1 }, { 0.8, 0.45 }, { 0, 0.45 } }), 10, CF(at), GOLD)
	b:lathe(v({ { 0.34, 0.4 }, { 0.32, h }, { 0, h - 0.06 } }), 10, CF(at), IVORY)
end

local make: { [string]: (b: B, s: Vector3) -> () } = {}

-- ------------------------------------------------------------ Moonlit Manor
function make.Armour(b, _)
	b:box(V3(6, 1, 5.4), 0.25, CF(0, 0.5, 0), EBONY)
	b:box(V3(5.2, 0.6, 4.6), 0.2, CF(0, 1.2, 0), WINE)
	for _, s in { -1, 1 } do
		b:box(V3(1.3, 0.9, 2.3), 0.35, CF(s * 0.95, 1.9, 0.4), STEEL)
		b:lathe(
			v({ { 0.5, 0 }, { 0.72, 1.2 }, { 0.5, 2.1 }, { 0.8, 2.5 }, { 0.62, 2.9 }, { 0.85, 4.4 } }),
			12,
			CF(s * 0.95, 2.1, 0),
			STEEL
		)
		b:blob(V3(1.4, 1.1, 1.3), 1, CF(s * 0.95, 4.5, 0.25), GOLD)
		-- arms bent forward to the sword
		b:blob(V3(2.5, 1.9, 2.4), 2, CF(s * 2.1, 10.5, 0), SILVER)
		b:tube({ V3(s * 2.3, 10.2, 0), V3(s * 2.5, 8.3, 0.3), V3(s * 0.7, 7.3, 1.9) }, 0.55, 10, STEEL)
		b:blob(V3(1.3, 1.3, 1.3), 1, CF(s * 2.5, 8.3, 0.3), GOLD)
		b:blob(V3(1.2, 1.1, 1.2), 1, CF(s * 0.5, 7.3, 2), DARKSTEEL)
	end
	b:lathe(v({ { 2.3, 5.8 }, { 1.9, 6.8 }, { 1.4, 7.6 }, { 0, 7.7 } }), 16, nil, { DARKSTEEL, STEEL, STEEL, STEEL })
	b:lathe(v({ { 1.35, 7.4 }, { 1.9, 8.8 }, { 2, 10 }, { 1.5, 11 }, { 0.8, 11.3 }, { 0, 11.3 } }), 16, nil, SILVER)
	b:lathe(v({ { 1.45, 7.3 }, { 1.6, 7.4 }, { 1.6, 7.8 }, { 1.45, 7.9 } }), 16, nil, GOLD)
	b:extrude(star(5, 0.8, 0.36), 0.3, 0.08, CF(0, 9.6, 1.95), GOLD)
	-- helmet with a visor slit and a plume
	b:lathe(
		v({ { 0.9, 11.1 }, { 1.35, 11.7 }, { 1.4, 12.8 }, { 1.1, 13.7 }, { 0.4, 14.2 }, { 0, 14.3 } }),
		16,
		nil,
		STEEL
	)
	b:box(V3(2.1, 0.42, 0.7), 0.1, CF(0, 12.7, 1.15), INK)
	b:box(V3(0.3, 2, 0.5), 0.1, CF(0, 12.4, 1.4), GOLD)
	b:tube(Mesh.curve({ V3(0, 13.9, 0.4), V3(0, 15.6, -0.1), V3(0, 15.2, -1.7), V3(0, 13.2, -2.3) }, 5), function(t)
		return 0.35 + math.sin(t * math.pi) * 0.5
	end, 8, WINE)
	-- the sword he leans on
	b:box(V3(0.55, 5.2, 0.24), 0.1, CF(0, 4.3, 2.1), SILVER)
	b:box(V3(2.3, 0.4, 0.5), 0.12, CF(0, 6.9, 2.1), GOLD)
	b:blob(V3(0.7, 0.7, 0.7), 1, CF(0, 8.3, 2.1), GOLD)
end

function make.Throne(b, s)
	local w = s.X
	b:box(V3(w, 1.2, 8), 0.3, CF(0, 0.6, 0), EBONY)
	b:box(V3(w - 1.6, 0.8, 6.8), 0.25, CF(0, 1.5, 0), WINE)
	b:box(V3(6.4, 2.8, 5), 0.4, CF(0, 3.3, -0.4), GOLD)
	b:box(V3(5.8, 1.3, 5), 0.6, CF(0, 5, -0.2), WINE)
	b:extrude(
		v({
			{ -3.4, 0 },
			{ 3.4, 0 },
			{ 3.5, 7.4 },
			{ 2.4, 8.8 },
			{ 1.1, 9 },
			{ 0, 10.6 },
			{ -1.1, 9 },
			{ -2.4, 8.8 },
			{ -3.5, 7.4 },
		}),
		1.1,
		0.3,
		CF(0, 4.6, -2.8),
		GOLD
	)
	b:extrude(
		v({ { -2.6, 0 }, { 2.6, 0 }, { 2.7, 6.6 }, { 1.4, 7.8 }, { 0, 8.2 }, { -1.4, 7.8 }, { -2.7, 6.6 } }),
		1,
		0.4,
		CF(0, 5.2, -2.4),
		WINE
	)
	for _, x in { -1, 0, 1 } do
		for y = 0, 2 do
			b:blob(V3(0.4, 0.4, 0.3), 1, CF(x * 1.4 + (y % 2) * 0.35, 7.2 + y * 1.7, -1.86), GOLD)
		end
	end
	for _, x in { -1, 1 } do
		b:box(V3(1.2, 1, 5.2), 0.35, CF(x * 3.4, 7.2, -0.3), GOLD)
		b:lathe(v({ { 0.6, 2 }, { 0.75, 2.8 }, { 0.4, 4.4 }, { 0.7, 6.8 } }), 10, CF(x * 3.4, 0, 1.9), GOLD)
		b:blob(V3(1.6, 1.6, 1.6), 2, CF(x * 3.4, 7.4, 2.3), SILVER)
		b:blob(V3(1.4, 1.4, 1.4), 2, CF(x * 3.4, 13, -2.8), SILVER)
	end
	b:extrude(star(5, 1.2, 0.55), 0.6, 0.15, CF(0, 15.4, -2.4), SILVER)
end

function make.Harpsichord(b, s)
	local w = s.X
	local case = flip(v({
		{ -w / 2, 3.6 },
		{ w / 2, 3.6 },
		{ w / 2, 1.6 },
		{ w * 0.2, 0 },
		{ -w * 0.1, -2.6 },
		{ -w * 0.32, -4 },
		{ -w / 2, -4 },
	}))
	-- the wing-shaped case lies flat: extrude along Y
	b:extrude(case, 2.4, 0.2, CF(0, 6, 0) * ANG(rad(90), 0, 0), TEAL)
	b:extrude(case, 0.3, 0.1, CF(0, 7.2, 0) * ANG(rad(90), 0, 0), C(246, 204, 132))
	b:box(V3(w - 1, 0.5, 2.2), 0.12, CF(0, 5.6, 4.2), TEAL)
	b:box(V3(w - 2, 0.4, 1.7), 0.08, CF(0, 6, 4.2), IVORY)
	for i = 0, 15 do
		if i % 7 ~= 2 and i % 7 ~= 6 then
			b:box(V3(0.34, 0.36, 1), 0.06, CF(-w / 2 + 1.7 + i * (w - 3) / 15, 6.35, 3.9), INK)
		end
	end
	-- the lid, propped open, painted inside like a night sky
	local lid = CF(-w / 2, 7.4, 0) * ANG(0, 0, rad(38)) * CF(w / 2, 0, 0) * ANG(rad(90), 0, 0)
	b:extrude(case, 0.45, 0.12, lid, TEAL)
	b:extrude(star(5, 1.1, 0.5), 0.2, 0.05, lid * CF(-1.5, 0.6, 0.3), GOLD)
	b:extrude(star(5, 0.6, 0.28), 0.2, 0.05, lid * CF(2, 1.9, 0.3), GOLD)
	b:extrude(star(5, 0.5, 0.24), 0.2, 0.05, lid * CF(-4.2, -1.6, 0.3), GOLD)
	b:tube({ V3(1, 7.3, 0.6), V3(-0.3, 12.4, 0.6) }, 0.16, 6, GOLD)
	b:box(V3(5, 3, 0.3), 0.1, CF(1, 9, 1.9) * ANG(rad(-14), 0, 0), GOLD)
	b:box(V3(3.8, 2.4, 0.2), 0.05, CF(1, 9.1, 2.15) * ANG(rad(-14), 0, 0), IVORY)
	for _, p in { { -w / 2 + 1, 3 }, { w / 2 - 1, 3 }, { -w / 2 + 1.4, -3.2 } } do
		b:lathe(
			v({ { 0.3, 0 }, { 0.65, 0.5 }, { 0.35, 1.2 }, { 0.8, 3.6 }, { 0.5, 4.2 }, { 0.8, 5 } }),
			10,
			CF(p[1], 0, p[2]),
			GOLD
		)
	end
end

function make.CandleTree(b, _)
	b:lathe(
		v({
			{ 0, 0 },
			{ 1.9, 0 },
			{ 1.9, 0.5 },
			{ 0.7, 1.2 },
			{ 0.4, 2 },
			{ 0.75, 2.6 },
			{ 0.3, 3.4 },
			{ 0.3, 8 },
			{ 0.7, 8.5 },
			{ 0.3, 9 },
			{ 0.3, 10 },
		}),
		14,
		nil,
		GOLD
	)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.4
		local d = V3(math.cos(a), 0, math.sin(a))
		b:tube(
			Mesh.curve({ V3(0, 7, 0), d * 1.3 + V3(0, 6.2, 0), d * 2.1 + V3(0, 7.4, 0), d * 1.9 + V3(0, 8.4, 0) }, 4),
			0.2,
			6,
			GOLD
		)
		candle(b, d * 1.9 + V3(0, 8.4, 0), 1.6 + (i % 2) * 0.5)
	end
	candle(b, V3(0, 9.9, 0), 2)
end

function make.TreeFlames(b, _)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.4
		b:blob(V3(0.42, 0.95, 0.42), 1, CF(math.cos(a) * 1.9, 10.45 + (i % 2) * 0.5, math.sin(a) * 1.9), WHITE)
	end
	b:blob(V3(0.42, 0.95, 0.42), 1, CF(0, 12.35, 0), WHITE)
end

function make.Statue(b, _)
	b:box(V3(5.6, 1, 5.6), 0.25, CF(0, 0.5, 0), C(124, 122, 168))
	b:lathe(v({ { 2.3, 1 }, { 1.8, 1.8 }, { 1.7, 5 }, { 2.3, 5.8 }, { 0, 5.8 } }), 14, nil, C(150, 148, 194))
	b:box(V3(5, 0.7, 5), 0.2, CF(0, 6, 0), C(124, 122, 168))
	b:extrude(star(5, 0.9, 0.42), 0.3, 0.08, CF(0, 3.6, 1.85), GOLD)
	-- a stern great-uncle in marble
	b:lathe(v({ { 0.8, 6.3 }, { 1, 6.9 }, { 0.6, 7.2 }, { 0.9, 7.6 } }), 14, nil, MARBLE)
	b:blob(V3(4.8, 2.8, 2.6), 2, CF(0, 8.4, 0), MARBLE)
	b:lathe(v({ { 0.95, 8.8 }, { 0.75, 9.9 }, { 0.8, 10.4 } }), 12, nil, MARBLE)
	b:blob(V3(2.5, 3.1, 2.7), 2, CF(0, 11.5, 0.1), MARBLE)
	b:blob(V3(0.6, 1, 0.8), 1, CF(0, 11.3, 1.45), MARBLE)
	for _, s in { -1, 1 } do
		b:blob(V3(1.7, 0.75, 0.7), 1, CF(s * 0.65, 10.55, 1.35) * ANG(0, 0, rad(-s * 20)), SILVER)
		b:blob(V3(0.9, 0.35, 0.4), 1, CF(s * 0.6, 12.2, 1.2) * ANG(0, 0, rad(s * 16)), SILVER)
		b:blob(V3(0.42, 0.42, 0.3), 1, CF(s * 0.55, 11.8, 1.22), INK)
		b:blob(V3(1.1, 2, 1.7), 1, CF(s * 1.3, 11.8, -0.3), SILVER)
	end
	b:blob(V3(2.6, 1.2, 2.6), 2, CF(0, 12.8, -0.3), SILVER)
	b:tube({ V3(-1.6, 9.2, 0.9), V3(0.2, 8, 1.4), V3(1.7, 7.5, 1) }, 0.25, 6, WINE)
end

function make.ShieldRack(b, s)
	local w, h = s.X, s.Y
	b:box(V3(w, 1, 3), 0.25, CF(0, 0.5, 0), EBONY)
	b:box(V3(w - 0.6, h - 1, 0.8), 0.2, CF(0, h / 2 + 0.4, -1), C(84, 60, 92))
	b:box(V3(w + 0.4, 0.9, 1.8), 0.25, CF(0, h - 0.2, -0.7), EBONY)
	for i, c in { WINE, TEAL, GOLD } do
		local at = CF((i - 2) * 4.1, 8.6, -0.3)
		for _, r in { -34, 34 } do
			b:box(V3(0.3, 7.4, 0.2), 0.08, at * CF(0, 0, -0.1) * ANG(0, 0, rad(r)), SILVER)
			b:box(V3(1.3, 0.3, 0.3), 0.08, at * CF(0, 0, -0.1) * ANG(0, 0, rad(r)) * CF(0, -2.7, 0), GOLD)
		end
		b:extrude(SHIELD, 0.6, 0.2, at * CF(0, 0, 0.3), SILVER)
		b:extrude(SHIELD, 0.5, 0.2, at * CF(0, 0, 0.5) * CF(0, 0, 0), c)
		b:extrude(
			star(if i == 2 then 4 else 5, 0.9, 0.4),
			0.3,
			0.08,
			at * CF(0, 0.2, 0.85),
			if i == 3 then WINE else IVORY
		)
	end
	for i = -2, 2 do -- lances leaning in the stand
		b:tube({ V3(i * 2.4, 1, 0.8), V3(i * 2.4 + 0.3, 5.2, -0.2) }, 0.22, 6, if i % 2 == 0 then HONEY else WINE)
		b:blob(V3(0.6, 1.4, 0.4), 1, CF(i * 2.4 + 0.3, 5.7, -0.2), SILVER)
	end
end

function make.Cask(b, s)
	local w = s.X
	for _, x in { -1, 1 } do
		b:box(V3(1.4, 2.6, 7), 0.3, CF(x * w * 0.28, 1.3, 0), EBONY)
	end
	local at = CF(-w / 2 + 0.6, 6.2, 0) * ANG(0, 0, rad(-90))
	local len = w - 1.2
	b:lathe(v({ { 3.6, 0 }, { 4.4, len * 0.25 }, { 4.7, len / 2 }, { 4.4, len * 0.75 }, { 3.6, len } }), 22, at, OAK)
	for _, k in { 0.06, 0.28, 0.72, 0.94 } do
		local r = 3.75 + (1 - math.abs(k - 0.5) * 2) * 1.05
		b:lathe(
			v({ { r, 0 }, { r + 0.16, 0.05 }, { r + 0.16, 0.6 }, { r, 0.65 } }),
			22,
			at * CF(0, k * len - 0.3, 0),
			DARKSTEEL
		)
	end
	b:lathe(
		v({ { 0, 0 }, { 0.5, 0 }, { 0.4, 1.4 }, { 0.6, 1.5 }, { 0, 1.7 } }),
		10,
		CF(0, 3.4, 4.2) * ANG(rad(90), 0, 0),
		GOLD
	)
	b:extrude(star(5, 1.3, 0.6), 0.3, 0.08, CF(0, 7, 4.72), WINE)
	b:box(V3(2.4, 1.6, 2), 0.3, CF(0, 0.8, 4), DARKSTEEL)
end

function make.Coffer(b, s)
	local w, d = s.X, s.Z
	b:box(V3(w, 3.8, d), 0.3, CF(0, 2.1, 0), C(110, 62, 84))
	for _, x in { -w * 0.36, 0, w * 0.36 } do
		b:box(V3(0.9, 4, d + 0.3), 0.15, CF(x, 2.1, 0), GOLD)
	end
	b:blob(V3(w - 1.2, 2.6, d - 1), 3, CF(0, 3.8, 0), C(255, 206, 104), Mesh.rough(0.09, 7, 4))
	b:blob(V3(1.2, 1.2, 1.2), 1, CF(2.2, 5, 1), WINE)
	b:blob(V3(1, 1, 1), 1, CF(-2.4, 4.9, 1.3), TEAL)
	b:blob(V3(0.9, 0.9, 0.9), 1, CF(0.2, 5.2, 1.5), SILVER)
	-- lid thrown back against the wall
	local lid = CF(0, 4, -d / 2) * ANG(rad(-22), 0, 0)
	b:box(V3(w, 4.4, 1.2), 0.5, lid * CF(0, 2.2, 0), C(130, 74, 96))
	for _, x in { -w * 0.36, w * 0.36 } do
		b:box(V3(0.9, 4.5, 1.4), 0.2, lid * CF(x, 2.2, 0), GOLD)
	end
end

-- ------------------------------------------------------------ Attic Nook
function make.RockingHorse(b, s)
	local l = s.Z
	for _, x in { -1, 1 } do
		local path = {}
		for i = 0, 12 do
			local k = i / 12 * 2 - 1
			path[i + 1] = V3(x * 2, 0.45 + k * k * 1.7, k * l / 2)
		end
		b:tube(path, 0.4, 8, ROSE)
		for _, z in { -1, 1 } do
			b:tube({ V3(x * 1.1, 5, z * 2.3), V3(x * 1.5, 3, z * 2.7), V3(x * 2, 1, z * 3) }, 0.5, 8, IVORY)
			b:blob(V3(1.3, 0.9, 1.5), 1, CF(x * 2, 1.3, z * 3.05), TAN)
		end
	end
	for _, z in { -3.4, 3.4 } do
		b:box(V3(4.4, 0.4, 0.8), 0.15, CF(0, 1.1, z), HONEY)
	end
	b:blob(V3(3.4, 3.4, 7), 3, CF(0, 5.6, 0), IVORY)
	b:tube(Mesh.curve({ V3(0, 6, 2.2), V3(0, 8, 3.4), V3(0, 9.4, 4) }, 5), function(t)
		return 1.25 - t * 0.35
	end, 12, IVORY)
	b:blob(V3(1.9, 2, 3.4), 2, CF(0, 9.2, 4.9) * ANG(rad(24), 0, 0), IVORY)
	b:blob(V3(1.6, 1.3, 1.2), 1, CF(0, 8.6, 6.1), ROSE)
	for _, x in { -1, 1 } do
		b:blob(V3(0.3, 0.55, 0.5), 1, CF(x * 0.88, 9.6, 5), INK)
		b:lathe(v({ { 0.4, 0 }, { 0.2, 0.8 }, { 0, 1.1 } }), 8, CF(x * 0.55, 10, 3.9), TAN)
		b:blob(V3(0.2, 1, 1), 1, CF(x * 1.7, 5.4, 1.6), STRAW)
	end
	for i = 0, 6 do
		local k = i / 6
		b:blob(V3(0.8, 1.7, 1.5), 1, CF(0, 10.3 - k * 3.6, 3.3 - k * 2.3), TAN)
	end
	b:tube(Mesh.curve({ V3(0, 6.4, -3.2), V3(0, 7.2, -4.6), V3(0, 5.4, -5.4), V3(0, 3.4, -5.1) }, 5), function(t)
		return 0.35 + math.sin(t * math.pi) * 0.5
	end, 8, TAN)
	b:blob(V3(3.7, 1.1, 2.8), 2, CF(0, 7.1, -0.2), LEAF)
	b:lathe(
		v({ { 1.72, -0.3 }, { 1.86, -0.3 }, { 1.86, 0.3 }, { 1.72, 0.3 } }),
		18,
		CF(0, 5.6, -0.2) * ANG(rad(90), 0, 0),
		LEAF
	)
end

local function case(b: B, at: CFrame, size: Vector3, color: Color3, strap: Color3)
	b:box(size, 0.45, at, color)
	for _, x in { -0.3, 0.3 } do
		b:box(V3(0.7, size.Y + 0.24, size.Z + 0.24), 0.14, at * CF(x * size.X, 0, 0), strap)
		b:box(V3(0.95, 0.9, 0.3), 0.1, at * CF(x * size.X, size.Y * 0.1, size.Z / 2 + 0.2), STRAW)
	end
	b:box(V3(size.X + 0.12, 0.22, size.Z + 0.12), 0.06, at * CF(0, size.Y * 0.16, 0), strap)
end

function make.TravelTrunk(b, s)
	local w, d = s.X, s.Z
	case(b, CF(0, 2.3, 0), V3(w, 4.6, d), C(96, 128, 126), TAN)
	case(b, CF(-0.7, 6.1, 0) * ANG(0, rad(9), 0), V3(w * 0.76, 3, d * 0.76), C(190, 98, 80), STRAW)
	b:tube(Mesh.curve({ V3(-1.8, 7.6, 0), V3(-0.7, 8.5, 0), V3(0.4, 7.6, 0) }, 5), 0.2, 6, STRAW)
	-- stickers from far away
	b:extrude(disc(16, 1), 0.12, 0.03, CF(0, 2.6, d / 2 + 0.05), STRAW)
	b:extrude(star(5, 0.7, 0.32), 0.12, 0.03, CF(0, 2.6, d / 2 + 0.14), ROSE)
	b:box(V3(1.7, 1.1, 0.12), 0.04, CF(-w * 0.42, 1.5, d / 2 + 0.05) * ANG(0, 0, 0.2), IVORY)
	b:box(V3(1.5, 1.2, 0.12), 0.04, CF(w * 0.42, 1.4, d / 2 + 0.05) * ANG(0, 0, -0.16), SKYB)
end

function make.DressForm(b, _)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + 0.5
		local d = V3(math.cos(a), 0, math.sin(a))
		b:tube(Mesh.curve({ V3(0, 2.6, 0), d * 1.2 + V3(0, 1.7, 0), d * 2.2 + V3(0, 0.3, 0) }, 4), 0.28, 6, OAK)
	end
	b:tube({ V3(0, 2, 0), V3(0, 6.4, 0) }, 0.3, 8, OAK)
	-- a half-sewn party dress
	b:lathe(
		v({
			{ 3, 3.6 },
			{ 2.9, 3.9 },
			{ 2.4, 5.4 },
			{ 1.75, 7 },
			{ 1.2, 8.2 },
			{ 1.45, 9.4 },
			{ 1.75, 10.4 },
			{ 1.5, 11.4 },
			{ 0.7, 11.9 },
			{ 0.55, 12.6 },
			{ 0, 12.7 },
		}),
		22,
		nil,
		{ IVORY, C(204, 92, 104), ROSE, ROSE, C(204, 92, 104), ROSE, ROSE, DUST, DUST, DUST, DUST }
	)
	b:lathe(v({ { 1.2, 0 }, { 1.4, 0.05 }, { 1.4, 0.6 }, { 1.2, 0.65 } }), 18, CF(0, 7.9, 0), STRAW)
	b:blob(V3(1.5, 1, 0.7), 1, CF(0.9, 8.2, 1.2) * ANG(0, 0, 0.5), STRAW)
	b:blob(V3(1.5, 1, 0.7), 1, CF(-0.5, 8.2, 1.4) * ANG(0, 0, -0.5), STRAW)
	b:lathe(v({ { 0, 0 }, { 0.6, 0 }, { 0.3, 0.5 }, { 0.5, 1 }, { 0, 1.5 } }), 10, CF(0, 12.6, 0), OAK)
	-- the tape measure round the neck
	b:tube(
		Mesh.curve({
			V3(1.3, 8.6, 1.4),
			V3(1.2, 10.6, 1.5),
			V3(0.8, 12, 0.3),
			V3(-0.8, 12, 0.3),
			V3(-1.2, 10.4, 1.5),
			V3(-1.1, 7.2, 1.7),
		}, 5),
		0.16,
		5,
		C(255, 226, 110)
	)
end

function make.Telescope(b, _)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + 0.5
		local d = V3(math.cos(a), 0, math.sin(a))
		b:tube({ V3(0, 7.4, 0), d * 3.4 + V3(0, 0.3, 0) }, 0.32, 8, OAK)
		b:blob(V3(0.9, 0.7, 0.9), 1, CF(d * 3.4 + V3(0, 0.35, 0)), GOLD)
		b:tube({ d * 1.7 + V3(0, 3.8, 0), V3(0, 3.3, 0) }, 0.14, 6, GOLD)
	end
	b:blob(V3(1.7, 1.7, 1.7), 2, CF(0, 7.8, 0), GOLD)
	local at = CF(0, 8.8, 0) * ANG(rad(52), 0, 0)
	b:lathe(
		v({
			{ 0, -4.9 },
			{ 0.55, -4.9 },
			{ 0.6, -3.4 },
			{ 0.8, -3.3 },
			{ 0.8, -0.8 },
			{ 1.05, -0.7 },
			{ 1.05, 2.6 },
			{ 1.3, 2.7 },
			{ 1.45, 4.8 },
			{ 1.2, 4.8 },
			{ 1.1, 4.3 },
			{ 0, 4.3 },
		}),
		18,
		at,
		{ INK, INK, GOLD, GOLD, TEAL, GOLD, TEAL, GOLD, GOLD, GOLD, SKYB, SKYB }
	)
	b:tube({ (at * CF(0, -2.8, -1)).Position, (at * CF(0, 0.6, -1.4)).Position }, 0.24, 8, GOLD)
end

function make.Birdcage(b, _)
	b:lathe(v({ { 0, 0 }, { 2.1, 0 }, { 2, 0.5 }, { 0.5, 1 }, { 0.35, 4.4 }, { 0, 4.4 } }), 16, nil, OAK)
	b:lathe(
		v({ { 0, 4.4 }, { 2.9, 4.4 }, { 3, 4.7 }, { 3, 5.5 }, { 0, 5.4 } }),
		22,
		nil,
		{ STRAW, STRAW, STRAW, STRAW, HONEY }
	)
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		local d = V3(math.cos(a), 0, math.sin(a))
		b:tube(
			Mesh.curve({ d * 2.8 + V3(0, 5.4, 0), d * 2.8 + V3(0, 9.4, 0), d * 2 + V3(0, 11.6, 0), V3(0, 12.8, 0) }, 3),
			0.11,
			5,
			STRAW
		)
	end
	b:lathe(v({ { 2.72, 0 }, { 2.95, 0 }, { 2.95, 0.3 }, { 2.72, 0.3 } }), 22, CF(0, 9.2, 0), STRAW)
	b:blob(V3(0.9, 0.9, 0.9), 1, CF(0, 13, 0), STRAW)
	b:tube({ V3(-1.7, 7.6, 0), V3(1.7, 7.6, 0) }, 0.14, 6, OAK)
	-- the tin canary nobody wound for years
	b:blob(V3(1.4, 1.6, 2), 2, CF(0.2, 8.5, 0), C(255, 206, 84))
	b:blob(V3(1.1, 1.1, 1.1), 2, CF(0.2, 9.5, 0.6), C(255, 206, 84))
	b:lathe(v({ { 0.26, 0 }, { 0, 0.55 } }), 8, CF(0.2, 9.5, 1.1) * ANG(rad(90), 0, 0), C(240, 122, 80))
	for _, x in { -1, 1 } do
		b:blob(V3(0.2, 0.3, 0.2), 1, CF(0.2 + x * 0.42, 9.7, 0.9), INK)
	end
	b:box(V3(0.5, 0.2, 1.5), 0.08, CF(0.2, 8.3, -1.3) * ANG(rad(24), 0, 0), HONEY)
end

function make.OldRadio(b, s)
	local w, d = s.X, s.Z
	b:box(V3(w, 0.8, d), 0.2, CF(0, 0.4, 0), OAK)
	local arch = { V2(w / 2 - 0.5, 0), V2(w / 2 - 0.5, 4.4) }
	for i = 1, 9 do
		local a = i / 10 * math.pi
		table.insert(arch, V2(math.cos(a) * (w / 2 - 0.5), 4.4 + math.sin(a) * 4))
	end
	table.insert(arch, V2(-w / 2 + 0.5, 4.4))
	table.insert(arch, V2(-w / 2 + 0.5, 0))
	b:extrude(arch, d - 0.6, 0.4, CF(0, 0.7, 0), HONEY)
	local z = d / 2 - 0.25
	b:extrude(disc(20, 2.5), 0.3, 0.1, CF(0, 6.1, z), STRAW)
	b:extrude(disc(20, 2.2), 0.3, 0.1, CF(0, 6.1, z + 0.08), C(120, 70, 66))
	for i = -2, 2 do
		b:box(V3(0.26, math.sqrt(4.6 - i * i) * 2, 0.3), 0.08, CF(i * 0.85, 6.1, z + 0.22), STRAW)
	end
	b:box(V3(5.6, 1.3, 0.4), 0.15, CF(0, 2.7, z + 0.05), STRAW)
	b:box(V3(5, 0.9, 0.4), 0.1, CF(0, 2.7, z + 0.14), C(255, 222, 128))
	b:box(V3(0.14, 0.9, 0.3), 0.03, CF(0.9, 2.7, z + 0.28), C(214, 66, 66))
	for _, x in { -1, 1 } do
		b:lathe(
			v({ { 0.62, 0 }, { 0.55, 0.5 }, { 0, 0.55 } }),
			12,
			CF(x * 2.5, 1.5, z + 0.1) * ANG(rad(90), 0, 0),
			IVORY
		)
	end
end

function make.HatBoxes(b, _)
	local y = 0
	for i, p in { { 3.2, 3.4, SKYB, IVORY }, { 2.7, 2.8, ROSE, STRAW }, { 2.1, 2.4, STRAW, C(204, 92, 104) } } do
		local r, h = p[1] :: number, p[2] :: number
		local body, lid = p[3] :: Color3, p[4] :: Color3
		local at = CF((i - 2) * 0.35, y, (i % 2) * 0.3)
		b:lathe(v({ { 0, 0 }, { r - 0.15, 0 }, { r - 0.1, h * 0.7 }, { 0, h * 0.7 } }), 22, at, body)
		b:lathe(
			v({ { r - 0.1, h * 0.66 }, { r + 0.1, h * 0.68 }, { r + 0.1, h - 0.1 }, { r - 0.1, h }, { 0, h } }),
			22,
			at,
			lid
		)
		b:box(V3(0.5, h * 0.7, r * 2), 0.08, at * CF(0, h * 0.35, 0), lid)
		y += h
	end
	b:blob(V3(4.2, 0.5, 4.2), 2, CF(0.3, y + 0.15, 0), HONEY)
	b:blob(V3(2.3, 2, 2.3), 2, CF(0.3, y + 0.7, 0), HONEY)
	b:lathe(v({ { 1.1, 0 }, { 1.25, 0 }, { 1.2, 0.4 }, { 1.05, 0.4 } }), 16, CF(0.3, y + 0.4, 0), WINE)
end

function make.SewingTable(b, s)
	local w, d = s.X, s.Z
	b:box(V3(w, 0.8, d), 0.25, CF(0, 6, 0), HONEY)
	b:box(V3(w - 1.4, 1.2, d - 1), 0.2, CF(0, 5.1, 0), OAK)
	for _, x in { -1, 1 } do
		b:tube(
			Mesh.curve({ V3(x * (w / 2 - 1), 5, 0), V3(x * (w / 2 - 2.2), 2.8, 0), V3(x * (w / 2 - 0.9), 0.4, 0) }, 5),
			0.34,
			8,
			INK
		)
		b:box(V3(0.8, 0.5, d), 0.18, CF(x * (w / 2 - 0.9), 0.3, 0), INK)
	end
	b:lathe(
		v({ { 1.7, 0 }, { 2, 0.05 }, { 2, 0.4 }, { 1.7, 0.45 } }),
		20,
		CF(w * 0.2, 2.6, 0.2) * ANG(rad(90), 0, 0),
		GOLD
	)
	b:box(V3(4, 0.3, 2), 0.1, CF(-0.4, 0.8, 0.4) * ANG(rad(12), 0, 0), INK)
	-- the machine: a black swan-neck with gold flowers
	b:box(V3(6, 0.5, 2.4), 0.2, CF(0, 6.6, 0), INK)
	b:tube(Mesh.curve({ V3(2.2, 6.7, 0), V3(2.2, 9, 0), V3(1, 9.8, 0), V3(-1.8, 9.6, 0) }, 6), 0.75, 12, INK)
	b:box(V3(1.2, 2.4, 1.3), 0.3, CF(-2, 8.7, 0), INK)
	b:tube({ V3(-2, 7.6, 0), V3(-2, 6.8, 0) }, 0.12, 6, SILVER)
	b:lathe(v({ { 0, 0 }, { 1.2, 0 }, { 1.2, 0.4 }, { 0, 0.5 } }), 16, CF(3, 9, 0) * ANG(0, 0, rad(-90)), GOLD)
	b:extrude(star(5, 0.4, 0.18), 0.2, 0.05, CF(-0.2, 9.7, 0.75), GOLD)
	b:lathe(
		v({ { 0.5, 0 }, { 0.5, 0.15 }, { 0.3, 0.2 }, { 0.3, 0.8 }, { 0.5, 0.85 }, { 0.5, 1 }, { 0, 1 } }),
		10,
		CF(0.6, 10.4, 0),
		C(204, 92, 104)
	)
	b:sheet(5, 3.4, 10, 8, function(x, z)
		return 6.55 - math.max(0, z - 1) * 1.3 + math.sin(x * 2) * 0.08,
			if math.floor(x + 20) % 2 == 0 then ROSE else IVORY
	end, CF(-3, 0, 1.5), true)
end

-- ------------------------------------------------------------ Lamps: origin at the hook
function make.Chandelier(b, _)
	b:tube({ V3(0, 0, 0), V3(0, -3, 0) }, 0.16, 6, GOLD)
	b:lathe(v({ { 0, -6.6 }, { 0.4, -6 }, { 1.1, -5 }, { 0.3, -3.9 }, { 0.8, -3.2 }, { 0.2, -2.6 } }), 14, nil, GOLD)
	b:lathe(v({ { 4.3, -5.2 }, { 4.6, -5.2 }, { 4.6, -4.8 }, { 4.3, -4.8 }, { 4.3, -5.2 } }), 28, nil, GOLD)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local d = V3(math.cos(a), 0, math.sin(a))
		b:tube(Mesh.curve({ V3(0, -4.6, 0), d * 2 + V3(0, -5.9, 0), d * 4.4 + V3(0, -5, 0) }, 4), 0.17, 6, GOLD)
		b:lathe(v({ { 0, 0 }, { 0.7, 0.1 }, { 0.8, 0.45 }, { 0, 0.45 } }), 10, CF(d * 4.4 + V3(0, -4.9, 0)), GOLD)
		b:lathe(v({ { 0.32, 0.4 }, { 0.3, 1.7 }, { 0, 1.7 } }), 8, CF(d * 4.4 + V3(0, -4.9, 0)), IVORY)
		b:blob(V3(0.5, 1, 0.5), 1, CF(d * 3.1 + V3(0, -6.3, 0)), C(168, 206, 255))
		b:tube({ d * 0.4 + V3(0, -2.8, 0), d * 4.3 + V3(0, -4.8, 0) }, 0.07, 4, SILVER)
	end
	b:blob(V3(1, 1.6, 1), 1, CF(0, -7, 0), C(168, 206, 255))
end

function make.Flames(b, _) -- the chandelier's eight candle flames, one glowing mesh
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b:blob(V3(0.5, 1.1, 0.5), 1, CF(math.cos(a) * 4.4, -2.65, math.sin(a) * 4.4), WHITE)
	end
end

function make.TinLamp(b, _)
	b:tube({ V3(0, 0, 0), V3(0, -5, 0) }, 0.12, 6, INK)
	b:lathe(
		v({ { 0.8, -5.9 }, { 3.2, -7.4 }, { 3.5, -7.5 }, { 3.4, -7.2 }, { 1, -5.7 }, { 0.8, -5.1 }, { 0.3, -4.7 } }),
		22,
		nil,
		{ IVORY, IVORY, STRAW, LEAF, LEAF, LEAF, LEAF }
	)
end

-- ------------------------------------------------------------ Rooms
function make.GothicWindow(b, _) -- origin: middle of the pane, front +Z; the pane is 10 by 10.6
	local stone, lead = C(164, 170, 214), C(78, 84, 132)
	for _, s in { -1, 1 } do
		b:box(V3(1.3, 12.4, 1.3), 0.25, CF(s * 5.5, 0, 0.4), stone)
		b:box(V3(1.9, 1.4, 1.8), 0.3, CF(s * 5.5, -5.6, 0.5), stone)
		b:box(V3(1.9, 1.2, 1.8), 0.3, CF(s * 5.5, 5.8, 0.5), stone)
		-- the two halves of a pointed arch close off the top corners
		b:extrude(
			v({ { 0, 0 }, { 2.6, -0.9 }, { 4.4, -2.4 }, { 5.4, -4.6 }, { 5.4, 0 } }),
			0.9,
			0.15,
			CF(0, 5.5, 0.4) * ANG(0, if s > 0 then 0 else math.pi, 0),
			stone
		)
		-- velvet drapes, straight and heavy
		local rings = {}
		for i = 0, 8 do
			local k = i / 8
			local ring = {}
			for j = 0, 9 do
				ring[j + 1] = V3(s * (8.6 - j / 9 * (2.5 - k * 0.5)), 7.4 - k * 14.6, 1 + math.sin(j * 2.3 + k) * 0.3)
			end
			for j = 9, 0, -1 do
				table.insert(ring, V3(s * (8.6 - j / 9 * (2.5 - k * 0.5)), 7.4 - k * 14.6, 0.45))
			end
			rings[i + 1] = ring
		end
		b:loft(rings, WINE, false, false)
		b:box(V3(2.3, 0.5, 1), 0.2, CF(s * 7.7, -2.4, 1), GOLD)
	end
	for i = -2, 2 do -- leaded diamonds
		for _, s in { -1, 1 } do
			local x0, x1 = i * 3.4 - s * 2.7, i * 3.4 + s * 2.7
			if math.max(math.abs(x0), math.abs(x1)) < 6.4 then
				b:tube({ V3(x0, -5.3, 0.2), V3(x1, 5.3, 0.2) }, 0.13, 5, lead)
			end
		end
	end
	b:box(V3(13.4, 1, 2), 0.3, CF(0, -6.2, 0.7), stone)
	b:tube({ V3(-9, 7.6, 1), V3(9, 7.6, 1) }, 0.3, 8, GOLD)
end

function make.RoundWindow(b, _) -- a ship's porthole of a window for the gable; the pane hides behind the ring
	b:lathe(
		v({ { 7.6, 0 }, { 6.9, 1.1 }, { 5.2, 1.3 }, { 4.6, 0.9 }, { 4.5, 0 } }),
		32,
		ANG(rad(90), 0, 0),
		HONEY,
		true
	)
	b:box(V3(0.5, 9.4, 0.6), 0.14, CF(0, 0, 0.35), HONEY)
	b:box(V3(9.4, 0.5, 0.6), 0.14, CF(0, 0, 0.35), HONEY)
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		b:blob(V3(0.6, 0.6, 0.4), 1, CF(math.cos(a) * 6.1, math.sin(a) * 6.1, 1.2), STRAW)
	end
end

function make.Rafter(b, _) -- one roof truss across a 44-stud room; origin at the floor, span along X
	local a, dark = C(142, 104, 104), C(112, 80, 92)
	for _, s in { -1, 1 } do
		b:box(V3(1.7, 6, 1.9), 0.25, CF(s * 20.6, 11, 0), dark)
		b:tube({ V3(s * 21, 13, 0), V3(s * 0.4, 23.6, 0) }, 0.95, 4, a)
		b:tube({ V3(s * 20.6, 10.5, 0), V3(s * 15.4, 15.6, 0) }, 0.6, 4, dark)
	end
	b:box(V3(26, 1.2, 1.5), 0.25, CF(0, 17.6, 0), dark)
	b:box(V3(1.4, 6, 1.6), 0.25, CF(0, 20.6, 0), dark)
end

return make
