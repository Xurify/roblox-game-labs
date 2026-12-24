--!strict
--!native
-- Things the wind has taken from somebody's garden. They overtake the bus, turning slowly, as if they knew where they are going.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(script.Parent.Parent.Road.Kit.Carve)

local Things = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin = math.pi, math.cos, math.sin
type B = Carve.Builder

local RED, CREAM, BLUE, WOOD, TIN = c(222, 84, 66), c(252, 234, 202), c(96, 142, 176), c(186, 124, 82), c(176, 182, 196)

local function tub(): B
	local b = Mesh.new()
	-- a bath on four feet, and the duck has not noticed anything
	b:loft({
		Mesh.ring(cf(0, 0.6, 0) * ang(pi / 2, 0, 0), 3, 5.4, 20, 3),
		Mesh.ring(cf(0, 1.8, 0) * ang(pi / 2, 0, 0), 4.2, 7.4, 20, 3),
		Mesh.ring(cf(0, 3.4, 0) * ang(pi / 2, 0, 0), 4.7, 8.2, 20, 3),
		Mesh.ring(cf(0, 3.7, 0) * ang(pi / 2, 0, 0), 5.2, 8.8, 20, 3),
		Mesh.ring(cf(0, 3.7, 0) * ang(pi / 2, 0, 0), 4.2, 7.6, 20, 3),
		Mesh.ring(cf(0, 3, 0) * ang(pi / 2, 0, 0), 4, 7.2, 20, 3),
	}, CREAM)
	for _, x in { -1.3, 1.3 } do
		for _, z in { -2.2, 2.2 } do
			b:blob(v3(0.9, 1.1, 0.9), 1, cf(x, 0.3, z), c(226, 178, 90))
		end
	end
	for i = 0, 9 do
		b:blob(Vector3.one * (0.9 + i % 3 * 0.4), 1, cf(sin(i * 2.2) * 1.4, 3.3, -2.8 + i * 0.6), c(236, 246, 255))
	end
	b:blob(v3(1.5, 1.2, 1.9), 2, cf(0, 4.2, 0.4), c(250, 200, 72))
	b:blob(Vector3.one * 1.1, 2, cf(0, 5.1, -0.3), c(250, 200, 72))
	b:box(v3(0.5, 0.2, 0.5), 0.06, cf(0, 5, -0.95), c(236, 124, 58))
	return b
end
local function umbrella(): B
	local b = Mesh.new()
	-- turned inside out
	for i = 0, 7 do
		local a0, a1 = i / 8 * pi * 2, (i + 1) / 8 * pi * 2
		local col = if i % 2 == 0 then RED else CREAM
		local mid = v3(0, 0, 0)
		local p, q = v3(cos(a0) * 2.7, 1.7, sin(a0) * 2.7), v3(cos(a1) * 2.7, 1.7, sin(a1) * 2.7)
		local x, y, z = b:vert(mid, col), b:vert(p, col), b:vert(q, col)
		b:tri(x, y, z)
		b:tri(y, x, z)
		b:tube({ mid, p + v3(0, 0.2, 0) }, 0.06, 4, TIN)
	end
	b:tube(Mesh.curve({ v3(0, 0.4, 0), v3(0, -3.4, 0), v3(0.5, -4, 0), v3(0.9, -3.5, 0) }, 4), 0.13, 6, WOOD)
	return b
end
local function bucket(): B
	local b = Mesh.new()
	b:lathe({ v2(1, 0), v2(1.4, 2.4), v2(1.55, 2.5), v2(1.25, 2.5), v2(0.9, 0.2), v2(0, 0.2) }, 14, nil, BLUE)
	local arc = {}
	for i = 0, 8 do
		arc[i + 1] = v3(cos(i / 8 * pi) * 1.45, 2.4 + sin(i / 8 * pi) * 1.5, 0.2)
	end
	b:tube(arc, 0.08, 5, TIN)
	return b
end
local function shirt(): B
	local b = Mesh.new()
	b:extrude({ v2(-1.6, -3.6), v2(1.6, -3.6), v2(1.7, 0), v2(-1.7, 0) }, 0.4, 0.14, nil, c(240, 178, 78))
	for _, s in { -1, 1 } do
		b:box(v3(2.6, 1.1, 0.4), 0.14, cf(s * 2.5, -0.1, 0) * ang(0, 0, s * 0.5), c(240, 178, 78))
	end
	for i = 0, 3 do
		b:blob(Vector3.one * 0.26, 1, cf(0, -0.6 - i * 0.8, -0.22), CREAM)
	end
	return b
end
local function door(): B
	local b = Mesh.new()
	b:box(v3(3.4, 7, 0.4), 0.1, nil, c(92, 152, 148))
	for _, y in { -1.7, 1.6 } do
		for _, s in { -1, 1 } do
			b:box(v3(1.1, 2.4, 0.5), 0.08, cf(s * 0.75, y, 0), c(74, 126, 126))
		end
	end
	b:blob(Vector3.one * 0.4, 1, cf(1.3, 0, -0.35), c(240, 196, 92))
	b:box(v3(1.5, 0.4, 0.5), 0.05, cf(0, 0, -0.1), c(240, 196, 92))
	return b
end
local function chair(): B
	local b = Mesh.new()
	b:box(v3(2.4, 0.3, 2.4), 0.1, nil, WOOD)
	for _, x in { -1, 1 } do
		b:tube({ v3(x, 0, -1), v3(x * 1.1, -2.2, -1.1) }, 0.15, 6, WOOD)
		b:tube({ v3(x, -2.2, 1.1), v3(x, 0, 1), v3(x * 1.05, 2.8, 1.3) }, 0.15, 6, WOOD)
	end
	for i = 0, 2 do
		b:box(v3(2.2, 0.5, 0.18), 0.05, cf(0, 0.9 + i * 0.85, 1.1 + i * 0.08), c(212, 148, 98))
	end
	return b
end
local function hat(): B
	local b = Mesh.new()
	b:lathe(
		{ v2(2.2, 0), v2(2.3, 0.14), v2(1.15, 0.3), v2(1.05, 1.3), v2(0.7, 1.6), v2(0, 1.6) },
		18,
		nil,
		c(238, 206, 128)
	)
	b:lathe({ v2(1.18, 0.3), v2(1.16, 0.62), v2(1.1, 0.64) }, 18, nil, RED)
	return b
end
local function vane(): B
	-- the cock from the church tower, still pointing the way
	local b = Mesh.new()
	local gold = c(240, 192, 88)
	b:tube({ v3(-2.6, 0, 0), v3(2.6, 0, 0) }, 0.12, 5, gold)
	b:extrude({ v2(-0.6, -0.7), v2(0.7, 0), v2(-0.6, 0.7) }, 0.2, 0.05, cf(3, 0, 0), gold)
	b:blob(v3(2.2, 1.5, 0.5), 2, cf(0, 1.2, 0), gold)
	b:blob(v3(0.9, 1, 0.45), 1, cf(1.1, 2.1, 0), gold)
	b:blob(v3(0.5, 0.6, 0.3), 1, cf(1.1, 2.8, 0), RED)
	for i = 0, 2 do
		b:tube(
			Mesh.curve({ v3(-0.8, 1.4, 0), v3(-1.7, 2 + i * 0.5, 0), v3(-2.2 - i * 0.1, 1.2 + i * 0.7, 0) }, 4),
			0.2,
			5,
			gold
		)
	end
	b:tube({ v3(0, 1, 0), v3(0, -1.6, 0) }, 0.12, 5, gold)
	return b
end
local function paper(): B
	local b = Mesh.new()
	for i = 0, 1 do
		local s = i * 2 - 1
		local p = { v3(0, 0, -1.6), v3(s * 2.2, 0.7, -1.5), v3(s * 2.2, 0.8, 1.6), v3(0, 0, 1.5) }
		for _, side in { 1, -1 } do
			local ids = {}
			for k, q in p do
				ids[k] = b:vert(q, CREAM)
			end
			Carve.face(b, ids[1], ids[2], ids[3], ids[4], v3(0, side, 0))
		end
		for k = 0, 4 do
			b:box(v3(1.4, 0.03, 0.14), 0.01, cf(s * 1.15, 0.46, -1.1 + k * 0.5) * ang(0, 0, s * 0.32), c(120, 104, 112))
		end
	end
	return b
end

Things.LIST = { tub, umbrella, bucket, shirt, door, chair, hat, vane, paper } :: { () -> B }

-- autumn leaves, a small picture for the particles
return Things
