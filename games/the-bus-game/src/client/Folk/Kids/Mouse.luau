--!strict
--!native
-- Mouse: the smallest of the class. Two very large round ears, a tiny nose on a small pointed face, a long thin tail.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Cub = require(Folk.Cub)
local Dress = require(Folk.Dress)
local Shape = require(Folk.Shape)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local clamp, max = math.clamp, math.max

local EYES: Shape.Eyes =
	{ x = 0.33, y = 0.51, z = -0.44, size = v3(0.255, 0.31, 0.18), turn = 0.46, iris = 0.86, tip = 0.05 }
local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.7, -0.42, -0.52, 0.13, 0.12) -- cheeks
table.insert(bumps, Shape.bump(0, -0.26, -0.97, 0.21, 0.075)) -- the face runs out into a small snout
Shape.pair(bumps, 0.47, 0.06, -0.83, -0.05, 0.05) -- where the eyes lie
EYES.skull = Shape.skull(v3(1.28, 1.06, 1.1), cf(0, 0.52, 0), bumps)
local SKULL = EYES.skull :: Shape.Skull

local FUR: { Cub.Fur } = {
	{ fur = hex("BDB4B6"), pale = hex("FFF6EE"), inner = hex("F4B1B0"), deep = hex("857B84"), eye = hex("5A4A6B") },
	{ fur = hex("B78E6C"), pale = hex("FBEBD3"), inner = hex("F1A595"), deep = hex("7A5640"), eye = hex("4F6A52") },
	{ fur = hex("F3E5CF"), pale = hex("FFFDF6"), inner = hex("F5AFA4"), deep = hex("B99A7C"), eye = hex("7A4A32") },
	{ fur = hex("98A3B8"), pale = hex("F6F5F2"), inner = hex("F0AAB0"), deep = hex("66718A"), eye = hex("35527A") },
}
local COATS: { Dress.Outfit } = {
	{
		cloth = "plaid",
		base = hex("D9604B"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "buttons",
		button = hex("F0C668"),
		bag = hex("4B6A8E"),
		trousers = hex("5C4A3C"),
		boot = hex("E9B33C"),
	},
	{
		cloth = "knit",
		base = hex("5F8FB0"),
		second = hex("F6E7C6"),
		trim = hex("F6E7C6"),
		collar = "roll",
		front = "bands",
		bag = hex("C98B3C"),
		trousers = hex("7C5B45"),
		boot = hex("B4483A"),
	},
	{
		cloth = "stripe",
		base = hex("FFF6E2"),
		second = hex("6E9C5C"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "bib",
		bag = hex("B4543A"),
		trousers = hex("6E9C5C"),
		boot = hex("7A5A8E"),
	},
	{
		cloth = "cord",
		base = hex("E6A93F"),
		second = hex("7A4632"),
		trim = hex("FFF0CF"),
		collar = "hood",
		front = "toggles",
		bag = hex("8A6AA8"),
		trousers = hex("4B5D86"),
		boot = hex("4F8C86"),
	},
}
-- A kid is look number * 7 + 3. The four mice of the class are rows 7, 9, 4 and 11 (tests/looks.spec.luau)
local LOOKS: { { any } } = {
	{ 1, 2, "" },
	{ 2, 4, "" },
	{ 3, 1, "bow" },
	{ 3, 4, "bow" },
	{ 4, 1, "" },
	{ 1, 3, "plaster" },
	{ 2, 1, "glasses" },
	{ 4, 3, "glasses" },
	{ 1, 2, "" },
	{ 2, 2, "" },
	{ 4, 3, "plaster" },
	{ 3, 3, "" },
}

local TRUNK = {
	{ 0.7, 0.5, 0.47, 0.0 },
	{ 0.6, 0.72, 0.66, 0.0 },
	{ 0.38, 0.92, 0.85, -0.01 },
	{ 0.13, 1.04, 0.96, -0.02 },
	{ -0.05, 1.02, 0.94, -0.01 },
	{ -0.17, 0.82, 0.74 },
	{ -0.22, 0.42, 0.36 },
}

local function paint(c: Cub.Fur): (Vector3, Vector3) -> Color3
	return function(d, _)
		local m = Shape.near(d, v3(0, -0.5, -0.85).Unit, 0.13) * 1.3
		for s = -1, 1, 2 do
			m += Shape.near(d, v3(s * 0.6, -0.5, -0.6).Unit, 0.1) * 0.7
		end
		local col = c.fur:Lerp(c.pale, clamp((m - 0.42) * 2.2, 0, 1))
		-- a little darker on the crown
		col = col:Lerp(c.deep, clamp((d.Y - 0.45) * 0.5, 0, 0.25))
		for s = -1, 1, 2 do
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.78, -0.34, -0.62).Unit, 0.032) * 1.15, 0, 0.85))
		end
		return col
	end
end

local TIP = Shape.spot(SKULL, 0, 0.405, 0.012)
local function face(b: Mesh.Builder, c: Cub.Fur)
	local from = #b.p
	b:blob(v3(0.125, 0.1, 0.095), 3, TIP, hex("E88C90"))
	Shape.gloss(b, from, TIP.Position, v3(0.125, 0.1, 0.095), 0.3)
	for s = -1, 1, 2 do
		for w = 0, 1 do
			local y = 0.33 + w * 0.045
			local at = v3(s * 0.17, y, (Shape.front(SKULL, s * 0.17, y)))
			b:tube(
				{ at, at + v3(s * 0.19, w * 0.04 - 0.01, 0.06), at + v3(s * 0.33, w * 0.09 - 0.05, 0.16) },
				0.007,
				4,
				c.pale
			)
		end
	end
end

-- it lies behind the bag, comes round at one side and swings up in a wide soft bow
local function tail(c: Cub.Fur): Mesh.Builder
	local b = Mesh.new()
	b:tube(
		Mesh.curve({
			v3(0, 0, -0.1),
			v3(0.26, -0.08, 0.12),
			v3(0.62, -0.06, 0.16),
			v3(0.92, 0.12, 0.08),
			v3(0.98, 0.42, 0.0),
			v3(0.84, 0.66, 0.0),
			v3(0.92, 0.92, 0.0),
			v3(1.1, 1.0, 0.0),
		}, 5),
		function(t)
			return (0.066 - 0.026 * t) * math.sqrt(max(0.05, 1 - clamp((t - 0.95) / 0.05, 0, 1) ^ 2))
		end,
		9,
		c.inner:Lerp(c.fur, 0.3)
	)
	b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.08 })
	return b
end

local MOUTH = v3(0, 0.27, -0.64)
local on: Shape.On = { skull = SKULL, at = MOUTH, tip = 0.2, high = 0.6, line = 0.375, proud = 0.008 }
local mouths = Shape.mouths(0.2, false, nil, nil, on)
mouths.smile = Cub.line(on, 0.19, 0.017, function(t)
	return 0.055 * t * t - 0.045
end)

return Cub.new({
	kind = "mouse",
	key = "mouse",
	fur = FUR,
	coats = COATS,
	looks = LOOKS,
	eyes = EYES,
	paint = paint,
	face = face,
	pieces = {
		earL = function(c)
			return Cub.disc(c, -1, 0.8, 0.8, 0.95)
		end,
		earR = function(c)
			return Cub.disc(c, 1, 0.8, 0.8, 0.95)
		end,
		brush = tail,
	},
	mouths = mouths,
	frame = hex("B4483A"),
	bow = { at = v2(0.5, 0.74), colour = hex("4F8C86"), size = 0.9 },
	plaster = v2(-0.42, 0.28),
	rig = {
		trunk = TRUNK,
		hip = 0.42,
		neck = v3(0, 0.67, -0.02),
		shoulder = v3(0.38, 0.47, -0.04),
		arm = 0.29,
		foreLong = 0.35,
		soft = { 0.148, 0.128 },
		leg = { x = 0.2, long = 0.42, thick = 0.155 },
		sitUp = 0.16,
		mouth = MOUTH,
		mouthTip = 0.2,
		nose = v3(0.03, 0.4, -0.72),
		tip = { at = TIP, size = v3(0.14, 0.112, 0.105), drip = 0.04 },
		brow = v3(0.3, 0.84, -0.43),
		cap = cf(0, 1.01, -0.06) * ang(-0.08, 0, -0.04),
		capSize = 0.62,
		bag = cf(0, 0.28, 0.45),
		bagSize = 0.86,
		wrap = v3(0.94, 0.94, 0.94),
		gait = "step",
		stride = 0.66,
		swing = 0.75,
		waddle = 0.07,
		dangle = {
			earL = {
				parent = "head",
				at = cf(-0.49, 0.76, 0.06),
				stiff = 70,
				damp = 6,
				gain = 0.9,
				droop = 0.7,
				side = -1,
			},
			earR = {
				parent = "head",
				at = cf(0.49, 0.76, 0.06),
				stiff = 70,
				damp = 6,
				gain = 0.9,
				droop = 0.7,
				side = 1,
			},
			brush = { parent = "body", at = cf(0, 0.0, 0.38), stiff = 45, damp = 5, wag = 0.2 },
		},
	},
})
