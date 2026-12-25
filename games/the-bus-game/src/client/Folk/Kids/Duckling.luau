--!strict
--!native
-- Duckling: a yellow ball of down with a beak that says everything, a curl on the head, rubber boots. Waddles.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, clamp, abs = math.sin, math.cos, math.clamp, math.abs

local Duckling = { kind = "duckling", voice = "duckling" }

local EYES: Shape.Eyes =
	{ x = 0.4, y = 0.68, z = -0.5, size = v3(0.27, 0.34, 0.2), turn = 0.46, iris = 0.86, tip = 0.06 }
Duckling.EYES = EYES
do
	local bumps: { Shape.Bump } = {}
	Shape.pair(bumps, 0.72, -0.42, -0.5, 0.13, 0.12) -- fat cheeks
	Shape.pair(bumps, 0.45, 0.16, -0.85, -0.05, 0.05)
	table.insert(bumps, Shape.bump(0, 1, 0.1, 0.03, 0.2))
	Duckling.SKULL = Shape.skull(v3(1.44, 1.24, 1.3), cf(0, 0.6, 0), bumps)
	EYES.skull = Duckling.SKULL
end
local FUR = {
	{ fur = hex("EFC04E"), pale = hex("FFF0BE"), inner = hex("FF9D6B"), beak = hex("F58A2C"), eye = hex("3F6FA8") },
	{ fur = hex("F3D98C"), pale = hex("FFF6DC"), inner = hex("FFA98C"), beak = hex("EE7B3C"), eye = hex("6B4A2E") },
	{ fur = hex("D9A64F"), pale = hex("FFE9A8"), inner = hex("F2906B"), beak = hex("E9803A"), eye = hex("4F7A4A") },
	{ fur = hex("F3EBDA"), pale = hex("FFFFFF"), inner = hex("FFA98C"), beak = hex("F0913A"), eye = hex("4A5F86") },
}
Duckling.FUR = FUR
local COATS: { Dress.Outfit } = {
	{
		cloth = "stripe",
		base = hex("FFF6E2"),
		second = hex("D9604B"),
		trim = hex("3C6FA6"),
		collar = "sailor",
		front = "none",
		bag = hex("B4543A"),
		trousers = hex("3C6FA6"),
		boot = hex("D9483A"),
	},
	{
		cloth = "cord",
		base = hex("7CB7C4"),
		second = hex("FFE3A0"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "buttons",
		bag = hex("7A5A8E"),
		trousers = hex("7C5B45"),
		boot = hex("4F8C5E"),
	},
	{
		cloth = "knit",
		base = hex("5E9A6C"),
		second = hex("F6E7C6"),
		trim = hex("F6E7C6"),
		collar = "roll",
		front = "bands",
		bag = hex("8A5733"),
		trousers = hex("4B5D86"),
		boot = hex("3F7FB0"),
	},
	{
		cloth = "plaid",
		base = hex("E58A7A"),
		second = hex("FFF0CF"),
		trim = hex("FFF3D6"),
		collar = "round",
		front = "buttons",
		button = hex("7C4F36"),
		bag = hex("4F8C86"),
		trousers = hex("7A5A6E"),
		boot = hex("E9B33C"),
	},
	{
		cloth = "knit",
		base = hex("8A6AA8"),
		second = hex("F2C57C"),
		trim = hex("F6E7C6"),
		collar = "roll",
		front = "bands",
		bag = hex("B4543A"),
		trousers = hex("4B5D86"),
		boot = hex("E9B33C"),
	},
}
-- fur, coat, extra
-- A kid is look number * 7 + 3, so with this many rows no two kids of the class wear the same (tests/looks.spec.luau)
local LOOKS: { { any } } = {
	{ 2, 2, "" },
	{ 4, 3, "" },
	{ 3, 3, "bow" },
	{ 3, 5, "plaster" },
	{ 1, 1, "" },
	{ 4, 4, "" },
	{ 4, 1, "plaster" },
	{ 3, 4, "glasses" },
	{ 1, 2, "glasses" },
	{ 1, 3, "" },
	{ 3, 1, "plaster" },
	{ 2, 4, "bow" },
	{ 4, 2, "" },
	{ 2, 3, "glasses" },
	{ 1, 4, "bow" },
}
Duckling.looks = #LOOKS

local TRUNK = {
	{ 0.78, 0.6, 0.56, 0.0 },
	{ 0.68, 0.9, 0.82, 0.0 },
	{ 0.42, 1.14, 1.06, 0 },
	{ 0.14, 1.28, 1.2, -0.01 },
	{ -0.06, 1.24, 1.16, 0.0 },
	{ -0.2, 0.98, 0.9 },
	{ -0.25, 0.5, 0.42 },
}
Duckling.rig = {
	trunk = TRUNK,
	hip = 0.44,
	neck = v3(0, 0.72, -0.02),
	shoulder = v3(0.47, 0.54, -0.02),
	arm = 0.31,
	foreLong = 0.39,
	soft = { 0.17, 0.17 }, -- how thick the arm is, above and below the elbow
	wingArm = true,
	leg = { x = 0.25, long = 0.44 },
	sitUp = 0.17,
	eyes = EYES,
	mouth = v3(0, 0.36, -0.62),
	nose = v3(0.1, 0.5, -0.98),
	tip = { at = cf(0, 0.475, -1.03), size = v3(0.24, 0.13, 0.12), drip = 0.05 },
	brow = v3(0.35, 0.96, -0.52),
	cap = cf(0.03, 1.13, -0.06) * ang(-0.08, 0, -0.07),
	capSize = 0.88,
	bag = cf(0, 0.34, 0.54),
	gait = "waddle",
	stride = 0.8,
	jaw = cf(0, 0.37, -0.52),
	dangle = {
		curl = {
			parent = "head",
			at = cf(0, 0.8, 0.56) * ang(0.95, 0, 0),
			stiff = 90,
			damp = 5,
			gain = 1.6,
			droop = 0.4,
			side = 1,
		},
		tail = { parent = "body", at = cf(0, 0.02, 0.56), stiff = 80, damp = 7, wag = 0.45 },
	},
}

function Duckling.paint(c: any): (Vector3, Vector3) -> Color3
	return function(d, _)
		local col = c.fur:Lerp(c.fur:Lerp(hex("E8862E"), 0.35), clamp((d.Y - 0.2) * 0.55, 0, 0.5))
		local m = 0
		for s = -1, 1, 2 do
			m += Shape.near(d, v3(s * 0.6, -0.35, -0.72).Unit, 0.12) * 1.1
			m += Shape.near(d, v3(s * 0.48, 0.12, -0.86).Unit, 0.06) * 0.8
		end
		col = col:Lerp(c.pale, clamp((m - 0.35) * 1.5, 0, 0.9))
		for s = -1, 1, 2 do
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.8, -0.3, -0.6).Unit, 0.03) * 1.1, 0, 0.75))
		end
		return col
	end
end

function Duckling.head(c: any, extra: string, eyes: Shape.Eyes): Mesh.Builder
	local b = Mesh.new()
	local k: Shape.Skull = Duckling.SKULL
	local down = Mesh.rough(0.009, 4, 4)
	Shape.sculpt(b, k.size, 4, k.at, k.bumps, Duckling.paint(c))
	for i = 1, #b.p do -- the down is never quite even
		local p = b.p[i] - v3(0, 0.6, 0)
		b.p[i] = v3(0, 0.6, 0) + p * down(p.Unit)
	end
	-- little wisps of down at the cheeks and behind
	for s = -1, 1, 2 do
		for i = 0, 2 do
			Carve.tuft(
				b,
				v3(s * (0.66 - i * 0.03), 0.42 - i * 0.13, 0.04 + i * 0.05),
				v3(s, -0.1 - i * 0.35, 0.5),
				0.2,
				0.09,
				c.fur,
				c.pale
			)
		end
	end
	for i = 0, 4 do
		local a = (i - 2) * 0.35
		Carve.tuft(b, v3(sin(a) * 0.5, 0.2, 0.52), v3(sin(a), -0.5, 0.8), 0.22, 0.09, c.fur, c.pale)
	end
	-- the upper half of the beak: broad, a little turned up in front, with a ridge
	local from = #b.p
	b:blob(v3(0.55, 0.2, 0.66), 3, cf(0, 0.44, -0.75), c.beak, function(d)
		local front = clamp(-d.Z, 0, 1)
		return 1 + 0.1 * abs(d.X) * front - 0.12 * clamp(d.Z, 0, 1)
	end)
	for i = from + 1, #b.p do
		local p = b.p[i]
		local z = p.Z + 0.72
		local x = p.X
		-- the edge curls up at the corners: it always looks a little pleased
		b.p[i] =
			v3(x, p.Y + 0.5 * x * x + math.max(0, -z - 0.1) * 0.24 - (if p.Y < 0.44 then 0 else abs(x) * 0.06), p.Z)
		b.c[i] = c.beak:Lerp(hex("FFC46B"), clamp((p.Y - 0.44) * 6, 0, 0.55))
	end
	for s = -1, 1, 2 do
		b:blob(v3(0.05, 0.03, 0.075), 1, cf(s * 0.1, 0.56, -0.78), c.beak:Lerp(Shape.BLACK, 0.55))
	end
	Shape.fur(b, hex("F0932B"), 0.35)
	if extra == "glasses" then
		Dress.glasses(b, eyes, hex("3B4C7A"))
	elseif extra == "plaster" then
		Dress.plaster(b, Shape.spot(k, -0.55, 0.34, 0.008))
	elseif extra == "bow" then
		Dress.bow(b, Shape.spot(k, 0.43, 0.93, 0.05) * ang(0, 0, 0.12), hex("4F8C86"), 1.1)
	end
	return b
end

function Duckling.jaw(c: any): Mesh.Builder
	local b = Mesh.new()
	-- origin: the hinge. A shallow dish with a tongue in it
	b:blob(v3(0.47, 0.11, 0.44), 3, cf(0, -0.005, -0.18), c.beak:Lerp(hex("D9601E"), 0.4))
	for i, p in b.p do
		b.p[i] = v3(p.X, p.Y + 0.42 * p.X * p.X - (if p.Y > 0 then p.Y * 0.8 else 0), p.Z)
	end
	b:blob(v3(0.39, 0.05, 0.36), 2, cf(0, 0.012, -0.17), hex("8E3340"))
	b:blob(v3(0.4, 0.24, 0.28), 3, cf(0, 0.06, -0.06), hex("6E2430"))
	b:blob(v3(0.23, 0.06, 0.22), 2, cf(0, 0.028, -0.17), hex("F0897F"))
	return b
end

-- three wisps behind the cap that no comb has ever held down
local function curl(c: any): BasePart?
	local b = Mesh.new()
	for i = -1, 1 do
		local path = {}
		for k = 0, 9 do
			local t = k / 9
			local a = -0.5 + t * (2.6 + abs(i) * 0.4)
			-- each one rolls up at its end
			path[k + 1] = v3(i * (0.05 + 0.2 * t), -0.05 + 0.24 * sin(a) + 0.12, 0.02 + 0.26 * (1 - cos(a)) * 0.7)
		end
		b:tube(path, function(t)
			return 0.07 * (1 - t) + 0.016
		end, 6, c.fur)
	end
	return Shape.felt(b, "Curl")
end

function Duckling.tail(c: any): Mesh.Builder
	local b = Mesh.new()
	-- a little fan: round feathers that overlap like roof tiles, the middle ones on top
	for row = 0, 1 do
		for _, i in if row == 0 then { -2, 2, -1, 1, 0 } else { -1, 1, 0 } do
			local long = (0.4 - abs(i) * 0.035) * (1 - row * 0.32)
			b:blob(
				v3(0.2, long, 0.085),
				2, -- a quarter of the triangles, and no difference to be seen at this size
				cf(0, 0, row * 0.05 - abs(i) * 0.012) * ang(0.72, 0, -i * (0.36 - row * 0.04)) * cf(0, long * 0.42, 0),
				c.fur:Lerp(c.pale, 0.2 + 0.18 * abs(i) - row * 0.2)
			)
		end
	end
	return b
end

-- the lower half of a small wing: a sleeve that gets flat, with three round feathers for fingers
function Duckling.wing(b: Mesh.Builder, c: any, o: Dress.Outfit, long: number, r: number)
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({
				{ r * 0.82, 0.03 },
				{ r * 0.5, r * 1.5 },
				{ 0, r * 1.78 },
				{ -long * 0.22, r * 1.65, r * 1.95 },
				{ -long * 0.34, r * 1.2, r * 1.6 },
			}),
			2
		),
		12,
		o.base
	)
	Shape.ring(b, -long * 0.26, r * 0.74, r * 0.94, r * 0.2, o.trim, 0, 0, 7)
	local from = #b.p
	b:blob(v3(r * 1.3, 0.36, r * 2.15), 3, cf(0, -long + 0.17, 0), c.fur)
	for i = -1, 1 do
		b:blob(
			v3(r * 0.85, 0.25, r * 0.95),
			2,
			cf(0, -long + 0.04 + abs(i) * 0.025, i * r * 0.72) * ang(-i * 0.25, 0, 0),
			c.fur:Lerp(c.pale, 0.25)
		)
	end
	Shape.plain(b, from)
end

function Duckling.wears(look: number): any -- Folk/Wears
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	return { fur = FUR[l[1]], coat = COATS[l[2]], extra = l[3], frame = hex("3B4C7A"), bow = hex("4F8C86") }
end
function Duckling.coat(look: number): any
	return FUR[LOOKS[(look - 1) % #LOOKS + 1][1]]
end
function Duckling.jobs(look: number): { [string]: Shape.Job }
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	local c, o = FUR[l[1]], COATS[l[2]]
	local f, k = "duck" .. l[1], "duck" .. l[1] .. l[2]
	return {
		head = {
			key = f .. "head" .. l[3],
			make = function()
				return Shape.felt(Duckling.head(c, l[3], EYES), "Head")
			end,
		},
		jaw = {
			key = f .. "jaw",
			make = function()
				return Shape.shine(Duckling.jaw(c), "Beak", 0.01)
			end,
		},
		curl = {
			key = f .. "curl",
			make = function()
				return curl(c)
			end,
		},
		tail = {
			key = f .. "tail",
			make = function()
				return Shape.felt(Duckling.tail(c), "Tail")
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
			key = "duckarm" .. l[2], -- a sleeve and nothing else: everybody in this coat has the same one
			make = function()
				local b = Mesh.new()
				Shape.upper(b, 0.31, 0.17, 0.15, o.base)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Arm", o.cloth, 1.1)
			end,
		},
		fore = {
			key = k .. "fore",
			make = function()
				local b = Mesh.new()
				Duckling.wing(b, c, o, 0.39, 0.17)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Fore", o.cloth, 1.1)
			end,
		},

		leg = {
			key = k .. "leg",
			make = function()
				local b = Mesh.new()
				local boot = o.boot or hex("D9483A")
				Shape.boot(b, 0.44, 0.175, o.trousers or c.fur, boot, boot:Lerp(Shape.BLACK, 0.2))
				b:shade({ low = 0.95, high = 1.03, grain = 0.02, under = 0.05 })
				return Shape.shine(b, "Leg", 0.05)
			end,
		},
		eyes = {
			key = "duckeyes",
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
				return Shape.lid(EYES, c.fur:Lerp(c.pale, 0.35))
			end,
		},
		joy = {
			key = f .. "joy",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.55), false, Duckling.paint(c))
			end,
		},
		nap = {
			key = f .. "nap",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.55), true, Duckling.paint(c))
			end,
		},
		brow = {
			key = f .. "brow",
			make = function()
				return Shape.brow(0.15, 0.028, c.beak:Lerp(Shape.BLACK, 0.3))
			end,
		},
		bag = {
			key = "bag" .. l[2] .. "duck",
			make = function()
				local b = Mesh.new()
				local bag = o.bag or hex("8A5733")
				Dress.bag(b, bag, bag:Lerp(Shape.WHITE, 0.12))
				return Shape.wear(b, "Bag", "leather", 1)
			end,
		},
	}
end

-- A beak cannot smile, so the cheeks do it: small lines at its corners
local function corners(name: string, up: number): () -> BasePart?
	return function()
		local b = Mesh.new()
		local at: Vector3 = Duckling.rig.mouth
		for s = -1, 1, 2 do
			local p = {}
			for i = 0, 8 do
				local t = i / 8
				p[i + 1] = v3(s * (0.215 + 0.07 * t), 0.1 + up * 0.05 * t * t, 0)
			end
			b:tube(p, function(t)
				return 0.015 * (1 - 0.45 * t)
			end, 6, Shape.INK)
		end
		Shape.lay(b, { skull = Duckling.SKULL, at = at })
		local part = Shape.shine(b, "Mouth", 0)
		if part then
			part:SetAttribute("Says", name)
		end
		return part
	end
end
Duckling.mouths = {
	smile = corners("smile", 1),
	laugh = corners("laugh", 1.35),
	sad = corners("sad", -1),
	wavy = corners("wavy", -0.6),
	small = corners("small", 0.15),
}
Duckling.mouthKey = "duck"

return Duckling
