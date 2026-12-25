--!strict
--!native
-- Frog: the eyes on two soft bumps on top, a small cap between them, a wide calm smile, rubber boots. Matte skin, no warts.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Cub = require(Folk.Cub)
local Dress = require(Folk.Dress)
local Shape = require(Folk.Shape)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local clamp, abs = math.clamp, math.abs

local EYES: Shape.Eyes =
	{ x = 0.47, y = 0.94, z = -0.4, size = v3(0.285, 0.33, 0.2), turn = 0.26, iris = 0.88, tip = 0 }
local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.56, 0.78, -0.3, 0.5, 0.045) -- the bumps the eyes lie on
Shape.pair(bumps, 0.8, -0.28, -0.5, 0.1, 0.14) -- full cheeks
EYES.skull = Shape.skull(v3(1.5, 1.04, 1.2), cf(0, 0.52, 0), bumps)
local SKULL = EYES.skull :: Shape.Skull

local FUR: { Cub.Fur } = {
	{ fur = hex("93BF6E"), pale = hex("F6F3D2"), inner = hex("F29E8C"), deep = hex("5F8A48"), eye = hex("5A3B22") },
	{ fur = hex("6FB09E"), pale = hex("EFF6E2"), inner = hex("F2A096"), deep = hex("417A6C"), eye = hex("3F5A32") },
	{ fur = hex("D6C765"), pale = hex("FFF8DC"), inner = hex("F29C7C"), deep = hex("A08A3A"), eye = hex("4F6A52") },
	{ fur = hex("8FB2CF"), pale = hex("F3F7F2"), inner = hex("F0A0A2"), deep = hex("5B7F9E"), eye = hex("54406B") },
}
local COATS: { Dress.Outfit } = {
	{
		cloth = "stripe",
		base = hex("FFF6E2"),
		second = hex("D9604B"),
		trim = hex("B4483A"),
		collar = "sailor",
		front = "none",
		bag = hex("5B78A0"),
		trousers = hex("B4483A"),
		boot = hex("E9B33C"),
	},
	{
		cloth = "cord",
		base = hex("E2A23C"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "buttons",
		button = hex("7C4F36"),
		bag = hex("B4543A"),
		trousers = hex("5C4A3C"),
		boot = hex("D9604B"),
	},
	{
		cloth = "knit",
		base = hex("7F6AA8"),
		second = hex("F6E7C6"),
		trim = hex("F6E7C6"),
		collar = "roll",
		front = "bands",
		bag = hex("D99A3E"),
		trousers = hex("4A4A5E"),
		boot = hex("4F8C86"),
	},
	{
		cloth = "plaid",
		base = hex("E08A78"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "toggles",
		bag = hex("6E8C4A"),
		trousers = hex("4B5D86"),
		boot = hex("3F6FA6"),
	},
}
-- A kid is look number * 7 + 3. The four frogs of the class are rows 2, 6, 3 and 10 (tests/looks.spec.luau)
local LOOKS: { { any } } = {
	{ 1, 4, "" },
	{ 1, 1, "" },
	{ 3, 3, "bow" },
	{ 2, 1, "plaster" },
	{ 4, 3, "" },
	{ 2, 2, "" },
	{ 1, 3, "bow" },
	{ 3, 4, "" },
	{ 2, 4, "" },
	{ 4, 4, "plaster" },
}

local TRUNK = {
	{ 0.74, 0.6, 0.56, 0.0 },
	{ 0.64, 0.88, 0.8, 0.0 },
	{ 0.4, 1.1, 1.0, -0.01 },
	{ 0.13, 1.24, 1.14, -0.02 },
	{ -0.06, 1.22, 1.12, -0.01 },
	{ -0.19, 0.98, 0.88 },
	{ -0.24, 0.5, 0.42 },
}

local function paint(c: Cub.Fur): (Vector3, Vector3) -> Color3
	return function(d, _)
		-- pale below the smile and up to the cheeks
		local line = -0.2 + 0.16 * abs(d.X)
		local col = c.fur:Lerp(c.pale, clamp((line - d.Y) * 5 + 0.4, 0, 1) * clamp(-d.Z * 3 + 0.4, 0, 1))
		-- a few large soft spots behind
		for _, q in
			{
				{ 0.4, 0.35, 0.85, 0.05 },
				{ -0.35, 0.05, 0.93, 0.07 },
				{ 0.3, -0.3, 0.9, 0.04 },
				{ -0.7, 0.42, 0.58, 0.04 },
			}
		do
			local k = Shape.near(d, v3(q[1], q[2], q[3]).Unit, q[4])
			col = col:Lerp(c.deep, clamp((k - 0.4) * 5, 0, 1) * 0.28)
		end
		for s = -1, 1, 2 do
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.74, -0.1, -0.66).Unit, 0.026) * 1.15, 0, 0.8))
		end
		return col
	end
end

local function face(b: Mesh.Builder, c: Cub.Fur)
	for s = -1, 1, 2 do
		b:blob(v3(0.045, 0.028, 0.03), 1, Shape.spot(SKULL, s * 0.075, 0.56, 0.002), c.deep:Lerp(Shape.BLACK, 0.25))
	end
end

local MOUTH = v3(0, 0.38, -0.62)
local on: Shape.On = { skull = SKULL, at = MOUTH, tip = 0.1, high = 0.64, proud = 0.008 }
local mouths = Shape.mouths(0.42, false, nil, nil, on)
mouths.smile = Cub.line(on, 0.62, 0.022, function(t)
	return 0.075 * t * t + 0.03 * abs(t) ^ 6 - 0.02
end)
mouths.small = Cub.line(on, 0.4, 0.02, function(t)
	return 0.02 * t * t
end)

return Cub.new({
	kind = "frog",
	key = "frog",
	fur = FUR,
	coats = COATS,
	looks = LOOKS,
	eyes = EYES,
	paint = paint,
	face = face,
	pieces = {},
	mouths = mouths,
	frame = hex("7A3F5E"),
	bow = { at = v2(0.62, 0.74), colour = hex("D9604B"), size = 0.8 },
	plaster = v2(-0.42, 0.6),
	fore = function(b, c, o)
		Carve.skin(
			b,
			Carve.flow(
				Carve.slices({
					{ 0.13, 0.03 },
					{ 0.08, 0.24 },
					{ 0, 0.29 },
					{ -0.1, 0.295 },
					{ -0.16, 0.29 },
					{ -0.19, 0.21 },
				}),
				2
			),
			12,
			o.base
		)
		Shape.ring(b, -0.165, 0.125, 0.125, 0.038, o.trim, 0, 0, 7)
		-- three fingers and a thumb, every one with a round tip
		local from = #b.p
		b:blob(v3(0.24, 0.24, 0.26), 2, cf(0, -0.25, 0), c.fur)
		for i = -1, 1 do
			b:blob(v3(0.11, 0.16, 0.11), 2, cf(0, -0.335 + abs(i) * 0.02, i * 0.09), c.fur)
		end
		b:blob(v3(0.115, 0.15, 0.115), 2, cf(0, -0.24, -0.16) * ang(0.7, 0, 0), c.fur)
		Shape.plain(b, from)
	end,
	rig = {
		trunk = TRUNK,
		hip = 0.46,
		neck = v3(0, 0.72, -0.02),
		shoulder = v3(0.47, 0.5, -0.04),
		arm = 0.32,
		foreLong = 0.4,
		soft = { 0.165, 0.145 },
		leg = { x = 0.25, long = 0.46, thick = 0.18 },
		sitUp = 0.17,
		mouth = MOUTH,
		mouthTip = 0.1,
		nose = v3(0.08, 0.54, -0.66),
		tip = { at = Shape.spot(SKULL, 0, 0.55, 0.0), size = v3(0.2, 0.09, 0.07), drip = 0.03 },
		brow = v3(0.5, 1.16, -0.38),
		cap = cf(0, 1.015, 0.03) * ang(0.19, 0, 0),
		capSize = 0.5,
		bag = cf(0, 0.32, 0.52),
		gait = "hop",
		stride = 0.95,
		dangle = {},
	},
})
