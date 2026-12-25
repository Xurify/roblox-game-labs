--!strict
--!native
--[[ Wainscot: the walls beside the passengers. Dark panels with one thin gold line under the windows, and along both upper
edges a moulding with a soft light in it. At the front post of every window sits a small flat reading light.
None of this lights anything: the engine pays for every real light, so the glow is a surface and the one lamp of the row
does the work. What glows belongs to the ceiling lamp of the same row and side, so a dark row is dark everywhere. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Art = require(script.Parent.Art)

local Wainscot = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local C = Art.colour

local WALL: number = BusPlan.INNER_X
local BAY = 3.25 -- from the middle of a window to the posts beside it
local POST = 0.27 -- half a post
local LOW, HIGH = 0.38, 3.8 -- between the skirting board and the rail under the windows
local FIELD, FRAME = Color3.fromRGB(116, 68, 46), Color3.fromRGB(94, 54, 38)
local GOLD = Color3.fromRGB(226, 184, 104)
-- where the wall turns into the ceiling, above everything that lies on the shelves
local EDGE = v3(7.68, 11.02, 0)
local LIGHT_Y = 8.82 -- between the curtain rods and the drawings

-- side -1 left, 1 right. +X of `at` goes along the wall, its -Z looks into the bus
local function onWall(side: number, z: number): CFrame
	return cf(side * WALL, 0, z) * ang(0, side * pi / 2, 0)
end

local function panel(b: Mesh.Builder, at: CFrame)
	-- the wall of the shell is in the mirror of its own light: the wood stands a finger before it, or the two would flicker
	local half = BAY - POST
	local mid = (LOW + HIGH) / 2
	b:box(v3(half * 2, HIGH - LOW, 0.05), 0.01, at * cf(0, mid, -0.02), FIELD)
	for _, y in { LOW + 0.22, HIGH - 0.17 } do
		b:box(v3(half * 2, if y < 2 then 0.44 else 0.34, 0.1), 0.03, at * cf(0, y, -0.03), FRAME)
	end
	for s = -1, 1, 2 do
		b:box(v3(0.42, HIGH - LOW, 0.1), 0.03, at * cf(s * (half - 0.21), mid, -0.03), FRAME)
	end
	local x, y0, y1 = half - 0.78, LOW + 0.8, HIGH - 0.7
	local line = { v3(-x, y0, 0), v3(x, y0, 0), v3(x, y1, 0), v3(-x, y1, 0) }
	for i, p in line do
		local q = line[i % 4 + 1]
		local long = (q - p).Magnitude + 0.05
		local size = if i % 2 == 1 then v3(long, 0.05, 0.03) else v3(0.05, long, 0.03)
		b:box(size, 0.005, at * cf((p + q) / 2) * cf(0, 0, -0.05), GOLD)
	end
end

function Wainscot.build(model: Model)
	local b = Mesh.new()
	for _, z in BusPlan.ROW_Z do
		for side = -1, 1, 2 do
			panel(b, onWall(side, z))
			-- what the soft light lies in
			b:box(
				v3((BAY - POST) * 2 + 0.2, 0.16, 0.42),
				0.06,
				cf(side * (EDGE.X + 0.12), EDGE.Y - 0.2, z) * ang(0, side * pi / 2, 0),
				C.cream
			)
			-- and the ring that holds the reading light
			b:lathe(
				{ v2(0.31, 0), v2(0.31, 0.06), v2(0.25, 0.09) },
				18,
				cf(side * BusPlan.RIB, LIGHT_Y, z - BAY) * ang(0, side * pi / 2, 0) * Art.FACE,
				C.cream
			)
		end
	end
	-- the rope beside the round hatch, wound up on a wooden peg
	local coil = cf(BusPlan.ROPE)
	for turn = 0, 3 do
		local ring = {}
		for i = 0, 20 do
			local a = i / 20 * 2 * pi + turn
			ring[i + 1] = coil * v3(math.sin(a) * (0.5 + turn % 2 * 0.05), math.cos(a) * 0.56, turn * 0.09)
		end
		b:tube(ring, 0.07, 6, C.cream)
	end
	b:box(v3(0.26, 0.2, 0.62), 0.05, coil * cf(0, 0.42, 0.08), C.coral)
	b:shade({ low = 0.88, high = 1.06, under = 0.12, grain = 0.07 })
	local part = Art.set(b, model, "Wainscot", { smooth = 40 })
	if part then
		part.CastShadow = false -- it lies flat on a wall that casts one already
	end
end

-- the light of one side: the strip over a window and the reading light at its front post, as one piece
local function glow(side: number): Mesh.Builder
	local b = Mesh.new()
	local bright = Color3.new(1, 0.97, 0.9)
	b:tube(
		{ v3(side * EDGE.X, EDGE.Y, -(BAY - POST) + 0.1), v3(side * EDGE.X, EDGE.Y, BAY - POST - 0.1) },
		0.1,
		8,
		bright
	)
	b:lathe(
		{ v2(0.25, 0.05), v2(0.2, 0.1), v2(0.1, 0.12), v2(0, 0.125) },
		18,
		cf(side * BusPlan.RIB, LIGHT_Y, -BAY) * ang(0, side * pi / 2, 0) * Art.FACE,
		bright
	)
	return b
end

-- one for every ceiling lamp, in the same order: 1 and 2 at the front, odd ones on the left
function Wainscot.lights(model: Model): { BasePart }
	local list: { BasePart } = {}
	local kinds: { [number]: MeshPart? } = {}
	for side = -1, 1, 2 do
		kinds[side] = glow(side):build({ smooth = 60, name = "EdgeLight", material = Enum.Material.Neon })
	end
	for n in BusPlan.LAMPS do
		local kind = kinds[if n % 2 == 1 then -1 else 1]
		if kind then
			local part = Mesh.place(kind, cf(0, 0, BusPlan.ROW_Z[(n + 1) // 2]), model)
			part.Name = "EdgeLight" .. n
			part.CastShadow = false
			part.Color = C.burn
			list[n] = part
		end
	end
	return list
end

return Wainscot
