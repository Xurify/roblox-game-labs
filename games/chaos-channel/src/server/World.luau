--!strict
-- The studio lot, server side: plain colliders, prompts and the spawn. The client hides these blocks and
-- builds the real set over them (src/client/Set*.luau). If a mesh cannot be made, the block still shows.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Layout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Layout"))

local World = {}

export type Arena = {
	id: string,
	name: string,
	center: Vector3,
	radius: number,
	folder: Folder,
	zone: Part,
}

World.HubCenter = Vector3.zero
World.arenas = {} :: { [string]: Arena }
World.starterCrate = nil :: BasePart?
World.spawn = nil :: SpawnLocation?

local TOMATO = Color3.fromRGB(228, 71, 43)
local MUSTARD = Color3.fromRGB(242, 177, 52)
local CREAM = Color3.fromRGB(226, 208, 176)
local TEAL = Color3.fromRGB(31, 138, 133)
local CHOCOLATE = Color3.fromRGB(74, 36, 24)

local floors: { Instance } = {}
local solids: Folder

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function disc(parent: Instance, name: string, radius: number, height: number, top: Vector3, color: Color3): Part
	local p = block(parent, name, Vector3.new(height, radius * 2, radius * 2), CFrame.identity, color)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = CFrame.new(top - Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	return p
end

-- An invisible fence so nobody walks off the lot.
local function fence(parent: Instance, center: Vector3, radius: number, height: number)
	local n = 32
	local w = 2 * radius * math.tan(math.pi / n) + 1
	for i = 1, n do
		local a = i / n * math.pi * 2
		local pos = center + Vector3.new(math.cos(a) * radius, height / 2, math.sin(a) * radius)
		local p = block(
			parent,
			"Fence",
			Vector3.new(w, height, 2),
			CFrame.lookAt(pos, center + Vector3.new(0, height / 2, 0)),
			CREAM
		)
		p.Transparency = 1
		p.CanQuery = false
		p.CastShadow = false
	end
end

local function buildHub(root: Folder)
	local hub = Instance.new("Folder")
	hub.Name = "GreenRoom"
	hub.Parent = root
	local floor = disc(hub, "HubFloor", Layout.HubRadius, 4, Vector3.zero, CREAM)
	CollectionService:AddTag(floor, "SetFloor")
	table.insert(floors, floor)
	fence(hub, Vector3.zero, Layout.HubRadius - 6, 60)

	-- stage: three round steps you can walk up
	for i = 1, 3 do
		local step = disc(
			hub,
			"StageStep",
			Layout.StageRadius + (3 - i) * 3,
			1.1,
			Layout.StageCenter + Vector3.new(0, i, 0),
			CHOCOLATE
		)
		CollectionService:AddTag(step, "SetHidden")
		table.insert(floors, step)
	end
	local tv = block(
		hub,
		"BigSet",
		Layout.ScreenSize + Vector3.new(8, 14, 0),
		CFrame.new(Layout.ScreenCenter - Vector3.new(0, 3, 2)),
		CHOCOLATE
	)
	CollectionService:AddTag(tv, "SetHidden")

	-- audience risers
	local r = Layout.Risers
	for side = -1, 1, 2 do
		for tier = 1, r.Tiers do
			local radius = r.Inner + (tier - 0.5) * r.Depth
			local top = tier * r.Rise
			local steps = 9
			for i = 1, steps do
				local a = math.rad(r.From + (i - 0.5) / steps * (r.To - r.From))
				local pos = Vector3.new(math.sin(a) * side * radius, top / 2, -math.cos(a) * radius)
				local w = radius * math.rad(r.To - r.From) / steps + 0.8
				local seat = block(
					hub,
					"Riser",
					Vector3.new(w, top, r.Depth),
					CFrame.lookAt(pos, Vector3.new(0, top / 2, 0)),
					TEAL
				)
				CollectionService:AddTag(seat, "SetHidden")
			end
		end
	end

	for _, s in Layout.Stations do
		local cf = CFrame.new(s.pos) * CFrame.Angles(0, math.rad(s.yaw), 0)
		local base = block(hub, "Booth", s.size, cf * CFrame.new(0, s.size.Y / 2, 0), TEAL)
		base:SetAttribute("Booth", s.id)
		CollectionService:AddTag(base, "SetBooth")
		local spot = Instance.new("Attachment")
		spot.Name = "PromptSpot"
		spot.Position = Vector3.new(0, 4.5 - s.size.Y / 2, -s.size.Z / 2 - 1.5)
		spot.Parent = base
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = s.title
		prompt.ActionText = s.action
		prompt.MaxActivationDistance = 13
		prompt.HoldDuration = 0
		prompt.RequiresLineOfSight = false
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt:SetAttribute("Panel", s.id)
		prompt.Parent = spot
	end

	local crate =
		block(hub, "StarterCrate", Vector3.new(5, 4, 5), CFrame.new(Layout.Crate + Vector3.new(0, 2, 0)), MUSTARD)
	crate.CanCollide = false
	CollectionService:AddTag(crate, "SetCrate")
	World.starterCrate = crate

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "GreenRoomSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = Vector3.new(10, 0.4, 6)
	spawn.CFrame = CFrame.lookAt(Layout.Spawn, Layout.Spawn - Vector3.zAxis)
	spawn.Duration = 0
	for _, d in spawn:GetChildren() do
		d:Destroy()
	end
	spawn.Parent = hub
	World.spawn = spawn
end

local function buildArena(root: Folder, id: string, name: string, floorColor: Color3)
	local center = Layout.Arenas[id] :: Vector3
	local folder = Instance.new("Folder")
	folder.Name = id
	folder.Parent = root
	local floor = disc(folder, id .. "Floor", Layout.CycRadius, 6, center, floorColor)
	CollectionService:AddTag(floor, "SetFloor")
	table.insert(floors, floor)
	fence(folder, center, Layout.ArenaRadius + 4, 90)
	for _, p in Layout.arenaProps(id) do
		local size = Layout.Props[p.kind]
		local cf = CFrame.new(center + p.pos) * CFrame.Angles(0, math.rad(p.yaw), 0)
		local part =
			block(solids, "Prop", size, cf * CFrame.new(0, size.Y / 2, 0), if id == "Marsh" then TEAL else TOMATO)
		part:SetAttribute("Kind", p.kind)
		part:SetAttribute("Seed", p.seed)
		part:SetAttribute("Twin", p.twin)
		CollectionService:AddTag(part, "SetProp")
	end
	-- The server keeps the zone's size here; the client draws the striped barrier from the match state.
	local zone = disc(folder, "Zone", Layout.ArenaRadius, 80, center + Vector3.new(0, 40, 0), TOMATO)
	zone.CanCollide = false
	zone.CanQuery = false
	zone.CanTouch = false
	zone.CastShadow = false
	zone.Transparency = 1
	World.arenas[id] = { id = id, name = name, center = center, radius = 170, folder = folder, zone = zone }
end

function World.setZone(arena: Arena, radius: number, visible: boolean)
	arena.zone:SetAttribute("Radius", math.max(radius, 1))
	arena.zone:SetAttribute("Visible", visible)
end

-- Raycast down onto the studio floor so spawns and chests sit on the ground.
function World.ground(pos: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = floors
	local hit = Workspace:Raycast(pos + Vector3.new(0, 80, 0), Vector3.new(0, -200, 0), params)
	if hit then
		return hit.Position
	end
	return Vector3.new(pos.X, 0, pos.Z)
end

-- A clear patch of floor: never inside a set piece.
function World.randomPoint(arena: Arena, radius: number, rng: Random, minR: number?): Vector3
	local lo = minR or 0
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { solids }
	local at = arena.center
	for _ = 1, 8 do
		local a = rng:NextNumber() * math.pi * 2
		local r = lo + math.sqrt(rng:NextNumber()) * math.max(radius - lo, 1)
		at = World.ground(arena.center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
		if #Workspace:GetPartBoundsInRadius(at + Vector3.new(0, 2, 0), 3, overlap) == 0 then
			break
		end
	end
	return at
end

function World.build()
	local root = Instance.new("Folder")
	root.Name = "Set"
	solids = Instance.new("Folder")
	solids.Name = "Solids"
	solids.Parent = root
	root.Parent = Workspace
	buildHub(root)
	buildArena(root, "Backlot", "Sunset Backlot", Color3.fromRGB(214, 178, 128))
	buildArena(root, "Marsh", "Glowshroom Marsh", Color3.fromRGB(42, 74, 88))
	for _, a in World.arenas do
		World.setZone(a, a.radius, false)
	end
end

return World
