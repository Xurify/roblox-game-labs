--!strict
--[[ Builds the house and the garden from Sim/House. Plain shapes; the next builder replaces this file and keeps the functions:

  local w = World.new(season)
  w:at(x, z, height) -> Vector3           house studs to the world (height is over the ground floor)
  w.props[id]                             see Things
  w:reset(things, moved, extras)          everything as a round starts
  w:print(x, z, yaw, left, family) w:breath(window, family) w:creak(board)
  w:step(dt)                              moving things only
  w:front(alpha)                          the front wall fades: 0 = there, 1 = open like a stage
  World.room(cell, parent, origin)        only one room, for the stage at the end
]]
local TweenService = game:GetService("TweenService")

local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Decor = require(script.Parent.Decor)
local Lantern = require(script.Parent.Lantern)
local Make = require(script.Parent.Make)
local Paint = require(script.Parent.Paint)
local Rooms = require(script.Parent.Rooms)
local Shape = require(script.Parent.Shape)
local Season = require(script.Parent.Season)
local Skins = require(script.Parent.Skins)
local Things = require(script.Parent.Things)

local World = {}
World.__index = World
World.loaded = 0 -- 0 to 1 while the house is being made

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local ORIGIN = V(-43, 2, 0)
local TALL = House.Tall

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
		strips: { { part: BasePart, x: number, kind: string } },
		snow: { ParticleEmitter },
		doorOpen: number,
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
		else
			Rooms.draw(id, pens, function()
				return pens
			end, { x0 = x0, x1 = x1 })
			Decor.room(id, pens, { x0 = x0, x1 = x1 })
			-- what one sees through the openings to the stairs: a floor and a wall, not a black hole
			local k = House.cells[id]
			local look = Rooms.Looks.mainstairs
			Rooms.plate(pens("boards"), x0, x1, 22.5, 29, k.y, true, look.trim)
			Make.part(parent, V(x1 - x0, TALL + 1, 0.5), at * C((x0 + x1) / 2, k.y + TALL / 2, 29.5), Rooms.Dark)
		end
		Shape.put(Shape.parts(pens, Rooms.warp), parent, at)
	end)
end

local function roofs(front: Instance, garden: Instance, origin: Vector3)
	-- the outside of the front wall
	local holes: { Make.Hole } = {}
	for _, id in House.rooms do
		for _, h in Rooms.windows(id) do
			table.insert(holes, h)
		end
	end
	table.insert(holes, { a0 = 40.5, a1 = 45.5, y0 = 0, y1 = 9 })
	Make.wall(front, origin, "z", -0.75, 0.5, -1, 87, -1.5, 26, holes, Paint.Front, M.WoodPlanks)
	Make.wall(front, origin, "z", -0.75, 0.5, 28, 58, 26, 39, holes, Paint.Front, M.WoodPlanks)
	for _, y in { 12.6, 25.6 } do
		Make.part(front, V(89, 0.9, 0.5), C(origin + V(43, y, -1.15)), Paint.WoodDark, M.Wood)
	end
	for _, x in { -0.8, 28.5, 57.5, 86.8 } do
		Make.part(front, V(1, 27.5, 0.6), C(origin + V(x, 12.2, -1.15)), Paint.WoodDark, M.Wood)
	end
	-- roofs stay when the front opens
	local function slope(x0: number, y0: number, x1: number, y1: number)
		local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
		local tilt = math.atan2(y1 - y0, x1 - x0)
		Make.part(
			garden,
			V(len + 0.6, 0.9, 34),
			C(origin + V((x0 + x1) / 2, (y0 + y1) / 2, 14.2)) * A(0, 0, tilt),
			Paint.Roof,
			M.Slate
		)
		Make.part(
			garden,
			V(len + 0.6, 1.2, 0.6),
			C(origin + V((x0 + x1) / 2, (y0 + y1) / 2 - 0.2, -3)) * A(0, 0, tilt),
			Paint.WoodDark,
			M.Wood
		)
	end
	slope(-4, 25, 28.6, 38)
	slope(57.4, 38, 90, 25)
	slope(25.5, 36.5, 43, 53)
	slope(43, 53, 60.5, 36.5)
	Make.part(garden, V(4, 14, 4), C(origin + V(15, 38, 16)), Make.hex("7D5146"), M.Brick)
	Make.part(garden, V(4, 12, 4), C(origin + V(71, 37, 20)), Make.hex("7D5146"), M.Brick)
	-- the gable over the attic, in steps behind the slopes
	for i = 0, 6 do
		local w = 28 - i * 4.2
		Make.part(front, V(w, 2, 0.5), C(origin + V(43, 40 + i * 2, -0.75)), Paint.Front, M.WoodPlanks)
	end
	-- gables of the side roofs
	for i = 0, 5 do
		local w = 27 - i * 4.8
		Make.part(front, V(w, 2, 0.5), C(origin + V(28 - w / 2, 27 + i * 2, -0.75)), Paint.Front, M.WoodPlanks)
		Make.part(front, V(w, 2, 0.5), C(origin + V(58 + w / 2, 27 + i * 2, -0.75)), Paint.Front, M.WoodPlanks)
	end
	-- outer side walls
	Make.wall(garden, origin, "x", -0.75, 0.5, -1, 30, -1.5, 26, {}, Paint.Front, M.WoodPlanks)
	Make.wall(garden, origin, "x", 86.75, 0.5, -1, 30, -1.5, 26, {}, Paint.Front, M.WoodPlanks)
end

-- the seven rooms and the four stairs
function World.shell(folder: Instance, open: Instance)
	Skins.load(Skins.names, function()
		World.loaded += 0.5 / #Skins.names
	end)
	Lantern.load()
	local left = 0
	local total = #House.rooms + 5
	local function job(fn: () -> ())
		left += 1
		task.spawn(function()
			fn()
			left -= 1
			World.loaded += 0.5 / total
		end)
	end
	local fronts = { Shape.pens(), Shape.pens() }
	for _, id in House.rooms do
		job(function()
			local pens = Shape.pens()
			Rooms.draw(id, pens, function(x: number, y: number): Shape.Pens
				return fronts[if x < (if y > 26 then 47 else 43) then 1 else 2]
			end)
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
	for _, pens in fronts do
		job(function()
			Shape.put(Shape.parts(pens, Rooms.warp), open, C(ORIGIN))
		end)
	end
	while left > 0 do
		task.wait()
	end
	Things.load()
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
	local self = setmetatable({
		folder = folder,
		open = open,
		garden = garden,
		props = {},
		moving = {},
		season = season,
		marks = marks,
		breaths = {},
		strips = {},
		snow = {},
		doorOpen = 0,
		whole = false,
	}, World) :: World
	World.shell(folder, open)
	roofs(open, garden, ORIGIN)
	for _, t in House.things do
		local prop = Things.build(t, folder, World.foot(t, t.x, t.z, t.y, t.yaw, ORIGIN), season)
		self.props[t.id] = prop
	end
	-- garden: strips from left to right, so that the seasons can flow through them
	for i = 0, 15 do
		local x = -117 + i * 20 + 10
		local p = Make.part(garden, V(20, 4, 220), C(ORIGIN + V(x, -3.5, -40)), Paint.Ground[season], M.Grass)
		table.insert(self.strips, { part = p :: BasePart, x = x, kind = "ground" })
	end
	Make.part(garden, V(18, 1.2, 12), C(ORIGIN + V(43, -0.75, -7)), Paint.WoodLight, M.WoodPlanks)
	Make.part(garden, V(9, 0.8, 3), C(ORIGIN + V(43, -1.2, -14)), Paint.WoodLight, M.WoodPlanks)
	for _, x in { 35, 51 } do
		Make.part(garden, V(0.6, 4, 0.6), C(ORIGIN + V(x, 1.8, -12.4)), Paint.WoodDark, M.Wood)
	end
	local rng = Random.new(5)
	for i = 1, 30 do
		local a = i / 30 * math.pi * 2
		local x, z = 43 + math.cos(a) * rng:NextNumber(72, 105), 10 + math.sin(a) * rng:NextNumber(48, 80)
		if z < -20 and math.abs(x - 43) < 58 then
			x = 43 + (if x > 43 then 1 else -1) * rng:NextNumber(60, 90)
		end
		local h = rng:NextNumber(12, 20)
		Make.part(
			garden,
			V(h, 1.6, 1.6),
			C(ORIGIN + V(x, h / 2 - 1.5, z)) * A(0, 0, math.pi / 2),
			Paint.WoodDark,
			M.Wood,
			Enum.PartType.Cylinder
		)
		for j = 0, 2 do
			local s = rng:NextNumber(8, 12) - j * 2.4
			local crown = Make.part(
				garden,
				V(s, s * 0.9, s),
				C(ORIGIN + V(x + rng:NextNumber(-2, 2), h - 1 + j * 4, z + rng:NextNumber(-2, 2))),
				Paint.Tree[season]:Lerp(Paint.Ink, rng:NextNumber(0, 0.18)),
				M.Grass,
				Enum.PartType.Ball
			)
			table.insert(self.strips, { part = crown :: BasePart, x = x, kind = "tree" })
		end
	end
	-- what falls outside
	for i = 1, 2 do
		local sky =
			Make.part(garden, V(150, 1, 60), C(ORIGIN + V(43 + (if i == 1 then -80 else 80), 60, -38)), Paint.White)
		sky.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Rate = 60
		e.Lifetime = NumberRange.new(9, 12)
		e.Speed = NumberRange.new(5, 8)
		e.SpreadAngle = Vector2.new(12, 12)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Rotation = NumberRange.new(0, 360)
		e.Parent = sky
		table.insert(self.snow, e)
	end
	self:fall(1, season)
	self:fall(2, season)
	folder.Parent = workspace
	return self
end

function World.at(_: World, x: number, z: number, h: number): Vector3
	return ORIGIN + V(x, h, z)
end

function World.fall(self: World, side: number, season: number)
	local e = self.snow[side]
	e.Color = ColorSequence.new(Paint.Shed[season])
	e.Size = NumberSequence.new(if season == 1 then 0.75 else 0.5)
	e.LightEmission = if season == 1 then 0.1 else 0.5
	e.Rate = if season == 1 then 26 else 110
end

function World.paint(self: World, season: number)
	self.season = season
	for _, s in self.strips do
		s.part.Color = if s.kind == "ground" then Paint.Ground[season] else Paint.Tree[season]
	end
	for _, p in self.props do
		p.season(season)
	end
	self:fall(1, season)
	self:fall(2, season)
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
			local holder = light.Parent :: BasePart
			local d = holder.Position - eye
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
			local on = i <= 3 and n.d < 40
			if n.light.Shadows ~= on then
				n.light.Shadows = on
			end
		end
	end
end

function World.step(self: World, dt: number)
	self:lamps(dt)
	for id in self.moving do
		if not self.props[id].step(dt) then
			self.moving[id] = nil
		end
	end
end

function World.print(self: World, x: number, z: number, yaw: number, left: boolean, family: number)
	local side = if left then -0.35 else 0.35
	local cf = C(ORIGIN + V(x, 0.13, z)) * A(0, yaw, 0) * C(side, 0, 0)
	local tint = Paint.Ink:Lerp(Paint.Shed[family], 0.25)
	Make.part(self.marks, V(0.45, 0.02, 0.8), cf * C(0, 0, -0.25), tint, M.SmoothPlastic)
	Make.part(self.marks, V(0.4, 0.02, 0.4), cf * C(0, 0, 0.5), tint, M.SmoothPlastic)
	local list = self.marks:GetChildren()
	if #list > 90 then
		list[1]:Destroy()
		list[2]:Destroy()
	end
end

function World.breath(self: World, window: string, family: number)
	for _, w in House.windows do
		if w.id == window then
			local p = self.breaths[window]
			if not p then
				p = Make.part(
					self.marks,
					V(0.06, 2.6, 2.6),
					C(ORIGIN + V(w.x + 0.9, House.cells[w.cell].y + 5.3, -0.12)) * A(0, math.pi / 2, 0),
					Paint.White,
					M.SmoothPlastic,
					Enum.PartType.Cylinder
				)
				p.CastShadow = false
				self.breaths[window] = p
			end
			p.Color = Paint.Shed[family]:Lerp(Paint.White, 0.6)
			p.Transparency = 1
			TweenService:Create(p, TweenInfo.new(0.7), { Transparency = 0.35 }):Play()
			task.delay(5, function()
				if p.Parent then
					TweenService:Create(p, TweenInfo.new(3), { Transparency = 1 }):Play()
				end
			end)
			return
		end
	end
end

-- the front opens like a stage
function World.front(self: World, alpha: number)
	for _, d in self.open:GetChildren() do
		if d:IsA("BasePart") then
			local base = (d:GetAttribute("T") or d.Transparency) :: number
			d:SetAttribute("T", base)
			d.Transparency = base + (1 - base) * alpha
			d.CastShadow = alpha < 0.5
		end
	end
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
	for _, s in self.strips do
		local list: { Color3 } = if s.kind == "ground" then Paint.Ground else Paint.Tree
		s.part.Color = list[1]:Lerp(list[2], mix(s.x))
	end
	for id, p in self.props do
		if p.light then
			local m = mix(House.thing[id].x)
			p.light.Color = Paint.Glow[1]:Lerp(Paint.Glow[2], m)
			for _, f in p.flame do
				f.Color = Paint.Flame[1]:Lerp(Paint.Flame[2], m)
			end
		end
	end
	if wave > 0.4 then
		self:fall(1, 1)
		self:fall(2, 2)
	end
end

World.Origin = ORIGIN
return World
