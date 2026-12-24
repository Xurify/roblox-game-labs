--!strict
--!native
-- Duckling: a yellow ball of down with a beak that says everything, a curl on the head, rubber boots. Waddles.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs = math.sin, math.cos, math.pi, math.clamp, math.abs

local Duckling = { kind = "duckling", voice = "duckling" }

local EYES: Shape.Eyes =
	{ x = 0.37, y = 0.7, z = -0.5, size = v3(0.4, 0.51, 0.26), turn = 0.46, iris = 0.86, tip = 0.06 }
Duckling.EYES = EYES
local FUR = {
	{ fur = hex("FFCB3D"), pale = hex("FFF1B0"), inner = hex("FF9D6B"), beak = hex("F58A2C"), eye = hex("3F6FA8") },
	{ fur = hex("FFE07A"), pale = hex("FFF9DC"), inner = hex("FFA98C"), beak = hex("EE7B3C"), eye = hex("6B4A2E") },
	{ fur = hex("D9A64F"), pale = hex("FFE9A8"), inner = hex("F2906B"), beak = hex("E9803A"), eye = hex("4F7A4A") },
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
}
-- fur, coat, extra
local LOOKS: { { any } } = {
	{ 1, 1, "" },
	{ 2, 2, "bow" },
	{ 1, 3, "plaster" },
	{ 3, 1, "" },
	{ 2, 3, "glasses" },
	{ 1, 2, "" },
}
Duckling.looks = #LOOKS

Duckling.rig = {
	hip = 0.44,
	neck = v3(0, 0.72, -0.02),
	shoulder = v3(0.47, 0.54, -0.02),
	arm = 0.62,
	wingArm = true,
	leg = { x = 0.25, long = 0.44 },
	sitUp = 0.17,
	eyes = EYES,
	mouth = v3(0, 0.36, -0.62),
	nose = v3(0.1, 0.5, -0.98),
	brow = v3(0.35, 0.96, -0.52),
	cap = cf(0.03, 1.13, -0.06) * ang(-0.08, 0, -0.07),
	capSize = 0.88,
	bag = cf(0, 0.34, 0.54),
	gait = "waddle",
	stride = 0.8,
	jaw = cf(0, 0.37, -0.52),
	dangle = {
		curl = { parent = "head", at = cf(0, 0.98, 0.44), stiff = 90, damp = 5, gain = 1.6, droop = 0.4, side = 1 },
		tail = { parent = "body", at = cf(0, 0.02, 0.56), stiff = 80, damp = 7, wag = 0.45 },
	},
}

function Duckling.head(c: any, extra: string, eyes: Shape.Eyes): Mesh.Builder
	local b = Mesh.new()
	local bumps: { Shape.Bump } = {}
	Shape.pair(bumps, 0.72, -0.42, -0.5, 0.13, 0.12) -- fat cheeks
	Shape.pair(bumps, 0.45, 0.16, -0.85, -0.05, 0.05)
	table.insert(bumps, Shape.bump(0, 1, 0.1, 0.03, 0.2))
	local down = Mesh.rough(0.009, 4, 4)
	Shape.sculpt(b, v3(1.44, 1.24, 1.3), 4, cf(0, 0.6, 0), bumps, function(d)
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
	end)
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
		Dress.plaster(b, CFrame.lookAt(v3(-0.55, 0.36, -0.52), v3(-1.3, 0.3, -1.2)))
	elseif extra == "bow" then
		Dress.bow(b, cf(0.5, 1.02, -0.2) * ang(-0.3, -0.5, -0.7), hex("4F8C86"), 1.1)
	end
	return b
end

function Duckling.jaw(c: any): Mesh.Builder
	local b = Mesh.new()
	-- origin: the hinge. A shallow dish with a tongue in it
	b:blob(v3(0.42, 0.11, 0.5), 3, cf(0, -0.005, -0.2), c.beak:Lerp(hex("D9601E"), 0.4))
	for i, p in b.p do
		b.p[i] = v3(p.X, p.Y + 0.42 * p.X * p.X - (if p.Y > 0 then p.Y * 0.8 else 0), p.Z)
	end
	b:blob(v3(0.34, 0.05, 0.4), 2, cf(0, 0.012, -0.19), hex("8E3340"))
	b:blob(v3(0.24, 0.07, 0.28), 2, cf(0, 0.03, -0.2), hex("F0897F"))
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
	for i = -2, 2 do
		Carve.tuft(b, v3(i * 0.07, 0, 0), v3(i * 0.3, 0.75, 0.7), 0.36 - abs(i) * 0.04, 0.12, c.fur, c.pale)
	end
	return b
end

-- a small wing in a sleeve: flat, with three round feathers for fingers
function Duckling.wing(c: any, o: Dress.Outfit, long: number, r: number): Mesh.Builder
	local b = Mesh.new()
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({
				{ r * 0.9, 0.03 },
				{ r * 0.55, r * 1.7 },
				{ 0, r * 2 },
				{ -long * 0.3, r * 2.1, r * 1.9 },
				{ -long * 0.55, r * 2.3, r * 1.8 },
			}),
			2
		),
		12,
		o.base
	)
	Shape.ring(b, -long * 0.55, r * 1.12, r * 0.88, r * 0.24, o.trim, 0, 0, 6)
	local from = #b.p
	b:blob(v3(r * 1.25, long * 0.62, r * 2.3), 3, cf(0, -long * 0.72, 0), c.fur)
	for i = -1, 1 do
		b:blob(
			v3(r * 0.85, long * 0.42, r * 0.95),
			2,
			cf(0, -long * (0.93 - abs(i) * 0.04), i * r * 0.72) * ang(-i * 0.25, 0, 0),
			c.fur:Lerp(c.pale, 0.25)
		)
	end
	Shape.plain(b, from)
	return b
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
				Dress.body(b, {
					{ 0.78, 0.6, 0.56, 0.0 },
					{ 0.68, 0.9, 0.82, 0.0 },
					{ 0.42, 1.14, 1.06, 0 },
					{ 0.14, 1.28, 1.2, -0.01 },
					{ -0.06, 1.24, 1.16, 0.0 },
					{ -0.2, 0.98, 0.9 },
					{ -0.25, 0.5, 0.42 },
				}, o)
				b:shade({ low = 0.86, high = 1.05, grain = 0.03, under = 0.22 })
				return Shape.wear(b, "Jumper", o.cloth, 1.1)
			end,
		},
		arm = {
			key = k .. "arm",
			make = function()
				local b = Duckling.wing(c, o, 0.62, 0.17)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Arm", o.cloth, 1.1)
			end,
		},
		leg = {
			key = k .. "leg",
			make = function()
				local b = Mesh.new()
				local boot = o.boot or hex("D9483A")
				Shape.boot(b, 0.44, 0.175, o.trousers or c.fur, boot, boot:Lerp(Shape.BLACK, 0.35))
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
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.55))
			end,
		},
		nap = {
			key = f .. "nap",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.55), true)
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
		for s = -1, 1, 2 do
			local p = {}
			for i = 0, 6 do
				local t = i / 6
				p[i + 1] = v3(
					s * (0.275 + 0.07 * sin(t * pi * 0.5)),
					0.03 + up * (0.09 * t),
					-0.02 + 0.06 * t + 0.05 * (1 - cos(t * 1.4))
				)
			end
			b:tube(p, 0.016, 5, Shape.INK)
		end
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
