--!strict
-- Goldfish: a round orange face, veils for ears and a tail like a skirt.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Fins = require(Folk.Fins)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles

local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.72, -0.42, -0.5, 0.13, 0.12) -- fat cheeks
Shape.pair(bumps, 0.48, 0.05, -0.85, -0.05, 0.06)
table.insert(bumps, Shape.bump(0, -0.35, -0.95, 0.07, 0.09))

return Fins.kid({
	kind = "goldfish",
	voice = "duckling",
	size = v3(1.2, 1.06, 1.04),
	bumps = bumps,
	eyes = { x = 0.33, y = 0.64, z = -0.42, size = v3(0.26, 0.32, 0.18), turn = 0.44, iris = 0.9, tip = 0.05 },
	mouth = v3(0, 0.38, -0.56),
	wide = 0.15,
	colours = {
		{
			fur = hex("F2914A"),
			pale = hex("FFEBCB"),
			inner = hex("F27A62"),
			fin = hex("F6A65E"),
			tip = hex("FFE0AE"),
			deep = hex("D9602E"),
			eye = hex("4A2E22"),
		},
		{
			fur = hex("F4B95A"),
			pale = hex("FFF3D6"),
			inner = hex("F2906B"),
			fin = hex("F7C878"),
			tip = hex("FFF0C8"),
			deep = hex("DB8A34"),
			eye = hex("3B3A5A"),
		},
		{ -- nearly white, with fins like the first one's
			fur = hex("F7E3D2"),
			pale = hex("FFF9F0"),
			inner = hex("F2906B"),
			fin = hex("F08A5E"),
			tip = hex("FFD9C0"),
			deep = hex("D9704A"),
			eye = hex("4A2E22"),
		},
	},
	paint = function(c: any, d: Vector3, col: Color3): Color3
		local m = Shape.near(d, v3(0, -0.5, -0.86).Unit, 0.2) * 1.2
		m += Shape.near(d, v3(0, 0.85, -0.5).Unit, 0.03) * 0.7 -- a light star on the brow
		return col:Lerp(c.pale, math.clamp((m - 0.3) * 1.7, 0, 1))
	end,
	head = function(b, c, _)
		Fins.fan(b, cf(0, 0.98, 0.12) * ang(0, math.pi / 2, 0) * ang(0, 0, 0.35), 4, 0.4, 0.2, 0.75, c.fin, c.tip)
	end,
	finAt = v3(0.53, 0.62, 0.06),
	fin = function(b, c)
		Fins.fan(b, cf(-0.05, 0, 0) * ang(0, 0.45, 0) * ang(0, 0, -math.pi / 2), 4, 0.36, 0.17, 0.72, c.fin, c.tip)
	end,
	tail = function(c)
		local b = Mesh.new()
		for s = -1, 1, 2 do -- two veils, so that one is seen from the front as well
			Fins.fan(b, cf(0, 0.07, 0) * ang(0.25, 0, -s * 1.9), 4, 0.82, 0.28, 0.35, c.fin, c.tip)
		end
		return b
	end,
	coats = {
		{
			cloth = "knit",
			base = hex("4E9A90"),
			second = hex("FFF3D6"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "bands",
			bag = hex("8A5733"),
			trousers = hex("3F6E86"),
			boot = hex("D9483A"),
		},
		{
			cloth = "stripe",
			base = hex("FFF6E2"),
			second = hex("5C86B8"),
			trim = hex("5C86B8"),
			collar = "none",
			front = "none",
			bag = hex("B4543A"),
			trousers = hex("5A6E92"),
			boot = hex("EFB43C"),
		},
		{
			cloth = "cord",
			base = hex("7F6AA8"),
			second = hex("FFE3A0"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "toggles",
			bag = hex("4F8C86"),
			trousers = hex("4B5D86"),
			boot = hex("4F8C5E"),
		},
	},
	scarves = { hex("EDB53E"), hex("D9604B"), hex("5DA79E") },
})
