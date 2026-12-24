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
