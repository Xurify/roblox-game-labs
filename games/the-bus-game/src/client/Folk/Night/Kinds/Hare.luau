--!strict
--!native
-- A tall hare in a yellow raincoat, one ear bent, always with a suitcase.
local Folk = script.Parent.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Paint = require(Folk.Kit.Paint)
local Carve = require(Folk.Carve)
local hex, v3, cf = Carve.hex, Vector3.new, CFrame.new

local Hare = {}
Hare.kind = "hare"
Hare.voice = "hare"
Hare.wants = { "cold", "thirst", "dark" }
Hare.versions = {
	{
		name = "Hare",
		odds = 1,
		fur = hex("B58A63"),
		pale = hex("F1DFC3"),
		inner = hex("E79C93"),
		coat = hex("EDB233"),
		thread = hex("FFF0BE"),
		scarf = hex("2E8C8A"),
		scarf2 = hex("F1E7CC"),
		bag = hex("9A5230"),
		legs = hex("3F4C74"),
	},
	{
		name = "Snow hare",
		odds = 12,
		fur = hex("E9EEF6"),
		pale = hex("FFFFFF"),
		inner = hex("F2B8C6"),
		coat = hex("5B9BD0"),
		thread = hex("E8F6FF"),
		scarf = hex("D9474F"),
		scarf2 = hex("FFF6EA"),
		bag = hex("5F7F97"),
		legs = hex("3B4660"),
	},
	{
		name = "Star hare",
		odds = 60,
		fur = hex("2C3570"),
		pale = hex("8FA1E8"),
		inner = hex("F0C66A"),
		coat = hex("1B2150"),
		thread = hex("F7D983"),
		scarf = hex("F0C04E"),
		scarf2 = hex("FFF0C2"),
		bag = hex("7A4FA0"),
		legs = hex("161A3C"),
		stars = true,
	},
}
local EYE = v3(0.34, 0.42, 0.24)
Hare.rig = {
	hip = 1.55,
	neck = v3(0, 1.62, -0.08),
	shoulder = v3(0.56, 1.32, -0.12),
	armA = 0.78,
	armB = 0.74,
	leg = { x = 0.33, a = 0.82, b = 0.73 },
	sitUp = 0.32,
	sitBack = 0.25,
	eyes = v3(0, 0.74, -0.46),
	eyeX = 0.36,
	lap = v3(0.34, 0.5, -1.05),
	mouth = v3(0, 0.36, -0.86),
	top = 3.0,
	speed = 5.6,
	stride = 1.9,
	bounce = 0.26,
	waddle = 0.05,
	dangle = {
		earL = {
			parent = "head",
			at = cf(-0.27, 1.14, 0.06),
			stiff = 46,
			damp = 5,
			gain = 1.6,
			droop = 1.15,
			side = -1,
		},
		earR = {
			parent = "head",
			at = cf(0.27, 1.14, 0.06),
			stiff = 40,
			damp = 4.4,
			gain = 1.7,
			droop = 1.15,
			side = 1,
		},
		tail = { parent = "torso", at = cf(-0.3, 1.5, 0.42), stiff = 30, damp = 4, gain = 1.4, droop = 0, side = -1 },
	},
}

local function ear(c: any, s: number, bent: boolean): MeshPart?
	local b = Mesh.new()
	local spine = if bent
		then {
			v3(0, -0.12, 0),
			v3(s * 0.12, 0.6, 0.04),
			v3(s * 0.22, 1.12, 0.02),
			v3(s * 0.52, 1.22, -0.12),
			v3(s * 0.8, 0.84, -0.26),
		}
		else {
			v3(0, -0.12, 0),
			v3(s * 0.08, 0.6, 0.06),
			v3(s * 0.16, 1.2, 0.1),
			v3(s * 0.2, 1.72, 0.08),
			v3(s * 0.2, 2.08, 0),
		}
	local path = Mesh.curve(spine, 5)
	local rows, inside = {}, {}
	for i, p in path do
		local t = (i - 1) / (#path - 1)
		local w = 0.62 * math.sin(math.pi * (0.16 + 0.8 * t)) ^ 0.8 * (if t > 0.96 then 0.55 else 1)
		local d = (path[math.min(i + 1, #path)] - path[math.max(i - 1, 1)]).Unit
		local at = CFrame.lookAt(p, p + d, v3(0, 0, 1))
		rows[i] = Mesh.ring(at, w, 0.2, 10)
		if i > 2 and i < #path - 1 then
			table.insert(inside, Mesh.ring(at * cf(0, -0.075, 0), w * 0.62, 0.1, 8))
		end
	end
	b:loft(rows, c.fur)
	b:loft(inside, c.inner)
	b:shade({ low = 0.95, high = 1.02, grain = 0.05, under = 0.1 })
	return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Ear", uv = 1.5 })
end

function Hare.jobs(c: any): { [string]: () -> MeshPart? }
	local coat: Carve.Cloth = {
		base = c.coat,
		second = c.thread,
		pattern = if c.stars then "stars" else "plain",
		scale = 7,
		buttons = c.scarf,
		thread = c.thread,
		open = true,
		pockets = true,
		patch = c.scarf,
		ratio = 2.4,
		seed = 6,
	}
	return {
		torso = function()
			local b = Mesh.new()
			Carve.skin(
				b,
				Carve.flow(
					Carve.slices({
						{ 1.68, 0.5, 0.5 },
						{ 1.5, 1.0, 0.86 },
						{ 1.15, 1.26, 1.06 },
						{ 0.6, 1.44, 1.24 },
						{ 0.0, 1.74, 1.5 },
						{ -0.36, 1.98, 1.72 },
						{ -0.4, 1.7, 1.45 },
						{ -0.2, 0.9, 0.8 },
					}),
					3
				),
				24,
				Color3.new(1, 1, 1)
			)
			b:shade({ low = 0.8, high = 1.05, grain = 0.02 })
			return Carve.wear(
				b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Raincoat" }),
				Carve.cloth(coat)
			)
		end,
		torso_scarf = function()
			local b = Mesh.new()
			for k = 0, 1 do
				local ring = {}
				for i = 0, 17 do
					local a = i / 16 * 2 * math.pi
					ring[i + 1] = v3(
						math.cos(a) * (0.52 - k * 0.05),
						1.52 + k * 0.19 + math.sin(a * 2 + k) * 0.05,
						math.sin(a) * (0.47 - k * 0.05)
					)
				end
				b:tube(ring, 0.15, 8, if k == 0 then c.scarf else c.scarf:Lerp(c.scarf2, 0.16))
			end
			b:shade({ low = 0.75, high = 1.08, grain = 0.04 })
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Scarf", uv = 1 })
		end,
		tail = function()
			local b = Mesh.new()
			Carve.sheet(b, 4, 12, Color3.new(1, 1, 1), function(u, v)
				return v3(
					(u - 0.5) * 0.44 - v * 0.12,
					0.1 - v * 1.5,
					0.12 + math.sin(v * 5) * 0.06 + math.abs(u - 0.5) * 0.08
				)
			end)
			return Carve.wear(
				b:build({ smooth = 80, material = Enum.Material.Fabric, name = "ScarfEnd" }),
				Carve.cloth({
					base = c.scarf,
					second = c.scarf2,
					pattern = "bands",
					scale = 5,
					ratio = 0.35,
					folds = 2,
					size = 96,
				})
			)
		end,
		head = function()
			local b = Mesh.new()
			b:blob(v3(1.16, 1.22, 1.2), 3, cf(0, 0.68, 0.02), c.fur, function(d)
				return 1 + 0.08 * math.max(0, -d.Z) * (1 - math.abs(d.Y))
			end)
			-- cheeks, muzzle, nose, two teeth
			for s = -1, 1, 2 do
				b:blob(v3(0.46, 0.42, 0.5), 2, cf(s * 0.17, 0.4, -0.58), c.pale)
				b:blob(v3(0.54, 0.52, 0.4), 2, cf(s * 0.35, 0.72, -0.35), c.pale)
				b:box(v3(0.1, 0.17, 0.05), 0.02, cf(s * 0.056, 0.2, -0.77), hex("FFFDF2"))
				b:blob(
					v3(0.24, 0.17, 0.08),
					2,
					CFrame.lookAt(v3(s * 0.38, 0.42, -0.62), v3(s * 0.8, 0.4, -1.2)),
					c.inner
				)
				for k = -1, 1 do
					local from = v3(s * 0.22, 0.42 + k * 0.05, -0.8)
					b:tube(
						{ from, from + v3(s * 0.36, 0.04 + k * 0.07, 0.03), from + v3(s * 0.68, k * 0.13, 0.12) },
						0.012,
						4,
						c.pale
					)
				end
			end
			b:blob(v3(0.4, 0.3, 0.34), 2, cf(0, 0.28, -0.52), c.pale)
			b:blob(v3(0.24, 0.17, 0.15), 2, cf(0, 0.57, -0.82), c.inner:Lerp(hex("7A3340"), 0.45))
			for i = 1, 7 do
				Carve.tuft(
					b,
					v3((i - 4) * 0.06, 1.22, -0.12 + (i % 2) * 0.1),
					v3((i - 4) * 0.22, 0.8, -0.5),
					0.34,
					0.09,
					c.fur,
					c.pale
				)
			end
			b:shade({ low = 0.82, high = 1.05, grain = 0.05, under = 0.25 })
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Head", uv = 1.5 })
		end,
		eyes = function()
			return Carve.eyes(0.36, EYE, hex(if c.stars then "F7D983" else "1B1220"), 0.5)
		end,
		lids = function()
			return Carve.lids(0.36, EYE * 1.12, c.fur:Lerp(c.pale, 0.25), Carve.INK)
		end,
		earL = function()
			return ear(c, -1, false)
		end,
		earR = function()
			return ear(c, 1, true)
		end,
		armA = function()
			local b = Mesh.new()
			Carve.limb(b, 0.78, 0.21, 0.2, 0.18, c.coat)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Arm", uv = 1.5 })
		end,
		armB = function()
			local b = Mesh.new()
			Carve.limb(b, 0.52, 0.18, 0.21, 0.25, c.coat)
			Carve.limb(b, 0.5, 0.12, 0.12, 0.13, c.fur, cf(0, -0.05, 0))
			Carve.mitt(b, -0.56, 0.14, c.fur)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Hand", uv = 1.5 })
		end,
		legA = function()
			local b = Mesh.new()
			Carve.limb(b, 0.82, 0.27, 0.23, 0.2, c.legs)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Leg", uv = 1.5 })
		end,
		legB = function()
			local b = Mesh.new()
			Carve.limb(b, 0.36, 0.2, 0.2, 0.22, c.legs)
			Carve.limb(b, 0.55, 0.12, 0.11, 0.11, c.fur)
			b:blob(v3(0.36, 0.26, 1.02), 3, cf(0, -0.62, -0.24), c.fur)
			b:blob(v3(0.33, 0.16, 0.5), 2, cf(0, -0.67, -0.52), c.pale)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Foot", uv = 1.5 })
		end,
		bag = function() -- a suitcase with corners and labels
			local b = Mesh.new()
			local white = Color3.new(1, 1, 1)
			for f = -1, 1, 2 do
				local ids = {}
				for i = 0, 1 do
					for j = 0, 1 do
						local id = b:vert(v3((i - 0.5) * 1.18, (0.5 - j) * 0.78, f * 0.215), white)
						b.u[id] = Vector2.new(if f < 0 then 1 - i else i, j * 0.66)
						table.insert(ids, id)
					end
				end
				if f > 0 then
					b:quad(ids[1], ids[2], ids[4], ids[3])
				else
					b:quad(ids[1], ids[3], ids[4], ids[2])
				end
			end
			local from = #b.p
			b:box(v3(1.3, 0.9, 0.42), 0.1, nil, white)
			for i = from + 1, #b.p do
				b.u[i] = Vector2.new(0.03 + (i % 5) * 0.004, 0.72)
			end
			from = #b.p
			for x = -1, 1, 2 do
				for y = -1, 1, 2 do
					b:box(v3(0.22, 0.22, 0.46), 0.06, cf(x * 0.56, y * 0.36, 0), white)
				end
				b:box(v3(0.12, 0.16, 0.48), 0.03, cf(x * 0.3, 0.4, 0), white)
			end
			b:tube(
				Mesh.curve({ v3(-0.2, 0.44, 0), v3(-0.16, 0.6, 0), v3(0.16, 0.6, 0), v3(0.2, 0.44, 0) }, 4),
				0.045,
				6,
				white
			)
			for i = from + 1, #b.p do
				b.u[i] = Vector2.new(0.5, 0.94)
			end
			b:shade({ low = 0.8, high = 1.05, grain = 0.02 })
			local dark = c.bag:Lerp(Color3.new(), 0.45)
			return Carve.wear(
				b:build({ smooth = 35, material = Enum.Material.Leather, name = "Suitcase" }),
				Carve.picture(160, function(u, v)
					if v > 0.86 then
						return hex("E0B457")
					end
					local y = v / 0.66
					local k = 0.92 + Paint.fbm(u * 9, v * 9, 3, 3) * 0.35
					local col = c.bag
					if y < 1 then
						-- straps, seam, three labels
						if math.abs(math.abs(u - 0.5) - 0.25) < 0.04 then
							col = dark
						end
						local edge = math.max(math.abs(u - 0.5) * 1.4, math.abs(y - 0.5)) - 0.44
						if math.abs(edge) < 0.012 and ((u * 1.5 + y) * 14) % 1 < 0.6 then
							col = c.pale
						end
						local d1 = ((u - 0.49) * 1.5) ^ 2 + (y - 0.42) ^ 2
						if d1 < 0.034 then
							col = if d1 < 0.024 then c.scarf else c.scarf2
							if d1 < 0.024 and math.abs(y - 0.47 + math.abs(u - 0.49) * 1.2) < 0.045 then
								col = c.scarf2
							end
						end
						local x, z = (u - 0.86) * 0.95 + (y - 0.7) * 0.2, y - 0.7 - (u - 0.86) * 0.3
						if math.abs(x) < 0.085 and math.abs(z) < 0.12 then
							col = if math.abs(x) < 0.06 and math.abs(z) < 0.095 then c.inner else c.scarf2
						end
						local t = y - 0.28
						if t > -0.1 and t < 0.1 and math.abs(u - 0.13) * 1.5 < (t + 0.1) * 0.6 then
							col = c.coat
						end
					end
					return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
				end)
			)
		end,
	}
end

return Hare
