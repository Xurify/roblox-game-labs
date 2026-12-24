--!strict
--!native
-- Moth: a powder puff with enormous dark eyes, feathers for feelers and wings it wears like a coat. Hums, and flutters
-- instead of walking when it is in a hurry.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Paint = require(Folk.Kit.Paint)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs = math.sin, math.cos, math.pi, math.clamp, math.abs

local Moth = { kind = "moth", voice = "moth" }

local EYES: Shape.Eyes =
	{ x = 0.375, y = 0.57, z = -0.47, size = v3(0.48, 0.58, 0.27), turn = 0.46, iris = 0.9, tip = 0.05 }
Moth.EYES = EYES
do
	local bumps: { Shape.Bump } = {}
	Shape.pair(bumps, 0.7, -0.46, -0.5, 0.14, 0.13)
	Shape.pair(bumps, 0.5, 0.0, -0.82, -0.06, 0.07)
	table.insert(bumps, Shape.bump(0, -0.42, -0.9, 0.06, 0.05))
	Moth.SKULL = Shape.skull(v3(1.42, 1.18, 1.2), cf(0, 0.58, 0), bumps)
	EYES.skull = Moth.SKULL
end
local FUR = {
	{
		fur = hex("F6E6C8"),
		pale = hex("FFF8E8"),
		inner = hex("F5A79A"),
		dark = hex("B07A4F"),
		wing = hex("D79A5E"),
		band = hex("7A4632"),
		spot = hex("3E4F86"),
		eye = hex("4A3560"),
	},
	{
		fur = hex("DFD0E2"),
		pale = hex("F7EFF8"),
		inner = hex("EE9FB4"),
		dark = hex("8F6E9A"),
		wing = hex("A98BB8"),
		band = hex("4D3A63"),
		spot = hex("E0A83E"),
		eye = hex("2F4A6B"),
	},
	{
		fur = hex("DBE4C4"),
		pale = hex("F6FAE8"),
		inner = hex("F2A58F"),
		dark = hex("7C935C"),
		wing = hex("A9C07A"),
		band = hex("56683A"),
		spot = hex("C9553F"),
		eye = hex("5A3B22"),
	},
}
Moth.FUR = FUR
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
}
local BAGS = { hex("C2573F"), hex("4B6A8E"), hex("6E8C4A") }
local LOOKS: { { any } } = {
	{ 1, 1, "" },
	{ 2, 3, "" },
	{ 3, 2, "glasses" },
	{ 1, 2, "bow" },
	{ 2, 1, "plaster" },
	{ 3, 3, "" },
}
Moth.looks = #LOOKS

Moth.rig = {
	hip = 0.46,
	neck = v3(0, 0.74, -0.03),
	shoulder = v3(0.42, 0.5, -0.06),
	arm = 0.62,
	leg = { x = 0.2, long = 0.46 },
	sitUp = 0.17,
	eyes = EYES,
	mouth = v3(0, 0.285, -0.64),
	mouthTip = 0.16,
	nose = v3(0.03, 0.38, -0.7),
	tip = { at = Shape.spot(Moth.SKULL, 0, 0.4, 0.008), size = v3(0.115, 0.08, 0.075), drip = 0.03 },
	brow = v3(0.35, 0.93, -0.46),
	cap = cf(0, 1.12, 0.0) * ang(-0.02, 0, -0.05),
	capSize = 0.84,
	bag = cf(0.52, -0.02, -0.26) * ang(0, 2.2, 0) * ang(0, 0, 0.06),
	gait = "flutter",
	stride = 0.8,
	fear = "wings",
	dangle = {
		earL = {
			parent = "head",
			at = cf(-0.3, 1.0, -0.34),
			stiff = 60,
			damp = 4.6,
			gain = 1.4,
			droop = 0.8,
			side = -1,
		},
		earR = { parent = "head", at = cf(0.3, 1.0, -0.34), stiff = 52, damp = 4.6, gain = 1.4, droop = 0.8, side = 1 },
		wingL = { parent = "body", at = cf(-0.08, 0.6, 0.34), stiff = 40, damp = 6, wing = true, side = -1 },
		wingR = { parent = "body", at = cf(0.08, 0.6, 0.34), stiff = 40, damp = 6, wing = true, side = 1 },
	},
}

function Moth.paint(c: any): (Vector3, Vector3) -> Color3
	return function(d, _)
		local col = c.fur
		local m = Shape.near(d, v3(0, -0.45, -0.88).Unit, 0.14)
		for s = -1, 1, 2 do
			m += Shape.near(d, v3(s * 0.6, -0.35, -0.7).Unit, 0.12)
		end
		col = col:Lerp(c.pale, clamp((m - 0.3) * 1.4, 0, 1))
		-- a soft darker cap of fur, and a shadow around the big eyes
		col = col:Lerp(c.dark, clamp((d.Y - 0.42) * 1.1, 0, 0.55))
		for s = -1, 1, 2 do
			col = col:Lerp(c.dark, 0.5 * clamp(Shape.near(d, v3(s * 0.54, 0.05, -0.83).Unit, 0.055) * 1.2, 0, 1))
			col = col:Lerp(c.inner, clamp(Shape.near(d, v3(s * 0.8, -0.42, -0.6).Unit, 0.026) * 1.2, 0, 0.85))
		end
		return col
	end
end

function Moth.head(c: any, extra: string, eyes: Shape.Eyes): Mesh.Builder
	local b = Mesh.new()
	local k: Shape.Skull = Moth.SKULL
	Shape.sculpt(b, k.size, 4, k.at, k.bumps, Moth.paint(c))
	local fluff = Mesh.rough(0.012, 5, 2)
	for i = 1, #b.p do
		local p = b.p[i] - v3(0, 0.58, 0)
		b.p[i] = v3(0, 0.58, 0) + p * fluff(p.Unit)
	end
	-- fur all over: a thick fringe on the forehead and long hair on the cheeks. Nobody takes this one for a hare
	for row = 0, 2 do
		for i = -4, 4 do
			local x = (i + (row % 2) * 0.5) * 0.105
			local y = 1.0 + row * 0.07 - 0.9 * x * x
			local z = Shape.front(k, x, y)
			Carve.tuft(
				b,
				v3(x, y, z + 0.05),
				v3(x * 1.5, -0.55 + row * 0.3, -0.75),
				0.24 - 0.02 * row,
				0.1,
				c.fur:Lerp(c.dark, 0.25),
				c.pale
			)
		end
	end
	for s = -1, 1, 2 do
		for i = 0, 5 do
			local y = 0.5 - i * 0.075
			local x = 0.57 - i * i * 0.012
			local z = Shape.front(k, x, y)
			Carve.tuft(b, v3(s * x, y, z + 0.06), v3(s * 0.85, -0.5 - i * 0.1, -0.3), 0.25, 0.095, c.fur, c.pale)
		end
	end
	-- the same hair round the sides and the back of the head, in rows like the tiles of a roof
	for row = 0, 3 do
		local y = 0.3 + row * 0.2 -- the lower ones first, the upper ones lie on them
		local n = 8
		for i = 0, n do
			local a = math.rad(62 + (i + (row % 2) * 0.5) * (236 / (n + 0.5)))
			local side, front = sin(a), -cos(a)
			local h = (y - 0.58) / (k.size.Y / 2)
			local r = math.sqrt(math.max(0.05, 1 - h * h))
			Carve.tuft(
				b,
				v3(side * r * k.size.X * 0.485, y, front * r * k.size.Z * 0.485),
				v3(side * 0.62, -0.62, front * 0.62),
				0.27 + 0.03 * (i % 2),
				0.12,
				c.fur,
				c.pale
			)
		end
	end
	-- a nose no bigger than a crumb
	b:blob(v3(0.09, 0.062, 0.06), 2, Shape.spot(k, 0, 0.4, 0.004), hex("6B4350"))
	Shape.fur(b, c.fur:Lerp(c.inner, 0.4), 0.3)
	if extra == "glasses" then
		Dress.glasses(b, eyes, hex("7A4632"))
	elseif extra == "plaster" then
		Dress.plaster(b, Shape.spot(k, 0.5, 0.27, 0.01))
	elseif extra == "bow" then
		Dress.bow(b, cf(0.46, 1.02, -0.2) * ang(-0.3, -0.5, -0.6), hex("4F8C86"), 1)
	end
	return b
end

function Moth.feather(c: any, s: number): Mesh.Builder
	local b = Mesh.new()
	local path = Mesh.curve(
		{ v3(0, -0.06, 0), v3(s * 0.07, 0.24, -0.09), v3(s * 0.24, 0.48, -0.13), v3(s * 0.52, 0.6, -0.08) },
		9
	)
	b:tube(path, function(t)
		return 0.028 - 0.016 * t
	end, 6, c.dark)
	for i = 3, #path - 1 do
		local t = i / #path
		local along = (path[i + 1] - path[i - 1]).Unit
		local long = 0.23 * sin(math.min(1, t * 1.02) * pi) ^ 0.55 * (if i % 2 == 0 then 1 else 0.86)
		for side = -1, 1, 2 do
			local out = (along:Cross(Vector3.zAxis) * side + along * 0.55).Unit
			b:tube({ path[i], path[i] + out * long * 0.6, path[i] + out * long + v3(0, -0.02, -0.03) }, function(k)
				return 0.026 - 0.012 * k
			end, 4, c.dark:Lerp(c.fur, 0.45))
		end
	end
	return b
end

-- the picture on both wings, u from the back seam (0) to the front edge (1), v from the shoulder to the hem
function Moth.pattern(c: any): Content?
	return Carve.picture(160, function(u, v)
		local wild = Paint.fbm(u * 7, v * 7, 4, 3)
		local col: Color3 = c.wing:Lerp(c.fur, clamp(0.42 * (1 - v) + wild * 0.2, 0, 1))
		-- scalloped bands along the hem
		local e = 1 - v + abs(sin(u * 18)) * 0.025
		if e < 0.34 then
			col = col:Lerp(c.band, Paint.smooth(0.34, 0.27, e))
		end
		if e < 0.18 then
			col = col:Lerp(c.wing, Paint.smooth(0.18, 0.15, e))
		end
		if e < 0.075 then
			col = col:Lerp(c.fur, 0.9)
		end
		-- an eye on every wing, like a big button
		local dx, dy = (u - 0.42) * 1.7, (v - 0.47) * 2.1
		local d = math.sqrt(dx * dx + dy * dy) + wild * 0.02
		if d < 0.36 then
			col = c.fur
		end
		if d < 0.29 then
			col = c.band
		end
		if d < 0.22 then
			col = c.spot
		end
		if (dx + 0.08) ^ 2 + (dy + 0.08) ^ 2 < 0.004 then
			col = c.pale
		end
		local k = 1 + wild * 0.16 + sin(u * 130) * 0.025
		return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
	end)
end
local patterns: { [any]: Content | boolean } = {}
function Moth.wing(c: any, s: number, k: number, n: string): BasePart?
	while patterns[c] == true do
		task.wait()
	end
	if patterns[c] == nil then
		patterns[c] = true
		patterns[c] = Moth.pattern(c) or false
	end
	local b = Mesh.new()
	Carve.sheet(b, 12, 9, Shape.WHITE, function(q, v)
		local u = if s < 0 then 1 - q else q -- both have to be seen from outside
		local a = math.rad(-12 + 124 * u)
		local r = 0.3 + 0.42 * v ^ 0.6
		local long = 1.12 - 0.5 * u ^ 1.8 - 0.14 * (1 - u) ^ 3 + 0.05 * abs(sin(u * 9)) * v
		local wave = sin(u * 13) * 0.03 * v
		return v3(
			s * sin(a) * (r + wave) * 1.02,
			0.04 - long * v + 0.05 * sin(u * 3),
			cos(a) * (r + wave) * 0.86 - 0.26
		) * k
	end)
	for i, u in b.u do
		b.u[i] = v2(clamp(if s < 0 then 1 - u.X else u.X, 0.01, 0.99), clamp(u.Y, 0.01, 0.99))
	end
	b:shade({ low = 0.9, high = 1.05, grain = 0.02, under = 0.08 })
	local pic = patterns[c]
	return Shape.bake(
		b,
		{ smooth = 80, material = Enum.Material.Fabric, name = n },
		if typeof(pic) == "Content" then pic else nil
	)
end

function Moth.coat(look: number): any
	return FUR[LOOKS[(look - 1) % #LOOKS + 1][1]]
end
function Moth.jobs(look: number): { [string]: Shape.Job }
	local l = LOOKS[(look - 1) % #LOOKS + 1]
	local c, o = FUR[l[1]], COATS[l[2]]
	local f, k = "moth" .. l[1], "moth" .. l[1] .. l[2]
	return {
		head = {
			key = f .. "head" .. l[3],
			make = function()
				return Shape.felt(Moth.head(c, l[3], EYES), "Head")
			end,
		},
		earL = {
			key = f .. "earL",
			make = function()
				return Shape.felt(Moth.feather(c, -1), "Feather")
			end,
		},
		earR = {
			key = f .. "earR",
			make = function()
				return Shape.felt(Moth.feather(c, 1), "Feather")
			end,
		},
		wingL = {
			key = f .. "wingL",
			make = function()
				return Moth.wing(c, -1, 1, "Wing")
			end,
		},
		wingR = {
			key = f .. "wingR",
			make = function()
				return Moth.wing(c, 1, 1, "Wing")
			end,
		},
		body = {
			key = k .. "body",
			make = function()
				local b = Mesh.new()
				local s = Dress.body(b, {
					{ 0.76, 0.5, 0.48, 0.0 },
					{ 0.66, 0.78, 0.72, 0.0 },
					{ 0.42, 1.0, 0.94, -0.01 },
					{ 0.14, 1.12, 1.06, -0.03 },
					{ -0.06, 1.1, 1.02, -0.02 },
					{ -0.18, 0.9, 0.8 },
					{ -0.23, 0.46, 0.4 },
				}, o)
				-- the strap of the bag, from one shoulder across the belly to the other hip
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
				b:shade({ low = 0.88, high = 1.05, grain = 0.03, under = 0.2 })
				-- the collar is its own: two rings of soft wool
				local wool = #b.p
				for r = 0, 2 do
					Carve.ruff(
						b,
						0.6 + r * 0.07,
						0.33 - r * 0.04,
						0.32 - r * 0.04,
						24 - r * 2,
						0.27 + 0.02 * r,
						0.94 - r * 0.1,
						c.fur,
						c.pale,
						r * 0.5
					)
				end
				Shape.plain(b, wool)
				return Shape.wear(b, "Jumper", o.cloth, 1.1)
			end,
		},
		arm = {
			key = k .. "arm",
			make = function()
				local b = Mesh.new()
				Shape.arm(b, 0.62, 0.155, 0.135, o.base, o.trim, c.fur, c.inner)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Arm", o.cloth, 1.1)
			end,
		},
		leg = {
			key = k .. "leg",
			make = function()
				local b = Mesh.new()
				-- fluffy slippers: its own feet
				Carve.limb(b, 0.28, 0.17, 0.155, 0.14, o.trousers or c.fur)
				b:blob(v3(0.33, 0.24, 0.46), 3, cf(0, -0.35, -0.08), c.fur, Mesh.rough(0.05, 5, 3))
				Carve.ruff(b, -0.27, 0.1, 0.1, 8, 0.15, 0.95, c.fur, c.pale, 0)
				b:shade({ low = 0.95, high = 1.03, grain = 0.03, under = 0.05 })
				return Shape.felt(b, "Leg")
			end,
		},
		eyes = {
			key = "motheyes",
			make = function()
				return Shape.whites(EYES, hex("2E2338"))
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
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.5), false, Moth.paint(c))
			end,
		},
		nap = {
			key = f .. "nap",
			make = function()
				return Shape.joy(EYES, c.fur:Lerp(c.pale, 0.5), true, Moth.paint(c))
			end,
		},
		brow = {
			key = f .. "brow",
			make = function()
				return Shape.brow(0.15, 0.032, c.dark)
			end,
		},
		bag = {
			key = "bag" .. l[2] .. "moth",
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
Moth.mouths = Shape.mouths(0.17, false, nil, nil, {
	skull = Moth.SKULL,
	at = Moth.rig.mouth,
	tip = Moth.rig.mouthTip,
	high = 0.6,
	proud = 0.02,
})

return Moth
