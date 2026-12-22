--!strict
-- Builds the hub and every map from code at boot, and answers spatial questions
-- (rooms, navigation, key spots) for the round and bot services.

local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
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
local WALL_H = 24
local DOOR = 10
local DOOR_H = 15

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
	-- Moonlit Manor
	Armoury = {
		kinds = { "Barrel", "Bust", "Candelabra", "Bucket", "Stool", "Crate", "Vase", "Drum" },
		floor = Color3.fromRGB(70, 62, 96),
		wall = Color3.fromRGB(60, 70, 120),
		wallMat = Enum.Material.Plaster,
	},
	Music = {
		kinds = { "Books", "Vase", "Candelabra", "Clock", "Drum", "Chair", "Lamp", "Bust" },
		floor = Color3.fromRGB(80, 56, 72),
		wall = Color3.fromRGB(40, 92, 88),
		wallMat = Enum.Material.Plaster,
	},
	Throne = {
		kinds = { "Candelabra", "Bust", "Vase", "Cushion", "Globe", "Clock", "Chair", "Pumpkin" },
		floor = Color3.fromRGB(70, 62, 96),
		wall = Color3.fromRGB(60, 70, 120),
		wallMat = Enum.Material.Plaster,
	},
	Gallery = {
		kinds = { "Bust", "Vase", "Globe", "Clock", "Candelabra", "Plant", "Books", "Stool" },
		floor = Color3.fromRGB(80, 56, 72),
		wall = Color3.fromRGB(40, 92, 88),
		wallMat = Enum.Material.Plaster,
	},
	Vault = {
		kinds = { "Barrel", "Crate", "Pumpkin", "Candelabra", "Pot", "Bucket", "Kettle", "Bust" },
		floor = Color3.fromRGB(80, 80, 90),
		wall = Color3.fromRGB(90, 95, 125),
		wallMat = Enum.Material.Cobblestone,
	},
	-- Attic Nook
	AtticToys = {
		kinds = { "Ball", "Teddy", "Blocks", "Drum", "Crate", "Cushion", "Books", "Globe" },
		floor = Color3.fromRGB(190, 140, 96),
		wall = Color3.fromRGB(214, 150, 96),
		wallMat = Enum.Material.WoodPlanks,
	},
	AtticSewing = {
		kinds = { "Cushion", "Teddy", "Bin", "Stool", "PaintCan", "Lamp", "Crate", "Vase" },
		floor = Color3.fromRGB(190, 140, 96),
		wall = Color3.fromRGB(222, 190, 150),
		wallMat = Enum.Material.WoodPlanks,
	},
	AtticStars = {
		kinds = { "Globe", "Books", "Clock", "Lamp", "Crate", "Tv", "Stool", "Candelabra" },
		floor = Color3.fromRGB(190, 140, 96),
		wall = Color3.fromRGB(214, 150, 96),
		wallMat = Enum.Material.WoodPlanks,
	},
	AtticMusic = {
		kinds = { "Tv", "Drum", "Crate", "Clock", "Chair", "Plant", "Cushion", "Bin" },
		floor = Color3.fromRGB(190, 140, 96),
		wall = Color3.fromRGB(222, 190, 150),
		wallMat = Enum.Material.WoodPlanks,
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
	CollectionService:AddTag(p, "PP_" .. p.Name) -- the client dresses parts by tag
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
			Size = Vector3.new(DOOR, WALL_H - DOOR_H, 1),
			CFrame = CFrame.lookAt(
				mid + Vector3.new(0, DOOR_H + (WALL_H - DOOR_H) / 2, 0),
				mid + Vector3.new(0, DOOR_H + (WALL_H - DOOR_H) / 2, 0) + unit
			) * CFrame.Angles(0, math.rad(90), 0),
			Color = color,
			Material = mat,
		}, folder)
	else
		seg(0, len)
	end
end

-- Non-disguisable furniture gives cover and breaks sight lines. Every piece sits in one quarter of the
-- room so the two paths between doors stay clear. The client dresses each part by its name.
type Piece = { name: string, size: Vector3, at: Vector3, turn: number? }
local V3 = Vector3.new
local FURNITURE: { [string]: { Piece } } = {
	Nursery = {
		{ name = "Bed", size = V3(13, 6, 17), at = V3(-14.6, 0, -12.6) },
		{ name = "ToyShelf", size = V3(13, 9, 4), at = V3(14, 0, -19.4) },
		{ name = "BigBlocks", size = V3(8, 7, 7), at = V3(16, 0, 15) },
		{ name = "Tent", size = V3(8, 9, 8), at = V3(-15, 0, 14.5) },
		{ name = "Rug", size = V3(19, 0.24, 19), at = V3(2, 0, 2) },
	},
	Kitchen = {
		{ name = "Counter", size = V3(13, 7.5, 5), at = V3(-14.6, 0, -19) },
		{ name = "Stove", size = V3(8, 9, 6), at = V3(-18.4, 0, -10.6), turn = 90 },
		{ name = "Fridge", size = V3(8, 16, 6), at = V3(17, 0, -18.4) },
		{ name = "Table", size = V3(12, 0.8, 9), at = V3(14, 6.4, 13.6) },
		{ name = "Dresser", size = V3(12, 14, 4), at = V3(-14.6, 0, 19.4), turn = 180 },
	},
	Living = {
		{ name = "Fireplace", size = V3(13, 13, 4), at = V3(14, 0, -19.4) },
		{ name = "Sofa", size = V3(14, 6, 6), at = V3(14, 0, 16.6), turn = 180 },
		{ name = "Gramophone", size = V3(5, 5, 5), at = V3(-8.6, 0, -18.6) },
		{ name = "TallClock", size = V3(5, 18, 4), at = V3(-17.6, 0, -19.4) },
		{ name = "Armchair", size = V3(7, 7, 7), at = V3(-16, 0, 15.6), turn = 135 },
		{ name = "Rug", size = V3(20, 0.24, 15), at = V3(1, 0, 0) },
	},
	Study = {
		{ name = "Bookcase", size = V3(13, 18, 4), at = V3(-14.4, 0, -19.4) },
		{ name = "Desk", size = V3(13, 7, 7), at = V3(14, 0, -16.4) },
		{ name = "Bookcase", size = V3(13, 18, 4), at = V3(14.4, 0, 19.4), turn = 180 },
		{ name = "BookPile", size = V3(6, 8, 6), at = V3(-16, 0, 15) },
		{ name = "Rug", size = V3(18, 0.24, 13), at = V3(0, 0, 1) },
	},
	Garage = {
		{ name = "Workbench", size = V3(15, 7, 6), at = V3(13.6, 0, -18.4) },
		{ name = "ToolShelf", size = V3(14, 14, 4), at = V3(-19.4, 0, -13), turn = 90 },
		{ name = "Trunk", size = V3(9, 6, 6), at = V3(15.6, 0, 16.6), turn = 180 },
		{ name = "Rocket", size = V3(6, 15, 6), at = V3(-15.6, 0, 15) },
	},
	Cellar = {
		{ name = "ToolShelf", size = V3(13, 14, 4), at = V3(-14.4, 0, -19.4) },
		{ name = "Boiler", size = V3(8, 15, 8), at = V3(16.6, 0, -15.6) },
		{ name = "Pillar", size = V3(4, WALL_H, 4), at = V3(11, 0, 11) },
		{ name = "Sacks", size = V3(9, 5, 7), at = V3(-15.6, 0, 16) },
	},
	Armoury = {
		{ name = "Armour", size = V3(6, 16, 5), at = V3(-18, 0, -18.8) },
		{ name = "Armour", size = V3(6, 16, 5), at = V3(-9.6, 0, -18.8) },
		{ name = "ShieldRack", size = V3(13, 12, 3), at = V3(14.4, 0, -19.8) },
		{ name = "Coffer", size = V3(9, 6, 6), at = V3(15.6, 0, 17.4), turn = 180 },
		{ name = "CandleTree", size = V3(4, 13, 4), at = V3(-18, 0, 18) },
		{ name = "Rug", size = V3(16, 0.24, 16), at = V3(0, 0, 0) },
	},
	Music = {
		{ name = "Harpsichord", size = V3(14, 9, 9), at = V3(14.2, 0, -15.6) },
		{ name = "Statue", size = V3(6, 13, 6), at = V3(-17.4, 0, -17.6) },
		{ name = "CandleTree", size = V3(4, 13, 4), at = V3(-9, 0, -19) },
		{ name = "Sofa", size = V3(14, 6, 6), at = V3(14, 0, 17), turn = 180 },
		{ name = "TallClock", size = V3(5, 18, 4), at = V3(-17.6, 0, 19.4), turn = 180 },
		{ name = "Rug", size = V3(20, 0.24, 15), at = V3(1, 0, 0) },
	},
	Throne = {
		{ name = "Throne", size = V3(10, 17, 8), at = V3(14, 0, -17) },
		{ name = "Armour", size = V3(6, 16, 5), at = V3(-18, 0, -18.8) },
		{ name = "Armour", size = V3(6, 16, 5), at = V3(-9.6, 0, -18.8) },
		{ name = "Coffer", size = V3(9, 6, 6), at = V3(15.6, 0, 17.4), turn = 180 },
		{ name = "CandleTree", size = V3(4, 13, 4), at = V3(19, 0, 8.4) },
		{ name = "Rug", size = V3(18, 0.24, 18), at = V3(0, 0, 0) },
	},
	Gallery = {
		{ name = "Statue", size = V3(6, 13, 6), at = V3(-17.4, 0, -17.6) },
		{ name = "Statue", size = V3(6, 13, 6), at = V3(17.4, 0, -17.6) },
		{ name = "Bookcase", size = V3(13, 18, 4), at = V3(14.4, 0, 19.4), turn = 180 },
		{ name = "CandleTree", size = V3(4, 13, 4), at = V3(-9, 0, 19) },
		{ name = "Armchair", size = V3(7, 7, 7), at = V3(-17, 0, 14.6), turn = 135 },
		{ name = "Rug", size = V3(18, 0.24, 13), at = V3(0, 0, 1) },
	},
	Vault = {
		{ name = "Cask", size = V3(12, 11, 9), at = V3(-14.6, 0, -17) },
		{ name = "Cask", size = V3(12, 11, 9), at = V3(14.6, 0, -17) },
		{ name = "Pillar", size = V3(4, WALL_H, 4), at = V3(11, 0, 11) },
		{ name = "CandleTree", size = V3(4, 13, 4), at = V3(18.6, 0, 18.6) },
		{ name = "Coffer", size = V3(9, 6, 6), at = V3(-15.6, 0, 17.4), turn = 180 },
	},
	AtticToys = {
		{ name = "RockingHorse", size = V3(5, 11, 12), at = V3(15, 0, -13.6), turn = -20 },
		{ name = "TravelTrunk", size = V3(9, 8, 6), at = V3(-15, 0, -18) },
		{ name = "HatBoxes", size = V3(7, 9, 7), at = V3(-17.4, 0, 9.6) },
		{ name = "Tent", size = V3(8, 9, 8), at = V3(15, 0, 15) },
		{ name = "BigBlocks", size = V3(8, 7, 7), at = V3(-14.4, 0, 17.4) },
		{ name = "Rug", size = V3(18, 0.24, 18), at = V3(0, 0, 0) },
	},
	AtticSewing = {
		{ name = "SewingTable", size = V3(12, 7, 6), at = V3(14, 0, -18) },
		{ name = "DressForm", size = V3(6, 13, 6), at = V3(-17.4, 0, -17.6) },
		{ name = "HatBoxes", size = V3(7, 9, 7), at = V3(-9.8, 0, -18) },
		{ name = "OldRadio", size = V3(8, 9, 5), at = V3(15.6, 0, 18.4), turn = 180 },
		{ name = "TravelTrunk", size = V3(9, 8, 6), at = V3(-15.6, 0, 17.4), turn = 180 },
		{ name = "Rug", size = V3(18, 0.24, 13), at = V3(0, 0, 1) },
	},
	AtticStars = {
		{ name = "Telescope", size = V3(8, 13, 8), at = V3(15.6, 0, -15), turn = 35 },
		{ name = "BookPile", size = V3(6, 8, 6), at = V3(-17, 0, -17.6) },
		{ name = "OldRadio", size = V3(8, 9, 5), at = V3(-9.8, 0, -18.8) },
		{ name = "Birdcage", size = V3(6, 13, 6), at = V3(-17.4, 0, 17.4) },
		{ name = "Armchair", size = V3(7, 7, 7), at = V3(16, 0, 15.6), turn = 225 },
		{ name = "Rug", size = V3(20, 0.24, 15), at = V3(1, 0, 0) },
	},
	AtticMusic = {
		{ name = "DressForm", size = V3(6, 13, 6), at = V3(17.6, 0, -17.6) },
		{ name = "Birdcage", size = V3(6, 13, 6), at = V3(9.6, 0, -18) },
		{ name = "TravelTrunk", size = V3(9, 8, 6), at = V3(-15.5, 0, -18) },
		{ name = "RockingHorse", size = V3(5, 11, 12), at = V3(15.4, 0, 14), turn = 200 },
	},
}

local function furniture(folder: Instance, theme: string, center: Vector3, keepCorner: boolean): { Region3 }
	local taken: { Region3 } = {}
	for _, piece in FURNITURE[theme] or {} do
		if keepCorner and piece.at.X < 0 and piece.at.Z > 0 then
			continue
		end
		local rug = piece.name == "Rug"
		local turn = piece.turn or 0
		local at = CFrame.new(center + piece.at + V3(0, piece.size.Y / 2 + 0.2, 0))
			* CFrame.Angles(0, math.rad(turn), 0)
		part({
			Name = piece.name,
			Size = piece.size,
			CFrame = at,
			Color = Color3.fromRGB(120, 80, 60),
			CanCollide = not rug,
		}, folder)
		if piece.name == "Table" then
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					part({
						Name = "TableLeg",
						Size = V3(0.8, 6.4, 0.8),
						Position = center + piece.at + V3(x * 5.2, -3, z * 3.7),
						Color = Color3.fromRGB(120, 80, 60),
					}, folder)
				end
			end
		end
		if not rug then
			local side = math.abs(math.sin(math.rad(turn)))
			local w = piece.size.X * (1 - side) + piece.size.Z * side
			local d = piece.size.Z * (1 - side) + piece.size.X * side
			local half = V3(w / 2 + 1.7, 20, d / 2 + 1.7)
			table.insert(taken, Region3.new(piece.at - half, piece.at + half))
		end
	end
	return taken
end

local function isFree(taken: { Region3 }, p: Vector3): boolean
	for _, r in taken do
		local d = p - r.CFrame.Position
		if math.abs(d.X) < r.Size.X / 2 and math.abs(d.Z) < r.Size.Z / 2 then
			return false
		end
	end
	return true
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
	ceiling:SetAttribute("Map", id)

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
			local roomFloor = part({
				Name = "RoomFloor",
				Size = Vector3.new(ROOM - 1, 0.2, ROOM - 1),
				Position = center + Vector3.new(0, 0.1, 0),
				Color = t.floor,
				Material = if theme == "Cellar" or theme == "Garage"
					then Enum.Material.Concrete
					else Enum.Material.WoodPlanks,
			}, geo)
			roomFloor:SetAttribute("Theme", theme)
			roomFloor:SetAttribute("Night", night)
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
			light.Brightness = if night then 1.3 else 1.7
			light.Color = if night then Color3.fromRGB(196, 176, 255) else Color3.fromRGB(255, 208, 140)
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
			local isMiddle = c == math.floor(cols / 2) and r == math.floor(rows / 2)
			local taken = furniture(geo, theme, center, isMiddle)
			if isMiddle then
				table.insert(taken, Region3.new(Vector3.new(-19.5, -20, 4.5), Vector3.new(-4.5, 20, 19.5)))
			end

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
					if not nearDoor and not middle and isFree(taken, p) then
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
			local keyCell = if #cells > 0 then cells[rng:NextInteger(1, #cells)] else Vector3.new(6, 0, 6)
			table.insert(data.keySpots, center + keyCell)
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
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 210, 90)
	glow.Range = 14
	glow.Parent = lid

	-- The Collector steps out on the rug, with room for his own camera behind him.
	data.hunterSpawn = data.rooms[1].center + Vector3.new(0, 3, -7)
	return data
end

-- The hall of Willow House, at toy scale: a clock like a tower, a staircase like a mountain.
local function buildHub()
	local root = World.root :: Folder
	local hub = Instance.new("Model")
	hub.Name = "Hub"
	hub.Parent = root
	local brown = Color3.fromRGB(110, 72, 60)
	local function block(name: string, size: Vector3, at: Vector3, turn: number?): Part
		return part({
			Name = name,
			Size = size,
			CFrame = CFrame.new(at) * CFrame.Angles(0, math.rad(turn or 0), 0),
			Color = brown,
		}, hub)
	end
	block("HallFloor", V3(152, 1, 152), V3(0, -0.5, 10))
	block("HallBack", V3(152, 66, 2), V3(0, 33, 86))
	block("HallFront", V3(152, 66, 2), V3(0, 33, -66))
	block("HallLeft", V3(2, 66, 152), V3(-76, 33, 10))
	block("HallRight", V3(2, 66, 152), V3(76, 33, 10))
	block("HallCeiling", V3(154, 2, 154), V3(0, 67, 10))
	block("HallClock", V3(22, 50, 14), V3(0, 25, 74))
	for i = 1, 11 do
		block("HallStep", V3(26, i * 3.4, 6), V3(62, i * 1.7, 14 + i * 6))
	end
	block("HallHorse", V3(9, 13, 20), V3(-46, 6.5, 26), 28)
	block("HallTrunk", V3(16, 9, 10), V3(-62, 4.5, 60), 12)

	-- Practice objects: the very first click in the game is a morph.
	local kinds = {
		"Teapot",
		"Globe",
		"Chair",
		"Plant",
		"Lamp",
		"Ball",
		"Teddy",
		"Pumpkin",
		"Drum",
		"Kettle",
		"Blocks",
		"Clock",
	}
	for i, kind in kinds do
		local a = (i - 1) / #kinds * math.pi * 2
		local pos = Vector3.new(math.sin(a) * 13, 0, -4 + math.cos(a) * 13)
		local m = PropCatalog.build(kind, CFrame.lookAt(pos, Vector3.new(0, 0, -4)), hub)
		m:SetAttribute("Disguisable", true)
		m:SetAttribute("Hub", true)
		table.insert(World.hubObjects, m)
	end

	-- The Collector waits under a glass cake dome while everyone hides.
	local pen = Instance.new("Model")
	pen.Name = "HunterPen"
	pen.Parent = hub
	local c = World.hunterPen - Vector3.new(0, 3, 0)
	for _, off in { V3(7, 0, 0), V3(-7, 0, 0), V3(0, 0, 7), V3(0, 0, -7) } do
		part({
			Name = "Glass",
			Size = if off.X ~= 0 then V3(0.6, 14, 14.6) else V3(14.6, 14, 0.6),
			Position = c + off + V3(0, 7, 0),
			Transparency = 1,
		}, pen)
	end
	part({ Name = "PenRoof", Size = V3(14.6, 0.6, 14.6), Position = c + V3(0, 14.3, 0), Transparency = 1 }, pen)
	part(
		{ Name = "PenBase", Size = V3(1, 1, 1), Position = c + V3(0, 0.5, 0), Transparency = 1, CanCollide = false },
		pen
	)

	-- Five places to visit. Walking up to one opens its page in the pop-up book.
	for _, s in
		{
			{ page = "Album", at = V3(17, 3.5, 17), turn = -156 },
			{ page = "Tricks", at = V3(-34, 3.5, 4), turn = 70 },
			{ page = "Dress up", at = V3(-34, 3.5, -22), turn = 100 },
			{ page = "Cart", at = V3(34, 3.5, 4), turn = -70 },
			{ page = "Trade", at = V3(34, 3.5, -22), turn = -100 },
		}
	do
		local stall = block("HallStall", V3(12, 7, 6), s.at, s.turn)
		stall:SetAttribute("Page", s.page)
	end
	World.trophyAnchor =
		part({ Name = "TrophyAnchor", Size = V3(10, 0.4, 4), Position = V3(-60, 9.2, 58), Transparency = 1 }, hub)
	World.featuredPedestal = block("FeaturedPedestal", V3(6, 3, 6), V3(0, 1.5, 24))
end

-- The client paints the light. The server only says which mood the house is in.
function World.setLighting(mode: "day" | "dusk" | "night" | "dark")
	Lighting:SetAttribute("Mood", mode)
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

-- A frozen toy settles just in front of the wallpaper instead of halfway through it.
-- Doorways stay as they are.
function World.settle(map: MapData, pos: Vector3, half: number): Vector3
	local i = World.roomOf(map, pos)
	if i == nil then
		return pos
	end
	local room = map.rooms[i]
	local air = half + 0.6
	local x = math.clamp(pos.X, room.min.X + air, room.max.X - air)
	local z = math.clamp(pos.Z, room.min.Z + air, room.max.Z - air)
	if math.abs(pos.Z - room.center.Z) < DOOR / 2 then
		x = pos.X
	end
	if math.abs(pos.X - room.center.X) < DOOR / 2 then
		z = pos.Z
	end
	return Vector3.new(x, pos.Y, z)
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
	-- the first nodes are the room centres, in the order of the rooms
	local a, b = nearestNode(map, from), World.roomOf(map, to) or nearestNode(map, to)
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
	-- Already on the way from the first node to the second: going back to it would pin a walker who thinks often.
	local first, second = map.nodes[a], route[1]
	local onWay = false
	if second then
		local leg = (second - first) * Vector3.new(1, 0, 1)
		local rel = (from - first) * Vector3.new(1, 0, 1)
		local t = math.clamp(rel:Dot(leg) / math.max(leg:Dot(leg), 0.01), 0, 1)
		onWay = (rel - leg * t).Magnitude < 3
	end
	if not onWay then
		table.insert(route, 1, first)
	end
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

	Lighting.ClockTime = 8.2
	Lighting.Brightness = 1.6
	Lighting.Ambient = Color3.fromRGB(70, 56, 104)
	Lighting.OutdoorAmbient = Color3.fromRGB(70, 56, 104)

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
		{ "Armoury", "Gallery", "Music", "Vault", "Throne", "Vault", "Music", "Gallery", "Armoury" },
		true,
		23
	)
	World.maps.Tiny = buildMap(
		"Tiny",
		"Attic Nook",
		Vector3.new(-250, 0, 120),
		2,
		2,
		{ "AtticToys", "AtticSewing", "AtticStars", "AtticMusic" },
		false,
		31
	)
	World.setLighting("dusk")
end

return World
