--!strict
-- The world: lighting, terrain sectors, the Driftport hub with its docks and buildings.
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")

local Ctx = require(script.Parent.Ctx)
local Build = require(script.Parent.Build)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Layout = require(ReplicatedStorage.Shared.Layout)
local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)

local World = {}

export type Dock = { cf: CFrame, ship: any?, index: number }

World.docks = {} :: { Dock }
World.folder = nil :: Folder?
World.ships = nil :: Folder?
World.props = nil :: Folder?
World.spawn = nil :: SpawnLocation?
World.boardRows = {} :: { TextLabel }
World.landmarks = {} :: { [string]: Vector3 }
-- Ship deck geometry shared with Ships: deck top sits this high over the ground.
World.DECK_TOP = Layout.DeckTop
World.BERTH_X = Layout.BerthX

local function c3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function setupGroups()
	local function reg(name: string)
		pcall(function()
			PhysicsService:RegisterCollisionGroup(name)
		end)
	end
	reg("Ships")
	reg("Chars")
	reg("Fx")
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable("Ships", "Ships", false)
		PhysicsService:CollisionGroupSetCollidable("Ships", "Default", false)
		PhysicsService:CollisionGroupSetCollidable("Ships", "Chars", true)
		PhysicsService:CollisionGroupSetCollidable("Chars", "Chars", false)
		PhysicsService:CollisionGroupSetCollidable("Fx", "Default", false)
		PhysicsService:CollisionGroupSetCollidable("Fx", "Ships", false)
		PhysicsService:CollisionGroupSetCollidable("Fx", "Chars", false)
		PhysicsService:CollisionGroupSetCollidable("Fx", "Fx", false)
	end)
end

-- Late golden light with plum shadows. The client repaints the sky on top of this.
local function setupLighting()
	Lighting.ClockTime = 15.6
	Lighting.GeographicLatitude = -36
	Lighting.Brightness = 2.7
	Lighting.Ambient = Color3.fromRGB(150, 96, 132)
	Lighting.OutdoorAmbient = Color3.fromRGB(168, 112, 146)
	Lighting.ColorShift_Top = Color3.fromRGB(30, 20, 6)
	Lighting.EnvironmentDiffuseScale = 0.15
	Lighting.EnvironmentSpecularScale = 0
	Lighting.ShadowSoftness = 0.05
	local atmo = Instance.new("Atmosphere")
	atmo.Name = "Haze"
	atmo.Density = 0.24
	atmo.Offset = 0
	atmo.Color = Color3.fromRGB(255, 206, 170)
	atmo.Decay = Color3.fromRGB(240, 150, 130)
	atmo.Glare = 0
	atmo.Haze = 0
	atmo.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Grade"
	cc.Saturation = 0.02
	cc.Contrast = 0.04
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Glow"
	bloom.Intensity = 0.25
	bloom.Size = 20
	bloom.Threshold = 1.9
	bloom.Parent = Lighting
end

local SAND = Color3.fromRGB(240, 138, 93)

-- The desert floor is a plain slab just under the troughs; Dunes.height is the real surface.
local function floorSlab(x: number, z: number, size: number, props: Folder)
	local half = size / 2
	for _, ox in { -1, 1 } do
		for _, oz in { -1, 1 } do
			Build.part({
				Name = "Floor",
				Size = Vector3.new(half, 8, half),
				CFrame = CFrame.new(x + ox * half / 2, Dunes.FLOOR - 5.5, z + oz * half / 2),
				Material = Enum.Material.SmoothPlastic,
				Color = SAND,
				Parent = props,
			})
		end
	end
end

local function buildSector(sector: any, props: Folder)
	floorSlab(sector.center.x, sector.center.z, 4000, props)
end

local function stall(props: Folder, s: Layout.Stall)
	local base = Build.part({
		Name = s.name,
		Size = s.size,
		CFrame = Layout.stallCF(s) * CFrame.new(0, s.size.Y / 2, 0),
		Color = Color3.fromRGB(238, 190, 150),
		Parent = props,
	})
	Build.part({
		Name = "Roof",
		Size = Vector3.new(s.size.X + 4, 2, s.size.Z + 4),
		CFrame = base.CFrame * CFrame.new(0, s.size.Y / 2 + 1, 0),
		Color = s.roof,
		CanCollide = false,
		Parent = props,
	})
	local prompt = Build.prompt(base, "Open", s.name, 0, 22)
	prompt.Triggered:Connect(function(player: Player)
		Ctx.Remotes.Fx:FireClient(player, "panel", { name = s.panel })
	end)
end

local function buildHub(props: Folder)
	floorSlab(100, 0, 4000, props)
	local plank = c3(Ctx.Config.Colors.wood)
	local function deck(name: string, size: Vector3, cf: CFrame): Part
		return Build.part({
			Name = name,
			Size = size,
			CFrame = cf,
			Material = Enum.Material.WoodPlanks,
			Color = plank,
			Parent = props,
		})
	end
	-- Hub folk are welded to Plaza, so it stays centred on the origin.
	deck("Plaza", Vector3.new(190, 1, 190), CFrame.new(0, 0.5, 0))
	local t = Layout.Terrace
	deck("Terrace", Vector3.new(t.x1 - t.x0, 6, t.z1 - t.z0), CFrame.new((t.x0 + t.x1) / 2, -2.02, (t.z0 + t.z1) / 2))
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "DriftportSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = Layout.Spawn - Vector3.new(0, 0.6, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = props
	World.spawn = spawn

	for _, s in Layout.Stalls do
		stall(props, s)
	end

	-- Bounty board and seasonal leaderboard (rows filled by Market)
	local board = Build.part({
		Name = "Leaderboard",
		Size = Vector3.new(30, 22, 1.5),
		CFrame = Layout.Board,
		Color = Color3.fromRGB(255, 240, 214),
		Parent = props,
	})
	local ink = Color3.fromRGB(43, 27, 46)
	local text = Font.new("rbxasset://fonts/families/ComicNeueAngular.json", Enum.FontWeight.Bold)
	local display = Font.new("rbxasset://fonts/families/Sarpanch.json", Enum.FontWeight.Heavy)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Rows"
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(600, 440)
	sg.LightInfluence = 0.4
	sg.Parent = board
	local function row(y: number, h: number, size: number, font: Font, str: string): TextLabel
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, -56, 0, h)
		l.Position = UDim2.fromOffset(28, y)
		l.BackgroundTransparency = 1
		l.TextColor3 = ink
		l.FontFace = font
		l.TextSize = size
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = str
		l.Parent = sg
		return l
	end
	row(14, 54, 46, display, "SEASON HAUL")
	for i = 1, 8 do
		World.boardRows[i] = row(74 + (i - 1) * 43, 42, 32, text, "")
	end
	Build.prompt(board, "Open", "Bounties & Season", 0, 24).Triggered:Connect(function(player: Player)
		Ctx.Remotes.Fx:FireClient(player, "panel", { name = "bounty" })
	end)

	-- Sail chart: the voyage launcher by the docks
	local chart = Build.part({
		Name = "SailChart",
		Size = Vector3.new(8, 4, 6),
		CFrame = Layout.Chart,
		Color = plank,
		Parent = props,
	})
	Build.prompt(chart, "Choose sector", "Sector Chart", 0, 14).Triggered:Connect(function(player: Player)
		Ctx.Remotes.Fx:FireClient(player, "panel", { name = "sail" })
	end)

	local w = Layout.Walk
	deck("Boardwalk", Vector3.new(w.width, 1, w.half * 2), CFrame.new(w.x, 0.6, 0))
	local stern = World.BERTH_X - 20
	local pierStart, rampLen = w.x + w.width / 2, 18
	for i, z in Layout.Berths do
		local cf = CFrame.new(World.BERTH_X, World.DECK_TOP - 0.5, z) * CFrame.Angles(0, math.rad(-90), 0)
		table.insert(World.docks, { cf = cf, ship = nil, index = i }) -- bow faces +X
		local pierEnd = stern - rampLen
		deck("Pier", Vector3.new(pierEnd - pierStart + 1, 1, 8), CFrame.new((pierStart + pierEnd) / 2, 0.6, z))
		local rise = World.DECK_TOP - 1.1
		deck(
			"Ramp",
			Vector3.new(math.sqrt(rampLen * rampLen + rise * rise), 1, 7),
			CFrame.new(stern - rampLen / 2, 0.6 + rise / 2, z) * CFrame.Angles(0, 0, math.atan2(rise, rampLen))
		)
	end
end

function World.init()
	setupGroups()
	setupLighting()
	local folder = Instance.new("Folder")
	folder.Name = "World"
	folder.Parent = workspace
	World.folder = folder
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = folder
	World.props = props
	local ships = Instance.new("Folder")
	ships.Name = "Ships"
	ships.Parent = workspace
	World.ships = ships
	buildHub(props)
	for _, id in Ctx.Config.SectorOrder do
		buildSector(Ctx.Config.Sectors[id], props)
	end
end

function World.freeDock(): Dock?
	for _, d in World.docks do
		if d.ship == nil then
			return d
		end
	end
	return nil
end

function World.sectorCenter(sectorId: string): Vector3
	local s = Ctx.Config.Sectors[sectorId]
	return Vector3.new(s.center.x, 0, s.center.z)
end

-- Which sector (if any) a world position is in.
function World.sectorAt(pos: Vector3): string?
	for _, id in Ctx.Config.SectorOrder do
		local s = Ctx.Config.Sectors[id]
		if math.abs(pos.X - s.center.x) <= s.size / 2 + 200 and math.abs(pos.Z - s.center.z) <= s.size / 2 + 200 then
			return id
		end
	end
	return nil
end

function World.setCharacterGroup(char: Model)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Chars"
		end
	end
	char.DescendantAdded:Connect(function(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = "Chars"
		end
	end)
end

return World
