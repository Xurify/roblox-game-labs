--!strict
--!native
--[[ Marks: the sign of each home as a small carved relief, two studs wide, in the XY plane, looking along +Z.
Colours and names of the marks come from shared/Town. ]]
local Client = script.Parent.Parent.Parent
local Mesh = require(Client.Kit.Mesh)

local Marks = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
type B = Mesh.Builder

local GREEN, INK = c(86, 146, 66), c(74, 46, 40)

local DRAW: { [string]: (b: B, at: CFrame) -> () } = {
	carrot = function(b, at)
		local tip = at * ang(0, 0, -0.5)
		b:loft({
			Mesh.ring(tip * cf(0, -0.98, 0) * ang(pi / 2, 0, 0), 0.05, 0.05, 14),
			Mesh.ring(tip * cf(0, -0.5, 0) * ang(pi / 2, 0, 0), 0.36, 0.22, 14),
			Mesh.ring(tip * cf(0, 0.05, 0) * ang(pi / 2, 0, 0), 0.7, 0.32, 14),
			Mesh.ring(tip * cf(0, 0.34, 0) * ang(pi / 2, 0, 0), 0.8, 0.34, 14),
			Mesh.ring(tip * cf(0, 0.42, 0) * ang(pi / 2, 0, 0), 0.5, 0.2, 14),
		}, c(238, 122, 44))
		for i, x in { -0.16, 0.14, -0.06 } do
			b:box(v3(0.3, 0.05, 0.06), 0.02, tip * cf(x, 0.16 - i * 0.24, 0.16), c(196, 88, 34))
		end
		for i = -2, 2 do
			b:tube(
				Mesh.curve({
					tip * v3(0, 0.36, 0.02),
					tip * v3(i * 0.16, 0.72, 0.06),
					tip * v3(i * 0.3, 1.02 - math.abs(i) * 0.1, 0.02),
				}, 3),
				function(t)
					return 0.05 + sin(t * pi) * 0.07
				end,
				6,
				if i % 2 == 0 then GREEN else c(112, 170, 80)
			)
		end
	end,
	apple = function(b, at)
		b:blob(v3(1.5, 1.38, 0.46), 3, at * cf(0, -0.12, 0), c(206, 56, 46), function(d)
			return 1 - math.max(0, d.Y) ^ 6 * 0.3 + math.abs(d.X) * 0.06
		end)
		b:blob(v3(0.3, 0.42, 0.1), 1, at * cf(-0.38, 0.1, 0.2) * ang(0, 0, 0.4), c(244, 178, 140))
		b:tube(
			Mesh.curve({ at * v3(0, 0.42, 0.05), at * v3(0.04, 0.7, 0.06), at * v3(0.16, 0.94, 0.05) }, 3),
			0.06,
			6,
			INK
		)
		b:blob(v3(0.7, 0.32, 0.12), 2, at * cf(0.42, 0.72, 0.08) * ang(0, 0, 0.45), GREEN)
	end,
	star = function(b, at)
		local pts = {}
		for i = 0, 9 do
			local a = pi / 2 + i / 10 * 2 * pi
			local r = if i % 2 == 0 then 1 else 0.5
			pts[i + 1] = v2(cos(a) * r, sin(a) * r)
		end
		b:extrude(pts, 0.34, 0.16, at, c(250, 190, 62))
		b:extrude(pts, 0.36, 0.1, at * CFrame.new(0, 0, 0.02) * ang(0, 0, pi / 5), c(236, 158, 44))
	end,
	candle = function(b, at)
		b:lathe({ v2(0, -0.86), v2(0.8, -0.86), v2(0.86, -0.7), v2(0.3, -0.62) }, 18, at, c(232, 176, 84))
		b:lathe({ v2(0.3, -0.66), v2(0.3, 0.3), v2(0.22, 0.36), v2(0, 0.34) }, 14, at, c(252, 240, 214))
		b:tube({ at * v3(0.24, 0.3, 0.12), at * v3(0.3, -0.06, 0.16) }, 0.08, 6, c(252, 240, 214))
		b:lathe({ v2(0, 0.36), v2(0.2, 0.52), v2(0.22, 0.66), v2(0.08, 0.94), v2(0, 1.04) }, 12, at, c(250, 160, 58))
	end,
	anchor = function(b, at)
		local col = c(58, 96, 124)
		b:box(v3(0.22, 1.5, 0.2), 0.05, at * cf(0, -0.1, 0), col)
		b:box(v3(0.84, 0.18, 0.2), 0.05, at * cf(0, 0.42, 0), col)
		local ring, arc = {}, {}
		for i = 0, 14 do
			local a = i / 14 * 2 * pi
			ring[i + 1] = at * v3(cos(a) * 0.19, 0.78 + sin(a) * 0.19, 0)
		end
		for i = 0, 12 do
			local a = pi + i / 12 * pi
			arc[i + 1] = at * v3(cos(a) * 0.78, -0.18 + sin(a) * 0.7, 0)
		end
		b:tube(ring, 0.07, 6, col)
		b:tube(arc, 0.11, 7, col)
		for _, e in { -1, 1 } do
			b:extrude({ v2(-0.24, -0.1), v2(0.24, -0.1), v2(0, 0.3) }, 0.2, 0.04, at * cf(e * 0.78, -0.12, 0), col)
		end
	end,
	kite = function(b, at)
		local up = at * ang(0, 0, -0.35)
		b:extrude({ v2(0, 1), v2(-0.66, 0.24), v2(0, 0.24) }, 0.24, 0.05, up, c(226, 92, 82))
		b:extrude({ v2(0, 1), v2(0, 0.24), v2(0.66, 0.24) }, 0.24, 0.05, up, c(250, 196, 84))
		b:extrude({ v2(-0.66, 0.24), v2(0, -0.72), v2(0, 0.24) }, 0.24, 0.05, up, c(250, 196, 84))
		b:extrude({ v2(0.66, 0.24), v2(0, 0.24), v2(0, -0.72) }, 0.24, 0.05, up, c(226, 92, 82))
		b:tube(
			Mesh.curve(
				{ up * v3(0, -0.7, 0), up * v3(0.24, -0.96, 0), up * v3(0, -1.16, 0), up * v3(0.2, -1.36, 0) },
				4
			),
			0.05,
			5,
			INK
		)
	end,
	key = function(b, at)
		local col, up = c(238, 178, 66), at * ang(0, 0, -0.6)
		local ring = {}
		for i = 0, 16 do
			local a = i / 16 * 2 * pi
			ring[i + 1] = up * v3(cos(a) * 0.36, 0.58 + sin(a) * 0.36, 0)
		end
		b:tube(ring, 0.13, 8, col)
		b:box(v3(0.22, 1.24, 0.22), 0.06, up * cf(0, -0.36, 0), col)
		b:box(v3(0.44, 0.2, 0.2), 0.05, up * cf(0.26, -0.84, 0), col)
		b:box(v3(0.34, 0.18, 0.2), 0.05, up * cf(0.22, -0.5, 0), col)
	end,
	acorn = function(b, at)
		b:lathe(
			{ v2(0, -0.96), v2(0.12, -0.84), v2(0.44, -0.5), v2(0.58, -0.08), v2(0.56, 0.12) },
			18,
			at * CFrame.new(0, 0, 0) * ang(0, 0, 0.2),
			c(214, 140, 66)
		)
		b:lathe(
			{ v2(0.5, 0), v2(0.74, 0.06), v2(0.68, 0.34), v2(0.36, 0.6), v2(0, 0.66) },
			18,
			at * ang(0, 0, 0.2),
			c(132, 86, 54)
		)
		b:tube({ at * v3(-0.12, 0.6, 0), at * v3(-0.24, 0.96, 0) }, 0.08, 6, INK)
		b:blob(v3(0.66, 0.3, 0.12), 2, at * cf(0.26, 0.8, 0.06) * ang(0, 0, 0.3), GREEN)
	end,
	bell = function(b, at)
		b:lathe({
			v2(0, -0.6),
			v2(0.7, -0.6),
			v2(0.78, -0.5),
			v2(0.56, -0.24),
			v2(0.48, 0.24),
			v2(0.36, 0.56),
			v2(0, 0.68),
		}, 20, at, c(240, 176, 62))
		b:lathe({ v2(0.74, -0.46), v2(0.8, -0.42), v2(0.66, -0.3) }, 20, at, c(204, 128, 44))
		b:blob(v3(0.36, 0.36, 0.36), 2, at * cf(0, -0.68, 0), c(176, 92, 52))
		local ring = {}
		for i = 0, 12 do
			local a = i / 12 * 2 * pi
			ring[i + 1] = at * v3(cos(a) * 0.17, 0.8 + sin(a) * 0.17, 0)
		end
		b:tube(ring, 0.06, 6, c(204, 128, 44))
	end,
	cheese = function(b, at)
		b:extrude({ v2(-0.9, -0.62), v2(0.9, -0.62), v2(0.9, 0.62), v2(-0.9, -0.02) }, 0.5, 0.08, at, c(246, 196, 82))
		for _, h in { { -0.4, -0.3, 0.3 }, { 0.2, -0.16, 0.36 }, { 0.6, -0.42, 0.22 }, { 0.62, 0.26, 0.24 } } do
			b:blob(v3(h[3], h[3], 0.1), 2, at * cf(h[1], h[2], 0.24), c(214, 148, 50))
		end
	end,
	moon = function(b, at)
		-- fat in the middle, round at both ends
		local arc = {}
		for i = 0, 18 do
			local a = pi * (0.36 + i / 18 * 1.28)
			arc[i + 1] = at * v3(0.24 + cos(a) * 0.72, sin(a) * 0.76, 0)
		end
		b:tube(arc, function(t)
			return 0.07 + 0.22 * sin(t * pi)
		end, 12, c(248, 208, 100))
		local pts = {}
		for i = 0, 9 do
			local a = pi / 2 + i / 10 * 2 * pi
			local r = if i % 2 == 0 then 0.3 else 0.15
			pts[i + 1] = v2(cos(a) * r, sin(a) * r)
		end
		b:extrude(pts, 0.2, 0.06, at * cf(0.44, 0.1, 0), c(255, 236, 170))
	end,
	leaf = function(b, at)
		local up = at * ang(0, 0, -0.6)
		b:blob(v3(1.16, 1.8, 0.3), 3, up * cf(0, 0.1, 0), GREEN, function(d)
			return 1 - 0.24 * math.abs(d.Y) ^ 3
		end)
		b:tube(
			{ up * v3(0, -1.1, 0), up * v3(0, -0.6, 0.12), up * v3(0, 0.2, 0.17), up * v3(0, 0.8, 0.1) },
			0.05,
			6,
			c(212, 230, 160)
		)
		for _, y in { -0.3, 0.05, 0.38 } do
			for _, e in { -1, 1 } do
				b:tube({ up * v3(0, y, 0.17), up * v3(e * 0.34, y + 0.24, 0.12) }, 0.035, 5, c(212, 230, 160))
			end
		end
	end,
	daisy = function(b, at)
		for i = 0, 8 do
			local out = at * ang(0, 0, i / 9 * 2 * pi)
			b:blob(v3(0.42, 0.68, 0.2), 2, out * cf(0, 0.58, 0) * ang(0.12, 0, 0), c(255, 246, 232))
		end
		b:blob(v3(0.62, 0.62, 0.34), 3, at * cf(0, 0, 0.1), c(242, 184, 66))
	end,
	bread = function(b, at)
		b:blob(v3(1.8, 1.0, 0.5), 3, at * cf(0, -0.1, 0), c(214, 146, 74), function(d)
			return 1 + math.max(0, d.Y) * 0.1 * sin(d.X * 9 + 1.5)
		end)
		for i = -1, 1 do
			b:tube(
				{ at * v3(i * 0.46 - 0.12, 0.24, 0.17), at * v3(i * 0.46 + 0.12, -0.04, 0.25) },
				0.06,
				6,
				c(250, 214, 150)
			)
		end
	end,
	shell = function(b, at)
		for i = -2, 2 do
			local ray = at * cf(0, -0.7, 0) * ang(0, 0, -i * 0.38)
			b:blob(
				v3(0.44, 1.5 - math.abs(i) * 0.12, 0.34),
				2,
				ray * cf(0, 0.72, 0),
				if i % 2 == 0 then c(250, 190, 168) else c(238, 158, 140)
			)
		end
		b:box(v3(0.7, 0.26, 0.3), 0.08, at * cf(0, -0.72, 0), c(238, 158, 140))
	end,
	clock = function(b, at)
		local face = at * ang(pi / 2, 0, 0)
		b:lathe({ v2(0, -0.14), v2(0.9, -0.14), v2(0.94, 0), v2(0.86, 0.16), v2(0.76, 0.1) }, 24, face, c(214, 156, 70))
		b:lathe({ v2(0.76, 0.09), v2(0, 0.1) }, 24, face, c(255, 246, 224))
		b:box(v3(0.1, 0.56, 0.06), 0.02, at * cf(0, 0.24, 0.13), INK)
		b:box(v3(0.4, 0.1, 0.06), 0.02, at * cf(0.16, 0, 0.15), INK)
	end,
	mitten = function(b, at)
		b:blob(v3(1.06, 1.6, 0.42), 3, at * cf(0.1, 0.16, 0), c(226, 112, 94))
		b:blob(v3(0.44, 0.92, 0.36), 2, at * cf(-0.4, 0.02, 0) * ang(0, 0, 0.7), c(226, 112, 94))
		b:box(v3(0.98, 0.42, 0.48), 0.12, at * cf(0.1, -0.56, 0), c(255, 240, 214))
	end,
	lantern = function(b, at)
		b:box(v3(0.9, 0.18, 0.4), 0.06, at * cf(0, -0.78, 0), INK)
		b:lathe({ v2(0.3, -0.7), v2(0.46, -0.3), v2(0.46, 0.1), v2(0.3, 0.42) }, 12, at, c(255, 208, 110))
		for _, x in { -0.42, 0, 0.42 } do
			b:tube({ at * v3(x * 0.8, -0.7, 0.3), at * v3(x, -0.1, 0.42), at * v3(x * 0.7, 0.42, 0.26) }, 0.045, 5, INK)
		end
		b:lathe({ v2(0.52, 0.4), v2(0.3, 0.6), v2(0.12, 0.72), v2(0, 0.74) }, 12, at, INK)
		local ring = {}
		for k = 0, 12 do
			local a = k / 12 * pi
			ring[k + 1] = at * v3(cos(a) * 0.24, 0.7 + sin(a) * 0.3, 0)
		end
		b:tube(ring, 0.05, 5, INK)
	end,
}

function Marks.draw(name: string, b: B, at: CFrame)
	local d = DRAW[name]
	if d then
		d(b, at)
	else
		b:blob(v3(1.3, 1.3, 0.4), 2, at, c(246, 206, 120))
	end
end
-- how a mark is carved: for House.leaf
function Marks.of(name: string): (b: B, at: CFrame) -> ()
	return function(b, at)
		Marks.draw(name, b, at)
	end
end

return Marks
