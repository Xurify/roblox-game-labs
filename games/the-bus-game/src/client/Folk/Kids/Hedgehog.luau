--!strict
--!native
-- Hedgehog: round as an apple, a snout that is always sniffing, a mane of soft quills that stands up when it is cross.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, clamp, abs, sqrt = math.sin, math.cos, math.clamp, math.abs, math.sqrt

local Hedgehog = { kind = "hedgehog", voice = "hedgehog" }

local EYES: Shape.Eyes =
	{ x = 0.375, y = 0.585, z = -0.5, size = v3(0.27, 0.33, 0.19), turn = 0.44, iris = 0.87, tip = 0.05 }
Hedgehog.EYES = EYES
do
	local bumps: { Shape.Bump } = {}
	Shape.pair(bumps, 0.66, -0.45, -0.56, 0.13, 0.12)
	table.insert(bumps, Shape.bump(0, -0.22, -0.97, 0.42, 0.045)) -- the snout, pushed out of the same skin
	table.insert(bumps, Shape.bump(0, -0.05, -1, 0.1, 0.16))
	Shape.pair(bumps, 0.48, 0.1, -0.85, -0.05, 0.05)
	Hedgehog.SKULL = Shape.skull(v3(1.42, 1.2, 1.24), cf(0, 0.6, 0.02), bumps)
	EYES.skull = Hedgehog.SKULL
end
local FUR = {
	{
		fur = hex("E8BE8C"),
		pale = hex("FFF0D4"),
		inner = hex("F0977E"),
		quill = hex("7A4A2E"),
		tip = hex("F3D9A6"),
		eye = hex("5C3A22"),
	},
	{
		fur = hex("D9A873"),
		pale = hex("FCE6C2"),
		inner = hex("EE8F78"),
		quill = hex("54424A"),
		tip = hex("E9D3C0"),
		eye = hex("47613A"),
	},
	{
		fur = hex("F2D3A8"),
		pale = hex("FFF8E8"),
		inner = hex("F5A08C"),
		quill = hex("A8683A"),
		tip = hex("FFE9B8"),
		eye = hex("4C5A86"),
	},
	{
		fur = hex("EBD8C2"),
		pale = hex("FFF9F0"),
		inner = hex("F2A090"),
		quill = hex("5F6479"),
		tip = hex("E6E3EA"),
		eye = hex("5A3F5C"),
	},
}
Hedgehog.FUR = FUR
local COATS: { Dress.Outfit } = {
	{
		cloth = "cord",
		base = hex("4F8C86"),
		second = hex("F6E7C6"),
		trim = hex("F3D9A2"),
		collar = "round",
		front = "bib",
		bag = hex("B4543A"),
		trousers = hex("4F8C86"),
		boot = hex("E9B33C"),
	},
	{
		cloth = "plaid",
		base = hex("E8A13C"),
		second = hex("7C3F2C"),
		trim = hex("FFF0CF"),
		collar = "scarf",
		front = "buttons",
		button = hex("7C3F2C"),
		bag = hex("4B5D86"),
		trousers = hex("5C4A3C"),
		boot = hex("B4483A"),
	},
	{
		cloth = "knit",
		base = hex("8A6AA8"),
		second = hex("F2C57C"),
		trim = hex("F6E7C6"),
		collar = "roll",
		front = "bands",
		bag = hex("6E8C4A"),
		trousers = hex("4A4A5E"),
		boot = hex("4F8C5E"),
	},
	{
		cloth = "stripe",
		base = hex("FFF3DC"),
		second = hex("5B83B0"),
		trim = hex("FFF3DC"),
		collar = "round",
		front = "none",
		bag = hex("C9803A"),
		trousers = hex("5B83B0"),
		boot = hex("D9604B"),
	},
	{
		cloth = "knit",
		base = hex("6FA3C8"),
		second = hex("FFF3D6"),
		trim = hex("FFF3D6"),
		collar = "roll",
		front = "bands",
		bag = hex("8A5733"),
		trousers = hex("54657F"),
		boot = hex("E9B33C"),
	},
	{
		cloth = "cord",
		base = hex("D0604E"),
		second = hex("F6E7C6"),
		trim = hex("F3D9A2"),
		collar = "hood",
		front = "toggles",
		bag = hex("4B5D86"),
		trousers = hex("5C4A3C"),
		boot = hex("4F8C5E"),
	},
}
-- A kid is look number * 7 + 3, so with this many rows no two kids of the class wear the same (tests/looks.spec.luau)
local LOOKS: { { any } } = {
	{ 2, 4, "glasses" },
	{ 1, 2, "" },
	{ 2, 3, "bow" },
	{ 2, 6, "" },
	{ 3, 4, "" },
	{ 4, 4, "bow" },
	{ 1, 3, "bow" },
	{ 4, 1, "glasses" },
	{ 1, 4, "" },
	{ 2, 1, "plaster" },
	{ 3, 2, "" },
	{ 3, 5, "" },
	{ 4, 3, "bow" },
	{ 3, 1, "" },
	{ 1, 2, "" },
	{ 2, 3, "glasses" },
	{ 3, 4, "" },
	{ 4, 1, "plaster" },
	{ 1, 6, "plaster" },
	{ 4, 2, "glasses" },
}
Hedgehog.looks = #LOOKS

local TRUNK = {
	{ 0.77, 0.6, 0.56, 0.0 },
	{ 0.67, 0.94, 0.86, 0.0 },
	{ 0.42, 1.2, 1.12, -0.02 },
	{ 0.14, 1.34, 1.26, -0.04 },
	{ -0.06, 1.28, 1.2, -0.02 },
	{ -0.2, 1.0, 0.92 },
	{ -0.25, 0.5, 0.42 },
}
Hedgehog.rig = {
	trunk = TRUNK,
	hip = 0.44,
	neck = v3(0, 0.7, -0.04),
	shoulder = v3(0.5, 0.52, -0.05),
	arm = 0.32,
	foreLong = 0.39,
	soft = { 0.175, 0.15 }, -- how thick the arm is, above and below the elbow
	leg = { x = 0.26, long = 0.44 },
	sitUp = 0.17,
	eyes = EYES,
	mouth = v3(0, 0.29, -0.76),
	mouthTip = 0.2,
	nose = v3(0.03, 0.46, -1.06),
	tip = { at = cf(0, 0.48, -0.95), size = v3(0.255, 0.204, 0.194), drip = 0.08 },
	brow = v3(0.33, 0.9, -0.52),
	cap = cf(0, 1.13, -0.14) * ang(-0.13, 0, 0.06),
	capSize = 0.86,
	bag = cf(0, 0.32, 0.56),
	gait = "step",
	stride = 0.72,
	swing = 0.75,
	waddle = 0.13,
	fear = "ball",
	dangle = {
		quills = { parent = "head", at = cf(0, 0.6, 0.02), stiff = 90, damp = 8, spikes = true },
		earL = { parent = "head", at = cf(-0.52, 0.86, -0.2), stiff = 90, damp = 7, gain = 0.6, droop = 0.5, side = -1 },
		earR = { parent = "head", at = cf(0.52, 0.86, -0.2), stiff = 90, damp = 7, gain = 0.6, droop = 0.5, side = 1 },
	},
}

function Hedgehog.paint(c: any): (Vector3, Vector3) -> Color3
	return function(d, _)
		local col = c.fur
		local m = Shape.near(d, v3(0, -0.5, -0.85).Unit, 0.12) * 1.3
		for s = -1, 1, 2 do
			m += Shape.near(d, v3(s * 0.55, -0.25, -0.78).Unit, 0.11) * 1.1
			m += Shape.near(d, v3(s * 0.45, 0.3, -0.84).Unit, 0.05) * 0.7
		end
		col = col:Lerp(c.pale, clamp((m - 0.4) * 1.9, 0, 1))
		for s = -1, 1, 2 do
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.8, -0.32, -0.6).Unit, 0.03) * 1.15, 0, 0.8))
		end
		-- under the quills it is dark
		return col:Lerp(c.quill, clamp((d.Z + d.Y * 0.35 - 0.12) * 5, 0, 1))
	end
end

function Hedgehog.head(c: any, extra: string, eyes: Shape.Eyes): Mesh.Builder
	local b = Mesh.new()
	local k: Shape.Skull = Hedgehog.SKULL
	Shape.sculpt(b, k.size, 4, k.at, k.bumps, Hedgehog.paint(c))
	Shape.fur(b, c.fur:Lerp(c.inner, 0.35), 0.3)
	local nose = #b.p
	b:blob(v3(0.24, 0.19, 0.18), 3, cf(0, 0.48, -0.95), hex("33232B"))
	Shape.gloss(b, nose, v3(0, 0.48, -0.95), v3(0.24, 0.19, 0.18), 0.4)
	for s = -1, 1, 2 do
		for w = -1, 0 do
			local from = v3(s * 0.15, 0.37 + w * 0.045, (Shape.front(Hedgehog.SKULL, s * 0.15, 0.37 + w * 0.045)))
			b:tube(
				{ from, from + v3(s * 0.22, -0.01 + w * 0.04, 0.05), from + v3(s * 0.36, -0.05 + w * 0.08, 0.14) },
				0.007,
				4,
				c.pale
			)
		end
	end
	if extra == "glasses" then
		Dress.glasses(b, eyes, hex("5A3A78"))
	elseif extra == "plaster" then
		Dress.plaster(b, Shape.spot(k, 0.36, 0.98, 0.004))
	elseif extra == "bow" then
		Dress.bow(b, Shape.spot(k, 0.45, 0.92, 0.05) * ang(0, 0, 0.12), hex("D9604B"), 1.1)
	end
	return b
end

-- Origin: the middle of the head. Rows of quills from the forehead over the crown down to the neck, every one a soft cone
function Hedgehog.quills(c: any): Mesh.Builder
	local b = Mesh.new()
	local n = 230
	for i = 0, n - 1 do
		-- spread evenly over a ball
		local y = 1 - (i + 0.5) / n * 2
		local r = sqrt(1 - y * y)
		local a = i * 2.39996
		local d = v3(cos(a) * r, y, sin(a) * r)
		-- a heart shaped line around the face
		local face = d.Z + 0.36 * d.Y + 0.1 * abs(d.X) - 0.06
		if face > 0 and d.Y > -0.62 then
			local wild = math.noise(i * 7.3, 2.1, 5) * 0.5
			local front = clamp(1 - face * 2.6, 0, 1)
			local out = d * v3(0.7, 0.6, 0.62)
			-- combed backwards and down
			local dir = (d + v3(0, -0.12 + 0.5 * front, 0.55 - 0.25 * front) + v3(wild * 0.35, wild * 0.2, 0)).Unit
			local long = 0.36 + wild * 0.08 + 0.07 * clamp(d.Z, 0, 1) - 0.1 * front
			local w = 0.075
			local p0, p1 = out - dir * 0.05, out + dir * long * 0.5 + v3(0, -0.012, 0)
			local p2 = out + dir * long + v3(0, -0.05, 0)
			local function ring(p: Vector3, k: number): { Vector3 }
				return Mesh.ring(
					CFrame.lookAt(p, p + dir, if abs(dir.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis),
					k,
					k,
					5
				)
			end
			b:loft(
				{ ring(p0, w * 1.7), ring(p1, w * 1.35), ring(p2, w * 0.16) },
				{ c.quill, c.quill:Lerp(c.tip, 0.14 + abs(wild) * 0.3), c.tip }
			)
		end
	end
	return b
end

local function ear(c: any, s: number): BasePart?
	local b = Mesh.new()
	b:blob(v3(0.3, 0.32, 0.12), 2, cf(s * 0.05, 0.08, 0) * ang(0, -s * 0.5, -s * 0.5), c.fur)
	b:blob(v3(0.18, 0.2, 0.08), 2, cf(s * 0.045, 0.075, -0.04) * ang(0, -s * 0.5, -s * 0.5), c.inner)
	return Shape.felt(b, "Ear")
end

function Hedgehog.wears(look: number): any -- Folk/Wears
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	return { fur = FUR[l[1]], coat = COATS[l[2]], extra = l[3], frame = hex("5A3A78"), bow = hex("D9604B") }
end
function Hedgehog.coat(look: number): any
	return FUR[LOOKS[(look - 1) % #LOOKS + 1][1]]
end
function Hedgehog.jobs(look: number): { [string]: Shape.Job }
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	local c, o = FUR[l[1]], COATS[l[2]]
	local f, k = "hedge" .. l[1], "hedge" .. l[1] .. l[2]
	return {
		head = {
			key = f .. "head" .. l[3],
			make = function()
				return Shape.felt(Hedgehog.head(c, l[3], EYES), "Head")
			end,
		},
		quills = {
			key = f .. "quills",
			make = function()
				return Shape.felt(Hedgehog.quills(c), "Quills")
			end,
		},
		earL = {
			key = f .. "earL",
			make = function()
				return ear(c, -1)
			end,
		},
		earR = {
			key = f .. "earR",
			make = function()
				return ear(c, 1)
			end,
		},
		body = {
			key = k .. "body",
			make = function()
				local b = Mesh.new()
				Dress.body(b, TRUNK, o)
				b:shade({ low = 0.86, high = 1.05, grain = 0.03, under = 0.22 })
				return Shape.wear(b, "Jumper", o.cloth, 1.1)
			end,
		},
		arm = {
			key = "hedgearm" .. l[2], -- a sleeve and nothing else: everybody in this coat has the same one
			make = function()
				local b = Mesh.new()
				Shape.upper(b, 0.32, 0.175, 0.15, o.base)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Arm", o.cloth, 1.1)
			end,
		},
		fore = {
			key = k .. "fore",
			make = function()
				local b = Mesh.new()
				Shape.fore(b, 0.39, 0.15, o.base, o.trim, c.fur, c.inner)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Fore", o.cloth, 1.1)
			end,
		},

		leg = {
			key = k .. "leg",
			make = function()
				local b = Mesh.new()
				local boot = o.boot or hex("E9B33C")
				Shape.boot(b, 0.44, 0.18, o.trousers or c.fur, boot, boot:Lerp(Shape.BLACK, 0.2))
				b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.05 })
				return Shape.shine(b, "Leg", 0.05)
			end,
		},
		eyes = {
			key = "hedgeeyes",
			make = function()
				return Shape.whites(EYES)
			end,
		},
		iris = {
			key = f .. "iris",
			make = function()
				return Shape.iris(EYES, c.eye)
			end,
		},
		lid = {
			key = f .. "lid",
			make = function()
				return Shape.lid(EYES, c.fur:Lerp(c.pale, 0.4))
			end,
		},
		joy = {
			key = f .. "joy",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.72), false, Hedgehog.paint(c))
			end,
		},
		nap = {
			key = f .. "nap",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.72), true, Hedgehog.paint(c))
			end,
		},
		brow = {
			key = f .. "brow",
			make = function()
				return Shape.brow(0.16, 0.03, c.quill:Lerp(c.fur, 0.25))
			end,
		},
		bag = {
			key = "bag" .. l[2] .. "hedge",
			make = function()
				local b = Mesh.new()
				local bag = o.bag or hex("8A5733")
				Dress.bag(b, bag, bag:Lerp(Shape.WHITE, 0.12))
				return Shape.wear(b, "Bag", "leather", 1)
			end,
		},
	}
end
Hedgehog.mouths = Shape.mouths(0.2, false, nil, nil, {
	skull = Hedgehog.SKULL,
	at = Hedgehog.rig.mouth,
	tip = Hedgehog.rig.mouthTip,
	high = 0.78,
	proud = 0.015,
	line = 0.42,
})

return Hedgehog
