--!strict
--[[ Mirror: the big mirror over the windscreen. It really shows the ten seats: a small stage holds a copy of the seats and
walls and of everybody who sits or stands in the bus, and a camera looks back over it from high up. The stage cheats so that
all ten can be told apart: the aisle is wider and the backs of the seats are lower than in the bus. Left stays left, like in a
real mirror.
The stage is lit row by row like the bus, so a dark row is dark in the mirror too. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any

local Road = script.Parent.Parent.Road
local Mesh = require(Road.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Paints = require(script.Parent.Paints)

local Mirror = {}
Mirror.__index = Mirror

local v3, cf, v2 = Vector3.new, CFrame.new, Vector2.new
local C = Paints.colour
local WIDE, TALL = 4.9, 2.3
local SPREAD = 1.72 -- how much wider the bus is on the stage; nobody gets fatter, they only sit further apart
local LOW = 0.8 -- the seats are this much lower, so that they do not hide the row behind
local EVERY = 1 / 24 -- the picture is renewed this often, not with every frame

type Copy = { from: BasePart, to: BasePart, color: Color3, clear: number }
type Figure = { model: Model, clone: Model, parts: { Copy }, row: number, lit: number }
export type Mirror = typeof(setmetatable(
	{} :: {
		glass: Part,
		gui: SurfaceGui,
		view: ViewportFrame,
		world: WorldModel,
		figures: { [Model]: Figure },
		rows: { { part: BasePart, color: Color3 } },
		walls: { { part: BasePart, color: Color3 } },
		night: ImageLabel,
		bands: UIGradient,
		downs: { number },
		light: { number },
		clock: number,
		dirty: boolean,
	},
	Mirror
))

local function flip(at: CFrame): CFrame
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = at:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end
Mirror.flip = flip

local function rowOf(z: number): number
	local best, near = 1, math.huge
	for row, at in BusPlan.ROW_Z :: { number } do
		if math.abs(at - z) < near then
			best, near = row, math.abs(at - z)
		end
	end
	return best
end

function Mirror.new(parent: Instance, seats: { [string]: MeshPart }, scenery: { BasePart }): Mirror
	local at = BusPlan.MIRROR :: CFrame
	-- a little lower and further forward than the plan says, so that a driver who looks straight ahead has all of it in view
	local spot = at.Position + v3(0, -0.72, -0.95)
	local home = CFrame.lookAt(spot, spot + v3(-0.55, -1.7, 7.5)) * CFrame.Angles(0, 0, 0.03)
	local glass = Carve.part(parent, v3(WIDE, TALL, 0.08), home, Color3.fromRGB(30, 34, 52))
	glass.Name = "MirrorGlass"
	glass.CastShadow = false

	local b = Mesh.new()
	local path = {}
	local points = Carve.rounded(-WIDE / 2 + 0.12, WIDE / 2 - 0.12, -TALL / 2 + 0.12, TALL / 2 - 0.12, 0.75, 7)
	for i, q in points do
		local before, after = points[(i - 2) % #points + 1], points[i % #points + 1]
		local t = (after - before).Unit
		path[i] = {
			p = home * v3(q.X, q.Y, 0),
			u = home:VectorToWorldSpace(v3(t.Y, -t.X, 0)),
			v = home.LookVector,
		}
	end
	Carve.sweep(
		b,
		path,
		{ v2(-0.02, 0.05), v2(0.06, 0.2), v2(0.2, 0.26), v2(0.36, 0.2), v2(0.42, 0), v2(0.34, -0.3), v2(-0.02, -0.3) },
		C.brass,
		true
	)
	-- the corners of the square glass, covered from the front
	for c, q in { v2(1, -1), v2(1, 1), v2(-1, 1), v2(-1, -1) } do
		local id = b:vert(home * v3(q.X * WIDE / 2, q.Y * TALL / 2, -0.07), C.brass)
		for s = 1, 7 do
			local i = (c - 1) * 8 + s
			local p1, p2 = points[i], points[i + 1]
			Carve.tri(
				b,
				id,
				b:vert(home * v3(p1.X, p1.Y, -0.07), C.brass),
				b:vert(home * v3(p2.X, p2.Y, -0.07), C.brass),
				home.LookVector
			)
		end
	end
	b:tube(
		Mesh.curve({ home * v3(-1.4, TALL / 2, 0.2), v3(at.X - 1.3, 10.3, at.Z - 0.4), v3(at.X - 1.3, 10.9, at.Z) }, 4),
		0.09,
		8,
		C.brass
	)
	b:tube(
		Mesh.curve({ home * v3(1.4, TALL / 2, 0.2), v3(at.X + 1.3, 10.3, at.Z - 0.4), v3(at.X + 1.3, 10.9, at.Z) }, 4),
		0.09,
		8,
		C.brass
	)
	-- a small charm on a thread
	local hang = home * v3(-WIDE / 2 + 0.6, -TALL / 2 - 0.1, -0.1)
	b:tube({ hang, hang - v3(0, 0.55, 0) }, 0.02, 4, C.cream)
	b:blob(Vector3.one * 0.34, 1, cf(hang - v3(0, 0.7, 0)), C.coral)
	b:shade({ low = 0.8, high = 1.1, grain = 0.08 })
	Carve.set(b, parent, CFrame.identity, { smooth = 60, name = "MirrorFrame", reflectance = 0.08 })

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 130
	gui.LightInfluence = 0
	gui.Brightness = 1.15
	gui.MaxDistance = 70
	gui.Name = "Mirror"
	-- the engine draws a stage on a wall only when it hangs under PlayerGui
	gui.ResetOnSpawn = false
	gui.Adornee = glass
	gui.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui", 20)
	-- the night behind the windows, a little wider than the glass so that it can slide in the bends
	local night = Instance.new("ImageLabel")
	night.Name = "Night"
	night.Size = UDim2.fromScale(1.3, 1)
	night.Position = UDim2.fromScale(-0.15, 0)
	night.BackgroundColor3 = Color3.fromRGB(24, 34, 84)
	night.BorderSizePixel = 0
	night.ZIndex = 1
	night.Parent = gui
	gui.ClipsDescendants = true
	task.spawn(function()
		local image = Paints.night()
		if image then
			(night :: any).ImageContent = image
		end
	end)
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BorderSizePixel = 0
	view.BackgroundTransparency = 1
	view.ZIndex = 2
	view.Ambient = Color3.fromRGB(176, 150, 136)
	view.LightColor = Color3.fromRGB(255, 214, 160)
	view.LightDirection = v3(0.25, -1, 0.55)
	view.Parent = gui
	-- Colours do not reach a part that wears a picture, so the dark comes from in front: one band for each row of seats
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = Color3.fromRGB(5, 7, 24)
	shade.ZIndex = 3
	shade.Parent = gui
	local bands = Instance.new("UIGradient")
	bands.Rotation = 90
	bands.Transparency = NumberSequence.new(1)
	bands.Parent = shade
	local world = Instance.new("WorldModel")
	world.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = 27
	cam.CFrame = CFrame.lookAt(v3(0, 19, -34), v3(0, 2.5, 0))
	cam.Parent = view
	view.CurrentCamera = cam
	-- how far down the glass each row of seats is seen
	local downs = {}
	for row, z in BusPlan.ROW_Z :: { number } do
		local q = cam.CFrame:PointToObjectSpace(v3(0, 3, z))
		downs[row] = math.clamp(0.5 - q.Y / -q.Z / math.tan(math.rad(27 / 2)) / 2, 0.02, 0.98)
	end

	local rows, walls: { { part: BasePart, color: Color3 } } = {}, {}
	for key, seat in seats do
		local row = tonumber(string.sub(key, 1, 1)) :: number
		local copy = seat:Clone()
		local here = flip(seat.CFrame)
		copy.Size = seat.Size * v3(1, LOW, 1)
		copy.CFrame = here * cf(0, -seat.Size.Y / 2 * (1 - LOW), 0)
			+ v3(here.X * (SPREAD - 1), (BusPlan.SEAT_Y :: number) * (1 - LOW), 0)
		copy.Parent = world
		table.insert(rows, { part = copy :: BasePart, color = copy.Color, row = row } :: any)
	end
	for _, part in scenery do
		local copy = part:Clone()
		copy:ClearAllChildren()
		local here = flip(part.CFrame)
		copy.Size = part.Size * v3(SPREAD, 1, 1)
		copy.CFrame = here + v3(here.X * (SPREAD - 1), 0, 0)
		copy.Parent = world
		table.insert(walls, { part = copy, color = copy.Color })
	end
	return setmetatable({
		glass = glass,
		gui = gui,
		view = view,
		world = world,
		figures = {},
		rows = rows,
		walls = walls,
		night = night,
		bands = bands,
		downs = downs,
		light = { 1, 1, 1, 1, 1 },
		clock = 0,
		dirty = true,
	}, Mirror)
end

-- Who is in the bus right now. Give it every model that stands or sits in there; it copies new ones and forgets the rest.
function Mirror.show(self: Mirror, models: { Model })
	local keep: { [Model]: boolean } = {}
	for _, m in models do
		keep[m] = true
		if not self.figures[m] then
			local archivable = m.Archivable
			m.Archivable = true
			local clone = m:Clone()
			m.Archivable = archivable
			local parts: { Copy } = {}
			local from: { Instance }, to: { Instance } = m:GetDescendants(), clone:GetDescendants()
			-- a clone keeps the order, except for things that cannot be cloned
			if #from ~= #to then
				local list: { Instance } = {}
				for _, d in from do
					if d.Archivable then
						table.insert(list, d)
					end
				end
				from = list
			end
			for i, d in to do
				local source = from[i]
				if d:IsA("BasePart") and source and source:IsA("BasePart") then
					d.Anchored = true
					table.insert(parts, { from = source, to = d, color = source.Color, clear = source.Transparency })
				end
			end
			for _, d in to do
				if
					d:IsA("LuaSourceContainer")
					or d:IsA("Light")
					or d:IsA("ParticleEmitter")
					or d:IsA("Sound")
					or d:IsA("JointInstance")
					or d:IsA("Constraint")
					or d:IsA("BillboardGui")
					or d:IsA("Trail")
					or d:IsA("Highlight")
				then
					d:Destroy()
				end
			end
			clone.Parent = self.world
			self.figures[m] = { model = m, clone = clone, parts = parts, row = 0, lit = -1 }
			self.dirty = true
		end
	end
	for m, f in self.figures do
		if not keep[m] then
			f.clone:Destroy()
			self.figures[m] = nil
			self.dirty = true
		end
	end
end

function Mirror.lamp(self: Mirror, row: number, k: number)
	if math.abs(self.light[row] - k) < 0.02 and k ~= 0 and k ~= 1 then
		return
	end
	self.light[row] = k
	local dim = Color3.fromRGB(58, 62, 104):Lerp(Color3.new(1, 1, 1), k)
	for _, r in self.rows do
		if (r :: any).row == row then
			local c = r.color
			r.part.Color = Color3.new(c.R * dim.R, c.G * dim.G, c.B * dim.B)
		end
	end
	local sum = 0
	for _, q in self.light do
		sum += q / 5
	end
	dim = Color3.fromRGB(58, 62, 104):Lerp(Color3.new(1, 1, 1), sum)
	for _, r in self.walls do
		local c = r.color
		r.part.Color = Color3.new(c.R * dim.R, c.G * dim.G, c.B * dim.B)
	end
	-- lamps turned down for the drive leave the glass clear, the driver has to see who sits there; only a dead one is dark
	-- row 5 is at the top of the glass, row 1 at the bottom
	local keys: { NumberSequenceKeypoint } = {}
	local function key(at: number, lit: number)
		table.insert(keys, NumberSequenceKeypoint.new(at, 0.1 + 0.9 * math.clamp(lit / 0.5, 0, 1)))
	end
	key(0, self.light[5])
	for r = 5, 1, -1 do
		key(self.downs[r], self.light[r])
	end
	key(1, self.light[1])
	self.bands.Transparency = NumberSequence.new(keys)
end

-- curtains that nobody has bought are not in the mirror either
function Mirror.part(self: Mirror, name: string, on: boolean)
	local p = self.world:FindFirstChild(name)
	if p and p:IsA("BasePart") then
		p.Transparency = if on then 0 else 1
	end
	self.dirty = true
end

-- True while this camera can see the glass: the design's "the mirror shows it" starts here.
function Mirror.seen(self: Mirror, camera: Camera): boolean
	local at = self.glass.CFrame
	local eye = camera.CFrame.Position
	if (eye - at.Position):Dot(at.LookVector) < 0.5 or math.abs(eye.X) > 7 or math.abs(eye.Z) > 25 or eye.Y > 11 then
		return false
	end
	for _, q in { v2(0, 0), v2(-0.35, 0), v2(0.35, 0) } do
		local _, on = camera:WorldToViewportPoint(at * v3(q.X * WIDE, q.Y * TALL, 0))
		if on then
			return true
		end
	end
	return false
end

function Mirror.step(self: Mirror, dt: number, camera: Camera)
	self.clock += dt
	if self.clock < EVERY or (not self.dirty and not self:seen(camera)) then
		return
	end
	self.clock = 0
	self.dirty = false
	for _, f in self.figures do
		local first = f.parts[1]
		if not first then
			continue
		end
		local root = f.model.PrimaryPart or first.from
		local aside = v3(-root.Position.X * (SPREAD - 1), 0, 0)
		local row = rowOf(root.Position.Z)
		local lit = self.light[row]
		local tint = if math.abs(lit - f.lit) > 0.02
			then Color3.fromRGB(58, 62, 104):Lerp(Color3.new(1, 1, 1), lit)
			else nil
		f.lit = if tint then lit else f.lit
		for _, p in f.parts do
			p.to.CFrame = flip(p.from.CFrame) + aside
			if tint then
				p.to.Color = Color3.new(p.color.R * tint.R, p.color.G * tint.G, p.color.B * tint.B)
			end
			if p.from.Transparency ~= p.clear then
				p.clear = p.from.Transparency
				p.to.Transparency = p.clear
			end
		end
	end
end

return Mirror
