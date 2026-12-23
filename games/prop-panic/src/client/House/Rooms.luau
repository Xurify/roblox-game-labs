--!strict
--!optimize 2
-- Rooms: dresses every playable room. Papered walls, panelling, arched doors, moonlit windows,
-- lanterns, rugs and furniture, all laid over the server's plain collision parts.
local CollectionService = game:GetService("CollectionService")

local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local Alive = require(script.Parent.Alive)
local ClearView = require(script.Parent.ClearView)
local Furniture = require(script.Parent.Furniture)
local Hall = require(script.Parent.Hall)
local Lamps = require(script.Parent.Lamps)
local Patterns = require(script.Parent.Patterns)
local Shapes = require(script.Parent.HallShapes)
local Sound = require(script.Parent.Parent.Sound)
local Props = require(script.Parent.Props)

local Rooms = {}

local RGB = Color3.fromRGB
local V3, V2 = Vector3.new, Vector2.new
local CF, ANG = CFrame.new, CFrame.Angles
local FACE = Enum.Material.SmoothPlastic

local folder = Instance.new("Folder")
folder.Name = "RoomDressing"

type Paper = {
	wall: Color3,
	trim: Color3,
	tile: number,
	floor: string,
	floorTile: number,
	paper: string?, -- the wallpaper, when it is not named after the room
	house: string?, -- "Manor" and "Attic" rooms bring their own windows, lamps and beams
}
local PAPER: { [string]: Paper } = {
	Living = { wall = RGB(120, 176, 158), trim = RGB(246, 236, 226), tile = 9, floor = "LivingFloor", floorTile = 16 },
	Kitchen = { wall = RGB(236, 200, 140), trim = RGB(236, 246, 240), tile = 9, floor = "KitchenFloor", floorTile = 12 },
	Nursery = { wall = RGB(140, 160, 220), trim = RGB(255, 236, 240), tile = 9, floor = "NurseryFloor", floorTile = 16 },
	Study = { wall = RGB(150, 84, 104), trim = RGB(190, 136, 110), tile = 9, floor = "StudyFloor", floorTile = 14 },
	Garage = { wall = RGB(130, 126, 160), trim = RGB(196, 170, 150), tile = 10, floor = "GarageFloor", floorTile = 16 },
	Cellar = { wall = RGB(98, 90, 136), trim = RGB(140, 116, 130), tile = 10, floor = "CellarFloor", floorTile = 14 },
	Armoury = {
		wall = RGB(56, 70, 134),
		trim = RGB(150, 158, 206),
		tile = 11,
		floor = "Marble",
		floorTile = 14,
		paper = "Midnight",
		house = "Manor",
	},
	Throne = {
		wall = RGB(56, 70, 134),
		trim = RGB(150, 158, 206),
		tile = 11,
		floor = "Marble",
		floorTile = 14,
		paper = "Midnight",
		house = "Manor",
	},
	Music = {
		wall = RGB(42, 108, 104),
		trim = RGB(116, 78, 96),
		tile = 11,
		floor = "Parquet",
		floorTile = 14,
		paper = "Crowns",
		house = "Manor",
	},
	Gallery = {
		wall = RGB(42, 108, 104),
		trim = RGB(116, 78, 96),
		tile = 11,
		floor = "Parquet",
		floorTile = 14,
		paper = "Crowns",
		house = "Manor",
	},
	Vault = {
		wall = RGB(100, 112, 164),
		trim = RGB(110, 116, 168),
		tile = 14,
		floor = "CellarFloor",
		floorTile = 14,
		paper = "Vault",
		house = "Manor",
	},
	AtticToys = {
		wall = RGB(196, 172, 160),
		trim = RGB(104, 142, 146),
		tile = 12,
		floor = "DustBoards",
		floorTile = 20,
		paper = "Boards",
		house = "Attic",
	},
	AtticStars = {
		wall = RGB(196, 172, 160),
		trim = RGB(104, 142, 146),
		tile = 12,
		floor = "DustBoards",
		floorTile = 20,
		paper = "Boards",
		house = "Attic",
	},
	AtticSewing = {
		wall = RGB(228, 212, 196),
		trim = RGB(112, 148, 146),
		tile = 10,
		floor = "DustBoards",
		floorTile = 20,
		paper = "Faded",
		house = "Attic",
	},
	AtticMusic = {
		wall = RGB(228, 212, 196),
		trim = RGB(112, 148, 146),
		tile = 10,
		floor = "DustBoards",
		floorTile = 20,
		paper = "Faded",
		house = "Attic",
	},
}

-- the title keeps the camera until the house has its walls, so nobody sees bare blocks
local working = 0
local begun = false
function Rooms.built(): boolean
	return begun and working == 0
end

local function dress(tag: string, fn: (inst: Instance, keep: Dress.Keep) -> ())
	Dress.on(tag, function(inst, keep)
		working += 1
		local ok, err = pcall(fn, inst, keep)
		working -= 1
		if not ok then
			warn("[Prop Panic] room " .. tag .. ": " .. tostring(err))
		end
	end)
end

local shapes: { [string]: MeshPart } = {}
local pending: { [string]: boolean } = {}
local function cached(key: string, make: () -> MeshPart?): MeshPart?
	while pending[key] do
		task.wait()
	end
	if shapes[key] then
		return shapes[key]
	end
	pending[key] = true
	Mesh.turn()
	local ok, part = pcall(make)
	pending[key] = nil
	if ok and part then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		shapes[key] = part
		return part
	elseif not ok then
		warn("[Prop Panic] room shape " .. key .. ": " .. tostring(part))
	end
	return nil
end

local function star(n: number, a: number, b: number): { Vector2 }
	return Props.star(n, a, b)
end

local function doorFrame(): MeshPart?
	return cached("door", function()
		-- origin: floor, middle of the opening, wall along X
		local b = Mesh.new()
		local wood, light = Color3.new(1, 1, 1), RGB(255, 214, 128)
		for _, s in { -1, 1 } do
			b:box(V3(1.5, 14.4, 2), 0.3, CF(s * 4.9, 7.2, 0), wood)
			b:box(V3(2.1, 1.8, 2.5), 0.3, CF(s * 4.9, 0.9, 0), wood)
			b:box(V3(2.1, 0.9, 2.5), 0.3, CF(s * 4.9, 13.6, 0), wood)
			b:extrude(
				{ V2(0, 0), V2(3.4, 0), V2(1.4, -0.8), V2(0.5, -2), V2(0, -3.8) },
				1.2,
				0.12,
				CF(-s * 4.2, 14.4, 0) * ANG(0, if s > 0 then 0 else math.pi, 0),
				wood
			)
		end
		b:box(V3(12, 1.6, 2.4), 0.35, CF(0, 14.8, 0), wood)
		b:box(V3(12.8, 0.6, 2.9), 0.25, CF(0, 15.8, 0), wood)
		for _, z in { -1, 1 } do
			b:extrude(
				star(5, 1.1, 0.5),
				0.4,
				0.12,
				CF(0, 14.9, z * 1.3) * ANG(0, if z > 0 then 0 else math.pi, 0),
				light
			)
		end
		b:shade({ low = 0.8, high = 1.03, under = 0.25, grain = 0.03, tint = RGB(70, 42, 106) })
		return b:build({ smooth = 40, material = FACE, name = "DoorFrame" })
	end)
end

local function windowShape(): MeshPart?
	return cached("window", function()
		-- origin: middle of the pane, front +Z
		local b = Mesh.new()
		local white, coral = RGB(246, 236, 240), RGB(232, 116, 106)
		for _, s in { -1, 1 } do
			b:box(V3(0.8, 11, 0.9), 0.2, CF(s * 5.1, 0, 0.3), white)
			b:box(V3(11, 0.8, 0.9), 0.2, CF(0, s * 5.3, 0.3), white)
			-- tied-back curtains
			local rings = {}
			for i = 0, 12 do
				local k = i / 12
				local wide = 3.6 * (1 - 0.66 * math.exp(-((k - 0.62) / 0.16) ^ 2))
				local ring = {}
				for j = 0, 9 do
					local x = j / 9 * wide
					ring[j + 1] = V3(s * (6.4 - x), 6 - k * 12.4, 0.9 + math.sin(j * 2.3 + k) * 0.24)
				end
				for j = 9, 0, -1 do
					local x = j / 9 * wide
					table.insert(ring, V3(s * (6.4 - x), 6 - k * 12.4, 0.5))
				end
				rings[i + 1] = ring
			end
			b:loft(rings, coral, false, false)
			b:blob(V3(1.9, 0.9, 1), 1, CF(s * 5.7, -1.7, 0.9), RGB(255, 214, 128))
			b:blob(V3(1.4, 1.4, 1.4), 2, CF(s * 7.4, 6.5, 0.9), RGB(234, 178, 88))
		end
		b:box(V3(0.5, 10.4, 0.6), 0.14, CF(0, 0, 0.3), white)
		b:box(V3(10, 0.5, 0.6), 0.14, CF(0, 0.6, 0.3), white)
		b:box(V3(12.6, 0.8, 1.8), 0.25, CF(0, -5.9, 0.6), white)
		b:tube({ V3(-7.4, 6.5, 0.9), V3(7.4, 6.5, 0.9) }, 0.26, 8, RGB(234, 178, 88))
		b:shade({ low = 0.8, high = 1.02, under = 0.2, grain = 0.03, tint = RGB(70, 42, 106) })
		return b:build({ smooth = 60, material = FACE, name = "Window" })
	end)
end

local function cage(): MeshPart?
	return cached("cage", function()
		-- the Toy Box: a brass birdcage on a striped drum. Origin on the floor.
		local b = Mesh.new()
		local brass, coral, cream = RGB(238, 184, 96), RGB(240, 116, 100), RGB(255, 240, 216)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				b:tube({ V3(x * 5, 0, z * 5), V3(x * 5, 9, z * 5) }, 0.4, 8, brass)
				b:blob(V3(1.4, 1.4, 1.4), 2, CF(x * 5, 10, z * 5), RGB(255, 214, 128))
			end
		end
		for i = -3, 3 do
			for _, s in { -1, 1 } do
				b:tube({ V3(i * 1.35, 0.6, s * 5), V3(i * 1.35, 9, s * 5) }, 0.17, 6, brass)
				b:tube({ V3(s * 5, 0.6, i * 1.35), V3(s * 5, 9, i * 1.35) }, 0.17, 6, brass)
			end
		end
		for _, y in { 0.4, 8.9 } do
			for _, s in { -1, 1 } do
				b:box(V3(11, 0.9, 0.9), 0.25, CF(0, y, s * 5), if y < 1 then coral else brass)
				b:box(V3(0.9, 0.9, 11), 0.25, CF(s * 5, y, 0), if y < 1 then coral else brass)
			end
		end
		local colors = {}
		local profile = { V2(7.6, 9.2), V2(7.7, 9.7), V2(6, 11), V2(3.4, 12.2), V2(0.6, 13.4), V2(0, 13.5) }
		for i = 1, #profile do
			colors[i] = if i % 2 == 0 then coral else cream
		end
		b:lathe(profile, 24, nil, colors)
		b:blob(V3(1.8, 1.8, 1.8), 2, CF(0, 14, 0), RGB(255, 214, 128))
		b:shade({ low = 0.75, high = 1.05, under = 0.25, grain = 0.02, tint = RGB(70, 42, 106) })
		return b:build({ smooth = 40, material = FACE, name = "ToyCage" })
	end)
end

type Floor = { theme: string, night: boolean, at: Vector3 }
local floors: { Floor } = {}

local function themeAt(p: Vector3): Floor?
	for _, f in floors do
		if math.abs(p.X - f.at.X) < 22.5 and math.abs(p.Z - f.at.Z) < 22.5 then
			return f
		end
	end
	return nil
end

local function place(
	template: MeshPart?,
	cf: CFrame,
	keep: Dress.Keep,
	scale: number?,
	tint: Color3?,
	shadow: boolean?
): MeshPart?
	if not template then
		return nil
	end
	local m = Mesh.place(template, cf, folder, scale)
	if tint then
		m.Color = tint
	end
	if shadow == true then
		keep(Lamps.shadowPart(m, cf.Position))
	else
		m.CastShadow = false
	end
	keep(m)
	return m
end

local function sides(wall: Part): { { face: Enum.NormalId, floor: Floor, cf: CFrame } }
	local out = {}
	for _, s in { -1, 1 } do
		-- the room side of this face; +Z of the returned frame points into the room, origin at the wall's foot
		local cf = wall.CFrame * CF(0, -wall.Size.Y / 2, s * 0.5) * ANG(0, if s > 0 then 0 else math.pi, 0)
		local f = themeAt((cf * CF(0, 0, 4)).Position)
		if f then
			table.insert(out, { face = if s > 0 then Enum.NormalId.Back else Enum.NormalId.Front, floor = f, cf = cf })
		end
	end
	return out
end

local function furnitureTags()
	for _, name in
		{
			"Bed",
			"ToyShelf",
			"BigBlocks",
			"Tent",
			"Counter",
			"Stove",
			"Fridge",
			"Table",
			"Dresser",
			"Fireplace",
			"Sofa",
			"Armchair",
			"Gramophone",
			"TallClock",
			"Bookcase",
			"Desk",
			"BookPile",
			"Workbench",
			"ToolShelf",
			"Trunk",
			"Rocket",
			"Boiler",
			"Pillar",
			"Sacks",
			"Armour",
			"ShieldRack",
			"Coffer",
			"CandleTree",
			"Harpsichord",
			"Statue",
			"Throne",
			"Cask",
			"RockingHorse",
			"TravelTrunk",
			"HatBoxes",
			"SewingTable",
			"DressForm",
			"OldRadio",
			"Telescope",
			"Birdcage",
		}
	do
		dress("PP_" .. name, function(inst, keep)
			local p = inst :: Part
			local template = Furniture.get(name, p.Size)
			if not template then
				return
			end
			Dress.hide(p)
			local base = p.CFrame * CF(0, -p.Size.Y / 2, 0)
			local made = place(template, base, keep, 1, nil, true)
			if made then
				keep(ClearView.add(made))
			end
			-- things that glow
			local spot: Vector3?, color, range, power = nil, RGB(255, 150, 70), 16, 0.7
			if name == "Stove" then
				spot = (base * CF(0, 3, p.Size.Z / 2 + 1.6)).Position
			elseif name == "Fireplace" then
				spot = (base * CF(0, 3.4, p.Size.Z / 2 + 1.8)).Position
				range, power = 24, 0.95
			elseif name == "Boiler" then
				spot = (base * CF(0, 3.6, p.Size.Z / 2 + 1.6)).Position
			elseif name == "CandleTree" then
				spot, color, range, power = (base * CF(0, 12.4, 0)).Position, RGB(255, 174, 98), 34, 1.75
				local flames = place(Furniture.get("TreeFlames", V3(1, 1, 1)), base, keep, 1, RGB(255, 208, 128))
				if flames then
					flames.Material = Enum.Material.Neon
				end
			elseif name == "OldRadio" then
				spot, color, range, power = (base * CF(0, 3, p.Size.Z / 2 + 1.4)).Position, RGB(255, 206, 120), 11, 0.8
			end
			if name == "TallClock" then
				keep(Sound.clock(p.Position))
			end
			if spot then
				local at = spot :: Vector3
				local holder = keep(Hall.plain(V3(0.2, 0.2, 0.2), CF(at), color, { Transparency = 1 })) :: Part
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = color, range, power
				l.Parent = holder
				keep(Lamps.add(l, at, false, if name == "OldRadio" then 0.05 else 0.35))
				local fire = name == "Fireplace" or name == "Boiler"
				if fire or name == "Stove" then
					keep(Sound.fire(holder))
				end
				if fire then
					local e = Instance.new("ParticleEmitter")
					e.Texture = "rbxasset://textures/particles/fire_main.dds"
					e.Rate = 9
					e.Lifetime = NumberRange.new(0.6, 1.1)
					e.Speed = NumberRange.new(2, 3.4)
					e.EmissionDirection = Enum.NormalId.Top
					e.Size = NumberSequence.new(1.9, 0.3)
					e.Color = ColorSequence.new(RGB(255, 200, 110), RGB(255, 100, 70))
					e.LightEmission = 0.9
					e.Transparency = NumberSequence.new(0.35, 1)
					holder.CFrame = base * CF(0, 1.7, p.Size.Z / 2 - 0.9)
					holder.Size = V3(3, 0.2, 0.6)
					e.Parent = holder
				end
			end
		end)
	end
	dress("PP_TableLeg", Dress.hide)
	dress("PP_Rug", function(inst)
		local p = inst :: Part
		p.CastShadow = false
		p.Color = RGB(200, 110, 116)
		-- wool, not plastic: the ceiling lamp must not leave a white hot spot on it
		p.Material = Enum.Material.Fabric
		local floor = themeAt(p.Position)
		local house = floor and PAPER[floor.theme] and PAPER[floor.theme].house
		local tint = if house == "Manor" then RGB(150, 170, 255) else nil
		Patterns.cover(p, Enum.NormalId.Top, if house == "Attic" then "RugTeal" else "Rug", p.Size.X, tint)
	end)
	dress("PP_Bars", Dress.hide)
	dress("PP_Lid", function(inst, keep)
		local p = inst :: Part
		Dress.hide(p)
		local bars = place(cage(), CF(p.Position - V3(0, 9.4, 0)), keep, 1, nil, true)
		if bars then
			keep(ClearView.cage(bars))
		end
	end)
end

function Rooms.start()
	folder.Parent = workspace
	local waited = 0
	while #CollectionService:GetTagged("PP_RoomFloor") < 22 and waited < 8 do
		waited += task.wait(0.1)
	end
	dress("PP_RoomFloor", function(inst)
		local p = inst :: Part
		p.CastShadow = false
		local theme = tostring(p:GetAttribute("Theme"))
		table.insert(floors, { theme = theme, night = p:GetAttribute("Night") == true, at = p.Position })
		local look = PAPER[theme] or PAPER.Living
		p.Material = FACE
		p.Color = look.wall
		Patterns.cover(p, Enum.NormalId.Top, look.floor, look.floorTile)
	end)
	dress("PP_Floor", function(inst)
		local p = inst :: Part
		p.CastShadow = false
		p.Color = RGB(120, 78, 72)
		p.Material = FACE
	end)
	task.wait()
	dress("PP_Wall", function(inst, keep)
		local p = inst :: Part
		p.Material = FACE
		keep(Lamps.shadowPart(p, p.Position))
		local len = p.Size.X
		-- everything on this wall, so that the whole wall can step aside for the lens
		local on: { Instance } = {}
		local function hang(d: Instance?)
			if d then
				table.insert(on, d)
			end
		end
		for _, side in sides(p) do
			local look = PAPER[side.floor.theme] or PAPER.Living
			p.Color = look.wall
			hang(Patterns.cover(p, side.face, look.paper or side.floor.theme, look.tile))
			local key = string.format("%.1f", len)
			hang(place(
				cached("strip" .. key, function()
					return Shapes.wainscot(len, 5.4)
				end),
				side.cf,
				keep,
				1,
				look.trim
			))
			hang(place(
				cached("crown" .. key, function()
					return Shapes.crown(len, 1)
				end),
				side.cf * CF(0, 24, 0),
				keep,
				1,
				look.trim
			))
			-- outer walls get a window onto the night
			if len > 40 and themeAt((side.cf * CF(0, 0, -5)).Position) == nil then
				local mid = side.cf * CF(0, 13.6, 0.1)
				local attic = look.house == "Attic"
				local own = if look.house == "Manor" then "GothicWindow" elseif attic then "RoundWindow" else nil
				hang(place(if own then Furniture.get(own, V3(1, 1, 1)) else windowShape(), mid, keep))
				local pane = keep(
					Hall.plain(
						if attic then V3(9.2, 9.2, 0.2) else V3(10, 10.6, 0.2),
						mid,
						RGB(120, 110, 200),
						{ Material = Enum.Material.SmoothPlastic }
					)
				) :: Part
				hang(pane)
				hang(
					Patterns.cover(
						pane,
						Enum.NormalId.Back,
						if attic then "DuskPane" else "NightPane",
						if attic then 9.2 else 11
					)
				)
				local at = (mid * CF(0, 0, 3)).Position
				local lamp = keep(
					Hall.plain(
						V3(0.2, 0.2, 0.2),
						CF(at, at + mid.LookVector * -1 - V3(0, 0.9, 0)),
						RGB(255, 255, 255),
						{ Transparency = 1 }
					)
				) :: Part
				local l = Instance.new("SpotLight")
				l.Angle, l.Range, l.Brightness, l.Color = 74, 30, 1.5, RGB(168, 156, 255)
				if attic then
					l.Color = RGB(255, 206, 158)
				elseif own then
					l.Brightness, l.Color = 2, RGB(140, 170, 255)
				end
				l.Parent = lamp
				keep(Lamps.add(l, at, false))
			end
		end
		keep(ClearView.wall(p, on))
	end)
	dress("PP_Lintel", function(inst, keep)
		local p = inst :: Part
		p.Material = FACE
		keep(Lamps.shadowPart(p, p.Position))
		local trim = PAPER.Living.trim
		for _, side in sides(p) do
			local look = PAPER[side.floor.theme] or PAPER.Living
			p.Color = look.wall
			trim = look.trim
			Patterns.cover(p, side.face, look.paper or side.floor.theme, look.tile)
			place(
				cached("crown10", function()
					return Shapes.crown(10, 1)
				end),
				side.cf * CF(0, p.Size.Y, 0),
				keep,
				1,
				look.trim
			)
		end
		local frame = place(doorFrame(), p.CFrame * CF(0, -p.Size.Y / 2 - 15, 0), keep, 1, trim)
		if frame then
			keep(ClearView.add(frame, 2.4))
		end
		-- a night light over every doorway, so the way on is never a black hole
		local at = p.Position - V3(0, p.Size.Y / 2 + 2.4, 0)
		local holder = keep(Hall.plain(V3(0.2, 0.2, 0.2), CF(at), RGB(255, 255, 255), { Transparency = 1 })) :: Part
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = RGB(255, 190, 120), 26, 0.62
		l.Parent = holder
		keep(Lamps.add(l, at, false, 0.06))
	end)
	dress("PP_Ceiling", function(inst)
		local p = inst :: Part
		p.Material = FACE
		p.Color = RGB(150, 136, 196)
		p.CastShadow = false
		local map = p:GetAttribute("Map")
		if map == "Tiny" then
			Patterns.cover(p, Enum.NormalId.Bottom, "Boards", 16, RGB(176, 160, 176))
		else
			Patterns.cover(p, Enum.NormalId.Bottom, "Ceiling", 14, if map == "Manor" then RGB(150, 176, 255) else nil)
		end
	end)
	dress("PP_CeilingLamp", function(inst, keep)
		local p = inst :: Part
		Dress.hide(p)
		local source = p:WaitForChild("PointLight", 5) :: PointLight?
		local top = p.Position + V3(0, 0.3, 0)
		local night = themeAt(p.Position)
		local look = night and PAPER[night.theme]
		local house = look and look.house
		local shade, bulb: MeshPart?, drop, big = nil, nil, 4.2, 1.2
		if house == "Manor" then
			shade = place(Furniture.get("Chandelier", V3(1, 1, 1)), CF(top), keep, 1.25)
			bulb, drop, big = place(Furniture.get("Flames", V3(1, 1, 1)), CF(top), keep, 1.25), 0, 1.25
		elseif house == "Attic" then
			shade = place(Furniture.get("TinLamp", V3(1, 1, 1)), CF(top), keep, 1.25)
			bulb, drop, big = place(Shapes.get("bulb"), CF(top - V3(0, 7.6, 0)), keep, 1.2), 7.6, 1.2
			for _, z in { -11, 11 } do
				local beam = place(
					Furniture.get("Rafter", V3(1, 1, 1)),
					CF(p.Position.X, 0.2, p.Position.Z + z),
					keep,
					1,
					nil,
					true
				)
				if beam then
					keep(ClearView.add(beam))
				end
			end
		else
			shade = place(Shapes.get("lamp"), CF(top), keep, 1.25)
			bulb = place(Shapes.get("bulb"), CF(top - V3(0, 4.2, 0)), keep, 1.2)
		end
		if bulb then
			bulb.Material = Enum.Material.Neon
		end
		local at = top - V3(0, 6.6, 0)
		local holder = keep(Hall.plain(V3(0.2, 0.2, 0.2), CF(at), RGB(255, 255, 255), { Transparency = 1 })) :: Part
		local l = Instance.new("PointLight")
		l.Range = 38
		local isNight = night ~= nil and night.night
		l.Brightness = if isNight then 0.7 else 0.8
		l.Color = if isNight then RGB(255, 196, 140) else RGB(255, 206, 136)
		if house == "Attic" then -- dust in the lamplight
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Rate = 7
			e.Lifetime = NumberRange.new(6, 9)
			e.Speed = NumberRange.new(0.2, 0.7)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Size = NumberSequence.new(0.16)
			e.Color = ColorSequence.new(RGB(255, 226, 170))
			e.LightEmission = 0.7
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.3, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			})
			local air = keep(
				Hall.plain(V3(34, 14, 34), CF(p.Position - V3(0, 13, 0)), RGB(255, 255, 255), { Transparency = 1 })
			) :: Part
			e.Parent = air
		end
		l.Parent = holder
		if source then
			source.Brightness = 0
			source.Shadows = false
		end
		local function on(): boolean
			return source == nil or source.Enabled
		end
		keep(Lamps.add(l, at, true, 0.05, on))
		local hood, lit = shade, bulb
		if hood and lit then
			local hoodOff = (hood:GetAttribute("Offset") :: Vector3?) or Vector3.zero
			local litOff = (lit:GetAttribute("Offset") :: Vector3?) or Vector3.zero
			local hoodOffCF = CF(hoodOff * 1.25)
			local litOffCF = CF(litOff * big)
			local wasOn: boolean? = nil
			keep(Alive.add(at, 80, function(t)
				local hook = CF(top) * ANG(math.sin(t * 0.7 + top.X) * 0.035, 0, math.sin(t * 0.9 + top.Z) * 0.035)
				hood.CFrame = hook * hoodOffCF
				lit.CFrame = hook * CF(0, -drop, 0) * litOffCF
				local isOn = on()
				if isOn ~= wasOn then
					wasOn = isOn
					lit.Color = if isOn then RGB(255, 208, 128) else RGB(64, 50, 90)
					lit.Material = if isOn then Enum.Material.Neon else FACE
				end
			end))
		end
	end)
	furnitureTags()
	begun = true
	local t0 = os.clock()
	while working > 0 and os.clock() - t0 < 60 do
		task.wait(0.1)
	end
	folder:SetAttribute("BuiltIn", os.clock() - t0)
end

return Rooms
