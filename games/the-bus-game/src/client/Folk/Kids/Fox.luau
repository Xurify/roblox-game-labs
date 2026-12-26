--!strict
--!native
-- Fox: a cub of the snow fox. White as a snowball, broad round ears, a tail as thick as itself. Trots, and
-- pulls its ears over its eyes when it is afraid.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Paint = require(Folk.Kit.Paint)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs = math.sin, math.cos, math.pi, math.clamp, math.abs

local Fox = { kind = "fox", voice = "fox" }

local EYES: Shape.Eyes =
	{ x = 0.39, y = 0.55, z = -0.47, size = v3(0.28, 0.34, 0.2), turn = 0.46, iris = 0.9, tip = 0.05 }
Fox.EYES = EYES
do
	local bumps: { Shape.Bump } = {}
	Shape.pair(bumps, 0.7, -0.46, -0.5, 0.14, 0.13)
	Shape.pair(bumps, 0.5, 0.0, -0.82, -0.06, 0.07)
	table.insert(bumps, Shape.bump(0, -0.3, -0.95, 0.1, 0.09)) -- a short muzzle
	Shape.pair(bumps, 0.92, -0.34, -0.12, 0.1, 0.09) -- and full cheeks
	Fox.SKULL = Shape.skull(v3(1.42, 1.18, 1.2), cf(0, 0.58, 0), bumps)
	EYES.skull = Fox.SKULL
end
-- dark: the tip of the tail and the brows
local FUR = {
	{ fur = hex("F7F3EC"), pale = hex("FFFFFF"), inner = hex("F5A9A4"), dark = hex("8C93A8"), eye = hex("4A3560") },
	{ fur = hex("DDE4EE"), pale = hex("FBFDFF"), inner = hex("EE9FB4"), dark = hex("6E7C9C"), eye = hex("2F4A6B") },
	{ fur = hex("F6E3CB"), pale = hex("FFF9EF"), inner = hex("F2A58F"), dark = hex("B98A66"), eye = hex("5A3B22") },
	{ fur = hex("DE955F"), pale = hex("FFF3E0"), inner = hex("F3A48E"), dark = hex("7A4A38"), eye = hex("4C6A44") },
}
Fox.FUR = FUR
local COATS: { Dress.Outfit } = {
	{
		cloth = "knit",
		base = hex("6C8FC4"),
		second = hex("FFF3D6"),
		trim = hex("FFF3D6"),
		collar = "none",
		front = "bands",
		trousers = hex("6C8FC4"),
	},
	{
		cloth = "plaid",
		base = hex("E88C7A"),
		second = hex("FFF0CF"),
		trim = hex("FFF0CF"),
		collar = "none",
		front = "buttons",
		button = hex("7A4632"),
		trousers = hex("7A5A6E"),
	},
	{
		cloth = "cord",
		base = hex("E9B64C"),
		second = hex("7A4632"),
		trim = hex("FFF6DC"),
		collar = "none",
		front = "toggles",
		trousers = hex("6B5A45"),
	},
	{
		cloth = "stripe",
		base = hex("F6E7C6"),
		second = hex("5E8C67"),
		trim = hex("FFF6DC"),
		collar = "none",
		front = "none",
		trousers = hex("5E8C67"),
	},
	{
		cloth = "knit",
		base = hex("5E8C67"),
		second = hex("F3D9A2"),
		trim = hex("FFF6DC"),
		collar = "none",
		front = "bands",
		trousers = hex("54657F"),
	},
	{
		cloth = "plaid",
		base = hex("6E4A86"),
		second = hex("FFF0CF"),
		trim = hex("FFF6DC"),
		collar = "none",
		front = "buttons",
		button = hex("F3D9A2"),
		trousers = hex("4A4A5E"),
	},
}
local BAGS = { hex("C2573F"), hex("4B6A8E"), hex("6E8C4A"), hex("C98B3C"), hex("B4543A"), hex("D99A3E") } -- one for every coat
-- A kid is look number * 7 + 3, so with this many rows no two kids of the class wear the same (tests/looks.spec.luau)
local LOOKS: { { any } } = {
	{ 1, 6, "plaster" },
	{ 1, 1, "" },
	{ 2, 3, "bow" },
	{ 2, 2, "bow" },
	{ 2, 1, "plaster" },
	{ 4, 3, "" },
	{ 3, 3, "" },
	{ 1, 2, "" },
	{ 4, 4, "glasses" },
	{ 3, 4, "glasses" },
	{ 3, 5, "" },
	{ 4, 1, "" },
}
Fox.looks = #LOOKS

local TRUNK = {
	{ 0.76, 0.5, 0.48, 0.0 },
	{ 0.66, 0.78, 0.72, 0.0 },
	{ 0.42, 1.0, 0.94, -0.01 },
	{ 0.14, 1.12, 1.06, -0.03 },
	{ -0.06, 1.1, 1.02, -0.02 },
	{ -0.18, 0.9, 0.8 },
	{ -0.23, 0.46, 0.4 },
}
Fox.rig = {
	trunk = TRUNK,
	hip = 0.46,
	neck = v3(0, 0.74, -0.03),
	shoulder = v3(0.42, 0.5, -0.06),
	arm = 0.31,
	foreLong = 0.38,
	soft = { 0.155, 0.135 }, -- how thick the arm is, above and below the elbow
	leg = { x = 0.2, long = 0.46 },
	sitUp = 0.17,
	eyes = EYES,
	mouth = v3(0, 0.285, -0.64),
	mouthTip = 0.16,
	nose = v3(0.03, 0.38, -0.7),
	tip = { at = Shape.spot(Fox.SKULL, 0, 0.4, 0.008), size = v3(0.115, 0.08, 0.075), drip = 0.03 },
	brow = v3(0.35, 0.93, -0.46),
	cap = cf(0, 1.12, 0.0) * ang(-0.02, 0, -0.05),
	capSize = 0.84,
	bag = cf(0.52, -0.02, -0.26) * ang(0, 2.2, 0) * ang(0, 0, 0.06),
	gait = "step",
	stride = 0.8,
	swing = 0.75,
	waddle = 0.08,
	fear = "ears",
	dangle = {
		earL = { parent = "head", at = cf(-0.5, 0.84, 0.04), stiff = 90, damp = 7, gain = 0.7, droop = 1.0, side = -1 },
		earR = { parent = "head", at = cf(0.5, 0.84, 0.04), stiff = 90, damp = 7, gain = 0.7, droop = 1.0, side = 1 },
		brush = { parent = "body", at = cf(0, 0.0, 0.42), stiff = 60, damp = 6, wag = 0.3 },
	},
}

function Fox.paint(c: any): (Vector3, Vector3) -> Color3
	return function(d, _)
		local col = c.fur
		local m = Shape.near(d, v3(0, -0.45, -0.88).Unit, 0.14)
		for s = -1, 1, 2 do
			m += Shape.near(d, v3(s * 0.6, -0.35, -0.7).Unit, 0.12)
		end
		col = col:Lerp(c.pale, clamp((m - 0.3) * 1.4, 0, 1))
		for s = -1, 1, 2 do
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.8, -0.42, -0.6).Unit, 0.026) * 1.2, 0, 0.85))
		end
		return col
	end
end

function Fox.head(c: any, extra: string, eyes: Shape.Eyes): Mesh.Builder
	local b = Mesh.new()
	local k: Shape.Skull = Fox.SKULL
	Shape.sculpt(b, k.size, 4, k.at, k.bumps, Fox.paint(c))
	b:blob(v3(0.17, 0.115, 0.1), 3, Shape.spot(k, 0, 0.45, 0.012), hex("4A3A48"))
	Shape.fur(b, c.fur:Lerp(c.inner, 0.4), 0.3)
	if extra == "glasses" then
		Dress.glasses(b, eyes, hex("7A4632"))
	elseif extra == "plaster" then
		Dress.plaster(b, Shape.spot(k, 0.5, 0.27, 0.01))
	elseif extra == "bow" then
		Dress.bow(b, Shape.spot(k, 0.43, 0.90, 0.05) * ang(0, 0, 0.12), hex("4F8C86"), 1)
	end
	return b
end

-- a closed soft roll with `lobes` gentle waves. flat: lies like a collar instead of standing like a hood
function Fox.rim(
	b: any,
	w: number,
	h: number,
	at: Vector3,
	thick: number,
	wave: number,
	lobes: number,
	col: Color3,
	flat: boolean?
)
	local path: { Vector3 } = {}
	local n = lobes * 8
	for i = 0, n do
		local a = i / n * 2 * pi
		path[i + 1] = at
			+ (if flat then v3(sin(a) * w, 0, cos(a) * h) else v3(sin(a) * w, cos(a) * h, 0.1 * sin(a) ^ 2))
	end
	b:tube(path, function(t: number): number
		return thick + wave * (abs(sin(t * lobes * pi)) :: number) ^ 0.7
	end, 14, col)
end

-- short, broad, with a round tip: nobody takes it for a hare
-- A broad ear with a round tip, like the ear of a fox and not of a hare. lean: how far it tips to the side. A kid wears a
-- cap, so its ears grow out beside the band and not through it
function Fox.ear(c: any, s: number, lean: number?): Mesh.Builder
	local b = Mesh.new()
	local a = lean or 0.6
	local out, up = math.sin(a), math.cos(a)
	local function along(k: number, back: number): Vector3
		return v3(s * out * k, up * k, back)
	end
	local path = Mesh.curve({ along(-0.2, 0), along(0.1, 0.01), along(0.4, 0.01), along(0.7, -0.02) }, 12)
	local function broad(t: number): number
		return 0.58 * (0.62 + 0.38 * Paint.smooth(0, 0.35, t)) * (1 - 0.6 * Paint.smooth(0.3, 1.05, t))
	end
	local rows = {}
	-- close together at the tip, so that it is round and not cut off
	for i = 0, 26 do
		local t = math.sin(i / 26 * math.pi / 2)
		local at = 1 + t * (#path - 1)
		local n = math.clamp(math.floor(at), 1, #path - 1)
		local p = path[n]:Lerp(path[n + 1], at - n)
		local d = (path[n + 1] - path[n]).Unit
		local tip = clamp((t - 0.72) / 0.28, 0, 1)
		local round = math.sqrt(math.max(0.0009, 1 - tip * tip))
		rows[i + 1] =
			Mesh.ring(CFrame.lookAt(p, p + d, v3(0, 0, 1)), broad(t) * round, 0.19 * (0.35 + 0.65 * round), 20)
	end
	b:loft(rows, c.fur)
	-- the same rim of fur all the way round
	Shape.lining(b, path, 0.2, 0.85, function(t)
		return broad(t) - 0.2
	end, 0.09, 0.062, c.inner)
	b:shade({ low = 0.98, high = 1.02, grain = 0.02, under = 0.05 })
	return b
end

-- the tail: as thick as a pillow, carried up at one side, so that it is seen from the front as well
function Fox.brush(c: any): Mesh.Builder
	local b = Mesh.new()
	local path = Mesh.curve({
		v3(0, -0.02, -0.06),
		v3(-0.24, 0.0, 0.16),
		v3(-0.6, 0.12, 0.2),
		v3(-0.84, 0.44, 0.12),
		v3(-0.86, 0.84, 0.04),
	}, 10)
	b:tube(path, function(t: number): number
		local tip = clamp((t - 0.72) / 0.28, 0, 1)
		return (0.08 + 0.2 * Paint.smooth(0.05, 0.55, t)) * math.sqrt(math.max(0.015, 1 - tip * tip))
	end, 18, c.fur)
	for i = 1, #b.p do
		b.c[i] = c.fur:Lerp(c.dark, Paint.smooth(0.52, 0.72, b.p[i].Y))
	end
	b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.08 })
	return b
end

function Fox.wears(look: number): any -- Folk/Wears
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	return { fur = FUR[l[1]], coat = COATS[l[2]], extra = l[3], frame = hex("7A4632"), bow = hex("4F8C86") }
end
function Fox.coat(look: number): any
	return FUR[LOOKS[(look - 1) % #LOOKS + 1][1]]
end
function Fox.jobs(look: number): { [string]: Shape.Job }
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	local c, o = FUR[l[1]], COATS[l[2]]
	local f, k = "fox" .. l[1], "fox" .. l[1] .. l[2]
	return {
		head = {
			key = f .. "head" .. l[3],
			make = function()
				return Shape.felt(Fox.head(c, l[3], EYES), "Head")
			end,
		},
		earL = {
			key = f .. "earL",
			make = function()
				return Shape.felt(Fox.ear(c, -1), "Ear")
			end,
		},
		earR = {
			key = f .. "earR",
			make = function()
				return Shape.felt(Fox.ear(c, 1), "Ear")
			end,
		},
		brush = {
			key = f .. "brush",
			make = function()
				return Shape.felt(Fox.brush(c), "Brush")
			end,
		},
		body = {
			key = k .. "body",
			make = function()
				local b = Mesh.new()
				local s = Dress.body(b, TRUNK, o)
				-- the strap of the bag, from one shoulder across the belly to the other hip
				local strap = #b.p
				Shape.strap(
					b,
					Dress.way(s, {
						{ 0.74, 1.25, 0.01 },
						{ 0.62, 0.8, 0.014 },
						{ 0.44, 0.2, 0.014 },
						{ 0.27, -0.4, 0.016 },
						{ 0.13, -0.95, 0.02 },
						{ 0.09, -1.6, 0.012 },
						{ 0.24, -2.3, -0.01 },
						{ 0.46, -3.2, -0.01 },
						{ 0.62, -4.1, 0.01 },
						{ 0.74, -5.0, 0.01 },
					}, 1),
					0.1,
					0.03,
					BAGS[l[2]]
				)
				Shape.plain(b, strap)
				b:shade({ low = 0.88, high = 1.05, grain = 0.03, under = 0.2 })
				-- the collar is its own: one roll of soft wool
				local wool = #b.p
				Fox.rim(b, 0.3, 0.29, v3(0, 0.66, 0), 0.12, 0.03, 8, c.pale:Lerp(c.fur, 0.35), true)
				Shape.plain(b, wool)
				return Shape.wear(b, "Jumper", o.cloth, 1.1)
			end,
		},
		arm = {
			key = "foxarm" .. l[2], -- a sleeve and nothing else: everybody in this coat has the same one
			make = function()
				local b = Mesh.new()
				Shape.upper(b, 0.31, 0.155, 0.135, o.base)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Arm", o.cloth, 1.1)
			end,
		},
		fore = {
			key = k .. "fore",
			make = function()
				local b = Mesh.new()
				Shape.fore(b, 0.38, 0.135, o.base, o.trim, c.fur, c.inner)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Fore", o.cloth, 1.1)
			end,
		},

		leg = {
			key = k .. "leg",
			make = function()
				local b = Mesh.new()
				-- fluffy slippers: its own feet
				Carve.limb(b, 0.28, 0.17, 0.155, 0.14, o.trousers or c.fur)
				b:blob(v3(0.33, 0.24, 0.46), 3, cf(0, -0.35, -0.08), c.fur, Mesh.rough(0.05, 5, 3))
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.05 })
				return Shape.felt(b, "Leg")
			end,
		},
		eyes = {
			key = "foxeyes",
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
				return Shape.lid(EYES, c.fur:Lerp(c.dark, 0.25))
			end,
		},
		joy = {
			key = f .. "joy",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.5), false, Fox.paint(c))
			end,
		},
		nap = {
			key = f .. "nap",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.5), true, Fox.paint(c))
			end,
		},
		brow = {
			key = f .. "brow",
			make = function()
				return Shape.brow(0.15, 0.032, c.dark)
			end,
		},
		bag = {
			key = "bag" .. l[2] .. "fox",
			make = function()
				local b = Mesh.new()
				Dress.bag(b, BAGS[l[2]], BAGS[l[2]]:Lerp(Shape.WHITE, 0.14))
				for i, p in b.p do
					b.p[i] = p * 0.66
				end
				return Shape.wear(b, "Bag", "leather", 1)
			end,
		},
	}
end
Fox.mouths = Shape.mouths(0.17, false, nil, nil, {
	skull = Fox.SKULL,
	at = Fox.rig.mouth,
	tip = Fox.rig.mouthTip,
	high = 0.6,
	proud = 0.02,
})

return Fox
