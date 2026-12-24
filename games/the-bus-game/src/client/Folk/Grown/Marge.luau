--!strict
--!native
--[[ Marge runs dispatch: an old bloodhound lady with style, 5.6 high (docs/people.md). Kind "hound", also known as "marge".
Mustard cardigan, tweed skirt, cat-eye glasses on beads, one ear behind the headset, and a chipped mug that never leaves her
left paw. She has her own small movements: knock on the glass, pull a cord, sip, push up her glasses, lift one ear. ]]
local folder = script.Parent.Parent
local Mesh = require(folder.Kit.Mesh)
local Carve = require(folder.Carve)
local Shape = require(folder.Shape)
local Dress = require(folder.Dress)
local Big = require(folder.Big)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, exp, clamp, max, min =
	math.sin, math.cos, math.pi, math.abs, math.exp, math.clamp, math.max, math.min
local hex, BLACK = Shape.hex, Shape.BLACK

local TAN, SADDLE, CREAM, SILVER = hex("C08F68"), hex("5A382E"), hex("F3E3CC"), hex("C9BEB8")
local WOOL, RIB, BLOUSE = hex("D9A032"), hex("B97F22"), hex("FBF0DC")
local TWEED, OX, ROSE, GOLD = hex("2F6E74"), hex("8E2F42"), hex("DE8C84"), hex("EBBE62")
local NAVY = hex("2B3654")

local HEAD: { Shape.Bump } = {}
local E: Shape.Eyes = { x = 0.33, y = 1.0, z = -0.58, size = v3(0.43, 0.41, 0.26), turn = 0.24, iris = 0.9, tip = 0 }

do
	table.insert(HEAD, Shape.bump(0, -0.3, -0.95, 0.4, 0.075)) -- the long muzzle
	Shape.pair(HEAD, 0.3, -0.66, -0.7, 0.27, 0.036) -- soft lips that hang
	Shape.pair(HEAD, 0.44, 0.14, -0.86, -0.06, 0.05) -- where the eyes lie
	Shape.pair(HEAD, 0.36, 0.5, -0.76, 0.045, 0.04) -- brows
	Shape.pair(HEAD, 0.8, -0.2, -0.45, 0.05, 0.08)
	table.insert(HEAD, Shape.bump(0, 1, 0.1, 0.05, 0.25))
end
local SKULL = Shape.skull(v3(1.36, 1.44, 1.34), cf(0, 0.88, 0.04), HEAD)
E.skull = SKULL

-- ---------------------------------------------------------------- the figure: shoulders, a waist, hips, a narrow skirt
local TOP = {
	{ 2.34, 0.4, 0.4, 0.05 }, -- her neck goes on inside the head
	{ 1.98, 0.44, 0.44, 0.02 },
	{ 1.76, 0.5, 0.5, 0.01 },
	{ 1.66, 0.86, 0.66 },
	{ 1.5, 1.3, 0.86, -0.01 },
	{ 1.22, 1.38, 1.1, -0.08 },
	{ 0.92, 1.2, 0.96, -0.02 },
	{ 0.66, 1.18, 0.94, 0.01 },
	{ 0.36, 1.44, 1.2, 0.02 },
	{ 0.06, 1.62, 1.38, 0.02 },
	{ -0.02, 1.5, 1.28, 0.02 },
}
local SKIRT = {
	{ 0.34, 1.3, 1.08, 0.02 },
	{ 0.0, 1.5, 1.28, 0.02 },
	{ -0.35, 1.44, 1.26, 0.01 },
	{ -0.72, 1.24, 1.14 },
	{ -0.98, 1.12, 1.06, -0.01 },
	{ -1.0, 0.8, 0.8 },
}

local function top(): BasePart?
	local b = Mesh.new()
	local s = Carve.flow(Carve.slices(TOP), 3)
	Carve.skin(b, s, 32, WOOL)
	-- the cardigan is open down to the waist: a cream blouse, above it her throat
	local function gap(y: number): number
		return if y > 0.66 then 0.2 + 0.42 * clamp((y - 0.66) / 0.95, 0, 1) else 0.05
	end
	for i, p in b.p do
		local a = abs(math.atan2(p.X, -(p.Z - 0.02)))
		if p.Y > 1.7 then
			b.c[i] = TAN:Lerp(CREAM, clamp(1 - a * 0.7, 0, 0.8))
		elseif a < gap(p.Y) - 0.03 and p.Y > 0.6 then
			b.c[i] = BLOUSE
		end
	end
	b:shade({ low = 0.88, high = 1.05, grain = 0.02, under = 0.2 })
	local from = #b.p
	local function at(y: number, a: number, out: number): CFrame
		return Dress.on(s, y, a, out)
	end
	-- its ribbed edge runs up one side, round the neck and down the other
	local edge = {}
	for i = 0, 16 do
		local y = 0.06 + 1.62 * (i / 16)
		edge[i + 1] = at(y, gap(y), 0.03).Position
	end
	for i = 1, 7 do
		local a = gap(1.68) + (2 * pi - 2 * gap(1.68)) * i / 8
		table.insert(edge, at(1.69 + 0.04 * sin(i / 8 * pi), a, 0.035).Position)
	end
	for i = 16, 0, -1 do
		local y = 0.06 + 1.62 * (i / 16)
		table.insert(edge, at(y, -gap(y), 0.03).Position)
	end
	b:tube(edge, 0.05, 7, RIB)
	Shape.ring(b, 0.05, 0.8, 0.68, 0.062, RIB, 0.02, 0, 7)
	for i = 0, 2 do
		Shape.button(b, at(0.56 - i * 0.2, 0.0, 0.055), 0.058, hex("6B3B28"))
	end
	-- pockets, a handkerchief in one of them
	for side = -1, 1, 2 do
		local p = at(0.3, side * 0.66, 0.03)
		b:box(v3(0.36, 0.3, 0.05), 0.02, p, WOOL:Lerp(BLACK, 0.05))
		b:box(v3(0.38, 0.07, 0.07), 0.025, p * cf(0, 0.14, 0), RIB)
	end
	local cloth = at(0.52, 0.66, 0.03)
	for i = -1, 1 do
		b:blob(v3(0.13, 0.17, 0.05), 2, cloth * cf(i * 0.07, abs(i) * -0.03, 0) * ang(0, 0, -i * 0.35), hex("F4C9C2"))
	end
	-- a soft bow at her throat
	local knot = at(1.6, 0, 0.09)
	Dress.bow(b, knot * cf(0, 0, -0.02), OX, 1.25)
	for side = -1, 1, 2 do
		b:tube(
			Mesh.curve({
				knot * v3(side * 0.03, -0.03, 0),
				knot * v3(side * 0.08, -0.18, -0.03),
				knot * v3(side * 0.13, -0.4, 0.02),
			}, 4),
			function(t)
				return 0.035 + 0.035 * t
			end,
			6,
			OX
		)
	end
	-- a pencil in the other pocket, where no sleeve can get at it
	local p = at(0.62, -0.6, 0.012) * ang(0, 0, 0.16)
	b:tube({ p * v3(0, -0.3, 0.02), p * v3(0, 0.28, -0.03) }, 0.032, 6, hex("4C93A8"))
	b:tube({ p * v3(0, 0.28, -0.03), p * v3(0, 0.35, -0.036) }, 0.034, 6, ROSE)
	b:tube({ p * v3(0, -0.3, 0.02), p * v3(0, -0.41, 0.03) }, function(t)
		return 0.03 * (1 - t) + 0.004
	end, 6, hex("F3D7A6"))
	Shape.plain(b, from)
	return Shape.wear(b, "Cardigan", "knit", 2.4)
end

local function skirt(): BasePart?
	local b = Mesh.new()
	local s = Carve.flow(Carve.slices(SKIRT), 3)
	Carve.skin(b, s, 28, TWEED)
	b:shade({ low = 0.84, high = 1.04, grain = 0.02, under = 0.25 })
	local from = #b.p
	-- a pleat at the side, stitched, with two small buttons
	local fold = {}
	for i = 0, 6 do
		fold[i + 1] = Dress.on(s, -0.3 - i * 0.115, 0.55, 0.012).Position
	end
	b:tube(fold, 0.02, 5, TWEED:Lerp(BLACK, 0.4))
	Shape.button(b, Dress.on(s, -0.32, 0.62, 0.012), 0.045, GOLD)
	Shape.button(b, Dress.on(s, -0.46, 0.63, 0.012), 0.045, GOLD)
	Shape.plain(b, from)
	return Shape.wear(b, "Skirt", "plaid", 2)
end

-- a small enamel bus on her collar bone
local function brooch(): BasePart?
	local b = Mesh.new()
	local s = Carve.flow(Carve.slices(TOP), 3)
	local p = Dress.on(s, 1.3, 0.72, 0.012)
	b:box(v3(0.36, 0.22, 0.05), 0.022, p, NAVY)
	b:box(v3(0.31, 0.09, 0.05), 0.015, p * cf(0, 0.045, -0.014), CREAM)
	b:box(v3(0.31, 0.055, 0.05), 0.012, p * cf(0, -0.02, -0.014), hex("F2B632"))
	b:box(v3(0.31, 0.035, 0.05), 0.01, p * cf(0, -0.062, -0.014), hex("2F8A84"))
	for i = -1, 1 do
		b:box(v3(0.065, 0.05, 0.05), 0.012, p * cf(i * 0.092, 0.048, -0.02), hex("7FB5CC"))
	end
	for i = -1, 1, 2 do
		b:blob(v3(0.085, 0.085, 0.05), 2, p * cf(i * 0.092, -0.105, -0.012), hex("3A2A30"))
	end
	return Shape.shine(b, "Brooch", 0.08)
end

-- ---------------------------------------------------------------- arms and legs: slim, with small paws and proper shoes
local function upper(): BasePart?
	local b = Mesh.new()
	Carve.limb(b, 0.8, 0.2, 0.175, 0.16, WOOL)
	return Shape.wear(b, "Arm", "knit", 2.4)
end
local function fore(): BasePart?
	local b = Mesh.new()
	Carve.limb(b, 0.58, 0.165, 0.16, 0.12, TAN)
	-- the sleeve is pushed up to the elbow
	Carve.limb(b, 0.22, 0.18, 0.185, 0.165, WOOL)
	Shape.ring(b, -0.22, 0.148, 0.148, 0.05, RIB, 0, 0, 8)
	local from = #b.p
	Shape.ring(b, -0.58, 0.118, 0.118, 0.022, GOLD, 0, 0, 5)
	b:blob(v3(0.26, 0.32, 0.29), 3, cf(0, -0.78, 0), TAN:Lerp(CREAM, 0.35))
	b:blob(v3(0.1, 0.2, 0.1), 2, cf(0, -0.74, -0.15) * ang(0.5, 0, 0), TAN:Lerp(CREAM, 0.35))
	for i = -1, 1 do -- small painted nails
		b:blob(v3(0.045, 0.06, 0.03), 1, cf(0, -0.925, i * 0.075), OX)
	end
	Shape.plain(b, from)
	return Shape.wear(b, "Arm", "knit", 2.4)
end
local STOCKING = hex("B0806A")
local function thigh(): BasePart?
	local b = Mesh.new()
	Carve.limb(b, 0.92, 0.24, 0.2, 0.16, STOCKING)
	return Shape.felt(b, "Leg")
end
local function shin(): BasePart?
	local b = Mesh.new()
	Carve.limb(b, 0.78, 0.155, 0.17, 0.095, STOCKING)
	-- court shoes with a small heel
	b:blob(v3(0.25, 0.2, 0.62), 3, cf(0, -0.845, -0.14) * ang(-0.14, 0, 0), OX, function(d)
		return if d.Y > 0.25 and d.Z < 0.2 then 0.86 else 1
	end)
	b:tube({ v3(0, -0.78, 0.11), v3(0, -0.93, 0.1) }, function(t)
		return 0.075 - 0.02 * t
	end, 8, OX:Lerp(BLACK, 0.3))
	b:blob(v3(0.24, 0.05, 0.4), 2, cf(0, -0.925, -0.24), OX:Lerp(BLACK, 0.35))
	b:blob(v3(0.12, 0.07, 0.05), 2, cf(0, -0.79, -0.33) * ang(-0.5, 0, 0), GOLD)
	return Shape.felt(b, "Shoe")
end

-- ---------------------------------------------------------------- the head
local function head(): BasePart?
	local b = Mesh.new()
	Shape.sculpt(b, SKULL.size, 4, SKULL.at, SKULL.bumps, function(d)
		local col = TAN
		-- a dark saddle over crown and back, parted in the middle of the forehead
		local part = 0.16 * exp(-(d.X * d.X) / 0.012)
		col = col:Lerp(SADDLE, clamp((d.Y - 0.42 - part + max(0, d.Z) * 1.5) * 4, 0, 1))
		-- age: cream around mouth and eyes, a breath of silver between
		local m = Shape.near(d, v3(0, -0.5, -0.86).Unit, 0.13) * 1.5
		for s = -1, 1, 2 do
			m += Shape.near(d, v3(s * 0.46, 0.1, -0.86).Unit, 0.05) * 0.7
		end
		col = col:Lerp(CREAM, clamp((m - 0.4) * 2, 0, 1))
		col = col:Lerp(SILVER, 0.5 * Shape.near(d, v3(0, 0.42, -0.9).Unit, 0.03))
		-- two soft folds between the brows
		for s = -1, 1, 2 do
			col = col:Lerp(SADDLE, 0.4 * Shape.near(d, v3(s * 0.07, 0.36, -0.93).Unit, 0.0016))
			-- shadows under the eyes: she has seen every storm
			local under = v3(s * 0.45, -0.12, -0.88).Unit
			col = col:Lerp(hex("A7776A"), clamp(0.5 - abs(Shape.near(d, under, 0.03) - 0.62) * 3.2, 0, 0.45))
			col = col:Lerp(hex("DE7C70"), clamp(Shape.near(d, v3(s * 0.76, -0.26, -0.6).Unit, 0.026) * 0.75, 0, 0.7))
		end
		return col
	end)
	-- freckles where her whiskers would be
	for s = -1, 1, 2 do
		for i = 0, 3 do
			b:blob(
				Vector3.one * 0.028,
				1,
				Shape.spot(SKULL, s * (0.19 + (i % 2) * 0.085), 0.5 - (i // 2) * 0.075),
				SADDLE:Lerp(TAN, 0.3)
			)
		end
	end
	Shape.fur(b, TAN:Lerp(SADDLE, 0.4), 0.2)
	return Shape.felt(b, "Head")
end

local function nose(): BasePart?
	local b = Mesh.new()
	b:blob(v3(0.33, 0.23, 0.22), 3, cf(0, 0.64, -0.93), hex("3C2830"), function(d)
		return 1 - 0.28 * max(0, -d.Y) * abs(d.X) * 1.4
	end)
	Shape.gloss(b, 0, v3(0, 0.64, -0.93), v3(0.33, 0.23, 0.22), 0.36)
	return Shape.shine(b, "Nose", 0.06)
end

-- One ear: a long soft lobe, puffed like a bob, the tip turned under. The other way it lies behind the headset
local function ear(s: number, back: boolean): BasePart?
	local b = Mesh.new()
	local spine = if back
		then {
			v3(0, 0.04, 0),
			v3(s * 0.12, -0.04, 0.16),
			v3(s * 0.17, -0.4, 0.3),
			v3(s * 0.1, -0.85, 0.36),
			v3(s * 0.04, -1.16, 0.32),
			v3(s * 0.02, -1.32, 0.27),
		}
		else {
			v3(0, 0.06, 0),
			v3(s * 0.2, 0.02, -0.02),
			v3(s * 0.33, -0.3, -0.05),
			v3(s * 0.35, -0.76, -0.1),
			v3(s * 0.24, -1.1, -0.17),
			v3(s * 0.12, -1.26, -0.22),
		}
	local n = if back then v3(s * 0.75, 0.1, 0.65) else v3(s * 0.82, 0.1, -0.56)
	local path = Mesh.curve(spine, 7)
	local rows, cols = {}, {}
	for i, p in path do
		local t = (i - 1) / (#path - 1)
		local d = (path[min(i + 1, #path)] - path[max(i - 1, 1)]).Unit
		local at = CFrame.lookAt(p, p + d, n)
		local round = clamp((t - 0.74) / 0.26, 0, 1)
		local w = (0.32 + 0.5 * sin(pi * min(1, t * 0.72)) ^ 1.2) * math.sqrt(max(0.012, 1 - round * round))
		local h = (0.17 + 0.13 * sin(pi * t)) * math.sqrt(max(0.012, 1 - round * round))
		rows[i] = Mesh.ring(at, w, h, 16)
		-- chestnut, lighter where it swings out, silver at the tip
		cols[i] = SADDLE:Lerp(TAN, 0.2 * sin(pi * t) ^ 2):Lerp(SILVER, clamp((t - 0.6) * 1.5, 0, 0.55))
	end
	b:loft(rows, cols, true, true)
	b:shade({ low = 0.92, high = 1.06, grain = 0.03, under = 0.1 })
	return Shape.felt(b, "Ear")
end

-- ---------------------------------------------------------------- glasses, beads, headset
local function glasses(): BasePart?
	local b = Mesh.new()
	local y = E.y - 0.015
	local function rim(s: number, t: number): Vector3
		-- the outer upper corner sweeps up: cat eyes
		local c, q = cos(t), sin(t)
		local wing = max(0, c) ^ 3 * max(0, q + 0.35)
		return cf(s * E.x, y, E.z)
			* ang(0, -s * E.turn, 0)
			* v3(s * (0.285 * c + 0.1 * wing), 0.245 * q + 0.17 * wing, -0.235 + 0.05 * max(0, c) ^ 2)
	end
	for s = -1, 1, 2 do
		local line = {}
		for i = 0, 30 do
			line[i + 1] = rim(s, i / 30 * 2 * pi)
		end
		b:tube(line, function(t)
			return 0.02 + 0.026 * max(0, sin(t * 2 * pi)) ^ 0.8
		end, 7, OX)
		local tip = rim(s, 0.62)
		for i = 0, 2 do
			b:blob(Vector3.one * (0.05 - i * 0.008), 1, cf(rim(s, 0.75 + i * 0.22) + v3(0, 0.012, -0.03)), GOLD)
		end
		-- the arms of the glasses run along the head, and the beads hang from them, down her cheek and round behind
		local z2 = 0.04
		local behind = v3(s * (Shape.beside(SKULL, 1.08, z2) + 0.02), 1.08, z2)
		b:tube(
			Mesh.curve({
				tip + v3(0, -0.01, 0.01),
				v3(s * (Shape.beside(SKULL, 1.1, -0.34) + 0.05), 1.1, -0.34),
				v3(s * (Shape.beside(SKULL, 1.09, -0.14) + 0.03), 1.09, -0.14),
				behind,
			}, 4),
			0.024,
			6,
			OX
		)
		local function by(h: number, z: number): Vector3
			return v3(s * max(0.3, Shape.beside(SKULL, h, z) + 0.05), h, z)
		end
		local chain = Mesh.curve({
			by(1.0, -0.12),
			by(0.72, -0.2),
			by(0.44, -0.1),
			by(0.22, 0.02),
			v3(s * 0.34, 0.08, 0.16),
			v3(s * 0.2, 0.02, 0.32),
			v3(0, 0.0, 0.36),
		}, 5)
		for i, p in chain do
			local big = i % 4 == 0
			b:blob(
				Vector3.one * (if big then 0.085 else 0.052),
				if big then 2 else 1,
				cf(p),
				if big then hex("D9604B") elseif i % 2 == 0 then GOLD else CREAM
			)
		end
	end
	local arch = v3(0, y + 0.1, Shape.front(SKULL, 0, y + 0.1) - 0.035)
	b:tube(
		Mesh.curve({
			rim(-1, pi - 0.3),
			arch + v3(-0.09, -0.012, 0.004),
			arch,
			arch + v3(0.09, -0.012, 0.004),
			rim(1, pi - 0.3),
		}, 3),
		0.026,
		6,
		OX
	)
	return Shape.shine(b, "Glasses", 0.1)
end

local function headset(): BasePart?
	local b = Mesh.new()
	local band = {}
	for i = 0, 20 do
		local a = i / 20 * pi
		band[i + 1] = v3(cos(a) * 0.76, 0.96 + sin(a) * 0.72, 0.1)
	end
	b:tube(band, 0.036, 7, GOLD)
	b:tube(band, function(t)
		return 0.02 + 0.045 * sin(t * pi) ^ 6
	end, 8, NAVY)
	-- the cup sits on her right ear hole; the other end is only a small pad
	local cup = cf(0.76, 0.9, 0.08) * ang(0, 0, pi / 2)
	b:blob(v3(0.5, 0.16, 0.5), 3, cup, hex("4A5878"))
	b:blob(v3(0.4, 0.14, 0.4), 3, cup * cf(0, -0.09, 0), NAVY)
	b:blob(v3(0.2, 0.08, 0.2), 2, cup * cf(0, -0.16, 0), GOLD)
	b:blob(v3(0.12, 0.26, 0.26), 2, cf(-0.75, 0.96, 0.1), NAVY)
	local boom = Mesh.curve({
		v3(0.84, 0.82, 0.02),
		v3(0.88, 0.56, -0.24),
		v3(0.72, 0.36, -0.66),
		v3(0.36, 0.26, -0.98),
	}, 5)
	b:tube(boom, 0.02, 6, GOLD)
	b:blob(v3(0.13, 0.12, 0.12), 2, cf(0.34, 0.26, -1.0), hex("33303C"))
	return Shape.shine(b, "Headset", 0.1)
end

local function mug(): BasePart?
	local b = Mesh.new()
	local c = hex("F7EEDD")
	b:lathe(
		{
			Vector2.new(0, -0.2),
			Vector2.new(0.13, -0.2),
			Vector2.new(0.165, -0.17),
			Vector2.new(0.175, 0.14),
			Vector2.new(0.19, 0.19),
			Vector2.new(0.165, 0.19),
			Vector2.new(0.15, 0.1),
			Vector2.new(0, 0.1),
		},
		20,
		nil,
		{
			c,
			c,
			c,
			c,
			hex("2F6E74"),
			hex("2F6E74"),
			hex("4A2A1E"),
			hex("4A2A1E"),
		}
	)
	local handle = {}
	for i = 0, 10 do
		local a = -pi / 2 + i / 10 * pi
		handle[i + 1] = v3(-0.165 - cos(a) * 0.12, sin(a) * 0.105, 0)
	end
	b:tube(handle, 0.028, 7, c)
	Shape.grip(b, cf(-0.285, 0, 0) * ang(0, pi / 2, 0), 0.03, TAN:Lerp(CREAM, 0.35), 3, 0.042)
	-- a paw print, a stripe, and the chip in the rim that she turns away from visitors
	Shape.ring(b, -0.1, 0.172, 0.172, 0.014, hex("D9604B"), 0, 0, 5)
	b:blob(v3(0.1, 0.085, 0.02), 2, cf(0.02, 0.02, -0.176), hex("D9604B"))
	for i = -1, 1 do
		b:blob(v3(0.036, 0.045, 0.02), 1, cf(0.02 + i * 0.045, 0.085 - abs(i) * 0.012, -0.178), hex("D9604B"))
	end
	b:blob(v3(0.09, 0.07, 0.07), 1, cf(0.13, 0.185, -0.12), hex("B79C86"))
	return Shape.shine(b, "Mug", 0.04)
end

-- ---------------------------------------------------------------- how she moves
local function hill(t: number, edge: number): number
	local k = clamp(min(t / edge, (1 - t) / edge), 0, 1)
	return k * k * (3 - 2 * k)
end
local function place(self: any, at: Vector3?, or_: Vector3): Vector3
	local body = self.J.body
	return if at and body then (body :: CFrame):PointToObjectSpace(at) else or_
end

local BITS: { [string]: (self: any, P: any, u: number, t: number, before: number, sh: Vector3) -> () } = {}
-- three knocks with a knuckle on the glass, a look over the glasses, one finger: off you go
function BITS.knock(self, P, u, _, before)
	local k = hill(u / 0.62, 0.22)
	local spot = place(self, self.knockAt, v3(0.42, 1.62, -1.42))
	local w = clamp((u - 0.14) / 0.34, 0, 1) * 3
	local tap = if u > 0.14 and u < 0.48 then abs(sin(w * pi)) else 0
	if u < 0.62 then
		P.R = P.R:Lerp(spot + v3(0, 0, 0.3 - 0.3 * tap), k)
		P.poleR = v3(0.9, -0.5, 0.1)
		P.bow -= 0.1 * k
		P.quick = 420
		P.pitch -= 0.1 * k
		P.gazeYaw, P.gazePitch = 0, -0.12
		P.shut, P.browUp = 0.12, 0.7 * k
	else
		local e = hill((u - 0.62) / 0.38, 0.3)
		P.R = P.R:Lerp(v3(0.78 + 0.22 * sin((u - 0.62) * 50), 1.86, -0.62), e)
		P.poleR = v3(1, -0.4, 0)
		P.earUp, P.mouth = e, "smirk"
		P.tilt += 0.05 * e
	end
	local n = (w + 0.5) // 1
	local m = (clamp((before - 0.14) / 0.34, 0, 1) * 3 + 0.5) // 1
	if n > m and n <= 3 then
		self.tools.noise("marge_glass", self:head().Position)
	end
end
-- up to the cord, a short pull, click
function BITS.cord(self, P, u, _, before)
	local spot = place(self, self.cordAt, v3(0.62, 2.95, -0.72))
	local up = hill(u, 0.3)
	local pull = if u < 0.46 then 0 elseif u < 0.62 then sin((u - 0.46) / 0.16 * pi) else 0
	P.R = P.R:Lerp(spot - v3(0, 0.42 * pull, 0), up)
	P.poleR = v3(1, -0.2, 0.2)
	P.quick = 200
	P.rise += 0.1 * up - 0.14 * pull
	P.pitch += 0.34 * up * (1 - pull)
	P.gazeYaw, P.gazePitch = 0.1, 0.4 * up
	P.shut, P.browUp = 0.12, 0.6 * up
	if before < 0.52 and u >= 0.52 then
		self.tools.noise("marge_cord", self:head().Position)
		local done = self.cordDone
		self.cordDone = nil
		if done then
			task.spawn(done)
		end
	end
	if u > 0.7 then
		P.mouth = "small"
		P.down += 0.05 * hill((u - 0.7) / 0.3, 0.4) -- a sigh
	end
end
function BITS.drink(self, P, u, _, before)
	local k = hill(u, 0.26)
	P.drink = k
	P.pitch += 0.2 * k
	P.shut = max(P.shut, k)
	P.gazeYaw, P.gazePitch = 0, 0.05
	P.mouth = "small"
	if before < 0.3 and u >= 0.3 then
		self:say("sip", 0.5)
	end
end
function BITS.specs(_, P, u)
	-- pushes them up with one finger, and looks at you through them
	local k = hill(u, 0.3)
	P.R = P.R:Lerp(v3(0.1, 2.72, -1.05), k)
	P.poleR = v3(1, -0.6, 0)
	P.pitch -= 0.12 * k
	P.shut = max(P.shut, if u > 0.35 and u < 0.55 then 1 else 0.2)
	P.gazeCam = u > 0.5
	P.browUp = 0.4 * k
end
function BITS.ear(self, P, u, _, before)
	-- pleased. Only one ear says so
	local k = hill(u, 0.16)
	P.earUp = k
	P.roll += 0.1 * k
	P.browUp, P.mouth = 0.45 * k, "smirk"
	P.shut = max(0.3 * k, P.shut)
	if before < 0.08 and u >= 0.08 then
		self:say("hm", 0.6)
	end
end
function BITS.note(_, P, u, t)
	-- listens to the headset: paw on the cup, eyes to the side
	local k = hill(u, 0.16)
	P.R = P.R:Lerp(v3(0.86, 2.62, -0.1), k)
	P.poleR = v3(1, -0.7, -0.2)
	P.roll -= 0.13 * k
	P.gazeYaw, P.gazePitch = -0.55, 0.2
	P.shut = 0.35
	P.pitch += 0.05 * sin(t * 3) * k
end
function BITS.sigh(self, P, u, _, before)
	local k = hill(u, 0.35)
	P.pitch -= 0.16 * k
	P.down += 0.07 * k
	P.shut = max(P.shut, 0.85 * k)
	P.mouth = "small"
	if before < 0.3 and u >= 0.3 then
		self:say("sigh", 0.6)
	end
end

local rig = Big.rig({
	hip = 1.86,
	neck = v3(0, 1.88, -0.02),
	shoulder = v3(0.62, 1.5, -0.02),
	arm = 0.8,
	foreLong = 0.8,
	leg = { x = 0.24, long = 0.92, shin = 0.94 },
	eyes = E,
	mouth = v3(0, 0.415, -0.945),
	nose = v3(0, 0.64, -1.0),
	brow = v3(0.35, 1.36, -0.7),
	face = 1.0,
	rest = "smirk",
	stride = 1.25,
	swing = 0.42,
	bob = 0.07,
	waddle = 0.09,
	dangle = {
		earL = {
			parent = "head",
			at = cf(-0.5, 1.4, 0.02),
			stiff = 70,
			damp = 8,
			gain = 1,
			droop = 0.12,
			hang = true,
			lift = 1.75,
			side = -1,
		},
		earR = {
			parent = "head",
			at = cf(0.46, 1.36, 0.24),
			stiff = 60,
			damp = 7,
			gain = 1,
			droop = 0.08,
			hang = true,
			side = 1,
		},
	},
})

local ON: Shape.On = { skull = SKULL, at = v3(0, 0.415, -0.945), high = 0.72, line = 0.58 }
local MOUTHS = Shape.mouths(0.38, false, hex("7A2B3A"), OX:Lerp(ROSE, 0.25), ON)
MOUTHS.smirk = function()
	local b = Mesh.new()
	local p = {}
	for i = -8, 8 do
		local t = i / 8
		-- one corner is always a little higher than the other
		p[i + 9] = v3(t * 0.21, -0.03 + 0.055 * t * t + 0.035 * t, 0)
	end
	b:tube(p, function(t)
		return 0.012 + 0.016 * sin(t * pi)
	end, 6, OX:Lerp(ROSE, 0.25))
	Shape.lip(b, ON, -0.03)
	Shape.lay(b, ON)
	return Shape.shine(b, "Mouth", 0)
end

-- the mug seen from the paw that holds its handle; how it is turned; how far it tips when she drinks
local MUG, TURN, TIP = v3(0.3, 0.0, 0), 0.55, 0.26
local marge = {
	kind = "hound",
	voice = "hound",
	looks = 1,
	rig = rig,
	bits = BITS,
	long = { knock = 3.2, cord = 2.3, drink = 3, specs = 1.7, ear = 2.4, note = 3.4, sigh = 2.6 },
	idle = function(self: any, r: number)
		self:start(
			if r < 0.36
				then "drink"
				elseif r < 0.56 then "note"
				elseif r < 0.72 then "specs"
				elseif r < 0.86 then "ear"
				else "sigh"
		)
	end,
	extra = function(self: any, P: any, _: number)
		local t: number = self.t
		-- tired lids, one hip out, the mug at her shoulder
		local surprised = self.surprise > 0
		P.shut = if surprised then P.shut else max(P.shut, 0.2)
		P.still = false
		local way = if (t * 0.07 + self.n * 0.3) % 1 < 0.5 then 1 else -1
		self.lean2 = (self.lean2 or 0) + (way - (self.lean2 or 0)) * 0.02
		local hip: number = self.lean2
		if self.pace < 0.2 then
			P.side += 0.07 * hip
			P.tilt -= 0.045 * hip
			P.roll += 0.05 * hip
		end
		local d: number = P.drink or 0
		local rest = v3(-0.52, 1.22 + 0.015 * sin(t * 1.3), -0.78)
		local J = self.J
		local lips = v3(0, 2.3, -1.0)
		if J.mouth and J.body then
			lips = (J.body :: CFrame):PointToObjectSpace((J.mouth :: CFrame).Position)
		end
		-- from the paw to the edge of the mug that is nearest to her
		local edge = ang(TIP, 0, 0) * (ang(0, TURN, 0) * MUG + v3(0, 0.185, 0.15))
		P.L = rest:Lerp(lips - edge - v3(0, 0.085, 0.01), d) -- the edge lies under her lip
		self.tip = d
		P.drink = nil
		local talking: number = self.talking or 0
		if not self.bit and self.waving <= 0 and self.pace < 0.2 then
			if talking > 0 then
				-- an open paw that turns over while she explains
				P.R = v3(0.72 + 0.12 * sin(t * 2.1), 1.16 + 0.16 * sin(t * 3.4), -0.72)
				P.poleR = v3(0.8, -0.8, 0.3)
			elseif hip > 0 then
				-- a paw under the elbow of the other arm
				P.R = v3(-0.26, 0.9, -0.66)
				P.poleR = v3(1, -0.6, 0)
			else
				P.R = v3(0.74, 0.44, -0.1) -- on her hip
				P.poleR = v3(1, 0.1, 0.45)
			end
		end
	end,
	after = function(self: any)
		local J = self.J
		local arm: CFrame? = J.foreL
		if arm then
			-- the mug stays upright, whatever the arm does
			local flat = J.body.Rotation
			J.own = cf(arm * v3(0, -0.8, 0)) * flat * ang((self.tip or 0) * TIP, 0, 0) * ang(0, TURN, 0) * cf(MUG)
		end
	end,
	jobs = function()
		local function job(key: string, make: () -> BasePart?): Shape.Job
			return { key = "marge" .. key, make = make }
		end
		local lid = TAN:Lerp(CREAM, 0.35)
		return {
			body = job("top", top),
			body_skirt = job("skirt", skirt),
			body_brooch = job("brooch", brooch),
			arm = job("arm", upper),
			fore = job("fore", fore),
			leg = job("leg", thigh),
			shin = job("shin", shin),
			head = job("head", head),
			head_nose = job("nose", nose),
			head_glasses = job("glasses", glasses),
			head_set = job("set", headset),
			own = job("mug", mug),
			earL = job("earL", function()
				return ear(-1, false)
			end),
			earR = job("earR", function()
				return ear(1, true)
			end),
			eyes = job("eyes", function()
				return Shape.whites(E, hex("FFF8EC"))
			end),
			iris = job("iris", function()
				return Shape.iris(E, hex("A9702F"))
			end),
			lid = job("lid", function()
				return Shape.lid(E, lid, nil, hex("93607C"))
			end),
			nap = job("nap", function()
				return Shape.joy(E, lid:Lerp(hex("93607C"), 0.55), true)
			end),
			lidL = job("lashL", function()
				return Shape.lashes(E, -1, 4, 0.13)
			end),
			lidR = job("lashR", function()
				return Shape.lashes(E, 1, 4, 0.13)
			end),
			brow = job("brow", function()
				return Shape.brow(0.36, 0.034, SADDLE:Lerp(SILVER, 0.35))
			end),
		}
	end,
	mouths = MOUTHS,
	mouthKey = "marge",
}

return { marge }
