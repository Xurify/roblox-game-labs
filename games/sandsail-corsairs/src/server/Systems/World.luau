--!strict
-- The world: lighting, terrain sectors, the Driftport hub with its docks and buildings.
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")

local Ctx = require(script.Parent.Ctx)
local Build = require(script.Parent.Build)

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
World.DECK_TOP = 6.5
World.BERTH_X = 214 -- dock centre; a 40-long deck puts the stern gate at the ramp (x = 194)

local GROUND = { Sand = Enum.Material.Sand, Glass = Enum.Material.Salt, Sandstone = Enum.Material.Sandstone }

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

local function setupLighting()
	Lighting.ClockTime = 15.2
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(70, 55, 45)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 120, 95)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GeographicLatitude = 22
	local atmo = Instance.new("Atmosphere")
	atmo.Name = "Haze"
	atmo.Density = 0.32
	atmo.Offset = 0.1
	atmo.Color = Color3.fromRGB(240, 205, 160)
	atmo.Decay = Color3.fromRGB(190, 120, 80)
	atmo.Glare = 0.4
	atmo.Haze = 1.8
	atmo.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 16
	sky.MoonAngularSize = 9
	sky.StarCount = 2500
	sky.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Grade"
	cc.Saturation = 0.12
	cc.Contrast = 0.06
	cc.TintColor = Color3.fromRGB(255, 244, 228)
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Spread = 0.6
	rays.Parent = Lighting
end

-- Terrain: one flat-topped slab per sector with dunes, mesas and sector-flavoured landmarks.
local function buildSector(sector: any, props: Folder)
	local terrain = workspace.Terrain
	local cx, cz = sector.center.x, sector.center.z
	local size = sector.size + 300
	local mat = GROUND[sector.ground] or Enum.Material.Sand
	terrain:FillBlock(CFrame.new(cx, -8, cz), Vector3.new(size, 16, size), mat)
	local rng = Ctx.Rng.new(Ctx.Rng.hash(sector.order, 99))
	local half = sector.size / 2
	-- dunes: wide low swells (ships hover over them)
	for _ = 1, 70 do
		local x = cx + rng.range(-half, half)
		local z = cz + rng.range(-half, half)
		local r = rng.range(28, 70)
		terrain:FillBall(Vector3.new(x, -r * 0.78, z), r, mat)
	end
	-- mesas and spires: landmarks to steer by
	for _ = 1, 14 do
		local x = cx + rng.range(-half, half)
		local z = cz + rng.range(-half, half)
		local h = rng.range(40, 120)
		local w = rng.range(30, 80)
		terrain:FillBlock(
			CFrame.new(x, h / 2, z) * CFrame.Angles(0, rng.range(0, 3), 0),
			Vector3.new(w, h, w * rng.range(0.6, 1.4)),
			if sector.ground == "Glass" then Enum.Material.Limestone else Enum.Material.Sandstone
		)
		terrain:FillBlock(
			CFrame.new(x, h + 4, z),
			Vector3.new(w * 1.2, 8, w * 1.2),
			if sector.ground == "Sandstone" then Enum.Material.Basalt else Enum.Material.Rock
		)
	end
	if sector.ground == "Glass" then
		-- glass crystal clusters glittering in the sun
		for _ = 1, 40 do
			local x = cx + rng.range(-half, half)
			local z = cz + rng.range(-half, half)
			for k = 1, 3 do
				Build.part({
					Name = "Crystal",
					Size = Vector3.new(4, rng.range(10, 26), 4),
					CFrame = CFrame.new(x + k * 3, 6, z + k * 2)
						* CFrame.Angles(rng.range(-0.4, 0.4), k, rng.range(-0.4, 0.4)),
					Material = Enum.Material.Glass,
					Color = Color3.fromRGB(150, 225, 255),
					Transparency = 0.25,
					Reflectance = 0.2,
					CanCollide = false,
					Parent = props,
				})
			end
		end
	elseif sector.ground == "Sandstone" then
		-- ribs of colossal buried beasts and broken towers
		for _ = 1, 10 do
			local x = cx + rng.range(-half, half)
			local z = cz + rng.range(-half, half)
			for k = -3, 3 do
				Build.part({
					Name = "Rib",
					Size = Vector3.new(4, 50, 6),
					CFrame = CFrame.new(x + k * 12, 14, z) * CFrame.Angles(0, 0, math.rad(25 * math.sign(k + 0.1))),
					Material = Enum.Material.Limestone,
					Color = Color3.fromRGB(230, 220, 196),
					CanCollide = false,
					Parent = props,
				})
			end
		end
	end
	-- corner obelisks mark the sector edge
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p = Build.part({
				Name = "Obelisk",
				Size = Vector3.new(14, 140, 14),
				CFrame = CFrame.new(cx + sx * (half - 40), 70, cz + sz * (half - 40)),
				Material = Enum.Material.Slate,
				Color = Color3.fromRGB(70, 55, 50),
				Parent = props,
			})
			local top = Build.part({
				Name = "Flame",
				Size = Vector3.new(8, 8, 8),
				CFrame = p.CFrame * CFrame.new(0, 74, 0),
				Material = Enum.Material.Neon,
				Color = Color3.fromRGB(255, 160, 60),
				Parent = props,
			})
			Build.fire(top, Color3.fromRGB(255, 170, 60), 6)
		end
	end
end

local function building(
	props: Folder,
	name: string,
	panel: string,
	pos: Vector3,
	size: Vector3,
	roof: Color3,
	icon: string
): Part
	local base = Build.part({
		Name = name,
		Size = size,
		CFrame = CFrame.new(pos + Vector3.new(0, size.Y / 2, 0))
			* CFrame.Angles(0, math.atan2(-pos.X, -pos.Z) + math.pi, 0),
		Material = Enum.Material.Sandstone,
		Color = Color3.fromRGB(214, 180, 130),
		Parent = props,
	})
	local top = Build.part({
		Name = "Roof",
		Size = Vector3.new(size.X + 4, 2, size.Z + 4),
		CFrame = base.CFrame * CFrame.new(0, size.Y / 2 + 1, 0),
		Material = Enum.Material.Fabric,
		Color = roof,
		Parent = props,
	})
	-- awning toward the plaza
	Build.part({
		Name = "Awning",
		Size = Vector3.new(size.X, 0.6, 8),
		CFrame = base.CFrame * CFrame.new(0, size.Y * 0.2, -size.Z / 2 - 4) * CFrame.Angles(math.rad(-14), 0, 0),
		Material = Enum.Material.Fabric,
		Color = roof,
		CanCollide = false,
		Parent = props,
	})
	local lamp = Build.part({
		Name = "Lamp",
		Size = Vector3.new(1.6, 1.6, 1.6),
		Shape = Enum.PartType.Ball,
		CFrame = base.CFrame * CFrame.new(size.X / 2 - 1, size.Y * 0.1, -size.Z / 2 - 2),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 190, 90),
		CanCollide = false,
		Parent = props,
	})
	Build.light(lamp, Color3.fromRGB(255, 180, 100), 18, 1.4)
	Build.label(top, icon .. " " .. name, 8, 260, Color3.fromRGB(255, 230, 180), 260)
	local prompt = Build.prompt(base, "Open", name, 0, 22)
	prompt.Triggered:Connect(function(player: Player)
		Ctx.Remotes.Fx:FireClient(player, "panel", { name = panel })
	end)
	return base
end

local function buildHub(props: Folder)
	local terrain = workspace.Terrain
	terrain:FillBlock(CFrame.new(0, -8, 0), Vector3.new(1100, 16, 1100), Enum.Material.Sandstone)
	terrain:FillCylinder(CFrame.new(0, -1, 0), 2, 150, Enum.Material.Pavement)
	-- plaza and the dune ring around the port
	Build.part({
		Name = "Plaza",
		Size = Vector3.new(190, 1, 190),
		CFrame = CFrame.new(0, 0.5, 0),
		Material = Enum.Material.Cobblestone,
		Color = Color3.fromRGB(196, 160, 116),
		Parent = props,
	})
	local rng = Ctx.Rng.new(4242)
	for i = 1, 26 do
		local a = i / 26 * math.pi * 2
		local r = rng.range(420, 520)
		terrain:FillBall(Vector3.new(math.cos(a) * r, -10, math.sin(a) * r), rng.range(40, 70), Enum.Material.Sand)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "DriftportSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.CFrame = CFrame.new(-30, 1.1, 0)
	spawn.Material = Enum.Material.Marble
	spawn.Color = Color3.fromRGB(230, 200, 150)
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = props
	World.spawn = spawn

	-- centre-piece: a giant brass compass rose with a beacon flame
	local plinth = Build.part({
		Name = "Compass",
		Size = Vector3.new(2, 26, 26),
		Shape = Enum.PartType.Cylinder,
		CFrame = CFrame.new(20, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Metal,
		Color = c3(Ctx.Config.Colors.brass),
		Parent = props,
	})
	local spire = Build.part({
		Name = "Spire",
		Size = Vector3.new(3, 30, 3),
		CFrame = plinth.CFrame * CFrame.Angles(0, 0, math.rad(-90)) * CFrame.new(0, 16, 0),
		Material = Enum.Material.Metal,
		Color = c3(Ctx.Config.Colors.brass),
		Parent = props,
	})
	local flame = Build.part({
		Name = "Beacon",
		Size = Vector3.new(5, 5, 5),
		Shape = Enum.PartType.Ball,
		CFrame = spire.CFrame * CFrame.new(0, 17, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 170, 70),
		CanCollide = false,
		Parent = props,
	})
	Build.fire(flame, Color3.fromRGB(255, 180, 60), 4)
	Build.light(flame, Color3.fromRGB(255, 170, 80), 50, 2)
	Build.label(flame, "DRIFTPORT", 8, 300, Color3.fromRGB(255, 220, 150), 400)

	building(
		props,
		"Shipwright",
		"upgrades",
		Vector3.new(-10, 1, -95),
		Vector3.new(34, 18, 22),
		Color3.fromRGB(170, 60, 40),
		"⚒"
	)
	building(
		props,
		"Drifting Merchant",
		"merchant",
		Vector3.new(-85, 1, -50),
		Vector3.new(26, 14, 20),
		Color3.fromRGB(120, 60, 140),
		"✦"
	)
	building(
		props,
		"Trading Post",
		"trading",
		Vector3.new(-92, 1, 30),
		Vector3.new(26, 14, 20),
		Color3.fromRGB(40, 110, 120),
		"⇄"
	)
	building(
		props,
		"Refinery",
		"refinery",
		Vector3.new(-40, 1, 90),
		Vector3.new(24, 16, 20),
		Color3.fromRGB(60, 60, 70),
		"♨"
	)
	building(
		props,
		"Crew Hall",
		"crew",
		Vector3.new(30, 1, 92),
		Vector3.new(26, 14, 20),
		Color3.fromRGB(60, 120, 60),
		"⚑"
	)
	building(
		props,
		"Outfitter",
		"shop",
		Vector3.new(-95, 1, -10),
		Vector3.new(14, 10, 12),
		Color3.fromRGB(200, 150, 40),
		"★"
	)

	-- Bounty board + seasonal leaderboard (SurfaceGui rows filled by Market)
	local board = Build.part({
		Name = "Leaderboard",
		Size = Vector3.new(30, 22, 1.5),
		CFrame = CFrame.lookAt(Vector3.new(55, 13, -70), Vector3.new(0, 13, 0)),
		Material = Enum.Material.Wood,
		Color = c3(Ctx.Config.Colors.darkWood),
		Parent = props,
	})
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(600, 440)
	sg.LightInfluence = 0
	sg.Parent = board
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 60)
	title.BackgroundColor3 = Color3.fromRGB(40, 28, 20)
	title.TextColor3 = Color3.fromRGB(255, 210, 120)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = "SEASON HAUL - TOP CORSAIRS"
	title.Parent = sg
	for i = 1, 8 do
		local row = Instance.new("TextLabel")
		row.Size = UDim2.new(1, -20, 0, 44)
		row.Position = UDim2.fromOffset(10, 66 + (i - 1) * 46)
		row.BackgroundTransparency = 1
		row.TextColor3 = Color3.new(1, 1, 1)
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = ""
		row.Parent = sg
		World.boardRows[i] = row
	end
	for _, sx in { -1, 1 } do
		Build.part({
			Name = "Post",
			Size = Vector3.new(1.5, 24, 1.5),
			CFrame = board.CFrame * CFrame.new(sx * 15.5, -1, 0),
			Material = Enum.Material.Wood,
			Color = c3(Ctx.Config.Colors.darkWood),
			Parent = props,
		})
	end
	local bp = Build.prompt(board, "Open", "Bounties & Season", 0, 24)
	bp.Triggered:Connect(function(player: Player)
		Ctx.Remotes.Fx:FireClient(player, "panel", { name = "bounty" })
	end)

	-- Sail chart: the voyage launcher by the docks
	local chart = Build.part({
		Name = "SailChart",
		Size = Vector3.new(14, 4, 10),
		CFrame = CFrame.new(80, 2.5, 0),
		Material = Enum.Material.Wood,
		Color = c3(Ctx.Config.Colors.wood),
		Parent = props,
	})
	Build.part({
		Name = "Map",
		Size = Vector3.new(12, 0.3, 8),
		CFrame = chart.CFrame * CFrame.new(0, 2.2, 0),
		Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(230, 210, 170),
		Parent = props,
	})
	Build.label(chart, "⛵ SECTOR CHART", 7, 240, Color3.fromRGB(255, 230, 160), 200)
	local cp = Build.prompt(chart, "Choose sector", "Sector Chart", 0, 18)
	cp.Triggered:Connect(function(player: Player)
		Ctx.Remotes.Fx:FireClient(player, "panel", { name = "sail" })
	end)

	-- Docks: piers out to four berths on the +X side
	local plank = c3(Ctx.Config.Colors.wood)
	Build.part({
		Name = "Boardwalk",
		Size = Vector3.new(12, 1, 520),
		CFrame = CFrame.new(110, 0.6, 0),
		Material = Enum.Material.WoodPlanks,
		Color = plank,
		Parent = props,
	})
	local deckTop = World.DECK_TOP
	for i = 1, 6 do
		local z = -250 + (i - 1) * 100
		local berth = Vector3.new(World.BERTH_X, deckTop - 0.5, z)
		local cf = CFrame.new(berth) * CFrame.Angles(0, math.rad(-90), 0) -- bow faces +X
		table.insert(World.docks, { cf = cf, ship = nil, index = i })
		-- pier to the ship's port side, ending in a ramp up to deck height
		Build.part({
			Name = "Pier",
			Size = Vector3.new(60, 1, 8),
			CFrame = CFrame.new(144, 0.6, z),
			Material = Enum.Material.WoodPlanks,
			Color = plank,
			Parent = props,
		})
		local rampLen = 20
		local rise = deckTop - 1.1
		local ang = math.atan2(rise, rampLen)
		Build.part({
			Name = "Ramp",
			Size = Vector3.new(math.sqrt(rampLen * rampLen + rise * rise), 1, 6),
			CFrame = CFrame.new(174 + rampLen / 2 - 0.5, 1.1 + rise / 2, z) * CFrame.Angles(0, 0, ang),
			Material = Enum.Material.WoodPlanks,
			Color = plank,
			Parent = props,
		})
		for _, side in { -1, 1 } do
			local post = Build.part({
				Name = "Mooring",
				Size = Vector3.new(2, 12, 2),
				CFrame = CFrame.new(170, 6, z + side * 5),
				Material = Enum.Material.Wood,
				Color = c3(Ctx.Config.Colors.darkWood),
				Parent = props,
			})
			if side == 1 then
				Build.label(post, string.format("Berth %d", i), 8, 140, Color3.fromRGB(255, 220, 160), 160)
			end
		end
	end

	-- lantern strings and palms for life
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local p = Vector3.new(math.cos(a) * 88, 0, math.sin(a) * 88)
		if p.X < 70 then
			local trunk = Build.part({
				Name = "Palm",
				Size = Vector3.new(1.6, 16, 1.6),
				CFrame = CFrame.new(p + Vector3.new(0, 8, 0)) * CFrame.Angles(0.12, a, 0.08),
				Material = Enum.Material.Wood,
				Color = Color3.fromRGB(110, 80, 50),
				Parent = props,
			})
			for k = 1, 5 do
				Build.part({
					Name = "Frond",
					Size = Vector3.new(1, 0.3, 9),
					CFrame = trunk.CFrame
						* CFrame.new(0, 8, 0)
						* CFrame.Angles(0, k * 1.26, 0)
						* CFrame.new(0, 0, -4)
						* CFrame.Angles(-0.35, 0, 0),
					Material = Enum.Material.Grass,
					Color = Color3.fromRGB(70, 140, 60),
					CanCollide = false,
					Parent = props,
				})
			end
		end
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
