--!strict
--[[ Every thing, as a small figure: the same one lies in the dream, is in your hands, stands in your room and is on the row
of pictures. Plain shapes for now; replace a builder here and it changes everywhere.
  Things.build(id) -> Model        about 2 to 6 studs, its middle at the root, front towards -z
  Things.size[id]                  studs from the middle to the floor
]]
local Make = require(script.Parent.Make)

local Things = {}
Things.size = {} :: { [string]: number }

local rgb, V, C, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local part = Make.part
local FABRIC, NEON, GLASS, WOOD =
	Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Wood

local build: { [string]: { any } } = {} -- { size to the floor, fn }

build.sock = {
	1.1,
	function(m: Model)
		local red, cream = rgb(196, 78, 82), rgb(246, 232, 208)
		part(m, "ball", V(1.5, 1.3, 2.2), C(0, -0.4, -2.2), cream, FABRIC)
		for i = 0, 6 do
			part(
				m,
				"rod",
				V(0.75, 1.5, 1.5),
				C(math.sin(i * 0.9) * 0.35, -0.3 + i * 0.03, -1.4 + i * 0.72) * A(0, pi / 2, 0),
				if i % 2 == 0 then red else cream,
				FABRIC
			)
		end
		part(m, "rod", V(0.6, 1.75, 1.75), C(0, -0.1, 3.5) * A(0, pi / 2, 0), red, FABRIC)
	end,
}
build.button = {
	1.7,
	function(m: Model)
		local teal = rgb(84, 160, 168)
		part(m, "rod", V(0.45, 3.4, 3.4), C() * A(0, pi / 2, 0), teal)
		part(m, "rod", V(0.6, 2.6, 2.6), C() * A(0, pi / 2, 0), rgb(110, 188, 194))
		for i = 0, 3 do
			local a = pi / 4 + i * pi / 2
			part(
				m,
				"rod",
				V(0.66, 0.5, 0.5),
				C(math.cos(a) * 0.6, math.sin(a) * 0.6, 0) * A(0, pi / 2, 0),
				rgb(40, 66, 80)
			)
		end
	end,
}
build.sheep = {
	1.5,
	function(m: Model)
		local wool, dark = rgb(250, 244, 232), rgb(70, 62, 72)
		part(m, "ball", V(2.4, 2.1, 3), C(0, 0.3, 0.2), wool, FABRIC)
		for i = 0, 7 do
			local a = i / 8 * 2 * pi
			part(
				m,
				"ball",
				V(1.3, 1.3, 1.3),
				C(math.cos(a) * 0.85, 0.5 + math.sin(a) * 0.6, 0.3 + math.sin(a * 2) * 0.8),
				wool,
				FABRIC
			)
		end
		part(m, "ball", V(1, 1.15, 1.2), C(0, 0.75, -1.6), dark, FABRIC)
		part(m, "ball", V(1.1, 0.6, 0.7), C(0, 1.3, -1.35), wool, FABRIC)
		for _, s in { -1, 1 } do
			part(m, "ball", V(0.7, 0.28, 0.4), C(s * 0.7, 0.85, -1.4) * A(0, 0, s * -0.4), dark, FABRIC)
			part(m, "rod", V(0.9, 0.35, 0.35), C(s * 0.6, -1.05, -0.7) * A(0, 0, pi / 2), dark)
			part(m, "rod", V(0.9, 0.35, 0.35), C(s * 0.6, -1.05, 1) * A(0, 0, pi / 2), dark)
		end
	end,
}
build.sea = {
	1.4,
	function(m: Model)
		part(m, "rod", V(1.3, 2.1, 2.1), C(0, -0.6, 0) * A(0, 0, pi / 2), rgb(60, 140, 196), GLASS)
		part(m, "ball", V(1.9, 0.5, 1.9), C(0, 0.05, 0), rgb(130, 206, 232), NEON)
		local g = part(m, "rod", V(2.6, 2.4, 2.4), C(0, -0.1, 0) * A(0, 0, pi / 2), rgb(206, 232, 244), GLASS)
		g.Transparency = 0.72
		part(m, "rod", V(0.35, 1.9, 1.9), C(0, 1.35, 0) * A(0, 0, pi / 2), rgb(190, 140, 90), WOOD)
		part(m, "block", V(0.35, 0.22, 0.8), C(0.1, 0.36, 0) * A(0, 0.5, 0), rgb(214, 90, 80))
		part(m, "wedge", V(0.06, 0.7, 0.5), C(0.1, 0.8, 0) * A(0, 0.5, 0), rgb(250, 246, 236))
	end,
}
build.cloud = {
	1.6,
	function(m: Model)
		local w = rgb(240, 244, 255)
		for _, b in
			{
				{ 0, 0, 0, 3 },
				{ -1.5, -0.2, 0.1, 2.2 },
				{ 1.5, -0.25, 0, 2.3 },
				{ 0.7, 0.7, 0.2, 2.1 },
				{ -0.7, 0.6, -0.2, 1.8 },
				{ 2.4, -0.45, 0.1, 1.4 },
				{ -2.4, -0.45, 0, 1.3 },
			}
		do
			part(m, "ball", V(b[4], b[4] * 0.8, b[4] * 0.9), C(b[1], b[2], b[3]), w, FABRIC)
		end
	end,
}
build.teapot = {
	1.5,
	function(m: Model)
		local c, gold = rgb(112, 92, 170), rgb(246, 206, 110)
		part(m, "ball", V(2.9, 2.5, 2.9), C(0, -0.2, 0), c)
		part(m, "rod", V(0.3, 1.7, 1.7), C(0, 1, 0) * A(0, 0, pi / 2), gold)
		part(m, "ball", V(0.5, 0.5, 0.5), C(0, 1.35, 0), gold)
		part(m, "rod", V(1.7, 0.5, 0.5), C(1.75, 0.2, 0) * A(0, 0, 0.7), c)
		part(m, "rod", V(0.35, 1.7, 1.7), C(-1.55, 0, 0) * A(0, pi / 2, 0), gold)
		for i = 0, 4 do
			part(
				m,
				"ball",
				V(0.28, 0.28, 0.28),
				C(math.sin(i * 2.1) * 1.1, 0.1 + math.cos(i * 1.7) * 0.6, -1.2),
				rgb(255, 236, 160),
				NEON
			)
		end
	end,
}
build.moon = {
	2.2,
	function(m: Model)
		local b = part(m, "ball", V(3.6, 3.6, 3.6), C(), rgb(255, 240, 200), NEON)
		part(m, "ball", V(0.9, 0.9, 0.3), C(0.6, 0.7, -1.55) * A(-0.3, 0.4, 0), rgb(236, 214, 166))
		part(m, "ball", V(0.6, 0.6, 0.25), C(-0.7, -0.3, -1.6) * A(0.2, -0.4, 0), rgb(236, 214, 166))
		part(m, "rod", V(2.6, 0.08, 0.08), C(0, -2.9, 0) * A(0, 0, pi / 2), rgb(200, 60, 60))
		Make.light(b, rgb(255, 236, 190), 1.6, 26)
	end,
}
build.door = {
	3.6,
	function(m: Model)
		local frame, leaf = rgb(236, 226, 206), rgb(72, 128, 156)
		part(m, "block", V(4.4, 0.5, 0.7), C(0, 3.35, 0), frame, WOOD)
		part(m, "block", V(0.5, 7, 0.7), C(-1.95, 0, 0), frame, WOOD)
		part(m, "block", V(0.5, 7, 0.7), C(1.95, 0, 0), frame, WOOD)
		part(m, "block", V(3.5, 6.6, 0.12), C(0, -0.1, 0.2), rgb(24, 26, 60), NEON)
		for i = 0, 8 do
			part(
				m,
				"ball",
				V(0.16, 0.16, 0.1),
				C(math.sin(i * 2.7) * 1.4, math.cos(i * 1.9) * 2.7, 0.1),
				rgb(255, 244, 200),
				NEON
			)
		end
		-- the leaf stands half open
		part(m, "block", V(3.3, 6.5, 0.22), C(-0.9, -0.1, -1.25) * A(0, 0.95, 0), leaf, WOOD)
		part(m, "ball", V(0.35, 0.35, 0.35), C(-0.2, -0.2, -2.45), rgb(246, 206, 110))
	end,
}
build.whale = {
	1.2,
	function(m: Model)
		local b, l = rgb(92, 126, 176), rgb(222, 230, 240)
		part(m, "ball", V(2.3, 1.9, 3.6), C(0, 0, -0.2), b, FABRIC)
		part(m, "ball", V(2, 1.3, 3), C(0, -0.35, -0.4), l, FABRIC)
		part(m, "ball", V(0.9, 0.8, 2), C(0, 0.1, 1.9) * A(0.2, 0, 0), b, FABRIC)
		for _, s in { -1, 1 } do
			part(m, "ball", V(1.4, 0.25, 0.8), C(s * 0.6, 0.35, 2.9) * A(0, s * -0.5, 0), b, FABRIC)
			part(m, "ball", V(1.3, 0.25, 0.7), C(s * 1.35, -0.4, -0.3) * A(0, s * 0.4, s * -0.4), b, FABRIC)
			part(m, "block", V(0.06, 0.07, 0.4), C(s * 1.08, 0.12, -1.2) * A(0, s * -0.25, 0), rgb(40, 48, 66)) -- asleep
		end
	end,
}
build.train = {
	1.1,
	function(m: Model)
		local red, gold, dark = rgb(190, 66, 62), rgb(240, 200, 110), rgb(50, 48, 58)
		part(m, "rod", V(2, 1.2, 1.2), C(0, 0.1, -1.2) * A(0, pi / 2, 0), red)
		part(m, "block", V(1.4, 1.7, 1.1), C(0, 0.4, 0.2), red)
		part(m, "block", V(1.6, 0.2, 1.4), C(0, 1.3, 0.2), gold)
		part(m, "rod", V(0.8, 0.4, 0.4), C(0, 1, -1.8) * A(0, 0, pi / 2), dark)
		part(m, "ball", V(0.4, 0.4, 0.3), C(0, 0.3, -2.25), rgb(255, 240, 190), NEON)
		part(m, "block", V(1.3, 0.9, 1.6), C(0, 0, 2), rgb(76, 126, 150))
		for _, z in { -1.8, -0.8, 0.3, 1.5, 2.5 } do
			part(m, "rod", V(1.5, 0.75, 0.75), C(0, -0.7, z), dark)
		end
	end,
}
build.sun = {
	2.6,
	function(m: Model)
		local b = part(m, "ball", V(4.2, 4.2, 4.2), C(0, -0.4, 0), rgb(255, 196, 88), NEON)
		for i = 0, 9 do
			local a = i / 10 * 2 * pi
			part(
				m,
				"ball",
				V(0.5, 1.5, 0.4),
				C(math.sin(a) * 2.6, -0.4 + math.cos(a) * 2.6, 0) * A(0, 0, -a),
				rgb(255, 216, 130),
				NEON
			)
		end
		part(m, "ball", V(3, 1.4, 3), C(0, 1.5, 0), rgb(120, 96, 170), FABRIC) -- its night cap
		part(m, "ball", V(1.6, 1.7, 1.6), C(0.5, 2.3, 0) * A(0, 0, -0.5), rgb(120, 96, 170), FABRIC)
		part(m, "ball", V(0.8, 0.8, 0.8), C(1.5, 2.6, 0), rgb(246, 240, 226), FABRIC)
		part(m, "block", V(0.7, 0.1, 0.1), C(-0.8, -0.1, -2.05), rgb(150, 84, 40))
		part(m, "block", V(0.7, 0.1, 0.1), C(0.8, -0.1, -2.05), rgb(150, 84, 40))
		Make.light(b, rgb(255, 200, 120), 1.8, 30)
	end,
}
build.tree = {
	3.4,
	function(m: Model)
		local bark, leaf = rgb(120, 86, 66), rgb(96, 160, 128)
		part(m, "rod", V(3.4, 0.8, 0.8), C(0, 1.4, 0) * A(0, 0, pi / 2), bark, WOOD)
		for i = 0, 4 do -- the roots, in the air
			local a = i / 5 * 2 * pi
			part(m, "rod", V(1.4, 0.25, 0.25), C(math.cos(a) * 0.5, 3.4, math.sin(a) * 0.5) * A(0, -a, 0.9), bark, WOOD)
		end
		part(m, "ball", V(4, 3, 4), C(0, -1.4, 0), leaf, FABRIC)
		part(m, "ball", V(2.6, 2.2, 2.6), C(1.2, -0.5, 0.4), rgb(120, 182, 140), FABRIC)
		part(m, "ball", V(2.4, 2, 2.4), C(-1.2, -0.7, -0.4), rgb(84, 146, 120), FABRIC)
		part(m, "ball", V(1.8, 1.4, 1.8), C(0, -2.7, 0), leaf, FABRIC)
	end,
}
build.rainbow = {
	1.5,
	function(m: Model)
		for i, c in
			{
				rgb(226, 92, 92),
				rgb(240, 160, 84),
				rgb(248, 222, 116),
				rgb(120, 196, 130),
				rgb(96, 156, 220),
				rgb(156, 116, 204),
			}
		do
			part(m, "rod", V(0.8, 3, 3), C(-2.4 + i * 0.8 - 0.4, 0, 0), c, NEON)
			part(m, "block", V(0.8, 0.12, 2.2), C(-2.4 + i * 0.8 - 0.4, -1.42, -1.1), c, NEON)
		end
		part(m, "rod", V(5, 0.7, 0.7), C(), rgb(60, 54, 90))
	end,
}
build.clock = {
	3.6,
	function(m: Model)
		local w = rgb(116, 78, 62)
		part(m, "block", V(2.4, 7, 1.6), C(0, -0.1, 0), w, WOOD)
		part(m, "block", V(2.9, 0.5, 2), C(0, 3.4, 0), w, WOOD)
		part(m, "block", V(2.9, 0.6, 2), C(0, -3.4, 0), w, WOOD)
		part(m, "rod", V(0.2, 1.9, 1.9), C(0, 2.1, -0.78) * A(0, pi / 2, 0), rgb(250, 242, 222))
		part(m, "block", V(1.3, 3.2, 0.12), C(0, -0.8, -0.8), rgb(40, 32, 44))
		part(m, "block", V(0.1, 2.2, 0.1), C(0, -0.4, -0.9), rgb(246, 206, 110))
		part(m, "ball", V(0.8, 0.8, 0.2), C(0, -1.6, -0.92), rgb(246, 206, 110))
		local h = part(m, "block", V(0.12, 0.8, 0.08), C(0, 2.4, -0.92), rgb(50, 42, 52))
		h.Name = "Hand"
	end,
}
build.light = {
	1.1,
	function(m: Model)
		part(m, "rod", V(1.2, 0.9, 0.9), C(0, -0.5, 0) * A(0, 0, pi / 2), rgb(250, 240, 220))
		local b = part(m, "ball", V(2.4, 1.6, 2.4), C(0, 0.4, 0), rgb(255, 176, 120), NEON)
		for i = 0, 4 do
			local a = i / 5 * 2 * pi
			part(
				m,
				"ball",
				V(0.45, 0.35, 0.45),
				C(math.cos(a) * 0.8, 0.85, math.sin(a) * 0.8),
				rgb(255, 240, 220),
				NEON
			)
		end
		Make.light(b, rgb(255, 180, 120), 1.2, 14)
	end,
}
for id, b in build do
	Things.size[id] = b[1]
end

function Things.build(id: string): Model
	local m = Make.figure(id)
	build[id][2](m)
	return m
end

return Things
