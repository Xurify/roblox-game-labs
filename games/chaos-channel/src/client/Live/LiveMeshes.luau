--!strict
-- Things that appear during a show: prize trunks, disasters and the flying line.
local Client = script.Parent.Parent
local Mesh = require(Client:WaitForChild("Kit", 10):WaitForChild("Mesh", 10))
local P = require(Client:WaitForChild("Palette", 10))

local LiveMeshes = {}
type B = typeof(Mesh.new())
local V3, V2, CF, ANG = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi = math.pi
local rgb = Color3.fromRGB

local function star(r: number): { Vector2 }
	local o = {}
	for i = 0, 9 do
		local a = pi / 2 + i * pi / 5
		local k = if i % 2 == 0 then r else r * 0.45
		o[i + 1] = V2(math.cos(a) * k, math.sin(a) * k)
	end
	return o
end

-- origin on the ground
local function trunk(): B
	local b = Mesh.new()
	b:box(V3(3.7, 1.7, 2.5), 0.16, CF(0, 0.95, 0), P.Mustard)
	for _, x in { -1.42, 1.42 } do
		b:box(V3(0.44, 1.82, 2.64), 0.08, CF(x, 0.95, 0), P.Tomato)
	end
	b:box(V3(3.86, 0.24, 2.66), 0.08, CF(0, 0.2, 0), P.Chocolate)
	b:box(V3(3.86, 0.2, 2.66), 0.08, CF(0, 1.72, 0), P.Cream)
	b:extrude(star(0.62), 0.16, 0.05, CF(0, 0.95, -1.3), P.Cream)
	for _, x in { -1.5, 1.5 } do
		for _, z in { -0.9, 0.9 } do
			b:blob(V3(0.5, 0.36, 0.5), 1, CF(x, 0.08, z), P.ChocolateDark)
		end
	end
	return b
end
-- origin on the hinge (back top edge); lid reaches towards -Z
local function trunkLid(): B
	local b = Mesh.new()
	local rings = {}
	for i = 0, 1 do
		local pts = {}
		for k = 0, 10 do
			local a = k / 10 * pi
			pts[k + 1] = V3((i * 2 - 1) * 1.86, math.sin(a) * 0.86, -1.27 + math.cos(a) * 1.27)
		end
		rings[i + 1] = pts
	end
	local function band(x0: number, x1: number, r: number, color: Color3)
		local a, c = {}, {}
		for k = 0, 12 do
			local t = k / 12 * pi
			local q = V3(0, math.sin(t) * 0.84 * r, -1.27 + math.cos(t) * 1.27 * r)
			a[k + 1] = q + V3(x0, 0, 0)
			c[k + 1] = q + V3(x1, 0, 0)
		end
		b:loft({ c, a }, color, true, true)
	end
	band(-1.84, 1.84, 1, P.Mustard)
	band(-1.64, -1.2, 1.06, P.Tomato)
	band(1.2, 1.64, 1.06, P.Tomato)
	b:box(V3(0.7, 0.6, 0.22), 0.08, CF(0, 0.02, -2.6), P.Cream)
	return b
end
-- both halves together, for the interface
local function prizeTrunk(): B
	local b = trunk()
	b:add(trunkLid(), CF(0, 1.8, 1.27))
	return b
end
-- glittering heap seen when the lid is up
local function loot(): B
	local b = Mesh.new()
	local rng = Random.new(5)
	b:blob(V3(3.1, 0.9, 1.9), 2, CF(0, 1.62, 0), P.Light)
	for _ = 1, 14 do
		b:box(
			V3(0.5, 0.14, 0.5),
			0.05,
			CF(rng:NextNumber(-1.3, 1.3), 2, rng:NextNumber(-0.7, 0.7))
				* ANG(rng:NextNumber(-1, 1), rng:NextNumber(0, 6), rng:NextNumber(-1, 1)),
			({ P.Mustard, P.Tomato, P.Teal, P.Cream })[rng:NextInteger(1, 4)]
		)
	end
	return b
end

local function peel(): B
	local b = Mesh.new()
	for i = 0, 3 do
		local a = i * pi / 2 + 0.3
		local d = V3(math.cos(a), 0, math.sin(a))
		b:tube(
			Mesh.curve(
				{ V3(0, 1.1, 0), d * 0.7 + V3(0, 0.75, 0), d * 1.35 + V3(0, 0.18, 0), d * 1.95 + V3(0, 0.12, 0) },
				4
			),
			function(t: number): number
				return 0.36 * (1 - t * 0.75) + 0.03
			end,
			7,
			P.Mustard
		)
	end
	b:tube({ V3(0, 0.9, 0), V3(0.05, 1.35, 0), V3(0.2, 1.75, 0.05) }, 0.17, 7, P.MustardDark)
	b:blob(V3(0.36, 0.3, 0.36), 1, CF(0.22, 1.8, 0.05), P.Chocolate)
	return b
end

-- papier-mache space rock, one stud radius
local function rock(): B
	local b = Mesh.new()
	b:blob(V3(2, 1.8, 2), 3, nil, rgb(150, 84, 58), Mesh.rough(0.22, 1.7, 4))
	for i = 1, 6 do
		local a = i * 2.4
		local d = V3(math.cos(a), math.sin(i * 1.3) * 0.7, math.sin(a)).Unit
		b:blob(V3(0.6, 0.6, 0.6), 1, CF(d * 0.78), if i % 2 == 0 then P.Orange else P.Mustard)
	end
	return b
end
local function chunk(): B
	local b = Mesh.new()
	b:blob(V3(1, 0.8, 0.9), 1, nil, rgb(170, 92, 58), Mesh.rough(0.3, 1.9, 9))
	return b
end

-- flat bullseye, one stud radius
local function bullseye(): B
	local b = Mesh.new()
	local rr = { 1, 0.86, 0.68, 0.5, 0.32, 0.16 }
	local cc = { P.Tomato, P.Cream, P.Tomato, P.Cream, P.Tomato, P.Cream }
	local prof, cols = {}, {}
	for i, r in rr do
		table.insert(prof, V2(r, 0))
		table.insert(cols, cc[i])
		table.insert(prof, V2(rr[i + 1] or 0, 0))
		table.insert(cols, cc[i])
	end
	b:lathe(prof, 40, nil, cols)
	return b
end
local function hoop(): B
	local b = Mesh.new()
	b:lathe({ V2(1, 0), V2(1, 0.06), V2(0.86, 0.08), V2(0.84, 0) }, 40, nil, P.Cream)
	return b
end

local function parachute(): B
	local b = Mesh.new()
	local n = 12
	for i = 0, n - 1 do
		local col = ({ P.Tomato, P.Cream, P.Teal, P.Cream })[i % 4 + 1]
		local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
		local prev: { number }? = nil
		for k = 0, 6 do
			local t = k / 6 * pi * 0.52
			local r, y = math.sin(t) * 7, math.cos(t) * 5 + 9
			local function at(a: number): number
				return b:vert(V3(math.cos(a) * r, y, math.sin(a) * r), col)
			end
			local v0, vm, v1 =
				at(a0),
				b:vert(V3(math.cos((a0 + a1) / 2) * r * 1.03, y + 0.2, math.sin((a0 + a1) / 2) * r * 1.03), col),
				at(a1)
			if prev then
				b:quad(prev[1], prev[2], vm, v0)
				b:quad(prev[2], prev[3], v1, vm)
				b:quad(v0, vm, prev[2], prev[1])
				b:quad(vm, v1, prev[3], prev[2])
			end
			prev = { v0, vm, v1 }
		end
		if i % 2 == 0 then
			b:tube({ V3(math.cos(a0) * 6.9, 8.8, math.sin(a0) * 6.9), V3(0, 3.4, 0) }, 0.05, 4, P.CreamDark)
		end
	end
	return b
end
local function hamper(): B
	local b = Mesh.new()
	b:box(V3(5, 3.6, 5), 0.3, CF(0, 1.9, 0), P.Teal)
	for i = -1, 1 do
		b:box(V3(5.1, 0.34, 5.1), 0.08, CF(0, 1.9 + i * 1.1, 0), P.Cream)
	end
	b:box(V3(1.1, 3.7, 5.2), 0.1, CF(0, 1.9, 0), P.Tomato)
	b:box(V3(5.2, 3.7, 1.1), 0.1, CF(0, 1.9, 0), P.Tomato)
	for i = 0, 3 do
		b:extrude(star(1), 0.2, 0.05, ANG(0, i * pi / 2, 0) * CF(0, 1.9, -2.66), P.Mustard)
	end
	return b
end

-- hazard rope fence, unit radius 10 and inward facing, 9 tall
local function fence(): B
	local b = Mesh.new()
	local n = 72
	for i = 0, n - 1 do
		local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
		local col = if i % 2 == 0 then P.Tomato else P.Cream
		local function at(a: number, y: number, r: number): number
			return b:vert(V3(math.cos(a) * r, y, math.sin(a) * r), col)
		end
		b:quad(at(a0, 0, 10), at(a1, 0, 10), at(a1, 9, 10), at(a0, 9, 10))
		b:quad(at(a1, 0, 10), at(a0, 0, 10), at(a0, 9, 10), at(a1, 9, 10))
	end
	return b
end
local function kerb(): B
	local b = Mesh.new()
	b:lathe({ V2(10.03, 0), V2(10.03, 0.5), V2(9.97, 0.5), V2(9.97, 0) }, 96, nil, P.Light)
	return b
end

-- flat pentagon confetti / prize star
local function starToken(): B
	local b = Mesh.new()
	b:extrude(star(1), 0.34, 0.12, nil, P.Mustard)
	return b
end
local function balloon(): B
	local b = Mesh.new()
	b:blob(V3(2, 2.4, 2), 3, CF(0, 0, 0), Color3.new(1, 1, 1))
	b:blob(V3(0.3, 0.3, 0.3), 1, CF(0, -1.25, 0), Color3.new(1, 1, 1))
	return b
end
local function plank(): B
	local b = Mesh.new()
	b:box(V3(2.6, 0.36, 0.7), 0.08, CF(0, 0.2, 0.2), P.Walnut)
	b:box(V3(2.6, 0.36, 0.7), 0.08, CF(0, 0.5, -0.1) * ANG(0, 0.5, 0), P.MustardDark)
	return b
end
local function tape(): B
	local b = Mesh.new()
	b:lathe({ V2(0.9, -0.4), V2(1.1, -0.3), V2(1.1, 0.3), V2(0.9, 0.4), V2(0.5, 0.4), V2(0.5, -0.4) }, 22, nil, {
		P.TealDark,
		P.Teal,
		P.Teal,
		P.TealDark,
		P.Cream,
		P.Cream,
	})
	return b
end
local function dinner(): B
	local b = Mesh.new()
	b:box(V3(2.6, 0.24, 1.9), 0.1, CF(0, 0, 0), rgb(200, 196, 190))
	b:box(V3(1.2, 0.2, 0.8), 0.08, CF(-0.55, 0.14, 0.4), P.Tomato)
	b:blob(V3(1, 0.6, 0.8), 2, CF(0.66, 0.2, 0.38), P.Cream)
	b:blob(V3(1.4, 0.5, 0.7), 2, CF(-0.4, 0.18, -0.45), P.Walnut)
	b:blob(V3(0.8, 0.4, 0.6), 2, CF(0.75, 0.16, -0.45), P.Teal)
	return b
end

local function build(fn: () -> B, low: number?, smooth: number?, material: Enum.Material?): () -> MeshPart?
	return function()
		local b = fn()
		if low then
			b:shade({ low = low, high = 1.06, grain = 0.04, under = 0.3, tint = Color3.fromRGB(70, 40, 80) })
		end
		return b:build({ smooth = smooth or 42, material = material or Enum.Material.SmoothPlastic })
	end
end

LiveMeshes.jobs = {
	Trunk = build(trunk, 0.75),
	TrunkLid = build(trunkLid, 0.8),
	PrizeTrunk = build(prizeTrunk, 0.75),
	Loot = build(loot, 0.9),
	Peel = build(peel, 0.8),
	Rock = build(rock, 0.7, 50),
	Chunk = build(chunk, 0.8),
	Bullseye = build(bullseye),
	Hoop = build(hoop),
	Parachute = build(parachute, 0.85),
	Hamper = build(hamper, 0.75),
	Fence = build(fence),
	Kerb = build(kerb),
	StarToken = build(starToken, 0.8),
	Balloon = build(balloon, 0.75, 180),
	Plank = build(plank, 0.8),
	Tape = build(tape, 0.8),
	Dinner = build(dinner, 0.8),
} :: { [string]: () -> MeshPart? }

return LiveMeshes
