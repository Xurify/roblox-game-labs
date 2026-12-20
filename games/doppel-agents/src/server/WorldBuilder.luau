--!strict
-- Procedural world builder: turns Sim/Maps definitions into playable two-floor levels
-- with clean sightlines, clear zone markings, walkable stairs, furniture POIs, interactive
-- terminals, vaults, extraction beacons, ceiling turrets and a Safehouse hub.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Maps = require(Shared.Sim.Maps)

type MapDef = Maps.MapDef
type Room = Maps.Room
type Side = Maps.Side
type Poi = Maps.Poi

export type TerminalHandle = {
	index: number,
	room: string,
	position: Vector3,
	yield: number,
	screen: Part,
	beacon: Part,
}
export type VaultHandle = {
	room: string,
	position: Vector3,
	door: Part,
	ring: Part,
	packagePart: Part,
	promptPart: Part,
}
export type ExtractHandle = {
	index: number,
	room: string,
	position: Vector3,
	pad: Part,
	beam: Part,
}
export type TurretHandle = {
	id: number,
	room: string,
	position: Vector3,
	head: Part,
	laser: Part,
	state: string, -- "idle" | "spinup" | "fire" | "jammed"
	timer: number,
	targetId: string?,
}
export type MapHandles = {
	def: MapDef,
	model: Model,
	terminals: { TerminalHandle },
	vault: VaultHandle,
	bonusVault: VaultHandle,
	extracts: { ExtractHandle },
	turrets: { TurretHandle },
	lights: { PointLight },
	zoneStrips: { BasePart },
}

local WorldBuilder = {}

local WALL_HEIGHT = 15
local WALL_THICK = 1
local DOOR_WIDTH = 10
local DOOR_HEIGHT = 11

local ZoneColors: { [string]: Color3 } = {
	public = Color3.fromRGB(80, 175, 130),
	staff = Color3.fromRGB(115, 145, 195),
	security = Color3.fromRGB(205, 72, 72),
	vip = Color3.fromRGB(220, 178, 66),
}

local ZoneLabels: { [string]: string } = {
	public = "PUBLIC",
	staff = "STAFF",
	security = "SECURITY",
	vip = "VIP",
}

local function rgb(values: { number }): Color3
	return Color3.fromRGB(values[1], values[2], values[3])
end

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	canCollide: boolean?
): Part
	local created = Instance.new("Part")
	created.Name = name
	created.Anchored = true
	created.CanCollide = if canCollide == nil then true else canCollide
	created.Size = size
	created.CFrame = cframe
	created.Color = color
	created.Material = material or Enum.Material.SmoothPlastic
	created.TopSurface = Enum.SurfaceType.Smooth
	created.BottomSurface = Enum.SurfaceType.Smooth
	created.Parent = parent
	return created
end

local function addLabel(parent: BasePart, text: string, face: Enum.NormalId, textColor: Color3, bgColor: Color3?)
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 28
	surface.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = if bgColor then 0.1 else 1
	label.BackgroundColor3 = bgColor or Color3.fromRGB(20, 22, 28)
	label.TextColor3 = textColor
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = text
	label.Parent = surface
end

local function buildWall(
	parent: Instance,
	origin: Vector3,
	side: Side,
	length: number,
	height: number,
	hasDoor: boolean,
	wallColor: Color3,
	trimColor: Color3,
	neighborZone: string?
)
	local half = length / 2
	local offsetX, offsetZ = Maps.sideOffset(side, half)
	local wallCenter = origin + Vector3.new(offsetX, height / 2, offsetZ)
	local rotY = if side == "north"
		then 0
		elseif side == "south" then math.pi
		elseif side == "east" then -math.pi / 2
		else math.pi / 2
	local baseCf = CFrame.new(wallCenter) * CFrame.Angles(0, rotY, 0)

	if not hasDoor then
		part(parent, "Wall_" .. side, Vector3.new(length, height, WALL_THICK), baseCf, wallColor, Enum.Material.Plaster)
		part(
			parent,
			"Baseboard_" .. side,
			Vector3.new(length, 1.1, WALL_THICK + 0.16),
			baseCf * CFrame.new(0, -height / 2 + 0.55, 0),
			trimColor,
			Enum.Material.Wood
		)
		return
	end

	local wingWidth = (length - DOOR_WIDTH) / 2
	local wingOffset = DOOR_WIDTH / 2 + wingWidth / 2
	part(
		parent,
		"WallL_" .. side,
		Vector3.new(wingWidth, height, WALL_THICK),
		baseCf * CFrame.new(-wingOffset, 0, 0),
		wallColor,
		Enum.Material.Plaster
	)
	part(
		parent,
		"WallR_" .. side,
		Vector3.new(wingWidth, height, WALL_THICK),
		baseCf * CFrame.new(wingOffset, 0, 0),
		wallColor,
		Enum.Material.Plaster
	)
	local headerHeight = height - DOOR_HEIGHT
	part(
		parent,
		"WallTop_" .. side,
		Vector3.new(DOOR_WIDTH, headerHeight, WALL_THICK),
		baseCf * CFrame.new(0, height / 2 - headerHeight / 2, 0),
		wallColor,
		Enum.Material.Plaster
	)

	local frameColor = if neighborZone then ZoneColors[neighborZone] or trimColor else trimColor
	part(
		parent,
		"DoorLintel_" .. side,
		Vector3.new(DOOR_WIDTH + 0.8, 0.7, WALL_THICK + 0.3),
		baseCf * CFrame.new(0, -height / 2 + DOOR_HEIGHT + 0.1, 0),
		frameColor,
		Enum.Material.Metal
	)
	for _, dir in { -1, 1 } do
		part(
			parent,
			"DoorJamb_" .. side,
			Vector3.new(0.6, DOOR_HEIGHT, WALL_THICK + 0.3),
			baseCf * CFrame.new(dir * (DOOR_WIDTH / 2 + 0.1), -height / 2 + DOOR_HEIGHT / 2, 0),
			trimColor,
			Enum.Material.Metal
		)
	end

	if neighborZone and neighborZone ~= "public" then
		local plaque = part(
			parent,
			"ZoneSign_" .. side,
			Vector3.new(5.6, 1.35, 0.2),
			baseCf * CFrame.new(0, -height / 2 + DOOR_HEIGHT + 1.35, 0.65),
			Color3.fromRGB(22, 24, 30),
			Enum.Material.SmoothPlastic,
			false
		)
		addLabel(plaque, ZoneLabels[neighborZone] or "", Enum.NormalId.Back, frameColor, Color3.fromRGB(18, 20, 26))
	end
end

local function buildFloorWithHole(
	parent: Instance,
	origin: Vector3,
	cell: number,
	floorColor: Color3,
	material: Enum.Material,
	holeSide: Side?
)
	local thickness = 1
	local floorY = -thickness / 2
	if not holeSide then
		part(
			parent,
			"Floor",
			Vector3.new(cell, thickness, cell),
			CFrame.new(origin + Vector3.new(0, floorY, 0)),
			floorColor,
			material
		)
		return
	end

	local x0, x1, z0, z1 = Maps.stairFootprint(holeSide)
	local half = cell / 2
	local pieces = {
		{ -half, x0, -half, half },
		{ x1, half, -half, half },
		{ x0, x1, -half, z0 },
		{ x0, x1, z1, half },
	}
	for index, rect in pieces do
		local w = rect[2] - rect[1]
		local d = rect[4] - rect[3]
		if w > 0.2 and d > 0.2 then
			local cx = (rect[1] + rect[2]) / 2
			local cz = (rect[3] + rect[4]) / 2
			part(
				parent,
				"FloorPiece_" .. index,
				Vector3.new(w, thickness, d),
				CFrame.new(origin + Vector3.new(cx, floorY, cz)),
				floorColor,
				material
			)
		end
	end
end

local function buildStair(
	parent: Instance,
	map: MapDef,
	lowerRoom: Room,
	side: Side,
	trimColor: Color3,
	accentColor: Color3
)
	local lx, ly, lz = Maps.toWorld(map, lowerRoom, 0, 0)
	local origin = Vector3.new(lx, ly, lz)
	local frame = Maps.StairFrame
	local rotY = if side == "north"
		then 0
		elseif side == "south" then math.pi
		elseif side == "east" then -math.pi / 2
		else math.pi / 2
	local frameCf = CFrame.new(origin) * CFrame.Angles(0, rotY, 0)

	local rampLength = frame.rampMaxX - frame.rampMinX
	local rampWidth = frame.rampMaxZ - frame.rampMinZ - 0.8
	local rampZ = (frame.rampMinZ + frame.rampMaxZ) / 2
	local height = map.floorHeight
	local slope = math.sqrt(rampLength * rampLength + height * height)
	local angle = math.atan2(height, rampLength)

	local rampCf = frameCf * CFrame.new(0, height / 2 - 0.35, rampZ) * CFrame.Angles(0, 0, angle)
	part(parent, "StairRamp", Vector3.new(slope, 0.7, rampWidth), rampCf, trimColor, Enum.Material.Wood)

	-- Visual step treads along the ramp for instant readability.
	local stepCount = 12
	for i = 0, stepCount - 1 do
		local t = (i + 0.5) / stepCount
		local sx = frame.rampMinX + t * rampLength
		local sy = t * height - 0.15
		part(
			parent,
			"Step_" .. i,
			Vector3.new(rampLength / stepCount - 0.15, 0.18, rampWidth + 0.1),
			frameCf * CFrame.new(sx, sy, rampZ),
			accentColor,
			Enum.Material.Marble,
			false
		)
	end

	-- Inner handrail
	local railCf = frameCf * CFrame.new(0, height / 2 + 2.4, rampZ + rampWidth / 2) * CFrame.Angles(0, 0, angle)
	part(parent, "StairRail", Vector3.new(slope, 0.3, 0.3), railCf, accentColor, Enum.Material.Metal, false)
	for _, endX in { frame.rampMinX + 0.5, frame.rampMaxX - 0.5 } do
		local endY = if endX < 0 then 1.5 else height + 1.5
		part(
			parent,
			"RailPost",
			Vector3.new(0.32, 3, 0.32),
			frameCf * CFrame.new(endX, endY, rampZ + rampWidth / 2),
			trimColor,
			Enum.Material.Metal,
			false
		)
	end
end

local function buildPoi(parent: Instance, origin: Vector3, poi: Poi, trimColor: Color3, accentColor: Color3)
	local pos = origin + Vector3.new(poi.x, 0, poi.z)
	local kind = poi.kind
	local cf = CFrame.new(pos)

	if kind == "sofa" then
		part(
			parent,
			"SofaBase",
			Vector3.new(4.2, 1.1, 2.2),
			cf * CFrame.new(0, 0.55, 0),
			Color3.fromRGB(130, 56, 62),
			Enum.Material.Fabric
		)
		part(
			parent,
			"SofaBack",
			Vector3.new(4.2, 1.6, 0.6),
			cf * CFrame.new(0, 1.35, 0.8),
			Color3.fromRGB(115, 48, 54),
			Enum.Material.Fabric
		)
	elseif kind == "table" then
		part(
			parent,
			"TableTop",
			Vector3.new(3.2, 0.35, 3.2),
			cf * CFrame.new(0, 2.4, 0),
			Color3.fromRGB(238, 234, 224),
			Enum.Material.Marble
		)
		part(
			parent,
			"TablePedestal",
			Vector3.new(0.65, 2.2, 0.65),
			cf * CFrame.new(0, 1.1, 0),
			trimColor,
			Enum.Material.Metal
		)
	elseif kind == "plant" then
		part(
			parent,
			"Planter",
			Vector3.new(2.0, 1.6, 2.0),
			cf * CFrame.new(0, 0.8, 0),
			Color3.fromRGB(164, 120, 92),
			Enum.Material.Brick
		)
		local foliage = part(
			parent,
			"Foliage",
			Vector3.new(2.4, 2.4, 2.4),
			cf * CFrame.new(0, 2.7, 0),
			Color3.fromRGB(58, 128, 72),
			Enum.Material.Grass,
			false
		)
		foliage.Shape = Enum.PartType.Ball
	elseif kind == "fountain" then
		local basin = part(
			parent,
			"FountainBasin",
			Vector3.new(4.2, 1.2, 4.2),
			cf * CFrame.new(0, 0.6, 0),
			Color3.fromRGB(210, 206, 198),
			Enum.Material.Marble
		)
		basin.Shape = Enum.PartType.Cylinder
		basin.CFrame = cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2)
		part(
			parent,
			"FountainWater",
			Vector3.new(3.4, 0.3, 3.4),
			cf * CFrame.new(0, 1.25, 0),
			Color3.fromRGB(78, 180, 215),
			Enum.Material.Glass,
			false
		)
		part(
			parent,
			"FountainSpire",
			Vector3.new(0.8, 3.2, 0.8),
			cf * CFrame.new(0, 2.2, 0),
			accentColor,
			Enum.Material.Metal
		)
	elseif kind == "bar" or kind == "counter" then
		part(
			parent,
			"CounterBody",
			Vector3.new(4.4, 2.8, 1.8),
			cf * CFrame.new(0, 1.4, 0),
			trimColor,
			Enum.Material.Wood
		)
		part(
			parent,
			"CounterTop",
			Vector3.new(4.7, 0.3, 2.1),
			cf * CFrame.new(0, 2.95, 0),
			Color3.fromRGB(240, 236, 224),
			Enum.Material.Marble
		)
	elseif kind == "desk" then
		part(
			parent,
			"DeskBody",
			Vector3.new(3.8, 2.4, 2.0),
			cf * CFrame.new(0, 1.2, 0),
			Color3.fromRGB(98, 72, 52),
			Enum.Material.Wood
		)
		part(
			parent,
			"DeskLamp",
			Vector3.new(0.5, 0.8, 0.5),
			cf * CFrame.new(1.1, 2.8, 0),
			accentColor,
			Enum.Material.Neon,
			false
		)
	elseif kind == "monitors" or kind == "rack" then
		part(
			parent,
			"RackBody",
			Vector3.new(3.0, 5.4, 1.8),
			cf * CFrame.new(0, 2.7, 0),
			Color3.fromRGB(36, 40, 48),
			Enum.Material.Metal
		)
		local glow = if kind == "monitors" then Color3.fromRGB(80, 200, 255) else Color3.fromRGB(90, 230, 140)
		part(
			parent,
			"RackScreen",
			Vector3.new(2.3, 2.0, 0.14),
			cf * CFrame.new(0, 3.4, -0.95),
			glow,
			Enum.Material.Neon,
			false
		)
	elseif kind == "lockers" or kind == "shelf" then
		part(parent, "Cabinet", Vector3.new(3.6, 5.2, 1.6), cf * CFrame.new(0, 2.6, 0), trimColor, Enum.Material.Metal)
	elseif kind == "stove" then
		part(
			parent,
			"Stove",
			Vector3.new(3.8, 2.6, 2.2),
			cf * CFrame.new(0, 1.3, 0),
			Color3.fromRGB(160, 166, 174),
			Enum.Material.Metal
		)
		part(
			parent,
			"Burners",
			Vector3.new(2.8, 0.15, 1.4),
			cf * CFrame.new(0, 2.68, 0),
			Color3.fromRGB(240, 100, 48),
			Enum.Material.Neon,
			false
		)
	elseif kind == "bench" then
		part(parent, "Bench", Vector3.new(3.8, 1.2, 1.5), cf * CFrame.new(0, 0.6, 0), trimColor, Enum.Material.Wood)
	elseif kind == "art" then
		part(
			parent,
			"Pedestal",
			Vector3.new(2.4, 3.4, 0.8),
			cf * CFrame.new(0, 1.7, 0),
			Color3.fromRGB(230, 224, 212),
			Enum.Material.Marble
		)
		part(
			parent,
			"Canvas",
			Vector3.new(2.0, 1.8, 0.16),
			cf * CFrame.new(0, 2.2, -0.45),
			accentColor,
			Enum.Material.SmoothPlastic,
			false
		)
	elseif kind == "statue" then
		part(
			parent,
			"Plinth",
			Vector3.new(2.2, 2.0, 2.2),
			cf * CFrame.new(0, 1.0, 0),
			Color3.fromRGB(220, 216, 210),
			Enum.Material.Marble
		)
		local orb = part(
			parent,
			"Sculpture",
			Vector3.new(1.8, 2.4, 1.8),
			cf * CFrame.new(0, 3.2, 0),
			accentColor,
			Enum.Material.Metal,
			false
		)
		orb.Shape = Enum.PartType.Ball
	elseif kind == "dance" then
		part(
			parent,
			"DanceTile",
			Vector3.new(4.2, 0.18, 4.2),
			cf * CFrame.new(0, 0.09, 0),
			accentColor,
			Enum.Material.Neon,
			false
		)
	elseif kind == "overlook" then
		part(parent, "Rail", Vector3.new(1.8, 2.4, 1.8), cf * CFrame.new(0, 1.2, 0), trimColor, Enum.Material.Glass)
	elseif kind == "orrery" or kind == "globe" then
		part(parent, "Base", Vector3.new(2.6, 1.6, 2.6), cf * CFrame.new(0, 0.8, 0), trimColor, Enum.Material.Metal)
		local sphere = part(
			parent,
			"Globe",
			Vector3.new(2.6, 2.6, 2.6),
			cf * CFrame.new(0, 3.2, 0),
			accentColor,
			Enum.Material.Neon,
			false
		)
		sphere.Shape = Enum.PartType.Ball
	elseif kind == "telescope" then
		part(parent, "Tripod", Vector3.new(2.2, 2.4, 2.2), cf * CFrame.new(0, 1.2, 0), trimColor, Enum.Material.Metal)
		part(
			parent,
			"Tube",
			Vector3.new(4.8, 0.9, 0.9),
			cf * CFrame.new(0, 3.0, 0) * CFrame.Angles(0, 0, math.rad(28)),
			accentColor,
			Enum.Material.Metal,
			false
		)
	end
end

local function buildTerminal(parent: Instance, map: MapDef, index: number, term: Maps.Terminal): TerminalHandle
	local x, y, z = Maps.spotWorld(map, term)
	local pos = Vector3.new(x, y, z)
	local cf = CFrame.new(pos)
	part(
		parent,
		"TerminalBase_" .. index,
		Vector3.new(2.4, 3.2, 1.4),
		cf * CFrame.new(0, 1.6, 0),
		Color3.fromRGB(36, 42, 52),
		Enum.Material.Metal
	)
	local screenColor = if term.yield >= 2 then Color3.fromRGB(255, 195, 70) else Color3.fromRGB(70, 220, 175)
	local screen = part(
		parent,
		"TerminalScreen_" .. index,
		Vector3.new(2.0, 1.3, 0.16),
		cf * CFrame.new(0, 2.4, -0.76),
		screenColor,
		Enum.Material.Neon,
		false
	)
	local beacon = part(
		parent,
		"TerminalBeacon_" .. index,
		Vector3.new(0.42, 4.6, 0.42),
		cf * CFrame.new(0, 5.2, 0),
		screenColor,
		Enum.Material.Neon,
		false
	)
	beacon.Transparency = 0.65

	local labelPart = part(
		parent,
		"TerminalLabel_" .. index,
		Vector3.new(2.4, 0.6, 0.12),
		cf * CFrame.new(0, 3.6, 0),
		Color3.fromRGB(16, 20, 26),
		Enum.Material.SmoothPlastic,
		false
	)
	addLabel(
		labelPart,
		if term.yield >= 2 then "INTEL +2" else "INTEL +1",
		Enum.NormalId.Front,
		screenColor,
		Color3.fromRGB(16, 20, 26)
	)
	addLabel(
		labelPart,
		if term.yield >= 2 then "INTEL +2" else "INTEL +1",
		Enum.NormalId.Back,
		screenColor,
		Color3.fromRGB(16, 20, 26)
	)

	local light = Instance.new("PointLight")
	light.Color = screenColor
	light.Range = 10
	light.Brightness = 0.8
	light.Parent = screen

	return {
		index = index,
		room = term.room,
		position = pos,
		yield = term.yield,
		screen = screen,
		beacon = beacon,
	}
end

local function buildVault(parent: Instance, map: MapDef, spot: Maps.Spot, name: string, color: Color3): VaultHandle
	local x, y, z = Maps.spotWorld(map, spot)
	local pos = Vector3.new(x, y, z)
	local cf = CFrame.new(pos)

	part(
		parent,
		name .. "_Frame",
		Vector3.new(6.8, 7.6, 1.8),
		cf * CFrame.new(0, 3.8, 0),
		Color3.fromRGB(34, 38, 46),
		Enum.Material.Metal
	)
	local door = part(
		parent,
		name .. "_Door",
		Vector3.new(5.2, 6.2, 0.8),
		cf * CFrame.new(0, 3.3, -0.6),
		Color3.fromRGB(92, 98, 110),
		Enum.Material.DiamondPlate
	)
	local ring = part(
		parent,
		name .. "_Ring",
		Vector3.new(3.6, 3.6, 0.35),
		cf * CFrame.new(0, 3.4, -1.05),
		color,
		Enum.Material.Neon,
		false
	)
	ring.Shape = Enum.PartType.Cylinder
	ring.CFrame = cf * CFrame.new(0, 3.4, -1.05) * CFrame.Angles(0, math.pi / 2, 0)

	local packagePart = part(
		parent,
		name .. "_Package",
		Vector3.new(1.8, 1.2, 1.2),
		cf * CFrame.new(0, 2.2, 0.4),
		Color3.fromRGB(255, 210, 80),
		Enum.Material.Neon,
		false
	)
	local promptPart = part(
		parent,
		name .. "_Sign",
		Vector3.new(5.6, 1.1, 0.16),
		cf * CFrame.new(0, 8.2, -0.4),
		Color3.fromRGB(16, 18, 24),
		Enum.Material.SmoothPlastic,
		false
	)
	addLabel(
		promptPart,
		if name == "BonusVault" then "GALA BONUS VAULT" else "MAIN VAULT",
		Enum.NormalId.Front,
		color,
		Color3.fromRGB(16, 18, 24)
	)
	addLabel(
		promptPart,
		if name == "BonusVault" then "GALA BONUS VAULT" else "MAIN VAULT",
		Enum.NormalId.Back,
		color,
		Color3.fromRGB(16, 18, 24)
	)

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 16
	light.Brightness = 1.2
	light.Parent = ring

	return {
		room = spot.room,
		position = pos,
		door = door,
		ring = ring,
		packagePart = packagePart,
		promptPart = promptPart,
	}
end

local function buildExtract(parent: Instance, map: MapDef, index: number, spot: Maps.Spot): ExtractHandle
	local x, y, z = Maps.spotWorld(map, spot)
	local pos = Vector3.new(x, y, z)
	local pad = part(
		parent,
		"ExtractPad_" .. index,
		Vector3.new(7, 0.25, 7),
		CFrame.new(pos + Vector3.new(0, 0.14, 0)),
		Color3.fromRGB(80, 240, 150),
		Enum.Material.Neon,
		false
	)
	pad.Transparency = 0.35
	local beam = part(
		parent,
		"ExtractBeam_" .. index,
		Vector3.new(2.2, 18, 2.2),
		CFrame.new(pos + Vector3.new(0, 9, 0)),
		Color3.fromRGB(80, 240, 150),
		Enum.Material.Neon,
		false
	)
	beam.Transparency = 1
	return { index = index, room = spot.room, position = pos, pad = pad, beam = beam }
end

local function buildTurret(parent: Instance, id: number, room: Room, map: MapDef): TurretHandle
	local x, y, z = Maps.toWorld(map, room, 0, 0)
	local pos = Vector3.new(x, y + WALL_HEIGHT - 1.5, z)
	part(
		parent,
		"TurretMount_" .. id,
		Vector3.new(2.2, 1.0, 2.2),
		CFrame.new(pos + Vector3.new(0, 0.8, 0)),
		Color3.fromRGB(36, 38, 44),
		Enum.Material.Metal,
		false
	)
	local head = part(
		parent,
		"TurretHead_" .. id,
		Vector3.new(1.5, 1.1, 2.2),
		CFrame.new(pos),
		Color3.fromRGB(58, 60, 68),
		Enum.Material.Metal,
		false
	)
	local eye = part(
		parent,
		"TurretEye_" .. id,
		Vector3.new(0.55, 0.45, 0.2),
		CFrame.new(pos + Vector3.new(0, 0, -1.12)),
		Color3.fromRGB(255, 65, 65),
		Enum.Material.Neon,
		false
	)
	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = eye
	weld.C0 = CFrame.new(0, 0, -1.12)
	weld.Parent = eye
	local laser = part(
		parent,
		"TurretLaser_" .. id,
		Vector3.new(0.18, 0.18, 1),
		CFrame.new(pos),
		Color3.fromRGB(255, 55, 55),
		Enum.Material.Neon,
		false
	)
	laser.Transparency = 1
	return {
		id = id,
		room = room.id,
		position = pos,
		head = head,
		laser = laser,
		state = "idle",
		timer = 0,
		targetId = nil,
	}
end

function WorldBuilder.buildMap(parent: Instance, map: MapDef): MapHandles
	local model = Instance.new("Model")
	model.Name = "Map_" .. map.id
	model.Parent = parent

	local floorBase = rgb(map.palette.floor)
	local wallColor = rgb(map.palette.wall)
	local trimColor = rgb(map.palette.trim)
	local accentColor = rgb(map.palette.accent)
	local lights: { PointLight } = {}
	local zoneStrips: { BasePart } = {}

	for _, room in map.rooms do
		local rx, ry, rz = Maps.toWorld(map, room, 0, 0)
		local origin = Vector3.new(rx, ry, rz)
		local roomModel = Instance.new("Model")
		roomModel.Name = "Room_" .. room.id
		roomModel.Parent = model

		local upperHole: Side? = nil
		for _, stair in map.stairs do
			if stair.upper == room.id then
				upperHole = stair.side
			end
		end

		local floorMaterial = if room.zone == "public" then Enum.Material.Marble else Enum.Material.Granite
		buildFloorWithHole(roomModel, origin, map.cell, floorBase, floorMaterial, upperHole)

		-- Colored perimeter inlay strip reads the room zone instantly.
		local zoneColor = ZoneColors[room.zone] or accentColor
		if room.zone ~= "public" then
			local strip = part(
				roomModel,
				"ZoneInlay",
				Vector3.new(map.cell - 4, 0.08, map.cell - 4),
				CFrame.new(origin + Vector3.new(0, 0.05, 0)),
				zoneColor,
				Enum.Material.SmoothPlastic,
				false
			)
			strip.Transparency = 0.84
			table.insert(zoneStrips, strip)
		end

		-- Ceiling (skylight glass on atriums and bridges).
		local ceilingColor = if room.kind == "atrium" or room.kind == "bridge"
			then Color3.fromRGB(190, 225, 240)
			else Color3.fromRGB(228, 224, 214)
		local ceilingMaterial = if room.kind == "atrium" or room.kind == "bridge"
			then Enum.Material.Glass
			else Enum.Material.Plaster
		local ceiling = part(
			roomModel,
			"Ceiling",
			Vector3.new(map.cell, 0.8, map.cell),
			CFrame.new(origin + Vector3.new(0, WALL_HEIGHT + 0.4, 0)),
			ceilingColor,
			ceilingMaterial,
			true
		)
		if ceilingMaterial == Enum.Material.Glass then
			ceiling.Transparency = 0.55
		end

		-- Soft ceiling fixture & PointLight (dimmed during blackouts).
		local fixture = part(
			roomModel,
			"LightFixture",
			Vector3.new(3.8, 0.35, 3.8),
			CFrame.new(origin + Vector3.new(0, WALL_HEIGHT - 0.15, 0)),
			Color3.fromRGB(255, 244, 218),
			Enum.Material.Neon,
			false
		)
		local pointLight = Instance.new("PointLight")
		pointLight.Color = if map.id == "observatory"
			then Color3.fromRGB(185, 212, 255)
			else Color3.fromRGB(255, 240, 210)
		pointLight.Range = 36
		pointLight.Brightness = 1.45
		pointLight.Shadows = false
		pointLight.Parent = fixture
		table.insert(lights, pointLight)

		local doorSideSet: { [Side]: string } = {}
		for _, door in map.doors do
			local otherId: string? = nil
			if door.a == room.id then
				otherId = door.b
			elseif door.b == room.id then
				otherId = door.a
			end
			if otherId then
				local otherRoom = Maps.room(map, otherId)
				if otherRoom then
					local side = Maps.sideOf(room, otherRoom)
					if side then
						doorSideSet[side] = otherRoom.zone
					end
				end
			end
		end

		for _, side in { "north", "south", "east", "west" } :: { Side } do
			local neighborZone = doorSideSet[side]
			buildWall(
				roomModel,
				origin,
				side,
				map.cell,
				WALL_HEIGHT,
				neighborZone ~= nil,
				wallColor,
				trimColor,
				neighborZone
			)
		end

		for _, poi in room.pois do
			buildPoi(roomModel, origin, poi, trimColor, accentColor)
		end
	end

	for _, stair in map.stairs do
		local lowerRoom = Maps.room(map, stair.lower)
		if lowerRoom then
			buildStair(model, map, lowerRoom, stair.side, trimColor, accentColor)
		end
	end

	local terminals: { TerminalHandle } = {}
	for index, term in map.terminals do
		table.insert(terminals, buildTerminal(model, map, index, term))
	end

	local vault = buildVault(model, map, map.vault, "MainVault", accentColor)
	local bonusVault = buildVault(model, map, map.bonusVault, "BonusVault", Color3.fromRGB(255, 110, 210))

	local extracts: { ExtractHandle } = {}
	for index, spot in map.extracts do
		table.insert(extracts, buildExtract(model, map, index, spot))
	end

	local turrets: { TurretHandle } = {}
	local nextTurretId = 1
	for _, room in map.rooms do
		if room.zone == "security" or room.zone == "vip" or room.id == map.vault.room then
			table.insert(turrets, buildTurret(model, nextTurretId, room, map))
			nextTurretId += 1
		end
	end

	return {
		def = map,
		model = model,
		terminals = terminals,
		vault = vault,
		bonusVault = bonusVault,
		extracts = extracts,
		turrets = turrets,
		lights = lights,
		zoneStrips = zoneStrips,
	}
end

function WorldBuilder.buildSafehouse(parent: Instance): Vector3
	local origin = Vector3.new(0, 0, -240)
	local model = Instance.new("Model")
	model.Name = "Safehouse"
	model.Parent = parent

	part(
		model,
		"Floor",
		Vector3.new(56, 1, 44),
		CFrame.new(origin + Vector3.new(0, -0.5, 0)),
		Color3.fromRGB(48, 52, 62),
		Enum.Material.Marble
	)
	part(
		model,
		"Rug",
		Vector3.new(28, 0.1, 18),
		CFrame.new(origin + Vector3.new(0, 0.05, 0)),
		Color3.fromRGB(110, 38, 52),
		Enum.Material.Fabric,
		false
	)

	local walls = {
		{ Vector3.new(56, 14, 1), Vector3.new(0, 7, -22) },
		{ Vector3.new(56, 14, 1), Vector3.new(0, 7, 22) },
		{ Vector3.new(1, 14, 44), Vector3.new(-28, 7, 0) },
		{ Vector3.new(1, 14, 44), Vector3.new(28, 7, 0) },
	}
	for index, info in walls do
		part(
			model,
			"Wall_" .. index,
			info[1],
			CFrame.new(origin + info[2]),
			Color3.fromRGB(36, 40, 48),
			Enum.Material.Plaster
		)
	end
	part(
		model,
		"Ceiling",
		Vector3.new(56, 1, 44),
		CFrame.new(origin + Vector3.new(0, 14.5, 0)),
		Color3.fromRGB(28, 30, 38),
		Enum.Material.Plaster
	)

	local lightPart = part(
		model,
		"Chandelier",
		Vector3.new(8, 0.4, 8),
		CFrame.new(origin + Vector3.new(0, 13.7, 0)),
		Color3.fromRGB(255, 220, 150),
		Enum.Material.Neon,
		false
	)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 222, 165)
	light.Range = 54
	light.Brightness = 1.6
	light.Parent = lightPart

	local sign = part(
		model,
		"TitleSign",
		Vector3.new(24, 3.6, 0.4),
		CFrame.new(origin + Vector3.new(0, 8.5, -21.2)),
		Color3.fromRGB(18, 20, 26),
		Enum.Material.SmoothPlastic,
		false
	)
	addLabel(
		sign,
		"DOPPEL AGENTS  //  SAFEHOUSE",
		Enum.NormalId.Back,
		Color3.fromRGB(235, 192, 78),
		Color3.fromRGB(18, 20, 26)
	)

	local stations = {
		{ name = "TAILOR", x = -16, color = Color3.fromRGB(230, 190, 80) },
		{ name = "DECRYPT RACK", x = 0, color = Color3.fromRGB(80, 210, 255) },
		{ name = "FENCE TRADE", x = 16, color = Color3.fromRGB(205, 120, 235) },
	}
	for _, station in stations do
		part(
			model,
			station.name .. "_Desk",
			Vector3.new(7, 2.8, 3),
			CFrame.new(origin + Vector3.new(station.x, 1.4, -14)),
			Color3.fromRGB(64, 52, 46),
			Enum.Material.Wood
		)
		local beacon = part(
			model,
			station.name .. "_Sign",
			Vector3.new(6.8, 1.6, 0.25),
			CFrame.new(origin + Vector3.new(station.x, 5.2, -14)),
			Color3.fromRGB(18, 20, 26),
			Enum.Material.SmoothPlastic,
			false
		)
		addLabel(beacon, station.name, Enum.NormalId.Back, station.color, Color3.fromRGB(18, 20, 26))
	end

	return origin + Vector3.new(0, 2, 6)
end

return WorldBuilder
