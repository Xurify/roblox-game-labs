--!strict
--!native
--[[ Shapes: what is carved for the yard of the depot: three houses, a lamp, and in one piece the walls, Lou's workshop, the
board and the benches; rings, tubs and what grows; puddles; far hills; and a tree from beside the road. Fourteen bakes, everything else is a copy. In the frame of the yard: y = 0 is the ground.
  Shapes.build() -> { house = { { body, glow } }, lamp = { body, glow }, yard = { body, glow }, green = { body }, water = { body },
                      far = { body }, tree = { body } }      yields ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Green = require(Client.Road.Hill.Green)
local Homes = require(Client.Road.Kit.Homes)
local Weave = require(Client.Road.Kit.Weave)
local Mesh = require(Client.Kit.Mesh)
local Brush = require(Client.Kit.Brush)
local DepotPlan = require(ReplicatedStorage.Shared.DepotPlan)
local Ground = require(script.Parent.Ground)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Shapes = {}
export type Pair = { body: MeshPart?, glow: MeshPart? }
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi = math.pi

local STONE, CAP = c(172, 148, 136), c(226, 204, 176)
local WOOD, DARK, IRON = c(158, 98, 62), c(98, 62, 48), c(66, 58, 78)
local GREEN, CREAM = c(38, 108, 92), c(246, 230, 200)
local WARM = c(255, 214, 140)

-- where a thing of the yard stands, in the frame of the yard with the ground at 0
local function at(frame: CFrame): CFrame
	return cf(0, -DepotPlan.GROUND, 0) * DepotPlan.ORIGIN:ToObjectSpace(frame)
end
Shapes.at = at

local function wall(b: Mesh.Builder)
	local X, Z0, Z1 = DepotPlan.X, DepotPlan.Z0, DepotPlan.Z1
	local rock = c(158, 134, 126)
	local function run(from: Vector3, to: Vector3)
		local long = (to - from).Magnitude
		local frame = CFrame.lookAt(from, to) * ang(0, pi / 2, 0) -- x runs along the wall
		b:box(v3(long, 5.4, 1.6), 0.1, frame * cf(long / 2, 2.7, 0), STONE)
		b:box(v3(long + 0.6, 0.5, 2.3), 0.14, frame * cf(long / 2, 5.6, 0), CAP)
		-- a darker foot, and stones that look out of the plaster: 60 studs of one colour were a brown bar
		b:box(v3(long, 1, 1.9), 0.08, frame * cf(long / 2, 0.5, 0), rock)
		for i = 1, math.floor(long / 3.4) do
			local k = math.noise(i * 1.7, long, 2)
			b:box(
				v3(1.2 + k, 0.5, 1.72),
				0.05,
				frame * cf(i * 3.4 + k * 2, 2 + (i * 7 % 5) * 0.62, 0),
				if i % 3 == 0 then CAP else rock:Lerp(STONE, 0.4)
			)
		end
		-- pillars, so that it is a wall and not a bar
		for i = 0, math.floor(long / 13) do
			local x = 1.4 + i * (long - 2.8) / math.floor(long / 13)
			b:box(v3(2, 6, 2.2), 0.14, frame * cf(x, 3, 0), rock)
			b:box(v3(2.6, 0.5, 2.8), 0.14, frame * cf(x, 6.2, 0), CAP)
		end
	end
	run(v3(-X, 0, Z0), v3(X, 0, Z0))
	run(v3(X, 0, Z0), v3(X, 0, Z1))
	run(v3(X, 0, Z1), v3(-X, 0, Z1))
	-- on this side is the gate: the buses go out there
	run(v3(-X, 0, Z1), v3(-X, 0, 14))
	run(v3(-X, 0, -10), v3(-X, 0, Z0))
	for _, z in { 14, -10 } do
		b:box(v3(2.6, 9, 2.6), 0.16, cf(-X, 4.5, z), STONE)
		b:box(v3(3.2, 0.7, 3.2), 0.16, cf(-X, 9.3, z), CAP)
	end
	for i = 0, 10 do
		b:box(v3(0.5, 7, 1.9), 0.08, cf(-X, 3.7, -7.6 + i * 1.96), if i % 2 == 0 then GREEN else c(44, 118, 100))
	end
	for _, y in { 1.6, 5.8 } do
		b:box(v3(0.9, 0.7, 21.6), 0.1, cf(-X + 0.35, y, 2), DARK)
	end
end

-- Lou's workshop: a low house of boards with a large door that stands open a hand wide, and light behind it
local function workshop(b: Mesh.Builder, g: Mesh.Builder)
	local f = at(DepotPlan.LOU) * ang(0, pi, 0) -- z looks into the yard
	local W, H = 32, 15
	b:box(v3(W, H, 9), 0.2, f * cf(0, H / 2, -5), c(196, 116, 78))
	for i = 0, 15 do
		b:box(v3(0.3, H - 1, 0.3), 0.06, f * cf(-W / 2 + 1 + i * 2, H / 2, -0.42), c(172, 98, 66))
	end
	b:box(v3(W + 0.8, 1.4, 9.8), 0.14, f * cf(0, 0.7, -5), STONE)
	-- roof
	for _, s in { -1, 1 } do
		b:box(v3(W + 3, 0.8, 8.4), 0.14, f * cf(0, H + 1.9, -5 + s * 3.2) * ang(s * 0.56, 0, 0), c(88, 70, 116))
	end
	b:box(v3(W + 3.4, 0.7, 1.2), 0.2, f * cf(0, H + 4.2, -5), c(70, 56, 96))
	b:box(v3(W, 4, 5), 0.1, f * cf(0, H + 1, -5), c(196, 116, 78))
	b:box(v3(2.4, 6, 2.4), 0.16, f * cf(10, H + 5, -6), c(196, 108, 76))
	-- the door: two leaves on a rail
	b:box(v3(17, 12.4, 0.5), 0.12, f * cf(0, 6.2, -0.3), DARK)
	g:box(v3(1.5, 10.6, 0.2), 0.02, f * cf(0, 5.5, 0.05), WARM)
	for _, s in { -1, 1 } do
		local leaf = f * cf(s * 4.1, 5.5, 0.5)
		b:box(v3(7, 10.8, 0.6), 0.1, leaf, GREEN)
		for _, y in { -4.6, 0, 4.6 } do
			b:box(v3(6.4, 0.9, 0.3), 0.08, leaf * cf(0, y, 0.36), CREAM)
		end
		b:box(v3(0.5, 2, 0.5), 0.12, leaf * cf(-s * 2.9, 0.2, 0.6), IRON)
	end
	b:box(v3(18, 0.6, 0.8), 0.12, f * cf(0, 11.5, 0.6), IRON)
	-- a lamp on a bent arm over the door: from everywhere in the yard one sees that somebody is in
	b:tube(
		Mesh.curve({ f * v3(0, 13.3, -0.4), f * v3(0, 14.2, 0.9), f * v3(0, 14.1, 2.2), f * v3(0, 13.4, 2.6) }, 4),
		0.16,
		7,
		IRON
	)
	b:lathe({ v2(0.3, 0.7), v2(0.5, 0.5), v2(1.5, 0), v2(1.35, 0), v2(0, 0.45) }, 16, f * cf(0, 12.8, 2.6), GREEN)
	g:blob(v3(0.95, 0.8, 0.95), 2, f * cf(0, 12.75, 2.6), WARM)
	-- a window on each side
	for _, x in { -12.2, 12.2 } do
		b:box(v3(5, 4.8, 0.5), 0.12, f * cf(x, 7, -0.2), CREAM)
		g:box(v3(4.1, 3.9, 0.2), 0.02, f * cf(x, 7, 0.02), WARM)
		b:box(v3(0.35, 4, 0.3), 0.05, f * cf(x, 7, 0.14), CREAM)
		b:box(v3(4.2, 0.35, 0.3), 0.05, f * cf(x, 7, 0.14), CREAM)
		b:box(v3(5.6, 0.5, 1.3), 0.1, f * cf(x, 4.3, 0.3), WOOD)
	end
	-- two tyres lean at the wall
	for i, x in { 12, 14.2 } do
		b:lathe(
			{ v2(0.9, -0.5), v2(1.7, -0.5), v2(1.9, 0), v2(1.7, 0.5), v2(0.9, 0.5), v2(0.9, -0.5) },
			20,
			f * cf(x - 24, 1.8, 0.9 + i * 0.1) * ang(pi / 2 - 0.2, 0, 0),
			c(58, 52, 66)
		)
	end
end

local function board(b: Mesh.Builder)
	local f = at(DepotPlan.BOARD) * ang(0, pi, 0)
	for _, x in { -6.6, 6.6 } do
		b:box(v3(0.9, 11.6, 0.9), 0.14, f * cf(x, 5.8, 0), DARK)
	end
	b:box(v3(13, 8.4, 0.5), 0.12, f * cf(0, 6.4, 0), WOOD)
	for _, y in { 2.3, 10.5 } do
		b:box(v3(14, 0.7, 1), 0.14, f * cf(0, y, 0.1), CREAM)
	end
	for _, s in { -1, 1 } do
		b:box(v3(16, 0.45, 2.2), 0.12, f * cf(0, 12, s * 0.85) * ang(s * 0.5, 0, 0), c(88, 70, 116))
	end
end
local function bench(b: Mesh.Builder, f: CFrame)
	for _, x in { -3.4, 3.4 } do
		b:box(v3(0.5, 1.7, 2), 0.1, f * cf(x, 0.85, 0), IRON)
		b:box(v3(0.5, 2.4, 0.4), 0.1, f * cf(x, 2.7, -1) * ang(-0.16, 0, 0), IRON)
	end
	for i = 0, 2 do
		b:box(v3(8.6, 0.32, 0.62), 0.1, f * cf(0, 1.85, 0.72 - i * 0.7), WOOD)
	end
	for i = 0, 1 do
		b:box(v3(8.6, 0.66, 0.3), 0.1, f * cf(0, 2.8 + i * 0.85, -0.92 - i * 0.13) * ang(-0.16, 0, 0), WOOD)
	end
end

-- rings of stones for the trees, tubs with flowers, and what Lou has put down beside his door
local function green(b: Mesh.Builder)
	for _, q in DepotPlan.TREES do
		b:lathe({ v2(3.4, 0), v2(3.4, 0.9), v2(3, 1.1), v2(2.6, 0.9), v2(2.6, 0.5), v2(0, 0.6) }, 18, cf(q), CAP)
	end
	for i, q in { v3(-8, 0, -49), v3(14, 0, -49), v3(63, 0, -8), v3(-62, 0, -44) } do
		b:lathe({ v2(1.5, 0), v2(1.8, 1.7), v2(1.6, 1.8), v2(1.5, 1.4), v2(0, 1.5) }, 14, cf(q), WOOD)
		b:lathe({ v2(1.7, 0.4), v2(1.78, 0.4), v2(1.82, 0.7), v2(1.72, 0.7) }, 14, cf(q), IRON)
		for k = 1, 9 do
			local turn, out = k * 2.4, 0.35 + (k % 3) * 0.42
			b:blob(
				v3(0.9, 0.8, 0.9),
				1,
				cf(q + v3(math.cos(turn) * out, 2.1 + (k % 2) * 0.3, math.sin(turn) * out)),
				if k % 3 == 0 then c(108, 128, 66) elseif i % 2 == 0 then c(214, 92, 70) else c(244, 196, 92)
			)
		end
	end
	local f = at(DepotPlan.LOU) * ang(0, pi, 0)
	for _, q in { { 13.4, 1.3, 1.9, 0.2 }, { 16.2, 1.1, 2.1, -0.3 }, { 14.6, 3.5, 1.9, 0.5 } } do
		local box = f * cf(q[1] - 1, q[2], q[3]) * ang(0, q[4], 0)
		b:box(v3(2.4, 2.1, 2.2), 0.1, box, WOOD)
		for _, y in { -0.7, 0, 0.7 } do
			b:box(v3(2.5, 0.12, 2.3), 0.03, box * cf(0, y, 0), DARK)
		end
	end
end

type Made = { house: { Pair }, lamp: Pair, yard: Pair, green: Pair, water: Pair, far: Pair, tree: Pair }
function Shapes.build(): Made
	local out: Made = { house = {}, lamp = {}, yard = {}, green = {}, water = {}, far = {}, tree = {} }
	local left = 0
	local function pair(into: Pair, name: string, b: Mesh.Builder, g: Mesh.Builder, of: string?)
		left += 2
		task.spawn(function()
			if name ~= "YardGreen" and of == nil then
				Brush.paint(b, { strokes = name ~= "YardHills" })
			end
			into.body = b:build({ name = name, smooth = 32, of = of })
			left -= 1
		end)
		task.spawn(function()
			local glow = if #g.f > 0
				then g:build({ name = name .. "Lit", material = Enum.Material.Neon, color = c(214, 158, 92) })
				else nil
			if glow then
				glow.CastShadow = false
			end
			into.glow = glow
			left -= 1
		end)
	end
	for i, n in { 1, 4, 3 } do
		out.house[i] = {}
		local b, g = Homes.house(Homes.PLANS[n])
		pair(out.house[i], "House" .. i, b, g)
	end
	pair(out.lamp, "YardLamp", Homes.lampPost())
	local b, g = Mesh.new(), Mesh.new()
	wall(b)
	board(b)
	for _, frame in DepotPlan.BENCHES do
		bench(b, at(frame) * ang(0, pi, 0))
	end
	workshop(b, g)
	b:shade({ low = 0.78, high = 1.06, under = 0.24, grain = 0.05 })
	pair(out.yard, "Yard", b, g)
	-- the engine takes 20,000 triangles for one piece at most
	local trees = Mesh.new()
	green(trees)
	trees:shade({ low = 0.72, high = 1.08, under = 0.3, grain = 0.05 })
	Ground.lay(trees)
	Ground.wet(trees)
	Ground.grow(trees)
	pair(out.green, "YardGreen", trees, Mesh.new())
	local water, far = Mesh.new(), Mesh.new()
	Ground.water(water)
	pair(out.water, "YardWater", water, Mesh.new(), "sweet")
	Ground.far(far)
	pair(out.far, "YardHills", far, Mesh.new())
	-- the same tree as on the hill road, with the same leaves
	left += 1
	task.spawn(function()
		local tree = Green.tree(2, Green.LEAVES[2], false)
			:build({ name = "YardTree", smooth = 60, of = "leaf", uv = 8 })
		local leaves = Weave.leaves()
		if tree then
			Surface.picture(tree, leaves)
		end
		out.tree.body = tree
		left -= 1
	end)
	while left > 0 do
		task.wait()
	end
	return out
end

Shapes.CHIMNEY = at(DepotPlan.LOU) * ang(0, pi, 0) * cf(10, 23.2, -6)

-- the houses round the yard: which one, where, and how it is turned
Shapes.HOUSES = {} :: { { n: number, at: CFrame } }
do
	local X, Z0, Z1 = DepotPlan.X, DepotPlan.Z0, DepotPlan.Z1
	for i, x in { -58, -40, -21, -3, 16, 35, 53 } do
		table.insert(Shapes.HOUSES, { n = (i * 2) % 3 + 1, at = cf(x, 0, Z1 + 12 + (i % 2) * 2) * ang(0, pi, 0) })
	end
	for i, x in { -52, -30, -8, 14, 36 } do
		table.insert(Shapes.HOUSES, { n = i % 3 + 1, at = cf(x, 0, Z0 - 12 - (i % 2) * 2) })
	end
	for i, z in { 28, 8 } do
		table.insert(Shapes.HOUSES, { n = i + 1, at = cf(X + 12, 0, z) * ang(0, -pi / 2, 0) })
	end
	for i, z in { 34, -24, -42 } do
		table.insert(Shapes.HOUSES, { n = i % 3 + 1, at = cf(-X - 12, 0, z) * ang(0, pi / 2, 0) })
	end
end

return Shapes
