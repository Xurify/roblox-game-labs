--!strict
--!native
-- A snowman on holiday: straw hat, swim ring, flip-flops. He never asks for a blanket.
local Folk = script.Parent.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Paint = require(Folk.Kit.Paint)
local Carve = require(Folk.Carve)
local hex, v2, v3, cf = Carve.hex, Vector2.new, Vector3.new, CFrame.new

local Snowman = {}
Snowman.kind = "snowman"
Snowman.voice = "snowman"
Snowman.wants = { "thirst", "dark" }
Snowman.versions = {
	{
		name = "Snowman",
		odds = 1,
		snow = hex("E3ECF8"),
		low = hex("8FB2E2"),
		ring = hex("F0705A"),
		ring2 = hex("FFF6E8"),
		straw = hex("E8C26C"),
		ribbon = hex("F0705A"),
		nose = hex("F28A2E"),
		coal = hex("23202E"),
		mitt = hex("2E9C9A"),
		twig = hex("6B4630"),
		bag = hex("3E8FC4"),
	},
	{
		name = "Ice man",
		odds = 12,
		snow = hex("BFE8FF"),
		low = hex("6FB4E6"),
		ring = hex("F2C230"),
		ring2 = hex("FFFBEA"),
		straw = hex("F3E3B4"),
		ribbon = hex("2D6FB0"),
		nose = hex("F28A2E"),
		coal = hex("1E2A48"),
		mitt = hex("F2C230"),
		twig = hex("5A6C86"),
		bag = hex("F0705A"),
		ice = true,
	},
	{
		name = "Ice cream man",
		odds = 60,
		snow = hex("FFF1CF"),
		low = hex("F3C98A"),
		scoop = hex("F79BB4"),
		ring = hex("7ACBB4"),
		ring2 = hex("FFF6E8"),
		straw = hex("DE9E50"),
		ribbon = hex("8A4B2C"),
		nose = hex("D92F45"),
		coal = hex("5A2E22"),
		mitt = hex("7ACBB4"),
		twig = hex("B9763A"),
		bag = hex("F79BB4"),
		cone = true,
	},
}
local EYE = v3(0.26, 0.32, 0.2)
Snowman.rig = {
	hip = 0.72,
	neck = v3(0, 1.72, -0.02),
	shoulder = v3(0.88, 1.28, -0.12),
	armA = 0.72,
	armB = 0.72,
	leg = { x = 0.42, z = -0.42, a = 0.42, b = 0.42 },
	sitUp = 0.12,
	sitBack = 0.05,
	eyes = v3(0, 0.72, -0.56),
	eyeX = 0.25,
	lap = v3(0.42, 1.0, -1.22),
	bagLap = cf(0, 0.72, -1.42),
	mouth = v3(0, 0.42, -0.82),
	top = 2.25,
	quilt = v3(3.3, 1.35, 1.75),
	carry = true,
	speed = 3.8,
	stride = 1.0,
	bounce = 0.1,
	waddle = 0.2,
	dangle = {
		hat = { parent = "head", at = cf(0, 1.12, 0.06), stiff = 60, damp = 6, gain = 0.7, droop = 0.2, side = 0 },
	},
}

function Snowman.jobs(c: any): { [string]: () -> MeshPart? }
	local mat = if c.ice then Enum.Material.Ice elseif c.cone then Enum.Material.Sand else Enum.Material.Snow
	local function ball(b: Mesh.Builder)
		b:paint(function(p, col)
			local k = math.noise(p.X * 2.2, p.Y * 2.2, p.Z * 2.2)
			return col:Lerp(c.low, math.clamp(0.42 - p.Y * 0.3 + k * 0.35, 0, 0.8))
		end)
	end
	return {
		torso = function()
			local b = Mesh.new()
			b:blob(v3(2.14, 1.92, 2.0), 3, cf(0, 0.84, 0), c.snow, Mesh.rough(0.025, 2.2, 5))
			ball(b)
			for i = 0, 2 do -- coal buttons
				local y = 1.62 - i * 0.12 - (if i > 0 then 0.52 else 0)
				b:blob(
					v3(0.19, 0.19, 0.12),
					1,
					cf(0, y, -0.985 * math.sqrt(math.max(0.05, 1 - ((y - 0.84) / 0.96) ^ 2))),
					c.coal
				)
			end
			b:shade({ low = 0.88, high = 1.04, grain = 0.03, under = 0.25 })
			local p = b:build({
				smooth = 80,
				material = mat,
				name = "SnowBall",
				uv = 5,
				reflectance = if c.ice then 0.08 else 0,
			})
			if p and c.ice then
				p.Transparency = 0.3
			end
			return p
		end,
		torso_ring = function()
			local b = Mesh.new()
			for seg = 0, 9 do
				local path = {}
				for i = 0, 4 do
					local a = (seg + i / 4) / 10 * 2 * math.pi
					path[i + 1] = v3(math.cos(a) * 1.04, 1.18 + math.sin(a) * 0.05, math.sin(a) * 0.99)
				end
				b:tube(path, 0.27, 12, if seg % 2 == 0 then c.ring else c.ring2)
			end
			b:lathe(
				{ v2(0.07, 0), v2(0.07, 0.1), v2(0.1, 0.11), v2(0.1, 0.17), v2(0.02, 0.18) },
				8,
				cf(0.6, 1.42, -0.82) * CFrame.Angles(-0.4, 0, 0),
				c.ring
			)
			b:shade({ low = 0.86, high = 1.06, grain = 0, under = 0.2 })
			return b:build({ smooth = 70, name = "SwimRing", reflectance = 0.07 })
		end,
		torso_inside = function(): MeshPart?
			if not c.ice then
				return nil
			end
			-- a small fish frozen in
			local b = Mesh.new()
			b:blob(v3(0.72, 0.4, 0.2), 2, cf(0, 0.62, -0.32), hex("F28A2E"))
			b:extrude(
				{ v2(0.3, 0), v2(0.62, 0.24), v2(0.54, 0), v2(0.62, -0.24) },
				0.08,
				0.02,
				cf(0, 0.62, -0.32),
				hex("F2B23E")
			)
			for s = -1, 1, 2 do
				b:blob(v3(0.07, 0.08, 0.05), 1, cf(-0.22, 0.68, -0.32 + s * 0.09), Carve.INK)
			end
			return b:build({ smooth = 60, name = "Fish" })
		end,
		head = function()
			local b = Mesh.new()
			local col: Color3 = c.scoop or c.snow
			b:blob(v3(1.5, 1.36, 1.42), 3, cf(0, 0.6, 0), col, Mesh.rough(0.03, 2.6, 9))
			if c.cone then
				for i = 1, 26 do -- sprinkles
					local a, h = i * 2.4, 0.45 + (i * 0.37) % 0.75
					local r = math.sqrt(math.max(0, 1 - ((h - 0.6) / 0.68) ^ 2))
					local p = v3(math.cos(a) * r * 0.75, h, math.sin(a) * r * 0.71)
					if p.Z > -0.45 or h > 1 then
						b:box(
							v3(0.05, 0.14, 0.05),
							0.02,
							CFrame.lookAt(p, v3(0, 0.6, 0)) * CFrame.Angles(0, 0, i),
							({ hex("7ACBB4"), hex("FFF0B0"), hex("F2C230"), hex("8A5BC4") })[i % 4 + 1]
						)
					end
				end
				b:blob(v3(1.62, 0.3, 1.54), 3, cf(0, 0.1, 0), col, Mesh.rough(0.12, 5, 3))
			else
				ball(b)
			end
			if c.cone then
				b:blob(Vector3.one * 0.3, 2, cf(0, 0.52, -0.76), c.nose)
				b:tube(
					Mesh.curve({ v3(0, 0.62, -0.82), v3(0.06, 0.8, -0.95), v3(0.2, 0.88, -0.98) }, 3),
					0.016,
					5,
					hex("4F7A3A")
				)
			else
				local nose = {}
				for i = 0, 6 do
					nose[i + 1] = v3(math.sin(i * 0.5) * 0.05, 0.54 + math.sin(i * 0.4) * 0.04, -0.62 - i * 0.12)
				end
				b:tube(nose, function(t)
					return 0.13 * (1 - t) ^ 0.8 + 0.02
				end, 9, c.nose)
			end
			for i = -3, 3 do -- a smile of coal
				local x = i * 0.095
				b:blob(v3(0.085, 0.085, 0.06), 1, cf(x, 0.27 + x * x * 0.9, -0.625 + x * x * 0.5), c.coal)
			end
			for s = -1, 1, 2 do
				b:blob(
					v3(0.24, 0.17, 0.06),
					2,
					CFrame.lookAt(v3(s * 0.45, 0.42, -0.55), v3(s * 0.9, 0.38, -1.2)),
					hex("F5A6B0")
				)
			end
			b:shade({ low = 0.9, high = 1.03, grain = 0.02, under = 0.25 })
			return b:build({
				smooth = 80,
				material = if c.ice then Enum.Material.Ice else mat,
				name = "SnowHead",
				uv = 5,
				reflectance = if c.ice then 0.08 else 0,
			})
		end,
		hat = function()
			local b = Mesh.new()
			if c.cone then
				b:lathe(
					{ v2(0.76, -0.16), v2(0.8, -0.1), v2(0.76, 0), v2(0.4, 0.75), v2(0.06, 1.42), v2(0.0005, 1.46) },
					22,
					nil,
					c.straw
				)
				for k = 0, 9 do -- waffle
					for dir = -1, 1, 2 do
						local line = {}
						for i = 0, 8 do
							local t = i / 8
							local a = k / 10 * 2 * math.pi + dir * t * 1.5
							local r = 0.77 * (1 - t) + 0.05
							line[i + 1] = v3(math.cos(a) * r, 0.0 + t * 1.4, math.sin(a) * r)
						end
						b:tube(line, 0.022, 4, c.straw:Lerp(c.ribbon, 0.5))
					end
				end
			else
				local rows = {}
				for i, p in
					{
						{ 0.5, 0.02 },
						{ 0.64, 0.02 },
						{ 1.0, -0.06 },
						{ 1.32, -0.02 },
						{ 1.36, 0.02 },
						{ 1.32, 0.05 },
						{ 1.0, 0.02 },
						{ 0.66, 0.1 },
						{ 0.62, 0.3 },
						{ 0.56, 0.5 },
						{ 0.36, 0.6 },
						{ 0.02, 0.62 },
					}
				do
					local ring = {}
					for k = 1, 32 do
						local a = -k / 32 * 2 * math.pi
						local wave = if p[1] > 0.9 then math.sin(a * 3 + 1) * 0.07 * (p[1] - 0.6) else 0
						ring[k] = v3(math.cos(a) * p[1], p[2] + wave, math.sin(a) * p[1])
					end
					rows[i] = ring
				end
				b:loft(rows, c.straw)
				b:paint(function(p, col)
					local r = math.sqrt(p.X * p.X + p.Z * p.Z)
					return col:Lerp(hex("B98638"), (math.sin(r * 46 + p.Y * 40) * 0.5 + 0.5) * 0.3)
				end)
				b:lathe({ v2(0.655, 0.1), v2(0.68, 0.12), v2(0.66, 0.28), v2(0.63, 0.3) }, 28, nil, c.ribbon)
				-- the ends of the ribbon hang over the brim at the back
				for s = -1, 1, 2 do
					Carve.sheet(b, 2, 6, c.ribbon, function(u, v)
						return v3(
							s * (0.06 + v * 0.16) + (u - 0.5) * 0.18,
							0.2 - v * 0.12 - v ^ 3 * 0.55,
							0.66 + math.sin(v * 1.5) * 0.76
						)
					end)
				end
				for i in b.p do
					b.u[i] = nil :: any
				end
			end
			b:shade({ low = 0.78, high = 1.06, grain = 0.03, under = 0.3 })
			return b:build({ smooth = 45, material = Enum.Material.Fabric, name = "Hat", uv = 1 })
		end,
		eyes = function()
			return Carve.eyes(0.25, EYE, c.coal, 0.25)
		end,
		lids = function()
			return Carve.lids(0.25, EYE * 1.15, (c.scoop or c.snow):Lerp(c.low, 0.25), c.coal)
		end,
		armA = function()
			local b = Mesh.new()
			b:tube(Mesh.curve({ v3(0, 0.12, 0), v3(0.03, -0.35, 0.03), v3(0, -0.74, 0) }, 3), 0.075, 7, c.twig)
			b:tube({ v3(0.01, -0.4, 0.02), v3(0.16, -0.56, 0.12) }, 0.035, 5, c.twig)
			return b:build({ smooth = 50, material = Enum.Material.Wood, name = "Twig" })
		end,
		armB = function()
			local b = Mesh.new()
			b:tube(Mesh.curve({ v3(0, 0.03, 0), v3(-0.02, -0.3, -0.02), v3(0, -0.56, 0) }, 3), 0.065, 7, c.twig)
			b:lathe({ v2(0.1, -0.64), v2(0.17, -0.6), v2(0.18, -0.46), v2(0.13, -0.42) }, 10, nil, c.ring2)
			Carve.mitt(b, -0.58, 0.16, c.mitt)
			return b:build({ smooth = 60, material = Enum.Material.Fabric, name = "Mitten", uv = 1 })
		end,
		legA = function()
			local b = Mesh.new()
			b:blob(v3(0.42, 0.6, 0.42), 2, cf(0, -0.2, 0), c.snow:Lerp(c.low, 0.3))
			return b:build({ smooth = 80, material = mat, name = "SnowLeg", uv = 5 })
		end,
		legB = function()
			local b = Mesh.new()
			b:blob(v3(0.36, 0.5, 0.36), 2, cf(0, -0.12, 0), c.snow:Lerp(c.low, 0.35))
			b:blob(v3(0.5, 0.26, 0.72), 2, cf(0, -0.29, -0.12), c.snow)
			-- flip-flops
			b:blob(v3(0.6, 0.1, 0.92), 2, cf(0, -0.385, -0.14), c.ring)
			for s = -1, 1, 2 do
				b:tube(
					Mesh.curve({ v3(0, -0.2, -0.44), v3(s * 0.13, -0.14, -0.26), v3(s * 0.27, -0.33, -0.05) }, 3),
					0.032,
					5,
					c.mitt
				)
			end
			return b:build({ smooth = 60, name = "FlipFlop" })
		end,
		bag = function() -- a cool box
			local b = Mesh.new()
			b:box(v3(1.0, 0.56, 0.6), 0.1, cf(0, -0.1, 0), c.bag)
			b:box(v3(1.08, 0.2, 0.68), 0.08, cf(0, 0.24, 0), c.ring2)
			b:tube(
				Mesh.curve({ v3(-0.5, 0.14, 0), v3(-0.44, 0.52, 0), v3(0.44, 0.52, 0), v3(0.5, 0.14, 0) }, 4),
				0.045,
				6,
				c.ring2
			)
			for s = -1, 1, 2 do -- a snowflake on both sides
				for k = 0, 2 do
					local a = k * math.pi / 3
					local d = v3(math.cos(a) * 0.19, math.sin(a) * 0.19, 0)
					b:tube({ v3(0, -0.12, s * 0.305) - d, v3(0, -0.12, s * 0.305) + d }, 0.025, 5, c.ring2)
				end
			end
			b:shade({ low = 0.82, high = 1.05, grain = 0.02 })
			return b:build({ smooth = 40, name = "CoolBox", reflectance = 0.04 })
		end,
	}
end
Snowman.paint = Paint

return Snowman
