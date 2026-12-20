--!strict
-- Builds every place in code: the Green Room hub, the Sunset Backlot arena and the
-- Glowshroom Marsh arena (unlocks on account day 4). Engine primitives only.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local World = {}

export type Arena = {
	id: string,
	name: string,
	center: Vector3,
	radius: number,
	folder: Folder,
	zone: Part,
	clock: number,
	ambient: Color3,
	fog: Color3,
}

World.HubCenter = Vector3.new(0, 0, 0)
World.arenas = {} :: { [string]: Arena }
World.stations = {} :: { [string]: BasePart }
World.root = nil :: Folder?
World.hubFolder = nil :: Folder?
World.starterCrate = nil :: BasePart?
World.screenLabel = nil :: TextLabel?
World.spawn = nil :: SpawnLocation?
World.stageLights = {} :: { BasePart }

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local inst: any = Instance.new(className)
	for k, v in props do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function block(
	parent: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	extra: { [string]: any }?
): Part
	local p = make("Part", {
		Anchored = true,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	}, nil)
	if extra then
		for k, v in extra do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function label(parent: Instance, text: string, color: Color3, size: UDim2?, offset: Vector3?): BillboardGui
	local gui = make("BillboardGui", {
		Size = size or UDim2.fromOffset(220, 60),
		StudsOffset = offset or Vector3.new(0, 4, 0),
		AlwaysOnTop = false,
		MaxDistance = 90,
		LightInfluence = 0,
	}, parent)
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = color,
		TextStrokeTransparency = 0.2,
	}, gui)
	return gui
end

local function cylinderCF(pos: Vector3): CFrame
	-- Roblox cylinders lie along X; rotate so the axis is vertical
	return CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
end

-- ---------------------------------------------------------------- lighting
function World.applyLighting(clock: number, ambient: Color3, fog: Color3)
	Lighting.ClockTime = clock
	Lighting.OutdoorAmbient = ambient
	Lighting.Ambient = ambient:Lerp(Color3.new(0, 0, 0), 0.5)
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Color = fog
		atmo.Decay = fog:Lerp(Color3.new(0, 0, 0), 0.4)
	end
end

local function buildLighting()
	Lighting.Brightness = 2.2
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	make("Atmosphere", { Density = 0.28, Offset = 0.1, Haze = 1.4, Glare = 0.6 }, Lighting)
	make("Sky", { SunAngularSize = 14, MoonAngularSize = 9, StarCount = 3000 }, Lighting)
	make("BloomEffect", { Intensity = 0.6, Size = 28, Threshold = 1.6 }, Lighting)
	make("SunRaysEffect", { Intensity = 0.06, Spread = 0.8 }, Lighting)
	make(
		"ColorCorrectionEffect",
		{ Saturation = 0.15, Contrast = 0.08, TintColor = Color3.fromRGB(255, 244, 232) },
		Lighting
	)
	World.applyLighting(17.4, Color3.fromRGB(160, 130, 120), Color3.fromRGB(255, 190, 150))
end

-- ---------------------------------------------------------------- hub
local STATIONS: { { id: string, title: string, angle: number, color: Color3 } } = {
	{ id = "wardrobe", title = "Wardrobe", angle = 30, color = Color3.fromRGB(255, 92, 170) },
	{ id = "cart", title = "Prop Cart", angle = 75, color = Color3.fromRGB(255, 196, 60) },
	{ id = "workshop", title = "Costume Workshop", angle = 120, color = Color3.fromRGB(90, 200, 255) },
	{ id = "trade", title = "Swap Meet", angle = 165, color = Color3.fromRGB(120, 230, 140) },
	{ id = "weekly", title = "Weekly Call Sheet", angle = 215, color = Color3.fromRGB(255, 140, 80) },
	{ id = "shop", title = "Gift Shop", angle = 265, color = Color3.fromRGB(200, 140, 255) },
	{ id = "director", title = "Director's Chair", angle = 320, color = Color3.fromRGB(255, 70, 70) },
}

local function buildHub(root: Folder)
	local hub = make("Folder", { Name = "GreenRoom" }, root)
	World.hubFolder = hub
	local c = World.HubCenter
	local floorColor = Color3.fromRGB(46, 36, 70)
	block(
		hub,
		Vector3.new(190, 2, 190),
		CFrame.new(c + Vector3.new(0, -1, 0)),
		floorColor,
		Enum.Material.SmoothPlastic,
		{ Name = "Floor" }
	)
	-- checkerboard studio tiles
	for i = -4, 4 do
		for j = -4, 4 do
			if (i + j) % 2 == 0 then
				block(
					hub,
					Vector3.new(20, 0.2, 20),
					CFrame.new(c + Vector3.new(i * 20, 0.1, j * 20)),
					Color3.fromRGB(60, 48, 92),
					Enum.Material.SmoothPlastic,
					{ CanCollide = false }
				)
			end
		end
	end
	-- walls
	for side = 0, 3 do
		local ang = side * math.pi / 2
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local cf = CFrame.lookAt(c + dir * 95 + Vector3.new(0, 14, 0), c + Vector3.new(0, 14, 0))
		block(hub, Vector3.new(190, 30, 2), cf, Color3.fromRGB(30, 24, 48), Enum.Material.SmoothPlastic)
		-- neon light strip
		block(
			hub,
			Vector3.new(186, 1, 0.6),
			cf * CFrame.new(0, 10, -1.2),
			Color3.fromRGB(255, 80, 160),
			Enum.Material.Neon,
			{ CanCollide = false }
		)
	end
	-- ceiling lights (rigs over the hub)
	for i = -2, 2 do
		local lamp = block(
			hub,
			Vector3.new(6, 1, 6),
			CFrame.new(c + Vector3.new(i * 32, 34, 0)),
			Color3.fromRGB(255, 240, 220),
			Enum.Material.Neon,
			{ CanCollide = false }
		)
		make("SpotLight", {
			Face = Enum.NormalId.Bottom,
			Angle = 70,
			Range = 50,
			Brightness = 2.2,
			Color = Color3.fromRGB(255, 226, 200),
		}, lamp)
		table.insert(World.stageLights, lamp)
	end
	-- central stage + spawn
	local stage = block(
		hub,
		Vector3.new(1.2, 30, 30),
		cylinderCF(c + Vector3.new(0, 0.6, 0)),
		Color3.fromRGB(240, 70, 140),
		Enum.Material.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder, Name = "Stage" }
	)
	block(
		hub,
		Vector3.new(1.3, 31, 31),
		cylinderCF(c + Vector3.new(0, 0.55, 0)),
		Color3.fromRGB(255, 220, 90),
		Enum.Material.Neon,
		{ Shape = Enum.PartType.Cylinder, CanCollide = false }
	)
	stage:SetAttribute("Role", "Stage")
	local spawn = make("SpawnLocation", {
		Name = "GreenRoomSpawn",
		Anchored = true,
		Size = Vector3.new(10, 0.4, 10),
		CFrame = CFrame.new(c + Vector3.new(0, 1.4, 4)),
		Neutral = true,
		Duration = 0,
		Transparency = 1,
		CanCollide = true,
	}, hub)
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	World.spawn = spawn

	-- Starter Crate: glowing, bouncing, a few steps in front of the spawn pad (H1: act within 10 s)
	local crate = block(
		hub,
		Vector3.new(4, 4, 4),
		CFrame.new(c + Vector3.new(0, 3.2, -8)),
		Color3.fromRGB(255, 200, 60),
		Enum.Material.Neon,
		{ Name = "StarterCrate", CanCollide = false }
	)
	make("PointLight", { Range = 18, Brightness = 3, Color = Color3.fromRGB(255, 210, 120) }, crate)
	make("Sparkles", { SparkleColor = Color3.fromRGB(255, 230, 120) }, crate)
	label(crate, "🎁", Color3.new(1, 1, 1), UDim2.fromOffset(80, 80), Vector3.new(0, 4.5, 0))
	World.starterCrate = crate

	-- On Air screen
	local screen = block(
		hub,
		Vector3.new(44, 20, 1),
		CFrame.lookAt(c + Vector3.new(0, 18, -93), c + Vector3.new(0, 18, 0)),
		Color3.fromRGB(10, 10, 16),
		Enum.Material.SmoothPlastic,
		{ Name = "OnAirScreen" }
	)
	local sg = make("SurfaceGui", {
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 20,
		LightInfluence = 0,
	}, screen)
	World.screenLabel = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(16, 10, 30),
		Text = "CHAOS CHANNEL",
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.fromRGB(255, 230, 120),
	}, sg)

	-- stations
	for _, s in STATIONS do
		local a = math.rad(s.angle)
		local pos = c + Vector3.new(math.cos(a), 0, math.sin(a)) * 46
		local cf = CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z))
		local booth = make("Model", { Name = "Station_" .. s.id }, hub)
		local counter = block(
			booth,
			Vector3.new(14, 4, 4),
			cf * CFrame.new(0, 2, 0),
			Color3.fromRGB(40, 30, 60),
			Enum.Material.SmoothPlastic
		)
		block(booth, Vector3.new(14.4, 0.6, 4.4), cf * CFrame.new(0, 4.2, 0), s.color, Enum.Material.Neon)
		block(
			booth,
			Vector3.new(16, 12, 1),
			cf * CFrame.new(0, 8, 4),
			Color3.fromRGB(28, 22, 44),
			Enum.Material.SmoothPlastic
		)
		local sign = block(booth, Vector3.new(14, 3, 0.6), cf * CFrame.new(0, 12.5, 3.3), s.color, Enum.Material.Neon)
		label(sign, s.title, Color3.new(1, 1, 1), UDim2.fromOffset(260, 56), Vector3.new(0, 3, 0))
		make("PointLight", { Range = 16, Brightness = 1.5, Color = s.color }, sign)
		local prompt = make("ProximityPrompt", {
			ActionText = "Open",
			ObjectText = s.title,
			HoldDuration = 0,
			MaxActivationDistance = 14,
			RequiresLineOfSight = false,
			KeyboardKeyCode = Enum.KeyCode.E,
		}, counter)
		prompt:SetAttribute("Panel", s.id)
		World.stations[s.id] = counter
	end
	-- Director's Chair: a big red chair on a riser
	local d = World.stations.director
	if d then
		local chair = block(
			hub,
			Vector3.new(4, 1, 4),
			d.CFrame * CFrame.new(0, 2.6, -6),
			Color3.fromRGB(200, 40, 40),
			Enum.Material.Fabric
		)
		block(
			hub,
			Vector3.new(4, 5, 0.8),
			chair.CFrame * CFrame.new(0, 2.5, 1.8),
			Color3.fromRGB(200, 40, 40),
			Enum.Material.Fabric
		)
	end
end

-- ---------------------------------------------------------------- arenas
local function prop(_parent: Instance, rng: Random, center: Vector3, radius: number, minR: number): Vector3
	local a = rng:NextNumber() * math.pi * 2
	local r = minR + math.sqrt(rng:NextNumber()) * (radius - minR)
	return center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

local function tree(parent: Instance, pos: Vector3, trunk: Color3, leaves: Color3, scale: number)
	local h = 10 * scale
	block(
		parent,
		Vector3.new(h, 2 * scale, 2 * scale),
		cylinderCF(pos + Vector3.new(0, h / 2, 0)),
		trunk,
		Enum.Material.Wood,
		{ Shape = Enum.PartType.Cylinder }
	)
	block(
		parent,
		Vector3.new(9, 9, 9) * scale,
		CFrame.new(pos + Vector3.new(0, h + 2 * scale, 0)),
		leaves,
		Enum.Material.Grass,
		{ Shape = Enum.PartType.Ball }
	)
end

local function buildBacklot(root: Folder, center: Vector3, radius: number): Folder
	local f = make("Folder", { Name = "SunsetBacklot" }, root)
	local terrain = Workspace.Terrain
	terrain:FillCylinder(CFrame.new(center + Vector3.new(0, -10, 0)), 20, radius + 60, Enum.Material.Grass)
	terrain:FillCylinder(CFrame.new(center + Vector3.new(0, -0.5, 0)), 1.2, 26, Enum.Material.Sand)
	local rng = Random.new(77)
	-- gentle hills for sightline breaks
	for _ = 1, 9 do
		local p = prop(f, rng, center, radius - 30, 50)
		terrain:FillBall(p + Vector3.new(0, -10, 0), rng:NextNumber(14, 22), Enum.Material.Grass)
	end
	-- movie-set street facades (cover with gaps)
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2 + 0.2
		local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * 95
		local cf = CFrame.lookAt(p, center) * CFrame.new(0, 9, 0)
		local hue = rng:NextNumber()
		block(f, Vector3.new(26, 18, 1.5), cf, Color3.fromHSV(hue, 0.35, 0.85), Enum.Material.WoodPlanks)
		for w = -1, 1 do
			block(
				f,
				Vector3.new(4, 4, 0.4),
				cf * CFrame.new(w * 8, 3, -1),
				Color3.fromRGB(255, 220, 150),
				Enum.Material.Neon,
				{ CanCollide = false }
			)
		end
		-- scaffold braces behind (the "it's a set" joke)
		block(f, Vector3.new(1, 18, 1), cf * CFrame.new(-10, 0, 5), Color3.fromRGB(120, 90, 60), Enum.Material.Wood)
		block(f, Vector3.new(1, 18, 1), cf * CFrame.new(10, 0, 5), Color3.fromRGB(120, 90, 60), Enum.Material.Wood)
	end
	-- crates, barrels, parked prop cars
	for _ = 1, 40 do
		local p = prop(f, rng, center, radius - 8, 20)
		local s = rng:NextNumber(3, 4.5)
		block(
			f,
			Vector3.new(s, s, s),
			CFrame.new(p + Vector3.new(0, s / 2, 0)) * CFrame.Angles(0, rng:NextNumber() * 6, 0),
			Color3.fromRGB(170, 120, 70),
			Enum.Material.WoodPlanks
		)
	end
	for _ = 1, 14 do
		local p = prop(f, rng, center, radius - 10, 25)
		block(
			f,
			Vector3.new(4, 3, 3),
			cylinderCF(p + Vector3.new(0, 2, 0)),
			Color3.fromRGB(200, 60, 50),
			Enum.Material.Metal,
			{ Shape = Enum.PartType.Cylinder }
		)
	end
	for _ = 1, 6 do
		local p = prop(f, rng, center, radius - 20, 40)
		local cf = CFrame.new(p + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, rng:NextNumber() * 6, 0)
		block(f, Vector3.new(12, 3, 6), cf, Color3.fromHSV(rng:NextNumber(), 0.6, 0.9), Enum.Material.SmoothPlastic)
		block(
			f,
			Vector3.new(6, 2.4, 5.6),
			cf * CFrame.new(-1, 2.6, 0),
			Color3.fromRGB(150, 200, 230),
			Enum.Material.Glass,
			{ Transparency = 0.3 }
		)
		for _, o in
			{ Vector3.new(4, -1.5, 3), Vector3.new(-4, -1.5, 3), Vector3.new(4, -1.5, -3), Vector3.new(-4, -1.5, -3) }
		do
			block(
				f,
				Vector3.new(1, 2.4, 2.4),
				cf * CFrame.new(o) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, 0),
				Color3.fromRGB(25, 25, 25),
				Enum.Material.Rubber,
				{ Shape = Enum.PartType.Cylinder, CanCollide = false }
			)
		end
	end
	for _ = 1, 24 do
		local p = prop(f, rng, center, radius + 10, 30)
		tree(
			f,
			p,
			Color3.fromRGB(110, 80, 50),
			Color3.fromHSV(0.25 + rng:NextNumber() * 0.08, 0.55, 0.6),
			rng:NextNumber(0.8, 1.3)
		)
	end
	-- spotlight towers at the edge
	for i = 1, 6 do
		local a = (i / 6) * math.pi * 2
		local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * (radius + 12)
		block(
			f,
			Vector3.new(2, 30, 2),
			CFrame.new(p + Vector3.new(0, 15, 0)),
			Color3.fromRGB(80, 80, 90),
			Enum.Material.Metal
		)
		local lamp = block(
			f,
			Vector3.new(4, 3, 4),
			CFrame.lookAt(p + Vector3.new(0, 31, 0), center),
			Color3.fromRGB(255, 240, 200),
			Enum.Material.Neon
		)
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle = 50
		spot.Range = 60
		spot.Brightness = 2
		spot.Color = Color3.fromRGB(255, 220, 170)
		spot.Parent = lamp
	end
	-- center stage for the final circle + camera crane prop
	block(
		f,
		Vector3.new(1, 36, 36),
		cylinderCF(center + Vector3.new(0, 0.5, 0)),
		Color3.fromRGB(240, 70, 140),
		Enum.Material.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder }
	)
	block(
		f,
		Vector3.new(2, 14, 2),
		CFrame.new(center + Vector3.new(20, 7, 20)),
		Color3.fromRGB(40, 40, 40),
		Enum.Material.Metal
	)
	block(
		f,
		Vector3.new(2, 2, 22),
		CFrame.new(center + Vector3.new(20, 14, 12)) * CFrame.Angles(math.rad(20), 0, 0),
		Color3.fromRGB(40, 40, 40),
		Enum.Material.Metal
	)
	return f
end

local function buildMarsh(root: Folder, center: Vector3, radius: number): Folder
	local f = make("Folder", { Name = "GlowshroomMarsh" }, root)
	local terrain = Workspace.Terrain
	terrain:FillCylinder(CFrame.new(center + Vector3.new(0, -10, 0)), 20, radius + 60, Enum.Material.Mud)
	local rng = Random.new(1337)
	for _ = 1, 10 do
		local p = prop(f, rng, center, radius - 20, 30)
		terrain:FillCylinder(CFrame.new(p + Vector3.new(0, -0.9, 0)), 2, rng:NextNumber(10, 18), Enum.Material.Water)
	end
	for _ = 1, 12 do
		local p = prop(f, rng, center, radius - 20, 40)
		terrain:FillBall(p + Vector3.new(0, -9, 0), rng:NextNumber(12, 18), Enum.Material.LeafyGrass)
	end
	-- glowshrooms: tall neon caps that light the night set
	for _ = 1, 34 do
		local p = prop(f, rng, center, radius, 18)
		local h = rng:NextNumber(4, 12)
		local col = if rng:NextNumber() < 0.5 then Color3.fromRGB(80, 255, 230) else Color3.fromRGB(255, 90, 220)
		block(
			f,
			Vector3.new(h, 1.6, 1.6),
			cylinderCF(p + Vector3.new(0, h / 2, 0)),
			Color3.fromRGB(230, 220, 200),
			Enum.Material.SmoothPlastic,
			{ Shape = Enum.PartType.Cylinder }
		)
		local cap = block(
			f,
			Vector3.new(h * 0.9, h * 0.35, h * 0.9),
			CFrame.new(p + Vector3.new(0, h, 0)),
			col,
			Enum.Material.Neon,
			{ Shape = Enum.PartType.Ball }
		)
		if rng:NextNumber() < 0.4 then
			make("PointLight", { Range = 20, Brightness = 1.4, Color = col }, cap)
		end
	end
	for _ = 1, 22 do
		local p = prop(f, rng, center, radius + 10, 25)
		tree(f, p, Color3.fromRGB(60, 50, 60), Color3.fromRGB(60, 90, 70), rng:NextNumber(0.9, 1.5))
	end
	-- sunken logs for cover
	for _ = 1, 16 do
		local p = prop(f, rng, center, radius - 10, 20)
		block(
			f,
			Vector3.new(14, 3, 3),
			cylinderCF(p + Vector3.new(0, 1, 0))
				* CFrame.Angles(rng:NextNumber() * 6, 0, 0)
				* CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(80, 60, 50),
			Enum.Material.Wood,
			{ Shape = Enum.PartType.Cylinder }
		)
	end
	block(
		f,
		Vector3.new(1, 36, 36),
		cylinderCF(center + Vector3.new(0, 0.5, 0)),
		Color3.fromRGB(60, 200, 180),
		Enum.Material.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder }
	)
	return f
end

local function zoneWall(parent: Instance, center: Vector3, radius: number): Part
	return block(
		parent,
		Vector3.new(80, radius * 2, radius * 2),
		cylinderCF(center + Vector3.new(0, 30, 0)),
		Color3.fromRGB(255, 70, 120),
		Enum.Material.ForceField,
		{
			Name = "ZoneWall",
			Shape = Enum.PartType.Cylinder,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 0.15,
		}
	)
end

function World.setZone(arena: Arena, radius: number, visible: boolean)
	local r = math.max(radius, 1)
	arena.zone.Size = Vector3.new(80, r * 2, r * 2)
	arena.zone.Transparency = if visible then 0.15 else 1
end

-- Raycast down onto the arena so spawns and chests sit on the ground.
function World.ground(pos: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local hit = Workspace:Raycast(pos + Vector3.new(0, 80, 0), Vector3.new(0, -200, 0), params)
	if hit then
		return hit.Position
	end
	return Vector3.new(pos.X, 0, pos.Z)
end

function World.randomPoint(arena: Arena, radius: number, rng: Random, minR: number?): Vector3
	local a = rng:NextNumber() * math.pi * 2
	local lo = minR or 0
	local r = lo + math.sqrt(rng:NextNumber()) * math.max(radius - lo, 1)
	return World.ground(arena.center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
end

function World.build()
	local root = make("Folder", { Name = "Set" }, Workspace)
	World.root = root
	buildLighting()
	buildHub(root)
	local backCenter = Vector3.new(0, 0, 900)
	local marshCenter = Vector3.new(900, 0, 900)
	local back = buildBacklot(root, backCenter, 170)
	local marsh = buildMarsh(root, marshCenter, 170)
	World.arenas.Backlot = {
		id = "Backlot",
		name = "Sunset Backlot",
		center = backCenter,
		radius = 170,
		folder = back,
		zone = zoneWall(back, backCenter, 170),
		clock = 17.4,
		ambient = Color3.fromRGB(160, 130, 120),
		fog = Color3.fromRGB(255, 190, 150),
	}
	World.arenas.Marsh = {
		id = "Marsh",
		name = "Glowshroom Marsh",
		center = marshCenter,
		radius = 170,
		folder = marsh,
		zone = zoneWall(marsh, marshCenter, 170),
		clock = 20.6,
		ambient = Color3.fromRGB(70, 90, 140),
		fog = Color3.fromRGB(90, 120, 170),
	}
	for _, a in World.arenas do
		World.setZone(a, a.radius, false)
	end
	-- kill plane safety
	Workspace.FallenPartsDestroyHeight = -120
end

return World
