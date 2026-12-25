--!strict
-- Shark: the kindest one in the water. A soft fin on the head, blue-grey above and white below, a wide smile and no teeth.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Carve = require(Folk.Carve)
local Fins = require(Folk.Fins)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles

local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.74, -0.4, -0.5, 0.12, 0.13) -- full cheeks
Shape.pair(bumps, 0.48, 0.06, -0.85, -0.05, 0.06) -- where the eyes lie
table.insert(bumps, Shape.bump(0, -0.12, -1, 0.17, 0.13)) -- a broad blunt snout

-- a rounded fin that leans back: height, thick, long, how far back
local function sail(b: Mesh.Builder, at: CFrame, h: number, l: number, lean: number, c: Color3, tip: Color3)
	local rows = {}
	for i = 0, 10 do
		local t = 1 - i / 10
		local s = math.sqrt(math.max(0.004, 1 - t ^ 2.6))
		rows[i + 1] = { t * h, 0.05 + 0.13 * (1 - t) * s, l * s * (1 - 0.42 * t), lean * t ^ 1.7 }
	end
	table.insert(rows, { -0.08, 0.16, l * 0.96, 0 })
	local from = #b.p
	Carve.skin(b, Carve.slices(rows), 20, c, at)
	for i = from + 1, #b.p do
		local y = at:PointToObjectSpace(b.p[i]).Y / h
		b.c[i] = c:Lerp(tip, math.clamp((y - 0.45) * 1.2, 0, 0.7))
	end
end

local Shark = Fins.kid({
	kind = "shark",
	voice = "duckling",
	size = v3(1.26, 1.02, 1.06),
	bumps = bumps,
	eyes = { x = 0.36, y = 0.66, z = -0.42, size = v3(0.27, 0.33, 0.18), turn = 0.46, iris = 0.92, tip = 0.05 },
	mouth = v3(0, 0.36, -0.6),
	wide = 0.34,
	colours = {
		{
			fur = hex("A3A3AE"),
			pale = hex("FFF8F0"),
			inner = hex("F0A092"),
			fin = hex("9595A3"),
			tip = hex("C9C8D0"),
			deep = hex("E6E2E4"),
			eye = hex("4A3A34"),
		},
		{
			fur = hex("A497C6"),
			pale = hex("FFF8F6"),
			inner = hex("F29AA6"),
			fin = hex("9587BB"),
			tip = hex("CDC3E2"),
			deep = hex("E8E0EE"),
			eye = hex("3F3560"),
		},
		{
			fur = hex("7F9DB8"),
			pale = hex("FFFAF2"),
			inner = hex("F29C96"),
			fin = hex("7391AE"),
			tip = hex("A9C3D6"),
			deep = hex("DCE6EC"),
			eye = hex("2F4258"),
		},
	},
	paint = function(c: any, d: Vector3, col: Color3): Color3
		-- white below; the line rises at the cheeks and dips under the nose
		local line = -0.16 + 0.1 * math.abs(d.X) - 0.05 * math.max(0, d.Z)
		return col:Lerp(c.pale, math.clamp((line - d.Y) * 9 + 0.5, 0, 1))
	end,
	head = function(b, c, k)
		-- small enough to stay inside the glass, below the cap
		sail(b, cf(0, 1.07, 0.1) * ang(-0.08, 0, 0), 0.25, 0.42, 0.13, c.fin, c.tip)
		for s = -1, 1, 2 do
			b:blob(v3(0.035, 0.022, 0.03), 1, Shape.spot(k, s * 0.07, 0.585, 0.004), c.fin:Lerp(Shape.BLACK, 0.35)) -- nostrils
			for i = 0, 2 do -- gills
				local p = {}
				for j = 0, 6 do
					local t = j / 6 * 2 - 1
					local a = 1.24 + i * 0.17 + 0.05 * t * t
					local dir = v3(s * math.sin(a), 0, -math.cos(a))
					local q = k.at.Position + v3(0, 0.0 + t * (0.115 - i * 0.012), 0)
					p[j + 1] = q + dir * v3(k.size.X, 0, k.size.Z) * 0.5 * (1.045 - 0.04 * i)
				end
				b:tube(p, function(t)
					return 0.014 * math.sqrt(math.max(0.05, 1 - (2 * t - 1) ^ 2))
				end, 6, c.fin:Lerp(Shape.BLACK, 0.3))
			end
		end
	end,
	finAt = v3(0.54, 0.48, 0.1),
	fin = function(b, c)
		sail(b, ang(0, 0, -2.0) * ang(0, math.pi / 2, 0) * ang(0, 0.5, 0), 0.24, 0.24, 0.07, c.fin, c.tip)
	end,
	tail = function(c)
		local b = Mesh.new()
		b:tube(
			Mesh.curve({ v3(0, 0, -0.1), v3(0.1, -0.06, 0.2), v3(0.42, 0.02, 0.32), v3(0.72, 0.2, 0.3) }, 6),
			function(t)
				return 0.2 * (1 - 0.55 * t)
			end,
			14,
			c.fur
		)
		local at = cf(0.7, 0.19, 0.3)
		sail(b, at * ang(0, 0, -0.35) * ang(0, math.pi / 2, 0), 0.62, 0.34, 0.16, c.fin, c.tip)
		sail(b, at * ang(0, 0, -2.25) * ang(0, math.pi / 2, 0), 0.4, 0.28, -0.08, c.fin, c.tip)
		return b
	end,
	coats = {
		{
			cloth = "knit",
			base = hex("E3A23F"),
			second = hex("FFF3D6"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "bands",
			bag = hex("4F8C86"),
			trousers = hex("4B5D86"),
			boot = hex("4F8C86"),
		},
		{
			cloth = "stripe",
			base = hex("FFF6E2"),
			second = hex("E0655F"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "none",
			bag = hex("D99A3E"),
			trousers = hex("E0655F"),
			boot = hex("EFB43C"),
		},
		{
			cloth = "cord",
			base = hex("6FA58E"),
			second = hex("FFF3D6"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "toggles",
			bag = hex("8A5733"),
			trousers = hex("5A6E92"),
			boot = hex("D9604B"),
		},
	},
	scarves = { hex("E0655F"), hex("F0B94A"), hex("FFF0CF") },
})

-- wider than the other smiles; no teeth, the owner decided
local at = Shark.rig.mouth
function Shark.mouths.smile(): BasePart?
	local b = Mesh.new()
	local p = {}
	for i = -8, 8 do
		local t = i / 8
		p[i + 9] = v3(t * 0.2, 0.075 * t * t - 0.01, 0)
	end
	b:tube(p, function(t)
		return 0.02 * (1 - 0.35 * math.abs(2 * t - 1))
	end, 6, Shape.INK)
	Shape.lay(b, { skull = Shark.SKULL, at = at, proud = 0.012 })
	return Shape.shine(b, "Mouth", 0)
end
return Shark
