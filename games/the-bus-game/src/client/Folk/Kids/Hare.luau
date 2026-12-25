--!strict
--!native
-- Hare: long ears that do what they like, two teeth, big bare feet with pink soles. Hops.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles

local Hare = { kind = "hare", voice = "hare" }

local EYES: Shape.Eyes =
	{ x = 0.4, y = 0.54, z = -0.54, size = v3(0.29, 0.36, 0.2), turn = 0.4, iris = 0.84, tip = 0.04 }
local FUR = {
	{ fur = hex("B98A5E"), pale = hex("FBEBD0"), inner = hex("F0A298"), eye = hex("7A4A22") },
	{ fur = hex("A7A0A3"), pale = hex("FFF6EC"), inner = hex("F2AEB0"), eye = hex("4F5E7D") },
	{ fur = hex("E4C79C"), pale = hex("FFF8E8"), inner = hex("F2A590"), eye = hex("6B4A2E") },
	{ fur = hex("8A6654"), pale = hex("F6E2CC"), inner = hex("EE9F96"), eye = hex("4F6A52") },
}
Hare.FUR, Hare.EYES = FUR, EYES
do
	local bumps: { Shape.Bump } = {}
	Shape.pair(bumps, 0.62, -0.38, -0.6, 0.12, 0.13) -- cheeks
	Shape.pair(bumps, 0.16, -0.3, -0.95, 0.08, 0.035) -- the two halves of the snout
	Shape.pair(bumps, 0.45, 0.03, -0.8, -0.05, 0.05) -- where the eyes lie
	table.insert(bumps, Shape.bump(0, 0.9, -0.2, 0.03, 0.2))
	Hare.SKULL = Shape.skull(v3(1.5, 1.26, 1.32), cf(0, 0.6, 0.02), bumps)
	EYES.skull = Hare.SKULL
end
local COATS: { Dress.Outfit } = {
	{
		cloth = "knit",
		base = hex("D9604B"),
		second = hex("F6E7C6"),
		trim = hex("F6E7C6"),
		collar = "roll",
		front = "bands",
		bag = hex("8A5733"),
		trousers = hex("4B5D86"),
	},
	{
		cloth = "stripe",
		base = hex("F4E8CE"),
		second = hex("4E7FA6"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "bib",
		bag = hex("C4553F"),
		trousers = hex("4E7FA6"),
	},
	{
		cloth = "cord",
		base = hex("5E8C67"),
		second = hex("E9B95A"),
		trim = hex("F3D9A2"),
		collar = "hood",
		front = "toggles",
		bag = hex("7C5A8E"),
		trousers = hex("8A5E3C"),
	},
	{
		cloth = "plaid",
		base = hex("7D9CC2"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "buttons",
		button = hex("7C4F36"),
		bag = hex("D99A3E"),
		trousers = hex("54657F"),
	},
	{
		cloth = "plaid",
		base = hex("E6B34A"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "buttons",
		button = hex("7C4F36"),
		bag = hex("4F8C86"),
		trousers = hex("6B5A45"),
	},
	{
		cloth = "cord",
		base = hex("8A5E8E"),
		second = hex("E9B95A"),
		trim = hex("F3D9A2"),
		collar = "hood",
		front = "toggles",
		bag = hex("C4553F"),
		trousers = hex("4B5D86"),
	},
}
-- fur, coat, extra, which ear is bent
-- A kid is look number * 7 + 3, so with this many rows no two kids of the class wear the same (tests/looks.spec.luau)
local LOOKS: { { any } } = {
	{ 1, 5, "bow", 0 },
	{ 4, 4, "bow", -1 },
	{ 3, 3, "", -1 },
	{ 3, 1, "plaster", 1 },
	{ 4, 6, "", 1 },
	{ 4, 1, "", -1 },
	{ 1, 2, "bow", 0 },
	{ 2, 3, "", 1 },
	{ 1, 3, "glasses", 0 },
	{ 2, 2, "plaster", 1 },
	{ 3, 2, "", -1 }, -- Lana (kid_56): the owner picked this one
	{ 4, 1, "glasses", -1 },
}
Hare.looks = #LOOKS

local TRUNK = {
	{ 0.8, 0.56, 0.52, 0.0 },
	{ 0.7, 0.84, 0.76, 0.0 },
	{ 0.45, 1.06, 0.96, -0.01 },
	{ 0.18, 1.2, 1.1, -0.03 },
	{ -0.04, 1.2, 1.08, -0.02 },
	{ -0.18, 0.98, 0.86 },
	{ -0.23, 0.5, 0.42 },
}
Hare.rig = {
	trunk = TRUNK,
	hip = 0.5,
	neck = v3(0, 0.74, -0.02),
	shoulder = v3(0.46, 0.54, -0.04),
	arm = 0.33,
	foreLong = 0.4,
	soft = { 0.17, 0.145 }, -- how thick the arm is, above and below the elbow
	leg = { x = 0.27, long = 0.5 },
	sitUp = 0.16,
	eyes = EYES,
	mouth = v3(0, 0.345, -0.765),
	mouthTip = 0.12,
	nose = v3(0.03, 0.46, -0.86),
	tip = { at = Shape.spot(Hare.SKULL, 0, 0.485, 0.012), size = v3(0.215, 0.14, 0.13), drip = 0.05 },
	brow = v3(0.35, 0.89, -0.5),
	cap = cf(0, 1.17, -0.06) * ang(-0.06, 0, 0.05),
	capSize = 0.86,
	bag = cf(0, 0.32, 0.5),
	gait = "hop",
	dangle = {
		earL = { parent = "head", at = cf(-0.33, 1.06, 0.12), stiff = 60, damp = 5, gain = 1.5, droop = 1.2, side = -1 },
		earR = { parent = "head", at = cf(0.33, 1.06, 0.12), stiff = 52, damp = 4.6, gain = 1.6, droop = 1.2, side = 1 },
	},
}

function Hare.ear(c: any, s: number, bent: boolean): Mesh.Builder
	local b = Mesh.new()
	local spine = if bent
		then {
			v3(0, -0.14, 0),
			v3(s * 0.09, 0.28, 0.03),
			v3(s * 0.2, 0.6, 0.01),
			v3(s * 0.42, 0.68, -0.09),
			v3(s * 0.6, 0.42, -0.2),
		}
		else { v3(0, -0.14, 0), v3(s * 0.07, 0.28, 0.04), v3(s * 0.14, 0.66, 0.06), v3(s * 0.17, 1.06, 0.0) }
	local path = Mesh.curve(spine, 8)
	local rows = {}
	local function broad(t: number): number
		return 0.44 * math.sin(math.pi * (0.17 + 0.6 * t)) ^ 0.75
	end
	for i, p in path do
		local t = (i - 1) / (#path - 1)
		-- wide and soft, with a round tip
		local tip = math.clamp((t - 0.8) / 0.2, 0, 1)
		local w = broad(t) * math.sqrt(math.max(0.03, 1 - tip * tip))
		local d = (path[math.min(i + 1, #path)] - path[math.max(i - 1, 1)]).Unit
		local at = CFrame.lookAt(p, p + d, v3(0, 0, 1))
		rows[i] = Mesh.ring(at, w, 0.17 * (1 - 0.5 * tip ^ 3), 14)
	end
	b:loft(rows, c.fur)
	Shape.lining(b, path, 0.1, 0.9, function(t)
		return broad(t) * 0.6
	end, 0.085, 0.062, c.inner)
	b:shade({ low = 0.96, high = 1.03, grain = 0.04, under = 0.08 })
	return b
end

-- The same ear folded back and down between the head and a glass bowl (Bowl). Directions from the middle of the skull; the tip
-- of the bent one comes forward to the cheek
function Hare.lop(look: number, s: number): Mesh.Builder
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	local c, k = FUR[l[1]], Hare.SKULL
	local ways = if l[4] == s
		then { v3(0.42, 0.9, 0.2), v3(0.8, 0.62, 0.2), v3(1, 0.12, 0.12), v3(0.95, -0.2, -0.12), v3(0.86, -0.38, -0.34) }
		else {
			v3(0.42, 0.9, 0.2),
			v3(0.76, 0.66, 0.34),
			v3(0.95, 0.16, 0.42),
			v3(0.9, -0.24, 0.46),
			v3(0.8, -0.56, 0.48),
		}
	local spine = {}
	for i, d in ways do
		local u = v3(d.X * s, d.Y, d.Z).Unit
		spine[i] = k.at.Position + u * k.size / 2 * (if i == 1 then 0.96 else 1.03)
	end
	local path = Mesh.curve(spine, 8)
	local b = Mesh.new()
	-- twice: the fur, then the pink on it, narrower and a little further out
	for layer = 1, 2 do
		local rows = {}
		for i, p in path do
			local t = (i - 1) / (#path - 1)
			local tip = math.clamp((t - 0.8) / 0.2, 0, 1)
			local w = 0.4 * math.sin(math.pi * (0.2 + 0.58 * t)) ^ 0.75 * math.sqrt(math.max(0.03, 1 - tip * tip))
			local out = (p - k.at.Position).Unit
			local d = (path[math.min(i + 1, #path)] - path[math.max(i - 1, 1)]).Unit
			if layer == 2 then
				rows[i] = Mesh.ring(CFrame.lookAt(p + out * 0.022, p + out * 0.022 + d, out), w * 0.55, 0.07, 12)
			else
				rows[i] = Mesh.ring(CFrame.lookAt(p, p + d, out), w, 0.1 * (1 - 0.5 * tip ^ 3), 14)
			end
		end
		if layer == 2 then
			rows = table.move(rows, 5, #rows - 3, 1, {})
		end
		b:loft(rows, if layer == 1 then c.fur else c.inner)
	end
	b:shade({ low = 0.96, high = 1.03, grain = 0.04, under = 0.08 })
	return b
end

function Hare.paint(c: any): (Vector3, Vector3) -> Color3
	return function(d, _)
		local col = c.fur
		-- a pale mask: snout, cheeks and rings around the eyes run into each other
		local m = Shape.near(d, v3(0, -0.45, -0.9).Unit, 0.13) * 1.5
		for s = -1, 1, 2 do
			m += Shape.near(d, v3(s * 0.52, -0.02, -0.82).Unit, 0.075) * 1.1
			m += Shape.near(d, v3(s * 0.62, -0.55, -0.5).Unit, 0.1) * 0.5
		end
		col = col:Lerp(c.pale, math.clamp((m - 0.42) * 2.4, 0, 1))
		-- darker crown and a stripe down the forehead
		col = col:Lerp(c.fur:Lerp(Shape.BLACK, 0.22), math.clamp((d.Y - 0.35) * 0.9, 0, 0.6))
		for s = -1, 1, 2 do
			col = col:Lerp(c.inner, math.clamp(Shape.near(d, v3(s * 0.8, -0.38, -0.66).Unit, 0.028) * 1.1, 0, 0.8))
		end
		return col
	end
end

function Hare.head(c: any, extra: string, eyes: Shape.Eyes): Mesh.Builder
	local b = Mesh.new()
	local k: Shape.Skull = Hare.SKULL
	Shape.sculpt(b, k.size, 4, k.at, k.bumps, Hare.paint(c))
	for s = -1, 1, 2 do
		-- soft hair on the cheeks
		for i = 0, 2 do
			local a = i / 2
			Carve.tuft(
				b,
				v3(s * (0.69 - a * 0.05), 0.42 - a * 0.17, -0.02 + a * 0.05),
				v3(s * 0.35, -0.5 - a * 0.5, 0.75),
				0.13,
				0.11,
				c.fur,
				c.fur:Lerp(c.pale, 0.5)
			)
		end
		-- two on each side, below the eyes: never across them
		for w = -1, 0 do
			local from = v3(s * 0.2, 0.34 + w * 0.05, (Shape.front(k, s * 0.2, 0.34 + w * 0.05)))
			b:tube(
				{ from, from + v3(s * 0.24, -0.01 + w * 0.04, 0.02), from + v3(s * 0.42, -0.05 + w * 0.08, 0.09) },
				0.008,
				4,
				c.pale
			)
		end
	end
	-- the nose: a soft pink heart
	local tip = Shape.spot(k, 0, 0.485, 0.01)
	local from = #b.p
	b:blob(v3(0.2, 0.125, 0.12), 3, tip, hex("D9707A"), function(d)
		return 1 - 0.25 * math.max(0, -d.Y) * math.abs(d.X)
	end)
	Shape.gloss(b, from, tip.Position, v3(0.2, 0.125, 0.12), 0.3)
	for i = 1, 6 do
		Carve.tuft(
			b,
			v3((i - 3.5) * 0.06, 1.2, -0.28 + (i % 2) * 0.08),
			v3((i - 3.5) * 0.26, 0.7, -0.55),
			0.24,
			0.07,
			c.fur,
			c.fur:Lerp(c.pale, 0.6)
		)
	end
	Shape.fur(b, c.fur:Lerp(c.inner, 0.35), 0.3)
	if extra == "glasses" then
		Dress.glasses(b, eyes, hex("4A2F2A"))
	elseif extra == "plaster" then
		Dress.plaster(b, Shape.spot(k, 0.5, 0.33, 0.004))
	elseif extra == "bow" then
		Dress.bow(b, Shape.spot(k, 0.45, 0.93, 0.05) * ang(0, 0, 0.12), hex("E8674F"), 1.1)
	end
	return b
end

function Hare.wears(look: number): any -- Folk/Wears
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	return { fur = FUR[l[1]], coat = COATS[l[2]], extra = l[3], frame = hex("4A2F2A"), bow = hex("E8674F"), bent = l[4] }
end
function Hare.coat(look: number): any
	return FUR[LOOKS[(look - 1) % #LOOKS + 1][1]]
end
function Hare.jobs(look: number): { [string]: Shape.Job }
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	local c, o = FUR[l[1]], COATS[l[2]]
	local f, k = "hare" .. l[1], "hare" .. l[1] .. l[2]
	return {
		head = {
			key = f .. "head" .. l[3],
			make = function()
				return Shape.felt(Hare.head(c, l[3], EYES), "Head")
			end,
		},
		body = {
			key = k .. "body",
			make = function()
				local b = Mesh.new()
				Dress.body(b, TRUNK, o)
				-- a round white tail
				local tail = #b.p
				b:blob(v3(0.42, 0.4, 0.38), 2, cf(0, 0.02, 0.6), c.pale, Mesh.rough(0.09, 5, 2))
				Shape.plain(b, tail)
				b:shade({ low = 0.84, high = 1.05, grain = 0.03, under = 0.25 })
				return Shape.wear(b, "Jumper", o.cloth, 1.1)
			end,
		},
		arm = {
			key = "harearm" .. l[2], -- a sleeve and nothing else: everybody in this coat has the same one
			make = function()
				local b = Mesh.new()
				Shape.upper(b, 0.33, 0.17, 0.145, o.base)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Arm", o.cloth, 1.1)
			end,
		},
		fore = {
			key = k .. "fore",
			make = function()
				local b = Mesh.new()
				Shape.fore(b, 0.4, 0.145, o.base, o.trim, c.fur, c.inner)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Fore", o.cloth, 1.1)
			end,
		},

		leg = {
			key = k .. "leg",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 0.3, 0.2, 0.19, 0.17, o.trousers or c.fur)
				Shape.ring(b, -0.27, 0.165, 0.165, 0.045, (o.trousers or c.fur):Lerp(Shape.WHITE, 0.25))
				b:blob(v3(0.34, 0.25, 0.68), 3, cf(0, -0.385, -0.16), c.fur, function(d)
					return 1 + 0.08 * math.max(0, -d.Z)
				end)
				-- pink soles, seen when it sits
				b:blob(v3(0.21, 0.05, 0.24), 2, cf(0, -0.484, -0.05), c.inner)
				for i = -1, 1 do
					b:blob(v3(0.085, 0.045, 0.095), 2, cf(i * 0.09, -0.466, -0.35 + math.abs(i) * 0.03), c.inner)
					b:tube(
						{ v3(i * 0.055, -0.3, -0.45), v3(i * 0.055, -0.38, -0.49) },
						0.01,
						4,
						c.fur:Lerp(Shape.BLACK, 0.45)
					)
				end
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.05 })
				return Shape.felt(b, "Leg")
			end,
		},
		earL = {
			key = f .. "earL" .. (if l[4] == -1 then "b" else "a"),
			make = function()
				return Shape.felt(Hare.ear(c, -1, l[4] == -1), "Ear")
			end,
		},
		earR = {
			key = f .. "earR" .. (if l[4] == 1 then "b" else "a"),
			make = function()
				return Shape.felt(Hare.ear(c, 1, l[4] == 1), "Ear")
			end,
		},
		eyes = {
			key = "hareeyes",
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
				return Shape.lid(EYES, c.fur:Lerp(c.pale, 0.45))
			end,
		},
		joy = {
			key = f .. "joy",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.85), false, Hare.paint(c))
			end,
		},
		nap = {
			key = f .. "nap",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.85), true, Hare.paint(c))
			end,
		},
		brow = {
			key = f .. "brow",
			make = function()
				return Shape.brow(0.17, 0.03, c.fur:Lerp(Shape.BLACK, 0.38))
			end,
		},
		bag = {
			key = "bag" .. l[2] .. "hare",
			make = function()
				local b = Mesh.new()
				local bag = o.bag or hex("8A5733")
				Dress.bag(b, bag, bag:Lerp(Shape.WHITE, 0.12))
				return Shape.wear(b, "Bag", "leather", 1)
			end,
		},
	}
end
Hare.mouths = Shape.mouths(0.3, false, nil, nil, {
	skull = Hare.SKULL,
	at = Hare.rig.mouth,
	tip = Hare.rig.mouthTip,
	high = 0.72,
	line = 0.44,
})

return Hare
