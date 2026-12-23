--!strict
-- Server half of the yard: plain colliders only. Each scenery collider carries the tag "ScrapProp"
-- and a Kind; the client swaps it for a sculpted prop (src/client/Scene). Storm, rampage and the
-- live board are plain attributes on the Map folder that the client turns into weather and signs.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local World = {}

export type Arena = { index: number, center: Vector3, spawns: { [number]: { CFrame } }, radius: number }

World.HubCenter = Vector3.new(0, 0, 0)
World.HubRadius = 170
World.RaidCenter = Vector3.new(0, 0, -2400)
World.RaidRadius = 150
World.Arenas = {} :: { Arena }
World.GaragePads = {} :: { CFrame }
World.DummySpots = {} :: { CFrame }
World.HubSpawns = {} :: { CFrame }

local function folder(name: string, parent: Instance): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

World.MapFolder = folder("Map", workspace)
World.MechFolder = folder("Mechs", workspace)
World.DebrisFolder = folder("Debris", workspace)
World.FxFolder = folder("WorldFx", workspace)

local at = CFrame.new
local rot = CFrame.Angles
local rad = math.rad

local function solid(name: string, size: Vector3, cf: CFrame, parent: Instance, color: Color3?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color or Color3.fromRGB(120, 92, 88)
	p.Material = Enum.Material.Concrete
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local SIZES: { [string]: Vector3 } = {
	Container = Vector3.new(10, 10, 24),
	Stack2 = Vector3.new(10, 20, 24),
	Bales = Vector3.new(8, 8, 12),
	Tyres = Vector3.new(6, 6, 18),
	Barrier = Vector3.new(3, 5, 14),
	Flood = Vector3.new(4, 28, 4),
	Hand = Vector3.new(26, 20, 70),
	Pylon = Vector3.new(9, 34, 9),
	Car = Vector3.new(6.4, 4.6, 13),
	Gate = Vector3.new(8, 44, 10),
	Stall = Vector3.new(26, 12, 14),
	Refinery = Vector3.new(24, 26, 20),
	Banner = Vector3.new(44, 18, 3),
}

-- One cover piece standing on the floor at (x, z), turned `deg` around Y.
local function prop(parent: Instance, kind: string, base: CFrame, x: number, z: number, deg: number, tint: number?)
	local size = SIZES[kind]
	local p = solid(kind, size, base * at(x, size.Y / 2, z) * rot(0, rad(deg), 0), parent)
	p:SetAttribute("Kind", kind)
	p:SetAttribute("Tint", tint or 1)
	CollectionService:AddTag(p, "ScrapProp")
	return p
end

local function floorAndWalls(f: Instance, center: Vector3, half: number)
	local floor = solid("Floor", Vector3.new(half * 2 + 120, 8, half * 2 + 120), at(center - Vector3.new(0, 4, 0)), f)
	CollectionService:AddTag(floor, "ScrapFloor")
	for i = 0, 3 do
		local cf = at(center) * rot(0, i * math.pi / 2, 0) * at(0, 40, -half - 2)
		local w = solid("Wall", Vector3.new(half * 2 + 8, 80, 4), cf, f)
		w.Transparency = 1
		w.CanQuery = false
	end
end

type Layout = { { any } }
-- kind, x, z, degrees, tint (1 red, 2 blue, 3 yellow, 4 white, 5 rust). The middle lane stays open
-- so the first enemy is in sight from the spawn line, with the dead titan straight behind it.
local LAYOUTS: { Layout } = {
	{
		{ "Container", -46, 46, 18, 1 },
		{ "Container", 48, 40, -24, 2 },
		{ "Stack2", -62, -8, 78, 4 },
		{ "Stack2", 66, -14, 96, 3 },
		{ "Container", -40, -52, -30, 5 },
		{ "Container", 44, -54, 22, 1 },
		{ "Bales", -17, 14, 20, 2 },
		{ "Bales", 19, -8, -14, 3 },
		{ "Barrier", 6, 44, 90, 3 },
		{ "Barrier", -9, -42, 84, 3 },
		{ "Tyres", 30, 14, 62, 5 },
		{ "Tyres", -30, -20, -58, 5 },
		{ "Car", -26, 66, 40, 4 },
		{ "Car", 28, -72, 130, 2 },
		{ "Pylon", -96, 48, 0, 3 },
		{ "Pylon", 96, -44, 0, 3 },
	},
	{
		{ "Hand", -58, -4, 24, 1 },
		{ "Container", 50, 34, 64, 3 },
		{ "Stack2", 74, -22, 8, 2 },
		{ "Container", 28, -46, -18, 4 },
		{ "Bales", 14, 16, 34, 1 },
		{ "Bales", 25, 11, 10, 4 },
		{ "Bales", -14, -58, 74, 5 },
		{ "Tyres", 4, -20, 82, 5 },
		{ "Tyres", -28, 52, 70, 5 },
		{ "Barrier", 36, 62, 74, 3 },
		{ "Barrier", -72, 54, 40, 3 },
		{ "Car", 66, 64, 24, 1 },
		{ "Pylon", 98, 30, 0, 3 },
		{ "Pylon", -98, -58, 0, 3 },
	},
	{
		{ "Stack2", 0, -4, 90, 2 },
		{ "Container", -44, 26, 40, 3 },
		{ "Container", 46, 26, -40, 1 },
		{ "Container", -44, -34, -40, 4 },
		{ "Container", 46, -34, 40, 5 },
		{ "Bales", -80, -2, 0, 1 },
		{ "Bales", 80, -2, 12, 2 },
		{ "Tyres", -20, 56, 84, 5 },
		{ "Tyres", 22, -62, 96, 5 },
		{ "Barrier", 24, 58, 70, 3 },
		{ "Barrier", -24, -60, 110, 3 },
		{ "Car", -72, 60, 66, 4 },
		{ "Car", 74, -62, 14, 3 },
		{ "Pylon", 100, 56, 0, 3 },
		{ "Pylon", -100, -50, 0, 3 },
	},
}

local ARENA_HALF = 124
local SPAWN_Z = 92

local function buildArena(index: number, center: Vector3): Arena
	local f = folder("Arena" .. index, World.MapFolder)
	floorAndWalls(f, center, ARENA_HALF)
	for _, row in LAYOUTS[(index - 1) % #LAYOUTS + 1] do
		prop(f, row[1], at(center), row[2], row[3], row[4], row[5])
	end
	local spawns: { [number]: { CFrame } } = { {}, {} }
	for t = 1, 2 do
		local s = if t == 1 then 1 else -1
		for _, x in { -52, -26, 0, 26, 52 } do
			local pos = center + Vector3.new(x, 4, s * (SPAWN_Z + math.abs(x) * 0.12))
			table.insert(spawns[t], CFrame.lookAt(pos, Vector3.new(center.X + x * 0.4, 4, center.Z)))
		end
	end
	return { index = index, center = center, spawns = spawns, radius = ARENA_HALF - 4 }
end

-- One quiet yard for each climber, built the first time it is needed. Open middle, cover to the sides: a foe
-- thirty metres tall needs room, and there is only ever one.
local CLIMB_LAYOUT: Layout = {
	{ "Container", -58, 40, 18, 1 },
	{ "Container", 62, 34, -24, 2 },
	{ "Stack2", -82, -26, 78, 4 },
	{ "Stack2", 86, -30, 96, 3 },
	{ "Container", -60, -66, -30, 5 },
	{ "Container", 62, -68, 22, 2 },
	{ "Bales", -34, 6, 20, 2 },
	{ "Bales", 38, -12, -14, 3 },
	{ "Tyres", 30, 52, 62, 5 },
	{ "Tyres", -30, -44, -58, 5 },
	{ "Car", -34, 78, 40, 4 },
	{ "Car", 34, -84, 130, 2 },
	{ "Pylon", -104, 54, 0, 3 },
	{ "Pylon", 104, -50, 0, 3 },
}
World.Climbs = {} :: { Arena }
function World.climbArena(index: number): Arena
	local built = World.Climbs[index]
	if built then
		return built
	end
	local center = Vector3.new((index - 1) * 1600 - 4800, 0, -6000)
	local f = folder("Climb" .. index, World.MapFolder)
	floorAndWalls(f, center, ARENA_HALF)
	for _, row in CLIMB_LAYOUT do
		prop(f, row[1], at(center), row[2], row[3], row[4], row[5])
	end
	local arena: Arena = {
		index = index,
		center = center,
		spawns = {
			{ CFrame.lookAt(center + Vector3.new(0, 4, 62), center + Vector3.new(0, 4, 0)) },
			{ CFrame.lookAt(center + Vector3.new(0, 4, -8), center + Vector3.new(0, 4, 60)) },
		},
		radius = ARENA_HALF - 4,
	}
	World.Climbs[index] = arena
	return arena
end

local function buildRaid()
	local f = folder("Crater", World.MapFolder)
	floorAndWalls(f, World.RaidCenter, World.RaidRadius + 4)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.3
		local kind = if i % 2 == 0 then "Container" else "Bales"
		prop(f, kind, at(World.RaidCenter), math.cos(a) * 96, math.sin(a) * 96, math.deg(-a), i % 5 + 1)
	end
end

local function buildHub()
	local f = folder("Hub", World.MapFolder)
	local base = at(World.HubCenter)
	floorAndWalls(f, World.HubCenter, 186)
	-- The way out: a gantry gate straight ahead of the spawn, framing the titan.
	prop(f, "Gate", base, -27, -146, 0, 3)
	prop(f, "Gate", base, 27, -146, 0, 3)
	-- Raid lift to the west, range to the east, traders either side of the road.
	prop(f, "Hand", base, -150, -52, 58, 1)
	prop(f, "Stall", base, -62, -34, 28, 1)
	prop(f, "Refinery", base, 66, -40, -24, 5)
	prop(f, "Container", base, -44, 30, 12, 2)
	prop(f, "Stack2", base, -96, 24, 80, 1)
	prop(f, "Container", base, 52, 34, -16, 3)
	prop(f, "Tyres", base, 36, 6, 30, 5)
	prop(f, "Bales", base, -34, -84, 24, 4)
	prop(f, "Car", base, 30, -88, 120, 2)
	prop(f, "Barrier", base, -20, -116, 60, 3)
	prop(f, "Barrier", base, 20, -116, -60, 3)
	prop(f, "Pylon", base, 104, -96, 0, 3)
	prop(f, "Banner", base, 164, 34, 90, 1)
	for i = 1, 3 do
		prop(f, "Barrier", base, 118, 6 + i * 18, 0, 3)
	end
	for i = 1, 8 do
		-- Garages sit far away from the yard: each pad is a separate hangar the client builds around you.
		local pad = at((i - 4.5) * 260, 2, 2400) * rot(0, math.pi, 0)
		World.GaragePads[i] = pad
		solid("Bay" .. i, Vector3.new(120, 2, 120), pad * at(0, -1, 0), f, Color3.fromRGB(70, 72, 80))
	end
	for _, x in { 0, -22, 22, -44, 44, -11, 11, 33 } do
		local pos = World.HubCenter + Vector3.new(x, 4, 104 + math.abs(x) * 0.2)
		table.insert(World.HubSpawns, CFrame.lookAt(pos, Vector3.new(x * 0.3, 4, -146)))
	end
	for i = 1, 4 do
		local pos = Vector3.new(146, 4, 6 + i * 12 - 8)
		table.insert(World.DummySpots, CFrame.lookAt(pos, Vector3.new(60, 4, pos.Z)))
	end
end

-- The garage: a hall with an aisle down the middle, open to the yard at the -Z end. Your bay is where the
-- number on your session says; the first two are half way down, so there is something to see on both sides.
World.HangarCenter = Vector3.new(0, 0, 5200)
World.Bays = {} :: { CFrame } -- where a Mecha stands
World.BaySpots = {} :: { CFrame } -- where its owner stands, looking at it
World.BayParts = {} :: { BasePart }
local GRASS = Color3.fromRGB(122, 164, 78) -- what shows between the stones the client lays
local function buildHangar()
	local f = folder("Hangar", World.MapFolder)
	local mid = at(World.HangarCenter)
	floorAndWalls(f, World.HangarCenter, 142)
	local base = mid * at(0, 0, 44) -- the hall; in front of it lies the square
	local deck = solid("Deck", Vector3.new(90, 1, 160), base * at(0, 0.5, 0), f, GRASS)
	CollectionService:AddTag(deck, "ScrapHangar")
	for i, z in { 18, -18, 54, -54 } do
		for s = -1, 1, 2 do
			-- turned a little towards the closed end, so that whoever looks at it sees the way out behind it
			local pad = base * at(s * 25, 1, z) * rot(0, -s * rad(56), 0) * rot(0, math.pi, 0)
			local n = i * 2 - (if s < 0 then 1 else 0)
			World.Bays[n] = pad
			-- at the foot of the steps, looking past the Mecha's side, so that you never stand in front of it
			World.BaySpots[n] = pad * at(5.5, 0, -9) * rot(0, math.pi, 0)
			local part = solid("Bay" .. n, Vector3.new(16, 0.2, 16), pad * at(0, -0.09, 0), f)
			part:SetAttribute("Bay", n)
			part.CanCollide = false
			CollectionService:AddTag(part, "ScrapBay")
			World.BayParts[n] = part
		end
	end
	for s = -1, 1, 2 do
		prop(f, "Container", base, s * 53, 62, 0, 1 + (s + 1) / 2)
		prop(f, "Stack2", base, s * 54, 34, 0, 4)
		prop(f, "Container", base, s * 53, 4, 4 * s, 3 + s)
		prop(f, "Stack2", base, s * 55, -30, -3 * s, 2 - (s + 1) / 2)
		prop(f, "Tyres", base, s * 50, -58, 0, 5)
		prop(f, "Stack2", base, s * 14, 88, 90, 3 + s)
	end
	-- The square: where everybody meets. Two gates to walk through, the board, and the pole with the foes' heights.
	local square = solid("Square", Vector3.new(104, 1, 84), mid * at(0, 0.5, -78), f, GRASS)
	CollectionService:AddTag(square, "ScrapSquare")
	local function gate(name: string, x: number, z: number, deg: number, label: string, line: string)
		local p = solid("Gate_" .. name, Vector3.new(14, 0.2, 10), mid * at(x, 1, z) * rot(0, rad(deg), 0), f)
		p.CanCollide = false
		p:SetAttribute("Go", name)
		p:SetAttribute("Label", label)
		p:SetAttribute("Line", line)
		CollectionService:AddTag(p, "ScrapGate")
	end
	gate("test", -36, -92, 42, "TEST AREA", "Every part, free to try")
	gate("hub", 36, -92, -42, "THE YARD", "5 v 5, raid, trading")
	local board = solid("Tallest", Vector3.new(26, 18, 1.6), mid * at(0, 10, -112), f)
	CollectionService:AddTag(board, "ScrapTallest")
	local pole = solid("HeightPole", Vector3.new(4, 44, 4), mid * at(-45, 23, -56), f)
	CollectionService:AddTag(pole, "ScrapPole")
	for s = -1, 1, 2 do
		prop(f, "Container", mid, s * 58, -104, 24 * s, 2 + s)
		prop(f, "Tyres", mid, s * 58, -76, 0, 5)
	end
	prop(f, "Gate", mid, -27, -128, 0, 3)
	prop(f, "Gate", mid, 27, -128, 0, 3)
end

-- The test area: a flat range with a lane down the middle and cover at the sides.
World.ProvingCenter = Vector3.new(1600, 0, 5200)
local function buildProving()
	local f = folder("Proving", World.MapFolder)
	local mid = at(World.ProvingCenter)
	floorAndWalls(f, World.ProvingCenter, 146)
	for s = -1, 1, 2 do
		prop(f, "Container", mid, s * 78, 20, 8 * s, 2 + s)
		prop(f, "Stack2", mid, s * 88, -36, -6 * s, 3 - s)
		prop(f, "Bales", mid, s * 44, 16, 0, 3)
		prop(f, "Barrier", mid, s * 30, 40, 90, 3)
		prop(f, "Tyres", mid, s * 66, -74, 0, 5)
		prop(f, "Pylon", mid, s * 104, -100, 0, 3)
	end
end

function World.setBoard(text: string)
	World.MapFolder:SetAttribute("Board", text)
end

function World.setStorm(active: boolean)
	World.MapFolder:SetAttribute("Storm", active)
end

function World.setRampage(active: boolean)
	World.MapFolder:SetAttribute("Rampage", active)
end

function World.build()
	Lighting.GlobalShadows = true
	buildHub()
	buildHangar()
	buildProving()
	local centers = { Vector3.new(1600, 0, 0), Vector3.new(3200, 0, 0), Vector3.new(-1600, 0, 0) }
	for i, c in centers do
		table.insert(World.Arenas, buildArena(i, c))
	end
	buildRaid()
end

return World
