--!strict
--!native
-- A very small gentleman, a match himself, who lives in his matchbox and has it walk.
local Folk = script.Parent.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Paint = require(Folk.Kit.Paint)
local Carve = require(Folk.Carve)
local hex, v2, v3, cf = Carve.hex, Vector2.new, Vector3.new, CFrame.new

local Matchbox = {}
Matchbox.kind = "matchbox"
Matchbox.voice = "matchbox"
Matchbox.wants = { "cold", "thirst", "dark" }
Matchbox.versions = {
	{
		name = "Matchbox man",
		odds = 1,
		box = hex("E2492F"),
		label = hex("FBEBC4"),
		mark = hex("F2B632"),
		strike = hex("5A3527"),
		card = hex("D9BE8E"),
		head = hex("D8362A"),
		wood = hex("EBCB95"),
		hat = hex("26222E"),
		sleeve = hex("2B2735"),
		glove = hex("FFF8E8"),
		hair = hex("FFF8E8"),
		bag = hex("7A4A2A"),
	},
	{
		name = "Match sailor",
		odds = 12,
		box = hex("2C5FA8"),
		label = hex("F6F3E6"),
		mark = hex("E2492F"),
		strike = hex("2A2C40"),
		card = hex("CFC5A8"),
		head = hex("2F8F8B"),
		wood = hex("EBCB95"),
		hat = hex("FFFDF4"),
		sleeve = hex("22407A"),
		glove = hex("FFF8E8"),
		hair = hex("F0A040"),
		bag = hex("B98A4A"),
		sailor = true,
	},
	{
		name = "Sardine man",
		odds = 60,
		box = hex("C9D2DC"),
		label = hex("F4D35E"),
		mark = hex("2B7A9B"),
		strike = hex("8D99A8"),
		card = hex("AEB9C6"),
		head = hex("7FA9C9"),
		wood = hex("DCE8F2"),
		hat = hex("8C2F39"),
		sleeve = hex("4A5A70"),
		glove = hex("FFF8E8"),
		hair = hex("F4F7FA"),
		bag = hex("8C2F39"),
		tin = true,
	},
}
local EYE = v3(0.19, 0.25, 0.14)
Matchbox.rig = {
	hip = 0.78,
	neck = v3(0, 2.2, -0.06),
	shoulder = v3(0.5, 2.16, -0.12),
	armA = 0.6,
	armB = 0.56,
	leg = { x = 0.4, z = -0.2, a = 0.44, b = 0.36 },
	sitUp = 0.03,
	sitBack = 0.35,
	eyes = v3(0, 0.66, -0.31),
	eyeX = 0.17,
	lap = v3(0.36, 2.36, -0.56),
	bagLap = cf(0.95, 0.42, -0.35) * CFrame.Angles(0, 0.3, 0),
	mouth = v3(0, 0.42, -0.6),
	top = 1.85,
	quilt = v3(2.6, 1.9, 0.92),
	carry = true,
	speed = 4.4,
	stride = 0.8,
	bounce = 0.12,
	waddle = 0.13,
	dangle = {
		mateL = { parent = "torso", at = cf(-0.5, 2.0, 0.06), stiff = 26, damp = 3, gain = 0.9, droop = 0, side = -1 },
		mateR = { parent = "torso", at = cf(0.5, 2.0, 0.1), stiff = 22, damp = 3, gain = 0.9, droop = 0, side = 1 },
	},
}
local W, H, D = 1.72, 2.05, 0.98

local function face(b: Mesh.Builder, p: { Vector3 }, uv: { Vector2 }, c: Color3)
	local ids = {}
	for i, q in p do
		local id = b:vert(q, c)
		b.u[id] = uv[i]
		ids[i] = id
	end
	b:quad(ids[1], ids[2], ids[3], ids[4])
end

local function bulb(b: Mesh.Builder, c: any, size: Vector3, at: CFrame)
	if c.tin then -- a fish, nose up
		b:blob(size * v3(0.86, 1.25, 1), 3, at, c.head, function(d)
			return 1 - 0.12 * math.abs(d.Y)
		end)
	else
		b:blob(size, 3, at, c.head, function(d)
			return 1 + 0.1 * math.max(0, -d.Y)
		end)
	end
end

function Matchbox.jobs(c: any): { [string]: () -> MeshPart? }
	local WHITE = Color3.new(1, 1, 1)
	local function mate(s: number, burnt: boolean): MeshPart?
		local b = Mesh.new()
		local h = if burnt then 0.42 else 0.56
		b:box(v3(0.15, 0.9, 0.15), 0.02, cf(0, h - 0.62, 0), c.wood)
		bulb(b, if burnt then { head = hex("332C33") } else c, v3(0.42, 0.52, 0.42), cf(0, h, 0))
		for k = -1, 1, 2 do
			Carve.smile(
				b,
				cf(k * 0.09, h + 0.02, -0.215),
				0.1,
				0.035,
				0.012,
				if burnt then hex("9A8F94") else Carve.INK
			)
		end
		b:shade({ low = 0.85, high = 1.05, grain = 0.03 })
		return b:build({ smooth = 60, material = Enum.Material.Sand, name = if s < 0 then "MateL" else "MateR", uv = 3 })
	end
	return {
		torso = function()
			local b = Mesh.new()
			local w, h, d = W / 2, H, D / 2
			-- front and back carry the label, the sides the strike strip; the picture is split 0..0.7 and 0.7..1
			face(
				b,
				{ v3(w, h, -d), v3(w, 0, -d), v3(-w, 0, -d), v3(-w, h, -d) },
				{ v2(0.7, 0), v2(0.7, 1), v2(0, 1), v2(0, 0) },
				WHITE
			)
			face(
				b,
				{ v3(-w, h, d), v3(-w, 0, d), v3(w, 0, d), v3(w, h, d) },
				{ v2(0.7, 0), v2(0.7, 1), v2(0, 1), v2(0, 0) },
				WHITE
			)
			face(
				b,
				{ v3(-w, h, -d), v3(-w, 0, -d), v3(-w, 0, d), v3(-w, h, d) },
				{ v2(1, 0), v2(1, 1), v2(0.7, 1), v2(0.7, 0) },
				WHITE
			)
			face(
				b,
				{ v3(w, h, d), v3(w, 0, d), v3(w, 0, -d), v3(w, h, -d) },
				{ v2(1, 0), v2(1, 1), v2(0.7, 1), v2(0.7, 0) },
				WHITE
			)
			-- edges, worn round
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local from = #b.p
					b:tube({ v3(sx * w, 0.01, sz * d), v3(sx * w, h - 0.01, sz * d) }, 0.035, 6, WHITE)
					for i = from + 1, #b.p do
						b.u[i] = v2(0.02, 0.5)
					end
				end
			end
			b:shade({ low = 0.8, high = 1.04, grain = 0.02 })
			return Carve.wear(
				b:build({
					smooth = 30,
					material = if c.tin then Enum.Material.Metal else Enum.Material.SmoothPlastic,
					name = "Box",
					reflectance = if c.tin then 0.12 else 0,
				}),
				Carve.picture(256, function(u, v)
					local k = 1 + Paint.fbm(u * 12, v * 12, 3, 3) * 0.12
					local col: Color3 = c.box
					if u > 0.7 then
						local x = math.abs((u - 0.85) / 0.15)
						if x < 0.6 and not c.tin then
							col = c.strike
							k += math.noise(u * 300, v * 300, 2) * 0.5
							local streak = math.noise(u * 60 + v * 6, v * 2.5, 7)
							if streak > 0.36 then
								col = col:Lerp(c.head, 0.5)
							end
						end
					else
						local x, y = (u / 0.7 - 0.5) * W, (v - 0.5) * H -- studs from the middle of the label
						local edge = Paint.roundBox(x, y, W / 2 - 0.13, H / 2 - 0.13, 0.2)
						if edge < 0 then
							col = c.label
							if edge > -0.05 and edge < -0.025 then
								col = c.mark
							end
							local r = math.sqrt(x * x + (y + 0.12) ^ 2)
							local a = math.atan2(y + 0.12, x)
							if edge < -0.08 then
								-- rays, and in the middle the sign of the house
								if
									r > 0.42
									and (a / (2 * math.pi) * 16) % 1 < 0.5
									and r < 0.6 + 0.1 * math.cos(a * 4)
								then
									col = c.mark
								end
								if r < 0.4 then
									col = c.box
									if c.sailor then
										local ax, ay = math.abs(x), y + 0.12
										if
											(ax < 0.035 and math.abs(ay) < 0.25)
											or (ay > 0.02 and math.abs(math.sqrt(x * x + (ay - 0.02) ^ 2) - 0.2) < 0.03)
											or (ax < 0.12 and math.abs(ay + 0.14) < 0.025)
										then
											col = c.label
										end
									elseif c.tin then
										local fx, fy = x + 0.05, y + 0.12
										if
											(fx / 0.24) ^ 2 + (fy / 0.12) ^ 2 < 1
											or (fx > 0.16 and fx < 0.34 and math.abs(fy) < (fx - 0.14) * 0.75)
										then
											col = c.mark
										end
										if (fx + 0.12) ^ 2 + (fy + 0.02) ^ 2 < 0.0008 then
											col = c.label
										end
									else
										local star = 0.2 * (1 + 0.42 * math.cos(math.atan2(x, -(y + 0.12)) * 5))
										if r < star then
											col = c.mark
										end
									end
								end
								-- three short strokes where a name would be
								if
									math.abs(y - 0.6) < 0.028 and math.abs(x) < 0.42
									or math.abs(y - 0.7) < 0.018 and math.abs(x) < 0.26
								then
									col = c.strike
								end
							end
						end
						if
							not c.tin
							and math.max(math.abs(x) / W, math.abs(y) / H)
									+ Paint.fbm(u * 26, v * 26, 9, 2) * 0.05
								> 0.492
						then
							col = c.card -- rubbed corners
						end
					end
					return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
				end)
			)
		end,
		torso_tray = function()
			local b = Mesh.new()
			local w, d = W / 2 - 0.06, D / 2 - 0.06
			for s = -1, 1, 2 do
				b:box(v3(w * 2, 2.3, 0.06), 0.02, cf(0, 1.2, s * d), c.card)
				b:box(v3(0.06, 2.3, d * 2), 0.02, cf(s * w, 1.2, 0), c.card)
			end
			b:box(v3(w * 2, 0.06, d * 2), 0.02, cf(0, 1.86, 0), c.card:Lerp(Color3.new(), 0.6))
			b:box(v3(W, 0.05, D), 0.02, cf(0, 0.02, 0), c.card)
			if c.tin then -- the lid, rolled back
				Carve.sheet(b, 2, 18, c.box, function(u, v)
					local a = v * 9
					local r = 0.24 - v * 0.13
					return v3((u - 0.5) * W, 2.2 + 0.26 + math.sin(a - 1.5) * r, d + 0.26 - math.cos(a - 1.5) * r)
				end)
			end
			for i in b.p do
				b.u[i] = nil :: any
			end
			b:shade({ low = 0.75, high = 1.05, grain = 0.03, under = 0.1 })
			return b:build({
				smooth = 30,
				material = if c.tin then Enum.Material.Metal else Enum.Material.SmoothPlastic,
				name = "Tray",
			})
		end,
		mateL = function()
			return mate(-1, false)
		end,
		mateR = function()
			return mate(1, not c.tin)
		end,
		head = function()
			local b = Mesh.new()
			b:box(v3(0.24, 0.72, 0.24), 0.03, cf(0, -0.06, 0), c.wood)
			-- collar, bow tie
			b:lathe({ v2(0.19, 0.1), v2(0.27, 0.16), v2(0.24, 0.24), v2(0.18, 0.25) }, 10, nil, c.glove)
			for s = -1, 1, 2 do
				b:blob(v3(0.27, 0.2, 0.1), 2, cf(s * 0.15, 0.14, -0.23) * CFrame.Angles(0, 0, s * 0.2), c.mark)
			end
			b:blob(v3(0.1, 0.1, 0.12), 1, cf(0, 0.14, -0.25), c.mark)
			bulb(b, c, v3(0.8, 0.96, 0.78), cf(0, 0.66, 0))
			-- moustache, nose, brows
			for s = -1, 1, 2 do
				local p = {}
				for i = 0, 6 do
					local t = i / 6
					p[i + 1] =
						v3(s * (0.02 + t * 0.34), 0.45 - math.sin(t * 2.6) * 0.07 + t * t * 0.17, -0.41 + t * t * 0.13)
				end
				b:tube(p, function(t)
					return 0.075 * (1 - t) ^ 0.7 + 0.014
				end, 7, c.hair)
				b:tube(
					{ v3(s * 0.08, 0.87, -0.35), v3(s * 0.17, 0.91, -0.31), v3(s * 0.28, 0.86, -0.27) },
					0.026,
					5,
					c.hair
				)
			end
			b:blob(v3(0.14, 0.13, 0.12), 2, cf(0, 0.55, -0.43), c.head:Lerp(WHITE, 0.25))
			if not c.sailor then -- a monocle on a cord
				local ring = {}
				for i = 0, 14 do
					local a = i / 14 * 2 * math.pi
					ring[i + 1] = v3(0.17 + math.cos(a) * 0.145, 0.66 + math.sin(a) * 0.16, -0.4 + math.cos(a) * 0.04)
				end
				b:tube(ring, 0.02, 5, hex("E8BC55"))
				b:tube(
					Mesh.curve({ v3(0.31, 0.62, -0.36), v3(0.4, 0.35, -0.3), v3(0.24, 0.12, -0.2) }, 3),
					0.01,
					4,
					hex("E8BC55")
				)
			end
			b:shade({ low = 0.85, high = 1.06, grain = 0.03, under = 0.2 })
			return b:build({
				smooth = 60,
				material = if c.tin then Enum.Material.SmoothPlastic else Enum.Material.Sand,
				name = "MatchHead",
				uv = 3,
				reflectance = if c.tin then 0.1 else 0,
			})
		end,
		head_hat = function()
			local b = Mesh.new()
			local at = cf(0.05, 1.04, 0.03) * CFrame.Angles(0.05, 0, -0.16)
			if c.sailor then
				b:lathe({
					v2(0.3, -0.02),
					v2(0.36, 0),
					v2(0.4, 0.12),
					v2(0.34, 0.15),
					v2(0.28, 0.14),
					v2(0.2, 0.26),
					v2(0.01, 0.3),
				}, 20, at, c.hat)
				b:lathe({ v2(0.365, 0), v2(0.385, 0.05) }, 20, at, c.box)
			elseif c.tin then -- a beret
				b:blob(v3(0.95, 0.26, 0.9), 2, at * cf(0.1, 0.1, 0.02), c.hat)
				b:tube({ at * v3(0.1, 0.2, 0), at * v3(0.13, 0.34, 0) }, 0.03, 5, c.hat)
			else
				b:lathe({
					v2(0.28, -0.02),
					v2(0.47, 0.0),
					v2(0.5, 0.04),
					v2(0.46, 0.05),
					v2(0.32, 0.04),
					v2(0.32, 0.24),
					v2(0.26, 0.36),
					v2(0.12, 0.41),
					v2(0.0005, 0.42),
				}, 22, at, c.hat)
				b:lathe({ v2(0.325, 0.05), v2(0.34, 0.07), v2(0.34, 0.13), v2(0.32, 0.15) }, 22, at, c.mark)
			end
			b:shade({ low = 0.8, high = 1.15, grain = 0.05 })
			return b:build({ smooth = 45, material = Enum.Material.Fabric, name = "SmallHat", uv = 1 })
		end,
		eyes = function()
			return Carve.eyes(0.17, EYE, Carve.INK, 0.25)
		end,
		lids = function()
			return Carve.lids(0.17, EYE * 1.18, c.head:Lerp(WHITE, 0.08), Carve.INK)
		end,
		armA = function()
			local b = Mesh.new()
			Carve.limb(b, 0.6, 0.12, 0.1, 0.1, c.sleeve)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Arm", uv = 1 })
		end,
		armB = function()
			local b = Mesh.new()
			Carve.limb(b, 0.4, 0.1, 0.1, 0.13, c.sleeve)
			b:lathe({ v2(0.1, -0.48), v2(0.14, -0.47), v2(0.14, -0.4), v2(0.1, -0.39) }, 10, nil, c.glove)
			Carve.mitt(b, -0.46, 0.12, c.glove)
			return b:build({ smooth = 60, material = Enum.Material.Fabric, name = "Glove", uv = 1 })
		end,
		legA = function()
			local b = Mesh.new()
			Carve.limb(b, 0.44, 0.13, 0.11, 0.11, c.sleeve)
			return b:build({ smooth = 70, material = Enum.Material.Fabric, name = "Leg", uv = 1 })
		end,
		legB = function()
			local b = Mesh.new()
			Carve.limb(b, 0.24, 0.11, 0.1, 0.11, c.sleeve)
			b:lathe({ v2(0.13, -0.32), v2(0.15, -0.28), v2(0.12, -0.14) }, 10, nil, c.glove)
			b:blob(v3(0.25, 0.17, 0.46), 2, cf(0, -0.29, -0.1), c.hat:Lerp(Carve.INK, 0.8))
			return b:build({ smooth = 60, material = Enum.Material.Fabric, name = "Shoe", uv = 1 })
		end,
		bag = function() -- half a walnut with a handle
			local b = Mesh.new()
			b:blob(v3(0.62, 0.5, 0.42), 3, nil, c.bag, function(d)
				local ridge = math.abs(math.noise(d.X * 4, d.Y * 5, d.Z * 4))
				return 1 - ridge * 0.22 + (if math.abs(d.Z) < 0.1 then 0.07 else 0)
			end)
			b:tube(
				Mesh.curve({ v3(-0.12, 0.23, 0), v3(-0.1, 0.36, 0), v3(0.1, 0.36, 0), v3(0.12, 0.23, 0) }, 3),
				0.028,
				5,
				c.mark
			)
			b:blob(Vector3.one * 0.1, 1, cf(0, 0.1, -0.21), hex("E8BC55"))
			b:shade({ low = 0.7, high = 1.15, grain = 0.12 })
			return b:build({ smooth = 60, material = Enum.Material.Wood, name = "Walnut", uv = 1 })
		end,
	}
end

return Matchbox
