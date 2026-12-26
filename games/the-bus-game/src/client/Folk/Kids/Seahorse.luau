--!strict
-- Seahorse: a small crown, a round little snout and a tail that rolls up when it sits still.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Fins = require(Folk.Fins)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles

local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.7, -0.4, -0.5, 0.1, 0.12)
Shape.pair(bumps, 0.5, 0.05, -0.84, -0.05, 0.06)
table.insert(bumps, Shape.bump(0, -0.36, -0.93, 0.62, 0.035)) -- the snout

return Fins.kid({
	kind = "seahorse",
	voice = "hare",
	size = v3(1.1, 1.1, 1.0),
	bumps = bumps,
	eyes = { x = 0.32, y = 0.7, z = -0.4, size = v3(0.26, 0.32, 0.18), turn = 0.46, iris = 0.9, tip = 0.05 },
	mouth = v3(0, 0.33, -0.76),
	wide = 0.085,
	colours = {
		{
			fur = hex("B79BDC"),
			pale = hex("F3E8FB"),
			inner = hex("F08FA8"),
			fin = hex("C9B0EA"),
			tip = hex("F0E4FC"),
			deep = hex("7F62B4"),
			eye = hex("3E2C58"),
		},
		{
			fur = hex("EE9AA8"),
			pale = hex("FFEFEA"),
			inner = hex("F0706E"),
			fin = hex("F4B0B6"),
			tip = hex("FFE6E2"),
			deep = hex("CC5F78"),
			eye = hex("4A2A38"),
		},
	},
	paint = function(c: any, d: Vector3, col: Color3): Color3
		return col:Lerp(c.pale, math.clamp((Shape.near(d, v3(0, -0.45, -0.88).Unit, 0.09) - 0.3) * 1.8, 0, 1))
	end,
	head = function(b, c, _)
		for i = -2, 2 do -- the crown
			local a = i * 0.42
			b:blob(
				v3(0.17, 0.3 - math.abs(i) * 0.03, 0.15),
				3,
				cf(math.sin(a) * 0.5, 0.62 + math.cos(a) * 0.57, 0.02) * ang(0, 0, -a * 0.8),
				c.fin:Lerp(c.tip, 0.5)
			)
		end
	end,
	finAt = v3(0.5, 0.6, 0.1),
	fin = function(b, c)
		Fins.fan(b, cf(-0.05, 0, 0) * ang(0, 0.45, 0) * ang(0, 0, -math.pi / 2), 3, 0.3, 0.15, 0.62, c.fin, c.tip)
	end,
	tail = function(c)
		local b = Mesh.new()
		-- out to the side, down, and rolled up at the end
		local path = { v3(0, -0.02, -0.05), v3(0.3, -0.06, 0.12), v3(0.62, -0.1, 0.12) }
		for i = 0, 7 do
			local a = i / 7 * 5.2
			local r = 0.27 - 0.026 * i
			table.insert(path, v3(0.8 + math.sin(a) * r, 0.17 - math.cos(a) * r, 0.1))
		end
		local line = Mesh.curve(path, 6)
		b:tube(line, function(t)
			return 0.15 * (1 - t) + 0.055
		end, 14, c.fur)
		b:blob(Vector3.one * 0.12, 2, cf(line[#line]), c.fur)
		for i, p in b.p do -- lighter towards the tip
			b.c[i] = c.fur:Lerp(c.tip, math.clamp((p.X - 0.45) * 0.9, 0, 0.6))
		end
		return b
	end,
	coats = {
		{
			cloth = "knit",
			base = hex("E3A43E"),
			second = hex("FFF3D6"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "bands",
			bag = hex("7A5A8E"),
			trousers = hex("7C5B45"),
			boot = hex("4F8C86"),
		},
		{
			cloth = "cord",
			base = hex("6C8FC4"),
			second = hex("FFE3A0"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "toggles",
			bag = hex("C2573F"),
			trousers = hex("4B5D86"),
			boot = hex("D9483A"),
		},
	},
	scarves = { hex("D46A80"), hex("FFF0D0") },
})
