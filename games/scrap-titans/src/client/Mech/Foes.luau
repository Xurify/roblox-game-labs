--!strict
-- The five machines you meet, each built around one everyday thing: a cooking pot, a switch cabinet, a cast-iron
-- stove, a bird of prey and a retired king. What you tear off keeps its shape on your own shoulders.
-- Same rules as Mecha.luau: white takes the paint, "works" and "soft" parts keep their own colours.
local Craft = require(script.Parent.Parent.Kit.Craft)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

type B = Mesh.Builder
local at = CFrame.new
local rot = CFrame.Angles
local pi = math.pi
local V = Vector3.new
local V2 = Vector2.new
local W = Craft.W
local STEEL, DARK, INK = Craft.STEEL, Craft.DARK, Craft.INK
local BRASS, HIDE, CREAM = Craft.BRASS, Craft.HIDE, Craft.CREAM
local form, plate, turn, drum, rivet = Craft.form, Craft.plate, Craft.turn, Craft.drum, Craft.rivet
local bellows, vents, oct, mul = Craft.bellows, Craft.vents, Craft.oct, Craft.mul
local IRON = Color3.fromRGB(74, 70, 78)
local CHINA = Color3.fromRGB(240, 240, 232)
local MOSS = Color3.fromRGB(52, 112, 92)

local DOWN = rot(-pi / 2, 0, 0)
local OUT = rot(0, -pi / 2, 0)
local ZFW = rot(-pi / 2, 0, 0)
local XAX = rot(0, 0, -pi / 2)
local BACK = rot(0, pi, 0)

local S: { [string]: (B) -> () } = {}

-- A round gauge with a needle, facing forward.
local function gauge(b: B, cf: CFrame, r: number)
	turn(b, cf * ZFW, {
		{ r, -0.12 },
		{ r * 1.05, 0.08 },
		{ r * 0.92, 0.18 },
		{ r * 0.8, 0.18 },
		{ r * 0.76, 0.08, CHINA },
		{ 0, 0.08, CHINA },
	}, 16, BRASS)
	b:box(V(r * 0.1, r * 0.6, 0.04), 0.01, cf * rot(0, 0, 0.7) * at(0, r * 0.26, -0.11), Color3.fromRGB(196, 60, 44))
	for i = -2, 2 do
		b:box(V(r * 0.07, r * 0.16, 0.03), 0.01, cf * rot(0, 0, i * 0.55) * at(0, r * 0.62, -0.1), INK)
	end
end
-- What every foe body carries: waist, and the stubs its shoulders turn on.
local function trunk(b: B, wide: number)
	bellows(b, V(0, -3.7, -0.05), V(0, -2.7, -0.05), 1.42, 1.6, 3, HIDE, 16)
	turn(b, at(0, -2.86, -0.05), { { 1.4, -0.16 }, { 1.76, -0.1 }, { 1.76, 0.1 }, { 1.4, 0.16 } }, 18, BRASS)
	turn(b, at(0, 0, 0) * XAX, { { 0.7, -3.1 }, { 0.95, -3.0 }, { 0.95, -wide }, { 0.8, -wide + 0.1 } }, 14, DARK)
	turn(b, at(0, 0, 0) * XAX, { { 0.8, wide - 0.1 }, { 0.95, wide }, { 0.95, 3.0 }, { 0.7, 3.1 } }, 14, DARK)
end

-- ================================================================ TINPOT, a cooking pot
S.bodyPot = function(b: B)
	local f = mul(W, 0.88)
	turn(b, at(0, 0, 0), {
		{ 1.5, -2.95 },
		{ 2.1, -2.86 },
		{ 2.62, -2.4 },
		{ 2.9, -1.6, f },
		{ 3.02, -0.6, f },
		{ 3.02, 0.5, f },
		{ 2.86, 1.3, f },
		{ 2.72, 1.56 },
		{ 2.5, 1.62, mul(W, 0.5) },
		{ 0.8, 1.7, mul(W, 0.5) },
	}, 24, W)
end
S.bodyPotworks = function(b: B)
	trunk(b, 2.8)
	-- the white rolled rim, a gauge, a tap, and two handles that stand up like ears
	turn(
		b,
		at(0, 1.62, 0),
		{ { 2.6, -0.22 }, { 2.95, -0.18 }, { 3.08, 0 }, { 2.98, 0.2 }, { 2.7, 0.24 }, { 2.4, 0.1 } },
		24,
		CHINA
	)
	gauge(b, at(0, -0.12, -3.0), 1.34)
	-- the iron ring it stands in, and a whistle that lets the steam out
	turn(b, at(0, -2.72, 0), { { 2.0, -0.3 }, { 2.62, -0.24 }, { 2.76, 0 }, { 2.7, 0.24 }, { 2.3, 0.3 } }, 24, IRON)
	turn(b, at(-1.5, 1.6, 1.3) * rot(0.16, 0, 0.2), {
		{ 0.36, 0 },
		{ 0.36, 1.3 },
		{ 0.56, 1.36 },
		{ 0.56, 1.6 },
		{ 0.4, 1.66, INK },
		{ 0.4, 1.9, INK },
		{ 0.62, 1.94 },
		{ 0.5, 2.2 },
		{ 0.16, 2.4 },
		{ 0, 2.42 },
	}, 14, BRASS)
	turn(
		b,
		at(0, -2.0, -2.5) * rot(-0.1, 0, 0) * ZFW,
		{ { 0.52, 0 }, { 0.52, 0.5 }, { 0.32, 0.6 }, { 0.32, 1.3 }, { 0, 1.34 } },
		12,
		BRASS
	)
	turn(
		b,
		at(0, -2.1, -3.7),
		{ { 0.24, -0.6, INK }, { 0.36, -0.6 }, { 0.3, 0 }, { 0.3, 0.3 }, { 0, 0.36 } },
		14,
		BRASS
	)
	drum(b, at(0, -1.6, -3.44), 0.14, 0.6, BRASS)
	b:box(V(0.95, 0.2, 0.26), 0.08, at(0, -1.3, -3.44), Color3.fromRGB(206, 74, 58))
	for _, s in { -1, 1 } do
		b:tube(
			Mesh.curve({
				V(s * 2.2, 1.6, -1.0),
				V(s * 2.6, 2.9, -0.9),
				V(s * 2.75, 3.3, 0),
				V(s * 2.6, 2.9, 0.9),
				V(s * 2.2, 1.6, 1.0),
			}, 4),
			0.2,
			8,
			CHINA
		)
		for _, z in { -1.0, 1.0 } do
			rivet(b, at(s * 2.2, 1.84, z), 0.3, BRASS)
		end
	end
	for i = 0, 11 do
		local a = i / 12 * 2 * pi + 0.13
		rivet(b, rot(0, a, 0) * at(0, 1.18, -2.92) * ZFW, 0.1, CHINA)
	end
end
S.headPot = function(b: B) -- the lid
	turn(b, at(0, 0, 0), {
		{ 1.2, 0.02, mul(W, 0.5) },
		{ 2.0, -0.02 },
		{ 2.12, 0.1 },
		{ 1.92, 0.42, mul(W, 0.9) },
		{ 1.4, 0.84, mul(W, 0.9) },
		{ 0.7, 1.08, mul(W, 0.9) },
		{ 0.34, 1.12 },
	}, 22, W)
end
S.headPotworks = function(b: B)
	turn(b, at(0, -1.7, 0), { { 1.5, 0, INK }, { 1.5, 1.8, INK } }, 18, INK)
	turn(
		b,
		at(0, 1.08, 0),
		{ { 0.3, 0 }, { 0.24, 0.24 }, { 0.44, 0.44 }, { 0.44, 0.66 }, { 0.3, 0.8 }, { 0, 0.84 } },
		14,
		CHINA
	)
	turn(b, at(0, -0.02, 0), { { 1.95, -0.14 }, { 2.16, -0.08 }, { 2.16, 0.08 }, { 1.98, 0.14 } }, 22, CHINA)
	turn(
		b,
		at(0, -0.72, -1.3) * ZFW,
		{ { 0.72, -0.2 }, { 0.8, 0.26 }, { 0.7, 0.42 }, { 0.54, 0.42 }, { 0.5, 0.24, INK }, { 0, 0.24, INK } },
		16,
		STEEL
	)
end
S.eyePot = function(b: B)
	turn(b, at(0, -0.72, -1.3) * ZFW, { { 0.48, 0.25 }, { 0.36, 0.42 }, { 0, 0.5 } }, 16, W)
end
S.pauldronPot = function(b: B)
	turn(b, at(-1.0, 0.3, 0) * XAX, {
		{ 0.9, -0.1, mul(W, 0.6) },
		{ 1.5, -0.1 },
		{ 1.62, 0.1 },
		{ 1.62, 1.1, mul(W, 0.88) },
		{ 1.5, 1.6, mul(W, 0.88) },
		{ 1.1, 2.1, mul(W, 0.88) },
		{ 0.5, 2.36 },
	}, 20, W)
end
S.forearmPot = function(b: B)
	turn(b, at(0, -0.3, 1.3) * ZFW, {
		{ 0.6, -0.06 },
		{ 1.0, 0 },
		{ 1.2, 0.24 },
		{ 1.24, 1.2, mul(W, 0.88) },
		{ 1.24, 2.1, mul(W, 0.88) },
		{ 1.16, 2.4 },
	}, 20, W)
end
S.armPotworks = function(b: B) -- rims and the knob, in white enamel
	turn(
		b,
		at(-1.02, 0.3, 0) * XAX,
		{ { 1.4, -0.16 }, { 1.72, -0.1 }, { 1.78, 0.06 }, { 1.7, 0.2 }, { 1.4, 0.22 } },
		20,
		CHINA
	)
	turn(
		b,
		at(1.3, 0.3, 0) * XAX,
		{ { 0.3, 0 }, { 0.26, 0.2 }, { 0.46, 0.36 }, { 0.44, 0.58 }, { 0, 0.68 } },
		14,
		CHINA
	)
	form(b, at(0, -0.4, 0.16) * DOWN, { { 0, 1.8, 1.8 }, { 1.7, 1.6, 1.6 } }, DARK, { r = 0.6, bevel = 0.2 })
end
S.cuffPotworks = function(b: B)
	Craft.hinge(b, at(0, 0.62, 0.3) * XAX, 0.8, 2.7)
	turn( -- a drain plug at the back
		b,
		at(0, -0.3, 1.28) * rot(pi / 2, 0, 0),
		{
			{ 0.56, -0.06 },
			{ 0.58, 0.08 },
			{ 0.42, 0.14 },
			{ 0.36, 0.06, INK },
			{ 0.24, 0.06, BRASS },
			{ 0.2, 0.3, BRASS },
			{ 0, 0.34, BRASS },
		},
		16,
		CHINA
	)
	turn(
		b,
		at(0, -0.3, -1.14) * ZFW,
		{ { 1.0, -0.14 }, { 1.36, -0.08 }, { 1.4, 0.1 }, { 1.3, 0.2 }, { 0.9, 0.22, INK }, { 0, 0.22, INK } },
		20,
		CHINA
	)
	b:tube(
		Mesh.curve(
			{ V(1.1, 0.24, 0.4), V(1.7, 0.2, 0.4), V(1.86, -0.3, 0.4), V(1.7, -0.8, 0.4), V(1.1, -0.84, 0.4) },
			3
		),
		0.15,
		7,
		CHINA
	)
end
-- The rail gun: a pair of long tongs with coils clamped around them.
S.rail = function(b: B)
	form(b, at(0, 0, 1.5), {
		{ 0, 1.2, 1.3 },
		{ 0.5, 1.7, 1.8 },
		{ 1.9, 1.76, 1.86 },
		{ 2.6, 1.4, 1.5 },
		{ 3.0, 1.1, 1.3 },
	}, W, { r = 0.5, bevel = 0.24, cuts = { 0.9 } })
	for i = 0, 2 do -- clamps get smaller towards the muzzle
		local k = 1 - i * 0.13
		form(
			b,
			at(0, 0, -2.0 - i * 1.15),
			{ { 0, 1.3 * k, 1.5 * k }, { 0.44, 1.3 * k, 1.5 * k } },
			W,
			{ r = 0.34, bevel = 0.12 }
		)
	end
end
S.railworks = function(b: B)
	for _, s in { -1, 1 } do
		form(
			b,
			at(0, s * 0.42, -1.2),
			{ { 0, 0.62, 0.36 }, { 3.6, 0.56, 0.3 }, { 4.3, 0.44, 0.26, 0, s * 0.06 }, { 4.6, 0.3, 0.2, 0, s * 0.1 } },
			STEEL,
			{
				r = 0.08,
				bevel = 0.06,
				seg = 1,
			}
		)
		rivet(b, at(s * 0.88, 0.2, 0.2) * rot(0, 0, -s * pi / 2), 0.16, BRASS)
	end
	turn(b, at(0, 0, -1.4) * ZFW, { { 0.7, -0.2 }, { 0.86, -0.1 }, { 0.86, 0.14 }, { 0.66, 0.24 } }, 16, BRASS)
	-- battery on top
	drum(b, at(0, 1.18, 0.1) * ZFW, 0.36, 1.9, BRASS, STEEL, 14)
	b:box(V(0.24, 0.5, 0.9), 0.06, at(0, 0.86, 0.1), DARK)
	b:tube(Mesh.curve({ V(0.2, 1.2, -0.9), V(0.5, 1.2, -1.5), V(0.4, 0.8, -2.0) }, 3), 0.08, 6, HIDE)
end
S.railglow = function(b: B)
	b:box(V(0.2, 0.3, 4.1), 0.05, at(0, 0, -3.3), W)
end

-- ================================================================ FUSEBOX, a switch cabinet
S.bodyFuse = function(b: B)
	form(b, at(0, 3.0, 0) * DOWN, {
		{ 0, 3.5, 3.3 },
		{ 0.5, 4.1, 3.7 },
		{ 3.6, 4.2, 3.8 },
		{ 5.2, 3.7, 3.4 },
		{ 5.9, 3.0, 2.8 },
	}, W, { r = 0.42, bevel = 0.26, cuts = { 0.86 } })
	-- the door
	plate(b, at(0, -0.1, -1.96), oct(3.3, 3.9, 0.3), 0.36, W, { bevel = 0.13, line = 0.2, round = 0.24 })
end
S.bodyFuseworks = function(b: B)
	trunk(b, 2.0)
	vents(b, at(-0.45, 0.95, -2.2), 1.3, 0.8, 4, STEEL)
	gauge(b, at(0.92, 1.0, -2.16), 0.44)
	-- a lightning flash, enamelled on a yellow sign
	plate(
		b,
		at(0, -0.72, -2.18),
		{ V2(0.86, -0.62), V2(0, 0.86), V2(-0.86, -0.62) },
		0.12,
		Color3.fromRGB(255, 204, 60),
		{
			bevel = 0.05,
			round = 0.2,
		}
	)
	for _, half in
		{ { V2(0.12, 0.4), V2(-0.24, -0.1), V2(0.06, -0.1) }, { V2(0.24, 0.06), V2(-0.06, 0.06), V2(-0.12, -0.44) } }
	do
		plate(b, at(0, -0.76, -2.36), half, 0.1, INK, { bevel = 0.02 })
	end
	drum(b, at(1.36, -0.2, -2.24), 0.12, 0.9, BRASS)
	for _, y in { 1.4, -1.5 } do
		drum(b, at(-1.68, y, -2.12), 0.16, 0.5, STEEL)
	end
	for _, s in { -1, 1 } do
		-- insulators on the shoulders, like organ pipes
		form(b, at(s * 2.5, 1.05, 0.1) * DOWN, { { 0, 1.3, 1.6 }, { 1.0, 1.1, 1.4 } }, DARK, { r = 0.2, bevel = 0.1 })
		for i, z in { -0.62, 0.72 } do
			local n = if i == 1 then 3 else 5
			local pts: { { any } } = { { 0.24, 0 } }
			for k = 0, n - 1 do
				local r = 0.68 - k * 0.05
				table.insert(pts, { 0.26, k * 0.46 + 0.04, mul(CHINA, 0.6) })
				table.insert(pts, { r, k * 0.46 + 0.16 })
				table.insert(pts, { r * 0.94, k * 0.46 + 0.28 })
				table.insert(pts, { 0.26, k * 0.46 + 0.4, mul(CHINA, 0.7) })
			end
			table.insert(pts, { 0.24, n * 0.46 + 0.06, BRASS })
			table.insert(pts, { 0.34, n * 0.46 + 0.2, BRASS })
			table.insert(pts, { 0.2, n * 0.46 + 0.4, BRASS })
			table.insert(pts, { 0, n * 0.46 + 0.44, BRASS })
			turn(b, at(s * 2.5, 1.0, z) * rot(0, 0, -s * 0.12), pts, 11, CHINA)
		end
		b:tube(
			Mesh.curve({ V(s * 1.7, -1.4, -1.5), V(s * 2.4, -2.2, -1.2), V(s * 1.15, -3.0, -0.6) }, 4),
			0.16,
			7,
			HIDE
		)
	end
end
S.headFuse = function(b: B) -- the lamp hood on top of the cabinet
	form(b, at(0, 1.18, 1.1), {
		{ 0, 2.6, 0.7, 0, -0.1 },
		{ 0.6, 3.3, 0.9 },
		{ 2.4, 3.5, 0.9 },
		{ 3.0, 3.2, 0.6, 0, -0.06 },
	}, W, { r = 0.3, bevel = 0.2 })
end
S.headFuseworks = function(b: B)
	form(b, at(0, 0.36, 0.9), { { 0, 2.5, 1.2 }, { 2.0, 2.7, 1.2 } }, INK, { r = 0.2, bevel = 0.1 })
	for _, s in { -1, 1 } do
		drum(b, at(s * 1.3, 0.36, -1.12) * XAX, 0.42, 0.34, BRASS, STEEL, 14)
	end
	turn(b, at(0, 1.6, -0.2), { { 0.5, 0 }, { 0.5, 0.2 }, { 0.3, 0.3 }, { 0.3, 0.7 }, { 0, 0.8 } }, 12, BRASS)
end
S.eyeFuse = function(b: B) -- one long tube of light
	turn(b, at(0, 0.36, -1.12) * XAX, { { 0.26, -1.15 }, { 0.3, -1.0 }, { 0.3, 1.0 }, { 0.26, 1.15 } }, 12, W)
end
S.pauldronFuse = function(b: B)
	form(b, at(-1.25, 0.35, 0) * OUT, { { 0, 2.6, 2.1 }, { 0.5, 2.9, 2.4 }, { 2.1, 2.9, 2.4 }, { 2.5, 2.6, 2.1 } }, W, {
		r = 0.3,
		bevel = 0.24,
		cuts = { 0.6 },
	})
	plate(
		b,
		at(1.3, 0.35, 0) * rot(0, -pi / 2, 0),
		oct(2.0, 1.5, 0.2),
		0.24,
		W,
		{ bevel = 0.1, line = 0.14, round = 0.14 }
	)
end
S.forearmFuse = function(b: B)
	form(b, at(0, -0.3, 1.4), { { 0, 1.9, 1.9 }, { 0.4, 2.3, 2.3 }, { 2.2, 2.3, 2.3 }, { 2.6, 2.0, 2.0 } }, W, {
		r = 0.32,
		bevel = 0.22,
		cuts = { 0.6, 2.0 },
	})
end
S.armFuseworks = function(b: B)
	form(b, at(0, -0.4, 0.16) * DOWN, { { 0, 1.9, 1.9 }, { 1.7, 1.6, 1.6 } }, DARK, { r = 0.3, bevel = 0.16 })
	turn(b, at(0.1, 1.5, 0), {
		{ 0.3, 0 },
		{ 0.7, 0.14 },
		{ 0.64, 0.28 },
		{ 0.28, 0.4, mul(CHINA, 0.6) },
		{ 0.62, 0.54 },
		{ 0.56, 0.68 },
		{ 0.26, 0.8, mul(CHINA, 0.6) },
		{ 0.34, 0.9, BRASS },
		{ 0.2, 1.1, BRASS },
		{ 0, 1.14, BRASS },
	}, 12, CHINA)
end
S.cuffFuseworks = function(b: B)
	Craft.hinge(b, at(0, 0.62, 0.3) * XAX, 0.8, 2.6)
	vents(b, at(1.2, -0.3, 0.1) * rot(0, -pi / 2, 0), 1.1, 0.9, 4, STEEL)
	b:tube(Mesh.curve({ V(0.6, 0.8, 1.0), V(0.9, 0.2, 1.8), V(0.5, -0.8, 1.7) }, 4), 0.15, 7, HIDE)
end
-- The lightning gun: a stack of china discs that ends in a caged spark.
S.arc = function(b: B)
	form(b, at(0, 0, 1.4), { { 0, 1.5, 1.5 }, { 0.5, 2.0, 2.0 }, { 1.7, 2.0, 2.0 }, { 2.1, 1.7, 1.7 } }, W, {
		r = 0.4,
		bevel = 0.24,
		cuts = { 0.8 },
	})
end
S.arcworks = function(b: B)
	local pts: { { any } } = { { 0.95, 0, BRASS }, { 1.06, 0.1, BRASS }, { 1.0, 0.24, BRASS } }
	for k = 0, 3 do
		local r = 1.12 - k * 0.14
		table.insert(pts, { 0.44, 0.3 + k * 0.46, mul(CHINA, 0.55) })
		table.insert(pts, { r, 0.38 + k * 0.46 })
		table.insert(pts, { r * 0.96, 0.56 + k * 0.46 })
		table.insert(pts, { 0.44, 0.68 + k * 0.46, mul(CHINA, 0.65) })
	end
	table.insert(pts, { 0.5, 2.16, BRASS })
	table.insert(pts, { 0.56, 2.3, BRASS })
	table.insert(pts, { 0, 2.36, BRASS })
	turn(b, at(0, 0, -0.6) * ZFW, pts, 16, CHINA)
	for i = 0, 3 do -- the cage
		local f = at(0, 0, -2.8) * rot(0, 0, i * pi / 2 + pi / 4)
		local path = {}
		for _, p in Mesh.curve({ V(0.46, 0, 0), V(0.95, 0, -0.62), V(0.72, 0, -1.4), V(0.3, 0, -1.7) }, 3) do
			table.insert(path, f * p)
		end
		b:tube(path, 0.09, 6, BRASS)
	end
	turn(b, at(0, 0, -4.44) * ZFW, { { 0.4, -0.08 }, { 0.44, 0.08 }, { 0.3, 0.2 }, { 0, 0.26 } }, 12, BRASS)
	for _, s in { -1, 1 } do
		drum(b, at(s * 0.7, 0.95, 0.3) * ZFW, 0.3, 1.3, BRASS, STEEL, 12)
	end
end
S.arcglow = function(b: B)
	b:blob(V(1.05, 1.05, 1.05), 2, at(0, 0, -3.6), W)
end

-- ================================================================ POTSHOT, a cast-iron stove
S.bodyStove = function(b: B)
	form(b, at(0, 2.1, 0) * DOWN, {
		{ 0, 3.4, 3.2 },
		{ 0.7, 4.7, 4.2 },
		{ 2.2, 5.6, 4.8 },
		{ 3.7, 6.2, 5.3, 0, 0.1 },
		{ 4.6, 6.0, 5.1, 0, 0.1 },
		{ 5.0, 5.2, 4.4 },
	}, W, { r = 1.25, bevel = 0.4, seg = 3, cuts = { 1.1, 4.3 } })
end
S.bodyStoveworks = function(b: B)
	bellows(b, V(0, -3.7, -0.05), V(0, -2.6, -0.05), 1.5, 1.9, 3, IRON, 16)
	-- the oven door with its bars
	plate(b, at(0, -0.75, -2.62), oct(3.2, 2.1, 0.5), 0.5, IRON, { bevel = 0.16, line = 0.18, round = 0.3 })
	for i = -2, 2 do
		b:box(V(0.2, 1.3, 0.2), 0.05, at(i * 0.48, -0.75, -2.98), IRON)
	end
	drum(b, at(1.9, -0.75, -2.7), 0.13, 1.0, BRASS)
	for _, y in { 0.0, -1.5 } do
		drum(b, at(-1.74, y, -2.76), 0.18, 0.44, BRASS)
	end
	-- the ash door at the back
	plate(
		b,
		at(0.7, -0.8, 2.52) * rot(-0.08, pi, 0),
		oct(1.7, 1.3, 0.3),
		0.3,
		IRON,
		{ bevel = 0.1, line = 0.16, round = 0.2 }
	)
	drum(b, at(0.2, -0.8, 2.82), 0.09, 0.6, BRASS)
	-- hot plate, chimney, and bolts along the belt
	turn(b, at(0, 2.0, 0.3), { { 1.7, 0 }, { 1.8, 0.1 }, { 1.7, 0.24 }, { 0, 0.26 } }, 18, IRON)
	turn(b, at(-1.3, 1.4, 1.5) * rot(-0.06, 0, 0.1), {
		{ 0.62, 0 },
		{ 0.62, 1.9 },
		{ 0.76, 1.94, BRASS },
		{ 0.76, 2.2, BRASS },
		{ 0.62, 2.24 },
		{ 0.62, 3.7 },
		{ 0.82, 3.76 },
		{ 0.82, 4.0 },
		{ 0.5, 4.0, INK },
		{ 0.5, 3.4, INK },
		{ 0, 3.4, INK },
	}, 14, IRON)
	turn(
		b,
		at(-1.7, 5.9, 1.3) * rot(-0.06, 0, 0.1),
		{ { 0.2, -0.5 }, { 0.2, 0 }, { 1.0, 0.02 }, { 0.9, 0.16 }, { 0.2, 0.5 }, { 0, 0.52 } },
		14,
		IRON
	)
	for i = 0, 13 do
		local a = i / 14 * 2 * pi + 0.2
		local x, z = math.cos(a) * 3.02, math.sin(a) * 2.62 - 0.0
		rivet(b, CFrame.lookAt(V(x, -2.5, z), V(x * 2, -2.5, z * 2)) * ZFW, 0.14, BRASS)
	end
	turn(b, at(0, 0, 0) * XAX, { { 0.8, 2.2 }, { 1.1, 2.3 }, { 1.1, 3.0 }, { 0.8, 3.1 } }, 14, IRON)
	turn(b, at(0, 0, 0) * XAX, { { 0.8, -3.1 }, { 1.1, -3.0 }, { 1.1, -2.3 }, { 0.8, -2.2 } }, 14, IRON)
end
S.bodyStoveglow = function(b: B)
	b:box(V(2.4, 1.24, 0.1), 0.03, at(0, -0.75, -2.86), W)
end
S.headStove = function(b: B) -- low and in front, with an underbite
	form(b, at(0, -0.7, -0.9), {
		{ 0, 2.4, 1.3, 0, 0.1 },
		{ 0.7, 2.9, 1.7, 0, 0.1 },
		{ 1.5, 2.8, 1.6, 0, 0.04 },
		{ 2.0, 2.3, 1.1, 0, 0 },
	}, W, { r = 0.5, bevel = 0.26 })
end
S.headStoveworks = function(b: B)
	form(
		b,
		at(0, -1.24, -1.4),
		{ { 0, 2.8, 0.7 }, { 1.0, 2.9, 0.8 }, { 1.6, 2.4, 0.66 } },
		IRON,
		{ r = 0.24, bevel = 0.16 }
	)
	for _, s in { -1, 1 } do
		-- two short tusks and heavy lids
		turn(
			b,
			at(s * 0.86, -1.0, -2.6) * rot(0.1, 0, s * 0.12),
			{ { 0.24, 0 }, { 0.2, 0.4 }, { 0.07, 0.86 }, { 0, 0.9 } },
			9,
			CHINA
		)
		turn(
			b,
			at(s * 0.62, -0.42, -2.72) * ZFW,
			{ { 0.42, -0.1 }, { 0.44, 0.1 }, { 0.34, 0.16 }, { 0.3, 0.08, INK }, { 0, 0.08, INK } },
			14,
			IRON
		)
		b:box(V(0.95, 0.24, 0.34), 0.08, at(s * 0.62, -0.08, -2.76) * rot(0, 0, s * 0.3), IRON)
	end
end
S.eyeStove = function(b: B)
	for _, s in { -1, 1 } do
		turn(b, at(s * 0.62, -0.42, -2.72) * ZFW, { { 0.31, 0.09 }, { 0.24, 0.18 }, { 0, 0.22 } }, 12, W)
	end
end
S.pauldronStove = function(b: B) -- half a barrel
	form(b, at(-1.3, 0.35, 0) * OUT, {
		{ 0, 2.7, 2.2 },
		{ 0.4, 3.1, 2.6 },
		{ 1.4, 3.3, 2.8 },
		{ 2.4, 3.1, 2.6 },
		{ 2.8, 2.7, 2.2 },
	}, W, { r = 1.1, bevel = 0.3, seg = 3 })
end
S.forearmStove = function(b: B)
	form(b, at(0, -0.3, 1.4), { { 0, 1.8, 1.8 }, { 0.5, 2.4, 2.4 }, { 2.1, 2.7, 2.7 }, { 2.7, 2.5, 2.5 } }, W, {
		r = 1.0,
		bevel = 0.26,
		seg = 3,
	})
end
S.armStoveworks = function(b: B)
	for _, x in { -0.86, 1.0 } do -- hoops around the barrel
		form(
			b,
			at(x - 0.16, 0.35, 0) * OUT,
			{ { 0, 3.32, 2.82 }, { 0.32, 3.32, 2.82 } },
			IRON,
			{ r = 1.1, bevel = 0.07, seg = 3 }
		)
	end
	form(b, at(0, -0.6, 0.16) * DOWN, { { 0, 2.0, 2.0 }, { 1.5, 1.7, 1.7 } }, IRON, { r = 0.6, bevel = 0.2 })
	drum(b, at(1.5, 0.35, 0) * XAX, 0.62, 0.3, BRASS, IRON)
end
S.cuffStoveworks = function(b: B)
	Craft.hinge(b, at(0, 0.66, 0.3) * XAX, 0.86, 2.9)
	form(b, at(0, -0.3, -0.84), { { 0, 2.86, 2.86 }, { 0.4, 2.86, 2.86 } }, IRON, { r = 1.05, bevel = 0.08, seg = 3 })
	for i = 0, 7 do
		local a = i / 8 * 2 * pi + 0.39
		rivet(b, at(math.cos(a) * 1.36, -0.3 + math.sin(a) * 1.36, -1.04) * rot(0, 0, a - pi / 2), 0.13, BRASS)
	end
end
-- The mortar: a pot-bellied barrel that looks at the sky.
local TUBE = at(0, 0.1, 0.35) * rot(0.62, 0, 0) * ZFW
S.mortar = function(b: B)
	turn(b, TUBE, {
		{ 0.6, -1.25 },
		{ 1.0, -1.1 },
		{ 1.26, -0.6, mul(W, 0.88) },
		{ 1.3, 0, mul(W, 0.88) },
		{ 1.16, 0.7, mul(W, 0.88) },
		{ 0.98, 1.3, mul(W, 0.88) },
		{ 0.98, 1.46 },
	}, 20, W)
end
S.mortarworks = function(b: B)
	turn(b, TUBE, { { 1.2, 0.36 }, { 1.34, 0.4 }, { 1.3, 0.62 }, { 1.1, 0.66 } }, 20, BRASS)
	turn(b, TUBE, {
		{ 0.9, 1.3 },
		{ 1.04, 1.36 },
		{ 1.04, 1.94 },
		{ 1.3, 2.3 },
		{ 1.44, 2.42 },
		{ 1.44, 2.7 },
		{ 1.26, 2.8 },
		{ 1.02, 2.7, INK },
		{ 0.9, 1.7, INK },
		{ 0, 1.6, INK },
	}, 20, BRASS)
	form(
		b,
		at(0, -0.95, 1.3),
		{ { 0, 1.7, 0.7 }, { 0.4, 2.1, 0.9 }, { 2.0, 2.0, 0.9 }, { 2.5, 1.6, 0.6 } },
		IRON,
		{ r = 0.24, bevel = 0.16 }
	)
	for _, s in { -1, 1 } do
		plate(
			b,
			at(s * 1.36, -0.3, 0.3) * rot(0, -s * pi / 2, 0),
			{ V2(0.9, -0.9), V2(0.42, 0.62), V2(-0.42, 0.62), V2(-0.9, -0.9) },
			0.3,
			IRON,
			{
				bevel = 0.09,
				round = 0.3,
			}
		)
		drum(b, at(s * 1.42, 0.1, 0.3) * XAX, 0.4, 0.5, BRASS, IRON, 14)
	end
end

-- ================================================================ HAILSTONE, a bird of prey
S.bodyHawk = function(b: B)
	form(b, at(0, 1.9, 0.1) * DOWN, {
		{ 0, 4.4, 2.2, 0, 0 },
		{ 0.6, 5.7, 3.0, 0, 0.1 },
		{ 1.7, 5.2, 3.3, 0, 0.2 },
		{ 3.1, 3.5, 2.9, 0, 0.14 },
		{ 4.4, 2.4, 2.2 },
		{ 4.8, 2.0, 1.9 },
	}, W, { r = 0.7, bevel = 0.3, seg = 2, cuts = { 0.9 } })
	-- breast feathers: three plates, each over the next
	for i = 0, 2 do
		local k = 1 - i * 0.2
		plate(b, at(0, -1.5 + i * 0.95, -1.75 - i * 0.24) * rot(0.32, 0, 0), {
			V2(0.3 * k, -1.3),
			V2(1.75 * k + 0.2, 0.2),
			V2(1.75 * k + 0.4, 0.9),
			V2(-1.75 * k - 0.4, 0.9),
			V2(-1.75 * k - 0.2, 0.2),
			V2(-0.3 * k, -1.3),
		}, 0.5, W, { bevel = 0.16, round = 0.3, puff = 0.3 })
	end
end
S.bodyHawksoft = function(b: B) -- a cream ruff, swept up and back
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			local cf = at(s * (0.9 + i * 0.62), 1.75 - i * 0.12, 0.5 + i * 0.16) * rot(-0.5, 0, -s * (0.24 + i * 0.24))
			plate(b, cf, {
				V2(0.5, -0.4),
				V2(0.62, 1.0),
				V2(0.1 + s * 0.24, 3.1 - i * 0.36),
				V2(-0.1 + s * 0.24, 3.1 - i * 0.36),
				V2(-0.62, 1.0),
				V2(-0.5, -0.4),
			}, 0.34, CREAM, { bevel = 0.12, round = 0.24, puff = 0.1 })
		end
	end
end
S.bodyHawkworks = function(b: B)
	trunk(b, 2.3)
	for _, s in { -1, 1 } do
		drum(b, at(s * 1.15, 0.4, 1.8) * rot(pi / 2 + 0.5, 0, 0), 0.62, 1.4, STEEL, Craft.HOT, 14)
	end
	turn(
		b,
		at(0, 1.02, -2.4) * rot(0.2, 0, 0) * ZFW,
		{ { 0.42, -0.1 }, { 0.46, 0.1 }, { 0.34, 0.2 }, { 0.2, 0.12, INK }, { 0, 0.12, INK } },
		14,
		BRASS
	)
end
S.headHawk = function(b: B)
	form(b, at(0, 0.05, 1.0), {
		{ 0, 0.7, 0.6, 0, 0.5 },
		{ 0.8, 1.4, 1.3, 0, 0.2 },
		{ 1.7, 1.6, 1.5, 0, 0.06 },
		{ 2.4, 1.1, 0.95, 0, -0.1 },
	}, W, { r = 0.4, bevel = 0.2 })
	for i = -1, 1 do -- crest
		plate(
			b,
			at(i * 0.42, 0.62, 0.7) * rot(-1.0, i * 0.3, 0),
			{ V2(0.24, -0.5), V2(0.3, 0.6), V2(0, 2.1 - math.abs(i) * 0.5), V2(-0.3, 0.6), V2(-0.24, -0.5) },
			0.24,
			W,
			{
				bevel = 0.08,
				round = 0.14,
			}
		)
	end
end
S.headHawkworks = function(b: B)
	-- the beak, hooked
	form(b, at(0, -0.12, -1.0) * rot(-0.16, 0, 0), {
		{ 0, 1.06, 0.84 },
		{ 0.6, 0.76, 0.66 },
		{ 1.2, 0.42, 0.52, 0, -0.1 },
		{ 1.55, 0.2, 0.4, 0, -0.3 },
	}, BRASS, { r = 0.2, bevel = 0.08 })
	form(b, at(0, -0.6, -0.7), { { 0, 0.9, 0.3 }, { 1.0, 0.5, 0.24 } }, DARK, { r = 0.1, bevel = 0.06 })
	turn(b, at(0, -1.5, 0.1), { { 0.6, 0 }, { 0.5, 1.2 } }, 12, DARK)
	for _, s in { -1, 1 } do
		b:box(V(0.24, 0.5, 0.9), 0.08, at(s * 0.78, 0.18, -0.72) * rot(0.2, -s * 0.24, 0), INK)
	end
end
S.eyeHawk = function(b: B)
	for _, s in { -1, 1 } do
		b:box(V(0.16, 0.24, 0.62), 0.06, at(s * 0.86, 0.14, -0.78) * rot(0.3, -s * 0.24, 0), W)
	end
end
S.pauldronHawk = function(b: B) -- three long feathers over a round joint
	form(
		b,
		at(-1.1, 0.2, 0) * OUT,
		{ { 0, 1.9, 1.7 }, { 0.6, 2.4, 2.1 }, { 1.7, 2.2, 1.9 }, { 2.2, 1.6, 1.4 } },
		W,
		{ r = 0.6, bevel = 0.26 }
	)
	for i = 0, 2 do
		plate(
			b,
			at(0.1 + i * 0.42, 1.0 - i * 0.42, 0.35 + i * 0.1) * rot(-0.62, 0, -0.34 - i * 0.42) * rot(0, -0.5, 0),
			{
				V2(0.66, -1.1),
				V2(0.84, 0.5),
				V2(0.16, 2.5 - i * 0.3),
				V2(-0.16, 2.5 - i * 0.3),
				V2(-0.84, 0.5),
				V2(-0.66, -1.1),
			},
			0.36,
			W,
			{ bevel = 0.13, round = 0.28, puff = 0.16 }
		)
	end
end
S.forearmHawk = function(b: B)
	form(
		b,
		at(0, -0.3, 1.5),
		{ { 0, 1.1, 1.3 }, { 0.6, 1.8, 2.0 }, { 2.0, 2.0, 2.1 }, { 2.7, 1.7, 1.8 } },
		W,
		{ r = 0.5, bevel = 0.24, cuts = { 2.1 } }
	)
	plate(
		b,
		at(1.0, -0.1, 0.7) * rot(0, -pi / 2, 0) * rot(0, 0, 0.9),
		{ V2(0.6, -0.8), V2(0.7, 0.4), V2(0, 2.2), V2(-0.7, 0.4), V2(-0.6, -0.8) },
		0.3,
		W,
		{
			bevel = 0.12,
			round = 0.24,
		}
	)
end
S.armHawkworks = function(b: B)
	form(b, at(0, -0.3, 0.1) * DOWN, { { 0, 1.7, 1.7 }, { 1.8, 1.3, 1.3 } }, DARK, { r = 0.5, bevel = 0.2 })
	drum(b, at(1.12, 0.1, -0.4) * XAX, 0.44, 0.3, BRASS, STEEL)
end
S.cuffHawkworks = function(b: B)
	Craft.hinge(b, at(0, 0.6, 0.3) * XAX, 0.72, 2.3)
	turn(b, at(0, -0.3, -1.1) * ZFW, { { 0.8, -0.1 }, { 1.04, -0.04 }, { 1.04, 0.14 }, { 0.8, 0.2 } }, 16, BRASS)
end
-- Twin guns: two long barrels in one shroud, fed from a drum.
S.twin = function(b: B)
	form(
		b,
		at(0, 0, 1.4),
		{ { 0, 1.5, 1.2 }, { 0.5, 2.2, 1.6 }, { 2.0, 2.3, 1.66 }, { 2.7, 1.9, 1.3 } },
		W,
		{ r = 0.5, bevel = 0.24, cuts = { 1.0 } }
	)
	plate(
		b,
		at(0, 0.98, 0.5) * rot(pi / 2 - 0.12, 0, 0),
		{ V2(0.4, -1.6), V2(0.6, 0.2), V2(0, 0.8), V2(-0.6, 0.2), V2(-0.4, -1.6) },
		0.4,
		W,
		{ bevel = 0.12, round = 0.2 }
	)
end
S.twinworks = function(b: B)
	for _, s in { -1, 1 } do
		turn(b, at(s * 0.56, 0.05, -1.1) * ZFW, {
			{ 0.44, 0, DARK },
			{ 0.5, 0.1, DARK },
			{ 0.5, 1.3, DARK },
			{ 0.36, 1.4 },
			{ 0.34, 2.6 },
			{ 0.5, 2.66, BRASS },
			{ 0.52, 3.3, BRASS },
			{ 0.42, 3.42, BRASS },
			{ 0.3, 3.36, INK },
			{ 0.28, 2.8, INK },
			{ 0, 2.8, INK },
		}, 14, STEEL)
		for i = 0, 2 do
			b:box(V(0.16, 0.12, 0.26), 0.04, at(s * 0.56, 0.52, -1.5 - i * 0.34), INK)
		end
	end
	-- a grille at the back that lets the heat out
	vents(b, at(0, -0.02, 1.4) * BACK, 1.3, 0.62, 3, BRASS)
	b:box(V(1.5, 0.3, 0.34), 0.08, at(0, 0.05, -2.9), BRASS)
	drum(b, at(0, -0.95, 0.2) * XAX, 0.82, 1.2, BRASS, STEEL, 18)
end

-- ================================================================ OLD BRASS, a retired king
S.bodyKing = function(b: B)
	form(b, at(0, 2.2, 0) * DOWN, {
		{ 0, 4.2, 3.4 },
		{ 0.7, 5.8, 4.4, 0, 0.04 },
		{ 2.0, 6.1, 5.0, 0, 0.2 },
		{ 3.4, 5.6, 4.9, 0, 0.24 },
		{ 4.4, 5.0, 4.3, 0, 0.1 },
		{ 5.0, 5.6, 4.8 },
		{ 5.3, 5.4, 4.6 },
	}, W, { r = 1.3, bevel = 0.3, seg = 3, cuts = { 4.2 } })
end
S.bodyKingsoft = function(b: B) -- mantle with a pale trim, and a sash
	form(b, at(0, 2.75, 0.3) * DOWN, {
		{ 0, 3.4, 3.0 },
		{ 0.4, 5.0, 4.2 },
		{ 1.1, 6.7, 5.3 },
		{ 1.7, 7.0, 5.5 },
	}, MOSS, { r = 1.5, bevel = 0.2, seg = 3 })
	for i = 0, 21 do
		local a = i / 22 * 2 * pi
		local x, z = math.cos(a), math.sin(a)
		local k = 1 / (math.abs(x) ^ 3 + math.abs(z) ^ 3) ^ (1 / 3)
		b:blob(V(1.02, 0.8, 1.02), 1, at(x * k * 3.42, 1.02, 0.3 + z * k * 2.7), CREAM)
	end
end
S.bodyKingworks = function(b: B)
	bellows(b, V(0, -3.8, 0), V(0, -2.9, 0), 1.6, 1.9, 2, HIDE, 16)
	-- a medal the size of a dustbin lid, on a chain
	turn(b, at(0, -0.85, -2.78) * ZFW, {
		{ 0.95, -0.2 },
		{ 1.0, 0.08 },
		{ 0.86, 0.18 },
		{ 0.7, 0.1, mul(BRASS, 0.7) },
		{ 0.62, 0.1, MOSS },
		{ 0.3, 0.14, MOSS },
		{ 0.26, 0.3 },
		{ 0, 0.36 },
	}, 18, BRASS)
	for _, s in { -1, 1 } do
		for i = 0, 4 do
			local t = i / 4
			drum(
				b,
				at(s * (0.7 + t * 1.6), -0.2 + t * 1.1, -2.76 + t * 0.35) * rot(pi / 2, 0, 0),
				0.2,
				0.16,
				BRASS,
				DARK,
				10
			)
		end
		for i = 0, 2 do
			rivet(b, at(s * (0.9 + i * 0.75), -2.42, -2.42 + i * 0.2) * rot(-pi / 2, 0, 0), 0.17, BRASS)
		end
		turn(
			b,
			XAX,
			if s > 0
				then { { 0.8, 2.4 }, { 1.1, 2.5 }, { 1.1, 3.0 }, { 0.8, 3.1 } }
				else { { 0.8, -3.1 }, { 1.1, -3.0 }, { 1.1, -2.5 }, { 0.8, -2.4 } },
			14,
			DARK
		)
	end
end
S.headKing = function(b: B)
	form(
		b,
		at(0, -0.8, 0) * rot(pi / 2, 0, 0),
		{ { 0, 1.7, 1.7 }, { 0.5, 2.1, 2.1 }, { 1.4, 2.1, 2.1 }, { 1.8, 1.8, 1.8 } },
		W,
		{ r = 0.7, bevel = 0.24, seg = 3 }
	)
end
S.headKingworks = function(b: B)
	-- the crown
	turn(
		b,
		at(0, 0.86, 0),
		{ { 1.0, 0 }, { 1.2, 0.06 }, { 1.22, 0.36 }, { 1.1, 0.42 }, { 0.8, 0.34, MOSS }, { 0, 0.6, MOSS } },
		18,
		BRASS
	)
	for i = 0, 6 do
		local f = rot(0, i / 7 * 2 * pi, 0) * at(0, 1.2, -1.14) * rot(0.16, 0, 0)
		plate(
			b,
			f,
			{ V2(0.42, -0.1), V2(0.34, 0.3), V2(0, 1.0), V2(-0.34, 0.3), V2(-0.42, -0.1) },
			0.18,
			BRASS,
			{ bevel = 0.05, round = 0.08, seg = 1 }
		)
		b:blob(V(0.32, 0.32, 0.32), 1, f * at(0, 1.06, 0), CREAM)
	end
	form(b, at(0, 0.18, -0.66), { { 0, 1.8, 0.62 }, { 0.5, 1.7, 0.56 } }, INK, { r = 0.24, bevel = 0.08 })
	turn(b, at(0.46, 0.16, -1.1) * ZFW, { { 0.36, 0 }, { 0.4, 0.14 }, { 0.3, 0.2 }, { 0.28, 0.1 } }, 14, BRASS) -- monocle
	turn(b, at(0, -1.5, 0), { { 0.9, 0 }, { 0.9, 0.9 } }, 14, DARK)
end
S.headKingsoft = function(b: B) -- moustache
	for _, s in { -1, 1 } do
		b:tube(
			Mesh.curve(
				{ V(s * 0.05, -0.24, -1.2), V(s * 0.6, -0.42, -1.3), V(s * 1.15, -0.5, -1.05), V(s * 1.6, -0.1, -0.8) },
				4
			),
			function(t: number): number
				return 0.34 * (1 - t) ^ 0.7 + 0.05
			end,
			8,
			CREAM
		)
	end
	form(
		b,
		at(0, -0.62, -0.86) * DOWN,
		{ { 0, 0.9, 0.5 }, { 0.6, 0.6, 0.4 }, { 0.9, 0.24, 0.24 } },
		CREAM,
		{ r = 0.16, bevel = 0.08 }
	)
end
S.eyeKing = function(b: B)
	for _, s in { -1, 1 } do
		turn(b, at(s * 0.46, 0.16, -1.14) * ZFW, { { 0.24, 0 }, { 0.18, 0.1 }, { 0, 0.13 } }, 12, W)
	end
end
S.pauldronKing = function(b: B)
	form(b, at(-1.3, 0.3, 0) * OUT, {
		{ 0, 2.6, 2.1 },
		{ 0.6, 3.3, 2.7, 0, 0.06 },
		{ 1.7, 3.5, 2.8 },
		{ 2.6, 2.8, 2.2, 0, -0.1 },
		{ 3.0, 2.0, 1.5, 0, -0.16 },
	}, W, { r = 1.0, bevel = 0.34, seg = 3, cuts = { 0.8 } })
	for i = 0, 1 do
		form(
			b,
			at(-0.9 + i * 0.14, -0.86 - i * 0.44, 0) * OUT,
			{ { 0, 2.5 - i * 0.3, 0.5 }, { 1.2, 2.9 - i * 0.3, 0.6 }, { 2.3 - i * 0.2, 2.3 - i * 0.3, 0.46 } },
			W,
			{
				r = 0.2,
				bevel = 0.15,
			}
		)
	end
end
S.forearmKing = function(b: B)
	form(
		b,
		at(0, -0.3, 1.5),
		{ { 0, 1.7, 1.7 }, { 0.6, 2.3, 2.3 }, { 1.8, 2.4, 2.4 }, { 2.8, 3.0, 3.0 }, { 3.0, 2.9, 2.9 } },
		W,
		{
			r = 0.9,
			bevel = 0.16,
			seg = 3,
			cuts = { 1.5 },
		}
	)
end
S.armKingsoft = function(b: B)
	form(
		b,
		at(-0.2, 1.45, 0) * OUT,
		{ { 0, 2.0, 0.5 }, { 0.8, 2.3, 0.6 }, { 1.7, 1.6, 0.4, 0, -0.2 } },
		MOSS,
		{ r = 0.2, bevel = 0.14 }
	)
	form(b, at(0, -0.8, 0.1) * DOWN, { { 0, 2.0, 2.0 }, { 1.3, 1.8, 1.8 } }, HIDE, { r = 0.6, bevel = 0.2 })
end
S.cuffKingworks = function(b: B)
	Craft.hinge(b, at(0, 0.7, 0.3) * XAX, 0.9, 2.9)
	turn(
		b,
		at(0, -0.3, -1.4) * ZFW,
		{ { 1.2, -0.1 }, { 1.5, -0.04 }, { 1.5, 0.14 }, { 1.0, 0.2 }, { 0.9, 0.05, INK }, { 0, 0.05, INK } },
		20,
		BRASS
	)
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		rivet(b, at(math.cos(a) * 1.34, -0.3 + math.sin(a) * 1.34, -1.56) * ZFW, 0.13, CREAM)
	end
end
-- The brass cannon.
S.railKing = function(b: B)
	turn(b, at(0, 0, 1.5) * ZFW, {
		{ 0.5, -0.1 },
		{ 1.0, 0 },
		{ 1.24, 0.3 },
		{ 1.26, 1.4, mul(W, 0.88) },
		{ 1.1, 2.0, mul(W, 0.88) },
		{ 0.98, 2.6, mul(W, 0.88) },
		{ 0.84, 4.6, mul(W, 0.88) },
		{ 0.8, 5.6 },
	}, 20, W)
end
S.railKingworks = function(b: B)
	local g = at(0, 0, 1.5) * ZFW
	for _, r in { { 0.5, 1.3 }, { 2.1, 1.16 }, { 3.5, 1.0 } } do
		turn(b, g, {
			{ r[2] - 0.1, r[1] - 0.2 },
			{ r[2] + 0.08, r[1] - 0.12 },
			{ r[2] + 0.08, r[1] + 0.12 },
			{ r[2] - 0.1, r[1] + 0.2 },
		}, 20, BRASS)
	end
	turn(b, g, {
		{ 0.78, 5.5 },
		{ 0.92, 5.66 },
		{ 1.0, 6.2 },
		{ 1.34, 6.8 },
		{ 1.42, 6.96 },
		{ 1.28, 7.12 },
		{ 0.9, 6.8, INK },
		{ 0.6, 5.8, INK },
		{ 0, 5.7, INK },
	}, 20, BRASS)
	turn(b, g * rot(pi, 0, 0), { { 0.4, 0 }, { 0.26, 0.24 }, { 0.44, 0.44 }, { 0.3, 0.7 }, { 0, 0.76 } }, 14, BRASS)
	for _, s in { -1, 1 } do
		drum(b, at(s * 1.2, 0, 0.3) * XAX, 0.44, 0.5, BRASS, DARK, 14)
	end
end
S.railKingglow = function(b: B)
	turn(b, at(0, 0, 1.5) * ZFW, { { 0.58, 5.86 }, { 0.4, 6.0 }, { 0, 6.06 } }, 14, W)
end

-- ================================================================ legs
-- Stovepipe legs: straight pipes, iron rings, round feet.
S.thighB = function(b: B)
	form(
		b,
		at(0, -0.5, 0) * DOWN,
		{ { 0, 1.2, 1.2 }, { 0.4, 1.6, 1.6 }, { 1.6, 1.6, 1.6 }, { 2.0, 1.3, 1.3 } },
		W,
		{ r = 0.7, bevel = 0.2, seg = 3 }
	)
end
S.shinB = function(b: B)
	form(b, at(0, -0.36, 0) * DOWN, { { 0, 1.6, 1.6 }, { 0.4, 2.0, 2.0 }, { 2.4, 2.2, 2.2 }, { 2.9, 2.4, 2.4 } }, W, {
		r = 1.0,
		bevel = 0.16,
		seg = 3,
		cuts = { 1.5 },
	})
	form(
		b,
		at(0, 0.02, -0.3),
		{ { 0, 1.5, 1.5 }, { 0.6, 1.4, 1.4 }, { 0.9, 0.9, 0.9 } },
		W,
		{ r = 0.6, bevel = 0.2, seg = 3 }
	)
end
S.shinBworks = function(b: B)
	drum(b, XAX, 0.62, 1.84, STEEL, BRASS)
	for _, y in { -0.75, -2.9 } do
		turn(
			b,
			at(0, y, 0) * rot(0, 0.2, 0),
			{ { 1.0, -0.18 }, { 1.2, -0.12 }, { 1.2, 0.12 }, { 1.0, 0.18 } },
			18,
			IRON
		)
	end
end
S.footB = function(b: B)
	turn(b, at(0, -0.92, -0.2), {
		{ 1.3, 0.1 },
		{ 1.62, 0.16 },
		{ 1.66, 0.5, mul(W, 0.9) },
		{ 1.36, 0.92, mul(W, 0.9) },
		{ 0.9, 1.16 },
	}, 20, W)
end
S.footBworks = function(b: B)
	turn(b, at(0, -0.92, -0.2), { { 1.4, 0 }, { 1.76, 0.04 }, { 1.76, 0.24 }, { 1.4, 0.3 } }, 20, IRON)
	drum(b, XAX, 0.5, 1.6, STEEL, BRASS)
	for i = -1, 1 do -- three iron toes
		form(
			b,
			at(0, -0.66, -0.3) * rot(0, -i * 0.56, 0) * at(0, 0, -1.0),
			{ { 0, 0.8, 0.5 }, { 0.8, 0.9, 0.56, 0, -0.02 }, { 1.3, 0.6, 0.36, 0, -0.08 } },
			IRON,
			{
				r = 0.18,
				bevel = 0.12,
				seg = 1,
			}
		)
	end
end
-- Bird legs: a blade of a shin and three claws.
S.thighC = function(b: B) -- a drumstick in feather trousers
	form(b, at(0, -0.05, 0) * DOWN, {
		{ 0, 1.5, 1.8 },
		{ 0.6, 2.2, 2.9 },
		{ 1.5, 1.7, 2.1 },
		{ 2.4, 0.9, 1.1 },
	}, W, { r = 0.7, bevel = 0.24 })
	for _, s in { -1, 1 } do
		for i = 0, 1 do
			plate(
				b,
				at(s * (1.02 - i * 0.1), -1.0 - i * 0.7, 0.2 - i * 0.1) * rot(0, -s * pi / 2, 0) * rot(-0.16, 0, 0),
				{ V2(0, -1.5), V2(0.8, -0.2), V2(0.8, 0.6), V2(-0.8, 0.6), V2(-0.8, -0.2) },
				0.34,
				W,
				{ bevel = 0.13, round = 0.3, puff = 0.14 }
			)
		end
	end
end
S.thighCworks = function(b: B)
	bellows(b, V(0, -2.3, 0), V(0, -3.0, 0), 0.56, 0.52, 3, HIDE, 14)
end
S.shinC = function(b: B) -- only a guard at the knee; the leg below it is bare
	form(b, at(0, 0.34, 0) * DOWN, {
		{ 0, 1.0, 1.1 },
		{ 0.5, 1.4, 1.5 },
		{ 1.2, 1.2, 1.2 },
		{ 1.7, 0.7, 0.7 },
	}, W, { r = 0.46, bevel = 0.2 })
end
S.shinCworks = function(b: B)
	Craft.hinge(b, XAX, 0.62, 1.8)
	local pts: { { any } } = { { 0.4, -3.4 } }
	for i = 0, 5 do
		local y = -3.2 + i * 0.38
		table.insert(pts, { 0.4, y })
		table.insert(pts, { 0.4, y + 0.22 })
		table.insert(pts, { 0.32, y + 0.3, mul(BRASS, 0.7) })
	end
	table.insert(pts, { 0.36, -0.8 })
	turn(b, at(0, 0, 0), pts, 14, BRASS)
end
S.footC = function(b: B)
	form(b, at(0, 0.1, 0.62), {
		{ 0, 0.9, 0.7 },
		{ 0.4, 1.3, 1.0 },
		{ 1.0, 1.3, 0.9 },
		{ 1.4, 1.0, 0.6 },
	}, W, { r = 0.36, bevel = 0.18 })
end
S.footCworks = function(b: B) -- three long toes in front and one behind, every joint a knuckle
	for i = -1, 2 do
		local back = i == 2
		local cf = at(0, -0.52, 0) * (if back then BACK else rot(0, -i * 0.62, 0))
		form(b, cf, {
			{ 0, 0.7, 0.7, 0, 0.1 },
			{ 0.7, 0.62, 0.6, 0, 0.02 },
			{ 1.1, 0.8, 0.76, 0, 0.04 },
			{ 1.6, 0.6, 0.58, 0, -0.04 },
			{ 2.0, 0.72, 0.66, 0, -0.04 },
		}, BRASS, { r = 0.3, bevel = 0.16 })
		if not back then
			form(b, cf * at(0, 0, -1.9), {
				{ 0, 0.5, 0.5, 0, 0.02 },
				{ 0.6, 0.4, 0.46, 0, 0 },
				{ 1.2, 0.14, 0.16, 0, -0.26 },
			}, INK, { r = 0.16, bevel = 0.05 })
		end
	end
end

-- The cooking pot stands on the splayed feet of an old range.
S.thighP = function(b: B)
	turn(b, at(0, 0, 0), {
		{ 0.8, -2.5 },
		{ 1.0, -2.4 },
		{ 1.06, -1.2 },
		{ 1.1, -0.2 },
		{ 0.9, 0.1 },
	}, 20, W)
end
S.shinP = function(b: B)
	turn(b, at(0, 0, 0), {
		{ 1.5, -3.1 },
		{ 1.9, -3.04 },
		{ 1.96, -2.8 },
		{ 1.62, -2.2, mul(W, 0.92) },
		{ 1.24, -1.5, mul(W, 0.92) },
		{ 1.1, -0.9, mul(W, 0.92) },
		{ 1.1, -0.5 },
		{ 0.9, -0.36 },
	}, 26, W)
	turn(
		b,
		at(0, 0.05, -0.5) * ZFW,
		{ { 1.0, -0.2 }, { 1.14, 0 }, { 1.1, 0.3 }, { 0.8, 0.62 }, { 0.4, 0.76 }, { 0, 0.8 } },
		24,
		W
	)
end
S.shinPworks = function(b: B)
	Craft.hinge(b, XAX, 0.8, 2.2)
	turn(b, at(0, -3.0, 0), { { 1.7, -0.24 }, { 2.04, -0.16 }, { 2.1, 0 }, { 2.02, 0.16 }, { 1.7, 0.2 } }, 26, CHINA)
	turn(b, at(0, -0.62, 0), { { 1.0, -0.16 }, { 1.2, -0.1 }, { 1.2, 0.08 }, { 1.0, 0.14 } }, 22, BRASS)
end
S.footP = function(b: B)
	turn(b, at(0, -0.92, -0.1), {
		{ 1.8, 0.2 },
		{ 2.06, 0.26 },
		{ 2.0, 0.56, mul(W, 0.92) },
		{ 1.3, 0.86, mul(W, 0.92) },
		{ 0.9, 0.9 },
	}, 26, W)
end
S.footPworks = function(b: B)
	turn(b, at(0, -0.92, -0.1), { { 1.8, 0 }, { 2.16, 0.04 }, { 2.16, 0.22 }, { 1.8, 0.28 } }, 26, IRON)
	-- a curled brass toe, like the foot of a bath
	form(b, at(0, -0.42, -1.5), {
		{ 0, 1.5, 0.9, 0, 0.1 },
		{ 0.5, 1.4, 0.86, 0, 0 },
		{ 1.0, 1.1, 0.72, 0, -0.1 },
		{ 1.4, 0.7, 0.5, 0, -0.2 },
	}, BRASS, { r = 0.34, bevel = 0.2 })
end

-- The cabinet walks on two transformers.
S.hipballF = function(b: B)
	form(
		b,
		at(1.2, 0.9, 0) * DOWN,
		{ { 0, 0.7, 2.2 }, { 1.7, 0.7, 2.2 } },
		W,
		{ r = 0.22, bevel = 0.2, cuts = { 1.3 } }
	)
end
S.thighF = function(b: B)
	form(
		b,
		at(0, -0.1, 0) * DOWN,
		{ { 0, 1.7, 1.8 }, { 0.3, 1.9, 2.0 }, { 2.3, 1.7, 1.8 } },
		W,
		{ r = 0.26, bevel = 0.2 }
	)
end
S.shinF = function(b: B)
	form(b, at(0, -0.5, 0) * DOWN, { { 0, 1.9, 1.9 }, { 0.3, 2.3, 2.3 }, { 2.5, 2.3, 2.3 }, { 2.8, 2.0, 2.0 } }, W, {
		r = 0.26,
		bevel = 0.18,
		cuts = { 0.5 },
	})
	for i = -2, 2 do -- cooling fins, back and front
		b:box(V(0.2, 1.5, 3.0), 0.07, at(i * 0.42, -2.1, 0), W)
	end
	form(
		b,
		at(0, 0.05, -0.4),
		{ { 0, 1.8, 2.1 }, { 0.7, 1.8, 2.0 }, { 0.95, 1.4, 1.6 } },
		W,
		{ r = 0.26, bevel = 0.16 }
	)
end
S.shinFworks = function(b: B)
	Craft.hinge(b, XAX, 0.8, 2.3)
	turn(b, at(0, -3.24, 0), { { 0.8, -0.3 }, { 1.0, -0.2 }, { 1.0, 0.2 }, { 0.8, 0.3 } }, 16, DARK)
	for _, y in { -1.3, -2.95 } do
		form(b, at(0, y + 0.1, 0) * DOWN, { { 0, 2.5, 2.5 }, { 0.2, 2.5, 2.5 } }, BRASS, { r = 0.28, bevel = 0.06 })
	end
end
S.footF = function(b: B)
	form(b, at(0, -0.3, 1.5), {
		{ 0, 2.7, 0.9 },
		{ 0.4, 2.9, 1.0 },
		{ 2.0, 2.9, 1.0 },
		{ 3.5, 2.9, 0.6, 0, -0.2 },
	}, W, { r = 0.24, bevel = 0.2, hard = true })
end
S.footFworks = function(b: B)
	form(b, at(0, -0.76, 1.8), { { 0, 3.2, 0.32 }, { 4.0, 3.2, 0.32 } }, DARK, { r = 0.1, bevel = 0.1, seg = 1 })
	b:box(V(3.1, 0.36, 0.5), 0.1, at(0, -0.56, -2.0), Color3.fromRGB(255, 204, 60))
	for i = -1, 1 do
		b:box(V(0.42, 0.38, 0.52), 0.04, at(i * 0.95, -0.56, -2.0) * rot(0, 0, 0.5), INK)
	end
end

-- The king wears a long coat, breeches and shoes with a buckle.
S.hipballK = function(b: B)
	form(b, at(1.24, 1.1, 0.1) * rot(0, 0, 0.18) * DOWN, {
		{ 0, 0.6, 2.2 },
		{ 0.6, 0.9, 3.0 },
		{ 2.0, 0.9, 3.4, 0, 0.1 },
		{ 3.2, 0.7, 3.5, 0, 0.2 },
	}, W, { r = 0.4, bevel = 0.24, seg = 3, cuts = { 2.8 } })
end
S.thighK = function(b: B)
	form(b, at(0, 0, 0) * DOWN, {
		{ 0, 1.8, 2.0 },
		{ 0.6, 2.3, 2.6 },
		{ 1.6, 2.4, 2.7 },
		{ 2.3, 1.6, 1.7 },
	}, W, { r = 1.0, bevel = 0.3, seg = 3 })
end
S.shinK = function(b: B)
	form(b, at(0, -0.1, 0) * DOWN, {
		{ 0, 2.7, 2.8 },
		{ 0.4, 2.6, 2.7 },
		{ 0.9, 1.9, 2.0 },
		{ 1.8, 2.2, 2.6, 0, 0.1 },
		{ 3.1, 1.9, 2.1 },
	}, W, { r = 0.9, bevel = 0.2, seg = 3 })
	form(b, at(0, 0.1, -0.5), {
		{ 0, 2.0, 2.2 },
		{ 0.4, 2.0, 2.16 },
		{ 0.8, 1.6, 1.7 },
		{ 1.0, 1.1, 1.2 },
	}, W, { r = 0.8, bevel = 0.24, seg = 3 })
end
S.shinKworks = function(b: B)
	Craft.hinge(b, XAX, 0.8, 2.5)
	turn(b, at(0, -1.2, 0), { { 0.9, -0.2 }, { 1.1, -0.12 }, { 1.1, 0.12 }, { 0.9, 0.2 } }, 20, HIDE)
end
S.footK = function(b: B)
	form(b, at(0, -0.24, 1.7), {
		{ 0, 1.8, 0.8, 0, -0.1 },
		{ 0.6, 2.5, 1.2, 0, 0 },
		{ 1.7, 2.7, 1.4, 0, 0.1 },
		{ 3.0, 2.7, 1.1, 0, -0.06 },
		{ 4.2, 1.9, 0.8, 0, -0.1 },
		{ 5.0, 0.8, 0.6, 0, 0.24 },
	}, W, { r = 0.5, bevel = 0.24, seg = 3 })
end
S.footKworks = function(b: B)
	form(b, at(0, -0.76, 1.9), {
		{ 0, 1.8, 0.32 },
		{ 0.6, 2.6, 0.32 },
		{ 3.2, 2.8, 0.32 },
		{ 4.6, 1.8, 0.32 },
	}, DARK, { r = 0.1, bevel = 0.1, seg = 1 })
	plate(b, at(0, 0.36, -1.0) * rot(pi / 2 - 0.3, 0, 0) * rot(pi, 0, 0) * BACK, oct(1.5, 1.2, 0.2), 0.2, BRASS, {
		bevel = 0.06,
		line = 0.12,
		round = 0.16,
	})
	b:blob(V(0.7, 0.7, 0.7), 2, at(0, 0.16, -3.5), CREAM)
end

-- ================================================================ the small hands, one for each of them
S.handPot = function(b: B) -- an oven glove
	form(b, at(0, -0.1, 1.3), {
		{ 0, 1.8, 1.8 },
		{ 0.7, 2.0, 1.7 },
		{ 1.8, 2.5, 1.6 },
		{ 2.8, 2.4, 1.4 },
		{ 3.5, 1.5, 0.9 },
	}, W, { r = 0.7, bevel = 0.4, seg = 3, cuts = { 0.9 } })
	form(b, at(-0.8, 0.1, 0.5) * rot(0.1, 0.8, 0), {
		{ 0, 0.9, 1.1 },
		{ 0.8, 1.0, 1.1 },
		{ 1.6, 0.9, 1.0 },
		{ 2.0, 0.5, 0.6 },
	}, W, { r = 0.44, bevel = 0.24, seg = 3 })
end
S.handPotworks = function(b: B) -- the spout of a coffee pot sticks out of it
	turn(
		b,
		at(0, -0.1, 1.2) * ZFW,
		{ { 0.9, -0.3 }, { 1.2, -0.24 }, { 1.26, 0 }, { 1.2, 0.24 }, { 0.9, 0.3 } },
		24,
		CHINA
	)
	b:tube(
		Mesh.curve({ V(0, 0.4, 0.7), V(0, 1.0, 0.1), V(0, 1.2, -0.9), V(0, 1.5, -1.9), V(0, 1.62, -2.7) }, 4),
		function(t: number): number
			return 0.56 - t * 0.24
		end,
		16,
		BRASS
	)
	turn(b, at(0, 1.62, -2.6) * rot(0.14, 0, 0) * ZFW, {
		{ 0.3, 0 },
		{ 0.46, 0.06 },
		{ 0.48, 0.24 },
		{ 0.34, 0.3 },
		{ 0.26, 0.16, INK },
		{ 0, 0.1, INK },
	}, 16, CHINA)
end
S.handFuse = function(b: B) -- a plug that looks for a socket
	form(b, at(0, -0.1, 1.3), {
		{ 0, 1.2, 1.2 },
		{ 0.6, 1.5, 1.5 },
		{ 1.1, 2.5, 2.3 },
		{ 2.4, 2.6, 2.4 },
		{ 2.8, 2.3, 2.1 },
	}, W, { r = 0.6, bevel = 0.26, seg = 3, cuts = { 1.6 } })
end
S.handFuseworks = function(b: B)
	for i, q in { V2(0, 0.58), V2(-0.66, -0.5), V2(0.66, -0.5) } do
		form(b, at(q.X, q.Y - 0.1, -1.3), {
			{ 0, 0.36, 0.62 },
			{ if i == 1 then 2.0 else 1.6, 0.34, 0.56 },
		}, BRASS, { r = 0.12, bevel = 0.1 })
	end
	bellows(b, V(0, -0.1, 1.7), V(0, -0.1, 0.8), 0.84, 0.72, 3, DARK, 16)
	turn(
		b,
		at(0, -0.24, -1.4) * ZFW,
		{ { 0.4, 0 }, { 0.4, 0.5 }, { 0.3, 0.56 }, { 0.22, 0.4, INK }, { 0, 0.4, INK } },
		14,
		STEEL
	)
end
S.handStove = function(b: B) -- a coal grab: three fingers around a nozzle
	turn(b, at(0, -0.1, 1.2) * ZFW, {
		{ 0.7, -0.2 },
		{ 1.1, 0 },
		{ 1.3, 0.5 },
		{ 1.24, 1.1 },
		{ 0.8, 1.4 },
	}, 22, W)
	for i = 0, 2 do
		local f = at(0, -0.1, 0.3) * rot(0, 0, i / 3 * 2 * pi)
		form(b, f * at(0, 0.8, 0) * rot(0.62, 0, 0), { { 0, 0.8, 0.7 }, { 1.0, 0.86, 0.76 }, { 1.5, 0.7, 0.6 } }, W, {
			r = 0.2,
			bevel = 0.14,
		})
		form(b, f * at(0, 1.62, -1.1) * rot(-0.42, 0, 0), {
			{ 0, 0.76, 0.66 },
			{ 0.8, 0.66, 0.54 },
			{ 1.7, 0.2, 0.2 },
		}, W, { r = 0.2, bevel = 0.1 })
	end
end
S.handStoveworks = function(b: B)
	turn(b, at(0, -0.1, -0.1) * ZFW, {
		{ 0.6, 0 },
		{ 0.56, 1.3 },
		{ 0.74, 1.4 },
		{ 0.74, 1.8 },
		{ 0.56, 1.86 },
		{ 0.44, 1.6, INK },
		{ 0, 1.5, INK },
	}, 18, BRASS)
	for i = 0, 2 do
		local f = at(0, -0.1, 0.3) * rot(0, 0, i / 3 * 2 * pi)
		drum(b, f * at(0, 1.62, -0.98) * XAX, 0.44, 1.0, BRASS, IRON)
	end
end
S.handHawk = function(b: B) -- a wing: five long feathers, spread
	for i = 0, 4 do
		local k = 1 - math.abs(i - 1.6) * 0.1
		plate(b, at(0.1, 0.2, 0.3 + i * 0.07) * rot(-0.86, 0, 0) * rot(0, 0, 0.75 - i * 0.44), {
			V2(0.24, 0),
			V2(0.5 * k, 1.6),
			V2(0.42 * k, 2.7 * k),
			V2(0, 3.5 * k),
			V2(-0.42 * k, 2.7 * k),
			V2(-0.5 * k, 1.6),
			V2(-0.24, 0),
		}, 0.26, W, { bevel = 0.1, round = 0.2, puff = 0.1 })
	end
end
S.handHawkworks = function(b: B)
	turn(b, at(0, -0.1, 1.1) * ZFW, { { 0.6, -0.2 }, { 0.8, 0 }, { 0.8, 0.8 }, { 0.6, 1.1 }, { 0, 1.2 } }, 18, STEEL)
	turn(b, at(0, -0.4, 0.2) * ZFW, {
		{ 0.4, 0 },
		{ 0.36, 1.9 },
		{ 0.5, 1.96, BRASS },
		{ 0.5, 2.6, BRASS },
		{ 0.4, 2.66, BRASS },
		{ 0.28, 2.5, INK },
		{ 0, 2.4, INK },
	}, 16, DARK)
	drum(b, at(0.1, 0.2, 0.36) * rot(-0.86, 0, 0) * rot(pi / 2, 0, 0), 0.5, 0.7, BRASS, STEEL)
end
S.handKing = function(b: B) -- a gloved fist
	form(b, at(0, -0.1, 1.2), {
		{ 0, 1.7, 1.7 },
		{ 0.6, 2.2, 2.1 },
		{ 1.5, 2.4, 2.1 },
		{ 1.9, 2.1, 1.8 },
	}, W, { r = 0.6, bevel = 0.26, seg = 3 })
	for i = 0, 3 do
		form(b, at(-0.87 + i * 0.58, -0.1, -0.5), { { 0, 0.56, 1.7 }, { 0.4, 0.56, 1.7 }, { 0.7, 0.44, 1.2 } }, W, {
			r = 0.24,
			bevel = 0.18,
		})
	end
end
S.handKingworks = function(b: B) -- around a sceptre that shoots
	turn(b, at(0, 1.2, 1.9) * ZFW, {
		{ 0, -0.1 },
		{ 0.4, 0 },
		{ 0.4, 0.3 },
		{ 0.26, 0.4 },
		{ 0.26, 2.6 },
		{ 0.5, 2.7 },
		{ 0.5, 2.9 },
		{ 0.3, 3.0 },
		{ 0.62, 3.2, MOSS },
		{ 0.86, 3.6, MOSS },
		{ 0.9, 3.9 },
		{ 0.96, 4.0 },
		{ 0.9, 4.14 },
		{ 0.7, 4.5, MOSS },
		{ 0.44, 4.7 },
		{ 0.5, 5.1 },
		{ 0.4, 5.2 },
		{ 0.26, 5.0, INK },
		{ 0, 4.9, INK },
	}, 18, BRASS)
	b:box(V(1.6, 0.4, 0.9), 0.14, at(0, 0.95, 0.1), BRASS)
	for i = 0, 3 do
		rivet(b, at(-0.87 + i * 0.58, 0.45, -1.16) * ZFW, 0.18, if i == 2 then CREAM else BRASS)
	end
end

-- ================================================================ how a part sits on your shoulder or back
S.perchworks = function(b: B)
	turn(b, at(0, -0.1, 0), { { 1.2, -0.3 }, { 1.34, -0.2 }, { 1.34, 0.1 }, { 1.1, 0.24 }, { 0.8, 0.26 } }, 20, BRASS)
	form(
		b,
		at(0, 1.5, 0) * DOWN,
		{ { 0, 1.3, 1.5 }, { 0.4, 1.0, 1.1 }, { 1.5, 0.9, 1.0 } },
		DARK,
		{ r = 0.3, bevel = 0.1 }
	)
	bellows(b, V(0, 0.2, 0), V(0, 1.0, 0), 0.82, 0.76, 3, Color3.fromRGB(255, 142, 44), 14)
	for _, s in { -1, 1 } do
		b:lathe({ V2(0.12, 0), V2(0.12, 1.3) }, 8, at(s * 0.9, 0.1, 0.3) * rot(0, 0, s * 0.16), STEEL)
	end
end
S.mast = function(b: B) -- a braced arm from the pack to the gun beside your head
	b:tube(
		Mesh.curve({ V(-1.5, -2.5, 0.9), V(-0.9, -1.9, 1.1), V(-0.1, -0.9, 0.7), V(0, -0.4, 0.3) }, 3),
		0.24,
		10,
		STEEL
	)
	drum(b, at(-0.9, -1.9, 1.1) * ZFW, 0.42, 0.7, BRASS, DARK, 14)
	form(b, at(0, -0.72, 1.0), { { 0, 1.3, 0.5 }, { 1.4, 1.3, 0.5 } }, DARK, { r = 0.18, bevel = 0.12 })
end
S.saddleworks = function(b: B) -- the bracket on the back
	plate(b, at(0, 0.1, 0.15) * BACK, oct(2.4, 2.6, 0.5), 0.5, DARK, { bevel = 0.14, line = 0.16, round = 0.24 })
	for _, x in { -0.8, 0.8 } do
		for _, y in { -0.7, 0.9 } do
			rivet(b, at(x, y, 0.4) * rot(pi / 2, 0, 0), 0.16, BRASS)
		end
	end
	turn(
		b,
		at(0, 0.1, 0.4) * rot(pi / 2, 0, 0),
		{ { 0.8, 0 }, { 0.9, 0.2 }, { 0.9, 0.6 }, { 0.7, 0.8 } },
		16,
		Color3.fromRGB(255, 142, 44)
	)
end
S.breech = function(b: B) -- the box of works behind a gun that rides on you
	form(
		b,
		at(0, 0, 0.9),
		{ { 0, 1.5, 1.5 }, { 0.4, 1.9, 1.9 }, { 1.5, 1.9, 1.9 }, { 1.9, 1.6, 1.6 } },
		W,
		{ r = 0.5, bevel = 0.24, cuts = { 0.7 } }
	)
end
S.breechworks = function(b: B)
	drum(b, at(0, 0, 0.96) * rot(pi / 2, 0, 0), 0.6, 0.3, BRASS, STEEL)
	for _, s in { -1, 1 } do
		drum(b, at(s * 0.98, 0, 0) * XAX, 0.36, 0.2, BRASS, STEEL, 12)
	end
end

return {
	Draw = S,
	Mirror = {
		"pauldronPot",
		"pauldronFuse",
		"pauldronStove",
		"pauldronHawk",
		"pauldronKing",
		"forearmHawk",
		"armPotworks",
		"armFuseworks",
		"armStoveworks",
		"armHawkworks",
		"armKingsoft",
		"cuffPotworks",
		"cuffFuseworks",
	},
}
