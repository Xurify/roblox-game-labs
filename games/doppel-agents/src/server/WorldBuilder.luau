--!strict
-- Builds each map's colliders, zones and game fixtures from Sim/Maps. Every visible surface is
-- tagged; the client (Client/World) dresses the tags with painted textures and sculpted meshes.
local CollectionService = game:GetService("CollectionService")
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
}
export type VaultHandle = {
	room: string,
	position: Vector3,
	door: Part,
	ring: Part,
	packagePart: Part,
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
	aimed: number?, -- seconds it has followed this target
}
export type MapHandles = {
	def: MapDef,
	model: Model,
	terminals: { TerminalHandle },
	vault: VaultHandle,
	bonusVault: VaultHandle,
	extracts: { ExtractHandle },
	turrets: { TurretHandle },
	lights: { Light },
}

local WorldBuilder = {}

local ROOM_HEIGHT = 15
local WALL = 0.6
local DOOR_HALF = 5
local DOOR_HEIGHT = 11

-- Look of each room; Client/World/Themes paints these.
local RoomTheme: { [string]: string } = {
	atrium = "hall",
	westbal = "hall",
	eastbal = "hall",
	lobby = "teal",
	gallery = "gallery",
	kitchen = "kitchen",
	bar = "bar",
	secoffice = "ink",
	cafe = "cafe",
	vip = "vip",
	staffq = "staff",
	ballroom = "ballroom",
	server = "ink",
	rotunda = "nighthall",
	foyer = "night",
	archive = "staff",
	gift = "cafe",
	planetarium = "night",
	cafeteria = "kitchen",
	lab = "ink",
	telescope = "vip",
	lounge = "bar",
	dome = "night",
	control = "ink",
}

local Fallback: { [string]: Color3 } = {
	hall = Color3.fromRGB(196, 180, 150),
	teal = Color3.fromRGB(29, 96, 94),
	gallery = Color3.fromRGB(112, 30, 44),
	kitchen = Color3.fromRGB(196, 188, 166),
	bar = Color3.fromRGB(104, 62, 36),
	ink = Color3.fromRGB(48, 44, 56),
	cafe = Color3.fromRGB(196, 140, 52),
	vip = Color3.fromRGB(86, 24, 40),
	staff = Color3.fromRGB(150, 146, 128),
	ballroom = Color3.fromRGB(204, 186, 150),
	tailor = Color3.fromRGB(86, 34, 42),
	nighthall = Color3.fromRGB(60, 70, 110),
	night = Color3.fromRGB(38, 48, 88),
}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	canCollide: boolean?
): Part
	local created = Instance.new("Part")
	created.Name = name
	created.Anchored = true
	created.CanCollide = canCollide ~= false
	created.CanTouch = false
	created.Size = size
	created.CFrame = cframe
	created.Color = color
	created.Material = Enum.Material.SmoothPlastic
	created.TopSurface = Enum.SurfaceType.Smooth
	created.BottomSurface = Enum.SurfaceType.Smooth
	created.Parent = parent
	return created
end

local function invisible(parent: Instance, name: string, size: Vector3, cframe: CFrame, canCollide: boolean?): Part
	local created = part(parent, name, size, cframe, Color3.new(1, 1, 1), canCollide)
	created.Transparency = 1
	created.CastShadow = false
	return created
end

local function tag(inst: Instance, name: string, attributes: { [string]: any }?)
	for key, value in attributes or {} do
		inst:SetAttribute(key, value)
	end
	CollectionService:AddTag(inst, name)
end

local function themeOf(map: MapDef, room: Room): string
	if room.kind == "balcony" then
		return RoomTheme[map.hall.room] or "hall"
	end
	return RoomTheme[room.id] or "teal"
end

type Opening = { from: number, to: number, bottom: number, top: number }

-- A wall slab in the plane of `cf` (x along the wall, y up from the floor, -z faces the room), with openings cut out.
local function wall(
	parent: Instance,
	cf: CFrame,
	from: number,
	to: number,
	bottom: number,
	top: number,
	openings: { Opening },
	theme: string
)
	local xs, ys = { from, to }, { bottom, top }
	for _, o in openings do
		table.insert(xs, math.clamp(o.from, from, to))
		table.insert(xs, math.clamp(o.to, from, to))
		table.insert(ys, math.clamp(o.bottom, bottom, top))
		table.insert(ys, math.clamp(o.top, bottom, top))
	end
	table.sort(xs)
	table.sort(ys)
	local function solid(x: number, y: number): boolean
		for _, o in openings do
			if x > o.from and x < o.to and y > o.bottom and y < o.top then
				return false
			end
		end
		return true
	end
	for i = 1, #xs - 1 do
		local x0, x1 = xs[i], xs[i + 1]
		if x1 - x0 > 0.05 then
			local y0: number? = nil
			local function close(y1: number)
				if y0 and y1 - y0 > 0.05 then
					local slab = part(
						parent,
						"Wall",
						Vector3.new(x1 - x0, y1 - y0, WALL),
						cf * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0),
						Fallback[theme]
					)
					tag(slab, "DA_Wall", { Theme = theme, Base = y0 })
				end
				y0 = nil
			end
			for j = 1, #ys - 1 do
				local mid = (ys[j] + ys[j + 1]) / 2
				if ys[j + 1] - ys[j] > 0.05 and solid((x0 + x1) / 2, mid) then
					y0 = y0 or ys[j]
				else
					close(ys[j])
				end
			end
			close(ys[#ys])
		end
	end
end

local SideYaw: { [Side]: number } = { north = math.pi, south = 0, east = math.pi / 2, west = -math.pi / 2 }

-- The inner face of a room's side wall. x runs along the wall; for north/south walls it is negated or not
-- by the yaw, so callers pass offsets through wallX.
local function wallFrame(origin: Vector3, side: Side, half: number): CFrame
	local ox, oz = Maps.sideOffset(side, half - WALL / 2)
	return CFrame.new(origin + Vector3.new(ox, 0, oz)) * CFrame.Angles(0, SideYaw[side], 0)
end

local function floorSlab(
	parent: Instance,
	origin: Vector3,
	rect: { number },
	theme: string,
	under: string?,
	thickness: number?
)
	local t = thickness or 1
	local w, d = rect[2] - rect[1], rect[4] - rect[3]
	if w < 0.1 or d < 0.1 then
		return
	end
	local slab = part(
		parent,
		"Floor",
		Vector3.new(w, t, d),
		CFrame.new(origin + Vector3.new((rect[1] + rect[2]) / 2, -t / 2, (rect[3] + rect[4]) / 2)),
		Fallback[theme]
	)
	tag(slab, "DA_Floor", { Theme = theme, Under = under })
end

local function rail(parent: Instance, from: Vector3, to: Vector3, style: string?)
	local mid = (from + to) / 2
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local length = flat.Magnitude
	local rise = to.Y - from.Y
	local cf = CFrame.lookAt(mid, mid + flat) * CFrame.new(0, 2 + math.abs(rise) * 0, 0)
	-- Sloped rails are stacked in short level pieces so the collider follows the flight.
	local pieces = if math.abs(rise) > 0.1 then 8 else 1
	for i = 1, pieces do
		local t = (i - 0.5) / pieces
		local at = from:Lerp(to, t)
		invisible(
			parent,
			"RailCollider",
			Vector3.new(0.4, 5, length / pieces),
			CFrame.lookAt(at, at + flat) * CFrame.new(0, 2.5, 0)
		)
	end
	local anchor = invisible(
		parent,
		"Rail",
		Vector3.new(0.4, 0.4, length),
		cf * CFrame.Angles(math.atan2(rise, length), 0, 0),
		false
	)
	tag(anchor, "DA_Rail", { From = from, To = to, Style = style or "deco" })
end

local PoiSize: { [string]: Vector3 } = {
	sofa = Vector3.new(7, 2.6, 2.8),
	plant = Vector3.new(2.4, 5, 2.4),
	desk = Vector3.new(6.4, 3.2, 2.8),
	table = Vector3.new(3.4, 3, 3.4),
	champagne = Vector3.new(4, 3.2, 4),
	quartet = Vector3.new(7, 3, 5),
	piano = Vector3.new(6, 4, 7),
	art = Vector3.new(4, 4, 2),
	statue = Vector3.new(3.4, 8, 3.4),
	bench = Vector3.new(6, 1.8, 2),
	counter = Vector3.new(7, 3.3, 2.8),
	stove = Vector3.new(6, 3.3, 3),
	bar = Vector3.new(9, 3.6, 2.4),
	lockers = Vector3.new(6, 7, 2),
	monitors = Vector3.new(6, 6, 2),
	rack = Vector3.new(4, 7.5, 2.6),
	shelf = Vector3.new(6, 8, 1.6),
	globe = Vector3.new(4.4, 6, 4.4),
	telescope = Vector3.new(4, 6, 6),
	dance = Vector3.new(1, 1, 1),
	overlook = Vector3.new(1, 1, 1),
}

local function buildPoi(parent: Instance, origin: Vector3, poi: Poi, index: number)
	local size = PoiSize[poi.kind] or Vector3.new(4, 3, 4)
	local at = origin + Vector3.new(poi.x, 0, poi.z)
	-- Furniture faces the open middle of the room, squared to the walls.
	local facing = if math.abs(poi.x) >= math.abs(poi.z)
		then Vector3.new(-math.sign(poi.x), 0, 0)
		else Vector3.new(0, 0, -math.sign(poi.z))
	if poi.kind == "quartet" then
		facing = Vector3.new(-1, 0, 0.35).Unit
	end
	local cf = CFrame.lookAt(at, at + facing) * CFrame.new(0, size.Y / 2, 0)
	local solid = poi.kind ~= "dance" and poi.kind ~= "overlook"
	local anchor = invisible(parent, "Poi_" .. poi.kind, size, cf, solid)
	tag(anchor, "DA_Poi", { Kind = poi.kind, Seed = index })
end

local function buildTerminal(parent: Instance, map: MapDef, index: number, term: Maps.Terminal): TerminalHandle
	local x, y, z = Maps.spotWorld(map, term)
	local pos = Vector3.new(x, y, z)
	local facing = if math.abs(term.x) >= math.abs(term.z)
		then Vector3.new(-math.sign(term.x), 0, 0)
		else Vector3.new(0, 0, -math.sign(term.z))
	local cf = CFrame.lookAt(pos, pos + facing)
	local base = part(
		parent,
		"TerminalBase_" .. index,
		Vector3.new(3.4, 3, 2),
		cf * CFrame.new(0, 1.5, 0),
		Color3.fromRGB(70, 42, 30)
	)
	local screen = part(
		parent,
		"TerminalLamp_" .. index,
		Vector3.new(0.5, 0.5, 0.5),
		cf * CFrame.new(1.05, 3.95, -0.3),
		Color3.fromRGB(224, 160, 48),
		false
	)
	screen.Shape = Enum.PartType.Ball
	screen.Material = Enum.Material.Neon
	tag(base, "DA_Terminal", { Index = index, Yield = term.yield })
	return { index = index, room = term.room, position = pos, yield = term.yield, screen = screen }
end

local function buildVault(parent: Instance, map: MapDef, spot: Maps.Spot, name: string): VaultHandle
	local x, y, z = Maps.spotWorld(map, spot)
	local pos = Vector3.new(x, y, z)
	local facing = if math.abs(spot.x) > math.abs(spot.z)
		then Vector3.new(-math.sign(spot.x), 0, 0)
		else Vector3.new(0, 0, -math.sign(spot.z))
	local cf = CFrame.lookAt(pos, pos + facing)
	local frame = part(
		parent,
		name .. "_Frame",
		Vector3.new(6.4, 6.6, 1.6),
		cf * CFrame.new(0, 3.3, 0.9),
		Color3.fromRGB(60, 48, 40)
	)
	local door = part(
		parent,
		name .. "_Door",
		Vector3.new(4.6, 4.6, 0.7),
		cf * CFrame.new(0, 3.3, -0.1),
		Color3.fromRGB(150, 116, 66)
	)
	local ring = part(
		parent,
		name .. "_Ring",
		Vector3.new(0.5, 0.5, 0.5),
		cf * CFrame.new(0, 6.2, -0.1),
		Color3.fromRGB(224, 160, 48),
		false
	)
	ring.Shape = Enum.PartType.Ball
	ring.Transparency = 1
	local packagePart = part(
		parent,
		name .. "_Package",
		Vector3.new(1.8, 1.2, 0.5),
		cf * CFrame.new(0, 3, -0.3),
		Color3.fromRGB(200, 150, 90),
		false
	)
	tag(frame, "DA_Vault", { Kind = name })
	tag(door, "DA_VaultDoor", { Kind = name })
	tag(packagePart, "DA_Package")
	return { room = spot.room, position = pos, door = door, ring = ring, packagePart = packagePart }
end

local function buildExtract(parent: Instance, map: MapDef, index: number, spot: Maps.Spot): ExtractHandle
	local x, y, z = Maps.spotWorld(map, spot)
	local pos = Vector3.new(x, y, z)
	local pad = invisible(
		parent,
		"ExtractPad_" .. index,
		Vector3.new(7, 0.25, 7),
		CFrame.new(pos + Vector3.new(0, 0.14, 0)),
		false
	)
	local beam =
		invisible(parent, "ExtractBeam_" .. index, Vector3.new(2, 12, 2), CFrame.new(pos + Vector3.new(0, 6, 0)), false)
	local facing = Vector3.new(0, 0, -math.sign(spot.z))
	tag(pad, "DA_Extract", { Index = index, Facing = facing, Floor = if y > 8 then 1 else 0 })
	return { index = index, room = spot.room, position = pos, pad = pad, beam = beam }
end

local function buildTurret(parent: Instance, id: number, room: Room, map: MapDef): TurretHandle
	local x, y, z = Maps.toWorld(map, room, 0, 0)
	local pos = if room.kind ~= "room" then Vector3.new(x, 14.4, z + 19) else Vector3.new(x + 15, y + 12.6, z + 15)
	local head = part(
		parent,
		"Watcher_" .. id,
		Vector3.new(1, 0.9, 1.8),
		CFrame.lookAt(pos, Vector3.new(x, y + 3, z)),
		Color3.fromRGB(58, 48, 44),
		false
	)
	tag(head, "DA_Watcher")
	local laser = part(
		parent,
		"WatcherBeam_" .. id,
		Vector3.new(0.14, 0.14, 1),
		CFrame.new(pos),
		Color3.fromRGB(214, 48, 52),
		false
	)
	laser.Material = Enum.Material.Neon
	laser.Transparency = 1
	laser.CastShadow = false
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

local function addLight(
	parent: BasePart,
	list: { Light },
	color: Color3,
	range: number,
	brightness: number,
	shadows: boolean?
): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = shadows == true
	light:SetAttribute("Base", brightness)
	light.Parent = parent
	table.insert(list, light)
	return light
end

local LightColor: { [string]: Color3 } = {
	ink = Color3.fromRGB(150, 190, 200),
	kitchen = Color3.fromRGB(255, 232, 196),
	staff = Color3.fromRGB(255, 226, 180),
	night = Color3.fromRGB(190, 200, 255),
}

-- A straight stair along one wall, from a room to the one above.
local function buildStair(parent: Instance, map: MapDef, lowerRoom: Room, side: Side, theme: string)
	local x, y, z = Maps.toWorld(map, lowerRoom, 0, 0)
	local origin = Vector3.new(x, y, z)
	local f = Maps.StairFrame
	local rotY = if side == "north"
		then 0
		elseif side == "south" then math.pi
		elseif side == "east" then -math.pi / 2
		else math.pi / 2
	local frame = CFrame.new(origin) * CFrame.Angles(0, rotY, 0)
	local length = f.rampMaxX - f.rampMinX
	local width = f.rampMaxZ - f.rampMinZ - 0.6
	local midZ = (f.rampMinZ + f.rampMaxZ) / 2
	local height = map.floorHeight
	local slope = math.sqrt(length * length + height * height)
	local angle = math.atan2(height, length)
	local ramp = part(
		parent,
		"StairRamp",
		Vector3.new(slope, 0.6, width),
		frame * CFrame.new(0, height / 2, midZ) * CFrame.Angles(0, 0, angle) * CFrame.new(0, -0.3, 0),
		Color3.fromRGB(92, 56, 36)
	)
	tag(ramp, "DA_Stair", {
		Frame = frame * CFrame.new(0, 0, midZ),
		Run = length,
		Rise = height,
		Width = width,
		Theme = theme,
	})
	-- Panel off the low end under the steps: nobody can wedge their head in there.
	local headroom = 7.6
	local reach = length * headroom / height
	local panel = Instance.new("WedgePart")
	panel.Name = "StairPanel"
	panel.Anchored = true
	panel.CanTouch = false
	panel.Size = Vector3.new(width - 0.1, headroom, reach)
	panel.CFrame = frame
		* CFrame.new(f.rampMinX + reach / 2, headroom / 2 - 0.2, midZ)
		* CFrame.Angles(0, math.pi / 2, 0)
	panel.Color = Color3.fromRGB(92, 56, 36)
	panel.Material = Enum.Material.SmoothPlastic
	panel.Parent = parent
	local function at(px: number, py: number, pz: number): Vector3
		return (frame * CFrame.new(px, py, pz)).Position
	end
	rail(parent, at(f.rampMinX + 1, 0.6, f.rampMaxZ), at(f.rampMaxX, height, f.rampMaxZ), "brass")
	-- Guard the opening upstairs.
	rail(parent, at(f.rampMinX, height, f.rampMaxZ + 0.2), at(f.rampMaxX - 1, height, f.rampMaxZ + 0.2), "brass")
	rail(parent, at(f.rampMinX, height, f.rampMinZ), at(f.rampMinX, height, f.rampMaxZ), "brass")
end

local function buildHall(model: Model, map: MapDef, lights: { Light })
	local hall = Instance.new("Model")
	hall.Name = "Hall"
	hall.Parent = model
	local room = Maps.room(map, map.hall.room)
	assert(room, "hall room missing")
	local theme = themeOf(map, room)
	local x, y, z = Maps.toWorld(map, room, 0, 0)
	local origin = Vector3.new(x, y, z)
	local f = Maps.HallFrame
	local up = map.floorHeight
	local back = -20 - f.apse + 2
	local function at(px: number, py: number, pz: number): Vector3
		return origin + Vector3.new(px, py, pz)
	end

	floorSlab(hall, origin, { -20, 20, back, 20 }, theme)
	for side = -1, 1, 2 do
		local cf = CFrame.new(at(side * (20 - WALL / 2), 0, 0)) * CFrame.Angles(0, side * math.pi / 2, 0)
		-- x along the wall runs toward -z on the east side and +z on the west side.
		local a, b = if side > 0 then -20 else back, if side > 0 then -back else 20
		wall(hall, cf, a, b, 0, f.height, {
			{ from = -DOOR_HALF, to = DOOR_HALF, bottom = 0, top = DOOR_HEIGHT },
			{ from = -DOOR_HALF, to = DOOR_HALF, bottom = up, top = up + DOOR_HEIGHT },
		}, theme)
		for level = 0, 1 do
			local neighbour = Maps.roomAtCell(map, room.col + side, room.row, level)
			local jamb = invisible(
				hall,
				"Door",
				Vector3.new(DOOR_HALF * 2, DOOR_HEIGHT, 0.2),
				cf * CFrame.new(0, level * up + DOOR_HEIGHT / 2, 0),
				false
			)
			tag(jamb, "DA_Door", {
				Theme = theme,
				Zone = if neighbour then neighbour.zone else "public",
				To = if neighbour then neighbour.name else "",
			})
		end
	end
	-- North: the great window over the plinth.
	wall(hall, CFrame.new(at(0, 0, back + WALL / 2)) * CFrame.Angles(0, math.pi, 0), -20, 20, 0, f.height, {
		{ from = -14.5, to = 14.5, bottom = 9, top = 33 },
	}, theme)
	invisible(hall, "WindowCollider", Vector3.new(30, 26, 0.6), CFrame.new(at(0, 21, back + 0.3)))
	-- South: a wide arch into the room below, open gallery above.
	wall(hall, CFrame.new(at(0, 0, 20 - WALL / 2)), -20, 20, 0, f.height, {
		{ from = -12, to = 12, bottom = 0, top = 13 },
		{ from = -11.5, to = 11.5, bottom = up, top = up + 12 },
		{ from = -19.4, to = -13.2, bottom = up, top = up + DOOR_HEIGHT },
		{ from = 13.2, to = 19.4, bottom = up, top = up + DOOR_HEIGHT },
	}, theme)
	rail(hall, at(-11.5, up, 20), at(11.5, up, 20))
	local roof = part(
		hall,
		"Ceiling",
		Vector3.new(40, 1, 20 - back),
		CFrame.new(at(0, f.height + 0.5, (20 + back) / 2)),
		Fallback[theme]
	)
	tag(roof, "DA_Ceiling", { Theme = theme })

	local function ramp(px: number, width: number, z0: number, y0: number, z1: number, y1: number)
		local run, rise = z1 - z0, y1 - y0
		local slope = math.sqrt(run * run + rise * rise)
		local a, b = at(px, y0, z0), at(px, y1, z1)
		local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.5, 0)
		return part(hall, "HallRamp", Vector3.new(width, 1, slope), cf, Fallback[theme])
	end
	local central = ramp(0, f.flight * 2, f.bottomZ, 0, f.landingZ, f.landingY)
	tag(central, "DA_HallRamp")
	part(
		hall,
		"Landing",
		Vector3.new(39, f.landingY, f.landingZ - back),
		CFrame.new(at(0, f.landingY / 2 - 0.02, (f.landingZ + back) / 2)),
		Fallback[theme]
	)
	part(
		hall,
		"Plinth",
		Vector3.new(14, 7.6, 10.6),
		CFrame.new(at(0, f.landingY + 3.8, f.landingBack - 6.6)),
		Color3.fromRGB(58, 50, 52)
	)
	for side = -1, 1, 2 do
		local mid = side * (f.void + 20) / 2
		local width = 20 - f.void
		tag(ramp(mid, width, f.landingZ, f.landingY, f.topZ, up), "DA_HallRamp")
		local x0, x1 = if side < 0 then -20 else f.void, if side < 0 then -f.void else 20
		floorSlab(hall, at(0, up, 0), { x0, x1, f.topZ, 20 }, theme, theme)
		local edge = side * f.void
		rail(hall, at(side * f.flight, 0, f.bottomZ + 1), at(side * f.flight, f.landingY, f.landingZ))
		rail(hall, at(side * f.flight, f.landingY, f.landingZ), at(edge, f.landingY, f.landingZ))
		rail(hall, at(edge, f.landingY, f.landingZ), at(edge, up, f.topZ))
		rail(hall, at(edge, up, f.topZ), at(edge, up, 19.6))
	end

	local anchor = invisible(hall, "HallAnchor", Vector3.new(1, 1, 1), CFrame.new(origin), false)
	tag(anchor, "DA_Hall", { Theme = theme, Back = back })
	local glow = invisible(hall, "HallLight", Vector3.new(1, 1, 1), CFrame.new(at(0, 23, -2)), false)
	addLight(
		glow,
		lights,
		if theme == "nighthall" then Color3.fromRGB(196, 206, 255) else Color3.fromRGB(255, 218, 170),
		58,
		0.85,
		true
	)
	for side = -1, 1, 2 do
		local lamp = invisible(hall, "HallLamp", Vector3.new(1, 1, 1), CFrame.new(at(side * 15, 11, -10)), false)
		addLight(lamp, lights, Color3.fromRGB(255, 200, 140), 24, 0.45)
	end
end

function WorldBuilder.buildMap(parent: Instance, map: MapDef): MapHandles
	local model = Instance.new("Model")
	model.Name = "Map_" .. map.id
	model.Parent = parent
	local lights: { Light } = {}
	local half = map.cell / 2
	local hallRoom = Maps.room(map, map.hall.room)
	assert(hallRoom, "hall room missing")

	buildHall(model, map, lights)

	for _, room in map.rooms do
		local rx, ry, rz = Maps.toWorld(map, room, 0, 0)
		local origin = Vector3.new(rx, ry, rz)
		local roomModel = Instance.new("Model")
		roomModel.Name = "Room_" .. room.id
		roomModel.Parent = model
		for index, poi in room.pois do
			buildPoi(roomModel, origin, poi, index)
		end
		if room.kind == "hall" or room.kind == "balcony" then
			continue
		end

		local theme = themeOf(map, room)
		local hole: Side? = nil
		for _, stair in map.stairs do
			if stair.upper == room.id then
				hole = stair.side
			end
		end
		local below = if room.floor == 1 then Maps.roomAtCell(map, room.col, room.row, 0) else nil
		local under = if below then themeOf(map, below) else nil
		if hole then
			local x0, x1, z0, z1 = Maps.stairFootprint(hole)
			floorSlab(roomModel, origin, { -half, x0, -half, half }, theme, under)
			floorSlab(roomModel, origin, { x1, half, -half, half }, theme, under)
			floorSlab(roomModel, origin, { x0, x1, -half, z0 }, theme, under)
			floorSlab(roomModel, origin, { x0, x1, z1, half }, theme, under)
		else
			floorSlab(roomModel, origin, { -half, half, -half, half }, theme, under)
		end
		if room.floor == 1 then
			local ceiling = part(
				roomModel,
				"Ceiling",
				Vector3.new(map.cell, 1, map.cell),
				CFrame.new(origin + Vector3.new(0, ROOM_HEIGHT + 0.5, 0)),
				Fallback[theme]
			)
			tag(ceiling, "DA_Ceiling", { Theme = theme })
		end

		local openings: { [Side]: { Opening } } = {}
		local leadsTo: { [Side]: Room } = {}
		for _, door in map.doors do
			local otherId = if door.a == room.id then door.b elseif door.b == room.id then door.a else nil
			local other = if otherId then Maps.room(map, otherId) else nil
			local side = if other then Maps.sideOf(room, other) else nil
			if side and other then
				leadsTo[side] = other
				openings[side] = { { from = -DOOR_HALF, to = DOOR_HALF, bottom = 0, top = DOOR_HEIGHT } }
			end
		end
		for _, side in { "north", "south", "east", "west" } :: { Side } do
			local cf = wallFrame(origin, side, half)
			local cuts = openings[side] or {}
			if side == "north" and room.col == hallRoom.col and room.row == hallRoom.row + 1 then
				-- This room opens onto the grand hall through the hall's own arches.
				cuts = if room.floor == 0
					then { { from = -12, to = 12, bottom = 0, top = 13 } }
					else {
						{ from = -11.5, to = 11.5, bottom = 0, top = 12 },
						{ from = -19.4, to = -13.2, bottom = 0, top = DOOR_HEIGHT },
						{ from = 13.2, to = 19.4, bottom = 0, top = DOOR_HEIGHT },
					}
			end
			wall(roomModel, cf, -half, half, 0, ROOM_HEIGHT, cuts, theme)
			for _, cut in cuts do
				if cut.to - cut.from <= 10.1 then
					local jamb = invisible(
						roomModel,
						"Door",
						Vector3.new(cut.to - cut.from, cut.top, 0.2),
						cf * CFrame.new((cut.from + cut.to) / 2, cut.top / 2, 0),
						false
					)
					tag(jamb, "DA_Door", {
						Theme = theme,
						Zone = if leadsTo[side] then leadsTo[side].zone else room.zone,
						To = if leadsTo[side] then leadsTo[side].name else "",
					})
				end
			end
		end

		local fixture = invisible(
			roomModel,
			"Pendant",
			Vector3.new(1, 1, 1),
			CFrame.new(origin + Vector3.new(0, ROOM_HEIGHT - 3.4, 0)),
			false
		)
		tag(fixture, "DA_Pendant", { Theme = theme })
		addLight(fixture, lights, LightColor[theme] or Color3.fromRGB(255, 218, 172), 34, 0.7)
		tag(roomModel, "DA_Room", {
			RoomId = room.id,
			Label = room.name,
			Zone = room.zone,
			Theme = theme,
			Origin = origin,
			Doors = table.concat(Maps.doorSides(map, room), ","),
			Stairs = table.concat(Maps.stairSidesIn(map, room), ","),
		})
	end

	for _, stair in map.stairs do
		local lowerRoom = Maps.room(map, stair.lower)
		if lowerRoom then
			buildStair(model, map, lowerRoom, stair.side, themeOf(map, lowerRoom))
		end
	end

	local terminals: { TerminalHandle } = {}
	for index, term in map.terminals do
		table.insert(terminals, buildTerminal(model, map, index, term))
	end
	local vault = buildVault(model, map, map.vault, "MainVault")
	local bonusVault = buildVault(model, map, map.bonusVault, "BonusVault")
	local extracts: { ExtractHandle } = {}
	for index, spot in map.extracts do
		table.insert(extracts, buildExtract(model, map, index, spot))
	end
	local turrets: { TurretHandle } = {}
	for _, room in map.rooms do
		if room.zone == "security" or room.zone == "vip" or room.id == map.vault.room then
			table.insert(turrets, buildTurret(model, #turrets + 1, room, map))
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
	}
end

-- The hideout between heists: a tailor's back room.
function WorldBuilder.buildSafehouse(parent: Instance): Vector3
	local origin = Vector3.new(0, 0, -240)
	local model = Instance.new("Model")
	model.Name = "Safehouse"
	model.Parent = parent
	floorSlab(model, origin, { -20, 20, -16, 16 }, "tailor")
	for _, side in { "north", "south" } :: { Side } do
		wall(model, wallFrame(origin, side, 16), -20, 20, 0, ROOM_HEIGHT, {}, "tailor")
	end
	for _, side in { "east", "west" } :: { Side } do
		wall(model, wallFrame(origin, side, 20), -16, 16, 0, ROOM_HEIGHT, {}, "tailor")
	end
	local ceiling = part(
		model,
		"Ceiling",
		Vector3.new(40, 1, 32),
		CFrame.new(origin + Vector3.new(0, ROOM_HEIGHT + 0.5, 0)),
		Color3.fromRGB(70, 50, 44)
	)
	tag(ceiling, "DA_Ceiling", { Theme = "tailor" })
	local fixture = invisible(
		model,
		"Pendant",
		Vector3.new(1, 1, 1),
		CFrame.new(origin + Vector3.new(0, ROOM_HEIGHT - 3.4, 0)),
		false
	)
	tag(fixture, "DA_Pendant", { Theme = "tailor" })
	addLight(fixture, {}, Color3.fromRGB(255, 214, 164), 42, 0.8, true)
	for index, spot in { { -12, -12, "desk" }, { 12, -12, "shelf" }, { 16, 6, "sofa" }, { -16, 6, "mannequins" } } do
		local x, z, kind = spot[1] :: number, spot[2] :: number, spot[3] :: string
		buildPoi(model, origin, { x = x, z = z, kind = kind, slots = 0 }, index)
	end
	return origin + Vector3.new(0, 2, 8)
end

return WorldBuilder
