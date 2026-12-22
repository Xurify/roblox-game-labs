--!strict
-- The server's half of the place: collision floors, invisible rails, station anchors and prompts.
-- Everything you actually see is sculpted on the client (src/client/Art); these parts are tagged "Shell"
-- and hidden once the sculpted version is up, so a client that cannot build meshes still sees a floor.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Layout = require(Shared:WaitForChild("Layout", 10) :: ModuleScript) :: any

local World = {}

World.Hub = Layout.HubRing.center :: Vector3
World.Spawn = Layout.Spawn :: Vector3
World.Anvil = Layout.Anvil :: Vector3
World.Smelter = Layout.Smelter :: Vector3
World.Merchant = Layout.Merchant :: Vector3
World.Board = Layout.Board :: Vector3
World.Chest = Layout.Chest :: Vector3
World.Dummies = Layout.Dummies :: { Vector3 }
World.Portals = Layout.Portals :: { [string]: Vector3 }
export type ArenaDef = { center: Vector3, radius: number }
World.Arenas = Layout.Arenas :: { [string]: ArenaDef }

local root: Folder
World.Stations = {} :: { [string]: BasePart }

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end
World.rgb = rgb

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = props.Parent or root
	return p
end
World.part = part

local function prompt(parent: BasePart, action: string, object: string, key: Enum.KeyCode): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.KeyboardKeyCode = key
	pp.GamepadKeyCode = Enum.KeyCode.ButtonX
	pp.MaxActivationDistance = 11
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Custom
	pp.Parent = parent
	return pp
end
World.prompt = prompt

local function shell(props: { [string]: any }): Part
	local p = part(props)
	CollectionService:AddTag(p, "Shell")
	return p
end

-- A round platform you can stand on, with an invisible rail so nobody walks into the lake.
local function platform(name: string, c: Vector3, r: number, color: Color3)
	shell({
		Name = "Floor_" .. name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(8, r * 2 + 4, r * 2 + 4),
		CFrame = CFrame.new(c - Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Basalt,
		Color = color,
	})
	local n = 28
	for i = 1, n do
		local ang = i / n * math.pi * 2
		local pos = c + Vector3.new(math.cos(ang) * (r + 1), 20, math.sin(ang) * (r + 1))
		part({
			Name = "Rail",
			Size = Vector3.new(r * 2 * math.pi / n + 1.5, 44, 2),
			CFrame = CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z)),
			Transparency = 1,
			CastShadow = false,
			CanQuery = false,
		})
	end
end

local function station(key: string, pos: Vector3, size: Vector3, solid: boolean): Part
	local p = part({
		Name = "Station_" .. key,
		Size = size,
		Position = pos + Vector3.new(0, size.Y / 2, 0),
		Transparency = 1,
		CastShadow = false,
		CanCollide = solid,
		CanQuery = false,
	})
	World.Stations[key] = p
	return p
end

local function pad(key: string, pos: Vector3, size: number)
	local p = part({
		Name = "Pad_" .. key,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.6, size, size),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Transparency = 1,
		CastShadow = false,
		CanCollide = false,
		CanQuery = false,
	})
	World.Stations[key] = p
end

function World.build(): Folder
	root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = Workspace
	Lighting.FogEnd = 4000

	platform("hub", Layout.HubRing.center, Layout.HubRing.radius, Color3.fromRGB(74, 64, 82))
	for id, a in World.Arenas do
		platform(id, a.center, a.radius, Color3.fromRGB(62, 54, 70))
		pad("return_" .. id, a.center + Vector3.new(0, 0, a.radius - 5), 7)
	end
	for id, pos in World.Portals do
		pad("portal_" .. id, pos, 8)
	end
	station("forge", World.Anvil, Vector3.new(6, 5, 4), true)
	station("smelter", World.Smelter, Vector3.new(9, 12, 9), true)
	station("merchant", World.Merchant, Vector3.new(6, 4, 10), true)
	station("board", World.Board, Vector3.new(4, 9, 8), true)
	station("bellTower", Layout.Bell, Vector3.new(6, 34, 15), true)
	pad("bell", Layout.BellPad, 6)
	station("chest", World.Chest, Vector3.new(5, 4, 5), true)

	local fx = Instance.new("Folder")
	fx.Name = "Fx"
	fx.Parent = Workspace
	World.fx = fx
	local mobs = Instance.new("Folder")
	mobs.Name = "Actors"
	mobs.Parent = Workspace
	World.actors = mobs
	return root
end

World.fx = nil :: Folder?
World.actors = nil :: Folder?

-- Random point on an arena floor, kept inside the rim.
function World.arenaPoint(id: string, rng: Random, inner: number?): Vector3
	local a = World.Arenas[id]
	local ang = rng:NextNumber(0, math.pi * 2)
	local d = rng:NextNumber(inner or 0, a.radius - 6)
	return a.center + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d)
end

return World
