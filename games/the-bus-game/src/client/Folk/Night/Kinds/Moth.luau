--!strict
--!native
-- A big moth: a ball of cream wool, wings folded round it like a cloak, two feathers for antennae.
local Folk = script.Parent.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Paint = require(Folk.Kit.Paint)
local Carve = require(Folk.Carve)
local hex, v3, cf = Carve.hex, Vector3.new, CFrame.new

local Moth = {}
Moth.kind = "moth"
Moth.voice = "moth"
Moth.wants = { "cold", "thirst", "dark" }
Moth.versions = {
	{
		name = "Moth",
		odds = 1,
		wool = hex("FFE6B8"),
		tip = hex("D59F5C"),
		wing = hex("DB6F87"),
		band = hex("B3A24A"),
		spot = hex("243A6B"),
		coat = hex("7C7A34"),
		button = hex("F3DFB4"),
		limb = hex("5B3A45"),
		bag = hex("4F8A86"),
	},
	{
		name = "Moon moth",
		odds = 12,
		wool = hex("F4F8F2"),
		tip = hex("BFD9D2"),
		wing = hex("A9E3BE"),
		band = hex("6DB7A4"),
		spot = hex("8B5CB8"),
		coat = hex("6E7FA8"),
		button = hex("F6F1D8"),
		limb = hex("4C5878"),
		bag = hex("B79BD6"),
		tails = true,
	},
	{
		name = "Ember moth",
		odds = 60,
		wool = hex("3A2F3D"),
		tip = hex("FF8A3C"),
		wing = hex("2B2230"),
		band = hex("FF7A2E"),
		spot = hex("FFD27A"),
		coat = hex("5A2A2A"),
		button = hex("FFB45A"),
		limb = hex("1E1820"),
		bag = hex("A33B2C"),
		glow = true,
	},
}
local EYE = v3(0.5, 0.6, 0.42)
Moth.rig = {
	hip = 1.3,
	neck = v3(0, 1.72, -0.08),
	shoulder = v3(0.72, 1.38, -0.3),
	armA = 0.72,
	armB = 0.68,
	leg = { x = 0.36, a = 0.68, b = 0.62 },
	sitUp = 0.34,
	sitBack = 0.1,
	eyes = v3(0, 0.62, -0.5),
	eyeX = 0.4,
	lap = v3(0.34, 0.42, -1.1),
	mouth = v3(0, 0.25, -0.78),
	top = 2.3,
	quilt = v3(3.0, 1.35, 1.38),
	speed = 4.6,
	stride = 1.5,
	bounce = 0.16,
	waddle = 0.1,
	dangle = {
		earL = {
			parent = "head",
			at = cf(-0.24, 1.14, -0.2),
			stiff = 60,
			damp = 5,
			gain = 1.2,
			droop = 0.75,
			side = -1,
		},
		earR = { parent = "head", at = cf(0.24, 1.14, -0.2), stiff = 52, damp = 5, gain = 1.2, droop = 0.75, side = 1 },
		wingL = {
			parent = "torso",
			at = cf(-0.12, 1.5, 0.42),
			stiff = 40,
			damp = 6,
			gain = 0.35,
			droop = 0,
			side = -1,
			wing = 1,
		},
		wingR = {
			parent = "torso",
			at = cf(0.12, 1.5, 0.42),
			stiff = 40,
			damp = 6,
			gain = 0.35,
			droop = 0,
			side = 1,
			wing = 1,
		},
	},
}

local function wing(c: any, s: number): MeshPart?
	local b = Mesh.new()
	Carve.sheet(b, 12, 12, Color3.new(1, 1, 1), function(u, v)
		if s < 0 then
			u = 1 - u -- both wings must be seen from the same side
		end
		local a = math.rad(-14 + 122 * u)
		local r = 0.5 + 0.62 * v ^ 0.75
		-- a tip at the back, round towards the front
		local long = 2.45 - 1.25 * u ^ 1.7 - 0.35 * (1 - u) ^ 3
		if c.tails then
			long += 1.0 * math.exp(-((u - 0.16) / 0.09) ^ 2)
		end
		local wave = math.sin(u * 13) * 0.05 * v
		return v3(
			s * math.sin(a) * (r + wave),
			0.12 - long * v + 0.1 * math.sin(u * 3),
			math.cos(a) * (r + wave) * 0.8 - 0.42
		)
	end)
	b:shade({ low = 0.82, high = 1.06, grain = 0.02, under = 0.1 })
	local wool: Color3, band: Color3, base: Color3, spot: Color3 = c.wool, c.band, c.wing, c.spot
	return Carve.wear(
		b:build({ smooth = 80, material = Enum.Material.Fabric, name = "Wing" }),
		Carve.picture(192, function(u, v)
			if s < 0 then
				u = 1 - u
			end
			local wild = Paint.fbm(u * 7, v * 7, 4, 3)
			local col = base:Lerp(wool, math.clamp(0.34 * (1 - v) + wild * 0.22, 0, 1))
			-- bands along the hem
			local e = 1 - v + math.sin(u * 40) * 0.012
			if e < 0.3 then
				col = col:Lerp(band, Paint.smooth(0.3, 0.24, e))
			end
			if e < 0.15 then
				col = col:Lerp(base, Paint.smooth(0.15, 0.13, e))
			end
			if e < 0.06 then
				col = col:Lerp(wool, 0.85)
			end
			-- veins
			local vein = math.abs(((u - 0.5) / (0.25 + v) * 5) % 1 - 0.5)
			if vein > 0.47 and v < 0.72 then
				col = col:Lerp(spot, 0.28)
			end
			-- the eye
			local dx, dy = (u - 0.4) * 1.9, (v - 0.52) * 2
			local d = math.sqrt(dx * dx + dy * dy) + wild * 0.03
			if d < 0.36 then
				col = wool
			end
			if d < 0.3 then
				col = band:Lerp(wool, 0.2)
			end
			if d < 0.23 then
				col = spot
			end
			if d < 0.08 or ((dx + 0.08) ^ 2 + (dy + 0.09) ^ 2) < 0.003 then
				col = wool
			end
			local k = 1 + wild * 0.2 + math.sin(u * 160) * 0.03
			return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
		end)
	)
end

local function feather(c: any, s: number): MeshPart?
	local b = Mesh.new()
	local path = Mesh.curve(
		{ v3(0, -0.1, 0), v3(s * 0.12, 0.5, -0.12), v3(s * 0.42, 0.95, -0.22), v3(s * 0.85, 1.22, -0.24) },
		5
	)
	b:tube(path, function(t)
		return 0.05 - 0.03 * t
	end, 6, c.tip)
	for i = 4, #path - 1 do
		local t = i / #path
		local along = (path[i + 1] - path[i - 1]).Unit
		local long = 0.46 * math.sin(math.min(1, t * 1.05) * math.pi) ^ 0.6
		for side = -1, 1, 2 do
			local out = (along:Cross(Vector3.zAxis) * side + along * 0.7).Unit
			b:tube({ path[i], path[i] + out * long * 0.6, path[i] + out * long + v3(0, -0.04, -0.06) }, function(k)
				return 0.034 - 0.02 * k
			end, 4, c.wool:Lerp(c.tip, 0.35))
		end
	end
	return b:build({ smooth = 50, material = Enum.Material.Fabric, name = "Feather", uv = 1 })
end

function Moth.jobs(c: any): { [string]: () -> MeshPart? }
	return {
		torso = function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.flow(
					Carve.slices({
						{ 1.8, 0.6, 0.6 },
						{ 1.55, 1.3, 1.1 },
						{ 1.1, 1.72, 1.45, -0.02 },
						{ 0.6, 1.95, 1.65, -0.05 },
						{ 0.1, 1.88, 1.6, -0.04 },
						{ -0.2, 1.5, 1.3 },
						{ -0.34, 0.8, 0.7 },
					}),
					3
				),
				24,
				Color3.new(1, 1, 1)
			)
			b:shade({ low = 0.75, high = 1.05, grain = 0.02 })
			return Carve.wear(
				b:build({ smooth = 80, material = Enum.Material.Fabric, name = "Coat" }),
				Carve.cloth({
					base = c.coat,
					buttons = c.button,
					open = true,
					pockets = true,
					thread = c.button,
					ratio = 2.5,
					seed = 2,
				})
			)
		end,
		torso_ruff = function()
			local b = Mesh.new()
			Carve.ruff(b, 1.26, 0.62, 0.5, 26, 0.8, 0.98, c.wool, c.tip)
			Carve.ruff(b, 1.42, 0.58, 0.48, 24, 0.78, 0.86, c.wool, c.tip, 0.5)
			Carve.ruff(b, 1.56, 0.5, 0.42, 22, 0.66, 0.7, c.wool, c.wool:Lerp(c.tip, 0.5))
			Carve.ruff(b, 1.68, 0.4, 0.36, 18, 0.52, 0.5, c.wool, c.wool, 0.5)
			b:shade({ low = 0.8, high = 1.06, grain = 0.03 })
			return b:build({ smooth = 75, material = Enum.Material.Fabric, name = "Ruff", uv = 1.5 })
		end,
		head = function()
			local b = Mesh.new()
			b:blob(v3(1.56, 1.36, 1.36), 3, cf(0, 0.62, 0), c.wool, Mesh.rough(0.03, 4, 2))
			-- hair in rings from the crown down the back
			for ring = 0, 5 do
				local lift = math.rad(80 - ring * 23)
				local n = 9 + ring * 5
				for i = 1, n do
					local a = (i + ring * 0.5) / n * 2 * math.pi
					local d = v3(math.cos(a) * math.cos(lift), math.sin(lift), math.sin(a) * math.cos(lift))
					if d.Z > -0.45 or d.Y > 0.75 then
						local from = v3(d.X * 0.7, 0.62 + d.Y * 0.6, d.Z * 0.62)
						Carve.tuft(b, from, d + v3(0, 0.15, 0.25), 0.44, 0.12, c.wool, c.wool:Lerp(c.tip, 0.55))
					end
				end
			end
			for s = -1, 1, 2 do
				b:blob(
					v3(0.3, 0.2, 0.08),
					2,
					CFrame.lookAt(v3(s * 0.45, 0.24, -0.555), v3(s * 0.8, 0.2, -1.4)),
					c.wing:Lerp(c.wool, 0.35)
				)
			end
			-- a curled tongue
			local curl = {}
			for i = 0, 14 do
				local a = i / 14 * 4.6
				local r = 0.13 - i * 0.0068
				curl[i + 1] = v3(0, 0.29 - math.sin(a) * r, -0.66 - (1 - math.cos(a)) * r * 0.8)
			end
			b:tube(curl, 0.034, 6, c.limb)
			b:shade({ low = 0.84, high = 1.05, grain = 0.02, under = 0.25 })
			return b:build({ smooth = 75, material = Enum.Material.Fabric, name = "Head", uv = 1.5 })
		end,
		eyes = function()
			return Carve.eyes(0.4, EYE, hex(if c.glow then "FFB347" else "20142B"), 0.55)
		end,
		lids = function()
			return Carve.lids(0.4, EYE * 1.1, c.wool:Lerp(c.tip, 0.35), c.limb)
		end,
		earL = function()
			return feather(c, -1)
		end,
		earR = function()
			return feather(c, 1)
		end,
		wingL = function()
			return wing(c, -1)
		end,
		wingR = function()
			return wing(c, 1)
		end,
		armA = function()
			local b = Mesh.new()
			Carve.limb(b, 0.72, 0.2, 0.19, 0.17, c.coat)
			b:shade({ low = 0.85, high = 1 })
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Arm", uv = 1.5 })
		end,
		armB = function()
			local b = Mesh.new()
			Carve.limb(b, 0.5, 0.17, 0.18, 0.2, c.coat)
			Carve.ruff(b, -0.42, 0.1, 0.1, 8, 0.24, 0.8, c.wool, c.tip)
			Carve.mitt(b, -0.5, 0.13, c.limb)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Hand", uv = 1.5 })
		end,
		legA = function()
			local b = Mesh.new()
			Carve.limb(b, 0.68, 0.24, 0.2, 0.17, c.limb)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Leg", uv = 1.5 })
		end,
		legB = function()
			local b = Mesh.new()
			Carve.limb(b, 0.42, 0.17, 0.15, 0.15, c.limb)
			Carve.ruff(b, -0.2, 0.12, 0.12, 9, 0.34, 0.65, c.wool, c.tip)
			b:blob(v3(0.36, 0.26, 0.58), 2, cf(0, -0.52, -0.12), c.limb)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Foot", uv = 1.5 })
		end,
		bag = function() -- a round knitted bag, a few holes eaten into it
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.flow(
					Carve.slices({
						{ 0.38, 0.5, 0.3 },
						{ 0.2, 0.75, 0.46 },
						{ -0.1, 0.9, 0.56 },
						{ -0.35, 0.7, 0.46 },
						{ -0.44, 0.2, 0.2 },
					}),
					3
				),
				16,
				Color3.new(1, 1, 1)
			)
			local grip = {}
			for i = 0, 8 do
				local a = i / 8 * math.pi
				grip[i + 1] = v3(math.cos(a) * 0.23, 0.36 + math.sin(a) * 0.3, 0)
			end
			b:tube(grip, 0.04, 6, c.bag)
			return Carve.wear(
				b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Bag" }),
				Carve.cloth({ base = c.bag, second = c.wool, pattern = "knit", scale = 6, ratio = 2.4, size = 128 })
			)
		end,
	}
end

return Moth
