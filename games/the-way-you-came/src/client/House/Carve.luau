--!strict
--!native
-- The recipes for every piece of furniture, carved from code. x runs along the wall, -z is the front, y is up.
-- Four materials: paint (the floor's own colour), wood, cloth and plain (keeps the colours given here).
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Carve = {}
export type Set = { paint: Mesh.Builder, wood: Mesh.Builder, cloth: Mesh.Builder, plain: Mesh.Builder }

local v2, v3, cf = Vector2.new, Vector3.new, CFrame.new
local rgb, ang, pi = Color3.fromRGB, CFrame.Angles, math.pi
local WHITE = Color3.new(1, 1, 1)
local function grey(g: number): Color3
	return Color3.new(g, g, g)
end
local BRASS, IRON, BONE, INK = rgb(204, 158, 82), rgb(52, 50, 56), rgb(238, 228, 206), rgb(30, 26, 32)
local GLUE = rgb(246, 240, 224)
local FRUIT = { rgb(196, 62, 48), rgb(226, 160, 54), rgb(126, 152, 62), rgb(140, 60, 84) }
local SPINES = {
	rgb(150, 54, 46),
	rgb(52, 84, 92),
	rgb(196, 152, 78),
	rgb(84, 104, 66),
	rgb(112, 62, 84),
	rgb(214, 200, 168),
	rgb(58, 62, 96),
	rgb(170, 100, 54),
}

local function smoothly(t: number): number
	return t * t * (3 - 2 * t)
end
type B = Mesh.Builder
local function box(
	b: B,
	w: number,
	h: number,
	d: number,
	x: number,
	y: number,
	z: number,
	bevel: number?,
	c: Color3?,
	r: CFrame?
)
	b:box(v3(w, h, d), bevel or 0.06, cf(x, y, z) * (r or CFrame.identity), c or WHITE)
end
-- a plain block, 12 triangles: for things there are many of
local function cube(b: B, w: number, h: number, d: number, x: number, y: number, z: number, c: Color3, r: CFrame?)
	local at = cf(x, y, z) * (r or CFrame.identity)
	local p = {}
	for i = 0, 7 do
		p[i + 1] = b:vert(
			at
				* v3(
					(if i % 2 == 1 then 0.5 else -0.5) * w,
					(if i % 4 >= 2 then 0.5 else -0.5) * h,
					(if i >= 4 then 0.5 else -0.5) * d
				),
			c
		)
	end
	b:quad(p[1], p[3], p[4], p[2])
	b:quad(p[5], p[6], p[8], p[7])
	b:quad(p[1], p[5], p[7], p[3])
	b:quad(p[2], p[4], p[8], p[6])
	b:quad(p[3], p[7], p[8], p[4])
	b:quad(p[1], p[2], p[6], p[5])
end
local function turned(b: B, x: number, z: number, y0: number, h: number, r: number, c: Color3?)
	local prof = {}
	for _, k in
		{
			{ 0, 0.55 },
			{ 0.04, 0.7 },
			{ 0.12, 0.55 },
			{ 0.2, 0.95 },
			{ 0.42, 0.62 },
			{ 0.62, 0.8 },
			{ 0.7, 1.1 },
			{ 0.76, 0.7 },
			{ 0.82, 1 },
			{ 1, 1 },
		}
	do
		table.insert(prof, v2(k[2] * r, k[1] * h))
	end
	b:lathe(prof, 8, cf(x, y0, z), c)
end
local function legs(b: B, w: number, d: number, h: number, r: number)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			turned(b, sx * (w / 2 - r * 1.4), sz * (d / 2 - r * 1.4), 0, h, r)
		end
	end
end
local function knob(b: B, x: number, y: number, z: number, r: number?)
	b:blob(Vector3.one * (r or 0.16) * 2, 1, cf(x, y, z), BRASS)
end
local function panel(b: B, w: number, h: number, x: number, y: number, z: number, c: Color3?)
	box(b, w, h, 0.1, x, y, z, 0.04, c or grey(0.8))
	box(b, w - 0.36, h - 0.36, 0.12, x, y, z - 0.03, 0.05, c or grey(1))
end
local function books(b: B, x0: number, x1: number, y: number, z: number, tall: number, seed: number)
	-- only spines: there is nothing behind them
	local x, i = x0, seed
	while x < x1 - 0.14 do
		i += 1
		local w = 0.16 + (i * 37 % 11) / 11 * 0.2
		local h = tall * (0.7 + (i * 53 % 13) / 13 * 0.28)
		if i % 9 ~= 0 then
			local c = SPINES[i * 7 % #SPINES + 1]
			cube(b, w - 0.02, h, 0.16, x + w / 2, y + h / 2, z, c)
			cube(b, w - 0.01, 0.07, 0.17, x + w / 2, y + h * 0.8, z, BRASS:Lerp(c, 0.3))
		end
		x += w
	end
end
local function fruit(b: B, x: number, y: number, z: number, n: number, r: number)
	b:lathe({
		v2(0.001, 0),
		v2(r * 0.5, 0),
		v2(r * 0.4, 0.12),
		v2(r * 1.1, 0.42),
		v2(r * 1.2, 0.5),
		v2(r * 1.0, 0.46),
		v2(0.001, 0.2),
	}, 12, cf(x, y, z), BONE)
	for i = 1, n do
		local a = i * 2.4
		local q = if i == n then 0 else r * 0.55
		local s = r * 0.78
		local p = v3(x + math.cos(a) * q, y + 0.52 + (if i == n then s * 0.55 else 0), z + math.sin(a) * q)
		b:blob(v3(s, s * 0.95, s), 1, cf(p), FRUIT[i % #FRUIT + 1])
		cube(b, 0.05, 0.16, 0.05, p.X, p.Y + s * 0.5, p.Z, rgb(80, 56, 36))
		-- a drop of glue where it was stuck on
		b:blob(v3(0.2, 0.07, 0.2), 1, cf(p.X + 0.1, p.Y - s * 0.42, p.Z - 0.12), GLUE)
	end
end
local function plate(b: B, x: number, y: number, z: number, r: number, up: boolean, rim: Color3)
	local at = cf(x, y, z) * (if up then ang(pi / 2 - 0.12, 0, 0) else CFrame.identity)
	b:lathe(
		{ v2(0.001, 0), v2(r * 0.6, 0), v2(r, 0.1), v2(r, 0.14), v2(r * 0.62, 0.05), v2(0.001, 0.05) },
		14,
		at,
		{ BONE, BONE, rim, rim, BONE, BONE }
	)
end
local function chair(k: Set, x: number, z: number, turn: number)
	local w, c = Mesh.new(), Mesh.new()
	for sx = -1, 1, 2 do
		turned(w, sx * 0.72, -0.72, 0, 1.75, 0.13)
		box(w, 0.2, 4.1, 0.2, sx * 0.74, 2.05, 0.78, 0.04, nil, ang(-0.05, 0, 0))
	end
	box(w, 1.8, 0.24, 1.8, 0, 1.85, 0, 0.07)
	box(c, 1.56, 0.22, 1.56, 0, 2.02, -0.02, 0.1)
	for _, y in { 2.7, 3.3 } do
		box(w, 1.4, 0.3, 0.12, 0, y, 0.8 + (y - 2) * 0.03, 0.04)
	end
	box(w, 1.75, 0.5, 0.18, 0, 3.95, 0.87, 0.09)
	k.wood:add(w, cf(x, 0, z) * ang(0, turn, 0))
	k.cloth:add(c, cf(x, 0, z) * ang(0, turn, 0))
end
local function leaf(b: B, root: CFrame, len: number, wide: number, droop: number, c: Color3)
	local n = 5
	local last: { number }? = nil
	for i = 0, n do
		local t = i / n
		local w = wide * math.sin(math.min(1, t * 0.9 + 0.12) * pi) + 0.01
		local y, z = -droop * t * t * len, -len * t
		local a, m, e =
			b:vert(root * v3(-w, y, z), c),
			b:vert(root * v3(0, y + w * 0.35, z), c:Lerp(WHITE, 0.12)),
			b:vert(root * v3(w, y, z), c)
		if last then
			b:quad(last[1], last[2], m, a)
			b:quad(last[2], last[3], e, m)
			b:quad(a, m, last[2], last[1])
			b:quad(m, e, last[3], last[2])
		end
		last = { a, m, e }
	end
end
local FELT = { rgb(72, 112, 74), rgb(96, 134, 78), rgb(58, 94, 78) }
local function pot(b: B, x: number, z: number, r: number, h: number, c: Color3)
	b:lathe({
		v2(0.001, 0),
		v2(r * 0.7, 0),
		v2(r * 0.95, h * 0.8),
		v2(r * 1.1, h * 0.82),
		v2(r * 1.1, h),
		v2(r * 0.9, h),
		v2(r * 0.86, h * 0.86),
		v2(0.001, h * 0.86),
	}, 14, cf(x, 0, z), { c, c, c, c, c, c, rgb(60, 44, 34), rgb(60, 44, 34) })
end
local function palm(b: B, x: number, z: number, h: number, seed: number)
	pot(b, x, z, 1.05, 1.7, rgb(172, 98, 62))
	b:tube({ v3(x, 1.4, z), v3(x + 0.15, h * 0.35, z), v3(x - 0.05, h * 0.62, z + 0.1) }, function(t)
		return 0.2 - 0.08 * t
	end, 7, rgb(120, 86, 56))
	for i = 1, 9 do
		leaf(
			b,
			cf(x - 0.05, h * 0.62, z + 0.1) * ang(0, i * 2.4 + seed, 0) * ang(0.75 - (i % 3) * 0.3, 0, 0),
			1.75 + (i % 2) * 0.35,
			0.26,
			0.42,
			FELT[i % 3 + 1]
		)
	end
end
-- a sheet thrown over something: rings that get wider and more folded towards the floor
local function sheet(b: B, rings: { { number } }, x: number, z: number, seed: number)
	local out = {}
	for _, r in rings do
		local ring = {}
		for i = 0, 27 do
			local a = i / 28 * 2 * pi
			local fold = 1 + r[4] * (math.sin(a * 7 + seed) * 0.6 + math.sin(a * 11 + seed * 2) * 0.4)
			local cx, sz = math.cos(a), math.sin(a)
			local sq = 1 / math.max(math.abs(cx), math.abs(sz)) ^ (r[5] or 0)
			table.insert(ring, v3(x + cx * r[2] * fold * sq, r[1], z - sz * r[3] * fold * sq))
		end
		table.insert(out, ring)
	end
	b:loft(out, WHITE, false, true)
end

local R: { [string]: (Set) -> () } = {}
Carve.recipes = R

R.sofa = function(k: Set)
	box(k.cloth, 6.4, 0.9, 2.7, 0, 1.15, -0.1, 0.16)
	for s = -1, 1, 2 do
		box(k.cloth, 2.65, 0.55, 2.3, s * 1.36, 1.82, -0.25, 0.2, grey(1.08))
		k.cloth:lathe(
			{ v2(0.001, 0), v2(0.42, 0.04), v2(0.48, 0.2), v2(0.48, 2.7), v2(0.42, 2.86), v2(0.001, 2.9) },
			12,
			cf(s * 3.1, 2.15, 1.35) * ang(-pi / 2, 0, 0)
		)
		box(k.cloth, 0.7, 1.4, 2.8, s * 3.1, 1.4, -0.05, 0.14, grey(0.9))
	end
	box(k.cloth, 6.2, 1.9, 0.75, 0, 2.35, 1.15, 0.3, nil, ang(-0.12, 0, 0))
	box(k.wood, 6.6, 0.24, 2.9, 0, 0.66, 0, 0.06)
	legs(k.wood, 6.6, 2.9, 0.6, 0.2)
	for i = -2, 2 do
		for j = 0, 1 do
			knob(k.plain, i * 1.15 + j * 0.55, 2.2 + j * 0.55, 0.72 + j * 0.07, 0.07)
		end
	end
end
R.armchair = function(k: Set)
	box(k.cloth, 2.4, 0.9, 2.6, 0, 1.15, -0.1, 0.16)
	box(k.cloth, 2.1, 0.5, 2.2, 0, 1.78, -0.25, 0.2, grey(1.08))
	box(k.cloth, 2.5, 2.5, 0.7, 0, 2.6, 1.15, 0.32, nil, ang(-0.14, 0, 0))
	for s = -1, 1, 2 do
		k.cloth:lathe(
			{ v2(0.001, 0), v2(0.34, 0.04), v2(0.4, 0.2), v2(0.4, 2.5), v2(0.001, 2.6) },
			12,
			cf(s * 1.4, 2.05, 1.3) * ang(-pi / 2, 0, 0)
		)
		box(k.cloth, 0.55, 1.3, 2.5, s * 1.4, 1.35, 0, 0.12, grey(0.9))
		box(k.cloth, 0.4, 1.2, 0.9, s * 1.2, 3.1, 0.9, 0.18, nil, ang(-0.14, s * 0.3, 0))
	end
	legs(k.wood, 3, 2.9, 0.66, 0.18)
end
R.fireplace = function(k: Set)
	box(k.paint, 6, 5.6, 1.5, 0, 8.2, 0.45, 0.05, grey(1.1))
	for s = -1, 1, 2 do
		box(k.wood, 1.2, 4.6, 1.7, s * 2.6, 2.3, 0.35, 0.08)
		panel(k.wood, 0.8, 3.4, s * 2.6, 2.4, -0.53)
		box(k.wood, 1.4, 0.4, 1.9, s * 2.6, 4.5, 0.3, 0.08)
		turned(k.plain, s * 3.2, 0.1, 5.4, 1.3, 0.2, BRASS)
		k.plain:lathe({ v2(0.12, 0), v2(0.12, 1.1), v2(0.02, 1.2) }, 8, cf(s * 3.2, 6.7, 0.1), BONE)
	end
	box(k.wood, 6.4, 0.9, 1.6, 0, 4.95, 0.4, 0.08)
	box(k.wood, 7.8, 0.3, 2.3, 0, 5.4, 0.05, 0.1)
	box(k.plain, 4, 4.5, 0.2, 0, 2.25, 1, 0.02, INK)
	box(k.plain, 7.6, 0.2, 2.4, 0, 0.1, 0, 0.05, rgb(120, 112, 110))
	for i = 1, 3 do
		k.plain:tube(
			{ v3(-1.2 + i * 0.2, 0.4 + (i % 2) * 0.3, 0.4 + i * 0.12), v3(1.1 - i * 0.15, 0.45 + (i % 2) * 0.35, 0.55) },
			0.2,
			7,
			rgb(74, 56, 44)
		)
	end
	for i = 0, 8 do
		k.plain:tube({ v3(-1.9 + i * 0.475, 0.2, -0.75), v3(-1.9 + i * 0.475, 1.3, -0.75) }, 0.05, 5, BRASS)
	end
	k.plain:tube({ v3(-2, 1.3, -0.75), v3(2, 1.3, -0.75) }, 0.08, 6, BRASS)
end
R.sideboard = function(k: Set)
	box(k.paint, 5.8, 2.2, 2, 0, 1.75, 0, 0.07)
	for s = -1, 1 do
		panel(k.paint, 1.6, 1.7, s * 1.85, 1.75, -1.02)
		knob(k.plain, s * 1.85 + 0.55, 1.8, -1.2, 0.1)
	end
	box(k.wood, 6, 0.2, 2.2, 0, 2.95, 0, 0.07)
	legs(k.wood, 5.8, 2, 0.7, 0.2)
	fruit(k.plain, 0, 3.05, 0, 5, 0.62)
end
R.bookcase = function(k: Set)
	box(k.paint, 5, 0.6, 1.7, 0, 0.3, 0, 0.05)
	box(k.paint, 5.2, 0.45, 1.9, 0, 8.4, -0.05, 0.1)
	box(k.paint, 4.8, 8, 0.15, 0, 4.2, 0.78, 0.02, grey(0.62))
	for s = -1, 1, 2 do
		box(k.paint, 0.26, 8, 1.6, s * 2.35, 4.2, 0, 0.05)
	end
	for i = 0, 4 do
		box(k.paint, 4.6, 0.16, 1.5, 0, 0.66 + i * 1.55, 0.02, 0.04)
		books(k.plain, -2.18, 2.16 - (i % 3) * 0.5, 0.74 + i * 1.55, -0.42, 1.3, i * 31)
	end
	fruit(k.plain, 1.6, 0.74 + 3.1, -0.1, 1, 0.3)
end
R.dresser = function(k: Set)
	box(k.paint, 5.9, 2.9, 2.1, 0, 1.55, 0, 0.07)
	box(k.wood, 6.1, 0.2, 2.25, 0, 3.1, 0, 0.06)
	for s = -1, 1, 2 do
		panel(k.paint, 2.4, 2, s * 1.4, 1.25, -1.07)
		knob(k.plain, s * 0.4, 1.35, -1.25, 0.1)
		box(k.paint, 0.22, 4.7, 1.1, s * 2.8, 5.5, 0.45, 0.05)
	end
	box(k.paint, 5.7, 4.8, 0.14, 0, 5.5, 0.95, 0.02, grey(0.7))
	box(k.paint, 6.1, 0.4, 1.4, 0, 7.95, 0.35, 0.1)
	for i = 0, 1 do
		box(k.paint, 5.5, 0.14, 1, 0, 4.9 + i * 1.55, 0.45, 0.04)
	end
	for i = 0, 2 do
		for j = -2, 2 do
			if (i * 5 + j) % 7 ~= 3 then
				plate(
					k.plain,
					j * 1.05,
					3.86 + i * 1.55,
					0.62,
					0.48,
					true,
					if (i + j) % 2 == 0 then rgb(66, 96, 142) else rgb(166, 66, 52)
				)
			end
		end
	end
end
R.stove = function(k: Set)
	box(k.plain, 4.4, 2.8, 2.6, 0, 1.75, 0, 0.12, IRON)
	box(k.plain, 4.6, 0.2, 2.8, 0, 3.2, 0, 0.06, rgb(38, 36, 42))
	for s = -1, 1, 2 do
		box(k.plain, 1.7, 1.5, 0.12, s * 1, 1.7, -1.34, 0.05, rgb(66, 64, 72))
		k.plain:tube({ v3(s * 1 - 0.5, 2.1, -1.5), v3(s * 1 + 0.5, 2.1, -1.5) }, 0.06, 6, BRASS)
		k.plain:lathe(
			{ v2(0.001, 0), v2(0.7, 0), v2(0.7, 0.06), v2(0.001, 0.06) },
			14,
			cf(s * 1.1, 3.3, 0),
			rgb(24, 22, 26)
		)
	end
	k.plain:tube({ v3(-2.2, 2.9, -1.5), v3(2.2, 2.9, -1.5) }, 0.07, 6, BRASS)
	k.plain:tube({ v3(-1.4, 3.2, 0.7), v3(-1.4, 11, 0.7) }, 0.42, 10, rgb(60, 58, 64))
	k.plain:lathe({ v2(0.5, 0), v2(0.5, 0.2) }, 10, cf(-1.4, 6, 0.7), BRASS)
	-- a pot, its lid painted shut
	k.plain:lathe({
		v2(0.001, 0),
		v2(0.62, 0),
		v2(0.66, 0.7),
		v2(0.7, 0.72),
		v2(0.6, 0.85),
		v2(0.12, 0.95),
		v2(0.14, 1.1),
		v2(0.001, 1.14),
	}, 14, cf(1.1, 3.34, 0), rgb(150, 60, 46))
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			box(k.plain, 0.3, 0.4, 0.3, sx * 1.9, 0.2, sz * 1, 0.06, IRON)
		end
	end
end
R.sink = function(k: Set)
	box(k.paint, 6.8, 2.7, 2.3, 0, 1.45, 0.05, 0.06)
	for i = -1, 1 do
		panel(k.paint, 1.9, 2, i * 2.2, 1.4, -1.13)
		knob(k.plain, i * 2.2 + 0.7, 1.5, -1.3, 0.09)
	end
	box(k.wood, 7, 0.22, 2.6, 0, 2.95, 0, 0.06)
	box(k.plain, 2.6, 0.5, 1.8, 1.2, 3.05, -0.1, 0.16, BONE)
	box(k.plain, 2.2, 0.1, 1.4, 1.2, 3.28, -0.1, 0.02, rgb(120, 124, 134))
	k.plain:tube(
		Mesh.curve({ v3(1.2, 3.1, 0.95), v3(1.2, 4.3, 0.95), v3(1.2, 4.6, 0.5), v3(1.2, 4.2, 0.2) }, 4),
		0.08,
		7,
		BRASS
	)
	for i = 0, 3 do
		plate(k.plain, -1.9 + i * 0.05, 3.08 + i * 0.12, -0.1, 0.62, false, rgb(66, 96, 142))
	end
end
R.bed = function(k: Set)
	for s = -1, 1, 2 do
		turned(k.wood, s * 2.6, 4, 0, 4.4, 0.26)
		turned(k.wood, s * 2.6, -3.9, 0, 3, 0.26)
		k.wood:blob(Vector3.one * 0.55, 1, cf(s * 2.6, 4.55, 4), WHITE)
		k.wood:blob(Vector3.one * 0.5, 1, cf(s * 2.6, 3.15, -3.9), WHITE)
		box(k.wood, 0.24, 0.8, 7.6, s * 2.6, 1.2, 0, 0.06)
	end
	local arch = {}
	for i = 0, 12 do
		local t = i / 12
		table.insert(arch, v2(-2.4 + 4.8 * t, 1.6 + 0.9 * math.sin(t * pi)))
	end
	table.insert(arch, v2(2.4, -1.2))
	table.insert(arch, v2(-2.4, -1.2))
	-- outline runs counter-clockwise
	local flip = {}
	for i = #arch, 1, -1 do
		table.insert(flip, arch[i])
	end
	k.wood:extrude(flip, 0.22, 0.05, cf(0, 2.4, 4.02), WHITE)
	box(k.wood, 4.9, 1.6, 0.2, 0, 1.75, -3.92, 0.06)
	box(k.plain, 5, 0.9, 7.6, 0, 1.75, 0.05, 0.25, BONE)
	box(k.cloth, 5.24, 0.72, 5.2, 0, 1.98, -1.15, 0.28)
	box(k.cloth, 5.3, 0.2, 0.7, 0, 2.3, 1.3, 0.09, grey(1.25))
	for s = -1, 1, 2 do
		k.plain:blob(v3(2.1, 0.75, 1.3), 2, cf(s * 1.15, 2.45, 2.9) * ang(0.25, 0, 0), BONE)
	end
	-- the blanket is pulled over something small and flat: nobody
	for i = -2, 2 do
		for j = 0, 3 do
			box(
				k.cloth,
				0.9,
				0.05,
				1.1,
				i * 1,
				2.34,
				-3 + j * 1.25,
				0.02,
				grey(if (i + j) % 2 == 0 then 1.25 else 0.78)
			)
		end
	end
end
R.nightstand = function(k: Set)
	box(k.paint, 1.9, 1.5, 1.7, 0, 1.55, 0, 0.06)
	panel(k.paint, 1.5, 0.9, 0, 1.5, -0.88)
	knob(k.plain, 0, 1.55, -1.05, 0.1)
	box(k.wood, 2.1, 0.18, 1.9, 0, 2.4, 0, 0.06)
	legs(k.wood, 1.9, 1.7, 0.85, 0.14)
end
R.wardrobe = function(k: Set)
	box(k.paint, 4.7, 7.4, 2.1, 0, 4.2, 0, 0.08)
	box(k.paint, 5, 0.55, 2.4, 0, 8.1, 0, 0.14)
	box(k.paint, 4.9, 0.5, 2.3, 0, 0.6, 0, 0.1)
	for s = -1, 1, 2 do
		panel(k.paint, 1.9, 3.9, s * 1.1, 5.4, -1.08)
		panel(k.paint, 1.9, 2, s * 1.1, 2.2, -1.08)
		knob(k.plain, s * 0.24, 4.1, -1.24, 0.12)
	end
	box(k.paint, 0.05, 6.6, 0.06, 0, 4.3, -1.08, 0.01, grey(0.25))
	legs(k.wood, 4.8, 2.2, 0.4, 0.22)
	box(k.wood, 1.9, 0.7, 1.4, -0.9, 8.7, 0.1, 0.08)
end
R.crib = function(k: Set)
	for s = -1, 1, 2 do
		for i = 0, 9 do
			k.paint:tube({ v3(-2 + i * 0.445, 1.2, s * 1.2), v3(-2 + i * 0.445, 3.3, s * 1.2) }, 0.07, 5, grey(1.35))
		end
		box(k.paint, 4.6, 0.2, 0.2, 0, 3.35, s * 1.2, 0.06, grey(1.35))
		box(k.paint, 4.6, 0.24, 0.2, 0, 1.15, s * 1.2, 0.06, grey(1.35))
		box(k.paint, 0.2, 3, 2.4, s * 2.25, 2.1, 0, 0.06, grey(1.35))
		k.wood:tube(
			Mesh.curve(
				{ v3(s * 2.1, 0.5, -1.5), v3(s * 2.1, 0.14, -0.6), v3(s * 2.1, 0.14, 0.6), v3(s * 2.1, 0.5, 1.5) },
				4
			),
			0.13,
			6
		)
		turned(k.wood, s * 2.1, 0, 0.1, 0.9, 0.14)
	end
	box(k.plain, 4.2, 0.6, 2.1, 0, 1.5, 0, 0.18, BONE)
	box(k.cloth, 2.7, 0.4, 2.2, -0.6, 1.85, 0, 0.16)
end
R.toyhouse = function(k: Set)
	box(k.wood, 4, 1.4, 2.4, 0, 0.7, 0, 0.06)
	box(k.paint, 3, 2, 1.8, 0, 2.4, 0, 0.03, grey(1.3))
	local roof = { v2(-1.75, 0), v2(1.75, 0), v2(0, 1.35) }
	k.wood:extrude(roof, 2.1, 0.04, cf(0, 3.4, 0), grey(0.8))
	box(k.plain, 0.4, 0.9, 0.4, 0.9, 4.4, 0.3, 0.03, rgb(140, 66, 52))
	for i = -1, 1 do
		for j = 0, 1 do
			local lit = i == 1 and j == 1
			box(
				k.plain,
				0.44,
				0.5,
				0.06,
				i * 0.95,
				1.95 + j * 0.85,
				-0.92,
				0.02,
				if i == 0 and j == 0 then rgb(120, 48, 40) elseif lit then rgb(255, 214, 130) else rgb(38, 46, 66)
			)
		end
	end
end
R.horse = function(k: Set)
	for s = -1, 1, 2 do
		k.paint:tube(
			Mesh.curve(
				{ v3(-2, 0.7, s * 0.55), v3(-0.9, 0.18, s * 0.55), v3(0.9, 0.18, s * 0.55), v3(2, 0.7, s * 0.55) },
				5
			),
			0.12,
			6
		)
		for x = -1, 1, 2 do
			k.wood:tube({ v3(x * 0.95, 0.3, s * 0.52), v3(x * 0.62, 1.7, s * 0.3) }, function(t)
				return 0.12 + 0.08 * t
			end, 7)
		end
	end
	k.wood:blob(v3(2.2, 1.1, 0.95), 2, cf(0, 2, 0))
	k.wood:tube(Mesh.curve({ v3(0.75, 2.1, 0), v3(1.25, 2.8, 0), v3(1.45, 3.3, 0) }, 4), function(t)
		return 0.42 - 0.14 * t
	end, 8)
	k.wood:blob(v3(1.05, 0.55, 0.5), 2, cf(1.75, 3.3, 0) * ang(0, 0, -0.45))
	box(k.cloth, 0.9, 0.14, 1.06, -0.1, 2.52, 0, 0.06)
	for i = 0, 5 do
		k.plain:blob(v3(0.3, 0.4, 0.16), 1, cf(0.75 + i * 0.1, 2.6 + i * 0.2, 0), rgb(70, 48, 40))
	end
	for s = -1, 1, 2 do
		k.plain:blob(Vector3.one * 0.1, 1, cf(1.72, 3.42, s * 0.23), INK)
	end
	k.plain:tube(Mesh.curve({ v3(-1, 2.1, 0), v3(-1.5, 1.9, 0), v3(-1.6, 1.2, 0) }, 4), 0.12, 6, rgb(70, 48, 40))
end
R.desk = function(k: Set)
	box(k.wood, 6, 0.24, 2.9, 0, 2.85, 0, 0.07)
	for s = -1, 1, 2 do
		box(k.wood, 1.7, 2.5, 2.5, s * 2, 1.45, 0, 0.06, grey(0.85))
		for i = 0, 2 do
			panel(k.wood, 1.4, 0.65, s * 2, 0.75 + i * 0.75, -1.27)
			knob(k.plain, s * 2, 0.75 + i * 0.75, -1.42, 0.08)
		end
	end
	box(k.plain, 1.6, 0.05, 1.2, 0.2, 3, -0.5, 0.01, BONE, ang(0, 0.2, 0))
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.24, 0), v2(0.24, 0.24), v2(0.1, 0.34), v2(0.001, 0.34) },
		10,
		cf(1.5, 2.97, 0.2),
		INK
	)
	k.plain:tube({ v3(1.5, 3.2, 0.2), v3(1.9, 4.2, 0.5) }, 0.04, 5, BONE)
	books(k.plain, -1.2, 0.2, 2.97, 1.1, 1, 14)
end
R.chair = function(k: Set)
	chair(k, 0, 0, 0)
end
R.piano = function(k: Set)
	box(k.wood, 5.9, 4.3, 1.5, 0, 2.2, 0.6, 0.08, grey(0.42))
	box(k.wood, 6, 0.2, 1.7, 0, 4.42, 0.55, 0.06, grey(0.42))
	box(k.wood, 5.9, 0.5, 1.3, 0, 2.3, -0.7, 0.08, grey(0.42))
	for s = -1, 1, 2 do
		turned(k.wood, s * 2.7, -1.1, 0, 2.1, 0.2, grey(0.42))
		box(k.wood, 0.4, 0.9, 1.4, s * 2.8, 2.6, -0.7, 0.12, grey(0.42))
	end
	for i = 0, 25 do
		cube(k.plain, 0.17, 0.1, 0.85, -2.3 + i * 0.184, 2.6, -0.85, BONE)
		if i % 7 ~= 2 and i % 7 ~= 6 and i < 25 then
			cube(k.plain, 0.1, 0.12, 0.5, -2.21 + i * 0.184, 2.69, -0.68, INK)
		end
	end
	box(k.plain, 1.5, 1.1, 0.05, 0, 3.6, -0.24, 0.01, BONE, ang(-0.12, 0, 0))
	for i = 0, 3 do
		cube(k.plain, 1.2, 0.02, 0.02, 0, 3.3 + i * 0.2, -0.3 - i * 0.012, INK)
	end
	for s = -1, 1, 2 do
		k.plain:tube({ v3(s * 0.25, 0.25, -0.1), v3(s * 0.25, 0.2, -0.6) }, 0.07, 5, BRASS)
	end
end
R.harp = function(k: Set)
	k.wood:tube(Mesh.curve({ v3(-1.2, 0.5, 0), v3(-1.35, 3, 0), v3(-1.3, 6.2, 0) }, 4), 0.2, 8)
	k.wood:tube(Mesh.curve({ v3(-1.3, 6.2, 0), v3(-0.5, 6.4, 0), v3(0.2, 5.4, 0), v3(1.1, 5.2, 0) }, 6), 0.2, 8)
	k.wood:tube(Mesh.curve({ v3(1.1, 5.2, 0), v3(0.6, 2.6, 0), v3(-0.9, 0.5, 0) }, 5), function(t)
		return 0.24 + 0.2 * t
	end, 8)
	box(k.wood, 2, 0.5, 1.4, -0.7, 0.25, 0, 0.12)
	for i = 0, 8 do
		local x = -1 + i * 0.22
		k.plain:tube({ v3(x, 6.1 - math.max(0, i - 2) * 0.12, 0), v3(x, 1 + i * 0.43, 0) }, 0.02, 4, BRASS)
	end
end
R.bathtub = function(k: Set)
	local rings = {}
	for _, r in
		{
			{ 0.7, 2.4, 0.9 },
			{ 0.75, 2.7, 1.1 },
			{ 1.7, 3.1, 1.4 },
			{ 2.4, 3.3, 1.52 },
			{ 2.5, 3.4, 1.6 },
			{ 2.4, 3.2, 1.42 },
			{ 1.6, 2.9, 1.2 },
			{ 1.1, 2.5, 0.95 },
		}
	do
		local ring = {}
		for i = 0, 23 do
			local a = i / 24 * 2 * pi
			local c, s = math.cos(a), math.sin(a)
			table.insert(
				ring,
				v3(
					math.sign(c) * math.abs(c) ^ 0.7 * r[2],
					r[1] + math.abs(c) ^ 6 * 0.25 * (if r[1] > 2 then 1 else 0),
					-math.sign(s) * math.abs(s) ^ 0.7 * r[3]
				)
			)
		end
		table.insert(rings, ring)
	end
	k.plain:loft(rings, BONE, true, true)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			k.plain:blob(v3(0.5, 0.7, 0.5), 1, cf(sx * 2, 0.4, sz * 0.8), BRASS)
		end
	end
	k.plain:tube(
		Mesh.curve({ v3(2.9, 1, 1.5), v3(2.9, 3.2, 1.5), v3(2.9, 3.5, 1.1), v3(2.9, 3.1, 0.8) }, 4),
		0.09,
		7,
		BRASS
	)
	-- the water is a sheet of varnish
	box(k.plain, 5.2, 0.05, 2, 0, 1.9, 0, 0.01, rgb(120, 152, 160))
end
R.basin = function(k: Set)
	k.plain:lathe({
		v2(0.001, 0),
		v2(0.7, 0),
		v2(0.6, 0.2),
		v2(0.36, 0.6),
		v2(0.36, 2.2),
		v2(0.7, 2.6),
		v2(1.25, 3),
		v2(1.3, 3.2),
		v2(1.15, 3.16),
		v2(0.7, 2.8),
		v2(0.001, 2.75),
	}, 16, cf(0, 0, 0.05), BONE)
	k.plain:tube(Mesh.curve({ v3(0, 3.1, 0.8), v3(0, 3.7, 0.8), v3(0, 3.7, 0.4) }, 4), 0.08, 6, BRASS)
	box(k.wood, 2, 2.6, 0.16, 0, 5.4, 0.92, 0.06)
	box(k.plain, 1.6, 2.2, 0.08, 0, 5.4, 0.82, 0.02, rgb(150, 164, 180))
end
R.palm = function(k: Set)
	palm(k.plain, 0, 0, 7.2, 0)
end
R.fern = function(k: Set)
	pot(k.plain, 0, 0, 0.9, 1.5, rgb(66, 96, 142))
	for i = 1, 13 do
		leaf(
			k.plain,
			cf(0, 1.4, 0) * ang(0, i * 2.4, 0) * ang(1.15 - (i % 4) * 0.2, 0, 0),
			1.8,
			0.18,
			0.75,
			FELT[i % 3 + 1]
		)
	end
end
R.bench = function(k: Set)
	box(k.wood, 5.8, 0.24, 1.7, 0, 1.65, 0, 0.08)
	box(k.cloth, 5.5, 0.24, 1.5, 0, 1.86, 0, 0.1)
	legs(k.wood, 5.6, 1.6, 1.55, 0.18)
end
local function form(k: Set, x: number, z: number, h: number)
	local prof = {}
	for _, p in
		{
			{ 0.52, 0 },
			{ 0.62, 0.05 },
			{ 0.44, 0.38 },
			{ 0.62, 0.74 },
			{ 0.5, 0.92 },
			{ 0.2, 1 },
			{ 0.17, 1.1 },
			{ 0.001, 1.12 },
		}
	do
		table.insert(prof, v2(p[1] * 1.15, p[2] * 2.3))
	end
	k.cloth:lathe(prof, 14, cf(x, h - 2.6, z), grey(1.2))
	k.wood:tube({ v3(x, 0.2, z), v3(x, h - 2.4, z) }, 0.1, 7)
	for i = 0, 2 do
		local a = i / 3 * 2 * pi
		k.wood:tube(
			Mesh.curve({
				v3(x, 0.6, z),
				v3(x + math.cos(a) * 0.4, 0.35, z + math.sin(a) * 0.4),
				v3(x + math.cos(a) * 0.9, 0.06, z + math.sin(a) * 0.9),
			}, 3),
			0.08,
			5
		)
	end
	k.wood:blob(v3(0.34, 0.3, 0.34), 1, cf(x, h + 0.1, z))
end
R.dressform = function(k: Set)
	form(k, 0, 0, 5.7)
end
R.sewing = function(k: Set)
	box(k.wood, 4.4, 0.2, 2.1, 0, 2.9, 0, 0.06)
	for s = -1, 1, 2 do
		k.plain:tube(
			Mesh.curve({ v3(s * 1.7, 2.8, -0.8), v3(s * 1.5, 1.4, 0), v3(s * 1.7, 0.05, -0.8) }, 4),
			0.09,
			6,
			IRON
		)
		k.plain:tube(
			Mesh.curve({ v3(s * 1.7, 2.8, 0.8), v3(s * 1.5, 1.4, 0), v3(s * 1.7, 0.05, 0.8) }, 4),
			0.09,
			6,
			IRON
		)
	end
	box(k.plain, 2, 0.24, 0.9, -0.4, 3.1, 0, 0.06, INK)
	box(k.plain, 0.4, 1, 0.5, 0.4, 3.6, 0, 0.1, INK)
	box(k.plain, 1.8, 0.4, 0.45, -0.4, 4.1, 0, 0.14, INK)
	box(k.plain, 0.3, 0.8, 0.36, -1.2, 3.7, 0, 0.08, INK)
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.42, 0.02), v2(0.42, 0.12), v2(0.001, 0.14) },
		14,
		cf(0.62, 3.75, 0) * ang(0, 0, -pi / 2),
		BRASS
	)
	k.cloth:blob(v3(1.6, 0.4, 1.1), 2, cf(-1.4, 3.1, -0.4))
end
R.coats = function(k: Set)
	box(k.wood, 6, 0.5, 0.2, 0, 6.2, 0.72, 0.06)
	box(k.wood, 6, 0.16, 1.2, 0, 7.2, 0.25, 0.05)
	for i = -2, 2 do
		local x = i * 1.18
		knob(k.plain, x, 6.2, 0.5, 0.11)
		if i ~= 1 then
			local long = 3.6 + (i * i % 3) * 0.5
			local rings = {}
			for j = 0, 6 do
				local t = j / 6
				local w = 0.22 + 0.36 * math.min(1, t * 4) + 0.12 * t
				local ring = {}
				for n = 0, 13 do
					local a = n / 14 * 2 * pi
					table.insert(
						ring,
						v3(
							x + math.cos(a) * w * (1 + 0.1 * math.sin(a * 5 + i) * t),
							6.2 - long * t,
							0.36 - math.sin(a) * (0.16 + 0.24 * math.min(1, t * 3))
						)
					)
				end
				table.insert(rings, 1, ring)
			end
			k.cloth:loft(rings, grey(0.55 + (i + 2) * 0.17), true, true)
			for s = -1, 1, 2 do
				k.cloth:tube(
					Mesh.curve(
						{ v3(x + s * 0.42, 5.5, 0.35), v3(x + s * 0.72, 4.6, 0.2), v3(x + s * 0.66, 3.7, 0.12) },
						3
					),
					0.19,
					7,
					grey(0.5 + (i + 2) * 0.17)
				)
			end
		end
	end
	for i = 0, 1 do
		k.plain:lathe(
			{ v2(0.001, 0), v2(0.85, 0), v2(0.85, 0.08), v2(0.5, 0.1), v2(0.46, 0.65), v2(0.001, 0.7) },
			14,
			cf(-1.6 + i * 2.6, 7.3, 0.2),
			if i == 0 then INK else rgb(120, 82, 56)
		)
	end
	for i = 0, 2 do
		for s = -1, 1, 2 do
			k.plain:blob(v3(0.34, 0.4, 0.9), 1, cf(-2 + i * 1.9 + s * 0.24, 0.2, 0.2), rgb(58, 40, 34))
		end
	end
end
R.trunk = function(k: Set)
	box(k.wood, 4.2, 1.5, 2.4, 0, 0.8, 0, 0.08)
	local lid = {}
	for i = 0, 8 do
		local a = i / 8 * pi
		table.insert(lid, v2(math.cos(a) * 1.2, math.sin(a) * 0.75))
	end
	k.wood:extrude(lid, 4.2, 0.05, cf(0, 1.6, 0) * ang(0, pi / 2, 0), grey(0.9))
	for _, x in { -1.4, 1.4 } do
		box(k.plain, 0.3, 1.6, 2.5, x, 0.8, 0, 0.03, BRASS)
	end
	box(k.plain, 0.6, 0.6, 0.14, 0, 1.5, -1.24, 0.04, BRASS)
end
R.washtub = function(k: Set)
	k.wood:lathe(
		{ v2(0.001, 0.8), v2(1.2, 0.8), v2(1.55, 2.4), v2(1.45, 2.4), v2(1.2, 1.4), v2(0.001, 1.4) },
		14,
		cf(0, 0, 0)
	)
	for _, y in { 1.1, 2 } do
		k.plain:lathe({ v2(1.3 + (y - 1.1) * 0.24, y), v2(1.34 + (y - 1.1) * 0.24, y + 0.18) }, 14, nil, BRASS)
	end
	for i = 0, 2 do
		local a = i / 3 * 2 * pi
		k.wood:tube(
			{ v3(math.cos(a) * 1, 0.9, math.sin(a) * 1), v3(math.cos(a) * 1.35, 0, math.sin(a) * 1.35) },
			0.13,
			6
		)
	end
	k.plain:blob(v3(2.2, 0.8, 2.2), 2, cf(0, 2.2, 0), BONE, Mesh.rough(0.25, 1.4, 4) :: any)
end
R.shelves = function(k: Set)
	for s = -1, 1, 2 do
		box(k.wood, 0.24, 8, 1.6, s * 2.35, 4, 0, 0.05)
	end
	for i = 0, 4 do
		box(k.wood, 4.8, 0.18, 1.6, 0, 0.6 + i * 1.7, 0, 0.05)
		for j = 0, 5 do
			local n = i * 6 + j
			if n % 7 ~= 4 and i < 4 then
				local r = 0.24 + (n * 5 % 4) * 0.04
				local c = ({ rgb(176, 88, 50), rgb(120, 134, 74), rgb(206, 170, 96), rgb(128, 52, 60) })[n % 4 + 1]
				k.plain:lathe({
					v2(0.001, 0),
					v2(r, 0),
					v2(r, 0.62),
					v2(r * 0.7, 0.74),
					v2(r * 0.76, 0.76),
					v2(r * 0.76, 0.9),
					v2(0.001, 0.92),
				}, 9, cf(-1.95 + j * 0.78, 0.69 + i * 1.7, -0.1 + (n % 2) * 0.3), { c, c, c, c, BONE, BONE, BONE })
			end
		end
	end
end
R.barrel = function(k: Set)
	k.wood:lathe({
		v2(0.001, 0),
		v2(1, 0),
		v2(1.24, 1),
		v2(1.28, 1.6),
		v2(1.24, 2.2),
		v2(1, 3.2),
		v2(0.9, 3.2),
		v2(0.88, 3.1),
		v2(0.001, 3.1),
	}, 14)
	for _, y in { 0.5, 1.1, 2.1, 2.7 } do
		local r = 1.31 - math.abs(y - 1.6) * 0.17
		k.plain:lathe({ v2(r - 0.05, y), v2(r, y + 0.02), v2(r, y + 0.2), v2(r - 0.05, y + 0.22) }, 14, nil, IRON)
	end
end
R.covered = function(k: Set)
	sheet(k.plain, {
		{ 0.05, 2.75, 1.7, 0.06, 0.4 },
		{ 1.2, 2.6, 1.55, 0.045, 0.45 },
		{ 2.5, 2.45, 1.4, 0.02, 0.5 },
		{ 3, 2.3, 1.2, 0.01, 0.4 },
		{ 3.7, 2, 0.6, 0.03, 0.2 },
		{ 4.2, 1.4, 0.3, 0.05 },
		{ 4.3, 0.4, 0.1, 0 },
	}, 0, 0, 1)
end
R.coveredtall = function(k: Set)
	-- nobody is under it
	sheet(k.plain, {
		{ 0.05, 1.15, 1.1, 0.12 },
		{ 1.4, 0.98, 0.9, 0.09 },
		{ 3, 0.86, 0.72, 0.05 },
		{ 4.2, 0.95, 0.62, 0.03 },
		{ 4.7, 0.8, 0.52, 0.02 },
		{ 5, 0.42, 0.42, 0.01 },
		{ 5.5, 0.48, 0.5, 0 },
		{ 6, 0.4, 0.42, 0 },
		{ 6.25, 0.16, 0.18, 0 },
	}, 0, 0, 3)
end
R.clock = function(k: Set)
	box(k.wood, 2.2, 1.7, 1.6, 0, 0.85, 0, 0.08)
	box(k.wood, 1.6, 4, 1.3, 0, 3.7, 0.05, 0.06, grey(0.92))
	panel(k.wood, 1.2, 3.2, 0, 3.7, -0.62)
	box(k.wood, 2.2, 2.2, 1.6, 0, 6.8, 0, 0.08)
	k.wood:extrude({ v2(-1.2, 0), v2(1.2, 0), v2(0, 0.8) }, 1.6, 0.05, cf(0, 7.95, 0), WHITE)
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.82, 0), v2(0.82, 0.08), v2(0.74, 0.1), v2(0.001, 0.1) },
		20,
		cf(0, 6.8, -0.8) * ang(-pi / 2, 0, 0),
		{ BONE, BRASS, BRASS, BONE, BONE }
	)
	-- the hands are painted on. It is always a minute to
	cube(k.plain, 0.06, 0.36, 0.03, -0.02, 6.98, -0.93, INK, ang(0, 0, 0.03))
	cube(k.plain, 0.05, 0.6, 0.03, 0.035, 7.1, -0.93, INK, ang(0, 0, 0.105))
	for i = 0, 11 do
		local a = i / 12 * 2 * pi
		cube(k.plain, 0.05, 0.12, 0.03, math.sin(a) * 0.62, 6.8 + math.cos(a) * 0.62, -0.92, INK, ang(0, 0, -a))
	end
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.34, 0.02), v2(0.34, 0.08), v2(0.001, 0.1) },
		12,
		cf(0, 2.7, -0.72) * ang(-pi / 2, 0, 0),
		BRASS
	)
	cube(k.plain, 0.06, 2, 0.04, 0, 3.9, -0.74, BRASS)
end
R.console = function(k: Set)
	box(k.wood, 4.3, 0.2, 1.7, 0, 3.05, 0, 0.07)
	box(k.wood, 3.9, 0.5, 1.4, 0, 2.7, 0.05, 0.05, grey(0.88))
	legs(k.wood, 4, 1.5, 2.5, 0.17)
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.26, 0), v2(0.42, 0.5), v2(0.2, 0.95), v2(0.28, 1.1) },
		12,
		cf(0, 3.15, 0),
		rgb(66, 96, 142)
	)
	for i = 1, 6 do
		local a = i * 2.4
		local top = v3(math.cos(a) * 0.55, 5 + (i % 3) * 0.25, math.sin(a) * 0.35)
		k.plain:tube({ v3(0, 4.1, 0), top }, 0.03, 4, rgb(92, 116, 70))
		k.plain:blob(v3(0.42, 0.3, 0.42), 1, cf(top), FRUIT[i % 4 + 1])
	end
end
local function pawn(b: B, x: number, y: number, z: number, h: number, c: Color3)
	local r = {
		0.001,
		0.3,
		0.32,
		0.32,
		0.22,
		0.15,
		0.12,
		0.13,
		0.17,
		0.21,
		0.2,
		0.11,
		0.09,
		0.13,
		0.16,
		0.165,
		0.145,
		0.09,
		0.001,
	}
	local at = { 0, 0, 0.03, 0.06, 0.1, 0.18, 0.3, 0.42, 0.55, 0.65, 0.67, 0.7, 0.73, 0.77, 0.82, 0.87, 0.93, 0.98, 1 }
	local prof = {}
	for i, k in r do
		table.insert(prof, v2(k * h, at[i] * h))
	end
	b:lathe(prof, 26, cf(x, y, z), c)
end
R.statue = function(k: Set)
	box(k.paint, 1.9, 0.4, 1.9, 0, 0.2, 0, 0.08)
	box(k.paint, 1.5, 2, 1.5, 0, 1.3, 0, 0.05)
	box(k.paint, 1.9, 0.3, 1.9, 0, 2.4, 0, 0.08)
	pawn(k.plain, 0, 2.55, 0, 4.1, rgb(222, 214, 196))
end
R.longtable = function(k: Set)
	box(k.wood, 10.4, 0.3, 4, 0, 2.85, 0, 0.09)
	box(k.wood, 9.4, 0.5, 3.1, 0, 2.5, 0, 0.05, grey(0.85))
	legs(k.wood, 10, 3.6, 2.6, 0.32)
	box(k.cloth, 9, 0.05, 1.5, 0, 3.03, 0, 0.01)
	for s = -1, 1, 2 do
		for i = -1, 1 do
			-- one chair is pulled out
			chair(k, i * 3, s * (if s == 1 and i == 0 then 3.7 else 2.75), if s == 1 then 0 else pi)
			plate(k.plain, i * 3, 3.02, s * 1.35, 0.6, false, rgb(66, 96, 142))
			cube(k.plain, 0.08, 0.04, 0.7, i * 3 + 0.8, 3.04, s * 1.35, rgb(190, 190, 200))
		end
		chair(k, s * 6.3, 0, s * pi / 2)
		turned(k.plain, s * 2.2, 0, 3, 1.1, 0.16, BRASS)
		k.plain:lathe({ v2(0.1, 0), v2(0.1, 0.9), v2(0.02, 1) }, 7, cf(s * 2.2, 4.1, 0), BONE)
	end
	fruit(k.plain, 0, 3.05, 0, 7, 0.8)
end
R.worktable = function(k: Set)
	box(k.wood, 8.6, 0.36, 4.6, 0, 3, 0, 0.09)
	box(k.paint, 7.6, 0.6, 3.8, 0, 2.55, 0, 0.05)
	legs(k.paint, 8.2, 4.2, 2.5, 0.34)
	for i = 0, 2 do
		knob(k.plain, -2.4 + i * 2.4, 2.55, -2, 0.1)
	end
	k.plain:blob(v3(1.7, 0.8, 0.9), 2, cf(-2, 3.5, 0.4) * ang(0, 0.4, 0), rgb(196, 138, 78))
	k.wood:tube({ v3(1.2, 3.35, -1), v3(3, 3.35, -0.4) }, 0.18, 8)
	fruit(k.plain, 1.9, 3.18, 1, 4, 0.6)
	box(k.wood, 1.6, 0.1, 1.1, -0.2, 3.23, -1, 0.03)
end
R.rugset = function(k: Set)
	box(k.wood, 4.6, 0.24, 2.8, 0, 1.6, 0, 0.08)
	legs(k.wood, 4.2, 2.5, 1.5, 0.18)
	for s = -1, 1, 2 do
		k.cloth:lathe(
			{ v2(0.001, 0.4), v2(0.95, 0.4), v2(1.1, 0.8), v2(1.05, 1.3), v2(0.8, 1.45), v2(0.001, 1.5) },
			14,
			cf(s * 3.4, 0, s * 1.2)
		)
		k.wood:lathe({ v2(0.001, 0), v2(0.8, 0), v2(0.9, 0.4), v2(0.001, 0.42) }, 12, cf(s * 3.4, 0, s * 1.2))
		plate(k.plain, s * 1.2, 1.74, -0.5, 0.36, false, rgb(166, 66, 52))
		k.plain:lathe(
			{ v2(0.001, 0.05), v2(0.14, 0.05), v2(0.22, 0.34), v2(0.18, 0.34), v2(0.001, 0.14) },
			10,
			cf(s * 1.2, 1.78, -0.5),
			BONE
		)
	end
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.34, 0), v2(0.5, 0.35), v2(0.3, 0.7), v2(0.12, 0.8), v2(0.001, 0.92) },
		12,
		cf(0, 1.74, 0.3),
		rgb(166, 66, 52)
	)
end
R.linens = function(k: Set)
	for s = -1, 1, 2 do
		k.wood:tube({ v3(s * 6.2, 0, 0), v3(s * 6.2, 7.8, 0) }, 0.18, 8)
		box(k.wood, 0.2, 0.2, 6.4, s * 6.2, 7.5, 0, 0.05)
		box(k.wood, 1.6, 0.24, 2.2, s * 6.2, 0.12, 0, 0.06)
	end
	for i = -1, 1 do
		local z = i * 2.6
		k.plain:tube({ v3(-6.2, 7.6, z), v3(0, 7.2, z), v3(6.2, 7.6, z) }, 0.03, 4, BONE)
		for j = 0, 1 do
			local x0 = -4.6 + j * 4.9 + i * 0.7
			if not (i == 0 and j == 1) then
				local rows, cols = 5, 10
				local grid = {}
				for r = 0, rows do
					grid[r] = {}
					for c = 0, cols do
						local x = x0 + c / cols * 3.9
						local y = 7.25 - r / rows * 5.3
						grid[r][c] = k.plain:vert(
							v3(x, y, z + math.sin(c * 1.3 + i) * 0.16 * (r / rows + 0.2)),
							rgb(226, 224, 218)
						)
					end
				end
				for r = 0, rows - 1 do
					for c = 0, cols - 1 do
						k.plain:quad(grid[r][c], grid[r + 1][c], grid[r + 1][c + 1], grid[r][c + 1])
						k.plain:quad(grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c], grid[r][c])
					end
				end
			end
		end
	end
end
R.plinth = function(k: Set)
	box(k.paint, 4.6, 0.5, 4.6, 0, 0.25, 0, 0.1)
	box(k.paint, 3.8, 1.4, 3.8, 0, 1.2, 0, 0.06)
	box(k.wood, 4.4, 0.3, 4.4, 0, 2, 0, 0.1)
	pawn(k.wood, 0, 2.1, 0, 5, WHITE)
end
R.stacks = function(k: Set)
	for z = -1, 1, 2 do
		for i = 0, 4 do
			for s = -1, 1, 2 do
				books(
					k.plain,
					s * 2.72 - 2.5,
					s * 2.72 + 2.4 - ((i + s) % 3) * 0.4,
					0.74 + i * 1.55,
					z * 1.8,
					1.3,
					i * 17 + s * 5 + z
				)
			end
		end
	end
	for i = 0, 5 do
		box(k.paint, 11, 0.16, 3.8, 0, 0.66 + i * 1.55, 0, 0.04)
	end
	for x = -1, 1 do
		box(k.paint, 0.28, 8.4, 4, x * 5.4, 4.2, 0, 0.05)
	end
	box(k.paint, 10.8, 8, 0.2, 0, 4.2, 0, 0.02, grey(0.6))
	box(k.paint, 11.3, 0.4, 4.3, 0, 8.5, 0, 0.1)
end
R.planter = function(k: Set)
	box(k.wood, 8.8, 1.5, 4.8, 0, 0.75, 0, 0.1)
	box(k.plain, 8.2, 0.2, 4.2, 0, 1.5, 0, 0.04, rgb(66, 48, 36))
	for i = 0, 2 do
		local x = -2.8 + i * 2.8
		k.plain:tube({ v3(x, 1.4, 0), v3(x + 0.2, 4 + (i % 2) * 0.8, 0.1) }, 0.16, 6, rgb(120, 86, 56))
		for j = 1, 8 do
			leaf(
				k.plain,
				cf(x + 0.2, 4 + (i % 2) * 0.8, 0.1) * ang(0, j * 2.4 + i, 0) * ang(0.6 - (j % 3) * 0.3, 0, 0),
				1.9,
				0.28,
				0.45,
				FELT[(i + j) % 3 + 1]
			)
		end
	end
	for j = 1, 16 do
		local x, z = -3.8 + (j * 0.618 % 1) * 7.6, -1.8 + (j * 0.383 % 1) * 3.6
		leaf(k.plain, cf(x, 1.5, z) * ang(0, j * 2.1, 0) * ang(1.1, 0, 0), 1.2, 0.14, 0.6, FELT[j % 3 + 1])
		if j % 3 == 0 then
			k.plain:blob(v3(0.4, 0.34, 0.4), 1, cf(x, 2.5, z), FRUIT[j % 4 + 1])
			k.plain:tube({ v3(x, 1.5, z), v3(x, 2.4, z) }, 0.03, 4, FELT[1])
		end
	end
end
R.tree = function(k: Set)
	local bark = rgb(92, 78, 74)
	k.plain:tube(Mesh.curve({ v3(0, 0, 0), v3(0.2, 3, 0.1), v3(-0.1, 6, 0) }, 4), function(t)
		return 0.7 - 0.35 * t
	end, 9, bark)
	for i = 0, 6 do
		local a = i * 2.4
		local y = 4.2 + i * 0.5
		local r = 3 - i * 0.18
		local tip = v3(math.cos(a) * r, y + 3.2, math.sin(a) * r)
		k.plain:tube(
			Mesh.curve({ v3(0, y, 0), v3(math.cos(a) * r * 0.5, y + 1.2, math.sin(a) * r * 0.5), tip }, 4),
			function(t)
				return 0.26 * (1 - t) + 0.05
			end,
			6,
			bark
		)
		for j = 1, 3 do
			local b2 = a + j * 1.7
			local q = v3(math.cos(a) * r * 0.6, y + 1.6, math.sin(a) * r * 0.6)
			k.plain:tube({ q, q + v3(math.cos(b2) * 1.2, 1.5, math.sin(b2) * 1.2) }, 0.06, 4, bark)
		end
	end
	k.plain:lathe({ v2(0.001, 0), v2(2.4, 0), v2(2.3, 0.3), v2(0.001, 0.36) }, 18, nil, rgb(96, 122, 82))
end

-- ---------------------------------------------------------------- lamps, key, table
local function shadeOf(b: B, r0: number, r1: number, h: number, at: CFrame)
	-- a pleated shade
	local rings = {}
	for i = 0, 3 do
		local t = i / 3
		local ring = {}
		for n = 0, 31 do
			local a = n / 32 * 2 * pi
			local r = (r0 + (r1 - r0) * t) * (if n % 2 == 0 then 1 else 0.95)
			table.insert(ring, at * v3(math.cos(a) * r, h * t, -math.sin(a) * r))
		end
		table.insert(rings, ring)
	end
	b:loft(rings, WHITE, false, false)
	local inner = {}
	for i = #rings, 1, -1 do
		table.insert(inner, rings[i])
	end
	b:loft(inner, WHITE, false, false)
end
R.wall_arm = function(k: Set)
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.5, 0), v2(0.44, 0.12), v2(0.2, 0.18), v2(0.001, 0.2) },
		14,
		cf(0, 0, 0.18) * ang(-pi / 2, 0, 0),
		BRASS
	)
	k.plain:tube(
		Mesh.curve({ v3(0, 0, 0.05), v3(0, -0.35, -0.5), v3(0, -0.15, -1), v3(0, 0.15, -1.05) }, 5),
		0.08,
		7,
		BRASS
	)
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.3, 0.04), v2(0.12, 0.16), v2(0.1, 0.5), v2(0.001, 0.5) },
		10,
		cf(0, 0.12, -1.05),
		BRASS
	)
	k.plain:tube({ v3(0.25, 0.25, -1.05), v3(0.25, -0.75, -1.05) }, 0.018, 4, BRASS)
	k.plain:blob(Vector3.one * 0.13, 1, cf(0.25, -0.8, -1.05), BRASS)
end
R.wall_shade = function(k: Set)
	shadeOf(k.cloth, 0.78, 0.46, 1.05, cf(0, 0.4, -1.05))
end
R.table_foot = function(k: Set)
	k.wood:lathe({
		v2(0.001, 0),
		v2(0.55, 0),
		v2(0.55, 0.12),
		v2(0.2, 0.26),
		v2(0.34, 0.6),
		v2(0.38, 0.8),
		v2(0.12, 1.05),
		v2(0.1, 1.5),
		v2(0.001, 1.5),
	}, 12)
	k.plain:tube({ v3(0.3, 1.5, -0.1), v3(0.3, 0.85, -0.1) }, 0.018, 4, BRASS)
	k.plain:blob(Vector3.one * 0.12, 1, cf(0.3, 0.8, -0.1), BRASS)
end
R.table_shade = function(k: Set)
	shadeOf(k.cloth, 1, 0.55, 1.15, cf(0, 1.2, 0))
end
R.floor_foot = function(k: Set)
	k.wood:lathe({
		v2(0.001, 0),
		v2(0.85, 0),
		v2(0.85, 0.16),
		v2(0.3, 0.34),
		v2(0.12, 0.6),
		v2(0.12, 2.6),
		v2(0.22, 2.8),
		v2(0.12, 3),
		v2(0.1, 5.4),
		v2(0.001, 5.4),
	}, 12)
	k.plain:tube({ v3(0.35, 5.4, -0.2), v3(0.35, 4.2, -0.2) }, 0.018, 4, BRASS)
	k.plain:blob(Vector3.one * 0.13, 1, cf(0.35, 4.15, -0.2), BRASS)
end
R.floor_shade = function(k: Set)
	shadeOf(k.cloth, 1.15, 0.6, 1.3, cf(0, 5.1, 0))
end
R.hanging = function(k: Set)
	shadeOf(k.cloth, 1.9, 0.5, 1.2, cf(0, -0.6, 0))
end
R.stand = function(k: Set)
	box(k.wood, 12.4, 0.34, 12.4, 0, 2.92, 0, 0.1)
	box(k.wood, 11, 0.8, 11, 0, 2.4, 0, 0.06, grey(0.82))
	legs(k.wood, 11.4, 11.4, 2.7, 0.42)
end
R.key = function(k: Set)
	local ring = {}
	for i = 0, 14 do
		local a = i / 14 * 2 * pi
		table.insert(ring, v3(math.cos(a) * 0.3, 1 + math.sin(a) * 0.3, 0))
	end
	k.plain:tube(ring, 0.07, 7, BRASS)
	k.plain:tube({ v3(0, 0.72, 0), v3(0, -0.55, 0) }, 0.07, 7, BRASS)
	k.plain:blob(v3(0.24, 0.16, 0.24), 1, cf(0, 0.66, 0), BRASS)
	box(k.plain, 0.3, 0.12, 0.09, 0.17, -0.48, 0, 0.02, BRASS)
	box(k.plain, 0.22, 0.1, 0.09, 0.13, -0.26, 0, 0.02, BRASS)
end
-- where the key waits: a small round table, a clock that ticks and a candle
R.keystand = function(k: Set)
	k.wood:lathe({
		v2(0.001, 0),
		v2(0.95, 0),
		v2(0.9, 0.18),
		v2(0.3, 0.4),
		v2(0.2, 1),
		v2(0.34, 1.5),
		v2(0.2, 2.2),
		v2(0.4, 2.7),
		v2(1.4, 2.82),
		v2(1.46, 3),
		v2(0.001, 3.02),
	}, 18)
	-- hook for the key
	k.plain:tube(Mesh.curve({ v3(0, 3, 0.35), v3(0, 4.5, 0.35), v3(0, 4.8, 0.1), v3(0, 4.6, -0.1) }, 5), 0.06, 6, BRASS)
	-- mantel clock
	box(k.wood, 0.95, 0.14, 0.6, -0.78, 3.08, 0.2, 0.03, nil, ang(0, 0.5, 0))
	k.wood:lathe(
		{ v2(0.001, 0), v2(0.44, 0), v2(0.44, 0.4), v2(0.001, 0.4) },
		16,
		cf(-0.78, 3.55, 0.2) * ang(0, 0.5, 0) * cf(0, 0, 0.2) * ang(-pi / 2, 0, 0)
	)
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.37, 0), v2(0.001, 0.03) },
		16,
		cf(-0.78, 3.55, 0.2) * ang(0, 0.5, 0) * cf(0, 0, -0.2) * ang(-pi / 2, 0, 0),
		BONE
	)
	-- candle
	k.plain:lathe(
		{ v2(0.001, 0), v2(0.34, 0), v2(0.36, 0.08), v2(0.14, 0.1), v2(0.13, 0.75), v2(0.02, 0.8) },
		10,
		cf(0.82, 3.02, 0.1),
		{ BRASS, BRASS, BRASS, BONE, BONE, BONE }
	)
end
R.stool = function(k: Set)
	k.wood:lathe({ v2(0.001, 1.5), v2(0.85, 1.5), v2(0.92, 1.6), v2(0.88, 1.75), v2(0.001, 1.78) }, 14)
	for i = 0, 2 do
		local a = i / 3 * 2 * pi
		k.wood:tube(
			{ v3(math.cos(a) * 0.5, 1.55, math.sin(a) * 0.5), v3(math.cos(a) * 0.8, 0, math.sin(a) * 0.8) },
			0.09,
			6
		)
	end
	k.plain:lathe({ v2(0.001, 1.78), v2(0.62, 1.78), v2(0.64, 1.8), v2(0.001, 1.81) }, 12, nil, BONE)
end
-- A curtain on a rod, tied back at the height of your hip. side: which end of the rod it hangs from.
local function drape(k: Set, side: number)
	local rows, cols = 9, 30
	local grid: { { number } } = {}
	for r = 0, rows do
		local t = r / rows
		local gather = 1 - 0.62 * math.exp(-((t - 0.66) / 0.2) ^ 2) - 0.12 * smoothly(t)
		local row = {}
		for c = 0, cols do
			local u = c / cols
			local fold = math.sin(u * 2 * pi * 4.5 + t * 1.5)
			local x = side * (1 - u * gather) * 2
			row[c + 1] =
				k.cloth:vert(v3(x, -t * 8, -0.12 - fold * (0.13 + 0.08 * t)), grey(0.72 + 0.28 * (fold * 0.5 + 0.5)))
		end
		grid[r + 1] = row
	end
	for r = 1, rows do
		for c = 1, cols do
			local a, b, d, e = grid[r][c], grid[r + 1][c], grid[r + 1][c + 1], grid[r][c + 1]
			k.cloth:quad(a, b, d, e)
			k.cloth:quad(e, d, b, a)
		end
	end
	k.plain:tube(
		{ v3(side * 1.98, -5.3, -0.36), v3(side * 1.3, -5.36, -0.42), v3(side * 1.1, -5.3, -0.1) },
		0.07,
		6,
		BRASS
	)
end
R.drape_l = function(k: Set)
	drape(k, -1)
end
R.drape_r = function(k: Set)
	drape(k, 1)
end
-- the little lift on floor 1: a housing, four posts, a wheel at the top
R.shaft = function(k: Set)
	box(k.wood, 2.8, 0.3, 2.8, 0, 0.15, 0, 0.06)
	for s = -1, 1, 2 do
		box(k.wood, 2.6, 1.7, 0.2, 0, 1.1, s * 1.2, 0.05)
		box(k.wood, 0.2, 1.7, 2.6, s * 1.2, 1.1, 0, 0.05)
		for z = -1, 1, 2 do
			box(k.wood, 0.17, 7.6, 0.17, s * 1.24, 4, z * 1.24, 0.04)
		end
		box(k.wood, 0.24, 0.24, 2.6, s * 1.2, 7.7, 0, 0.05)
		panel(k.wood, 1.8, 1.1, 0, 1.1, -1.34, grey(0.9))
	end
	box(k.wood, 2.9, 0.3, 2.9, 0, 7.95, 0, 0.08)
	box(k.wood, 2.7, 0.16, 2.7, 0, 1.98, 0, 0.04)
end
R.wheel = function(k: Set)
	k.plain:lathe(
		{ v2(0.12, -0.1), v2(0.5, -0.1), v2(0.62, -0.14), v2(0.56, 0), v2(0.62, 0.14), v2(0.5, 0.1), v2(0.12, 0.1) },
		18,
		ang(0, 0, pi / 2),
		BRASS
	)
	for i = 0, 2 do
		cube(k.plain, 0.24, 1, 0.1, 0, 0, 0, rgb(150, 104, 50), ang(i / 3 * pi, 0, 0))
	end
end
R.car = function(k: Set)
	box(k.wood, 1.9, 0.14, 1.9, 0, 0, 0, 0.04)
	k.cloth:blob(v3(1.1, 0.34, 1.1), 2, cf(0, 0.2, 0))
	for s = -1, 1, 2 do
		k.plain:tube(Mesh.curve({ v3(s * 0.85, 0, 0), v3(s * 0.85, 1.9, 0), v3(0, 2.4, 0) }, 4), 0.05, 6, BRASS)
	end
end

-- ---------------------------------------------------------------- small things, about a stud across
local F: { [string]: (B) -> () } = {}
F.thimble = function(b: B)
	b:lathe({ v2(0.3, 0), v2(0.34, 0.03), v2(0.2, 0.55), v2(0.12, 0.64), v2(0.001, 0.66) }, 14, nil, rgb(190, 188, 196))
end
F.tooth = function(b: B)
	b:blob(v3(0.5, 0.42, 0.42), 2, cf(0, 0.36, 0), BONE)
	for s = -1, 1, 2 do
		b:lathe({ v2(0.001, 0), v2(0.07, 0.08), v2(0.13, 0.3) }, 8, cf(s * 0.13, 0, 0), BONE)
	end
end
F.button = function(b: B)
	b:lathe(
		{ v2(0.001, 0), v2(0.4, 0), v2(0.44, 0.06), v2(0.4, 0.13), v2(0.32, 0.08), v2(0.001, 0.08) },
		18,
		nil,
		rgb(120, 46, 40)
	)
	for i = 0, 3 do
		cube(b, 0.07, 0.03, 0.07, (i % 2 - 0.5) * 0.2, 0.09, (i // 2 - 0.5) * 0.2, INK)
	end
end
F.matchbox = function(b: B)
	box(b, 0.9, 0.26, 0.6, 0, 0.13, 0, 0.02, rgb(170, 60, 44))
	box(b, 0.8, 0.18, 0.5, 0.34, 0.13, 0, 0.02, BONE)
	box(b, 0.34, 0.1, 0.4, 0.5, 0.24, 0, 0.04, rgb(84, 112, 150))
end
F.photograph = function(b: B)
	box(b, 0.8, 1, 0.05, 0, 0.5, 0, 0.01, BONE, ang(0.2, 0, 0))
	box(b, 0.62, 0.72, 0.05, 0, 0.55, -0.02, 0.01, rgb(96, 84, 76), ang(0.2, 0, 0))
end
F.spoon = function(b: B)
	b:blob(v3(0.34, 0.1, 0.5), 2, cf(0, 0.07, -0.4), rgb(196, 196, 206))
	b:tube({ v3(0, 0.07, -0.2), v3(0, 0.09, 0.6) }, 0.045, 6, rgb(196, 196, 206))
end
F.marble = function(b: B)
	b:blob(Vector3.one * 0.5, 2, cf(0, 0.25, 0), rgb(70, 120, 170))
	b:blob(v3(0.2, 0.52, 0.2), 2, cf(0, 0.25, 0) * ang(0.4, 0, 0.7), rgb(230, 190, 90))
end
F.bell = function(b: B)
	b:lathe({ v2(0.42, 0), v2(0.4, 0.05), v2(0.26, 0.26), v2(0.2, 0.5), v2(0.001, 0.56) }, 16, nil, BRASS)
	b:tube({ v3(0, 0.5, 0), v3(0, 1, 0) }, 0.06, 7, rgb(70, 46, 38))
end
F.shoe = function(b: B)
	b:blob(v3(0.4, 0.34, 0.9), 2, cf(0, 0.17, 0), rgb(150, 40, 44))
	b:tube({ v3(-0.17, 0.26, 0.1), v3(0, 0.44, 0.1), v3(0.17, 0.26, 0.1) }, 0.04, 5, rgb(150, 40, 44))
	cube(b, 0.24, 0.12, 0.2, 0, 0.06, 0.34, INK)
end
F.ticket = function(b: B)
	box(b, 0.9, 0.03, 0.46, 0, 0.03, 0, 0.005, rgb(222, 196, 142), ang(0, 0.4, 0))
	box(b, 0.12, 0.035, 0.46, 0, 0.03, 0, 0.005, rgb(160, 60, 48), ang(0, 0.4, 0))
end
F.letter = function(b: B)
	box(b, 1, 0.04, 0.66, 0, 0.03, 0, 0.005, BONE, ang(0, -0.3, 0))
	b:blob(v3(0.2, 0.08, 0.2), 1, cf(0, 0.06, 0), rgb(160, 40, 38))
end
F.pencil = function(b: B)
	b:tube({ v3(-0.5, 0.07, 0), v3(0.4, 0.07, 0.1) }, 0.07, 6, rgb(220, 160, 50))
	b:tube({ v3(0.4, 0.07, 0.1), v3(0.6, 0.07, 0.12) }, function(t)
		return 0.07 * (1 - t) + 0.005
	end, 6, BONE)
end
F.egg = function(b: B)
	b:blob(v3(0.52, 0.68, 0.52), 2, cf(0, 0.42, 0), rgb(200, 220, 226))
	b:lathe({ v2(0.001, 0), v2(0.26, 0), v2(0.12, 0.08), v2(0.26, 0.24) }, 12, nil, BRASS)
end
F.comb = function(b: B)
	box(b, 1, 0.08, 0.16, 0, 0.05, -0.16, 0.02, rgb(120, 70, 40))
	for i = 0, 11 do
		cube(b, 0.04, 0.06, 0.34, -0.46 + i * 0.084, 0.05, 0.08, rgb(120, 70, 40))
	end
end
F.spool = function(b: B)
	b:lathe({
		v2(0.001, 0),
		v2(0.3, 0),
		v2(0.3, 0.08),
		v2(0.14, 0.1),
		v2(0.14, 0.6),
		v2(0.3, 0.62),
		v2(0.3, 0.7),
		v2(0.001, 0.7),
	}, 14, nil, rgb(196, 150, 96))
	b:lathe({ v2(0.24, 0.11), v2(0.27, 0.35), v2(0.24, 0.59) }, 14, nil, rgb(170, 40, 44))
	b:tube(Mesh.curve({ v3(0.24, 0.2, 0), v3(0.5, 0.03, 0.1), v3(0.5, 0.03, 0.6) }, 4), 0.02, 4, rgb(170, 40, 44))
end
F.domino = function(b: B)
	box(b, 0.44, 0.88, 0.14, 0, 0.44, 0, 0.04, INK)
	for _, q in { { 0, 0.66 }, { -0.1, 0.3 }, { 0.1, 0.14 } } do
		cube(b, 0.08, 0.08, 0.02, q[1], q[2], -0.08, BONE)
	end
end
F.glove = function(b: B)
	b:blob(v3(0.5, 0.18, 0.6), 2, cf(0, 0.1, 0), rgb(72, 60, 72))
	for i = 0, 3 do
		b:tube(
			{ v3(-0.17 + i * 0.12, 0.1, -0.2), v3(-0.2 + i * 0.14, 0.12, -0.62 + math.abs(i - 1.4) * 0.06) },
			0.06,
			6,
			rgb(72, 60, 72)
		)
	end
	b:tube({ v3(0.2, 0.1, 0.1), v3(0.42, 0.12, -0.2) }, 0.06, 6, rgb(72, 60, 72))
end
F.moth = function(b: B)
	box(b, 1, 0.06, 0.8, 0, 0.04, 0, 0.01, BONE)
	for s = -1, 1, 2 do
		b:blob(v3(0.36, 0.04, 0.3), 1, cf(s * 0.2, 0.16, -0.08) * ang(0, s * 0.4, s * 0.25), rgb(150, 124, 92))
		b:blob(v3(0.24, 0.04, 0.22), 1, cf(s * 0.15, 0.14, 0.14) * ang(0, -s * 0.3, s * 0.2), rgb(120, 92, 70))
	end
	b:blob(v3(0.09, 0.09, 0.4), 1, cf(0, 0.13, 0), rgb(84, 62, 50))
	b:tube({ v3(0, 0.06, 0), v3(0, 0.44, 0) }, 0.015, 4, rgb(200, 200, 210))
end
F.candle = function(b: B)
	b:lathe({
		v2(0.001, 0),
		v2(0.3, 0),
		v2(0.32, 0.07),
		v2(0.15, 0.09),
		v2(0.16, 0.45),
		v2(0.24, 0.55),
		v2(0.1, 0.52),
		v2(0.001, 0.5),
	}, 12, nil, { BRASS, BRASS, BRASS, BONE, BONE, BONE, BONE, BONE })
	b:tube({ v3(0, 0.5, 0), v3(0.02, 0.64, 0) }, 0.02, 4, INK)
end
F.watch = function(b: B)
	b:lathe(
		{ v2(0.001, 0), v2(0.4, 0.02), v2(0.42, 0.08), v2(0.36, 0.13), v2(0.001, 0.12) },
		18,
		nil,
		{ BRASS, BRASS, BRASS, BONE, BONE }
	)
	cube(b, 0.03, 0.02, 0.26, 0, 0.14, -0.12, INK)
	b:tube(
		Mesh.curve({ v3(0, 0.05, -0.42), v3(0.3, 0.03, -0.6), v3(0.1, 0.03, -0.85), v3(0.6, 0.03, -0.8) }, 4),
		0.03,
		5,
		BRASS
	)
end
F.peg = function(b: B)
	b:lathe(
		{ v2(0.001, 0), v2(0.12, 0), v2(0.15, 0.5), v2(0.1, 0.62), v2(0.17, 0.75), v2(0.15, 0.9), v2(0.001, 0.98) },
		12,
		nil,
		rgb(214, 170, 116)
	)
	for s = -1, 1, 2 do
		cube(b, 0.06, 0.02, 0.02, s * 0.06, 0.8, -0.165, INK)
	end
end
F.glue = function(b: B)
	b:lathe({
		v2(0.001, 0),
		v2(0.3, 0),
		v2(0.34, 0.3),
		v2(0.28, 0.46),
		v2(0.3, 0.5),
		v2(0.24, 0.5),
		v2(0.2, 0.42),
		v2(0.001, 0.42),
	}, 14, nil, { INK, INK, INK, INK, INK, GLUE, GLUE, GLUE })
	b:tube({ v3(0, 0.4, 0), v3(0.36, 1, 0.1) }, 0.04, 6, rgb(170, 120, 70))
end
F.bulb = function(b: B)
	b:lathe({ v2(0.001, 0), v2(0.22, 0), v2(0.06, 0.1), v2(0.05, 0.5) }, 12, nil, BRASS)
	b:lathe({ v2(0.36, 0.42), v2(0.2, 0.8), v2(0.001, 0.8) }, 14, nil, rgb(250, 200, 120))
end
F.scrap = function(b: B)
	box(b, 0.9, 0.03, 0.7, 0, 0.04, 0, 0.005, rgb(120, 150, 120), ang(0, 0.5, 0.05))
	b:tube(
		Mesh.curve({ v3(-0.3, 0.09, -0.1), v3(0, 0.08, 0.15), v3(0.2, 0.08, -0.2), v3(0.4, 0.07, 0.1) }, 4),
		0.025,
		4,
		BONE
	)
end
for name, draw in F do
	R["find_" .. name] = function(k: Set)
		draw(k.plain)
	end
end

return Carve
