--!strict
--[[ Builds the house and the garden from Sim/House. Yields while it draws; World.loaded goes from 0 to 1.

  local w = World.new(season)
  w:at(x, z, height) -> Vector3           house studs to the world (height is over the ground floor)
  w.props[id]                             see Things
  w:reset(things, moved, extras)          everything as a round starts
  w:print(x, z, yaw, left, family) w:breath(window, family) w:creak(board)
  w:step(dt)                              moving things only
  w:door(0 to 1 or nil)                   the front door, nil = by itself
  w:front(alpha)                          the front swings open like a doll's house: 0 = shut, 1 = open
  World.room(cell, parent, origin)        only one room, for the stage at the end
]]
local TweenService = game:GetService("TweenService")

local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Decor = require(script.Parent.Decor)
local Fall = require(script.Parent.Fall)
local Folk = require(script.Parent.Folk)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Lantern = require(script.Parent.Lantern)
local Make = require(script.Parent.Make)
local Outside = require(script.Parent.Outside)
local Paint = require(script.Parent.Paint)
local Rooms = require(script.Parent.Rooms)
local Shape = require(script.Parent.Shape)
local Season = require(script.Parent.Season)
local Skins = require(script.Parent.Skins)
local Sound = require(script.Parent.Parent.Sound)
local Things = require(script.Parent.Things)

local World = {}
World.__index = World
World.took = {} :: { [string]: number } -- seconds, for whoever wants to make it faster
World.loaded = 0 -- 0 to 1 while the house is being made

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local ORIGIN = V(-43, 2, 0)
local TALL = House.Tall
local SHADOWS = if game:GetService("UserInputService").TouchEnabled then 1 else 3 -- lamps that throw shadows
local WIDE = 2.05 -- how far the two halves of the front swing, radians

-- half of the front wall with all that hangs on it
type Leaf = { hinge: Vector3, side: number, items: { { part: BasePart, cf: CFrame } } }
type Door = { hinge: CFrame, side: number, items: { { part: BasePart, cf: CFrame } } }

export type World = typeof(setmetatable(
	{} :: {
		folder: Folder,
		open: Folder, -- all that hides the rooms from the front
		garden: Folder,
		props: { [string]: Things.Prop },
		moving: { [string]: boolean },
		season: number,
		marks: Folder,
		breaths: { [string]: BasePart },
		changes: { Outside.Change },
		shown: { [Outside.Change]: number },
		leaves: { Leaf },
		doors: { Door },
		fall: Fall.Fall,
		ring: Ring,
		rays: { Beam },
		motes: BasePart,
		dust: BasePart, -- what trickles from the ceiling in a fright
		fear: number,
		shutting: boolean,
		held: number?, -- the front door is moved by somebody else
		ajar: number, -- how far the front door is open
		opened: number, -- how far the front is open
		mixed: number?, -- the wave of World:merge, nil while one season rules
		whole: boolean, -- the front is open: everything is on show
	},
	World
))

-- where a thing stands: foot on the floor, except what hangs on a wall
local HANGS = { picture = true, bell = true }
function World.foot(t: House.Thing, x: number, z: number, h: number, yaw: number, origin: Vector3): CFrame
	local foot = if HANGS[t.kind] then h elseif t.model == "candle" then h - 0.75 else h - t.y
	local y = House.floor(t.cell, x)
	return C(origin + V(x, y + foot, z)) * A(0, yaw, 0)
end

-- a set for the stage: a piece of a room, open at the front. It fills itself within half a second or so.
function World.set(id: string, parent: Instance, origin: Vector3, x0: number, x1: number)
	task.spawn(function()
		local pens = Shape.pens()
		local at = C(origin)
		if House.cells[id].stairs then
			Rooms.stairs(id, pens)
			Decor.stairs(id, pens)
			-- nothing burns on the stairs, so the double picture brings a light for them
			local k = House.cells[id]
			local lamp = Make.part(parent, V(0.2, 0.2, 0.2), at * C((x0 + x1) / 2, k.y + 10.5, 22), Paint.White)
			lamp.Transparency = 1
			lamp.CastShadow = false
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color = 30, 1.5, Paint.Glow[1]
			light.Parent = lamp
		else
			Rooms.draw(id, pens, function()
				return pens
			end, { x0 = x0, x1 = x1 })
			Decor.room(id, pens, { x0 = x0, x1 = x1 })
			-- what one sees through the openings to the stairs: a floor and a wall, not a black hole
			local k = House.cells[id]
			local look = Rooms.Looks.mainstairs
			Rooms.plate(pens("boards"), x0, x1, 22.5, 29, k.y, true, look.trim)
			local back = Rooms.face("z", 1, 29, x0, x1, {}, function()
				return pens
			end)
			Rooms.surface(back, look.paper, k.y, k.y + TALL, 0, Paint.White, k.y)
		end
		Shape.put(Shape.parts(pens, Rooms.warp), parent, at)
	end)
end

-- the sole of a boot, and a patch of breath on a pane
local function sole(p: Shape.Pens)
	local b = p("plain")
	b:blob(V(0.46, 0.05, 0.74), 2, C(0, 0, -0.26))
	b:blob(V(0.38, 0.05, 0.36), 2, C(0, 0, 0.36))
end
local function mist(p: Shape.Pens)
	local b = p("frost")
	for i, r in { 1.35, 1.12, 0.86, 0.55 } do
		local mid = b:vert(V(0, 0, i * -0.012))
		local rim = {}
		for k = 0, 27 do
			local a = k / 28 * 2 * math.pi
			local w = r * (1 + 0.16 * math.noise(math.cos(a) * 1.7 + i, math.sin(a) * 1.7, 3))
			table.insert(rim, b:vert(V(math.cos(a) * w, math.sin(a) * w * 0.86, i * -0.012)))
		end
		for k = 1, 28 do
			b:tri(mid, rim[k], rim[k % 28 + 1])
		end
	end
end

-- the seven rooms and the four stairs
type Shell = { leaves: { Leaf }, doors: { Door }, changes: { Outside.Change } }
function World.shell(folder: Instance, open: Instance, garden: Instance): Shell
	local shell: Shell = { leaves = {}, doors = {}, changes = {} }
	local began = os.clock()
	Mesh.pace = 0.03 -- behind the loading picture there is nothing to keep smooth
	Skins.load(Skins.names, function()
		World.loaded += 0.35 / #Skins.names
	end)
	World.took.skins = os.clock() - began
	Lantern.load()
	Fall.load()
	task.spawn(Shape.keep, "sole", sole, nil)
	task.spawn(Shape.keep, "mist", mist, nil)
	local left = 0
	local total = #House.rooms + 9
	local function job(fn: () -> ())
		left += 1
		task.spawn(function()
			local ok, err = pcall(fn)
			if not ok then
				warn("[World] " .. tostring(err))
			end
			left -= 1
			World.loaded += 0.35 / total
		end)
	end
	local fronts = { Shape.pens(), Shape.pens() }
	local function pensAt(x: number, y: number): Shape.Pens
		return fronts[if x < (if y > 26 then 47 else 43) then 1 else 2]
	end
	for _, id in House.rooms do
		job(function()
			local pens = Shape.pens()
			Rooms.draw(id, pens, pensAt)
			Decor.room(id, pens)
			Shape.put(Shape.parts(pens, Rooms.warp), folder, C(ORIGIN))
		end)
	end
	for _, id in { "mainstairs", "atticstairs", "backstairs", "sidestairs" } do
		job(function()
			local pens = Shape.pens()
			Rooms.stairs(id, pens)
			Decor.stairs(id, pens)
			Shape.put(Shape.parts(pens, Rooms.warp), folder, C(ORIGIN))
		end)
	end
	job(function()
		Outside.front(pensAt)
	end)
	job(function()
		shell.changes = Outside.build(garden, ORIGIN, function()
			World.loaded += 0.002
		end)
	end)
	-- the rooms draw their side of the front before they yield, so both leaves are complete here
	local frosty: { Outside.Change } = {}
	for i, pens in fronts do
		local leaf: Leaf = { hinge = ORIGIN + V(if i == 1 then -1 else 87, 0, -0.75), side = i * 2 - 3, items = {} }
		shell.leaves[i] = leaf
		job(function()
			local parts = Shape.parts(pens, Rooms.warp)
			Shape.put(parts, open, C(ORIGIN))
			for _, p in parts do
				table.insert(leaf.items, { part = p, cf = p.CFrame })
			end
		end)
	end
	-- frost and snow on both leaves: they swing with them and come with the winter
	local cold = { Shape.pens(), Shape.pens() }
	job(function()
		Outside.frost(function(x: number, y: number): Shape.Pens
			return cold[if x < (if y > 26 then 47 else 43) then 1 else 2]
		end)
		for i, pens in cold do
			local parts = Shape.parts(pens, Rooms.warp)
			Shape.put(parts, open, C(ORIGIN))
			for _, p in parts do
				table.insert(shell.leaves[i].items, { part = p, cf = p.CFrame })
				table.insert(frosty, {
					part = p,
					season = 2,
					x = if i == 1 then 24 else 62,
					how = "fade",
					cf = p.CFrame,
					size = p.Size,
					deep = 0,
					clear = p.Transparency,
				})
			end
		end
	end)
	for i, side in { 1, -1 } do
		job(function()
			local pens = Shape.pens()
			Outside.door(pens, side)
			local door: Door = { hinge = C(ORIGIN + V(43 - side * 2.5, 0, -0.55)), side = side, items = {} }
			for _, p in Shape.parts(pens) do
				p.CFrame = door.hinge * C(p:GetAttribute("Offset") :: Vector3)
				p.Parent = open
				table.insert(door.items, { part = p, cf = C(p:GetAttribute("Offset") :: Vector3) })
			end
			shell.doors[i] = door
		end)
	end
	while left > 0 do
		task.wait()
	end
	World.took.house = os.clock() - began
	for _, c in frosty do
		table.insert(shell.changes, c)
	end
	Things.load()
	World.loaded = math.max(World.loaded, 0.9)
	return shell
end

local function crumble(): Part
	local p = Make.part(workspace, V(9, 0.2, 9), C(0, -900, 0), Paint.White)
	p.Transparency = 1
	p.CastShadow = false
	p.Name = "Dust"
	for i = 1, 2 do
		local e = Instance.new("ParticleEmitter")
		e.Name = if i == 1 then "Cloud" else "Crumbs"
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate = 0
		e.EmissionDirection = Enum.NormalId.Bottom
		e.SpreadAngle = Vector2.new(14, 14)
		e.Color = ColorSequence.new(Make.hex("D8C6A4"))
		e.LightInfluence = 1
		if i == 1 then
			e.Lifetime = NumberRange.new(1.6, 3.2)
			e.Speed = NumberRange.new(1.5, 4)
			e.Drag = 1
			e.Size = NumberSequence.new(0.8, 3.4)
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.82),
				NumberSequenceKeypoint.new(1, 1),
			})
			e.RotSpeed = NumberRange.new(-30, 30)
		else
			e.Lifetime = NumberRange.new(0.8, 1.3)
			e.Speed = NumberRange.new(2, 5)
			e.Acceleration = V(0, -22, 0)
			e.Size = NumberSequence.new(0.16, 0.12)
			e.Transparency = NumberSequence.new(0.15)
		end
		e.Parent = p
	end
	return p
end

-- somebody is frightened: dust trickles from the beams over the thing that moved
function World.fright(self: World, at: Vector3)
	for _, c in House.list do
		local p = at - ORIGIN
		if House.inside(c.id, p.X, p.Z, 0.6) and math.abs(p.Y - c.y - 5) < 7 then
			Sound.at("dust", at)
			self.dust.CFrame = C(ORIGIN + V(p.X, c.y + TALL - 0.6, p.Z))
			for _, e in self.dust:GetChildren() do
				if e:IsA("ParticleEmitter") then
					e:Emit(if e.Name == "Cloud" then 16 else 46)
				end
			end
			return
		end
	end
end

-- light that falls in through the windows: a veil of warm or cold air for each, and dust that dances in it
local function shafts(parent: Instance): { Beam }
	local out = {}
	local stand = Make.part(parent, V(0.2, 0.2, 0.2), C(ORIGIN), Paint.White)
	stand.Transparency = 1
	stand.CastShadow = false
	for _, id in House.rooms do
		for _, h in Rooms.windows(id) do
			local x, y, wide = (h.a0 + h.a1) / 2, (h.y0 + h.y1) / 2, h.a1 - h.a0
			for i = 0, 2 do
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.Position = V(x, y + (i - 1) * 1.7, 0.1)
				a.Parent, b.Parent = stand, stand
				local n = Instance.new("Beam")
				n.Attachment0, n.Attachment1 = a, b
				n.Width0, n.Width1 = wide * 0.7, wide * 1.1
				n.FaceCamera = true
				n.LightEmission = 0.8
				n.LightInfluence = 0
				n.Segments = 1
				n.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.93),
					NumberSequenceKeypoint.new(0.45, 0.96),
					NumberSequenceKeypoint.new(1, 1),
				})
				n.Parent = stand
				table.insert(out, n)
			end
		end
	end
	return out
end
function World.sun(self: World, season: number)
	local way = if season == 1 then V(9, -4.4, 8.1) else V(-9, -4.4, 8.1)
	for _, n in self.rays do
		local a, b = n.Attachment0 :: Attachment, n.Attachment1 :: Attachment
		b.Position = a.Position + way * 1.15
		n.Color = ColorSequence.new(Paint.Glow[season])
	end
end
-- the ring of candles in the hall that nobody has lit for years: it burns again when the house opens
type Ring = { flames: { BasePart }, light: PointLight }
local function candles(parent: Instance): Ring
	local flames: { BasePart } = {}
	local template = Shape.keep("flame", Lantern.flame)[1]
	for i = 0, 7 do
		if template then
			local a = i / 8 * 2 * math.pi
			local q = Rooms.warp(V(43 + math.cos(a) * 2.15, 9.96 + (i % 3) * 0.1, 11.2 + math.sin(a) * 2.15))
			local p = template:Clone()
			p.Size *= 1.7
			p.Color = Paint.Flame[1]
			p.Transparency = 1
			p.CastShadow = false
			p.CFrame = C(ORIGIN + q)
			p.Parent = parent
			table.insert(flames, p)
		end
	end
	local holder = Make.part(parent, V(0.1, 0.1, 0.1), C(ORIGIN + V(43, 10.6, 9)), Paint.White)
	holder.Transparency = 1
	holder.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = Paint.Glow[1]
	light.Range = 26
	light.Brightness = 0
	light.Enabled = false
	light.Parent = holder
	return { flames = flames, light = light }
end
local function motes(): Part
	local p = Make.part(workspace, V(16, 8, 16), C(0, -900, 0), Paint.White)
	p.Transparency = 1
	p.CastShadow = false
	p.Name = "Motes"
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 9
	e.Lifetime = NumberRange.new(5, 9)
	e.Speed = NumberRange.new(0.1, 0.35)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(0.07)
	e.LightInfluence = 1
	e.LightEmission = 0.4
	e.Brightness = 3
	e.Color = ColorSequence.new(Make.hex("FFE9C8"))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.35),
		NumberSequenceKeypoint.new(0.75, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = p
	return p
end

function World.new(season: number): World
	local folder = Instance.new("Folder")
	folder.Name = "House"
	local open = Instance.new("Folder")
	open.Name = "Front"
	open.Parent = folder
	local garden = Instance.new("Folder")
	garden.Name = "Garden"
	garden.Parent = folder
	local marks = Instance.new("Folder")
	marks.Name = "Marks"
	marks.Parent = folder
	local shell = World.shell(folder, open, garden)
	local self = setmetatable({
		folder = folder,
		open = open,
		garden = garden,
		props = {},
		moving = {},
		season = season,
		marks = marks,
		breaths = {},
		changes = shell.changes,
		shown = {},
		leaves = shell.leaves,
		doors = shell.doors,
		fall = Fall.new(garden, ORIGIN),
		ajar = 0,
		shutting = false,
		held = nil,
		ring = candles(folder),
		rays = shafts(folder),
		motes = motes(),
		dust = crumble(),
		fear = 0,
		opened = 0,
		mixed = nil,
		whole = false,
	}, World) :: World
	for _, t in House.things do
		local prop = Things.build(t, folder, World.foot(t, t.x, t.z, t.y, t.yaw, ORIGIN), season)
		self.props[t.id] = prop
	end
	self:turn(function()
		return if season == 1 then 0 else 1
	end)
	self.fall:season(season)
	self:sun(season)
	World.loaded = 1
	Mesh.pace = 0.006
	task.spawn(Folk.load) -- the people while the title stands
	self.dust.Parent = marks.Parent
	Things.burst = function(at: CFrame, family: number, wide: number)
		local p = at.Position - ORIGIN
		local floor = p.Y - 1
		for _, c in House.list do
			local f = House.floor(c.id, p.X)
			if House.inside(c.id, p.X, p.Z, 0.8) and p.Y > f - 0.5 and p.Y < f + TALL then
				floor = f
			end
		end
		self.fall:burst(at.Position, family, wide, ORIGIN.Y + floor)
	end
	folder.Parent = workspace
	return self
end

function World.at(_: World, x: number, z: number, h: number): Vector3
	return ORIGIN + V(x, h, z)
end

-- how much of a change is there when so much winter lies on its place
local function share(which: number, winter: number): number
	if which == 1 then
		return math.clamp((1 - winter) * 1.7, 0, 1)
	end
	return math.clamp(winter * 1.7, 0, 1)
end

-- lets the seasons come and go: winter(x) says how much winter there is at a place
function World.turn(self: World, winter: (x: number) -> number, both: number?)
	for _, c in self.changes do
		local on
		if c.how == "sky" then
			-- the sky of both seasons comes up in front of the one that is there
			local w = both or 0
			if c.season == 5 then
				on = math.clamp(w * 1.4, 0, 1)
			else
				on = if (c.season == 3) == (self.season == 1) and w < 0.75 then 1 else 0
			end
		elseif c.season == 8 then
			on = if both then math.clamp(both * 1.6, 0, 1) else 0
		elseif c.season > 5 then -- blown into the rooms, only at the end
			on = if both then share(c.season - 5, winter(c.x)) * math.clamp(both * 2.2 - 0.5, 0, 1) else 0
		else
			on = if c.how == "ground" then math.clamp((winter(c.x) - 0.9) * 10, 0, 1) else share(c.season, winter(c.x))
		end
		if self.shown[c] == on then
			continue
		end
		self.shown[c] = on
		local p = c.part
		p.Transparency = if on <= 0.001
			then 1
			elseif c.how == "fade" or c.how == "sky" then 1 - (1 - c.clear) * on
			else c.clear
		if c.how == "rise" or c.how == "ground" then
			p.CFrame = c.cf - V(0, c.deep * (1 - on), 0)
		elseif c.how == "grow" then
			p.Size = c.size * math.max(on, 0.05)
		end
		if c.how ~= "fade" and c.how ~= "sky" then
			p.CastShadow = on > 0.5
		end
	end
end

function World.paint(self: World, season: number)
	self.season = season
	self.mixed = nil
	self:turn(function()
		return if season == 1 then 0 else 1
	end)
	for _, p in self.props do
		p.season(season)
	end
	self.fall:season(season)
	self:sun(season)
end

function World.reset(self: World, things: { [string]: boolean }, moved: { [string]: { number } }, season: number)
	self.marks:ClearAllChildren()
	self.breaths = {}
	self:paint(season)
	self:front(0)
	for id, prop in self.props do
		local t = House.thing[id]
		local here = things[id] ~= nil
		prop.model.Parent = if here then self.folder else nil
		if here then
			prop.set(things[id], true)
			local m = moved[id]
			if m then
				prop.place(C(ORIGIN + V(m[1], m[2] - t.y, m[3])) * A(0, m[4], 0))
			else
				prop.place(World.foot(t, t.x, t.z, t.y, t.yaw, ORIGIN))
			end
		end
	end
	self.moving = {}
end

function World.wake(self: World, id: string)
	self.moving[id] = true
end

-- the lamps of the room you stand in throw shadows, and every flame lives
local tick = 0
function World.lamps(self: World, dt: number)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	local duck = Season.shock
	local near: { { d: number, light: PointLight } } = {}
	tick += dt
	for _, p in self.props do
		local light = p.light
		if light and p.model.Parent then
			local ring = light.Parent :: Attachment
			local d = ring.WorldPosition - eye
			local far = Vector3.new(d.X, d.Y * 2.4, d.Z).Magnitude
			if far < 34 or self.whole then
				p.flicker(now, duck)
			end
			if tick > 0.3 and p.on then
				table.insert(near, { d = far, light = light })
			end
		end
	end
	if tick > 0.3 then
		tick = 0
		table.sort(near, function(a: { d: number }, b: { d: number }): boolean
			return a.d < b.d
		end)
		for i, n in near do
			local on = i <= SHADOWS and n.d < 40
			if n.light.Shadows ~= on then
				n.light.Shadows = on
			end
		end
	end
end

local function swing(self: World)
	local turned = CFrame.identity
	for i, d in self.doors do
		local leaf = self.leaves[i]
		if leaf then
			turned = C(leaf.hinge) * A(0, -leaf.side * self.opened * WIDE, 0) * C(-leaf.hinge)
		end
		local at = turned * d.hinge * A(0, -d.side * self.ajar * 1.75, 0)
		for _, p in d.items do
			p.part.CFrame = at * p.cf
		end
	end
end

-- holds the front door at 0 (shut) to 1 (open); nil lets it open by itself again for whoever comes near
function World.door(self: World, amount: number?)
	self.held = amount
end

-- what the house itself says: the fire crackles, the clock ticks
local second = 0
local function hum(self: World, eye: Vector3)
	local now = os.clock()
	if now < second then
		return
	end
	local hearth, clock = self.props.hearth, self.props.hclock
	local here = "" -- the room the eye is in
	for _, c in House.list do
		if House.inside(c.id, eye.X, eye.Z, 0.3) and eye.Y > c.y - 1 and eye.Y < c.y + TALL + 1 then
			here = c.id
		end
	end
	local d = ((hearth.middle() - ORIGIN) - eye).Magnitude
	Sound.fire(
		if hearth.on then math.clamp(1 - d / 40, 0, 1) ^ 1.4 * (if here == "parlour" then 1 else 0.5) else 0,
		here ~= "parlour"
	)
	if math.floor(now) ~= math.floor(second) and here ~= "" then
		Sound.at("tock", clock.middle() + V(0, 6, 0), 1, if here == "hall" then 0 else 1)
	end
	second = now + 0.24
end

function World.step(self: World, dt: number)
	self:lamps(dt)
	local eye = workspace.CurrentCamera.CFrame.Position - ORIGIN
	hum(self, eye)
	self.motes.CFrame = C(ORIGIN + eye + workspace.CurrentCamera.CFrame.LookVector * 9)
	self.fall:step(dt, eye)
	Season.eye(eye)
	if Season.shock > 0.5 and self.fear <= 0.5 then
		local last = Things.last
		self:fright(if last then last.middle() + V(0, 2, 0) else eye + ORIGIN)
	end
	self.fear = Season.shock
	-- the front door opens for whoever comes near
	local near = math.abs(eye.X - 43) < 5 and eye.Z > -5 and eye.Z < 6 and eye.Y < 9 and self.opened == 0
	local want = self.held or (if near then 1 else 0)
	if not self.held and self.shutting ~= near then
		self.shutting = near
		Sound.at(if near then "open" else "shut", ORIGIN + V(43, 4, 0), 0.7)
	end
	if self.ajar ~= want then
		local go = (want - self.ajar) * math.min(1, dt * 5)
		self.ajar = if math.abs(want - self.ajar) < 0.004 then want else self.ajar + go
		swing(self)
	end
	for id in self.moving do
		if not self.props[id].step(dt) then
			self.moving[id] = nil
		end
	end
end

function World.print(self: World, x: number, z: number, yaw: number, left: boolean, family: number)
	local template = Shape.keep("sole", sole)[1]
	if not template then
		return
	end
	local p = template:Clone()
	local side = if left then -0.35 else 0.35
	p.CFrame = C(ORIGIN + V(x, 0.09, z)) * A(0, yaw + (if left then 0.12 else -0.12), 0) * C(side, 0, 0)
	p.Color = Paint.Ink:Lerp(Paint.Shed[family], 0.25)
	p.Transparency = 0.25
	p.CastShadow = false
	p.Parent = self.marks
	local list = self.marks:GetChildren()
	if #list > 90 then
		list[1]:Destroy()
	end
end

function World.breath(self: World, window: string, family: number)
	local template = Shape.keep("mist", mist)[1]
	for _, w in House.windows do
		if w.id == window and template then
			local p = self.breaths[window]
			if not p or not p.Parent then
				p = template:Clone()
				p.CastShadow = false
				p.Parent = self.marks
				self.breaths[window] = p
			end
			p.CFrame = C(ORIGIN + V(w.x + 0.9, House.cells[w.cell].y + 5.3, -0.12))
			p.Color = Paint.Shed[family]:Lerp(Paint.White, 0.7)
			p.Transparency = 1
			TweenService:Create(p, TweenInfo.new(0.7), { Transparency = 0.62 }):Play()
			task.delay(5, function()
				if p.Parent then
					TweenService:Create(p, TweenInfo.new(3), { Transparency = 1 }):Play()
				end
			end)
			return
		end
	end
end

-- the front swings open like a doll's house
function World.front(self: World, alpha: number)
	if alpha == self.opened then
		return
	end
	self.opened = alpha
	if self.whole ~= (alpha > 0) then
		for _, n in self.rays do
			n.Enabled = alpha <= 0
		end
	end
	self.whole = alpha > 0
	for i, p in self.ring.flames do
		p.Transparency = if alpha > i / 9 then 0 else 1
	end
	self.ring.light.Enabled = alpha > 0
	self.ring.light.Brightness = 1.1 * alpha
	for i, leaf in self.leaves do
		local turned = C(leaf.hinge) * A(0, -leaf.side * alpha * WIDE, 0) * C(-leaf.hinge)
		for _, p in leaf.items do
			p.part.CFrame = turned * p.cf
		end
		if i == 1 then
			local t = House.thing.lpicture
			self.props.lpicture.place(turned * World.foot(t, t.x, t.z, t.y, t.yaw, ORIGIN))
		end
	end
	swing(self)
end

-- x of the house -> how much winter is there at the end (autumn left, winter right)
function World.blend(x: number): number
	local t = math.clamp((x - 18) / 50, 0, 1)
	return t * t * (3 - 2 * t)
end

-- both seasons flow into each other; wave 0 to 1
function World.merge(self: World, from: number, wave: number)
	local function mix(x: number): number
		local goal = World.blend(x)
		-- it comes in from the side of the others
		local d = if from == 1 then (140 - x) / 200 else (x + 60) / 200
		local w = math.clamp(wave * 2 - d, 0, 1)
		w = w * w * (3 - 2 * w)
		local start = if from == 1 then 0 else 1
		return start + (goal - start) * w
	end
	self.mixed = wave
	self:turn(mix, wave)
	self.fall:pour(wave)
	for id, p in self.props do
		if p.light then
			local m = mix(House.thing[id].x)
			p.light.Color = Paint.Glow[1]:Lerp(Paint.Glow[2], m)
			for _, f in p.flame do
				f.Color = Paint.Flame[1]:Lerp(Paint.Flame[2], m)
			end
		end
	end
end

World.Origin = ORIGIN
return World
