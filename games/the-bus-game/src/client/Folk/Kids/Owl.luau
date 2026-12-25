--!strict
--!native
-- Owl: a heart of pale feathers around the eyes, two small tufts, a round tummy, and wings that can hold a mug.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Cub = require(Folk.Cub)
local Dress = require(Folk.Dress)
local Shape = require(Folk.Shape)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs, max, sqrt = math.sin, math.cos, math.pi, math.clamp, math.abs, math.max, math.sqrt

local EYES: Shape.Eyes =
	{ x = 0.35, y = 0.62, z = -0.54, size = v3(0.3, 0.355, 0.2), turn = 0.36, iris = 0.9, tip = 0.03 }
local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.44, 0.04, -0.88, -0.05, 0.1) -- the flat face
Shape.pair(bumps, 0.78, -0.35, -0.4, 0.07, 0.14)
EYES.skull = Shape.skull(v3(1.5, 1.24, 1.28), cf(0, 0.6, 0), bumps)
local SKULL = EYES.skull :: Shape.Skull

local FUR: { Cub.Fur } = {
	{ fur = hex("BE8F62"), pale = hex("FFF3DC"), inner = hex("F2A084"), deep = hex("85583C"), eye = hex("8A5A22") },
	{ fur = hex("DAD6D6"), pale = hex("FFFFFF"), inner = hex("F4AFA4"), deep = hex("9A98AC"), eye = hex("4F6E8E") },
	{ fur = hex("9A90AE"), pale = hex("F8F1F4"), inner = hex("EE9FA8"), deep = hex("675E80"), eye = hex("6B4A2E") },
	{ fur = hex("8F6350"), pale = hex("F8E4CB"), inner = hex("EC9A84"), deep = hex("5E3D33"), eye = hex("4F6A44") },
}
local COATS: { Dress.Outfit } = {
	{
		cloth = "knit",
		base = hex("4F8C86"),
		second = hex("F6E7C6"),
		trim = hex("F6E7C6"),
		collar = "roll",
		front = "bands",
		bag = hex("C2573F"),
		trousers = hex("5C4A3C"),
		boot = hex("E0A33E"),
	},
	{
		cloth = "plaid",
		base = hex("D9A03F"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "scarf",
		front = "buttons",
		button = hex("7C3F2C"),
		bag = hex("5B78A0"),
		trousers = hex("6B4A34"),
		boot = hex("B4483A"),
	},
	{
		cloth = "cord",
		base = hex("C9687A"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "toggles",
		bag = hex("6E8C4A"),
		trousers = hex("4A4A5E"),
		boot = hex("5F6FA8"),
	},
	{
		cloth = "stripe",
		base = hex("FFF3DC"),
		second = hex("7A62A8"),
		trim = hex("FFF3DC"),
		collar = "round",
		front = "bib",
		bag = hex("D99A3E"),
		trousers = hex("7A62A8"),
		boot = hex("4F8C5E"),
	},
}
-- A kid is look number * 7 + 3. The three owls of the class are rows 2, 6 and 1 (tests/looks.spec.luau)
local LOOKS: { { any } } = {
	{ 3, 2, "" },
	{ 1, 1, "glasses" },
	{ 4, 1, "" },
	{ 1, 4, "" },
	{ 3, 3, "" },
	{ 2, 3, "bow" },
	{ 4, 2, "glasses" },
	{ 2, 4, "" },
	{ 1, 3, "plaster" },
	{ 4, 4, "bow" },
	{ 2, 1, "" },
	{ 3, 4, "glasses" },
}

local TRUNK = {
	{ 0.76, 0.58, 0.55, 0.0 },
	{ 0.66, 0.92, 0.84, 0.0 },
	{ 0.42, 1.18, 1.1, -0.02 },
	{ 0.14, 1.34, 1.26, -0.03 },
	{ -0.06, 1.28, 1.2, -0.02 },
	{ -0.2, 1.0, 0.92 },
	{ -0.25, 0.5, 0.42 },
}

-- how far d lies inside the heart: above 0 inside, seen from the front. Two round lobes and a point below
local function heart(d: Vector3): number
	if d.Z > -0.05 then
		return -1
	end
	local x, y = abs(d.X), d.Y
	local lobe = 0.5 - sqrt((x - 0.38) ^ 2 + (y - 0.12) ^ 2)
	local k = clamp((y + 0.74) / 0.8, 0, 1)
	local point = math.min(0.84 * k ^ 0.7 - x, 0.1 - y)
	return max(lobe, point)
end

local function paint(c: Cub.Fur): (Vector3, Vector3) -> Color3
	return function(d, _)
		local h = heart(d)
		local col: Color3 = c.fur:Lerp(c.deep, clamp((d.Y - 0.3) * 0.7, 0, 0.35))
		-- behind, the dark crown ends in four soft waves
		if d.Z > -0.2 then
			local wave = 0.3 - 0.2 * abs(sin(math.atan2(d.X, d.Z) * 2))
			col = col:Lerp(c.deep, 0.42 * clamp((d.Y - wave) * 9 + 0.5, 0, 1) * clamp((d.Z + 0.2) * 4, 0, 1))
		end
		-- a soft dark line around the heart, then the pale feathers, whiter towards the beak
		col = col:Lerp(c.deep, 0.6 * clamp(1 - abs(h + 0.03) / 0.075, 0, 1))
		col = col:Lerp(c.pale, clamp(h / 0.05, 0, 1))
		for s = -1, 1, 2 do
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.7, -0.38, -0.7).Unit, 0.024) * 1.1, 0, 0.7))
		end
		return col
	end
end

local BEAK = hex("F0A63E")
local function face(b: Mesh.Builder)
	-- a small soft beak, round at its tip
	b:blob(v3(0.2, 0.235, 0.2), 3, Shape.spot(SKULL, 0, 0.475, 0.012) * ang(0.12, 0, 0), BEAK, function(d)
		return 1 - 0.3 * max(0, -d.Y) * (0.3 + abs(d.X))
	end)
end

-- three round feathers in one tuft: soft, and never as high as an ear
local function tuft(c: Cub.Fur, s: number): Mesh.Builder
	local b = Mesh.new()
	for i = 0, 2 do
		b:blob(
			v3(0.17, 0.4 - i * 0.07, 0.12),
			2,
			ang(0, 0, -s * (0.35 + i * 0.42)) * cf(0, 0.12 - i * 0.012, i * 0.035),
			c.fur:Lerp(c.deep, 0.5 - i * 0.2)
		)
	end
	b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.06 })
	return b
end

local function tail(c: Cub.Fur): Mesh.Builder
	local b = Mesh.new()
	for _, i in { -1, 1, 0 } do
		b:blob(
			v3(0.24, 0.44 - abs(i) * 0.05, 0.08),
			2,
			ang(-0.95, 0, i * 0.4) * cf(0, -0.16, -abs(i) * 0.015),
			c.fur:Lerp(c.deep, if i == 0 then 0.15 else 0.4)
		)
	end
	return b
end

local MOUTH = v3(0, 0.29, -0.6)
local on: Shape.On = { skull = SKULL, at = MOUTH, tip = 0.1, high = 0.55, proud = 0.008 }

return Cub.new({
	kind = "owl",
	key = "owlet", -- "owl" are the meshes of Mrs. Park (Grown/Staff)
	fur = FUR,
	coats = COATS,
	looks = LOOKS,
	eyes = EYES,
	paint = paint,
	face = face,
	lid = 0.85,
	pieces = {
		earL = function(c)
			return tuft(c, -1)
		end,
		earR = function(c)
			return tuft(c, 1)
		end,
		tail = tail,
	},
	mouths = Shape.mouths(0.2, false, nil, nil, on),
	frame = hex("8A4B2A"),
	bow = { at = v2(0.53, 0.92), colour = hex("4F8C86"), size = 0.85 },
	plaster = v2(-0.62, 0.84),
	-- a bare wing under a knitted cuff: broad and flat, three round feathers for fingers and a thumb, darker to the tips
	fore = function(b, c, o)
		local from = #b.p
		Carve.skin(
			b,
			Carve.flow(
				Carve.slices({
					{ 0.135, 0.03 },
					{ 0.08, 0.25 },
					{ 0, 0.29, 0.31 },
					{ -0.14, 0.24, 0.41 },
					{ -0.27, 0.19, 0.4 },
					{ -0.35, 0.1, 0.22 },
				}),
				2
			),
			14,
			c.fur
		)
		for i = -1, 1 do
			b:blob(
				v3(0.15, 0.3, 0.17),
				3,
				cf(0, -0.27 + abs(i) * 0.03, i * 0.135) * ang(-i * 0.2, 0, 0),
				c.fur:Lerp(c.deep, 0.15)
			)
		end
		for i = from + 1, #b.p do
			b.c[i] = b.c[i]:Lerp(c.deep, clamp((-0.2 - b.p[i].Y) * 3, 0, 0.45))
		end
		b:blob(v3(0.12, 0.2, 0.12), 2, cf(0, -0.15, -0.21) * ang(0.6, 0, 0), c.fur)
		Shape.plain(b, from)
		Shape.ring(b, 0.0, 0.15, 0.16, 0.045, o.trim, 0, 0, 8)
	end,
	rig = {
		trunk = TRUNK,
		hip = 0.44,
		neck = v3(0, 0.71, -0.02),
		shoulder = v3(0.5, 0.52, -0.03),
		arm = 0.32,
		foreLong = 0.39,
		soft = { 0.18, 0.165 },
		leg = { x = 0.25, long = 0.44 },
		sitUp = 0.17,
		mouth = MOUTH,
		mouthTip = 0.1,
		nose = v3(0.03, 0.42, -0.78),
		tip = { at = Shape.spot(SKULL, 0, 0.475, 0.014) * ang(0.12, 0, 0), size = v3(0.2, 0.235, 0.205), drip = 0.03 },
		brow = v3(0.33, 0.98, -0.52),
		cap = cf(0, 1.15, -0.04) * ang(-0.06, 0, -0.05),
		capSize = 0.8,
		bag = cf(0, 0.33, 0.55),
		gait = "waddle",
		stride = 0.74,
		dangle = {
			earL = {
				parent = "head",
				at = cf(-0.52, 1.0, 0.02),
				stiff = 90,
				damp = 7,
				gain = 0.6,
				droop = 0.7,
				side = -1,
			},
			earR = {
				parent = "head",
				at = cf(0.52, 1.0, 0.02),
				stiff = 90,
				damp = 7,
				gain = 0.6,
				droop = 0.7,
				side = 1,
			},
			tail = { parent = "body", at = cf(0, 0.0, 0.52), stiff = 80, damp = 7, wag = 0.3 },
		},
	},
})
