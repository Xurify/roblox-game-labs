--!strict
-- World: builds the snowbound line, the five-car train, the stop platform and the depot
-- from engine primitives. The train never moves: the client scrolls scenery past it.
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local World = {}

export type Car = { index: number, x: number, model: Model, door: BasePart, spots: { Vector3 } }

World.CarLength = 24
World.CarPitch = 28
World.FloorY = 4
World.HalfWidth = 7
World.PlatformZ = 17

World.cars = {} :: { Car }
World.prompts = {} :: { [string]: { ProximityPrompt } }
World.platform = nil :: Folder?
World.depotProps = nil :: Folder?
World.clueFolder = nil :: Folder?
World.botFolder = nil :: Folder?
World.cabinShelf = nil :: Folder?
World.stationSign = nil :: TextLabel?
World.switchLever = nil :: BasePart?
World.repairGlow = nil :: BasePart?
World.brakeGlow = nil :: BasePart?
World.fireGlow = nil :: PointLight?
World.coalPile = nil :: BasePart?
World.brigCenter = Vector3.new(76, 6, 0)
World.spawn = nil :: SpawnLocation?

local root: Folder

local function carX(i: number): number
	return (i - 3) * World.CarPitch
end
World.carX = carX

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
	p.Parent = props.Parent
	return p
end
World.part = part

local function prompt(
	parent: BasePart,
	kind: string,
	action: string,
	object: string,
	hold: number,
	dist: number?
): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.HoldDuration = hold
	pp.MaxActivationDistance = dist or 10
	pp.RequiresLineOfSight = false
	pp.Style = Enum.ProximityPromptStyle.Default
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp.GamepadKeyCode = Enum.KeyCode.ButtonX
	pp:SetAttribute("Kind", kind)
	pp.Parent = parent
	World.prompts[kind] = World.prompts[kind] or {}
	table.insert(World.prompts[kind], pp)
	return pp
end
World.prompt = prompt

local function label(parent: BasePart, text: string, color: Color3, offsetY: number): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 44)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 60
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.3
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Parent = bb
	bb.Parent = parent
	return bb
end
World.label = label

-- ---------------------------------------------------------------- environment

local function buildEnvironment()
	local terrain = Workspace.Terrain
	terrain:Clear()
	-- snowfield the train sits on
	terrain:FillBlock(CFrame.new(0, -6, 0), Vector3.new(1024, 12, 1024), Enum.Material.Snow)
	-- railbed: packed snow strip under the train
	terrain:FillBlock(CFrame.new(0, -0.5, 0), Vector3.new(1024, 1, 16), Enum.Material.Glacier)
	-- drifts and hills either side; the scrolling scenery is client-side
	local rng = Random.new(7)
	for _ = 1, 40 do
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local z = side * rng:NextNumber(70, 380)
		local x = rng:NextNumber(-480, 480)
		terrain:FillBall(Vector3.new(x, -8, z), rng:NextNumber(20, 55), Enum.Material.Snow)
	end
	for _ = 1, 8 do
		local z = -rng:NextNumber(180, 400)
		terrain:FillBall(Vector3.new(rng:NextNumber(-400, 400), 0, z), rng:NextNumber(40, 80), Enum.Material.Glacier)
	end

	Lighting.ClockTime = 17.6
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(70, 82, 110)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 135, 165)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.GeographicLatitude = 65
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") or c:IsA("Sky") or c:IsA("PostEffect") then
			c:Destroy()
		end
	end
	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.34
	atmo.Offset = 0.1
	atmo.Color = Color3.fromRGB(198, 214, 235)
	atmo.Decay = Color3.fromRGB(110, 120, 160)
	atmo.Glare = 0.4
	atmo.Haze = 1.6
	atmo.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.StarCount = 4000
	sky.CelestialBodiesShown = true
	sky.SunAngularSize = 14
	sky.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Grade"
	cc.TintColor = Color3.fromRGB(235, 242, 255)
	cc.Saturation = -0.05
	cc.Contrast = 0.08
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
end

-- ---------------------------------------------------------------- the train

local WOOD = Color3.fromRGB(96, 58, 40)
local DARKWOOD = Color3.fromRGB(58, 36, 28)
local IRON = Color3.fromRGB(46, 48, 56)
local BRASS = Color3.fromRGB(200, 160, 70)
local RED = Color3.fromRGB(150, 34, 30)

local function buildCar(i: number): Car
	local x = carX(i)
	local L, H, W = World.CarLength, 15, World.HalfWidth
	local y = World.FloorY
	local model = Instance.new("Model")
	model.Name = "Car" .. i
	local paint = if i == 1 then Color3.fromRGB(52, 58, 72) else RED
	-- chassis + wheels
	part({
		Name = "Chassis",
		Size = Vector3.new(L + 2, 1.6, W * 2),
		Position = Vector3.new(x, y - 1.3, 0),
		Color = IRON,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	for _, dx in { -L / 2 + 4, L / 2 - 4 } do
		for _, z in { -W + 1.5, W - 1.5 } do
			part({
				Name = "Wheel",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(1, 3.2, 3.2),
				CFrame = CFrame.new(x + dx, y - 2.4, z) * CFrame.Angles(0, math.rad(90), 0),
				Color = IRON,
				Material = Enum.Material.DiamondPlate,
				Parent = model,
			})
		end
	end
	-- floor
	part({
		Name = "Floor",
		Size = Vector3.new(L, 1, W * 2),
		Position = Vector3.new(x, y - 0.5, 0),
		Color = DARKWOOD,
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	-- back wall (z = -W) with windows
	local segs = 4
	for s = 0, segs - 1 do
		local sx = x - L / 2 + (s + 0.5) * (L / segs)
		part({
			Name = "WallLow",
			Size = Vector3.new(L / segs, 4, 0.8),
			Position = Vector3.new(sx, y + 2, -W),
			Color = paint,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		part({
			Name = "Window",
			Size = Vector3.new(L / segs - 1.2, 8, 0.3),
			Position = Vector3.new(sx, y + 8, -W),
			Color = Color3.fromRGB(190, 220, 240),
			Material = Enum.Material.Glass,
			Transparency = 0.55,
			CastShadow = false,
			Parent = model,
		})
		part({
			Name = "WallHigh",
			Size = Vector3.new(L / segs, 3, 0.8),
			Position = Vector3.new(sx, y + 13.5, -W),
			Color = paint,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end
	-- front wall (z = +W) with a side door in the middle
	local doorW = 6
	local sideLen = (L - doorW) / 2
	for _, sgn in { -1, 1 } do
		local sx = x + sgn * (doorW / 2 + sideLen / 2)
		part({
			Name = "WallLow",
			Size = Vector3.new(sideLen, 4, 0.8),
			Position = Vector3.new(sx, y + 2, W),
			Color = paint,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		part({
			Name = "Window",
			Size = Vector3.new(sideLen - 1.2, 8, 0.3),
			Position = Vector3.new(sx, y + 8, W),
			Color = Color3.fromRGB(190, 220, 240),
			Material = Enum.Material.Glass,
			Transparency = 0.55,
			CastShadow = false,
			Parent = model,
		})
		part({
			Name = "WallHigh",
			Size = Vector3.new(sideLen, 3, 0.8),
			Position = Vector3.new(sx, y + 13.5, W),
			Color = paint,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end
	part({
		Name = "Lintel",
		Size = Vector3.new(doorW, 3, 0.8),
		Position = Vector3.new(x, y + 13.5, W),
		Color = paint,
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	local door = part({
		Name = "Door",
		Size = Vector3.new(doorW, 12, 0.6),
		Position = Vector3.new(x, y + 6, W),
		Color = DARKWOOD,
		Material = Enum.Material.Wood,
		Parent = model,
	})
	-- end walls with a gangway opening (except the loco nose, which is closed)
	for _, sgn in { -1, 1 } do
		local ex = x + sgn * L / 2
		if i == 1 and sgn == -1 then
			part({
				Name = "Nose",
				Size = Vector3.new(0.8, H, W * 2),
				Position = Vector3.new(ex, y + H / 2, 0),
				Color = paint,
				Material = Enum.Material.Metal,
				Parent = model,
			})
		else
			for _, zs in { -1, 1 } do
				part({
					Name = "EndWall",
					Size = Vector3.new(0.8, H, W - 3),
					Position = Vector3.new(ex, y + H / 2, zs * (3 + (W - 3) / 2)),
					Color = paint,
					Material = Enum.Material.WoodPlanks,
					Parent = model,
				})
			end
			part({
				Name = "EndLintel",
				Size = Vector3.new(0.8, 2, 6),
				Position = Vector3.new(ex, y + H - 1, 0),
				Color = paint,
				Material = Enum.Material.WoodPlanks,
				Transparency = 0.35,
				Parent = model,
			})
		end
	end
	-- gangway plate to the next car
	if i < 5 then
		part({
			Name = "Gangway",
			Size = Vector3.new(World.CarPitch - L + 0.4, 0.6, 6),
			Position = Vector3.new(x + World.CarPitch / 2, y - 0.3, 0),
			Color = IRON,
			Material = Enum.Material.DiamondPlate,
			Parent = model,
		})
		for _, zs in { -1, 1 } do
			part({
				Name = "Bellows",
				Size = Vector3.new(World.CarPitch - L, H - 1, 0.4),
				Position = Vector3.new(x + World.CarPitch / 2, y + (H - 1) / 2, zs * 3.2),
				Color = Color3.fromRGB(30, 30, 30),
				Material = Enum.Material.Fabric,
				Parent = model,
			})
		end
		part({
			Name = "BellowsTop",
			Size = Vector3.new(World.CarPitch - L, 0.4, 6.6),
			Position = Vector3.new(x + World.CarPitch / 2, y + H - 1, 0),
			Color = Color3.fromRGB(30, 30, 30),
			Material = Enum.Material.Fabric,
			Parent = model,
		})
	end
	-- translucent snow-dusted roof so the camera stays outside-in friendly
	local roof = part({
		Name = "Roof",
		Size = Vector3.new(L + 1, 0.6, W * 2 + 1.4),
		Position = Vector3.new(x, y + H + 0.3, 0),
		Color = Color3.fromRGB(235, 242, 250),
		Material = Enum.Material.Snow,
		Transparency = 0.82,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = model,
	})
	roof:SetAttribute("Roof", true)
	-- interior lamp
	local lamp = part({
		Name = "Lamp",
		Size = Vector3.new(1.2, 0.8, 1.2),
		Position = Vector3.new(x, y + H - 1.2, 0),
		Color = BRASS,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = model,
	})
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 196, 130)
	pl.Range = 22
	pl.Brightness = 1.4
	pl.Shadows = true
	pl.Parent = lamp
	-- sweep station (a gauge every car has)
	local gauge = part({
		Name = "Gauge",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 2.2, 2.2),
		CFrame = CFrame.new(x + 6, y + 5, -W + 0.7) * CFrame.Angles(0, math.rad(90), 0),
		Color = BRASS,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	prompt(gauge, "Patrol", "Sweep & check gauges", World.carName(i), 3)

	model.Parent = root
	local spots = {
		Vector3.new(x - 7, y + 3, -3),
		Vector3.new(x + 7, y + 3, 3),
		Vector3.new(x, y + 3, 0),
		Vector3.new(x - 4, y + 3, 3.5),
		Vector3.new(x + 4, y + 3, -3.5),
	}
	return { index = i, x = x, model = model, door = door, spots = spots }
end

function World.carName(i: number): string
	return ({ "Locomotive", "Tender", "Galley", "Bunk Car", "Caboose", "Platform" })[i] or "Train"
end

local function buildProps()
	local y = World.FloorY
	local W = World.HalfWidth
	-- 1 Locomotive: boiler + firebox, coal chute, engine panel
	local c1 = World.cars[1].model
	local x1 = carX(1)
	part({
		Name = "Boiler",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(8, 8, 8),
		CFrame = CFrame.new(x1 - 8, y + 4.5, 0),
		Color = IRON,
		Material = Enum.Material.Metal,
		Parent = c1,
	})
	local firebox = part({
		Name = "Firebox",
		Size = Vector3.new(1, 3, 4),
		Position = Vector3.new(x1 - 3.6, y + 2, 0),
		Color = Color3.fromRGB(255, 120, 40),
		Material = Enum.Material.Neon,
		Parent = c1,
	})
	local fl = Instance.new("PointLight")
	fl.Color = Color3.fromRGB(255, 140, 60)
	fl.Range = 18
	fl.Brightness = 3
	fl.Parent = firebox
	World.fireGlow = fl
	local fire = Instance.new("Fire")
	fire.Size = 4
	fire.Heat = 6
	fire.Color = Color3.fromRGB(255, 120, 40)
	fire.SecondaryColor = Color3.fromRGB(255, 220, 90)
	fire.Parent = firebox
	local chute = part({
		Name = "CoalChute",
		Size = Vector3.new(4, 2.2, 4),
		Position = Vector3.new(x1 + 2, y + 1.1, -4),
		Color = Color3.fromRGB(25, 25, 28),
		Material = Enum.Material.Slate,
		Parent = c1,
	})
	World.coalPile = chute
	prompt(chute, "Shovel", "Shovel coal", "Firebox", 1.2, 12)
	label(chute, "SHOVEL COAL", Color3.fromRGB(255, 210, 120), 3.5)
	local panel = part({
		Name = "EnginePanel",
		Size = Vector3.new(4, 4, 0.6),
		Position = Vector3.new(x1 - 1, y + 3, W - 0.8),
		Color = BRASS,
		Material = Enum.Material.Metal,
		Parent = c1,
	})
	prompt(panel, "Repair", "Repair engine", "Engine valves", 6, 10)
	World.repairGlow = panel

	-- 2 Tender: coal bunker that shows the coal stock
	local c2 = World.cars[2].model
	local x2 = carX(2)
	local bunker = part({
		Name = "Bunker",
		Size = Vector3.new(16, 3, 5),
		Position = Vector3.new(x2, y + 1.5, -4.3),
		Color = Color3.fromRGB(22, 22, 24),
		Material = Enum.Material.Slate,
		Parent = c2,
	})
	bunker:SetAttribute("CoalVisual", true)
	part({
		Name = "BunkerRim",
		Size = Vector3.new(16.4, 0.6, 5.4),
		Position = Vector3.new(x2, y + 0.3, -4.3),
		Color = IRON,
		Material = Enum.Material.Metal,
		Parent = c2,
	})

	-- 3 Galley: stove + table
	local c3 = World.cars[3].model
	local x3 = carX(3)
	local stove = part({
		Name = "GalleyStove",
		Size = Vector3.new(5, 3.5, 3),
		Position = Vector3.new(x3 - 6, y + 1.75, -W + 2),
		Color = IRON,
		Material = Enum.Material.Metal,
		Parent = c3,
	})
	part({
		Name = "StewPot",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.6, 2.2, 2.2),
		CFrame = CFrame.new(x3 - 6, y + 4.3, -W + 2) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(80, 80, 90),
		Material = Enum.Material.Metal,
		Parent = c3,
	})
	prompt(stove, "Cook", "Cook a meal", "Galley stove", 2.5)
	part({
		Name = "Table",
		Size = Vector3.new(8, 0.5, 3.5),
		Position = Vector3.new(x3 + 5, y + 2.6, -W + 2.5),
		Color = WOOD,
		Material = Enum.Material.Wood,
		Parent = c3,
	})

	-- 4 Bunk car: bunks, warm stove, cabin shelf
	local c4 = World.cars[4].model
	local x4 = carX(4)
	for k = 0, 2 do
		part({
			Name = "Bunk",
			Size = Vector3.new(6, 0.6, 3),
			Position = Vector3.new(x4 - 7 + k * 7, y + 1.5, -W + 2),
			Color = WOOD,
			Material = Enum.Material.Wood,
			Parent = c4,
		})
		part({
			Name = "BunkUpper",
			Size = Vector3.new(6, 0.6, 3),
			Position = Vector3.new(x4 - 7 + k * 7, y + 5.5, -W + 2),
			Color = WOOD,
			Material = Enum.Material.Wood,
			Parent = c4,
		})
		part({
			Name = "Blanket",
			Size = Vector3.new(5.6, 0.3, 2.6),
			Position = Vector3.new(x4 - 7 + k * 7, y + 2, -W + 2),
			Color = Color3.fromRGB(70, 90, 140),
			Material = Enum.Material.Fabric,
			Parent = c4,
		})
	end
	local warm = part({
		Name = "PotBellyStove",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, 3, 3),
		CFrame = CFrame.new(x4 + 8, y + 2, W - 2.2) * CFrame.Angles(0, 0, math.rad(90)),
		Color = IRON,
		Material = Enum.Material.Metal,
		Parent = c4,
	})
	prompt(warm, "Stoke", "Stoke the stove", "Bunk car heat", 2)
	local wl = Instance.new("PointLight")
	wl.Color = Color3.fromRGB(255, 150, 80)
	wl.Range = 12
	wl.Parent = warm
	local shelf = Instance.new("Folder")
	shelf.Name = "CabinShelf"
	shelf.Parent = c4
	World.cabinShelf = shelf
	part({
		Name = "Shelf",
		Size = Vector3.new(14, 0.4, 1.6),
		Position = Vector3.new(x4 - 2, y + 8, W - 1.4),
		Color = WOOD,
		Material = Enum.Material.Wood,
		Parent = c4,
	})

	-- 5 Caboose: brake wheel, rear balcony, brig cage
	local c5 = World.cars[5].model
	local x5 = carX(5)
	local wheel = part({
		Name = "BrakeWheel",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 3, 3),
		CFrame = CFrame.new(x5 + 9, y + 4, -3) * CFrame.Angles(0, 0, 0),
		Color = BRASS,
		Material = Enum.Material.Metal,
		Parent = c5,
	})
	prompt(wheel, "FixBrakes", "Fix the brakes", "Brake wheel", 3)
	World.brakeGlow = wheel
	-- balcony + brig
	local bx = x5 + World.CarLength / 2 + 6
	part({
		Name = "Balcony",
		Size = Vector3.new(12, 1, W * 2),
		Position = Vector3.new(bx, y - 0.5, 0),
		Color = IRON,
		Material = Enum.Material.DiamondPlate,
		Parent = c5,
	})
	for k = -6, 6, 2 do
		part({
			Name = "Bar",
			Size = Vector3.new(0.4, 10, 0.4),
			Position = Vector3.new(bx + 6, y + 5, k),
			Color = IRON,
			Material = Enum.Material.Metal,
			Parent = c5,
		})
		part({
			Name = "Bar",
			Size = Vector3.new(0.4, 10, 0.4),
			Position = Vector3.new(bx + k * 0.9, y + 5, W),
			Color = IRON,
			Material = Enum.Material.Metal,
			Parent = c5,
		})
		part({
			Name = "Bar",
			Size = Vector3.new(0.4, 10, 0.4),
			Position = Vector3.new(bx + k * 0.9, y + 5, -W),
			Color = IRON,
			Material = Enum.Material.Metal,
			Parent = c5,
		})
	end
	part({
		Name = "BrigGate",
		Size = Vector3.new(0.4, 10, W * 2),
		Position = Vector3.new(bx - 6, y + 5, 0),
		Color = IRON,
		Material = Enum.Material.ForceField,
		Transparency = 0.6,
		Parent = c5,
	})
	part({
		Name = "BrigRoof",
		Size = Vector3.new(12, 0.4, W * 2),
		Position = Vector3.new(bx, y + 10, 0),
		Color = IRON,
		Material = Enum.Material.Metal,
		Transparency = 0.5,
		Parent = c5,
	})
	local bsign = part({
		Name = "BrigSign",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Position = Vector3.new(bx, y + 11, 0),
		Transparency = 1,
		CanCollide = false,
		Parent = c5,
	})
	label(bsign, "THE BRIG", Color3.fromRGB(255, 120, 110), 1)
	World.brigCenter = Vector3.new(bx, y + 3, 0)
end

-- ---------------------------------------------------------------- platform (stops only)

local function buildPlatform()
	local y = World.FloorY
	local pz = World.PlatformZ
	local plat = Instance.new("Folder")
	plat.Name = "Platform"
	part({
		Name = "Deck",
		Size = Vector3.new(150, 1, 16),
		Position = Vector3.new(0, y - 0.5, pz),
		Color = Color3.fromRGB(120, 110, 100),
		Material = Enum.Material.Cobblestone,
		Parent = plat,
	})
	part({
		Name = "Step",
		Size = Vector3.new(150, 1, 2.2),
		Position = Vector3.new(0, y - 0.5, World.HalfWidth + 1.1),
		Color = Color3.fromRGB(100, 90, 80),
		Material = Enum.Material.Concrete,
		Parent = plat,
	})
	-- snowy shelter roof + posts
	for k = -60, 60, 20 do
		part({
			Name = "Post",
			Size = Vector3.new(0.8, 12, 0.8),
			Position = Vector3.new(k, y + 6, pz + 6),
			Color = DARKWOOD,
			Material = Enum.Material.Wood,
			Parent = plat,
		})
		local lampPart = part({
			Name = "PlatformLamp",
			Size = Vector3.new(1, 1, 1),
			Position = Vector3.new(k, y + 10.5, pz + 5),
			Color = BRASS,
			Material = Enum.Material.Neon,
			Parent = plat,
		})
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 200, 140)
		pl.Range = 20
		pl.Parent = lampPart
	end
	part({
		Name = "Canopy",
		Size = Vector3.new(150, 0.8, 9),
		Position = Vector3.new(0, y + 12, pz + 4),
		Color = Color3.fromRGB(240, 245, 252),
		Material = Enum.Material.Snow,
		Parent = plat,
	})
	-- station sign
	local signPost = part({
		Name = "Sign",
		Size = Vector3.new(26, 4, 0.6),
		Position = Vector3.new(0, y + 8, pz + 7.6),
		Color = Color3.fromRGB(30, 40, 60),
		Material = Enum.Material.Wood,
		Parent = plat,
	})
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0
	local st = Instance.new("TextLabel")
	st.Size = UDim2.fromScale(1, 1)
	st.BackgroundTransparency = 1
	st.TextColor3 = Color3.fromRGB(255, 236, 190)
	st.Font = Enum.Font.FredokaOne
	st.TextScaled = true
	st.Text = "Frostline Depot"
	st.Parent = sg
	sg.Parent = signPost
	-- SurfaceGui faces -Z by default ("Front"); rotate the sign to face the train
	signPost.CFrame = CFrame.new(signPost.Position) * CFrame.Angles(0, math.rad(180), 0)
	World.stationSign = st

	-- scavenging spots
	local coal = part({
		Name = "CoalHeap",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(9, 5, 9),
		Position = Vector3.new(-40, y + 0.5, pz + 1),
		Color = Color3.fromRGB(28, 28, 30),
		Material = Enum.Material.Slate,
		Parent = plat,
	})
	prompt(coal, "GatherCoal", "Gather coal", "Coal heap", 2.5, 12)
	label(coal, "COAL", Color3.fromRGB(200, 200, 210), 4)
	local snare = part({
		Name = "Snares",
		Size = Vector3.new(6, 2, 4),
		Position = Vector3.new(-5, y + 1, pz + 3),
		Color = WOOD,
		Material = Enum.Material.WoodPlanks,
		Parent = plat,
	})
	prompt(snare, "GatherMeat", "Check snares", "Hunting snares", 2.5, 12)
	label(snare, "SNARES", Color3.fromRGB(240, 200, 160), 3)
	local crates = part({
		Name = "Crates",
		Size = Vector3.new(5, 4, 5),
		Position = Vector3.new(25, y + 2, pz + 2),
		Color = Color3.fromRGB(140, 100, 60),
		Material = Enum.Material.WoodPlanks,
		Parent = plat,
	})
	prompt(crates, "Search", "Search crates", "Abandoned freight", 2, 12)
	label(crates, "CRATES", Color3.fromRGB(240, 220, 170), 3.5)
	local lever = part({
		Name = "JunctionLever",
		Size = Vector3.new(1, 5, 1),
		Position = Vector3.new(55, y + 2.5, pz),
		Color = Color3.fromRGB(230, 60, 50),
		Material = Enum.Material.Metal,
		Parent = plat,
	})
	prompt(lever, "ThrowSwitch", "Throw switch", "Junction lever", 2, 12)
	label(lever, "JUNCTION", Color3.fromRGB(255, 150, 140), 3.5)
	World.switchLever = lever

	-- depot hub props (Depot phase + intermission only)
	local depot = Instance.new("Folder")
	depot.Name = "DepotProps"
	local booths: { { any } } = {
		{ "Merchant", "Wandering merchant", -60, Color3.fromRGB(120, 80, 160) },
		{ "Loom", "Coat loom (overnight)", -22, Color3.fromRGB(70, 130, 170) },
		{ "Bulletin", "Weekly bulletin", 12, Color3.fromRGB(170, 130, 60) },
		{ "Locker", "Your locker", 40, Color3.fromRGB(60, 140, 90) },
		{ "SwapPost", "Swap post & trades", 64, Color3.fromRGB(160, 70, 70) },
	}
	for _, b in booths do
		local booth = part({
			Name = tostring(b[1]),
			Size = Vector3.new(5, 6, 3),
			Position = Vector3.new(b[3] :: number, y + 3, pz + 6),
			Color = b[4] :: Color3,
			Material = Enum.Material.WoodPlanks,
			Parent = depot,
		})
		label(booth, string.upper(tostring(b[2])), Color3.fromRGB(255, 255, 255), 4.5)
		prompt(booth, "Menu:" .. tostring(b[1]), "Open", tostring(b[2]), 0, 12)
	end
	depot.Parent = plat
	World.depotProps = depot
	World.platform = plat
	plat.Parent = root
end

function World.setPlatform(visible: boolean, stationName: string, depot: boolean, junction: boolean)
	local plat = World.platform
	if not plat then
		return
	end
	plat.Parent = if visible then root else ServerStorage
	if World.stationSign then
		World.stationSign.Text = stationName
	end
	local dp = World.depotProps
	if dp then
		dp.Parent = if depot then plat else ServerStorage
	end
	local lever = World.switchLever
	if lever then
		lever.Transparency = if junction then 0 else 1
		lever.CanCollide = junction
		for _, d in lever:GetDescendants() do
			if d:IsA("ProximityPrompt") or d:IsA("BillboardGui") then
				d.Enabled = junction
			end
		end
	end
	for _, car in World.cars do
		car.door.Transparency = if visible then 0.85 else 0
		car.door.CanCollide = not visible
	end
end

-- Car index for a world position: 1..5 inside the train, 6 on the platform, 0 elsewhere.
function World.carAt(pos: Vector3): number
	if pos.Z > World.HalfWidth + 0.5 then
		return if pos.Z < World.PlatformZ + 9 then 6 else 0
	end
	if math.abs(pos.Z) > World.HalfWidth + 0.5 then
		return 0
	end
	local i = math.floor((pos.X + 3 * World.CarPitch - World.CarPitch / 2) / World.CarPitch + 1)
	return math.clamp(i, 1, 5)
end

function World.insideBounds(pos: Vector3, platformOpen: boolean): boolean
	if pos.Y < World.FloorY - 4 then
		return false
	end
	local maxZ = if platformOpen then World.PlatformZ + 9 else World.HalfWidth + 0.5
	return pos.Z > -World.HalfWidth - 0.5 and pos.Z < maxZ and pos.X > carX(1) - 14 and pos.X < carX(5) + 26
end

function World.build()
	local existing = Workspace:FindFirstChild("Frostline")
	if existing then
		existing:Destroy()
	end
	root = Instance.new("Folder")
	root.Name = "Frostline"
	root.Parent = Workspace
	buildEnvironment()
	World.cars = {}
	World.prompts = {}
	for i = 1, 5 do
		World.cars[i] = buildCar(i)
	end
	buildProps()
	buildPlatform()
	local clues = Instance.new("Folder")
	clues.Name = "Clues"
	clues.Parent = root
	World.clueFolder = clues
	local bots = Instance.new("Folder")
	bots.Name = "Crew"
	bots.Parent = root
	World.botFolder = bots
	-- spawn beside the glowing coal chute: first action within seconds, no reading needed
	local sp = Instance.new("SpawnLocation")
	sp.Name = "CrewSpawn"
	sp.Anchored = true
	sp.Size = Vector3.new(6, 0.4, 5)
	sp.Position = Vector3.new(carX(1) + 6, World.FloorY + 0.2, -2)
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Neutral = true
	sp.Duration = 0
	sp.Parent = root
	World.spawn = sp
	return root
end

function World.root(): Folder
	return root
end

return World
