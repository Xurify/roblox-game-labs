--!strict
-- Pufferfish: as round as a bun, with soft knobs instead of spikes and brown freckles.
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Fins = require(Folk.Fins)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles

local bumps: { Shape.Bump } = {}
Shape.pair(bumps, 0.78, -0.4, -0.42, 0.15, 0.16)
Shape.pair(bumps, 0.46, 0.05, -0.86, -0.04, 0.06)
local SPOTS = {
	{ 0.05, 0.62, -0.8, 0.012 },
	{ -0.3, 0.72, -0.66, 0.018 },
	{ 0.36, 0.66, -0.68, 0.014 },
	{ -0.92, 0.12, -0.42, 0.014 },
	{ 0.9, 0.2, -0.44, 0.018 },
	{ -0.3, 0.6, 0.7, 0.04 },
	{ 0.5, 0.4, 0.75, 0.035 },
	{ 0.05, 0.1, 1, 0.03 },
}

return Fins.kid({
	kind = "pufferfish",
	voice = "hedgehog",
	size = v3(1.3, 1.16, 1.12),
	bumps = bumps,
	eyes = { x = 0.35, y = 0.68, z = -0.45, size = v3(0.26, 0.32, 0.18), turn = 0.44, iris = 0.9, tip = 0.05 },
	mouth = v3(0, 0.43, -0.58),
	wide = 0.12,
	colours = {
		{
			fur = hex("EBC66C"),
			pale = hex("FFF8E6"),
			inner = hex("F29A80"),
			fin = hex("E2B152"),
			tip = hex("FBE7AE"),
			deep = hex("C98F3C"),
			eye = hex("4A3524"),
			spot = hex("A8743A"),
		},
		{
			fur = hex("8FBFA6"),
			pale = hex("F6FBEA"),
			inner = hex("F2A091"),
			fin = hex("74AB92"),
			tip = hex("D8F0DC"),
			deep = hex("4F8C78"),
			eye = hex("33404A"),
			spot = hex("4E8573"),
		},
	},
	paint = function(c: any, d: Vector3, col: Color3): Color3
		col = col:Lerp(c.pale, math.clamp((-d.Y - 0.12 - 0.1 * math.max(0, d.Z)) * 4, 0, 1))
		for _, s in SPOTS do
			col = col:Lerp(c.spot, math.clamp((Shape.near(d, v3(s[1], s[2], s[3]).Unit, s[4]) - 0.42) * 4, 0, 0.85))
		end
		return col
	end,
	head = function(b, c, k)
		-- knobs in two crowns over the top and the sides; none near the face
		for i = 0, 10 do
			local a = i / 11 * 2 * math.pi
			for row = 0, 1 do
				local y = if row == 0 then 0.42 else 0.86
				local t = a + row * 0.3
				local d = v3(math.sin(t), y, math.cos(t)).Unit
				if d.Z > -0.62 and not (row == 1 and i % 2 == 1) then
					b:blob(
						v3(0.15, 0.17, 0.15),
						2,
						CFrame.lookAt(k.at.Position + d * k.size * 0.52, k.at.Position + d * 3) * ang(math.pi / 2, 0, 0),
						c.fin:Lerp(c.tip, 0.35)
					)
				end
			end
		end
	end,
	finAt = v3(0.62, 0.5, 0.02),
	fin = function(b, c)
		Fins.fan(b, cf(-0.05, 0, 0) * ang(0, 0.5, 0) * ang(0, 0, -math.pi / 2), 3, 0.27, 0.16, 0.6, c.fin, c.tip)
	end,
	tail = function(c)
		local b = Mesh.new()
		Fins.fan(b, cf(0, 0, 0) * ang(0.8, 0, -0.9), 4, 0.62, 0.24, 0.6, c.fin, c.tip)
		return b
	end,
	coats = {
		{
			cloth = "cord",
			base = hex("C9604A"),
			second = hex("FFE3A0"),
			trim = hex("FFF3D6"),
			collar = "none",
			front = "buttons",
			bag = hex("5E7A4E"),
			trousers = hex("6B5A45"),
			boot = hex("3F7FB0"),
		},
		{
			cloth = "plaid",
			base = hex("E88C7A"),
			second = hex("FFF0CF"),
			trim = hex("FFF0CF"),
			collar = "none",
			front = "buttons",
			button = hex("7A4632"),
			bag = hex("4B6A8E"),
			trousers = hex("7A5A6E"),
			boot = hex("4F8C5E"),
		},
	},
	scarves = { hex("5DA79E"), hex("F0C45A") },
})
