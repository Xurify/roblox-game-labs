--!strict
--[[ Everything that lies in the dream: pillows, folds, the lamp of your room as the moon, and the things.
  Dreamland.prepare()                   sews everything once, early
  Dreamland.show(land, origin)          Dreamland.hide()
  Dreamland.layer(data, t)              new things and folds come up, the old ones go under (Contract "layer")
  Dreamland.thing(data)                 taken, put down, carried off (Contract "thing")
  Dreamland.gone(iid)                   goes under again
  Dreamland.flat(fold)                  this fold is used up
  Dreamland.step(t, dt, c)              c = { alarm, me, near: iid?, body(id) -> CFrame?, tucker(i) -> CFrame?, dim }
  Dreamland.lamp(0..1)                  how bright the moon is
  Dreamland.veil(eye, you, dt)          pillows between the camera and you get thin; you = nil: none
  Dreamland.folds, Dreamland.things, Dreamland.walls
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = script.Parent
local Config = require(ReplicatedStorage.Shared.Config)
local Kinds = require(ReplicatedStorage.Shared.Sim.Things)
local Land = require(ReplicatedStorage.Shared.Sim.Land)
local Place = require(ReplicatedStorage.Shared.Place)
local Ground = require(Look.Ground)
local Make = require(Look.Make)
local Mesh = require(Look.Parent.Kit.Mesh)
local Things = require(Look.Things)

local Dreamland = {}

export type Lying = {
	iid: number,
	id: string,
	x: number,
	z: number,
	by: { number },
	tucker: number?,
	model: Model,
	up: number, -- 0 under the blanket, 1 out
	low: number, -- 1 = its bearer lies under a fold
	gone: boolean,
	at: CFrame?,
	till: number?,
	beam: BasePart?,
}
export type Fold = {
	x: number,
	z: number,
	yaw: number,
	flat: boolean,
	used: number,
	open: number,
	part: BasePart?,
	old: boolean,
}

Dreamland.things = {} :: { [number]: Lying }
Dreamland.folds = {} :: { Fold }

local folder = Instance.new("Folder")
folder.Name = "Dream"
local origin = Vector3.zero
local pillows: { { part: BasePart, wall: BasePart, x: number, z: number, r: number, yaw: number, thin: number } } = {}
local oldFolds: { Fold } = {}
local cloth: { [string]: MeshPart } = {}

-- the lamp of your room, seen from below
local moon = Make.figure("Moon")
local disc = Make.part(
	moon,
	"rod",
	Vector3.new(0.6, 26, 26),
	CFrame.Angles(0, 0, math.pi / 2),
	Color3.fromRGB(255, 238, 200),
	Enum.Material.Neon
)
disc.CastShadow = false
Dreamland.moon = moon

Dreamland.walls = Instance.new("Folder") -- what the camera may not go through
Dreamland.walls.Parent = folder
function Dreamland.lamp(k: number)
	disc.Transparency = 1 - k
end

local ring = Instance.new("Folder")
ring.Name = "Edge"
for i = 1, 32 do
	local a = i / 32 * 2 * math.pi
	local p = Instance.new("Part")
	p.Size = Vector3.new(30, 160, 2)
	p.CFrame = CFrame.new(math.cos(a) * 143, 0, math.sin(a) * 143) * CFrame.Angles(0, -a + math.pi / 2, 0)
	p.Transparency = 1
	p.Anchored = true
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = ring
end

local function templates()
	if cloth.pillow then
		return
	end
	local white = Color3.fromRGB(240, 240, 250)
	local b = Mesh.new()
	-- a cushion: a rounded square, thin at the seam, with tips
	b:blob(Vector3.new(2, 1.05, 1.6), 3, nil, white, function(d)
		local flat = math.max(math.abs(d.X), math.abs(d.Z))
		local len = math.sqrt(d.X * d.X + d.Z * d.Z)
		return 1 + 0.3 * (len / math.max(flat, 0.01) - 1) * len
	end)
	b:shade({ low = 0.75, high = 1.05, grain = 0.03, tint = Color3.fromRGB(120, 140, 200) })
	local pillow = b:build({ smooth = 80, material = Enum.Material.SmoothPlastic })
	-- a fold: half a tunnel of blanket, open to the front; warm inside, so that you see where to creep in
	local f = Mesh.new()
	local function sheet(out: number, inn: number, colour: Color3)
		local rings: { { Vector3 } } = {}
		for k = 0, 8 do
			local z = -4.6 + k * 1.15
			local high = 1 - (k / 8) ^ 3 * 0.75
			local points: { Vector3 } = {}
			for i = 0, 12 do
				local a = math.pi * i / 12
				local r = out * (1 + 0.05 * math.sin(i * 2.4 + k))
				table.insert(points, Vector3.new(math.cos(a) * r, math.sin(a) * r * 0.95 * high, z))
			end
			for i = 12, 0, -1 do
				local a = math.pi * i / 12
				local r = inn * (1 + 0.05 * math.sin(i * 2.4 + k))
				table.insert(points, Vector3.new(math.cos(a) * r, math.sin(a) * r * 0.93 * high, z))
			end
			table.insert(rings, 1, points)
		end
		f:loft(rings, colour, false, false) -- a lid here would shut the way in
	end
	sheet(5.4, 5, Color3.fromRGB(150, 160, 214))
	sheet(5, 4.6, Color3.fromRGB(255, 196, 150))
	local hem: { { Vector3 } } = {}
	for i = 0, 12 do
		local a = math.pi * i / 12
		local r = 5 * (1 + 0.05 * math.sin(i * 2.4))
		local points: { Vector3 } = {}
		for j = 0, 6 do
			local e = 2 * math.pi * j / 7
			local w = r + math.cos(e) * 0.55
			table.insert(points, Vector3.new(math.cos(a) * w, math.sin(a) * w * 0.95, -4.6 + math.sin(e) * 0.5))
		end
		table.insert(hem, points)
	end
	f:loft(hem, Color3.fromRGB(255, 240, 214))
	f:shade({ low = 0.6, high = 1.1, grain = 0.03 })
	local fold = f:build({ smooth = 70, material = Enum.Material.SmoothPlastic })
	if pillow then
		cloth.pillow = pillow
	end
	if fold then
		fold.DoubleSided = true
		cloth.fold = fold
	end
end

local function solid(p: BasePart, on: boolean)
	p.Anchored = true
	p.CanCollide = on
	p.CanQuery = false
	p.CanTouch = false
end

-- behind the first look at your room, so that nothing stops when you fall asleep
function Dreamland.prepare()
	templates()
	Ground.prepare()
end

function Dreamland.show(l: Land.Land, o: Vector3)
	Dreamland.clear()
	origin = o
	templates()
	for _, p in l.pillows do
		local body: BasePart
		if cloth.pillow then
			body = cloth.pillow:Clone()
		else
			body = Instance.new("Part");
			(body :: Part).Shape = Enum.PartType.Ball
		end
		body.Size = Vector3.new(p.r * 2.1, p.r * 1.5, p.r * 1.95)
		solid(body, false)
		body.Parent = folder
		local wall = Instance.new("Part") -- keeps you out; round
		wall.Shape = Enum.PartType.Cylinder
		wall.Size = Vector3.new(60, p.r * 2.1, p.r * 2.1)
		wall.Transparency = 1
		wall.CastShadow = false
		solid(wall, true)
		wall.CanQuery = true
		wall.Parent = Dreamland.walls
		table.insert(pillows, { part = body, wall = wall, x = p.x, z = p.z, r = p.r, yaw = p.yaw, thin = 0 })
	end
	for _, w in ring:GetChildren() do
		if w:IsA("BasePart") then
			local was: number = (w:GetAttribute("O") :: number?) or 0
			w.Position = Vector3.new(o.X + w.Position.X - was, 0, w.Position.Z)
			w:SetAttribute("O", o.X)
		end
	end
	ring.Parent = folder
	moon.Parent = folder
	folder.Parent = workspace
	Ground.show(l, o, folder)
end

function Dreamland.clear()
	for _, p in pillows do
		p.part:Destroy()
		p.wall:Destroy()
	end
	pillows = {}
	for _, t in Dreamland.things do
		t.model:Destroy()
		if t.beam then
			t.beam:Destroy()
		end
	end
	Dreamland.things = {}
	for _, list in { Dreamland.folds, oldFolds } do
		for _, f in list do
			if f.part then
				f.part:Destroy()
			end
		end
	end
	Dreamland.folds, oldFolds = {}, {}
end

function Dreamland.hide()
	Dreamland.clear()
	Ground.hide()
	folder.Parent = nil
end

function Dreamland.thing(d: any)
	local old = Dreamland.things[d.iid]
	local t: Lying
	if old then
		t = old
	else
		t = {
			iid = d.iid,
			id = d.id,
			x = d.x,
			z = d.z,
			by = d.by,
			tucker = d.tucker,
			model = Things.build(d.id),
			up = 0,
			low = 0,
			gone = false,
			at = nil,
			till = d.till,
			beam = nil,
		} :: Lying
		t.model.Parent = folder
		local halo = Instance.new("PointLight")
		halo.Name = "Halo"
		halo.Color = Color3.fromRGB(255, 226, 170)
		halo.Range = 13
		halo.Brightness = 1.1
		halo.Parent = t.model.PrimaryPart
	end
	Dreamland.things[d.iid] = t
	t.x, t.z, t.by, t.tucker, t.till = d.x, d.z, d.by, d.tucker, d.till
end

function Dreamland.gone(iid: number)
	local t = Dreamland.things[iid]
	if t then
		t.gone = true
	end
end

-- a pillar of light over what came up early
local function beacon(x: Lying, dt: number)
	local b = x.beam
	if x.till and not x.gone and #x.by == 0 then
		if not b then
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Cylinder
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 232, 170)
			p.Transparency = 1
			p.CastShadow = false
			solid(p, false)
			p.Parent = folder
			x.beam = p
			b = p
		end
	end
	if b then
		local want = if x.till and not x.gone and #x.by == 0 then 0.55 else 1
		b.Transparency += math.clamp(want - b.Transparency, -dt * 0.6, dt * 1.2)
		if want == 1 and b.Transparency > 0.98 then
			b:Destroy()
			x.beam = nil
			return
		end
		local root = x.model.PrimaryPart :: BasePart
		b.Size = Vector3.new(90, 1.1, 1.1)
		b.CFrame = CFrame.new(root.Position + Vector3.new(0, 48, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
end

function Dreamland.layer(d: any)
	local here: { [number]: boolean } = {}
	for _, x in d.things do
		here[x.iid] = true
		Dreamland.thing(x)
	end
	for iid, t in Dreamland.things do
		if not here[iid] then
			t.gone = true
		end
	end
	for _, f in Dreamland.folds do
		f.old = true
		table.insert(oldFolds, f)
	end
	Dreamland.folds = {}
	for i, f in d.folds do
		Dreamland.folds[i] =
			{ x = f.x, z = f.z, yaw = f.yaw, flat = f.flat, used = 0, open = 0, part = nil, old = false }
	end
end

function Dreamland.flat(i: number)
	local f = Dreamland.folds[i]
	if f then
		f.flat = true
	end
end

local function stand(x: number, z: number, t: number, lift: number): Vector3
	return origin + Vector3.new(x, Ground.y(x, z, t) + lift, z)
end

local foldSize = Vector3.zero
local function drawFold(f: Fold, t: number, dt: number)
	if not f.part and cloth.fold then
		local q = (cloth.fold :: BasePart):Clone()
		solid(q, false)
		q.Parent = folder
		f.part = q
	end
	local p = f.part
	if not p then
		return
	end
	if foldSize == Vector3.zero then
		foldSize = cloth.fold.Size
	end
	local want = if f.flat or f.old then 0 else 1 - 0.62 * math.clamp(f.used / Config.FoldLasts, 0, 1)
	f.open += math.clamp(want - f.open, -dt * 1.6, dt * 1.2)
	local k = math.max(f.open, 0.03)
	p.Size = Vector3.new(foldSize.X * (1.12 - 0.12 * k), foldSize.Y * k, foldSize.Z)
	p.CFrame = CFrame.new(stand(f.x, f.z, t, p.Size.Y / 2 - 0.7)) * CFrame.Angles(0, f.yaw, 0)
	p.Transparency = if f.open < 0.05 and (f.flat or f.old) then 1 else 0
end

function Dreamland.veil(eye: Vector3, you: Vector3?, dt: number)
	local flat = Vector3.new(1, 0, 1)
	for _, p in pillows do
		local want = 0
		if you then
			local way = (you - eye) * flat
			local rel = (p.wall.Position - eye) * flat
			local along = math.clamp(rel:Dot(way.Unit), 0, way.Magnitude)
			local top = p.wall.Position.Y + p.r * 1.3
			if
				along < way.Magnitude - 2.5
				and (rel - way.Unit * along).Magnitude < p.r * 1.05 + 1
				and math.min(eye.Y, you.Y + 3) < top
			then
				want = 0.8
			end
		end
		local thin = p.thin + math.clamp(want - p.thin, -dt * 5, dt * 5)
		if thin ~= p.thin then
			p.thin = thin
			p.part.LocalTransparencyModifier = thin
		end
	end
end

function Dreamland.step(t: number, dt: number, c: any)
	Ground.step(math.max(t, 0), dt)
	local wave = math.max(t, 0)
	for _, p in pillows do
		local spot = stand(p.x, p.z, wave, 0)
		p.part.CFrame = CFrame.new(spot + Vector3.new(0, p.r * 0.42, 0)) * CFrame.Angles(0.1, p.yaw, 0.12)
		p.wall.CFrame = CFrame.new(spot) * CFrame.Angles(0, 0, math.pi / 2)
	end
	for _, f in Dreamland.folds do
		drawFold(f, wave, dt)
	end
	for i = #oldFolds, 1, -1 do
		local f = oldFolds[i]
		drawFold(f, wave, dt)
		if f.open <= 0.02 then
			if f.part then
				f.part:Destroy()
			end
			table.remove(oldFolds, i)
		end
	end
	for iid, x in Dreamland.things do
		beacon(x, dt)
		local size = Things.size[x.id]
		local halo: Instance? = (x.model.PrimaryPart :: BasePart):FindFirstChild("Halo")
		if x.gone then
			x.up -= dt / 1.4
			if x.up <= 0 then
				if x.beam then
					x.beam:Destroy()
				end
				x.model:Destroy()
				Dreamland.things[iid] = nil
				continue
			end
		else
			x.up = math.min(1, x.up + dt / 1.6)
		end
		local held: CFrame? = nil
		if x.tucker then
			held = c.tucker(x.tucker)
		elseif #x.by > 0 then
			local a = c.body(x.by[1])
			local b = x.by[2] and c.body(x.by[2])
			if a then
				local weight = Kinds.by[x.id].weight
				x.low += ((if c.under and c.under[x.by[1]] then 1 else 0) - x.low) * math.min(1, dt * 5)
				local lift = size * (if weight == "great" then 0.9 else 1) + 2.5 -- above the head, so you always see it
				lift *= 1 - 0.8 * x.low -- under a fold you hold it against you
				if b then
					held = CFrame.lookAt(a.Position:Lerp(b.Position, 0.5), b.Position) + Vector3.new(0, lift, 0)
				else
					held = a * CFrame.new(0, lift, -0.3 - 1.6 * x.low)
				end
			end
		end
		if halo then
			(halo :: PointLight).Enabled = held == nil
		end
		if held then
			local now: CFrame = x.at or held
			-- it hangs a little behind your hands
			local k = 1 - math.exp(-dt * 16)
			local new = CFrame.new(held.Position) * now.Rotation:Lerp(held.Rotation, k)
			x.at = new
			Make.move(x.model, new * CFrame.new(0, math.sin(t * 2 + iid) * 0.08, 0))
		else
			x.at = nil
			local rise = 1 - (1 - x.up) ^ 3
			local bob = if x.id == "moon" or x.id == "cloud" or x.id == "whale" or x.id == "sun" then 1.6 else 0
			local y = size - 0.35 + bob + math.sin(t * 1.3 + iid) * 0.25 - (1 - rise) * (size * 2 + 2 + bob)
			Make.move(x.model, CFrame.new(stand(x.x, x.z, wave, y)) * CFrame.Angles(0, t * 0.35 + iid, 0))
		end
	end
	-- deeper: your lamp is further away
	local deep = math.max(0, math.min(t, c.alarm)) / Config.Layer
	local high = Place.RoomY - 3 + 34 * deep
	Make.move(moon, CFrame.new(origin + Vector3.new(0, high, 0)))
end

return Dreamland
