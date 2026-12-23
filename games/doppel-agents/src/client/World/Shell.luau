--!strict
-- Walls, floors, ceilings, doors, stairs and rails: painted surfaces with real mouldings.
local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local P = require(script.Parent.Parent.Palette)
local Paints = require(script.Parent.Paints)
local Themes = require(script.Parent.Themes)

local Shell = {}

local C = Color3.fromRGB
local V3, CF = Vector3.new, CFrame.new
local DADO = 3.7 -- wainscot height

local root = Instance.new("Folder")
root.Name = "Scenery"
Shell.root = root

local meshes: { [string]: MeshPart } = {}

function Shell.deco(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = root
	return p
end
local deco = Shell.deco

function Shell.skin(
	part: BasePart,
	face: Enum.NormalId,
	image: Content?,
	size: number,
	tint: Color3?,
	ou: number?,
	ov: number?
): Texture?
	if not image then
		return nil
	end
	local t = Instance.new("Texture")
	t.ColorMapContent = image
	t.StudsPerTileU = size
	t.StudsPerTileV = size
	t.OffsetStudsU = ou or 0
	t.OffsetStudsV = ov or 0
	t.Face = face
	if tint then
		t.Color3 = tint
	end
	t.Parent = part
	return t
end

-- Whole picture on one face.
function Shell.picture(part: BasePart, face: Enum.NormalId, image: Content?)
	if image then
		local d = Instance.new("Decal")
		d.ColorMapContent = image
		d.Face = face
		d.Parent = part
	end
end

-- A moulding of the named profile, stretched to `length` along x.
local function mould(kind: string, length: number, cf: CFrame, color: Color3): MeshPart?
	local template = meshes[kind]
	if not template then
		return nil
	end
	local offset = (template:GetAttribute("Offset") :: Vector3?) or Vector3.zero
	local p = template:Clone()
	p.Size = V3(length, template.Size.Y, template.Size.Z)
	p.CFrame = cf * CF(0, offset.Y, offset.Z)
	p.Color = color
	p.Parent = root
	return p
end
Shell.mould = mould

local function profileMesh(points: { Vector2 }, name: string): MeshPart?
	-- Points run (depth toward the room, height). Builds a 1-stud length, flat shaded per facet.
	local b = Mesh.new()
	for i = 1, #points - 1 do
		local a, c = points[i], points[i + 1]
		local d = c - a
		local up = d.X
		-- Facets that look down are darker, those that look up lighter.
		local k = 0.86 + math.clamp(-up / math.max(d.Magnitude, 0.01), -1, 1) * 0.16
		local col = Color3.new(k, k, k)
		local v1 = b:vert(V3(-0.5, a.Y, -a.X), col)
		local v2 = b:vert(V3(0.5, a.Y, -a.X), col)
		local v3 = b:vert(V3(0.5, c.Y, -c.X), col)
		local v4 = b:vert(V3(-0.5, c.Y, -c.X), col)
		b:quad(v2, v1, v4, v3)
	end
	return b:build({ smooth = 20, name = name })
end

function Shell.prepare()
	local jobs: { [string]: () -> MeshPart? } = {
		cornice = function()
			return profileMesh({
				Vector2.new(0, -1.7),
				Vector2.new(0.25, -1.7),
				Vector2.new(0.3, -1.4),
				Vector2.new(0.22, -1.3),
				Vector2.new(0.35, -0.95),
				Vector2.new(0.7, -0.6),
				Vector2.new(0.95, -0.5),
				Vector2.new(0.95, -0.25),
				Vector2.new(1.2, -0.2),
				Vector2.new(1.2, 0),
			}, "cornice")
		end,
		chair = function()
			return profileMesh({
				Vector2.new(0, -0.3),
				Vector2.new(0.16, -0.26),
				Vector2.new(0.28, -0.05),
				Vector2.new(0.28, 0.1),
				Vector2.new(0.14, 0.2),
				Vector2.new(0, 0.2),
			}, "chair")
		end,
		skirting = function()
			return profileMesh({
				Vector2.new(0.24, 0),
				Vector2.new(0.24, 0.55),
				Vector2.new(0.16, 0.7),
				Vector2.new(0.1, 0.8),
				Vector2.new(0, 0.82),
			}, "skirting")
		end,
		baluster = function()
			local b = Mesh.new()
			b:lathe({
				Vector2.new(0, 0),
				Vector2.new(0.22, 0),
				Vector2.new(0.22, 0.12),
				Vector2.new(0.09, 0.25),
				Vector2.new(0.2, 0.8),
				Vector2.new(0.09, 1.5),
				Vector2.new(0.14, 1.62),
				Vector2.new(0.07, 1.75),
				Vector2.new(0.1, 2.6),
				Vector2.new(0.2, 2.75),
				Vector2.new(0, 2.75),
			}, 8, nil, Color3.new(1, 1, 1))
			b:shade({ low = 0.8, high = 1.1, grain = 0 })
			return b:build({ smooth = 50, material = Enum.Material.Metal })
		end,
		newel = function()
			local b = Mesh.new()
			b:box(V3(1.1, 3.5, 1.1), 0.12, CF(0, 1.75, 0), C(230, 214, 186))
			b:box(V3(1.4, 0.35, 1.4), 0.1, CF(0, 3.6, 0), P.brass)
			b:lathe({
				Vector2.new(0, 3.75),
				Vector2.new(0.4, 3.8),
				Vector2.new(0.22, 4),
				Vector2.new(0.58, 4.5),
				Vector2.new(0.5, 4.95),
				Vector2.new(0, 5.2),
			}, 14, nil, P.brass)
			b:shade({ low = 0.8, high = 1.1, grain = 0.02 })
			return b:build({ smooth = 40 })
		end,
		arch = function()
			-- Door surround for a 10 x 11 opening: fluted jambs, stepped deco head and a keystone fan.
			local b = Mesh.new()
			local w = Color3.new(1, 1, 1)
			for s = -1, 1, 2 do
				b:box(V3(0.9, 11, 0.9), 0.08, CF(s * 5.35, 5.5, 0), w)
				b:box(V3(0.3, 10.2, 1.1), 0.06, CF(s * 5.35, 5.5, 0), Color3.new(0.8, 0.8, 0.8))
				b:box(V3(1.3, 1, 1.3), 0.1, CF(s * 5.35, 0.5, 0), w)
				b:box(V3(1.4, 0.5, 1.4), 0.1, CF(s * 5.35, 10.9, 0), w)
			end
			b:box(V3(12.2, 0.8, 1), 0.08, CF(0, 11.45, 0), w)
			b:box(V3(8.6, 0.6, 1), 0.08, CF(0, 12.1, 0), w)
			b:box(V3(4.6, 0.5, 1), 0.08, CF(0, 12.6, 0), w)
			b:shade({ low = 0.82, high = 1.05, grain = 0 })
			return b:build({ smooth = 25, name = "arch" })
		end,
		mullion = function()
			local b = Mesh.new()
			b:box(V3(0.4, 1, 0.4), 0.06, nil, Color3.new(1, 1, 1))
			return b:build({ smooth = 20 })
		end,
	}
	for name, part in Mesh.all(jobs) do
		if
			name == "cornice"
			or name == "chair"
			or name == "skirting"
			or name == "arch"
			or name == "mullion"
			or name == "baluster"
		then
			part.CastShadow = false
		end
		meshes[name] = part
	end
	root.Parent = workspace
end

function Shell.rail(from: Vector3, to: Vector3, brass: boolean)
	local d = to - from
	local flat = V3(d.X, 0, d.Z)
	local length = flat.Magnitude
	if length < 0.5 then
		return
	end
	local dir = d.Unit
	local top = CFrame.lookAt((from + to) / 2 + V3(0, 2.95, 0), (from + to) / 2 + V3(0, 2.95, 0) + dir)
	deco(V3(0.62, 0.34, d.Magnitude + 0.4), top, if brass then P.walnut else P.walnut, Enum.Material.Wood)
	deco(V3(0.7, 0.16, d.Magnitude + 0.4), top * CF(0, -0.24, 0), P.brass, Enum.Material.Metal)
	deco(V3(0.7, 0.3, d.Magnitude), top * CF(0, -2.8, 0), C(196, 178, 146))
	local count = math.max(1, math.floor(length / 1.25))
	local bal = meshes.baluster
	if bal then
		for i = 0, count do
			local p = Mesh.place(bal, CF(from:Lerp(to, i / count)), root)
			p.Color = P.brass
			p.CastShadow = false
		end
	end
	if meshes.newel and length > 6 then
		-- The lens looks through these as it does through columns.
		Mesh.place(meshes.newel, CF(from), root):AddTag("Column")
		Mesh.place(meshes.newel, CF(to), root):AddTag("Column")
	end
end

function Shell.install()
	Dress.on("DA_Wall", function(inst, keep)
		local slab = inst :: BasePart
		local theme = Themes.of(slab:GetAttribute("Theme"))
		local base = (slab:GetAttribute("Base") :: number?) or 0
		local w, h = slab.Size.X, slab.Size.Y
		local cf = slab.CFrame * CF(0, -h / 2, 0)
		slab.Color = theme.wall
		slab.Material = Enum.Material.Plaster -- paper does not shine back at the lamps
		local front = Enum.NormalId.Front
		keep(Shell.skin(slab, front, theme.paper(), theme.paperSize, nil, 0, 0))
		local face = -slab.Size.Z / 2
		local isHall = slab:GetAttribute("Theme") == "hall" or slab:GetAttribute("Theme") == "nighthall"
		if base < 0.1 then
			local panel = keep(deco(V3(w, DADO, 0.16), cf * CF(0, DADO / 2, face - 0.06), theme.dado)) :: Part
			local tiles = math.max(1, math.round(w / 3.4))
			local image = Paints.panelling(slab:GetAttribute("Theme") :: string, theme.dado, theme.wood)
			local t = keep(Shell.skin(panel, front, image, w / tiles)) :: Texture?
			if t then
				t.StudsPerTileV = DADO
			end
			keep(mould("skirting", w, cf * CF(0, 0, face - 0.1), theme.dado:Lerp(Color3.new(0, 0, 0), 0.35)))
			keep(mould("chair", w, cf * CF(0, DADO, face - 0.06), theme.trim))
		end
		local top = base + h
		local ceiling = if isHall then 36 else 15
		if top > ceiling - 0.2 then
			keep(mould("cornice", w, cf * CF(0, h, face), theme.trim:Lerp(theme.wall, 0.35)))
		end
		if isHall and base < 16 and top > 16 then
			-- The balcony line is marked right around the hall.
			keep(mould("chair", w, cf * CF(0, 15.6 - base, face), theme.trim))
		end
	end)

	Dress.on("DA_Floor", function(inst, keep)
		local slab = inst :: BasePart
		local theme = Themes.of(slab:GetAttribute("Theme"))
		slab.Color = theme.floorColor
		slab.Reflectance = 0.03
		keep(Shell.skin(slab, Enum.NormalId.Top, theme.floor(), theme.floorSize))
		local under = slab:GetAttribute("Under")
		if type(under) == "string" then
			local below = Themes.of(under)
			keep(
				Shell.skin(slab, Enum.NormalId.Bottom, Paints.coffer(under, below.ceiling, below.coffer, below.trim), 5)
			)
		end
	end)

	Dress.on("DA_Ceiling", function(inst, keep)
		local slab = inst :: BasePart
		local name = slab:GetAttribute("Theme") :: string
		local theme = Themes.of(name)
		slab.Color = theme.ceiling
		keep(Shell.skin(slab, Enum.NormalId.Bottom, Paints.coffer(name, theme.ceiling, theme.coffer, theme.trim), 5))
	end)

	Dress.on("DA_Rail", function(inst, keep)
		local from, to = inst:GetAttribute("From"), inst:GetAttribute("To")
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			local before = root:GetChildren()
			local known: { [Instance]: boolean } = {}
			for _, c in before do
				known[c] = true
			end
			Shell.rail(from, to, inst:GetAttribute("Style") == "brass")
			for _, c in root:GetChildren() do
				if not known[c] then
					keep(c)
				end
			end
		end
	end)

	Dress.on("DA_Door", function(inst, keep)
		local part = inst :: BasePart
		local theme = Themes.of(part:GetAttribute("Theme"))
		local arch = meshes.arch
		if arch then
			local p = keep(Mesh.place(arch, part.CFrame * CF(0, -part.Size.Y / 2, -0.35), root)) :: MeshPart
			p.Size = V3(p.Size.X * part.Size.X / 10, p.Size.Y, p.Size.Z)
			p.Color = theme.trim:Lerp(theme.wall, 0.2)
			p:AddTag("Arch")
		end
		-- The room beyond, on a brass plate over the door.
		local to = part:GetAttribute("To")
		if type(to) == "string" and to ~= "" and part.Size.X > 9 then
			local zone = part:GetAttribute("Zone")
			local closed = zone == "staff" or zone == "security" or zone == "vip"
			local plate = keep(
				deco(
					V3(5.4, 1.2, 0.2),
					part.CFrame * CF(0, part.Size.Y / 2 + 1.05, -1),
					if zone == "security" then P.red elseif closed then P.ink else P.burgundy
				)
			) :: Part
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.LightInfluence = 0.4
			gui.MaxDistance = 90
			gui.Parent = plate
			local label = Instance.new("TextLabel")
			label.Size = UDim2.new(1, -16, 1, -4)
			label.Position = UDim2.fromOffset(8, 2)
			label.BackgroundTransparency = 1
			label.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
			label.TextScaled = true
			label.TextColor3 = P.ivory
			label.Text = string.upper(to)
			label.Parent = gui
		end
	end)

	Dress.on("DA_Stair", function(inst, keep)
		local ramp = inst :: BasePart
		ramp.LocalTransparencyModifier = 1
		ramp.CastShadow = false
		local frame = inst:GetAttribute("Frame") :: CFrame
		local run, rise = inst:GetAttribute("Run") :: number, inst:GetAttribute("Rise") :: number
		local width = inst:GetAttribute("Width") :: number
		-- x climbs along the wall: turn so the flight runs toward -z of the mesh frame.
		local cf = frame * CF(-run / 2, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0)
		for _, p in Shell.flight(run, rise, width, C(116, 70, 44), P.burgundy, true) do
			local q = keep(Mesh.place(p, cf, root)) :: MeshPart
			q.CastShadow = p.Name == "steps"
		end
	end)
end

local flights: { [string]: { MeshPart } } = {}
-- Steps climbing toward -z from the origin, with a runner and brass stair rods.
function Shell.flight(
	run: number,
	rise: number,
	width: number,
	stone: Color3,
	carpet: Color3,
	closed: boolean
): { MeshPart }
	local key = string.format("%.1f %.1f %.1f %s", run, rise, width, carpet:ToHex())
	if flights[key] then
		return flights[key]
	end
	local n = math.max(6, math.round(rise / 0.62))
	local tread, riser = run / n, rise / n
	local b = Mesh.new()
	local c = Mesh.new()
	local pale = stone:Lerp(Color3.new(1, 1, 1), 0.12)
	for i = 1, n do
		local y, z = i * riser, -(i - 0.5) * tread
		local depth = if closed then math.min(y, 1.6) else y
		b:box(V3(width, depth, tread), 0.03, CF(0, y - depth / 2, z), stone)
		b:box(V3(width + 0.12, 0.16, tread + 0.16), 0.05, CF(0, y - 0.05, z + 0.06), pale)
		local cw = width * 0.62
		c:box(V3(cw, 0.08, tread + 0.06), 0.02, CF(0, y + 0.06, z + 0.06), carpet)
		c:box(V3(cw, riser, 0.08), 0.02, CF(0, y - riser / 2 + 0.05, z + tread / 2 + 0.12), carpet:Lerp(P.ink, 0.22))
		for s = -1, 1, 2 do
			c:box(V3(0.22, 0.1, tread + 0.07), 0.02, CF(s * (cw / 2 - 0.35), y + 0.07, z + 0.06), P.ochre)
			c:box(
				V3(0.22, riser, 0.1),
				0.02,
				CF(s * (cw / 2 - 0.35), y - riser / 2 + 0.05, z + tread / 2 + 0.13),
				P.darkBrass
			)
		end
		c:tube({
			V3(-cw / 2 - 0.25, y - riser + 0.16, z + tread / 2 + 0.2),
			V3(cw / 2 + 0.25, y - riser + 0.16, z + tread / 2 + 0.2),
		}, 0.06, 6, P.brass)
	end
	local made: { MeshPart } = {}
	local s = b:build({ smooth = 20, name = "steps" })
	local r = c:build({ smooth = 20, name = "runner", material = Enum.Material.Fabric })
	if s then
		table.insert(made, s)
	end
	if r then
		r.Material = Enum.Material.SmoothPlastic
		r.CastShadow = false
		table.insert(made, r)
	end
	flights[key] = made
	return made
end

return Shell
