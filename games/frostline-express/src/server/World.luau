--!strict
-- World: colliders, prompts and the few server-driven lights. Everything the player sees is sculpted on
-- the client from shared/Layout; parts tagged "Hull" here are plain solids the client hides.
-- The train itself never moves. The client scrolls the night past the windows.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Net = require(ReplicatedStorage.Shared.Net)

export type Car = { index: number, x: number, model: Model, door: Part, spots: { Vector3 } }

local World = {}
World.FloorY = Layout.FloorY
World.HalfWidth = Layout.HalfWidth
World.PlatformZ = Layout.PlatformZ
World.cars = {} :: { Car }
World.prompts = {} :: { [string]: ProximityPrompt }
World.clocks = {} :: { ProximityPrompt }
World.coalPile = nil :: Part?
World.repairGlow = nil :: Part?
World.brakeGlow = nil :: Part?
World.fireGlow = nil :: PointLight?
World.cabinShelf = nil :: Folder?
World.brigCenter = Layout.Brig
World.platform = nil :: Folder?
World.depotProps = nil :: Folder?
World.stopProps = nil :: Folder?
World.switchLever = nil :: Part?
World.clueFolder = nil :: Folder?
World.botFolder = nil :: Folder?

local F = Layout.FloorY
local W = Layout.HalfWidth
local L = Layout.CarLength
local rootFolder: Folder? = nil

-- An invisible-to-players solid. The camera still collides with it, which keeps the view inside the car.
local function solid(name: string, parent: Instance, size: Vector3, at: Vector3, tint: Color3?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = at
	p.Color = tint or Color3.fromRGB(58, 34, 28)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.Parent = parent
	CollectionService:AddTag(p, "Hull")
	return p
end

-- A wall players and bots cannot cross, and the camera ignores.
local function fence(parent: Instance, size: Vector3, at: Vector3): Part
	local p = solid("Fence", parent, size, at)
	p.Transparency = 1
	p.CanQuery = false
	return p
end

local function marker(name: string, parent: Instance, size: Vector3, at: Vector3): Part
	local p = solid(name, parent, size, at)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	return p
end

local function prompt(
	parent: BasePart,
	kind: string,
	action: string,
	object: string,
	hold: number,
	reach: number
): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "Prompt"
	pp.Style = Enum.ProximityPromptStyle.Custom
	pp.ActionText = action
	pp.ObjectText = object
	pp.HoldDuration = hold
	pp.MaxActivationDistance = reach
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp.GamepadKeyCode = Enum.KeyCode.ButtonX
	pp:SetAttribute("Kind", kind)
	pp.Parent = parent
	World.prompts[kind] = pp
	return pp
end

-- Input variety across jobs: 0 = instant tap / rapid-tap burst, >0 = steady hold or two-person coop job.
local HOLD: { [string]: number } = {
	Shovel = 0,
	Repair = 3.2,
	Cook = 1.6,
	Stoke = 0,
	FixBrakes = 2.4,
	GatherCoal = 0,
	GatherMeat = 0,
	Search = 1.6,
	ThrowSwitch = 0,
}

local function job(kind: string, parent: Instance, action: string, object: string): Part
	local spec = Layout.Jobs[kind]
	local at = marker(kind, parent, spec.size, spec.at)
	prompt(at, kind, action, object, HOLD[kind] or 2, spec.reach)
	return at
end

-- Only work that can be done right now offers a plaque, so two jobs never fight over the same key.
function World.offer(open: { [string]: boolean })
	for _, pp in World.clocks do
		if pp.Enabled ~= (open.Patrol == true) then
			pp.Enabled = open.Patrol == true
		end
	end
	for kind, on in open do
		local pp = World.prompts[kind]
		if pp and pp.Enabled ~= on then
			pp.Enabled = on
		end
	end
end

function World.carX(i: number): number
	return Layout.carX(i)
end

function World.carName(i: number): string
	return Net.CarNames[i] or "Platform"
end

local function buildCar(i: number, folder: Folder)
	local x = Layout.carX(i)
	local model = Instance.new("Model")
	model.Name = World.carName(i)
	model.Parent = folder
	local half = L / 2
	local wallY = F + Layout.WallTop / 2
	solid("Floor", model, Vector3.new(L, 1, W * 2 + 1), Vector3.new(x, F - 0.5, 0))
	solid("Roof", model, Vector3.new(L, 0.6, W * 2 + 1), Vector3.new(x, F + Layout.RoofTop - 1, 0))
	solid("WallN", model, Vector3.new(L, Layout.WallTop + 3, 0.5), Vector3.new(x, wallY + 1.5, -W - 0.25))
	-- platform side, split around the door
	local d0 = Layout.DoorX - Layout.DoorWidth / 2
	local d1 = Layout.DoorX + Layout.DoorWidth / 2
	local a = d0 + half
	local b = half - d1
	solid("WallS", model, Vector3.new(a, Layout.WallTop + 3, 0.5), Vector3.new(x - half + a / 2, wallY + 1.5, W + 0.25))
	solid("WallS", model, Vector3.new(b, Layout.WallTop + 3, 0.5), Vector3.new(x + half - b / 2, wallY + 1.5, W + 0.25))
	local over = Layout.WallTop + 3 - Layout.DoorHeight
	solid(
		"Lintel",
		model,
		Vector3.new(Layout.DoorWidth, over, 0.5),
		Vector3.new(x + Layout.DoorX, F + Layout.DoorHeight + over / 2, W + 0.25)
	)
	local door = solid(
		"Door",
		model,
		Vector3.new(Layout.DoorWidth, Layout.DoorHeight, 0.4),
		Vector3.new(x + Layout.DoorX, F + Layout.DoorHeight / 2, W + 0.25)
	)
	door:SetAttribute("Car", i)
	-- end walls with the gangway opening
	local side = (W * 2 - Layout.EndDoorWidth) / 2
	for _, e in { -1, 1 } do
		if not (i == 1 and e == -1) then
			local ex = x + e * (half - 0.3)
			for _, s in { -1, 1 } do
				solid(
					"End",
					model,
					Vector3.new(0.6, Layout.WallTop + 3, side),
					Vector3.new(ex, wallY + 1.5, s * (W - side / 2))
				)
			end
			solid(
				"EndTop",
				model,
				Vector3.new(0.6, over, Layout.EndDoorWidth),
				Vector3.new(ex, F + Layout.DoorHeight + over / 2, 0)
			)
		end
	end
	if i < 5 then
		local gx = x + Layout.CarPitch / 2
		local gl = Layout.CarPitch - L
		solid("Gangway", model, Vector3.new(gl, 1, 6), Vector3.new(gx, F - 0.5, 0))
		solid("Gangway", model, Vector3.new(gl, 0.4, 6), Vector3.new(gx, F + Layout.DoorHeight + 0.3, 0))
		for _, s in { -1, 1 } do
			solid(
				"Gangway",
				model,
				Vector3.new(gl, 9, 0.4),
				Vector3.new(gx, F + 4.5, s * (Layout.EndDoorWidth / 2 + 0.2))
			)
		end
	end
	World.cars[i] = { index = i, x = x, model = model, door = door, spots = Layout.Spots[i] }
	local clock = marker("WatchClock", model, Vector3.new(1.6, 1.8, 0.8), Layout.watchClock(i))
	table.insert(World.clocks, prompt(clock, "Patrol", "Wind the watch clock", World.carName(i), 2, 6))
end

local function buildCab(model: Model)
	local x = Layout.carX(1)
	solid("Backhead", model, Vector3.new(1, 12.6, W * 2), Vector3.new(Layout.CabFrontX - 0.4, F + 6.3, 0))
	solid("Firebox", model, Vector3.new(2.6, 8, 6.4), Vector3.new(Layout.CabFrontX + 1.2, F + 4, 0))
	-- nobody stands inside the fire: with room behind them the view can always see the cab
	fence(model, Vector3.new(4.4, 11, W * 2), Vector3.new(Layout.CabFrontX + 2.2, F + 5.5, 0))
	solid("Boiler", model, Vector3.new(38, 13, 11), Vector3.new(-86, F + 5.5, 0))
	solid("CoalChute", model, Vector3.new(5, 3, 4), Vector3.new(x + 9.4, F + 1.5, -W + 2))
	local fire = job("Shovel", model, "Shovel coal", "Firebox")
	World.coalPile = fire
	local glow = Instance.new("PointLight")
	glow.Name = "FireGlow"
	glow.Color = Color3.fromRGB(255, 140, 60)
	glow.Range = 24
	glow.Brightness = 1.7
	glow.Shadows = true
	local holder = marker("FireLight", model, Vector3.one, Vector3.new(-63.6, F + 4, 0))
	glow.Parent = holder
	World.fireGlow = glow
	World.repairGlow = job("Repair", model, "Relight and repair", "Engine valves")
end

local function buildMail(model: Model)
	local x = Layout.carX(2)
	local bunker = solid("Bunker", model, Vector3.new(9.6, 5, 5.4), Vector3.new(x - 6.6, F + 2.5, -W + 2.8))
	bunker:SetAttribute("CoalVisual", true)
	solid("Racks", model, Vector3.new(9, 9, 2.4), Vector3.new(x + 6.4, F + 4.5, -W + 1.3))
	solid("Trunks", model, Vector3.new(5, 3.2, 2.8), Vector3.new(x - 6, F + 1.6, W - 1.6))
end

local function buildDining(model: Model)
	local x = Layout.carX(3)
	solid("Range", model, Vector3.new(4.8, 4, 3.2), Vector3.new(x - 7, F + 2, -W + 1.7))
	solid("Bar", model, Vector3.new(6, 4, 1.8), Vector3.new(x + 7.6, F + 2, -W + 2.6))
	solid("BarBack", model, Vector3.new(6, 9, 1), Vector3.new(x + 7.6, F + 4.5, -W + 0.6))
	for _, dx in { -7.6, -0.6 } do
		solid("Table", model, Vector3.new(3, 3, 4), Vector3.new(x + dx, F + 1.5, W - 2.2))
	end
	job("Cook", model, "Cook a hot meal", "Galley range")
end

local function buildSleeper(model: Model)
	local x = Layout.carX(4)
	for _, dx in { -8, -1.4 } do
		solid("Berth", model, Vector3.new(6.2, 8.4, 3.6), Vector3.new(x + dx, F + 4.2, -W + 1.9))
	end
	solid("Stove", model, Vector3.new(2.4, 5, 2.4), Vector3.new(x + 9, F + 2.5, -W + 2.2))
	job("Stoke", model, "Stoke the stove", "Sleeper stove")
	local shelf = Instance.new("Folder")
	shelf.Name = "CabinShelf"
	shelf.Parent = model
	World.cabinShelf = shelf
end

local function buildObservation(model: Model)
	local x = Layout.carX(5)
	for _, dx in { -8, -2.4 } do
		solid("Armchair", model, Vector3.new(3, 3, 3), Vector3.new(x + dx, F + 1.5, -W + 2.4))
	end
	solid("Sofa", model, Vector3.new(7, 2.6, 2.6), Vector3.new(x - 5, F + 1.3, W - 1.8))
	solid("BrakeStand", model, Vector3.new(1.4, 4, 1.4), Vector3.new(x + 10.6, F + 2, -5.2))
	World.brakeGlow = job("FixBrakes", model, "Wind the brake wheel", "Hand brake")
	-- rear balcony, which doubles as the lock-up
	local bx = Layout.Brig.X
	solid("BrigFloor", model, Vector3.new(12, 1, W * 2), Vector3.new(bx, F - 0.5, 0))
	solid("BrigRoof", model, Vector3.new(12, 0.6, W * 2), Vector3.new(bx, F + 12, 0))
	fence(model, Vector3.new(0.6, 12, W * 2), Vector3.new(bx + 6, F + 6, 0))
	for _, s in { -1, 1 } do
		fence(model, Vector3.new(12, 12, 0.6), Vector3.new(bx, F + 6, s * W))
	end
	fence(model, Vector3.new(0.6, Layout.DoorHeight, Layout.EndDoorWidth), Vector3.new(x + L / 2 - 0.3, F + 4, 0))
end

local function buildPlatform(folder: Folder)
	local p = Instance.new("Folder")
	p.Name = "Platform"
	local x0, x1, z0, z1 = Layout.PlatformX0, Layout.PlatformX1, Layout.PlatformZ0, Layout.PlatformZ1
	local midX, midZ = (x0 + x1) / 2, (z0 + z1) / 2
	solid(
		"Deck",
		p,
		Vector3.new(x1 - x0, 1.2, z1 - z0),
		Vector3.new(midX, F - 0.6, midZ),
		Color3.fromRGB(150, 160, 190)
	)
	fence(p, Vector3.new(x1 - x0, 16, 1), Vector3.new(midX, F + 8, z1 + 0.5))
	fence(p, Vector3.new(1, 16, z1 - z0 + 20), Vector3.new(x0 - 0.5, F + 8, midZ))
	fence(p, Vector3.new(1, 16, z1 - z0 + 20), Vector3.new(x1 + 0.5, F + 8, midZ))
	-- the platform edge stops walkers beyond the train and along the boiler, where the gap would swallow them
	fence(p, Vector3.new(Layout.CabFrontX - x0, 16, 1), Vector3.new((x0 + Layout.CabFrontX) / 2, F + 8, z0 - 0.5))
	-- station building, seen from the platform only
	solid("StationHouse", p, Vector3.new(58, 20, 3), Vector3.new(-52, F + 10, z1 + 1))
	World.platform = p
	p.Parent = folder

	local depot = Instance.new("Folder")
	depot.Name = "Depot"
	depot.Parent = p
	for _, b in Layout.Booths do
		local at = marker(b.tab, depot, Vector3.new(4, 5, 3), Vector3.new(b.x, F + 3, Layout.BoothZ))
		prompt(at, "Menu:" .. b.tab, "Open", b.name, 0, 8)
	end
	World.depotProps = depot

	local stop = Instance.new("Folder")
	stop.Name = "Stop"
	stop.Parent = p
	job("GatherCoal", stop, "Load coal", "Coal heap")
	job("GatherMeat", stop, "Check the snares", "Hunter's snares")
	job("Search", stop, "Search the freight", "Abandoned freight")
	World.stopProps = stop
	World.switchLever = job("ThrowSwitch", stop, "Throw the switch", "Points lever")
end

-- Shows or hides the platform and picks which props stand on it.
function World.setPlatform(visible: boolean, stationName: string, depot: boolean, junction: boolean)
	local folder = rootFolder
	local p = World.platform
	if not folder or not p then
		return
	end
	p.Parent = if visible then folder else nil
	if World.depotProps then
		World.depotProps.Parent = if depot then p else nil
	end
	if World.stopProps then
		World.stopProps.Parent = if depot then nil else p
	end
	local lever = World.prompts.ThrowSwitch
	if lever then
		lever.Enabled = junction
	end
	for _, car in World.cars do
		car.door.CanCollide = not visible
		car.door.Transparency = if visible then 1 else 0
	end
	workspace:SetAttribute("Station", stationName)
	workspace:SetAttribute("Depot", depot)
	workspace:SetAttribute("Junction", junction)
	workspace:SetAttribute("Platform", visible)
end

-- 1-5 for a carriage, 6 for the platform, 0 for nowhere.
function World.carAt(pos: Vector3): number
	if pos.Y < F - 6 or pos.Y > F + 16 then
		return 0
	end
	if pos.Z > W + 0.4 and pos.Z < Layout.PlatformZ1 + 4 then
		return 6
	end
	if math.abs(pos.Z) <= W + 0.4 then
		for i = 1, 5 do
			if math.abs(pos.X - Layout.carX(i)) <= Layout.CarPitch / 2 then
				return i
			end
		end
	end
	return 0
end

function World.insideBounds(pos: Vector3, platformOpen: boolean): boolean
	if pos.Y < F - 3 or pos.Y > F + 22 then
		return false
	end
	if platformOpen and pos.Z > W - 0.5 then
		return pos.X > Layout.PlatformX0 - 4 and pos.X < Layout.PlatformX1 + 4 and pos.Z < Layout.PlatformZ1 + 4
	end
	return math.abs(pos.Z) <= W + 0.6 and pos.X > Layout.CabFrontX - 2 and pos.X < Layout.Brig.X + 8
end

-- The nearest carriage aisle, for anyone still on the platform when the train pulls out.
function World.aboard(pos: Vector3): Vector3
	local best = Layout.carX(1)
	for i = 1, 5 do
		local x = Layout.carX(i)
		if math.abs(pos.X - x) < math.abs(pos.X - best) then
			best = x
		end
	end
	return Vector3.new(best + 5, F + 3, 0)
end

function World.build(): Folder
	pcall(function()
		PhysicsService:RegisterCollisionGroup("Crew")
		PhysicsService:CollisionGroupSetCollidable("Crew", "Crew", false)
	end)
	local folder = Instance.new("Folder")
	folder.Name = "Frostline"
	rootFolder = folder
	for i = 1, 5 do
		buildCar(i, folder)
	end
	buildCab(World.cars[1].model)
	buildMail(World.cars[2].model)
	buildDining(World.cars[3].model)
	buildSleeper(World.cars[4].model)
	buildObservation(World.cars[5].model)
	buildPlatform(folder)
	-- valley floor, far below reach, so nothing ever falls forever
	local ground =
		solid("Valley", folder, Vector3.new(900, 2, 500), Vector3.new(0, -3, 0), Color3.fromRGB(120, 140, 190))
	ground.CastShadow = false

	for _, name in { "Clues", "Bots" } do
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = folder
		if name == "Clues" then
			World.clueFolder = f
		else
			World.botFolder = f
		end
	end

	local spawnAt = Instance.new("SpawnLocation")
	spawnAt.Name = "Spawn"
	spawnAt.Anchored = true
	spawnAt.CanCollide = false
	spawnAt.CanQuery = false
	spawnAt.Transparency = 1
	spawnAt.Size = Vector3.new(4, 0.4, 4)
	spawnAt.CFrame = CFrame.new(Layout.Spawn.Position - Vector3.yAxis * 2.8) * Layout.Spawn.Rotation
	spawnAt.Duration = 0
	spawnAt.Parent = folder

	Lighting.ClockTime = 0
	Lighting.Brightness = 1.6
	Lighting.Ambient = Color3.fromRGB(40, 48, 84)
	Lighting.OutdoorAmbient = Color3.fromRGB(58, 80, 140)
	folder.Parent = workspace
	return folder
end

function World.root(): Folder
	return rootFolder :: Folder
end

return World
