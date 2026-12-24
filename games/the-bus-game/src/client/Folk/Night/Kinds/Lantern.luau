--!strict
--!native
-- Somebody with a lantern for a head. The flame inside has the face: it looks around, flickers when cold, sinks in sleep.
local Folk = script.Parent.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local hex, v2, v3, cf = Carve.hex, Vector2.new, Vector3.new, CFrame.new

local Lantern = {}
Lantern.kind = "lantern"
Lantern.voice = "lantern"
Lantern.wants = { "cold", "thirst", "dark" }
Lantern.versions = {
	{
		name = "Lantern",
		odds = 1,
		iron = hex("4A556E"),
		brass = hex("D9A348"),
		core = hex("FFF0B8"),
		flame = hex("FF9A2E"),
		glass = hex("FFE2A8"),
		light = hex("FFB45E"),
		coat = hex("2F5C8F"),
		second = hex("254A78"),
		thread = hex("BFD9F2"),
		scarf = hex("C9503C"),
		scarf2 = hex("F4E3C0"),
		mitt = hex("C9503C"),
		boot = hex("5A3524"),
	},
	{
		name = "Firefly jar",
		odds = 12,
		iron = hex("6E7F6A"),
		brass = hex("C9C39A"),
		core = hex("C2BC72"),
		flame = hex("A3B84E"),
		glass = hex("DDF5E0"),
		light = hex("C6F06A"),
		coat = hex("4E7A4A"),
		second = hex("3C6440"),
		thread = hex("E6F2C6"),
		scarf = hex("E8B94A"),
		scarf2 = hex("6B4A2C"),
		mitt = hex("E8B94A"),
		boot = hex("4A3A2A"),
		jar = true,
	},
	{
		name = "Moon lamp",
		odds = 60,
		iron = hex("DfE6F5"),
		brass = hex("A9B9E6"),
		core = hex("B2BDE0"),
		flame = hex("8093CE"),
		glass = hex("CFE0FF"),
		light = hex("BFD6FF"),
		coat = hex("3B3470"),
		second = hex("F2E6A8"),
		thread = hex("F2E6A8"),
		scarf = hex("8FA9E8"),
		scarf2 = hex("F6F4FF"),
		mitt = hex("8FA9E8"),
		boot = hex("2A2450"),
		moon = true,
	},
}
Lantern.rig = {
	hip = 1.85,
	neck = v3(0, 1.98, 0),
	shoulder = v3(0.58, 1.66, -0.02),
	armA = 0.88,
	armB = 0.86,
	leg = { x = 0.27, a = 1.0, b = 0.85 },
	sitUp = 0.3,
	sitBack = 0.3,
	eyes = v3(0, 0.62, -0.2),
	eyeX = 0.15,
	flame = true,
	swap = true,
	lap = v3(0.32, 0.48, -1.1),
	mouth = v3(0, 0.45, -0.75),
	top = 2.5,
	speed = 5,
	stride = 2.1,
	bounce = 0.12,
	waddle = 0.05,
	dangle = {
		ring = { parent = "head", at = cf(0, 1.86, 0), stiff = 34, damp = 2.2, gain = 2.2, droop = 0, side = 0 },
		flame = { parent = "head", at = cf(0, 0.3, 0), stiff = 50, damp = 4, gain = 1.5, droop = 0, side = 0 },
		tail = { parent = "torso", at = cf(0.24, 1.72, -0.4), stiff = 30, damp = 4, gain = 1.2, droop = 0, side = 1 },
	},
}

function Lantern.jobs(c: any): { [string]: () -> MeshPart? }
	local sides = if c.jar or c.moon then 20 else 6
	local out: { [string]: () -> MeshPart? }
	out = {
		torso = function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.flow(
					Carve.slices({
						{ 2.02, 0.7, 0.66 },
						{ 1.88, 0.86, 0.76 },
						{ 1.74, 1.16, 0.84 },
						{ 1.4, 1.24, 0.94, 0, 2.4 },
						{ 0.8, 1.1, 0.96, 0, 2.3 },
						{ 0.2, 1.3, 1.16, 0, 2.2 },
						{ -0.42, 1.74, 1.5, 0, 2.2 },
						{ -0.48, 1.5, 1.3 },
						{ -0.2, 0.8, 0.7 },
					}),
					3
				),
				24,
				Color3.new(1, 1, 1)
			)
			b:shade({ low = 0.78, high = 1.05, grain = 0.02 })
			return Carve.wear(
				b:build({ smooth = 65, material = Enum.Material.Fabric, name = "Overcoat" }),
				Carve.cloth({
					base = c.coat,
					second = c.second,
					pattern = if c.moon then "stars" elseif c.jar then "plaid" else "tweed",
					scale = if c.moon then 6 else 8,
					buttons = c.brass,
					thread = c.thread,
					open = true,
					pockets = true,
					patch = if c.moon then nil else c.scarf,
					ratio = 1.6,
					seed = 11,
				})
			)
		end,
		torso_scarf = function()
			local b = Mesh.new()
			for k = 0, 1 do
				for seg = 0, 9 do
					local ring = {}
					for i = 0, 3 do
						local a = (seg + i / 3) / 10 * 2 * math.pi
						ring[i + 1] = v3(
							math.cos(a) * (0.47 - k * 0.05),
							1.78 + k * 0.18 + math.sin(a * 2 + k) * 0.04,
							math.sin(a) * (0.44 - k * 0.05)
						)
					end
					b:tube(ring, 0.14, 8, if seg % 2 == 0 then c.scarf else c.scarf2)
				end
			end
			b:shade({ low = 0.75, high = 1.08, grain = 0.04 })
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Scarf", uv = 1 })
		end,
		tail = function()
			local b = Mesh.new()
			Carve.sheet(b, 4, 12, Color3.new(1, 1, 1), function(u, v)
				return v3((u - 0.5) * 0.4 + v * 0.1, 0.05 - v * 1.35, -0.1 - math.sin(v * 3) * 0.12)
			end)
			return Carve.wear(
				b:build({ smooth = 80, material = Enum.Material.Fabric, name = "ScarfEnd" }),
				Carve.cloth({
					base = c.scarf,
					second = c.scarf2,
					pattern = "bands",
					scale = 4,
					ratio = 0.35,
					folds = 2,
					size = 96,
				})
			)
		end,
		head = function()
			local b = Mesh.new()
			if c.jar then
				b:lathe({ v2(0.3, -0.02), v2(0.5, 0.02), v2(0.56, 0.1), v2(0.5, 0.17) }, 20, nil, c.iron)
				b:lathe(
					{ v2(0.46, 1.36), v2(0.52, 1.4), v2(0.52, 1.62), v2(0.46, 1.68), v2(0.1, 1.76) },
					20,
					nil,
					c.brass
				)
				for i = 1, 10 do -- cloth over the lid, tied
					local a = i / 10 * 2 * math.pi
					Carve.tuft(
						b,
						v3(math.cos(a) * 0.46, 1.5, math.sin(a) * 0.46),
						v3(math.cos(a), -0.4, math.sin(a)),
						0.34,
						0.16,
						c.scarf,
						c.scarf2
					)
				end
			else
				b:lathe(
					{ v2(0.24, -0.04), v2(0.62, 0.0), v2(0.7, 0.08), v2(0.7, 0.16), v2(0.52, 0.24), v2(0.3, 0.27) },
					20,
					nil,
					c.iron
				)
				if not c.moon then
					for i = 0, 5 do
						local a = (i + 0.5) / 6 * 2 * math.pi
						b:tube({
							v3(math.cos(a) * 0.55, 0.18, math.sin(a) * 0.55),
							v3(math.cos(a) * 0.63, 1.24, math.sin(a) * 0.63),
						}, 0.045, 6, c.iron)
					end
				end
				b:lathe({
					v2(0.62, 1.18),
					v2(0.86, 1.2),
					v2(0.88, 1.27),
					v2(0.62, 1.46),
					v2(0.36, 1.6),
					v2(0.3, 1.64),
				}, sides, nil, c.iron)
				b:lathe(
					{ v2(0.24, 1.62), v2(0.24, 1.76), v2(0.32, 1.78), v2(0.3, 1.84), v2(0.08, 1.9) },
					14,
					nil,
					c.brass
				)
				local rim = {}
				for i = 0, 24 do
					local a = i / 24 * 2 * math.pi
					rim[i + 1] = v3(math.cos(a) * 0.69, 0.12, math.sin(a) * 0.69)
				end
				b:tube(rim, 0.05, 6, c.brass)
			end
			b:shade({ low = 0.8, high = 1.15, grain = 0.1, under = 0.3 })
			return b:build({ smooth = 32, name = "LampIron", uv = 2, reflectance = 0.05 })
		end,
		head_glass = function()
			local b = Mesh.new()
			if c.moon then
				b:blob(v3(1.5, 1.36, 1.5), 3, cf(0, 0.72, 0), Color3.new(1, 1, 1))
			elseif c.jar then
				b:lathe({
					v2(0.4, 0.12),
					v2(0.6, 0.18),
					v2(0.68, 0.34),
					v2(0.68, 1.02),
					v2(0.6, 1.24),
					v2(0.46, 1.34),
					v2(0.46, 1.42),
				}, 20)
			else
				b:lathe({ v2(0.52, 0.22), v2(0.6, 1.2) }, 6)
			end
			local p = b:build({
				smooth = if sides == 6 then 5 else 60,
				material = Enum.Material.Glass,
				name = "Pane",
				color = c.glass,
				reflectance = 0.06,
			})
			if p then
				p.Transparency = if c.moon then 0.42 else 0.76
				p.CastShadow = false
			end
			return p
		end,
		ring = function()
			local b = Mesh.new()
			local ring = {}
			for i = 0, 20 do
				local a = i / 20 * 2 * math.pi
				ring[i + 1] = v3(math.cos(a) * 0.27, (if c.jar then 0.1 else 0.27) + math.sin(a) * 0.27, 0)
			end
			b:tube(ring, 0.045, 7, c.brass)
			return b:build({ smooth = 60, material = Enum.Material.Metal, name = "Ring" })
		end,
		flame = function()
			local b = Mesh.new()
			if c.jar then
				-- a ball of fireflies, one big one in the middle
				b:blob(v3(0.62, 0.6, 0.56), 3, cf(0, 0.36, 0), c.core)
				for i = 1, 11 do
					local a = i * 2.4
					local r = 0.36 + (i % 3) * 0.07
					b:blob(
						Vector3.one * (0.06 + (i % 4) * 0.018),
						1,
						cf(math.cos(a) * r, 0.02 + i * 0.085, math.sin(a) * r),
						c.flame
					)
				end
			else
				local list: { Carve.Slice } = {}
				for i = 0, 14 do
					local t = i / 14
					local r = 0.35 * math.sin(math.pi * math.min(1, (1 - t) ^ 0.72)) ^ 0.75
					local slice: Carve.Slice = {
						y = 0.92 - t * 0.98,
						w = math.max(0.02, r * 2),
						d = math.max(0.02, r * 1.9),
						x = 0.11 * math.sin((1 - t) * 5) * (1 - t),
						c = c.core:Lerp(c.flame, math.clamp(1.25 - t * 1.7, 0, 1) + (if t > 0.86 then 0.5 else 0)),
					}
					list[i + 1] = slice
				end
				Carve.skin(b, list, 16, c.core)
				for i = 1, #b.p do
					b.u[i] = nil :: any
				end
			end
			local p = b:build({
				smooth = 70,
				material = Enum.Material.Neon,
				name = "Flame",
				color = Color3.new(0.78, 0.74, 0.7),
			})
			if p then
				p.CastShadow = false
			end
			return p
		end,
		eyes = function()
			local b = Mesh.new()
			for s = -1, 1, 2 do
				b:blob(v3(0.13, 0.19, 0.07), 2, cf(s * 0.14, 0.0, -0.17), Carve.INK)
			end
			Carve.smile(b, cf(0, -0.15, -0.2), 0.16, 0.05, 0.02, Carve.INK)
			local p = b:build({ smooth = 60, name = "FlameFace" })
			if p then
				p.CastShadow = false
			end
			return p
		end,
		lids = function()
			local b = Mesh.new()
			for s = -1, 1, 2 do
				Carve.smile(b, cf(s * 0.14, 0.0, -0.2), 0.17, 0.06, 0.022, Carve.INK)
			end
			Carve.smile(b, cf(0, -0.16, -0.2), 0.1, 0.03, 0.018, Carve.INK)
			local p = b:build({ smooth = 60, name = "FlameFaceShut" })
			if p then
				p.CastShadow = false
			end
			return p
		end,
		armA = function()
			local b = Mesh.new()
			Carve.limb(b, 0.88, 0.21, 0.19, 0.18, c.coat)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Arm", uv = 1.5 })
		end,
		armB = function()
			local b = Mesh.new()
			Carve.limb(b, 0.66, 0.18, 0.2, 0.23, c.coat)
			b:lathe(
				{ v2(0.24, -0.74), v2(0.26, -0.7), v2(0.26, -0.56), v2(0.24, -0.52) },
				12,
				nil,
				c.second:Lerp(c.thread, 0.25)
			)
			Carve.mitt(b, -0.68, 0.15, c.mitt)
			return b:build({ smooth = 60, material = Enum.Material.Fabric, name = "Hand", uv = 1.5 })
		end,
		legA = function()
			local b = Mesh.new()
			Carve.limb(b, 1.0, 0.24, 0.2, 0.18, hex("3A3646"))
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Leg", uv = 1.5 })
		end,
		legB = function()
			local b = Mesh.new()
			Carve.limb(b, 0.5, 0.18, 0.17, 0.17, hex("3A3646"))
			Carve.limb(b, 0.7, 0.05, 0.22, 0.22, c.boot, cf(0, -0.08, 0))
			b:blob(v3(0.42, 0.34, 0.76), 3, cf(0, -0.72, -0.16), c.boot)
			b:lathe({ v2(0.25, -0.44), v2(0.27, -0.4), v2(0.25, -0.33) }, 12, nil, c.brass)
			return b:build({ smooth = 60, material = Enum.Material.Leather, name = "Boot", uv = 2 })
		end,
		bag = function() -- an oil can
			local b = Mesh.new()
			b:lathe({
				v2(0.3, -0.42),
				v2(0.42, -0.4),
				v2(0.42, -0.02),
				v2(0.36, 0.08),
				v2(0.15, 0.24),
				v2(0.12, 0.4),
				v2(0.17, 0.42),
				v2(0.05, 0.47),
			}, 18, nil, c.brass)
			b:tube(Mesh.curve({ v3(0.36, -0.15, 0), v3(0.62, 0.05, 0), v3(0.74, 0.42, 0) }, 4), function(t)
				return 0.075 - 0.04 * t
			end, 7, c.brass)
			b:tube(
				Mesh.curve({ v3(-0.38, -0.22, 0), v3(-0.66, -0.05, 0), v3(-0.6, 0.3, 0), v3(-0.16, 0.36, 0) }, 4),
				0.045,
				6,
				c.brass:Lerp(c.iron, 0.5)
			)
			b:lathe({ v2(0.425, -0.3), v2(0.44, -0.27), v2(0.44, -0.14), v2(0.425, -0.11) }, 18, nil, c.scarf)
			b:shade({ low = 0.7, high = 1.15, grain = 0.05 })
			return b:build({ smooth = 40, material = Enum.Material.Metal, name = "OilCan", reflectance = 0.05 })
		end,
	}
	return out
end

return Lantern
