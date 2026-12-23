--!strict
-- Draws the room and the hall. Everything solid comes from Room.Solids, so what you see is what you walk on.
--   local h = House.new(parent)      build (once)
--   h:prepared(id, now)              something was prepared; now = true: already there, without the movement
--   h:reset()                        a new evening
--   h:step(dt, t, close, focus, size)   fire, fish, clock, snow, wool around you
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Look = require(script.Parent.Look)
local Sim = ReplicatedStorage:WaitForChild("Shared", 10).Sim
local Room = require(Sim.Room)

local House = {}
House.__index = House
local rgb, v3, cf, ang = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local WARM, FIRE, MOON = rgb(255, 214, 150), rgb(255, 150, 70), rgb(150, 178, 255)

export type House = typeof(setmetatable(
	{} :: {
		folder: Folder,
		drawers: { { part: Part, open: CFrame, shut: CFrame } },
		wool: { Part },
		ruler: { Part },
		dust: { { part: Part, home: CFrame, out: CFrame } },
		crumbs: { Part },
		lever: { stick: Part, on: CFrame, off: CFrame },
		flap: Part,
		flapAt: number,
		fires: { PointLight },
		fish: { { parts: { Part }, r: number, y: number, v: number, a: number } },
		hands: { Part },
		pendulum: Part,
		tufts: { Part },
		tuftAt: Vector3,
		tuftSize: number,
		bulbs: { { part: Part, light: PointLight?, a: number } },
		marks: { [string]: Model }, -- what to light up for each preparation
		winds: { ParticleEmitter },
		clock: number,
		done: { [string]: boolean },
	},
	House
))

local function tween(p: Instance, time: number, to: any, style: Enum.EasingStyle?)
	TweenService:Create(p, TweenInfo.new(time, style or Enum.EasingStyle.Back, Enum.EasingDirection.Out), to):Play()
end

function House.new(parent: Instance): House
	local folder = Instance.new("Folder")
	folder.Name = "House"
	folder.Parent = parent
	local self = setmetatable({
		folder = folder,
		drawers = {},
		wool = {},
		ruler = {},
		dust = {},
		crumbs = {},
		lever = nil :: any,
		flap = nil :: any,
		flapAt = 0,
		fires = {},
		fish = {},
		hands = {},
		pendulum = nil :: any,
		tufts = {},
		tuftAt = Vector3.zero,
		tuftSize = 0,
		bulbs = {},
		marks = {},
		winds = {},
		clock = 0,
		done = {},
	}, House) :: House
	for _, id in { "drawers", "points", "biscuit" } do
		self.marks[id] = Look.model(folder, id)
	end

	-- floors and ceilings
	local function slab(
		kind: string,
		x0: number,
		x1: number,
		y0: number,
		y1: number,
		z0: number,
		z1: number,
		c: Color3,
		m: Enum.Material
	)
		local p = Look.box(folder, kind, v3(x0, y0, z0), v3(x1, y1, z1))
		p.Color, p.Material = c, m
		return p
	end
	for i = 0, 14 do -- floor boards, 12 studs wide
		local shade = 0.86 + 0.14 * ((i * 7) % 5) / 4
		slab("floor", 0, 244, -4, 0, i * 12, i * 12 + 11.8, Color3.new(0.5 * shade, 0.32 * shade, 0.2 * shade), M.Wood)
	end
	slab("floor", 0, 244, -5, -0.3, 0, 180, rgb(40, 26, 20), M.Wood)
	slab("ceiling", -8, 248, 84, 88, -8, 188, rgb(196, 176, 156), M.Plaster)
	for i = 0, 7 do
		for j = 0, 4 do -- tiles of 25
			slab(
				"tile",
				248 + i * 25 + 0.15,
				248 + i * 25 + 24.85,
				-4,
				0,
				50 + j * 26 + 0.15,
				50 + j * 26 + 25.85,
				if (i + j) % 2 == 0 then rgb(186, 184, 180) else rgb(92, 104, 126),
				M.Marble
			)
		end
	end
	slab("floor", 244, 456, -5, -0.3, 42, 188, rgb(50, 52, 60), M.Slate)
	slab("ceiling", 248, 456, 84, 88, 42, 188, rgb(150, 156, 176), M.Plaster)
	slab("floor", 240, 360, -4, 0, 16, 50, rgb(70, 54, 44), M.WoodPlanks)
	slab("floor", 456, 472, -4, 0, 140, 160, rgb(96, 72, 54), M.WoodPlanks)

	for _, s in Room.Solids do
		if s.need == "drawers" then
			if s.climb then
				local p = Look.box(folder, "wool", v3(s.x0, s.y0, s.z0), v3(s.x1, s.y1 + 0.1, s.z1))
				p.Transparency = 1
				table.insert(self.wool, p)
			else
				local p = Look.box(self.marks.drawers, "drawer", v3(s.x0, s.y0 + 0.2, s.z0), v3(s.x1, s.y1, s.z1))
				local open = p.CFrame
				local shut = open + v3(213.6 - s.x0, 0, 0)
				p.CFrame = shut
				table.insert(self.drawers, { part = p, open = open, shut = shut })
			end
		elseif s.need == "ruler" then
			local p = Look.box(folder, "ruler", v3(s.x0, s.y0, s.z0), v3(s.x1, s.y1, s.z1))
			p.Transparency = 1
			table.insert(self.ruler, p)
		elseif s.kind == "flap" then
			self.flap = Look.box(folder, "flap", v3(243.4, 0.1, 66.1), v3(244, 5.7, 73.9))
		elseif not s.hidden then
			local p = Look.box(folder, s.kind, v3(s.x0, s.y0, s.z0), v3(s.x1, s.y1, s.z1))
			if s.r then
				p.Shape = Enum.PartType.Cylinder
				p.Size = v3(s.y1 - s.y0, s.r * 2, s.r * 2)
				p.CFrame *= ang(0, 0, math.pi / 2)
			elseif s.kind == "present" then
				p.Color = Color3.fromHSV((s.x0 * 0.37) % 1, 0.62, 0.68)
			end
		end
	end
	local function add(shape: string, size: Vector3, at: CFrame, c: Color3, m: Enum.Material?, clear: number?): Part
		return Look.part(folder, shape, size, at, c, m, clear)
	end

	-- skirting boards
	local SK = rgb(222, 210, 190)
	for _, s in
		{
			{ 0, 240, 0, 0.8 },
			{ 0, 240, 179.2, 180 },
			{ 0, 0.8, 0, 180 },
			{ 239.2, 240, 27, 58 },
			{ 239.2, 240, 82, 180 },
		}
	do
		add("box", v3(s[2] - s[1], 5, s[4] - s[3]), cf((s[1] + s[2]) / 2, 2.5, (s[3] + s[4]) / 2), SK, M.Wood)
	end
	for _, s in
		{ { 248, 456, 179.2, 180 }, { 447.2, 448, 50, 146.6 }, { 447.2, 448, 153.4, 180 }, { 248, 248.8, 82, 180 } }
	do
		add("box", v3(s[2] - s[1], 5, s[4] - s[3]), cf((s[1] + s[2]) / 2, 2.5, (s[3] + s[4]) / 2), SK, M.Wood)
	end
	add("box", v3(0.8, 2.3, 6.8), cf(447.6, 3.85, 150), SK, M.Wood)

	-- the little door: light behind it, a frame, a lamp, and the door standing open
	local door = Room.Door
	local glow = add("box", v3(0.3, 2.7, 6), cf(471.8, 1.4, 150), rgb(255, 206, 120), M.Neon)
	Look.light(glow, rgb(255, 196, 110), 3, 26)
	add("box", v3(0.5, 0.4, 7), cf(447, 2.95, 150), rgb(196, 74, 62), M.Wood)
	add("box", v3(0.5, 2.9, 0.5), cf(447, 1.45, 146.75), rgb(196, 74, 62), M.Wood)
	add("box", v3(0.5, 2.9, 0.5), cf(447, 1.45, 153.25), rgb(196, 74, 62), M.Wood)
	add("box", v3(0.25, 2.6, 3), cf(445.8, 1.3, 154.4) * ang(0, -0.5, 0), rgb(214, 92, 74), M.Wood)
	local lamp = add("ball", v3(0.7, 0.7, 0.7), cf(446.4, 3.7, 150), rgb(255, 220, 140), M.Neon)
	Look.light(lamp, rgb(255, 190, 100), 4, 40, true)
	add("box", v3(5, 0.12, 5), cf(444.6, 0.06, 150), rgb(196, 96, 92), M.Fabric)
	local _ = door

	-- inside the walls: light falls in through the cracks
	for _, at in { v3(262, 3.4, 26.8), v3(296, 3.4, 26.8), v3(330, 3.4, 26.8), v3(353.8, 3.4, 40), v3(464, 2.6, 152.8) } do
		Look.light(add("ball", v3(0.5, 0.5, 0.5), cf(at), WARM, M.Neon), rgb(255, 176, 96), 1.5, 34)
	end

	-- carpet
	local wool = Room.Wool
	add(
		"box",
		v3(wool.x1 - wool.x0, 0.3, wool.z1 - wool.z0),
		cf((wool.x0 + wool.x1) / 2, 0.05, (wool.z0 + wool.z1) / 2),
		rgb(168, 58, 62),
		M.Fabric
	)
	add("box", v3(wool.x1 - wool.x0 - 10, 0.3, wool.z1 - wool.z0 - 10), cf(144, 0.08, 64), rgb(220, 176, 112), M.Fabric)
	add("box", v3(wool.x1 - wool.x0 - 16, 0.3, wool.z1 - wool.z0 - 16), cf(144, 0.11, 64), rgb(150, 48, 58), M.Fabric)
	for i = 1, 260 do
		self.tufts[i] = add("egg", v3(0.5, 2.8, 0.5), cf(0, -20, 0), rgb(168, 58, 62), M.Fabric)
	end

	-- the tree: rings of green, a star, bulbs
	for i = 0, 7 do
		local r = 21 - i * 2.5
		local ring =
			add("tube", v3(r * 2, 5.4, r * 2), cf(46, 17 + i * 6.6, 140), rgb(38 + i * 3, 92 + i * 4, 60), M.Grass)
		ring.CanQuery = true
		for k = 0, 8 - i do
			local a = k / (9 - i) * math.pi * 2 + i * 0.7
			local b = add(
				"ball",
				v3(2, 2, 2),
				cf(46 + math.cos(a) * (r + 0.6), 14.6 + i * 6.6, 140 + math.sin(a) * (r + 0.6)),
				Color3.fromHSV((k * 0.21 + i * 0.13) % 1, 0.55, 1),
				M.Neon
			)
			table.insert(self.bulbs, { part = b, light = nil, a = a * 3 + i })
		end
	end
	local star = add("ball", v3(5, 5, 5), cf(46, 73, 140), rgb(255, 226, 140), M.Neon)
	for _, at in { v3(68, 24, 124), v3(30, 34, 118), v3(60, 50, 152) } do
		Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(at), WARM, nil, 1), rgb(255, 196, 130), 1.1, 90)
	end
	Look.light(star, WARM, 0.8, 70)

	-- fire
	add("box", v3(32, 24, 9), cf(120, 13, 9.2), rgb(28, 20, 20), M.Slate)
	add("box", v3(64, 3, 18), cf(120, 40.6, 8), rgb(104, 64, 44), M.Wood)
	for i = -1, 1 do
		add(
			"tube",
			v3(3.4, 16, 3.4),
			cf(120 + i * 5, 3.6 + math.abs(i), 12.4) * ang(0, 0.4 * i, math.pi / 2),
			rgb(74, 44, 32),
			M.Wood
		)
	end
	local heart = add("egg", v3(16, 9, 4), cf(120, 7, 13), rgb(255, 140, 50), M.Neon, 0.25)
	local e = Instance.new("Fire")
	e.Heat, e.Size = 14, 13
	e.Color, e.SecondaryColor = rgb(255, 150, 60), rgb(255, 80, 40)
	e.Parent = heart
	for _, at in { v3(120, 12, 20), v3(120, 26, 44), v3(150, 14, 34) } do
		table.insert(
			self.fires,
			Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(at), WARM, nil, 1), FIRE, 2.4, 105, #self.fires == 0)
		)
	end

	-- fish
	add("box", v3(31.4, 14.6, 9.4), cf(180, 31, 7), rgb(70, 170, 200), M.Glass, 0.6)
	add("box", v3(31.6, 1.6, 9.6), cf(180, 24, 7), rgb(226, 196, 140), M.Sand)
	add("box", v3(33, 1, 11), cf(180, 40.4, 7), rgb(50, 52, 60), M.Metal)
	Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(180, 34, 16), WARM, nil, 1), rgb(120, 210, 230), 1, 70)
	for i = 1, 5 do
		local c = Color3.fromHSV((0.02 + i * 0.13) % 1, 0.75, 1)
		table.insert(self.fish, {
			parts = { add("egg", v3(2.6, 1.6, 0.9), cf(), c), add("egg", v3(1.1, 1.5, 0.3), cf(), c) },
			r = 6 + i * 1.6,
			y = 26 + i * 2,
			v = (if i % 2 == 0 then 1 else -1) * (0.3 + i * 0.05),
			a = i * 1.7,
		})
	end

	-- grandfather clock: the big hand is at twelve when the little door shuts
	add("tube", v3(12, 0.6, 12), cf(204, 58, 167.6) * ang(math.pi / 2, 0, 0), rgb(250, 238, 208), M.SmoothPlastic)
	Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(204, 56, 158), WARM, nil, 1), WARM, 0.8, 30)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		add("box", v3(0.6, 1.4, 0.3), cf(204 - math.sin(a) * 5, 58 + math.cos(a) * 5, 167.2), rgb(70, 46, 40))
	end
	self.hands[1] = add("box", v3(0.7, 4.8, 0.3), cf(204, 58, 167), rgb(60, 40, 40))
	self.hands[2] = add("box", v3(0.9, 3.2, 0.3), cf(204, 58, 166.8), rgb(60, 40, 40))
	add("box", v3(9, 34, 0.4), cf(204, 28, 167.8), rgb(40, 26, 24), M.Glass, 0.2)
	self.pendulum =
		add("tube", v3(4.4, 0.6, 4.4), cf(204, 16, 167.3) * ang(math.pi / 2, 0, 0), rgb(232, 186, 92), M.Metal)

	-- windows on the winter night
	for _, w in { { 96, 150 }, { 300, 330 }, { 356, 386 } } do
		local x = (w[1] + w[2]) / 2
		add("box", v3(w[2] - w[1], 34, 0.4), cf(x, 57, 179.7), rgb(34, 48, 92), M.Neon, 0.3)
		add("box", v3(w[2] - w[1] + 4, 2.4, 3), cf(x, 39, 178.8), SK, M.Wood)
		add("box", v3(w[2] - w[1] + 4, 2, 1.6), cf(x, 75, 179.2), SK, M.Wood)
		add("box", v3(1.2, 36, 1), cf(x, 57, 179.3), SK, M.Wood)
		add("box", v3(w[2] - w[1], 1.2, 1), cf(x, 57, 179.3), SK, M.Wood)
		local l = add("box", v3(w[2] - w[1], 1, 1), cf(x, 56, 172), MOON, nil, 1)
		Look.light(l, MOON, if x > 240 then 1 else 0.6, 110)
		local snow = Instance.new("ParticleEmitter")
		snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		snow.Color = ColorSequence.new(rgb(230, 238, 255))
		snow.Size = NumberSequence.new(0.5)
		snow.Rate, snow.Lifetime = 14, NumberRange.new(6)
		snow.Speed = NumberRange.new(4)
		snow.EmissionDirection = Enum.NormalId.Bottom
		snow.LightInfluence = 0
		local top = add("box", v3(w[2] - w[1] - 3, 0.2, 0.2), cf(x, 73, 179), MOON, nil, 1)
		snow.Parent = top
	end

	-- the hall: a lamp far up, coats, a crack of light under the front door
	for _, at in
		{ v3(290, 60, 110), v3(350, 60, 110), v3(410, 60, 120), v3(270, 24, 90), v3(330, 22, 150), v3(420, 20, 96) }
	do
		Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(at), MOON, nil, 1), MOON, 0.36, 110)
	end
	for i, x in { 268, 290, 316, 336, 362, 382, 406, 428 } do
		local c = Color3.fromHSV((i * 0.23) % 1, 0.35, 0.4)
		add("box", v3(12, 17, 4), cf(x, 14.6, 176.6), c, M.Fabric)
	end
	add("box", v3(0.6, 62, 34), cf(447.8, 31, 96), rgb(70, 96, 104), M.Wood)
	add("ball", v3(2.4, 2.4, 2.4), cf(446.6, 32, 84), rgb(222, 172, 84), M.Metal)
	-- warm air in the living room
	for _, at in { v3(44, 52, 56), v3(120, 56, 96), v3(200, 52, 66), v3(204, 44, 134), v3(120, 44, 150) } do
		Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(at), WARM, nil, 1), WARM, 0.5, 120)
	end
	Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(20, 42, 85), WARM, nil, 1), WARM, 0.8, 60)
	Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(300, 3, 24), WARM, nil, 1), rgb(255, 170, 90), 0.7, 40)

	-- the draughts: streaks of snow dust, a moment before they push
	for _, w in Room.Winds do
		local size = v3(w.x1 - w.x0, math.min(6, w.y1 - w.y0), w.z1 - w.z0)
		local low = if w.y0 > 1 then 26.4 else 0.3
		local at = v3((w.x0 + w.x1) / 2, low + size.Y / 2, (w.z0 + w.z1) / 2)
		-- the front of the part looks where it blows
		local turned = CFrame.lookAt(at, at + v3(w.dx, 0, w.dz))
		local across = if w.dx ~= 0 then v3(size.Z, size.Y, size.X) else size
		local gust = Instance.new("ParticleEmitter")
		gust.Texture = "rbxasset://textures/particles/smoke_main.dds"
		gust.Shape = Enum.ParticleEmitterShape.Box
		gust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		gust.EmissionDirection = Enum.NormalId.Front
		gust.Orientation = Enum.ParticleOrientation.VelocityParallel
		gust.Speed = NumberRange.new(w.push * 1.4, w.push * 2)
		gust.Lifetime = NumberRange.new(0.35, 0.6)
		gust.Rate = size.X * size.Z / 7
		gust.Size = NumberSequence.new(0.5)
		gust.Squash = NumberSequence.new(2.6)
		gust.Color = ColorSequence.new(rgb(214, 228, 255))
		gust.LightEmission = 0.5
		gust.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		gust.Enabled = false
		gust.Parent = add("box", across, turned, MOON, nil, 1)
		table.insert(self.winds, gust)
	end

	-- the front of the chest, the lever by the track, the plate of the biscuit
	for _, y in { 5, 11.5, 18, 23.6 } do
		add("box", v3(0.3, 0.5, 30), cf(213.9, y + 3, 113), rgb(110, 74, 48), M.Wood)
	end
	add("box", v3(4, 1.6, 3), cf(88, 0.8, 145), rgb(70, 118, 160), M.Metal)
	local stick = add("tube", v3(0.8, 7, 0.8), cf(), rgb(232, 90, 70), M.Metal)
	self.lever = {
		stick = stick,
		off = cf(88, 1.6, 145) * ang(0.6, 0, 0) * cf(0, 3.4, 0) * ang(0, 0, math.pi / 2),
		on = cf(88, 1.6, 145) * ang(-0.6, 0, 0) * cf(0, 3.4, 0) * ang(0, 0, math.pi / 2),
	}
	stick.CFrame = self.lever.off
	stick.Parent = self.marks.points

	-- the rails: the circle and the branch
	local Train = require(Sim.Train)
	local function rail(s: number, long: number)
		local x, z, dx, dz = Train.at(s)
		local at = CFrame.lookAt(v3(x, 0.12, z), v3(x + dx, 0.12, z + dz))
		add("box", v3(4.4, 0.16, 1), at, rgb(96, 66, 46), M.Wood)
		for _, side in { -1.35, 1.35 } do
			add("box", v3(0.24, 0.3, long + 0.3), at * cf(side, 0.16, 0), rgb(170, 172, 180), M.Metal)
		end
	end
	for i = 0, 70 do
		rail(-i * (2 * math.pi * 34 / 71) - 0.01, 3)
	end
	for i = 0, math.floor(Train.Long / 3.4) do
		rail(i * 3.4, 3.4)
	end

	-- dust animals in front of the hole behind the sofa, and the crumbs they want
	for i = 1, 6 do
		local home = cf(237.4 - (i % 2) * 1.6, 0.9 + (i % 3) * 0.7, 20 + i * 1.3)
		local out = cf(207 + (i % 3) * 2.4, 0.8, 24 + i * 1.7)
		local p = add("egg", v3(2.3, 1.7, 2.1), home, rgb(150, 146, 158), M.Fabric)
		for _, side in { -0.3, 0.3 } do
			local eye = add("ball", v3(0.26, 0.26, 0.26), cf(), rgb(30, 26, 34))
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = p, eye
			w.C0 = cf(-0.95, 0.25, side)
			w.Parent = p
			eye.Anchored = false
			eye.Massless = true
		end
		p.Parent = self.marks.biscuit
		table.insert(self.dust, { part = p, home = home, out = out })
	end
	for i = 1, 9 do
		table.insert(
			self.crumbs,
			add(
				"ball",
				v3(0.6, 0.6, 0.6),
				cf(204 + (i * 1.9) % 6, 0.3, 24 + (i * 2.7) % 11),
				rgb(220, 166, 98),
				M.Sand,
				1
			)
		)
	end
	return self
end

function House.prepared(self: House, id: string, now: boolean?)
	if self.done[id] then
		return
	end
	self.done[id] = true
	local t = if now then 0.01 else 0.5
	if id == "drawers" then
		for i, d in self.drawers do
			task.delay(if now then 0 else (i - 1) * 0.28, function()
				tween(d.part, t, { CFrame = d.open })
			end)
		end
		for i, w in self.wool do
			task.delay(if now then 0 else 0.3 + i * 0.2, function()
				tween(w, t, { Transparency = 0 }, Enum.EasingStyle.Sine)
			end)
		end
	elseif id == "ruler" then
		for _, p in self.ruler do
			local at = p.CFrame
			p.CFrame = at + v3(0, 5, 0)
			p.Transparency = 0
			tween(p, if now then 0.01 else 0.35, { CFrame = at }, Enum.EasingStyle.Bounce)
		end
	elseif id == "points" then
		tween(self.lever.stick, t, { CFrame = self.lever.on })
	elseif id == "biscuit" then
		for _, c in self.crumbs do
			c.Transparency = 0
		end
		for i, d in self.dust do
			task.delay(if now then 0 else 0.4 + i * 0.12, function()
				tween(d.part, if now then 0.01 else 1.6, { CFrame = d.out }, Enum.EasingStyle.Sine)
			end)
		end
	end
end

function House.reset(self: House)
	table.clear(self.done)
	for _, d in self.drawers do
		d.part.CFrame = d.shut
	end
	for _, w in self.wool do
		w.Transparency = 1
	end
	for _, p in self.ruler do
		p.Transparency = 1
	end
	self.lever.stick.CFrame = self.lever.off
	for _, d in self.dust do
		d.part.CFrame = d.home
	end
	for _, c in self.crumbs do
		c.Transparency = 1
	end
end

-- wool stands up around you once you are small: the same places every time, so nothing swims
local function tuft(self: House, at: Vector3, size: number)
	local wool = Room.Wool
	local inside = at.X > wool.x0 - 24 and at.X < wool.x1 + 24 and at.Z > wool.z0 - 24 and at.Z < wool.z1 + 24
	local grow = math.clamp((7 - size) / 3, 0, 1)
	if (at - self.tuftAt).Magnitude < 1.6 and math.abs(grow - self.tuftSize) < 0.05 then
		return
	end
	self.tuftAt, self.tuftSize = at, grow
	local n = 0
	if inside and grow > 0 then
		local step = 2.6
		for i = -8, 8 do
			for j = -8, 8 do
				if n < #self.tufts and i * i + j * j < 72 then
					local gx, gz = at.X // step + i, at.Z // step + j
					local r = (math.sin(gx * 12.9 + gz * 78.2) * 43758.5) % 1
					local q = (math.sin(gx * 39.3 + gz * 11.1) * 24634.6) % 1
					local x, z = (gx + r) * step, (gz + q) * step
					if x > wool.x0 and x < wool.x1 and z > wool.z0 and z < wool.z1 then
						n += 1
						local p = self.tufts[n]
						local tall = (1.7 + r * 1.2) * grow
						p.Size = v3(0.55, tall, 0.55)
						p.CFrame = cf(x, tall * 0.42, z) * ang((q - 0.5) * 0.5, 0, (r - 0.5) * 0.5)
						local edge = x < wool.x0 + 5 or x > wool.x1 - 5 or z < wool.z0 + 5 or z > wool.z1 - 5
						p.Color = if edge then rgb(172, 60, 64) else rgb(150 + r * 26, 50 + q * 14, 58)
					end
				end
			end
		end
	end
	for i = n + 1, #self.tufts do
		if self.tufts[i].Position.Y < -10 then
			break
		end
		self.tufts[i].CFrame = cf(0, -20, 0)
	end
end

-- t = second of the evening, close = when the door shuts
function House.step(self: House, dt: number, t: number, close: number, focus: Vector3, size: number, flap: boolean)
	self.clock += dt
	local c = self.clock
	for i, l in self.fires do
		l.Brightness = 1.7 + 0.25 * math.sin(c * 9 + i * 2) + 0.3 * math.sin(c * 23 + i) * math.sin(c * 5.3)
	end
	-- the smaller you are, the slower everything seems
	local slow = math.clamp(size / 20, 0.35, 1)
	for _, f in self.fish do
		f.a += f.v * dt * slow
		local x, z = 180 + math.cos(f.a) * f.r, 7 + math.sin(f.a) * 3
		local dir = if f.v > 0 then 1 else -1
		local face = v3(-math.sin(f.a) * f.r * dir, 0, math.cos(f.a) * 3 * dir)
		local at = CFrame.lookAt(v3(x, f.y + math.sin(f.a * 3) * 0.6, z), v3(x, f.y, z) + face) * ang(0, math.pi / 2, 0)
		f.parts[1].CFrame = at
		f.parts[2].CFrame = at * cf(1.5, 0, 0) * ang(0, math.sin(c * 8 * slow) * 0.5, 0)
	end
	for i, w in Room.Winds do
		local strength, soon = Room.blow(w, t)
		self.winds[i].Enabled = size < 8 and (strength > 0 or soon < 0.5)
	end
	local left = math.clamp((close - t) / 300, 0, 1)
	local a = left * math.pi * 2
	self.hands[1].CFrame = cf(204, 58, 167) * ang(0, 0, -a) * cf(0, 2, 0)
	self.hands[2].CFrame = cf(204, 58, 166.8) * ang(0, 0, -a / 12) * cf(0, 1.3, 0)
	self.pendulum.CFrame = cf(204, 36, 167.3)
		* ang(0, 0, math.sin(c * math.pi) * 0.16)
		* cf(0, -20, 0)
		* ang(math.pi / 2, 0, 0)
		* ang(0, 0, math.pi / 2)
	for i, b in self.bulbs do
		if (i + math.floor(c * 60)) % 6 == 0 then
			b.part.Transparency = 0.25 + 0.25 * math.sin(c * 1.4 + b.a)
		end
	end
	local want = if flap then 1 else 0
	if self.flapAt ~= want or want == 1 then
		self.flapAt += math.clamp(want - self.flapAt, -dt * 4, dt * 9)
		local swing = self.flapAt * (1.1 + 0.12 * math.sin(c * 7))
		self.flap.CFrame = cf(243.7, 5.7, 70) * ang(0, 0, swing) * cf(0, -2.8, 0)
	end
	if self.done.biscuit then
		for i, d in self.dust do
			if (d.part.Position - d.out.Position).Magnitude < 1.4 then
				d.part.CFrame = d.out
					* cf(0, math.abs(math.sin(c * 5 * slow + i)) * 0.35, 0)
					* ang(0, math.sin(c * 1.1 + i * 2) * 0.8, math.sin(c * 9 * slow + i) * 0.1)
			end
		end
	end
	tuft(self, focus, size)
end

return House
