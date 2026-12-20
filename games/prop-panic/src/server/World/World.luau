--!strict
-- Builds the hub and every map from code at boot, and answers spatial questions
-- (rooms, navigation, key spots) for the round and bot services.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local PropCatalog = require(script.Parent.PropCatalog)

export type Room = { center: Vector3, theme: string, min: Vector3, max: Vector3, light: PointLight? }
export type MapData = {
	id: string,
	name: string,
	night: boolean,
	folder: Model,
	origin: Vector3,
	rooms: { Room },
	nodes: { Vector3 },
	edges: { [number]: { number } },
	keySpots: { Vector3 },
	propSpawns: { Vector3 },
	hunterSpawn: Vector3,
	toyBox: Vector3,
	objects: { Model },
	kindsByRoom: { [number]: { [string]: number } },
}

local World = {}
World.maps = {} :: { [string]: MapData }
World.hubObjects = {} :: { Model }
World.hubSpawn = Vector3.new(0, 3, -20)
World.hunterPen = Vector3.new(0, 3, 46)
World.root = nil :: Folder?
World.decoys = nil :: Folder?
World.bots = nil :: Folder?
World.keys = nil :: Folder?
World.trophyAnchor = nil :: BasePart?
World.featuredPedestal = nil :: BasePart?

local ROOM = 44
local WALL_H = 16
local DOOR = 10

local THEMES: { [string]: { kinds: { string }, floor: Color3, wall: Color3, wallMat: Enum.Material } } = {
	Kitchen = {
		kinds = { "Teapot", "Kettle", "Mug", "Toaster", "Pot", "Bucket", "Stool", "Chair", "Bin" },
		floor = Color3.fromRGB(225, 220, 205),
		wall = Color3.fromRGB(240, 215, 160),
		wallMat = Enum.Material.Plaster,
	},
	Living = {
		kinds = { "Chair", "Lamp", "Tv", "Cushion", "Clock", "Plant", "Vase", "Books", "Globe" },
		floor = Color3.fromRGB(150, 105, 70),
		wall = Color3.fromRGB(170, 200, 170),
		wallMat = Enum.Material.Plaster,
	},
	Nursery = {
		kinds = { "Ball", "Teddy", "Blocks", "Drum", "Cushion", "Books", "Lamp", "Stool" },
		floor = Color3.fromRGB(200, 170, 140),
		wall = Color3.fromRGB(180, 200, 240),
		wallMat = Enum.Material.Plaster,
	},
	Garage = {
		kinds = { "Barrel", "Crate", "Toolbox", "Tire", "PaintCan", "Cone", "Bucket", "Bin" },
		floor = Color3.fromRGB(130, 130, 135),
		wall = Color3.fromRGB(150, 140, 130),
		wallMat = Enum.Material.Brick,
	},
	Study = {
		kinds = { "Books", "Globe", "Lamp", "Clock", "Chair", "Bust", "Candelabra", "Vase" },
		floor = Color3.fromRGB(110, 70, 50),
		wall = Color3.fromRGB(120, 80, 90),
		wallMat = Enum.Material.Plaster,
	},
	Cellar = {
		kinds = { "Barrel", "Crate", "Pumpkin", "Candelabra", "Pot", "Bucket", "Bust", "Kettle" },
		floor = Color3.fromRGB(80, 80, 90),
		wall = Color3.fromRGB(90, 85, 95),
		wallMat = Enum.Material.Cobblestone,
	},
}

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function label(parentPart: BasePart, text: string, size: number?, color: Color3?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 60)
	gui.StudsOffset = Vector3.new(0, (size or 4), 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Parent = gui
	gui.Parent = parentPart
end
World.label = label

-- Wall segment from a to b (on the floor plane), with an optional centred door gap.
local function wall(folder: Instance, a: Vector3, b: Vector3, door: boolean, color: Color3, mat: Enum.Material)
	local dir = b - a
	local len = dir.Magnitude
	local unit = dir.Unit
	local function seg(s: number, e: number)
		if e - s < 0.5 then
			return
		end
		local mid = a + unit * ((s + e) / 2)
		part({
			Name = "Wall",
			Size = Vector3.new(e - s, WALL_H, 1),
			CFrame = CFrame.lookAt(mid + Vector3.new(0, WALL_H / 2, 0), mid + Vector3.new(0, WALL_H / 2, 0) + unit)
				* CFrame.Angles(0, math.rad(90), 0),
			Color = color,
			Material = mat,
		}, folder)
	end
	if door then
		seg(0, len / 2 - DOOR / 2)
		seg(len / 2 + DOOR / 2, len)
		local mid = a + unit * (len / 2)
		part({
			Name = "Lintel",
			Size = Vector3.new(DOOR, WALL_H - 10, 1),
			CFrame = CFrame.lookAt(
				mid + Vector3.new(0, 10 + (WALL_H - 10) / 2, 0),
				mid + Vector3.new(0, 10 + (WALL_H - 10) / 2, 0) + unit
			) * CFrame.Angles(0, math.rad(90), 0),
			Color = color,
			Material = mat,
		}, folder)
	else
		seg(0, len)
	end
end

-- Non-disguisable furniture gives cover and breaks sight lines.
local function furniture(folder: Instance, theme: string, center: Vector3, rng: Random)
	local wood = Color3.fromRGB(120, 80, 50)
	if theme == "Kitchen" then
		part({
			Name = "Counter",
			Size = Vector3.new(20, 4, 4),
			Position = center + Vector3.new(0, 2, -19),
			Color = Color3.fromRGB(235, 235, 235),
			Material = Enum.Material.Marble,
		}, folder)
		part({
			Name = "Table",
			Size = Vector3.new(10, 0.6, 6),
			Position = center + Vector3.new(0, 3.5, 4),
			Color = wood,
			Material = Enum.Material.Wood,
		}, folder)
	elseif theme == "Living" then
		part({
			Name = "Sofa",
			Size = Vector3.new(14, 4, 5),
			Position = center + Vector3.new(0, 2, 15),
			Color = Color3.fromRGB(120, 60, 70),
			Material = Enum.Material.Fabric,
		}, folder)
		part({
			Name = "Rug",
			Size = Vector3.new(18, 0.2, 12),
			Position = center + Vector3.new(0, 0.1, 2),
			Color = Color3.fromRGB(180, 70, 60),
			Material = Enum.Material.Fabric,
		}, folder)
	elseif theme == "Nursery" then
		part({
			Name = "Bed",
			Size = Vector3.new(8, 3, 12),
			Position = center + Vector3.new(-15, 1.5, -12),
			Color = Color3.fromRGB(240, 240, 255),
			Material = Enum.Material.Fabric,
		}, folder)
		part({
			Name = "Rug",
			Size = Vector3.new(14, 0.2, 14),
			Position = center + Vector3.new(4, 0.1, 4),
			Color = Color3.fromRGB(120, 200, 140),
			Material = Enum.Material.Fabric,
		}, folder)
	elseif theme == "Garage" then
		part({
			Name = "Workbench",
			Size = Vector3.new(16, 4, 5),
			Position = center + Vector3.new(-6, 2, 19),
			Color = wood,
			Material = Enum.Material.WoodPlanks,
		}, folder)
		part({
			Name = "Shelf",
			Size = Vector3.new(4, 10, 14),
			Position = center + Vector3.new(19, 5, -8),
			Color = Color3.fromRGB(110, 110, 120),
			Material = Enum.Material.DiamondPlate,
		}, folder)
	elseif theme == "Study" then
		part({
			Name = "Bookcase",
			Size = Vector3.new(16, 11, 3),
			Position = center + Vector3.new(5, 5.5, -20),
			Color = wood,
			Material = Enum.Material.Wood,
		}, folder)
		part({
			Name = "Desk",
			Size = Vector3.new(9, 4, 5),
			Position = center + Vector3.new(-10, 2, 8),
			Color = wood,
			Material = Enum.Material.Wood,
		}, folder)
	else
		part({
			Name = "Pillar",
			Size = Vector3.new(4, WALL_H, 4),
			Position = center + Vector3.new(8, WALL_H / 2, 8),
			Color = Color3.fromRGB(100, 95, 105),
			Material = Enum.Material.Cobblestone,
		}, folder)
		part({
			Name = "Pillar",
			Size = Vector3.new(4, WALL_H, 4),
			Position = center + Vector3.new(-8, WALL_H / 2, -8),
			Color = Color3.fromRGB(100, 95, 105),
			Material = Enum.Material.Cobblestone,
		}, folder)
	end
	-- One random crate-stack for extra cover.
	local off = Vector3.new(rng:NextNumber(-12, 12), 0, rng:NextNumber(-12, 12))
	part({
		Name = "Stack",
		Size = Vector3.new(5, 6, 5),
		Position = center + off + Vector3.new(0, 3, 0),
		Color = Color3.fromRGB(150, 120, 90),
		Material = Enum.Material.WoodPlanks,
	}, folder)
end

local function buildMap(
	id: string,
	name: string,
	origin: Vector3,
	cols: number,
	rows: number,
	themes: { string },
	night: boolean,
	seed: number
): MapData
	local rng = Random.new(seed)
	local root = World.root :: Folder
	local folder = Instance.new("Model")
	folder.Name = "Map_" .. id
	folder.Parent = root
	local geo = Instance.new("Folder")
	geo.Name = "Geometry"
	geo.Parent = folder
	local objFolder = Instance.new("Folder")
	objFolder.Name = "Objects"
	objFolder.Parent = folder

	local width, depth = cols * ROOM, rows * ROOM
	local floorColor = Color3.fromRGB(140, 100, 70)
	part({
		Name = "Floor",
		Size = Vector3.new(width + 2, 1, depth + 2),
		Position = origin + Vector3.new(width / 2, -0.5, depth / 2),
		Color = floorColor,
		Material = Enum.Material.WoodPlanks,
	}, geo)
	local ceiling = part({
		Name = "Ceiling",
		Size = Vector3.new(width + 2, 1, depth + 2),
		Position = origin + Vector3.new(width / 2, WALL_H + 0.5, depth / 2),
		Color = Color3.fromRGB(230, 225, 215),
		Material = Enum.Material.Plaster,
	}, geo)
	ceiling.CastShadow = false

	local data: MapData = {
		id = id,
		name = name,
		night = night,
		folder = folder,
		origin = origin,
		rooms = {},
		nodes = {},
		edges = {},
		keySpots = {},
		propSpawns = {},
		hunterSpawn = origin,
		toyBox = origin,
		objects = {},
		kindsByRoom = {},
	}

	local function roomIndex(c: number, r: number): number
		return r * cols + c + 1
	end
	local function addEdge(a: number, b: number)
		data.edges[a] = data.edges[a] or {}
		data.edges[b] = data.edges[b] or {}
		table.insert(data.edges[a], b)
		table.insert(data.edges[b], a)
	end

	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local theme = themes[((r * cols + c) % #themes) + 1]
			local t = THEMES[theme]
			local min = origin + Vector3.new(c * ROOM, 0, r * ROOM)
			local center = min + Vector3.new(ROOM / 2, 0, ROOM / 2)
			part({
				Name = "RoomFloor",
				Size = Vector3.new(ROOM - 1, 0.2, ROOM - 1),
				Position = center + Vector3.new(0, 0.1, 0),
				Color = t.floor,
				Material = if theme == "Cellar" or theme == "Garage"
					then Enum.Material.Concrete
					else Enum.Material.WoodPlanks,
			}, geo)
			-- Walls: west and south edges of every room, plus the outer east/north edges.
			wall(geo, min, min + Vector3.new(0, 0, ROOM), c > 0, t.wall, t.wallMat)
			wall(geo, min, min + Vector3.new(ROOM, 0, 0), r > 0, t.wall, t.wallMat)
			if c == cols - 1 then
				wall(geo, min + Vector3.new(ROOM, 0, 0), min + Vector3.new(ROOM, 0, ROOM), false, t.wall, t.wallMat)
			end
			if r == rows - 1 then
				wall(geo, min + Vector3.new(0, 0, ROOM), min + Vector3.new(ROOM, 0, ROOM), false, t.wall, t.wallMat)
			end
			-- Ceiling lamp.
			local lampPart = part({
				Name = "CeilingLamp",
				Size = Vector3.new(3, 0.6, 3),
				Position = center + Vector3.new(0, WALL_H - 0.3, 0),
				Color = Color3.fromRGB(255, 240, 200),
				Material = Enum.Material.Neon,
				CanCollide = false,
			}, geo)
			local light = Instance.new("PointLight")
			light.Range = 40
			light.Brightness = if night then 1.2 else 2
			light.Color = if night then Color3.fromRGB(170, 170, 255) else Color3.fromRGB(255, 235, 200)
			light.Shadows = true
			light.Parent = lampPart
			table.insert(data.rooms, {
				center = center,
				theme = theme,
				min = min,
				max = min + Vector3.new(ROOM, WALL_H, ROOM),
				light = light,
			})
			table.insert(data.nodes, center + Vector3.new(0, 0, 0))
			furniture(geo, theme, center, rng)

			-- Disguisable objects: ~10 per room, kinds repeat so props can blend.
			local counts: { [string]: number } = {}
			local favourites = { t.kinds[rng:NextInteger(1, #t.kinds)], t.kinds[rng:NextInteger(1, #t.kinds)] }
			local cells: { Vector3 } = {}
			for gx = -3, 3 do
				for gz = -3, 3 do
					local p = Vector3.new(gx * 5.6, 0, gz * 5.6)
					local nearDoor = (math.abs(gx) <= 1 and math.abs(gz) == 3)
						or (math.abs(gz) <= 1 and math.abs(gx) == 3)
					local middle = math.abs(gx) <= 1 and math.abs(gz) <= 1
					if not nearDoor and not middle then
						table.insert(cells, p)
					end
				end
			end
			for i = 1, 11 do
				if #cells == 0 then
					break
				end
				local cell = table.remove(cells, rng:NextInteger(1, #cells)) :: Vector3
				local kind = if i <= 5 then favourites[(i % 2) + 1] else t.kinds[rng:NextInteger(1, #t.kinds)]
				local jitter = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
				local at = CFrame.new(center + cell + jitter) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
				local m = PropCatalog.build(kind, at, objFolder)
				m:SetAttribute("Disguisable", true)
				m:SetAttribute("Room", #data.rooms)
				table.insert(data.objects, m)
				counts[kind] = (counts[kind] or 0) + 1
			end
			data.kindsByRoom[#data.rooms] = counts
			table.insert(data.keySpots, center + Vector3.new(rng:NextNumber(-14, 14), 0, rng:NextNumber(-14, 14)))
			table.insert(data.propSpawns, center + Vector3.new(rng:NextNumber(-6, 6), 3, rng:NextNumber(-6, 6)))
		end
	end

	-- Navigation: room centres plus doorway nodes between neighbours.
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local i = roomIndex(c, r)
			if c < cols - 1 then
				local j = roomIndex(c + 1, r)
				table.insert(data.nodes, (data.nodes[i] + data.nodes[j]) / 2)
				local d = #data.nodes
				addEdge(i, d)
				addEdge(d, j)
			end
			if r < rows - 1 then
				local j = roomIndex(c, r + 1)
				table.insert(data.nodes, (data.nodes[i] + data.nodes[j]) / 2)
				local d = #data.nodes
				addEdge(i, d)
				addEdge(d, j)
			end
		end
	end

	-- Toy Box: a glass cage in the middle room's corner.
	local mid = data.rooms[roomIndex(math.floor(cols / 2), math.floor(rows / 2))]
	local cage = mid.center + Vector3.new(-12, 0, 12)
	data.toyBox = cage + Vector3.new(0, 3, 0)
	local cageFolder = Instance.new("Model")
	cageFolder.Name = "ToyBox"
	cageFolder.Parent = folder
	for _, off in { Vector3.new(5, 0, 0), Vector3.new(-5, 0, 0), Vector3.new(0, 0, 5), Vector3.new(0, 0, -5) } do
		local size = if off.X ~= 0 then Vector3.new(0.6, 9, 10.6) else Vector3.new(10.6, 9, 0.6)
		part({
			Name = "Bars",
			Size = size,
			Position = cage + off + Vector3.new(0, 4.5, 0),
			Color = Color3.fromRGB(255, 210, 90),
			Material = Enum.Material.ForceField,
			Transparency = 0.2,
		}, cageFolder)
	end
	local lid = part({
		Name = "Lid",
		Size = Vector3.new(11, 0.8, 11),
		Position = cage + Vector3.new(0, 9.4, 0),
		Color = Color3.fromRGB(230, 90, 90),
		Material = Enum.Material.SmoothPlastic,
	}, cageFolder)
	label(lid, "TOY BOX  ·  rescue here", 2, Color3.fromRGB(255, 220, 120))
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 210, 90)
	glow.Range = 14
	glow.Parent = lid

	-- Hunters enter at the first room's corner.
	data.hunterSpawn = data.rooms[1].center + Vector3.new(-16, 3, -16)
	data.kindsByRoom = data.kindsByRoom
	return data
end

local function buildHub()
	local root = World.root :: Folder
	local hub = Instance.new("Model")
	hub.Name = "Hub"
	hub.Parent = root
	part({
		Name = "Plaza",
		Size = Vector3.new(150, 1, 150),
		Position = Vector3.new(0, -0.5, 10),
		Color = Color3.fromRGB(205, 190, 165),
		Material = Enum.Material.Cobblestone,
	}, hub)
	part(
		{
			Name = "Ring",
			Size = Vector3.new(1, 36, 36),
			CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Shape = Enum.PartType.Cylinder,
			Color = Color3.fromRGB(255, 200, 90),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		} :: any,
		hub
	)
	local sign = part({
		Name = "TitleSign",
		Size = Vector3.new(26, 8, 1),
		Position = Vector3.new(0, 14, 34),
		Color = Color3.fromRGB(60, 40, 90),
		Material = Enum.Material.SmoothPlastic,
	}, hub)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(520, 160)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "PROP PANIC"
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.fromRGB(255, 215, 90)
	t.Parent = sg
	sg.Parent = sign
	-- The title board faces the spawn (front face points -Z).
	sign.CFrame = CFrame.new(0, 14, 34) * CFrame.Angles(0, 0, 0)
	part({
		Name = "SignPole",
		Size = Vector3.new(1, 10, 1),
		Position = Vector3.new(-10, 5, 34),
		Color = Color3.fromRGB(60, 40, 30),
	}, hub)
	part({
		Name = "SignPole",
		Size = Vector3.new(1, 10, 1),
		Position = Vector3.new(10, 5, 34),
		Color = Color3.fromRGB(60, 40, 30),
	}, hub)

	-- Practice objects around the spawn: glowing, one tap to become them.
	local kinds =
		{ "Teapot", "Barrel", "Chair", "Plant", "Lamp", "Ball", "Crate", "Pumpkin", "Teddy", "Globe", "Cone", "Clock" }
	for i, kind in kinds do
		local a = (i / #kinds) * math.pi * 2
		local pos = Vector3.new(math.cos(a) * 13, 0, math.sin(a) * 13 - 4)
		local m = PropCatalog.build(kind, CFrame.new(pos) * CFrame.Angles(0, -a, 0), hub)
		m:SetAttribute("Disguisable", true)
		m:SetAttribute("Hub", true)
		table.insert(World.hubObjects, m)
	end

	-- Hunter pen: glass box where hunters wait out the hide phase.
	local pen = Instance.new("Model")
	pen.Name = "HunterPen"
	pen.Parent = hub
	local c = World.hunterPen - Vector3.new(0, 3, 0)
	for _, off in { Vector3.new(7, 0, 0), Vector3.new(-7, 0, 0), Vector3.new(0, 0, 7), Vector3.new(0, 0, -7) } do
		local size = if off.X ~= 0 then Vector3.new(0.6, 10, 14.6) else Vector3.new(14.6, 10, 0.6)
		part({
			Name = "Glass",
			Size = size,
			Position = c + off + Vector3.new(0, 5, 0),
			Color = Color3.fromRGB(150, 60, 60),
			Material = Enum.Material.Glass,
			Transparency = 0.5,
		}, pen)
	end
	local penTop = part({
		Name = "PenRoof",
		Size = Vector3.new(14.6, 0.6, 14.6),
		Position = c + Vector3.new(0, 10.3, 0),
		Color = Color3.fromRGB(150, 60, 60),
		Transparency = 0.5,
		Material = Enum.Material.Glass,
	}, pen)
	label(penTop, "HUNTER PEN", 3, Color3.fromRGB(255, 120, 120))

	-- Stalls (decor plus labels; the menu buttons open them anywhere).
	local stalls = {
		{ name = "Pip's Rotating Stall", pos = Vector3.new(-34, 0, 12), color = Color3.fromRGB(90, 160, 220) },
		{ name = "Crate Nursery", pos = Vector3.new(34, 0, 12), color = Color3.fromRGB(240, 170, 80) },
		{ name = "Trophy Shelf", pos = Vector3.new(-34, 0, -22), color = Color3.fromRGB(220, 200, 90) },
		{ name = "Swap Corner", pos = Vector3.new(34, 0, -22), color = Color3.fromRGB(140, 210, 120) },
	}
	for _, s in stalls do
		part({
			Name = "StallBase",
			Size = Vector3.new(12, 4, 6),
			Position = s.pos + Vector3.new(0, 2, 0),
			Color = Color3.fromRGB(140, 100, 70),
			Material = Enum.Material.WoodPlanks,
		}, hub)
		local roof = part({
			Name = "StallRoof",
			Size = Vector3.new(14, 1, 8),
			Position = s.pos + Vector3.new(0, 9, 0),
			Color = s.color,
			Material = Enum.Material.Fabric,
		}, hub)
		part({
			Name = "StallPost",
			Size = Vector3.new(0.8, 5, 0.8),
			Position = s.pos + Vector3.new(-6, 6.5, 0),
			Color = Color3.fromRGB(90, 60, 40),
		}, hub)
		part({
			Name = "StallPost",
			Size = Vector3.new(0.8, 5, 0.8),
			Position = s.pos + Vector3.new(6, 6.5, 0),
			Color = Color3.fromRGB(90, 60, 40),
		}, hub)
		label(roof, s.name, 2.5)
	end
	-- Pip, the travelling trader: a friendly lamp-headed NPC at the swap corner.
	local pip = Instance.new("Model")
	pip.Name = "Pip"
	pip.Parent = hub
	part({
		Name = "Body",
		Size = Vector3.new(2.4, 3, 1.6),
		Position = Vector3.new(34, 5.5, -18),
		Color = Color3.fromRGB(80, 140, 90),
		Material = Enum.Material.Fabric,
	}, pip)
	local head = part(
		{
			Name = "Head",
			Size = Vector3.new(2.2, 2.2, 2.2),
			Position = Vector3.new(34, 8.1, -18),
			Color = Color3.fromRGB(255, 230, 150),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
		} :: any,
		pip
	)
	label(head, "Pip (trades skins)", 2.5, Color3.fromRGB(180, 255, 180))
	local trophyAnchor = part({
		Name = "TrophyAnchor",
		Size = Vector3.new(10, 0.4, 4),
		Position = Vector3.new(-34, 4.2, -22),
		Color = Color3.fromRGB(80, 60, 40),
		Transparency = 1,
		CanCollide = false,
	}, hub)
	World.trophyAnchor = trophyAnchor
	local featured = part({
		Name = "FeaturedPedestal",
		Size = Vector3.new(6, 3, 6),
		Position = Vector3.new(0, 1.5, 22),
		Color = Color3.fromRGB(80, 60, 120),
		Material = Enum.Material.Marble,
	}, hub)
	World.featuredPedestal = featured
end

local function buildTerrain()
	local terrain = Workspace.Terrain
	terrain:FillBlock(CFrame.new(0, -6, 150), Vector3.new(1400, 10, 1000), Enum.Material.Grass)
	local rng = Random.new(7)
	for _ = 1, 26 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(110, 420)
		terrain:FillBall(
			Vector3.new(math.cos(a) * d, -6, 150 + math.sin(a) * d * 0.9),
			rng:NextNumber(14, 36),
			Enum.Material.LeafyGrass
		)
	end
	terrain:FillBlock(CFrame.new(-90, -1.5, -40), Vector3.new(40, 4, 24), Enum.Material.Water)
end

function World.setLighting(mode: "day" | "dusk" | "night" | "dark")
	local presets = {
		day = { clock = 14, bright = 2.2, ambient = Color3.fromRGB(120, 115, 110), fog = Color3.fromRGB(200, 215, 235) },
		dusk = {
			clock = 17.6,
			bright = 1.6,
			ambient = Color3.fromRGB(120, 100, 110),
			fog = Color3.fromRGB(240, 180, 150),
		},
		night = { clock = 0, bright = 0.4, ambient = Color3.fromRGB(45, 45, 75), fog = Color3.fromRGB(40, 40, 70) },
		dark = { clock = 0, bright = 0, ambient = Color3.fromRGB(8, 8, 14), fog = Color3.fromRGB(5, 5, 10) },
	}
	local p = presets[mode]
	Lighting.ClockTime = p.clock
	Lighting.Brightness = p.bright
	Lighting.Ambient = p.ambient
	Lighting.OutdoorAmbient = p.ambient
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Color = p.fog
		atmo.Density = if mode == "dark" then 0.55 elseif mode == "night" then 0.4 else 0.3
	end
end

function World.setRoomLights(map: MapData, on: boolean)
	for _, room in map.rooms do
		if room.light then
			room.light.Enabled = on
		end
	end
end

function World.roomOf(map: MapData, pos: Vector3): number?
	for i, room in map.rooms do
		if pos.X >= room.min.X and pos.X <= room.max.X and pos.Z >= room.min.Z and pos.Z <= room.max.Z then
			return i
		end
	end
	return nil
end

local function nearestNode(map: MapData, pos: Vector3): number
	local best, bestD = 1, math.huge
	for i, n in map.nodes do
		local d = (Vector3.new(n.X, 0, n.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
		if d < bestD then
			best, bestD = i, d
		end
	end
	return best
end

-- Breadth-first path over room centres and doorways, ending at `to`.
function World.path(map: MapData, from: Vector3, to: Vector3): { Vector3 }
	local a, b = nearestNode(map, from), nearestNode(map, to)
	local prev: { [number]: number } = {}
	local seen: { [number]: boolean } = { [a] = true }
	local queue = { a }
	local head = 1
	while head <= #queue do
		local n = queue[head]
		head += 1
		if n == b then
			break
		end
		for _, m in map.edges[n] or {} do
			if not seen[m] then
				seen[m] = true
				prev[m] = n
				table.insert(queue, m)
			end
		end
	end
	local route: { Vector3 } = {}
	local cur: number? = b
	while cur ~= nil and cur ~= a do
		table.insert(route, 1, map.nodes[cur])
		cur = prev[cur]
	end
	table.insert(route, 1, map.nodes[a])
	-- Skip the first waypoint if we're already in the same room as the target.
	if World.roomOf(map, from) == World.roomOf(map, to) then
		route = {}
	end
	table.insert(route, to)
	return route
end

function World.build()
	local root = Instance.new("Folder")
	root.Name = "PropPanicWorld"
	root.Parent = Workspace
	World.root = root
	for _, n in { "Decoys", "Bots", "Keys", "Effects" } do
		local f = Instance.new("Folder")
		f.Name = n
		f.Parent = root
	end
	World.decoys = root:FindFirstChild("Decoys") :: Folder
	World.bots = root:FindFirstChild("Bots") :: Folder
	World.keys = root:FindFirstChild("Keys") :: Folder

	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.3
	atmo.Haze = 1
	atmo.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.4
	bloom.Threshold = 1.4
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.15
	cc.Parent = Lighting

	buildTerrain()
	buildHub()
	World.maps.Willow = buildMap(
		"Willow",
		"Willow House",
		Vector3.new(-66, 0, 120),
		3,
		3,
		{ "Living", "Kitchen", "Nursery", "Study", "Living", "Garage", "Nursery", "Kitchen", "Study" },
		false,
		11
	)
	World.maps.Manor = buildMap(
		"Manor",
		"Moonlit Manor",
		Vector3.new(160, 0, 120),
		3,
		3,
		{ "Study", "Cellar", "Living", "Cellar", "Study", "Kitchen", "Living", "Cellar", "Study" },
		true,
		23
	)
	World.maps.Tiny = buildMap(
		"Tiny",
		"Attic Nook",
		Vector3.new(-250, 0, 120),
		2,
		2,
		{ "Nursery", "Garage", "Study", "Kitchen" },
		false,
		31
	)
	World.setLighting("dusk")
end

return World
