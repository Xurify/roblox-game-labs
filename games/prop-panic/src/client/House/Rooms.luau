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

local PAPER: { [string]: { wall: Color3, trim: Color3, tile: number, floor: string, floorTile: number } } = {
	Living = { wall = RGB(120, 176, 158), trim = RGB(246, 236, 226), tile = 9, floor = "LivingFloor", floorTile = 16 },
	Kitchen = { wall = RGB(236, 200, 140), trim = RGB(236, 246, 240), tile = 9, floor = "KitchenFloor", floorTile = 12 },
	Nursery = { wall = RGB(140, 160, 220), trim = RGB(255, 236, 240), tile = 9, floor = "NurseryFloor", floorTile = 16 },
	Study = { wall = RGB(150, 84, 104), trim = RGB(190, 136, 110), tile = 9, floor = "StudyFloor", floorTile = 14 },
	Garage = { wall = RGB(130, 126, 160), trim = RGB(196, 170, 150), tile = 10, floor = "GarageFloor", floorTile = 16 },
	Cellar = { wall = RGB(98, 90, 136), trim = RGB(140, 116, 130), tile = 10, floor = "CellarFloor", floorTile = 14 },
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
	m.CastShadow = shadow == true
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
				keep(Lamps.add(l, at, false, 0.35))
				keep(Sound.fire(at))
				if name ~= "Stove" then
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
		p.Color = RGB(200, 110, 116)
		p.Material = FACE
		Patterns.cover(p, Enum.NormalId.Top, "Rug", p.Size.X)
	end)
	dress("PP_Bars", Dress.hide)
	dress("PP_Lid", function(inst, keep)
		local p = inst :: Part
		Dress.hide(p)
		place(cage(), CF(p.Position - V3(0, 9.4, 0)), keep, 1, nil, true)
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
		local theme = tostring(p:GetAttribute("Theme"))
		table.insert(floors, { theme = theme, night = p:GetAttribute("Night") == true, at = p.Position })
		local look = PAPER[theme] or PAPER.Living
		p.Material = FACE
		p.Color = look.wall
		Patterns.cover(p, Enum.NormalId.Top, look.floor, look.floorTile)
	end)
	dress("PP_Floor", function(inst)
		(inst :: Part).Color = RGB(120, 78, 72);
		(inst :: Part).Material = FACE
	end)
	task.wait()
	dress("PP_Wall", function(inst, keep)
		local p = inst :: Part
		p.Material = FACE
		local len = p.Size.X
		for _, side in sides(p) do
			local look = PAPER[side.floor.theme] or PAPER.Living
			p.Color = look.wall
			Patterns.cover(p, side.face, side.floor.theme, look.tile)
			local key = string.format("%.1f", len)
			place(
				cached("strip" .. key, function()
					return Shapes.wainscot(len, 5.4)
				end),
				side.cf,
				keep,
				1,
				look.trim
			)
			place(
				cached("crown" .. key, function()
					return Shapes.crown(len, 1)
				end),
				side.cf * CF(0, 24, 0),
				keep,
				1,
				look.trim
			)
			-- outer walls get a window onto the night
			if len > 40 and themeAt((side.cf * CF(0, 0, -5)).Position) == nil then
				local mid = side.cf * CF(0, 13.6, 0.1)
				place(windowShape(), mid, keep)
				local pane = keep(
					Hall.plain(V3(10, 10.6, 0.2), mid, RGB(120, 110, 200), { Material = Enum.Material.SmoothPlastic })
				) :: Part
				Patterns.cover(pane, Enum.NormalId.Back, "NightPane", 11)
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
				l.Parent = lamp
				keep(Lamps.add(l, at, false))
			end
		end
	end)
	dress("PP_Lintel", function(inst, keep)
		local p = inst :: Part
		p.Material = FACE
		local trim = PAPER.Living.trim
		for _, side in sides(p) do
			local look = PAPER[side.floor.theme] or PAPER.Living
			p.Color = look.wall
			trim = look.trim
			Patterns.cover(p, side.face, side.floor.theme, look.tile)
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
		place(doorFrame(), p.CFrame * CF(0, -p.Size.Y / 2 - 15, 0), keep, 1, trim)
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
		Patterns.cover(p, Enum.NormalId.Bottom, "Ceiling", 14)
	end)
	dress("PP_CeilingLamp", function(inst, keep)
		local p = inst :: Part
		Dress.hide(p)
		local source = p:WaitForChild("PointLight", 5) :: PointLight?
		local top = p.Position + V3(0, 0.3, 0)
		local night = themeAt(p.Position)
		local shade = place(Shapes.get("lamp"), CF(top), keep, 1.25)
		local bulb = place(Shapes.get("bulb"), CF(top - V3(0, 4.2, 0)), keep, 1.2)
		if bulb then
			bulb.Material = Enum.Material.Neon
		end
		local at = top - V3(0, 6.6, 0)
		local holder = keep(Hall.plain(V3(0.2, 0.2, 0.2), CF(at), RGB(255, 255, 255), { Transparency = 1 })) :: Part
		local l = Instance.new("PointLight")
		l.Range = 38
		local isNight = night ~= nil and night.night
		l.Brightness = if isNight then 0.7 else 0.8
		l.Color = if isNight then RGB(206, 180, 255) else RGB(255, 206, 136)
		l.Parent = holder
		if source then
			source.Brightness = 0
			source.Shadows = false
		end
		local function on(): boolean
			return source == nil or source.Enabled
		end
		keep(Lamps.add(l, at, true, 0.05, on))
		if shade and bulb then
			keep(Alive.add(at, 80, function(t)
				local hook = CF(top) * ANG(math.sin(t * 0.7 + top.X) * 0.035, 0, math.sin(t * 0.9 + top.Z) * 0.035)
				Hall.pose(shade, hook, 1.25)
				Hall.pose(bulb, hook * CF(0, -4.2, 0), 1.2)
				bulb.Color = if on() then RGB(255, 208, 128) else RGB(64, 50, 90)
				bulb.Material = if on() then Enum.Material.Neon else FACE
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
