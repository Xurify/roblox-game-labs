--!strict
-- Builds Emberwood Lodge (hub) and the Hunt Arena entirely from engine primitives,
-- plus actor rigs, wildlife rigs, trophy plinth displays and ephemeral combat FX.

local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local World = {}

local function toColor3(rgb: { number }): Color3
	return Color3.new(rgb[1] or 1, rgb[2] or 1, rgb[3] or 1)
end
World.toColor3 = toColor3

local function makePart(props: { [string]: any }, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = if props.Anchored ~= nil then props.Anchored :: boolean else true
	part.CanCollide = if props.CanCollide ~= nil then props.CanCollide :: boolean else true
	part.CastShadow = if props.CastShadow ~= nil then props.CastShadow :: boolean else true
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Color = props.Color or Color3.fromRGB(160, 160, 160)
	part.Size = props.Size or Vector3.new(4, 1, 4)
	part.CFrame = props.CFrame or CFrame.new(props.Position or Vector3.zero)
	part.Transparency = props.Transparency or 0
	part.Shape = props.Shape or Enum.PartType.Block
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Name = props.Name or "Part"
	part.Parent = parent
	return part
end

local function makeSign(parent: Instance, text: string, color: Color3, offset: Vector3?, width: number?)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(width or 220, 44)
	billboard.StudsOffset = offset or Vector3.new(0, 4.5, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 120
	billboard.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(18, 16, 20)
	label.BackgroundTransparency = 0.25
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 1.5
	stroke.Transparency = 0.35
	stroke.Parent = label
end

export type Handles = {
	root: Folder,
	lodge: Folder,
	arena: Folder,
	fx: Folder,
	actors: Folder,
	dummy: Model,
	dummyPart: BasePart,
	hotspotBeacons: { { pad: Part, beam: Part, light: PointLight } },
	beaconCore: Part,
	beaconRing: Part,
	beaconLight: PointLight,
	trophyPlinths: { { base: Part, mount: Folder, label: TextLabel } },
	benchSlots: { { pad: Part, glow: Part, label: TextLabel } },
	atmosphere: Atmosphere,
	bloom: BloomEffect,
	colorCorrection: ColorCorrectionEffect,
	moonActive: boolean,
	groundY: (x: number, z: number) -> number,
	arenaOrigin: Vector3,
}

-- Deterministic compact vertical terrain height function (matches built arena geometry).
local function makeGroundHeight(cfg: any): (number, number) -> number
	local perches = cfg.Arena.Perches
	return function(x: number, z: number): number
		local height = 0
		for index, perch in perches do
			local dx = x - perch.x
			local dz = z - perch.z
			local distSq = dx * dx + dz * dz
			local radius = if index <= 4 then 20 else 16
			if distSq < radius * radius then
				local top = if index <= 4 then 10 else 14
				local dist = math.sqrt(distSq)
				if dist < radius - 5 then
					height = math.max(height, top)
				else
					local blend = 1 - (dist - (radius - 5)) / 5
					height = math.max(height, top * blend)
				end
			end
		end
		return height
	end
end

local function buildAtmosphere(): (Atmosphere, BloomEffect, ColorCorrectionEffect)
	Lighting.ClockTime = 17.6
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(68, 56, 52)
	Lighting.OutdoorAmbient = Color3.fromRGB(115, 92, 78)
	Lighting.ExposureCompensation = 0.1
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 900

	local oldAtmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if oldAtmo then
		oldAtmo:Destroy()
	end
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.25
	atmosphere.Color = Color3.fromRGB(220, 170, 130)
	atmosphere.Decay = Color3.fromRGB(100, 72, 68)
	atmosphere.Glare = 0.3
	atmosphere.Haze = 1.4
	atmosphere.Parent = Lighting

	local oldBloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if oldBloom then
		oldBloom:Destroy()
	end
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.15
	bloom.Parent = Lighting

	local oldCc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if oldCc then
		oldCc:Destroy()
	end
	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Saturation = 0.12
	colorCorrection.Contrast = 0.08
	colorCorrection.TintColor = Color3.fromRGB(255, 244, 232)
	colorCorrection.Parent = Lighting

	return atmosphere, bloom, colorCorrection
end

function World.setBloodMoon(handles: Handles, active: boolean)
	if handles.moonActive == active then
		return
	end
	handles.moonActive = active
	if active then
		Lighting.ClockTime = 0.8
		Lighting.Brightness = 1.6
		Lighting.Ambient = Color3.fromRGB(95, 28, 32)
		Lighting.OutdoorAmbient = Color3.fromRGB(140, 42, 40)
		handles.atmosphere.Color = Color3.fromRGB(210, 55, 45)
		handles.atmosphere.Decay = Color3.fromRGB(60, 12, 18)
		handles.atmosphere.Density = 0.42
		handles.colorCorrection.TintColor = Color3.fromRGB(255, 195, 190)
		handles.colorCorrection.Contrast = 0.18
	else
		Lighting.ClockTime = 17.6
		Lighting.Brightness = 2.4
		Lighting.Ambient = Color3.fromRGB(68, 56, 52)
		Lighting.OutdoorAmbient = Color3.fromRGB(115, 92, 78)
		handles.atmosphere.Color = Color3.fromRGB(220, 170, 130)
		handles.atmosphere.Decay = Color3.fromRGB(100, 72, 68)
		handles.atmosphere.Density = 0.28
		handles.colorCorrection.TintColor = Color3.fromRGB(255, 244, 232)
		handles.colorCorrection.Contrast = 0.08
	end
end

local function buildTree(parent: Instance, pos: Vector3, scale: number)
	local trunkH = 14 * scale
	makePart({
		Name = "Trunk",
		Size = Vector3.new(2.2 * scale, trunkH, 2.2 * scale),
		Position = pos + Vector3.new(0, trunkH / 2, 0),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(82, 56, 40),
	}, parent)
	makePart({
		Name = "Canopy",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(12 * scale, 7 * scale, 12 * scale),
		Position = pos + Vector3.new(0, trunkH + 1.5 * scale, 0),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(48, 86, 46),
		CanCollide = false,
	}, parent)
	makePart({
		Name = "CanopyTop",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(8 * scale, 5 * scale, 8 * scale),
		Position = pos + Vector3.new(1.5 * scale, trunkH + 4 * scale, -1 * scale),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(62, 108, 54),
		CanCollide = false,
	}, parent)
end

local function buildLodge(lodge: Folder): (Model, BasePart, { any }, { any })
	-- Timber perimeter pillars & warm rafters
	for i = 0, 7 do
		local angle = (i / 8) * math.pi * 2
		local px, pz = math.cos(angle) * 68, math.sin(angle) * 68
		makePart({
			Name = "Pillar",
			Size = Vector3.new(5, 26, 5),
			Position = Vector3.new(px, 13, pz),
			Material = Enum.Material.Wood,
			Color = Color3.fromRGB(92, 60, 38),
		}, lodge)
		local lantern = makePart({
			Name = "Lantern",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2, 2, 2),
			Position = Vector3.new(px * 0.9, 14, pz * 0.9),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 175, 85),
			CanCollide = false,
		}, lodge)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 175, 85)
		light.Brightness = 1.6
		light.Range = 28
		light.Parent = lantern
	end

	-- Outer stone railing
	for _, side in
		{
			{ pos = Vector3.new(0, 2, -96), size = Vector3.new(196, 4, 4) },
			{ pos = Vector3.new(0, 2, 96), size = Vector3.new(196, 4, 4) },
			{ pos = Vector3.new(-96, 2, 0), size = Vector3.new(4, 4, 196) },
			{ pos = Vector3.new(96, 2, 0), size = Vector3.new(4, 4, 196) },
		}
	do
		makePart({
			Name = "Wall",
			Size = side.size,
			Position = side.pos,
			Material = Enum.Material.Cobblestone,
			Color = Color3.fromRGB(95, 82, 74),
		}, lodge)
	end

	-- Central Hearth Firepit
	makePart({
		Name = "HearthRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.2, 16, 16),
		CFrame = CFrame.new(0, 1.1, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(70, 62, 58),
	}, lodge)
	local ember = makePart({
		Name = "EmberCore",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(5, 3, 5),
		Position = Vector3.new(0, 1.8, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 120, 35),
		CanCollide = false,
	}, lodge)
	local hearthLight = Instance.new("PointLight")
	hearthLight.Color = Color3.fromRGB(255, 140, 55)
	hearthLight.Brightness = 3.2
	hearthLight.Range = 55
	hearthLight.Parent = ember
	local fire = Instance.new("ParticleEmitter")
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 210, 90), Color3.fromRGB(255, 65, 20))
	fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0.2) })
	fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	fire.Lifetime = NumberRange.new(0.6, 1.3)
	fire.Rate = 28
	fire.Speed = NumberRange.new(5, 10)
	fire.LightEmission = 0.9
	fire.Parent = ember
	makeSign(ember, "EMBERWOOD LODGE", Color3.fromRGB(255, 205, 120), Vector3.new(0, 9, 0), 260)

	-- Deploy Gate (North-ish toward the arena +z)
	local gateBase = makePart({
		Name = "DeployGate",
		Size = Vector3.new(20, 0.6, 14),
		Position = Vector3.new(0, 0.3, 56),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 145, 45),
		Transparency = 0.35,
	}, lodge)
	makePart({
		Name = "GateLeft",
		Size = Vector3.new(3.5, 18, 3.5),
		Position = Vector3.new(-10, 9, 56),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(60, 52, 50),
	}, lodge)
	makePart({
		Name = "GateRight",
		Size = Vector3.new(3.5, 18, 3.5),
		Position = Vector3.new(10, 9, 56),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(60, 52, 50),
	}, lodge)
	makePart({
		Name = "GateArch",
		Size = Vector3.new(24, 3, 4),
		Position = Vector3.new(0, 18, 56),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(110, 68, 42),
	}, lodge)
	makeSign(gateBase, "HUNT GATE • DEPLOY", Color3.fromRGB(255, 190, 95), Vector3.new(0, 22, 0), 260)

	-- Practice Target Dummy (right in front of spawn so player can act immediately!)
	local dummy = Instance.new("Model")
	dummy.Name = "PracticeDummy"
	dummy.Parent = lodge
	makePart({
		Name = "Base",
		Size = Vector3.new(5, 1, 5),
		Position = Vector3.new(18, 0.5, 34),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(70, 65, 65),
	}, dummy)
	local dummyBody = makePart({
		Name = "Body",
		Size = Vector3.new(4, 6, 3),
		Position = Vector3.new(18, 4.2, 34),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(165, 92, 52),
	}, dummy)
	makePart({
		Name = "Bullseye",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 3.2, 3.2),
		CFrame = CFrame.new(18, 4.5, 32.3) * CFrame.Angles(0, math.pi / 2, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 95, 60),
		CanCollide = false,
	}, dummy)
	makeSign(dummyBody, "PRACTICE TARGET (TAP FIRE)", Color3.fromRGB(255, 130, 85), Vector3.new(0, 5.5, 0), 240)
	dummy.PrimaryPart = dummyBody

	-- Trophy Wall (West side: 10 pedestals)
	local trophyPlinths = {}
	local wallBack = makePart({
		Name = "TrophyWallBack",
		Size = Vector3.new(4, 18, 70),
		Position = Vector3.new(-62, 9, 0),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(68, 44, 30),
	}, lodge)
	makeSign(wallBack, "TROPHY WALL", Color3.fromRGB(255, 215, 130), Vector3.new(0, 12, 0), 220)
	for i = 1, 10 do
		local z = -30 + (i - 1) * 6.6
		local base = makePart({
			Name = "Plinth" .. i,
			Size = Vector3.new(4.2, 2.2, 4.2),
			Position = Vector3.new(-55, 1.1, z),
			Material = Enum.Material.Marble,
			Color = Color3.fromRGB(78, 72, 68),
		}, lodge)
		local mount = Instance.new("Folder")
		mount.Name = "Mount"
		mount.Parent = base
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(120, 28)
		gui.StudsOffset = Vector3.new(0, 5.8, 0)
		gui.MaxDistance = 60
		gui.Parent = base
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 0.4
		label.BackgroundColor3 = Color3.fromRGB(16, 14, 18)
		label.BorderSizePixel = 0
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(220, 210, 195)
		label.Text = "Empty"
		label.Parent = gui
		table.insert(trophyPlinths, { base = base, mount = mount, label = label })
	end

	-- Workshop Benches (East side: 3 benches)
	local benchSlots = {}
	local benchHeader = makePart({
		Name = "WorkshopSign",
		Size = Vector3.new(2, 10, 30),
		Position = Vector3.new(60, 5, 0),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(72, 48, 34),
	}, lodge)
	makeSign(benchHeader, "WORKSHOP • CURE & INFUSE", Color3.fromRGB(130, 225, 255), Vector3.new(0, 8, 0), 260)
	for i = 1, 3 do
		local z = -14 + (i - 1) * 14
		local pad = makePart({
			Name = "Bench" .. i,
			Size = Vector3.new(7, 3, 9),
			Position = Vector3.new(50, 1.5, z),
			Material = Enum.Material.WoodPlanks,
			Color = Color3.fromRGB(115, 78, 48),
		}, lodge)
		local glow = makePart({
			Name = "BenchGlow",
			Size = Vector3.new(5, 0.3, 7),
			Position = Vector3.new(50, 3.15, z),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(80, 120, 140),
			Transparency = 0.4,
			CanCollide = false,
		}, lodge)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(160, 34)
		gui.StudsOffset = Vector3.new(0, 4.5, 0)
		gui.MaxDistance = 70
		gui.Parent = pad
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
		label.BackgroundTransparency = 0.25
		label.BorderSizePixel = 0
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(160, 230, 255)
		label.Text = "Bench " .. i
		label.Parent = gui
		table.insert(benchSlots, { pad = pad, glow = glow, label = label })
	end

	-- Merchant Stall (North-West)
	local stall = makePart({
		Name = "MerchantStall",
		Size = Vector3.new(16, 4, 8),
		Position = Vector3.new(-28, 2, -46),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(122, 82, 48),
	}, lodge)
	makePart({
		Name = "MerchantAwning",
		Size = Vector3.new(18, 1, 12),
		CFrame = CFrame.new(-28, 10, -46) * CFrame.Angles(0.18, 0, 0),
		Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(185, 58, 42),
	}, lodge)
	makeSign(stall, "ROTATING MERCHANT (2H)", Color3.fromRGB(255, 220, 105), Vector3.new(0, 11, 0), 250)

	-- Trading Post (North-East)
	local trade = makePart({
		Name = "TradingPost",
		Size = Vector3.new(16, 4, 8),
		Position = Vector3.new(28, 2, -46),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(78, 92, 110),
	}, lodge)
	makePart({
		Name = "TradeAwning",
		Size = Vector3.new(18, 1, 12),
		CFrame = CFrame.new(28, 10, -46) * CFrame.Angles(0.18, 0, 0),
		Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(58, 128, 175),
	}, lodge)
	makeSign(trade, "TRADING POST (RANK 4)", Color3.fromRGB(130, 210, 255), Vector3.new(0, 11, 0), 250)

	return dummy, dummyBody, trophyPlinths, benchSlots
end

local function buildArena(
	cfg: any,
	arena: Folder,
	groundY: (number, number) -> number
): ({ any }, Part, Part, PointLight)
	local origin = Vector3.new(cfg.Arena.Origin.x, cfg.Arena.Origin.y, cfg.Arena.Origin.z)
	local half = cfg.Arena.HalfSize

	-- Ground plane
	makePart({
		Name = "ArenaGround",
		Size = Vector3.new(half * 2 + 24, 6, half * 2 + 24),
		Position = origin + Vector3.new(0, -3, 0),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(58, 76, 52),
	}, arena)

	-- Subtle mossy rock paths crossing toward the center hotspot
	for _, path in
		{
			{ pos = Vector3.new(0, 0.08, 0), size = Vector3.new(24, 0.2, half * 1.8) },
			{ pos = Vector3.new(0, 0.08, 0), size = Vector3.new(half * 1.8, 0.2, 24) },
		}
	do
		makePart({
			Name = "Trail",
			Size = path.size,
			Position = origin + path.pos,
			Material = Enum.Material.Ground,
			Color = Color3.fromRGB(84, 72, 58),
			CanCollide = false,
		}, arena)
	end

	-- Canyon perimeter walls
	local wallH = 44
	for _, w in
		{
			{ pos = Vector3.new(0, wallH / 2, -half - 8), size = Vector3.new(half * 2 + 32, wallH, 16) },
			{ pos = Vector3.new(0, wallH / 2, half + 8), size = Vector3.new(half * 2 + 32, wallH, 16) },
			{ pos = Vector3.new(-half - 8, wallH / 2, 0), size = Vector3.new(16, wallH, half * 2 + 32) },
			{ pos = Vector3.new(half + 8, wallH / 2, 0), size = Vector3.new(16, wallH, half * 2 + 32) },
		}
	do
		makePart({
			Name = "CanyonWall",
			Size = w.size,
			Position = origin + w.pos,
			Material = Enum.Material.Slate,
			Color = Color3.fromRGB(64, 58, 62),
		}, arena)
	end

	-- Vertical biome perches & ledges (matching groundY for bots and players!)
	for index, perch in cfg.Arena.Perches do
		local radius = if index <= 4 then 18 else 14
		local top = if index <= 4 then 10 else 14
		makePart({
			Name = "Perch" .. index,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(top, radius * 2, radius * 2),
			CFrame = CFrame.new(origin.X + perch.x, origin.Y + top / 2, origin.Z + perch.z)
				* CFrame.Angles(0, 0, math.pi / 2),
			Material = Enum.Material.Slate,
			Color = if index <= 4 then Color3.fromRGB(78, 86, 72) else Color3.fromRGB(92, 74, 62),
		}, arena)
		-- Moss cap
		makePart({
			Name = "PerchCap" .. index,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.8, radius * 1.9, radius * 1.9),
			CFrame = CFrame.new(origin.X + perch.x, origin.Y + top + 0.1, origin.Z + perch.z)
				* CFrame.Angles(0, 0, math.pi / 2),
			Material = Enum.Material.Grass,
			Color = Color3.fromRGB(62, 102, 56),
			CanCollide = false,
		}, arena)
	end

	-- Scenic trees around the arena (away from beacon & hotspots)
	local treeCoords = {
		{ -90, -160, 1.2 },
		{ 85, -160, 1.1 },
		{ -165, -90, 1.3 },
		{ 165, -80, 1.2 },
		{ -155, 85, 1.1 },
		{ 155, 85, 1.2 },
		{ -35, -80, 0.9 },
		{ 40, -75, 1.0 },
		{ -90, 20, 1.0 },
		{ 90, 25, 1.1 },
		{ -30, 35, 0.85 },
		{ 35, 45, 0.95 },
		{ -80, 165, 1.2 },
		{ 80, 165, 1.1 },
		{ -145, -145, 1.35 },
		{ 145, -145, 1.25 },
	}
	for _, tc in treeCoords do
		local x, z, scale = tc[1], tc[2], tc[3]
		buildTree(arena, origin + Vector3.new(x, groundY(x, z), z), scale)
	end

	-- Feeding Hotspots
	local hotspotBeacons = {}
	for index, hs in cfg.Arena.Hotspots do
		local gy = groundY(hs.x, hs.z)
		local pad = makePart({
			Name = "Hotspot" .. index,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.8, 22, 22),
			CFrame = CFrame.new(origin.X + hs.x, origin.Y + gy + 0.4, origin.Z + hs.z)
				* CFrame.Angles(0, 0, math.pi / 2),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 165, 55),
			Transparency = 0.65,
			CanCollide = false,
		}, arena)
		local beam = makePart({
			Name = "HotspotBeam" .. index,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(130, 5.5, 5.5),
			CFrame = CFrame.new(origin.X + hs.x, origin.Y + gy + 65, origin.Z + hs.z)
				* CFrame.Angles(0, 0, math.pi / 2),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 175, 65),
			Transparency = 0.92,
			CanCollide = false,
		}, arena)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 170, 60)
		light.Brightness = 0
		light.Range = 45
		light.Parent = pad
		table.insert(hotspotBeacons, { pad = pad, beam = beam, light = light })
	end

	-- The Beacon (Stage 3 objective)
	local bPos = origin
		+ Vector3.new(cfg.Arena.Beacon.x, groundY(cfg.Arena.Beacon.x, cfg.Arena.Beacon.z), cfg.Arena.Beacon.z)
	makePart({
		Name = "BeaconBase",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.5, 22, 22),
		CFrame = CFrame.new(bPos + Vector3.new(0, 1.25, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(64, 72, 84),
	}, arena)
	local beaconCore = makePart({
		Name = "BeaconCore",
		Size = Vector3.new(5, 22, 5),
		Position = bPos + Vector3.new(0, 13, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(80, 220, 255),
	}, arena)
	local beaconRing = makePart({
		Name = "BeaconRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.2, 14, 14),
		CFrame = CFrame.new(bPos + Vector3.new(0, 22, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(115, 240, 255),
		CanCollide = false,
	}, arena)
	local beaconLight = Instance.new("PointLight")
	beaconLight.Color = Color3.fromRGB(95, 225, 255)
	beaconLight.Brightness = 3.5
	beaconLight.Range = 75
	beaconLight.Parent = beaconCore
	makeSign(beaconCore, "POWER BEACON", Color3.fromRGB(130, 235, 255), Vector3.new(0, 15, 0), 210)

	return hotspotBeacons, beaconCore, beaconRing, beaconLight
end

function World.build(cfg: any): Handles
	local root = Instance.new("Folder")
	root.Name = "PrimalHuntWorld"
	root.Parent = workspace

	local lodge = Instance.new("Folder")
	lodge.Name = "EmberwoodLodge"
	lodge.Parent = root

	local arena = Instance.new("Folder")
	arena.Name = "HuntArena"
	arena.Parent = root

	local actors = Instance.new("Folder")
	actors.Name = "Actors"
	actors.Parent = root

	local fx = Instance.new("Folder")
	fx.Name = "FX"
	fx.Parent = root

	local atmosphere, bloom, colorCorrection = buildAtmosphere()
	local groundY = makeGroundHeight(cfg)
	local dummy, dummyPart, trophyPlinths, benchSlots = buildLodge(lodge)
	local hotspotBeacons, beaconCore, beaconRing, beaconLight = buildArena(cfg, arena, groundY)

	return {
		root = root,
		lodge = lodge,
		arena = arena,
		fx = fx,
		actors = actors,
		dummy = dummy,
		dummyPart = dummyPart,
		hotspotBeacons = hotspotBeacons,
		beaconCore = beaconCore,
		beaconRing = beaconRing,
		beaconLight = beaconLight,
		trophyPlinths = trophyPlinths,
		benchSlots = benchSlots,
		atmosphere = atmosphere,
		bloom = bloom,
		colorCorrection = colorCorrection,
		moonActive = false,
		groundY = groundY,
		arenaOrigin = Vector3.new(cfg.Arena.Origin.x, cfg.Arena.Origin.y, cfg.Arena.Origin.z),
	}
end

function World.setActiveHotspot(handles: Handles, index: number)
	for i, hs in handles.hotspotBeacons do
		if i == index then
			hs.pad.Transparency = 0.2
			hs.beam.Transparency = 0.72
			hs.light.Brightness = 3.0
		else
			hs.pad.Transparency = 0.75
			hs.beam.Transparency = 0.96
			hs.light.Brightness = 0
		end
	end
end

function World.updateBeacon(handles: Handles, hpRatio: number)
	local ratio = math.clamp(hpRatio, 0, 1)
	local color = if ratio > 0.55
		then Color3.fromRGB(80, 225, 255)
		elseif ratio > 0.25 then Color3.fromRGB(255, 195, 65)
		else Color3.fromRGB(255, 70, 55)
	handles.beaconCore.Color = color
	handles.beaconRing.Color = color
	handles.beaconLight.Color = color
	handles.beaconCore.Transparency = if ratio > 0 then 0.05 else 0.85
end

-- Update the physical Trophy Wall plinths in Emberwood Lodge from a player's profile.
function World.updateTrophyWall(handles: Handles, cfg: any, Mutation: any, profile: any)
	local displayed = profile.Displayed or {}
	local trophiesByUid = {}
	for _, tr in profile.Trophies or {} do
		trophiesByUid[tr.Uid] = tr
	end
	for i, slot in handles.trophyPlinths do
		slot.mount:ClearAllChildren()
		local uid = displayed[i]
		local tr = if uid then trophiesByUid[uid] else nil
		if tr then
			local baseColor = if tr.Mutation
				then toColor3(Mutation.color(cfg, tr.Mutation))
				else toColor3(cfg.Species[tr.Species].Color)
			local display = makePart({
				Name = "TrophySculpt",
				Shape = if tr.Kind == "Pelt" then Enum.PartType.Ball else Enum.PartType.Block,
				Size = if tr.Kind == "Pelt" then Vector3.new(3.0, 3.0, 3.0) else Vector3.new(2.0, 3.2, 2.0),
				Position = slot.base.Position + Vector3.new(0, 3.0, 0),
				Material = if tr.Mutation then Enum.Material.Neon else Enum.Material.Slate,
				Color = baseColor,
				CanCollide = false,
			}, slot.mount)
			if tr.Mutation then
				local light = Instance.new("PointLight")
				light.Color = baseColor
				light.Brightness = 2.0
				light.Range = 14
				light.Parent = display
			end
			slot.label.Text = (if tr.Mutation then tr.Mutation .. " " else "") .. tr.Species
			slot.label.TextColor3 = baseColor
		else
			slot.label.Text = "Slot " .. i
			slot.label.TextColor3 = Color3.fromRGB(165, 160, 150)
		end
	end
end

function World.updateBenches(handles: Handles, Economy: any, WorldClock: any, profile: any, now: number)
	local unlocked = Economy.benchCount(profile)
	for i, slot in handles.benchSlots do
		local b = profile.Benches[i]
		if i > unlocked then
			slot.glow.Color = Color3.fromRGB(80, 65, 65)
			slot.label.Text = "Bench " .. i .. " (Locked)"
		elseif b and b.Recipe then
			local left = b.EndsAt - now
			if left <= 0 then
				slot.glow.Color = Color3.fromRGB(95, 255, 120)
				slot.label.Text = "READY! Claim"
			else
				slot.glow.Color = Color3.fromRGB(255, 185, 65)
				slot.label.Text = b.Recipe .. " " .. WorldClock.format(left)
			end
		else
			slot.glow.Color = Color3.fromRGB(80, 175, 225)
			slot.label.Text = "Bench " .. i .. " (Open)"
		end
	end
end

function World.buildHunterRig(name: string, roleColor: Color3, displayName: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local root = makePart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(2.2, 5.2, 1.6),
		Transparency = 1,
		CanCollide = false,
	}, model)
	local torso = makePart({
		Name = "Torso",
		Size = Vector3.new(2.2, 2.2, 1.3),
		Position = Vector3.new(0, 0.3, 0),
		Material = Enum.Material.Metal,
		Color = roleColor,
		CanCollide = false,
	}, model)
	local head = makePart({
		Name = "Head",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.5, 1.5, 1.5),
		Position = Vector3.new(0, 2.1, 0),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(235, 228, 215),
		CanCollide = false,
	}, model)
	local visor = makePart({
		Name = "Visor",
		Size = Vector3.new(1.2, 0.45, 0.6),
		Position = Vector3.new(0, 2.15, -0.58),
		Material = Enum.Material.Neon,
		Color = roleColor,
		CanCollide = false,
	}, model)
	local jetpack = makePart({
		Name = "Jetpack",
		Size = Vector3.new(1.6, 1.8, 0.9),
		Position = Vector3.new(0, 0.5, 0.9),
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(58, 62, 70),
		CanCollide = false,
	}, model)
	local gun = makePart({
		Name = "Weapon",
		Size = Vector3.new(0.45, 0.5, 2.8),
		Position = Vector3.new(1.15, 0.5, -1.2),
		Material = Enum.Material.Metal,
		Color = Color3.fromRGB(48, 52, 58),
		CanCollide = false,
	}, model)
	for _, p in { torso, head, visor, jetpack, gun } do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
	end

	local highlight = Instance.new("Highlight")
	highlight.Name = "FXHighlight"
	highlight.FillTransparency = 1
	highlight.OutlineTransparency = 0.65
	highlight.OutlineColor = roleColor
	highlight.Parent = model

	makeSign(head, displayName, roleColor, Vector3.new(0, 2.2, 0), 150)
	model.PrimaryPart = root
	return model
end

function World.buildMonsterRig(cfg: any, Mutation: any, species: string, stage: number, mutation: string?): Model
	local sStats = cfg.Species[species].Stages[math.clamp(stage, 1, 3)]
	local scale = sStats.Scale
	local baseColor = if mutation then toColor3(Mutation.color(cfg, mutation)) else toColor3(cfg.Species[species].Color)
	local eyeColor = if species == "Gloomwing" then Color3.fromRGB(190, 110, 255) else Color3.fromRGB(255, 120, 45)

	local model = Instance.new("Model")
	model.Name = species
	local root = makePart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(3.2 * scale, 3.6 * scale, 4.2 * scale),
		Transparency = 1,
		CanCollide = false,
	}, model)

	local body = makePart({
		Name = "Body",
		Size = Vector3.new(3.4 * scale, 2.8 * scale, 4.4 * scale),
		Material = if mutation then Enum.Material.Neon else Enum.Material.Slate,
		Color = baseColor,
		CanCollide = false,
	}, model)
	local head = makePart({
		Name = "Head",
		Size = Vector3.new(2.2 * scale, 1.8 * scale, 2.4 * scale),
		Position = Vector3.new(0, 1.2 * scale, -2.5 * scale),
		Material = Enum.Material.Slate,
		Color = baseColor,
		CanCollide = false,
	}, model)
	local eyeL = makePart({
		Name = "EyeL",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.45 * scale, 0.45 * scale, 0.45 * scale),
		Position = Vector3.new(-0.65 * scale, 1.45 * scale, -3.55 * scale),
		Material = Enum.Material.Neon,
		Color = eyeColor,
		CanCollide = false,
	}, model)
	local eyeR = makePart({
		Name = "EyeR",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.45 * scale, 0.45 * scale, 0.45 * scale),
		Position = Vector3.new(0.65 * scale, 1.45 * scale, -3.55 * scale),
		Material = Enum.Material.Neon,
		Color = eyeColor,
		CanCollide = false,
	}, model)
	local partsToWeld: { BasePart } = { body, head, eyeL, eyeR }

	if species == "Gloomwing" then
		local wingL = makePart({
			Name = "WingL",
			Size = Vector3.new(4.8 * scale, 0.35 * scale, 2.4 * scale),
			CFrame = CFrame.new(-3.2 * scale, 1.2 * scale, 0.2 * scale) * CFrame.Angles(0, 0.25, 0.3),
			Material = Enum.Material.Fabric,
			Color = baseColor:Lerp(Color3.fromRGB(30, 15, 45), 0.35),
			CanCollide = false,
		}, model)
		local wingR = makePart({
			Name = "WingR",
			Size = Vector3.new(4.8 * scale, 0.35 * scale, 2.4 * scale),
			CFrame = CFrame.new(3.2 * scale, 1.2 * scale, 0.2 * scale) * CFrame.Angles(0, -0.25, -0.3),
			Material = Enum.Material.Fabric,
			Color = baseColor:Lerp(Color3.fromRGB(30, 15, 45), 0.35),
			CanCollide = false,
		}, model)
		table.insert(partsToWeld, wingL)
		table.insert(partsToWeld, wingR)
	else
		for i = -1, 1 do
			local spine = makePart({
				Name = "Spine" .. (i + 2),
				Size = Vector3.new(0.7 * scale, 1.8 * scale, 1.0 * scale),
				Position = Vector3.new(0, 1.9 * scale, i * 1.4 * scale),
				Material = Enum.Material.Neon,
				Color = Color3.fromRGB(255, 115, 40),
				CanCollide = false,
			}, model)
			table.insert(partsToWeld, spine)
		end
	end

	-- Weak-point crystals exposed at Stage 3
	if stage >= 3 then
		local offsets = {
			Vector3.new(-1.8 * scale, 2.3 * scale, 0.4 * scale),
			Vector3.new(1.8 * scale, 2.3 * scale, 0.4 * scale),
			Vector3.new(0, 2.6 * scale, 1.7 * scale),
		}
		for i, off in offsets do
			local crystal = makePart({
				Name = "Crystal" .. i,
				Size = Vector3.new(1.1 * scale, 2.2 * scale, 1.1 * scale),
				CFrame = CFrame.new(off) * CFrame.Angles(0.2, 0.5, if i == 1 then 0.35 elseif i == 2 then -0.35 else 0),
				Material = Enum.Material.Neon,
				Color = Color3.fromRGB(95, 255, 245),
				CanCollide = false,
			}, model)
			table.insert(partsToWeld, crystal)
		end
	end

	if mutation then
		local aura = Instance.new("ParticleEmitter")
		aura.Color = ColorSequence.new(baseColor)
		aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4 * scale), NumberSequenceKeypoint.new(1, 0) })
		aura.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		aura.Lifetime = NumberRange.new(0.5, 1.1)
		aura.Rate = 18
		aura.Speed = NumberRange.new(2, 6)
		aura.LightEmission = 0.85
		aura.Parent = body
	end

	for _, p in partsToWeld do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
	end

	local highlight = Instance.new("Highlight")
	highlight.Name = "FXHighlight"
	highlight.FillTransparency = 1
	highlight.OutlineTransparency = 0.4
	highlight.OutlineColor = if mutation then baseColor else eyeColor
	highlight.Parent = model

	local labelText = (if mutation then mutation .. " " else "") .. species .. " • S" .. stage
	makeSign(
		body,
		labelText,
		if mutation then baseColor else Color3.fromRGB(255, 120, 80),
		Vector3.new(0, 3.6 * scale, 0),
		220
	)
	model.PrimaryPart = root
	return model
end

function World.buildWildRig(kind: string): Model
	local model = Instance.new("Model")
	model.Name = kind
	local isBoar = kind == "Bristleboar"
	local color = if isBoar then Color3.fromRGB(122, 64, 52) else Color3.fromRGB(115, 145, 92)
	local body = makePart({
		Name = "Body",
		Size = if isBoar then Vector3.new(3.0, 2.2, 4.0) else Vector3.new(2.0, 2.2, 3.4),
		Material = Enum.Material.SmoothPlastic,
		Color = color,
		CanCollide = false,
	}, model)
	local head = makePart({
		Name = "Head",
		Size = if isBoar then Vector3.new(1.8, 1.6, 1.6) else Vector3.new(1.2, 1.2, 1.5),
		Position = Vector3.new(0, 0.9, -2.0),
		Material = Enum.Material.SmoothPlastic,
		Color = color:Lerp(Color3.new(1, 1, 1), 0.12),
		CanCollide = false,
	}, model)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = head
	weld.Parent = head
	model.PrimaryPart = body
	return model
end

function World.spawnFootprint(fx: Folder, pos: Vector3, color: Color3, life: number)
	local printPart = makePart({
		Name = "Footprint",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 2.8, 2.8),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.18, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Neon,
		Color = color,
		Transparency = 0.25,
		CanCollide = false,
	}, fx)
	local tween = TweenService:Create(printPart, TweenInfo.new(life), { Transparency = 1 })
	tween:Play()
	Debris:AddItem(printPart, life + 0.1)
end

function World.spawnDome(fx: Folder, pos: Vector3, radius: number, duration: number)
	local dome = makePart({
		Name = "DomeTrap",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(radius * 2, radius * 2, radius * 2),
		Position = pos,
		Material = Enum.Material.ForceField,
		Color = Color3.fromRGB(255, 165, 50),
		Transparency = 0.45,
		CanCollide = false,
	}, fx)
	Debris:AddItem(dome, duration)
end

function World.spawnOrbital(fx: Folder, pos: Vector3, radius: number, delaySec: number)
	local ring = makePart({
		Name = "OrbitalTelegraph",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, radius * 2, radius * 2),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 85, 55),
		Transparency = 0.55,
		CanCollide = false,
	}, fx)
	local pillar = makePart({
		Name = "OrbitalBeam",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(120, 1.5, 1.5),
		CFrame = CFrame.new(pos + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 220, 120),
		Transparency = 0.4,
		CanCollide = false,
	}, fx)
	local grow = TweenService:Create(pillar, TweenInfo.new(delaySec), {
		Size = Vector3.new(120, radius * 1.1, radius * 1.1),
		Transparency = 0.15,
	})
	grow:Play()
	Debris:AddItem(ring, delaySec + 0.4)
	Debris:AddItem(pillar, delaySec + 0.35)
end

function World.spawnFlockBurst(fx: Folder, pos: Vector3)
	for i = 1, 7 do
		local angle = (i / 7) * math.pi * 2
		local bird = makePart({
			Name = "Skitterwing",
			Size = Vector3.new(2.2, 0.4, 1.1),
			Position = pos + Vector3.new(math.cos(angle) * 4, 2, math.sin(angle) * 4),
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 230, 130),
			CanCollide = false,
		}, fx)
		local dest = bird.Position + Vector3.new(math.cos(angle) * 35, 38, math.sin(angle) * 35)
		local tween = TweenService:Create(bird, TweenInfo.new(2.2), { Position = dest, Transparency = 1 })
		tween:Play()
		Debris:AddItem(bird, 2.3)
	end
end

function World.spawnRingBurst(fx: Folder, pos: Vector3, color: Color3, radius: number, duration: number)
	local ring = makePart({
		Name = "RingBurst",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, 4, 4),
		CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Neon,
		Color = color,
		Transparency = 0.2,
		CanCollide = false,
	}, fx)
	local tween = TweenService:Create(ring, TweenInfo.new(duration), {
		Size = Vector3.new(0.4, radius * 2, radius * 2),
		Transparency = 1,
	})
	tween:Play()
	Debris:AddItem(ring, duration + 0.1)
end

return World
