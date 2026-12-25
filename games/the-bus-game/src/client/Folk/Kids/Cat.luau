--!strict
--!native
-- Cat: soft stripes on a round head, small round ears beside the cap, a mouth like a w, and a long tail that curls at its end.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Cub = require(Folk.Cub)
local Dress = require(Folk.Dress)
local Shape = require(Folk.Shape)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, clamp, abs, max = math.sin, math.pi, math.clamp, math.abs, math.max

local EYES: Shape.Eyes =
	{ x = 0.385, y = 0.57, z = -0.5, size = v3(0.285, 0.34, 0.2), turn = 0.44, iris = 0.88, tip = 0.05 }
local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.74, -0.4, -0.5, 0.12, 0.12) -- cheeks
Shape.pair(bumps, 0.15, -0.36, -0.93, 0.075, 0.035) -- a short muzzle in two halves
Shape.pair(bumps, 0.47, 0.04, -0.83, -0.05, 0.055) -- where the eyes lie
EYES.skull = Shape.skull(v3(1.5, 1.2, 1.24), cf(0, 0.59, 0), bumps)
local SKULL = EYES.skull :: Shape.Skull

-- mark: "stripes", "patch" (one ear and one eye in another colour) or "bib" (dark, with a white muzzle)
local FUR: { Cub.Fur } = {
	{
		fur = hex("A9AEBB"),
		pale = hex("FAF6EE"),
		inner = hex("F2A9A8"),
		deep = hex("71778C"),
		eye = hex("4F6A52"),
		mark = "stripes",
	},
	{
		fur = hex("E9B777"),
		pale = hex("FFF4DF"),
		inner = hex("F2A48C"),
		deep = hex("C07F45"),
		eye = hex("4C6A44"),
		mark = "stripes",
	},
	{
		fur = hex("F7ECDA"),
		pale = hex("FFFDF8"),
		inner = hex("F3A9A0"),
		deep = hex("B98058"),
		eye = hex("5A7391"),
		mark = "patch",
	},
	{
		fur = hex("77707F"),
		pale = hex("FBF5EC"),
		inner = hex("EFA3A6"),
		deep = hex("4F4A5A"),
		eye = hex("6B5A2E"),
		mark = "bib",
	},
}
local COATS: { Dress.Outfit } = {
	{
		cloth = "knit",
		base = hex("E8B04A"),
		second = hex("FFF3D6"),
		trim = hex("FFF3D6"),
		collar = "roll",
		front = "bands",
		bag = hex("4F8C86"),
		trousers = hex("6B5A7E"),
	},
	{
		cloth = "plaid",
		base = hex("6FA58E"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "buttons",
		button = hex("7C4F36"),
		bag = hex("C2573F"),
		trousers = hex("5C4A3C"),
	},
	{
		cloth = "stripe",
		base = hex("FFF3DC"),
		second = hex("B4567A"),
		trim = hex("FFF6E2"),
		collar = "round",
		front = "bib",
		bag = hex("5B78A0"),
		trousers = hex("B4567A"),
	},
	{
		cloth = "cord",
		base = hex("D9715A"),
		second = hex("F6E7C6"),
		trim = hex("F6E7C6"),
		collar = "scarf",
		front = "toggles",
		bag = hex("E0A33E"),
		trousers = hex("4B5D86"),
	},
}
-- A kid is look number * 7 + 3. The four cats of the class are rows 9, 12, 7 and 2 (tests/looks.spec.luau)
local LOOKS: { { any } } = {
	{ 1, 2, "" },
	{ 2, 2, "" },
	{ 3, 4, "bow" },
	{ 4, 1, "plaster" },
	{ 1, 4, "glasses" },
	{ 2, 3, "" },
	{ 3, 3, "bow" },
	{ 4, 4, "" },
	{ 4, 1, "" },
	{ 2, 1, "plaster" },
	{ 3, 2, "glasses" },
	{ 1, 4, "glasses" },
}

local TRUNK = {
	{ 0.76, 0.54, 0.5, 0.0 },
	{ 0.66, 0.8, 0.74, 0.0 },
	{ 0.42, 1.04, 0.96, -0.01 },
	{ 0.15, 1.18, 1.08, -0.03 },
	{ -0.05, 1.16, 1.06, -0.02 },
	{ -0.18, 0.94, 0.84 },
	{ -0.23, 0.48, 0.4 },
}

local function paint(c: Cub.Fur): (Vector3, Vector3) -> Color3
	return function(d, _)
		local col: Color3 = c.fur
		local muzzle = Shape.near(d, v3(0, -0.45, -0.9).Unit, 0.1) * 1.4
		if c.mark == "bib" then
			-- the white runs up between the eyes in a soft point
			muzzle += Shape.near(d, v3(0, -0.05, -1).Unit, 0.03) * 1.1
			for s = -1, 1, 2 do
				muzzle += Shape.near(d, v3(s * 0.5, -0.5, -0.7).Unit, 0.09)
			end
			muzzle += clamp(-d.Y * 1.3 - 0.35, 0, 1) * clamp(-d.Z * 2, 0, 1)
		else
			for s = -1, 1, 2 do
				muzzle += Shape.near(d, v3(s * 0.5, -0.1, -0.84).Unit, 0.07) * 0.75
			end
		end
		if c.mark == "stripes" then
			-- three over the forehead, two at each cheek, broad soft ones over the back of the head
			local k = 0
			if d.Z < 0.1 and d.Y > 0.3 then
				local edge = clamp((d.Y - 0.36) * 7, 0, 1)
				for i = -1, 1 do
					k = max(k, clamp(1.35 - abs(d.X - i * 0.2) / 0.062, 0, 1) * edge)
				end
			end
			local side = clamp((abs(d.X) - 0.72) * 9, 0, 1) * clamp((0.15 - d.Z) * 4, 0, 1)
			for _, y in { -0.02, -0.26 } do
				k = max(k, clamp(1.35 - abs(d.Y - y - 0.12 * d.Z) / 0.065, 0, 1) * side)
			end
			-- behind: bands that come round from the sides and fade towards the middle
			local back = clamp((d.Z - 0.15) * 4, 0, 1) * clamp((abs(d.X) - 0.16) * 2.6, 0, 1)
			for _, y in { 0.36, 0.05, -0.26 } do
				k = max(k, clamp(1.45 - abs(d.Y - y - 0.3 * (d.Z - 0.6)) / 0.085, 0, 1) * back)
			end
			col = col:Lerp(c.deep, k * 0.62)
		elseif c.mark == "patch" then
			local one = Shape.near(d, v3(0.62, 0.42, -0.6).Unit, 0.13)
			local two = Shape.near(d, v3(-0.55, 0.3, 0.75).Unit, 0.13)
			col = col:Lerp(hex("E3A469"), clamp((one - 0.42) * 7, 0, 1))
			col = col:Lerp(hex("8C7B78"), clamp((two - 0.42) * 7, 0, 1))
		end
		col = col:Lerp(c.pale, clamp((muzzle - 0.42) * 2.6, 0, 1))
		for s = -1, 1, 2 do
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.8, -0.38, -0.62).Unit, 0.028) * 1.15, 0, 0.8))
		end
		return col
	end
end

local function face(b: Mesh.Builder, c: Cub.Fur)
	-- a small nose, broad above and round below
	local tip = Shape.spot(SKULL, 0, 0.455, 0.008)
	local from = #b.p
	b:blob(v3(0.15, 0.095, 0.09), 3, tip, hex("DE7F84"), function(d)
		return 1 - 0.3 * max(0, -d.Y) * abs(d.X)
	end)
	Shape.gloss(b, from, tip.Position, v3(0.15, 0.095, 0.09), 0.25)
	for s = -1, 1, 2 do
		for w = -1, 1 do
			local y = 0.36 + w * 0.045
			local at = v3(s * 0.25, y, (Shape.front(SKULL, s * 0.25, y)))
			b:tube(
				{ at, at + v3(s * 0.24, w * 0.035, 0.03), at + v3(s * 0.45, w * 0.085 - 0.02, 0.13) },
				0.008,
				4,
				if c.mark == "bib" then hex("E9E2DA") else c.pale
			)
		end
	end
end

-- a small ear: broad at its foot, round at the top, wider than it is high. A fox has long ones that stand out like sails
local function ear(c: Cub.Fur, s: number, grown: boolean): Mesh.Builder
	local b = Mesh.new()
	local lean = if grown then 0.36 else 0.6
	local up = v3(s * sin(lean), math.cos(lean), 0)
	local path, rows = {}, {}
	for i = 0, 18 do
		local t = sin(i / 18 * pi / 2)
		path[i + 1] = up * (t * 0.58 - 0.14) + v3(0, 0, 0.03 * sin(t * pi))
	end
	local function broad(t: number): number
		return 0.54 * (1 - 0.5 * t ^ 1.4) * math.sqrt(max(0.002, 1 - t ^ 5))
	end
	for i, p in path do
		local t = (i - 1) / 18
		t = sin(t * pi / 2)
		rows[i] = Mesh.ring(CFrame.lookAt(p, p + up, v3(0, 0, 1)), broad(t), 0.2 * (1 - 0.55 * t ^ 2), 18)
	end
	local tone = if c.mark == "patch" and s > 0 then hex("E3A469") else c.fur
	b:loft(rows, tone)
	Shape.lining(b, { up * -0.02, up * 0.1, up * 0.22, up * 0.35 }, 0, 1, function(t)
		return 0.32 * (1 - 0.35 * t)
	end, 0.08, 0.07, c.inner)
	b:shade({ low = 0.97, high = 1.03, grain = 0.02, under = 0.05 })
	return b
end

-- thin and long: out behind the bag, up at one side, and the end rolls up like a question mark
local function tail(c: Cub.Fur): Mesh.Builder
	local b = Mesh.new()
	local path = Mesh.curve({
		v3(0, 0, -0.1),
		v3(-0.26, -0.06, 0.12),
		v3(-0.62, 0.0, 0.16),
		v3(-0.86, 0.3, 0.1),
		v3(-0.88, 0.74, 0.04),
		v3(-0.93, 1.06, 0.0),
		v3(-1.1, 1.24, -0.02),
		v3(-1.33, 1.2, -0.03),
		v3(-1.38, 1.0, -0.03),
		v3(-1.22, 0.93, 0.0),
	}, 6)
	b:tube(path, function(t)
		return (0.105 - 0.02 * t) * math.sqrt(max(0.03, 1 - clamp((t - 0.93) / 0.07, 0, 1) ^ 2))
	end, 12, c.fur)
	local n = #path
	for i = 1, n * 12 do
		local t = ((i - 1) // 12) / (n - 1)
		local tone: Color3 = c.fur
		if c.mark == "stripes" then
			tone = tone:Lerp(c.deep, 0.8 * clamp(sin(t * 34) * 2.4 - 0.7, 0, 1))
			tone = tone:Lerp(c.deep, 0.8 * clamp((t - 0.88) * 12, 0, 1))
		elseif c.mark == "patch" then
			tone = tone:Lerp(hex("E3A469"), clamp((t - 0.6) * 9, 0, 1))
		else
			tone = tone:Lerp(c.pale, clamp((t - 0.8) * 9, 0, 1))
		end
		b.c[i] = tone
	end
	b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.08 })
	return b
end

local MOUTH = v3(0, 0.33, -0.7)
local on: Shape.On = { skull = SKULL, at = MOUTH, tip = 0.12, high = 0.66, line = 0.42, proud = 0.006 }
local mouths = Shape.mouths(0.26, false, nil, nil, on)
mouths.smile = Cub.line(on, 0.27, 0.021, function(t)
	return -0.05 * abs(sin(t * pi)) ^ 0.8 + 0.035 * abs(t) ^ 4
end)

return Cub.new({
	kind = "cat",
	key = "cat",
	fur = FUR,
	coats = COATS,
	looks = LOOKS,
	eyes = EYES,
	paint = paint,
	face = face,
	pieces = {
		earL = function(c, grown)
			return ear(c, -1, grown)
		end,
		earR = function(c, grown)
			return ear(c, 1, grown)
		end,
		brush = tail,
	},
	mouths = mouths,
	frame = hex("3F5F8A"),
	bow = { at = v2(0.55, 0.86), colour = hex("D9604B"), size = 0.95 },
	plaster = v2(-0.5, 0.32),
	-- white socks, and soft pads that everybody sees when it sits
	leg = function(b, c, o)
		Carve.limb(b, 0.28, 0.185, 0.17, 0.15, o.trousers or c.fur)
		Shape.ring(b, -0.25, 0.15, 0.15, 0.04, (o.trousers or c.fur):Lerp(Shape.WHITE, 0.25))
		b:blob(v3(0.33, 0.25, 0.5), 3, cf(0, -0.355, -0.1), if c.mark == "patch" then c.fur else c.pale)
		b:blob(v3(0.18, 0.05, 0.17), 2, cf(0, -0.456, -0.05), c.inner)
		for i = -1, 1 do
			b:blob(v3(0.075, 0.045, 0.08), 2, cf(i * 0.085, -0.458 + abs(i) * 0.012, -0.21 + abs(i) * 0.03), c.inner)
		end
	end,
	rig = {
		trunk = TRUNK,
		hip = 0.47,
		neck = v3(0, 0.73, -0.02),
		shoulder = v3(0.44, 0.52, -0.05),
		arm = 0.32,
		foreLong = 0.39,
		soft = { 0.165, 0.14 },
		leg = { x = 0.23, long = 0.47 },
		sitUp = 0.16,
		mouth = MOUTH,
		mouthTip = 0.12,
		nose = v3(0.03, 0.42, -0.78),
		tip = { at = Shape.spot(SKULL, 0, 0.455, 0.01), size = v3(0.165, 0.105, 0.1), drip = 0.04 },
		brow = v3(0.35, 0.94, -0.49),
		cap = cf(0, 1.12, -0.03) * ang(-0.05, 0, 0.05),
		capSize = 0.76,
		bag = cf(0, 0.32, 0.5),
		gait = "step",
		stride = 0.82,
		swing = 0.7,
		waddle = 0.06,
		dangle = {
			earL = {
				parent = "head",
				at = cf(-0.53, 0.9, 0.0),
				stiff = 95,
				damp = 7,
				gain = 0.6,
				droop = 0.8,
				side = -1,
			},
			earR = { parent = "head", at = cf(0.53, 0.9, 0.0), stiff = 95, damp = 7, gain = 0.6, droop = 0.8, side = 1 },
			brush = { parent = "body", at = cf(0, 0.0, 0.42), stiff = 55, damp = 6, wag = 0.16 },
		},
	},
})
