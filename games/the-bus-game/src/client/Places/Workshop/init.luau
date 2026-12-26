--!strict
--[[ Workshop: Lou's hall, plc_04, the shop of the game and the place where nothing can happen to you. An old wooden ship lies
upside down on its walls; you drive in under its ribs. Hall = the shell, Gates = the two painted ways out, Nook = counter,
parts, stove, small table, Office = Marge's glass box, Stock = everything Lou sells.
The hall stands in the world exactly as the bus stands in it (bus at 0,0,0); the glue rolls it in and out with
shop.model:PivotTo. Everything here only shows; what is bought or carried is decided by the server.

  local shop = Workshop.new(kit)          (yields; Workshop.load() earlier makes it quick)
  shop:roads(easy, pay)                   which ways out are open today (booleans)
  shop:gate(k)                            0 shut, 1 open: all ways that roads() allows
  shop:behind(k)  shop:fall()             the way in: 0 open, 1 shut; fall() lets it drop with a thud
  shop:parts(list)                        list of the topic `shop`: { {id, price, own, can} }
  shop:sheet(id?)                         the thing for the next stage, under its cloth
  shop:outline(id?)                       chalk line on the bus where this part belongs
  shop:carry(id, by?)                     by = user id or () -> CFrame; nil = back on the wall
  shop:bolt(id, k)                        0 to 1: it is at its place on the bus, the bolts go in
  shop:crane(id?)                         the crane helps to carry it
  shop:aliens(n)  shop:ready(k)           the caught ones at their table; how far the break is, at 1 the kettle whistles
  shop:late()  shop:tap()                 Marge pulls the lamp cord; Marge taps on the glass
  shop.lou shop.marge                     figures, for kit.say
  shop.tags[id] shop.bench[1..4] shop.coats shop.photos shop.solid     places for other parts ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Places = script.Parent
local Client = Places.Parent
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local Mesh = require(Client.Kit.Mesh)
local Paints = require(Client.Bus.Paints)
local Craft = require(Places.Kit.Craft)
local Live = require(Places.Kit.Live)
local Solid = require(Client.Solid)
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)
local Walls = require(ReplicatedStorage.Shared.Sim.Walls)
local Ahead = require(script.Ahead)
local Hall = require(script.Hall)
local Front = require(script.Front)
local Board = require(script.Board)
local Painting = require(script.Painting)
local Gates = require(script.Gates)
local Nook = require(script.Nook)
local Office = require(script.Office)
local Stock = require(script.Stock)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Shop = {}
Shop.__index = Shop
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, exp = math.pi, math.sin, math.cos, math.exp
local c = Color3.fromRGB
local F = -1.5
-- a mesh lies around its own middle: this brings its carved origin back
local function off(p: BasePart): CFrame
	return cf(p:GetAttribute("Offset") :: Vector3)
end

-- ---------------------------------------------------------------- the templates, made once
type Kept = {
	parts: { MeshPart },
	pieces: { [string]: MeshPart },
	stock: { [string]: Model },
	triangles: number,
	count: string,
	solid: { { number } },
}
local kept: Kept? = nil
local busy = false

local function carve(): Kept?
	while busy do
		task.wait()
	end
	if kept then
		return kept
	end
	busy = true
	local ok, err = pcall(function()
		local s = Craft.set()
		-- as far as the two lamps in the bus that throw shadows (rows 2 and 4, 15 studs)
		s.near = {
			Vector3.new(-15, -8, math.min(BusPlan.ROW_Z[2], BusPlan.ROW_Z[4]) - 15),
			Vector3.new(15, 22.7, math.max(BusPlan.ROW_Z[2], BusPlan.ROW_Z[4]) + 15),
		}
		Hall.carve(s)
		Nook.carve(s)
		Office.carve(s)
		Front.carve(s)
		local solid = Shop.walls(s)
		local made: Craft.Made = nil :: any
		local pieces: { [string]: MeshPart } = {}
		local stock: { [string]: Model } = {}
		local jobs: { () -> () } = {
			function()
				made = s:build("Hall")
			end,
			function()
				pieces.Pigeon, pieces.PigeonHead = Office.pigeon()
			end,
		}
		for name, make in
			{
				EasyL = function()
					return Gates.leaf(false, false)
				end,
				EasyR = function()
					return Gates.leaf(false, true)
				end,
				PayL = function()
					return Gates.leaf(true, false)
				end,
				PayR = function()
					return Gates.leaf(true, true)
				end,
				Hatch = function()
					return Gates.hatch()
				end,
				Prop = function()
					return Front.prop()
				end,
				Fire = function()
					return Nook.fire()
				end,
				Kettle = function()
					return Nook.kettle()
				end,
				Bridge = function()
					return Shop.bridge()
				end,
				Trolley = function()
					return Shop.trolley()
				end,
				Hook = function()
					return Shop.hook()
				end,
				Lamp = function()
					return Shop.lamp()
				end,
				Cord = function()
					return Shop.cord()
				end,
				Dot = function()
					return Shop.dot()
				end,
				Bolt = function()
					return Shop.boltHead()
				end,
			} :: { [string]: () -> MeshPart? }
		do
			table.insert(jobs, function()
				pieces[name] = make() :: any
			end)
		end
		Craft.together(jobs)
		kept = {
			parts = made.parts,
			pieces = pieces,
			stock = stock,
			triangles = made.triangles,
			count = made.count,
			solid = solid,
		}
	end)
	busy = false
	if not ok then
		warn("[Places] workshop: " .. tostring(err))
	end
	return kept
end
-- where people bump into things: all that is carved, the gates, and Marge's room by hand because its floor is higher
function Shop.walls(s: Craft.Set): { { number } }
	local g = Walls.new({ Hall.X0 - 3, Hall.Z0 - 3, Hall.X1 + 3, Hall.Z1 + 3 })
	s:solid(g, F, Solid.KNEE, Solid.HEAD)
	Solid.free(g, CFrame.identity, nil, true)
	g:block(Hall.X0 - 3, Hall.Z0 - 3, Hall.X1 + 3, Hall.Z0 + 0.6)
	-- half a stud more than in front: jumping at this wall the eye came through it for a moment
	g:block(Hall.X0 - 3, Hall.Z1 - 1.1, Hall.X1 + 3, Hall.Z1 + 3)
	local cloth = Nook.SHEET
	g:block(cloth.X - 5.5, cloth.Z - 5.5, cloth.X + 5.5, cloth.Z + 5.5)
	local o, st = Office.BOX, Office.STEPS
	g:block(o.x0 - 0.5, o.z0 - 1, o.x1 + 1, st.z0 + 0.5, false)
	-- between Lou's back shelf and the foot of the steps there is room for one: the shelf stops you a little later
	g:block(o.x1 - 5.7, st.z0 + 0.5, o.x1 - 0.5, -37, false)
	local list = g:boxes()
	local up = Office.FLOOR
	local function wall(x0: number, z0: number, x1: number, z1: number, y0: number, y1: number)
		table.insert(list, { x0, z0, x1, z1, y0, y1 })
	end
	wall(o.x0, o.z0, o.x1, o.z1, F, up) -- the floor
	wall(o.x0 - 0.2, o.z0, o.x0 + 2.4, o.z1, up, up + 12) -- the desk under the window
	wall(o.x0, o.z1 - 0.3, st.x0, o.z1 + 0.3, F, up + 12)
	for i = 0, 4 do -- the steps
		wall(st.x0, st.z1, st.x1, st.z0 - i * 0.76, F, F + (i + 1) * 0.75)
	end
	wall(st.x0 - 0.5, st.z1, st.x0, st.z0 - 0.4, F, up + 6) -- its rails
	wall(st.x1, st.z1, st.x1 + 2, st.z0 - 0.4, F, up + 6)
	return list
end
function Shop.load(): Kept?
	return carve()
end

-- ---------------------------------------------------------------- small moving pieces
local K = Hall.COLOURS
-- the beam of the crane goes across the hall, high enough for a bus with two floors
local RAIL = F + 28
function Shop.bridge(): MeshPart?
	return Craft.piece("Bridge", "wood", function(b)
		local long = Hall.X1 - Hall.X0 - 3
		b:box(v3(long, 1.3, 0.8), 0.14, cf(Hall.MID, 0, 0), K.gold)
		b:box(v3(long, 0.26, 1.3), 0.06, cf(Hall.MID, -0.7, 0), K.iron)
		for i = 0, 13 do
			b:box(v3(0.7, 1.32, 0.84), 0.04, cf(Hall.X0 + 5 + i * 5.2, 0, 0) * ang(0, 0, 0.5), K.iron)
		end
		for _, x in { Hall.X0 + 2, Hall.X1 - 2 } do
			b:box(v3(1.4, 1.8, 3.4), 0.2, cf(x, 0, 0), K.coral)
		end
	end)
end
function Shop.trolley(): MeshPart?
	return Craft.piece("Trolley", "metal", function(b)
		b:box(v3(2.6, 1, 1.8), 0.16, cf(0, -1.2, 0), K.coral)
		for _, x in { -0.8, 0.8 } do
			b:lathe(
				{ Vector2.new(0.5, -0.2), Vector2.new(0.5, 0.2), Vector2.new(0, 0.24) },
				14,
				cf(x, -0.6, 0.9) * ang(pi / 2, 0, 0),
				K.iron
			)
		end
		b:lathe(
			{ Vector2.new(0.5, -0.5), Vector2.new(0.5, 0.5), Vector2.new(0, 0.5) },
			14,
			cf(0, -1.9, 0) * ang(0, 0, pi / 2),
			K.brass
		)
	end)
end
function Shop.hook(): MeshPart?
	return Craft.piece("Hook", "metal", function(b)
		b:box(v3(1, 1, 0.6), 0.14, cf(0, 0.5, 0), K.coral)
		b:tube(
			Mesh.curve({
				v3(0, 0, 0),
				v3(0, -0.5, 0),
				v3(0.42, -0.9, 0),
				v3(0.1, -1.36, 0),
				v3(-0.42, -1.1, 0),
				v3(-0.44, -0.8, 0),
			}, 4),
			function(t)
				return 0.18 - t * 0.09
			end,
			8,
			K.brass
		)
	end)
end
-- a lamp that hangs from the ribs: an enamel shade as big as a tub. Hook at the origin
function Shop.lamp(): MeshPart?
	return Craft.piece("Lamp", "metal", function(b)
		b:tube({ v3(0, 0, 0), v3(0, -7, 0) }, 0.07, 5, K.iron)
		b:lathe({
			Vector2.new(2.2, -9),
			Vector2.new(2.32, -8.9),
			Vector2.new(1.9, -8.1),
			Vector2.new(0.9, -7.4),
			Vector2.new(0.5, -7.2),
			Vector2.new(0.4, -6.8),
			Vector2.new(0, -6.7),
		}, 24, nil, { K.cream, K.brass, K.teal, K.teal, K.teal, K.brass, K.brass })
		b:lathe({ Vector2.new(0.4, -7.5), Vector2.new(2.1, -8.95) }, 24, nil, K.cream)
	end)
end
function Shop.dot(): MeshPart?
	return Craft.piece("Dot", "glow", function(b)
		b:blob(Vector3.one, 2, nil, c(255, 218, 150))
	end)
end
function Shop.cord(): MeshPart?
	return Craft.piece("Cord", "soft", function(b)
		b:tube({ v3(0, 0, 0), v3(0, -1.6, 0) }, 0.045, 5, K.cream)
		b:blob(v3(0.34, 0.46, 0.34), 1, cf(0, -1.8, 0), K.coral)
	end)
end
function Shop.boltHead(): MeshPart?
	return Craft.piece("Bolt", "metal", function(b)
		b:lathe({
			Vector2.new(0.44, 0),
			Vector2.new(0.44, 0.1),
			Vector2.new(0.3, 0.12),
			Vector2.new(0.3, 0.42),
			Vector2.new(0, 0.46),
		}, 6, ang(pi / 2, 0, 0), K.brass)
		b:lathe({ Vector2.new(0.12, -0.9), Vector2.new(0.12, 0) }, 8, ang(pi / 2, 0, 0), c(200, 200, 196))
	end)
end

-- ---------------------------------------------------------------- one hall
type Item = {
	id: string,
	model: Model,
	at: CFrame,
	home: CFrame,
	shown: boolean,
	by: (() -> CFrame?)?,
	k: number?,
	from: CFrame,
	last: number,
	bolts: { MeshPart },
	done: number?,
}
type Gate = { part: MeshPart, hinge: Vector3, turn: number, pay: boolean }

local STOP: any = { kind = "workshop", place = "plc_04", seed = 26, level = "dry", seconds = 60, waiting = {} }

function Shop.new(kit: TripTypes.Kit): any
	local s = carve()
	local model = Instance.new("Model")
	model.Name = "Place_workshop"
	model.WorldPivot = CFrame.identity
	local live = Live.new(kit, model, STOP, nil, nil, "workshop")
	local self: any = setmetatable({
		kit = kit,
		model = model,
		live = live,
		t = 0,
		items = {} :: { [string]: Item },
		gates = {} :: { Gate },
		boards = {} :: { { part: MeshPart, at: Vector3 } },
		twists = "", -- what hangs on the door
		open = { easy = true, pay = true },
		tags = {},
		bench = Nook.BENCH,
		coats = Nook.COATS,
		photos = Nook.PHOTOS,
		photosSize = Nook.PHOTOS_SIZE,
		solid = Shop.SOLID,
		steps = Office.STEPS,
		k = 0,
		shut = 1,
		drop = nil,
		heat = 0,
		keep = false,
		dots = {},
		lamps = {},
		chalkId = nil,
		hookAt = v3(14, RAIL - 6, 30),
		craneFor = nil,
		tapped = -9,
		called = -9,
		nod = 0,
		crowd = {},
		dusk = -1,
	}, Shop)
	if not s then
		model.Parent = kit.parent
		return self
	end
	for _, t in s.parts do
		t:Clone().Parent = model
	end
	live.pieces = s.pieces
	local function put(name: string, at: CFrame): MeshPart?
		local t = s.pieces[name]
		return if t then Mesh.place(t, at, model) else nil
	end
	self.put = put
	for _, g in
		{
			{ "EasyL", Hall.EASY.X - 13.95, 1, false },
			{ "EasyR", Hall.EASY.X + 13.95, -1, false },
			{ "PayL", Hall.PAY.X - 13.95, 1, true },
			{ "PayR", Hall.PAY.X + 13.95, -1, true },
		} :: { { any } }
	do
		local hinge = v3(g[2], F + 0.1, Hall.Z0 - 0.3)
		local p = put(g[1], cf(hinge))
		if p then
			table.insert(self.gates, { part = p, hinge = hinge, turn = g[3], pay = g[4] })
		end
	end
	self.hatch = put("Hatch", cf(0, F + 25.95, Hall.Z1 + 0.2))
	self.prop = put("Prop", cf(Front.PROP))
	self.fire = put("Fire", Nook.FIRE)
	self.kettle = put("Kettle", Nook.KETTLE)
	self.pigeon = put("Pigeon", Office.PIGEON)
	self.head = put("PigeonHead", Office.PIGEON * cf(0, 1.4, 0.42))
	self.beam = put("Bridge", cf(0, RAIL, 30))
	self.trolley = put("Trolley", cf(14, RAIL, 30))
	self.hook = put("Hook", cf(self.hookAt))
	self.cordPart = put("Cord", cf(Office.CORD))
	self.rope = Instance.new("Part")
	self.rope.Name = "Rope"
	self.rope.Size = v3(0.14, 1, 0.14)
	self.rope.Color = c(150, 126, 96)
	Surface.put(self.rope, "cloth")
	self.rope.Anchored, self.rope.CanCollide, self.rope.CanQuery, self.rope.CanTouch = true, false, false, false
	self.rope.CastShadow = false
	self.rope.Parent = model
	-- lamps on the map, one for every bus
	for i, q in Office.STOPS do
		local p = put("Dot", Office.MAP * cf(q.X, q.Y, 0.34))
		if p then
			p.Size *= 0.24
			p.Position = (Office.MAP * cf(q.X, q.Y, 0.34)).Position
			table.insert(self.dots, p)
			if i == 1 then
				self.mine = p
			end
		end
	end
	-- the lamps in the ribs swing a little, each has its bulb
	for i, q in Hall.LAMPS do
		live:hang("Lamp", Live.FRAME:Inverse() * cf(q + v3(0, 9, 0)), { amp = 0.018, speed = 0.7 + i * 0.05 })
		local d = put("Dot", cf(q + v3(0, 0.6, 0)))
		if d then
			d.Size *= 1.7
			d.Position = q + v3(0, 0.6, 0)
		end
	end
	self:lights()
	-- tags are pure math so prompts are ready immediately; stock meshes and NPCs stream in right after the hall stands up
	for id, p in Stock.PARTS do
		local size = p.size :: Vector3
		self.tags[id] = p.wall
			* (
				if p.small
					then cf(0, -0.55, 0.9)
					else cf(size.X * 0.36, -size.Y / 2 - 0.15, math.min(size.Z, 1.4) + 0.2)
			)
	end
	local function attachStock(id: string, template: Model)
		local p = Stock.PARTS[id]
		if not p or self.items[id] then
			return
		end
		local m = template:Clone()
		m:PivotTo(p.wall)
		self.items[id] =
			{ id = id, model = m, at = p.wall, home = p.wall, shown = false, from = p.wall, last = 0, bolts = {} }
		if self.lastParts then
			self:parts(self.lastParts)
		end
	end
	for id, t in s.stock do
		attachStock(id, t)
	end
	self:sheet("stairs")
	model.Parent = kit.parent
	model:SetAttribute("Keep", true)
	Solid.start(kit)
	Solid.add(model, CFrame.identity, s.solid)
	live:gather()
	self:behind(1)
	self:gate(0)
	self:step(0)
	self.attachStock = attachStock
	self.kept = s
	self.streamed = false
	return self
end

function Shop.stream(self: any)
	if self.streamed then
		return
	end
	self.streamed = true
	local live = self.live
	local s = self.kept
	task.spawn(function()
		local function who(kind: string, at: CFrame, look: number): any?
			local f = live:figure(kind, look, { grown = true })
			if f then
				local set: any = if f.place then f.place else f.sit
				set(f, at, true)
			end
			return f
		end
		self.lou = who("tortoise", Nook.LOU, 31)
		self.marge = who("hound", Office.MARGE, 37)
	end)
	for id in Stock.PARTS do
		if not s.stock[id] then
			task.spawn(function()
				local ok, built = pcall(Stock.build, id)
				if ok and built then
					s.stock[id] = built
					self.attachStock(id, built)
				end
			end)
		end
	end
end

function Shop.lights(self: any)
	local function lamp(at: Vector3, range: number, power: number, col: Color3?, shadows: boolean?): PointLight
		local l = self.live:light((Live.FRAME:Inverse() * at) :: any, range, power, shadows, col or Hall.WARM)
		table.remove(self.live.lamps)
		table.insert(self.lamps, { l, power, l.Color })
		return l
	end
	lamp(Office.CENTRE, 17, 1.1)
	lamp(v3(31, F + 8, -32), 17, 0.9)
	lamp(v3(31, F + 12, -16.5), 20, 0.62)
	lamp(v3(31, F + 12, -5.5), 20, 0.62)
	lamp(Nook.TABLE + v3(0, 6.4, 0), 14, 1.1)
	lamp(Nook.SHEET + v3(-3, 13, 0), 22, 0.8)
	lamp(v3(37, F + 12, 38.5), 16, 0.8)
	lamp(v3(0, F + 20, Hall.Z1 - 8), 30, 0.9)
	-- outside: under the open hatch, and at both sides of the gate
	lamp(v3(0, F + 14, Hall.Z1 + 12), 34, 0.9)
	for _, e in { -1, 1 } do
		lamp(v3(e * 22, F + 12, Hall.Z1 + 7), 22, 0.8)
	end
	for _, x in { Hall.EASY.X, Hall.PAY.X } do
		lamp(v3(x, F + 24, Hall.Z0 + 8), 34, 1.1)
	end
	for i, q in Hall.LAMPS do
		if i % 3 ~= 0 then
			lamp(q - v3(0, 1.5, 0), 40, 0.75)
		end
	end
	-- the fire: the only one with shadows
	self.glow = lamp(Nook.STOVE + v3(-2.8, 2.6, 0), 24, 1.7, c(255, 138, 64), true)
	table.remove(self.lamps)
	self.steam = self.live:smoke((Live.FRAME:Inverse() * (Nook.KETTLE * v3(1.4, 1.3, 0))) :: any, 0.24)
	self.steam.Rate, self.steam.Lifetime = 0, NumberRange.new(0.8, 1.4)
	self.live:smoke((Live.FRAME:Inverse() * (Nook.STOVE + v3(-2.8, 37, 0))) :: any, 1.2)
	-- sun through the windows on the left: soft shafts, and the dust in them
	self.shafts = {}
	for i = 1, 7 do
		local z = Hall.Z0 + 5.5 + i * 11
		local a, d = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, d.Position = v3(Hall.X0 + 1, 15, z), v3(Hall.X0 + 26, F + 1, z + 8)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, d
		beam.Width0, beam.Width1 = 11, 13
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(c(255, 214, 150))
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Segments = 8
		beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
		beam.Parent = a
		task.spawn(function() -- without its picture a Beam is a pane of glass with hard sides
			local soft = Paints.beam()
			if soft then
				(beam :: any).TextureContent = soft
			end
		end)
		table.insert(self.shafts, { beam, a, d })
	end
	local anchor = Instance.new("Part")
	anchor.Name = "Air"
	anchor.Transparency, anchor.Size = 1, v3(60, 22, 84)
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.CFrame = cf(4, F + 12, -4)
	anchor.Parent = self.model
	for _, q in self.shafts do
		q[2].Parent, q[3].Parent = anchor, anchor
		q[2].Position -= anchor.Position
		q[3].Position -= anchor.Position
	end
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Color = ColorSequence.new(c(255, 226, 176))
	dust.Size = NumberSequence.new(0.12)
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.5),
		NumberSequenceKeypoint.new(0.7, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(7, 12)
	dust.Rate = 16
	dust.Speed = NumberRange.new(0.1, 0.5)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.LightEmission, dust.LightInfluence = 0.7, 0.4
	dust.Parent = anchor
	self.dust = dust
	-- sparks and chalk for bolting
	local tool = anchor:Clone()
	tool:ClearAllChildren()
	tool.Name, tool.Size = "Spark", Vector3.one
	tool.Parent = self.model
	local sparks = dust:Clone()
	sparks.Size = NumberSequence.new(0.34, 0)
	sparks.Color = ColorSequence.new(c(255, 226, 150), c(255, 150, 70))
	sparks.Transparency = NumberSequence.new(0)
	sparks.Lifetime, sparks.Rate, sparks.Speed = NumberRange.new(0.25, 0.6), 0, NumberRange.new(5, 12)
	sparks.Acceleration = v3(0, -26, 0)
	sparks.LightEmission, sparks.LightInfluence = 1, 0
	sparks.Parent = tool
	local puff = self.live:smoke(Vector3.zero, 0.7)
	puff.Rate, puff.Lifetime, puff.Speed = 0, NumberRange.new(0.6, 1.1), NumberRange.new(1, 4)
	puff.SpreadAngle = Vector2.new(180, 180)
	puff.Parent = tool
	self.tool, self.sparks, self.puff = tool, sparks, puff
end

-- where people cannot walk (centre and size, in the world). For whoever builds the invisible walls
Shop.SOLID = {
	{ at = v3(Hall.X0 - 1, 10, -5), size = v3(3, 30, 100) },
	{ at = v3(Hall.X1 + 1, 10, -5), size = v3(3, 30, 100) },
	{ at = v3(4, 10, Hall.Z0 - 1), size = v3(80, 30, 3) },
	{ at = v3(4, 10, Hall.Z1 + 1), size = v3(80, 30, 3) },
	{ at = v3(-29.8, F + 2, -24), size = v3(6, 5, 41) }, -- the long bench
	{ at = v3(-23, F + 4, 17), size = v3(8, 9, 24) }, -- the boat
	{ at = v3(31, F + 2, -32.2), size = v3(5, 5, 12) }, -- Lou's counter
	{ at = v3(37.6, F + 3, 5.5), size = v3(6, 7, 6) }, -- the stove
	{ at = v3(33.6, F + 1.5, 16.6), size = v3(4, 3, 4) }, -- the small table
	{ at = v3(31.6, F + 4, 27.8), size = v3(13, 9, 13) }, -- the sheet
	{ at = v3(34.2, F + 6, -49), size = v3(5.6, 13, 11) }, -- the office, without its floor
	{ at = v3(21, F + 3, 38), size = v3(12, 6, 9) }, -- tyres and barrels
} :: { { at: Vector3, size: Vector3 } }

-- ---------------------------------------------------------------- the ways in and out
local function smooth(k: number): number
	local t = math.clamp(k, 0, 1)
	return t * t * (3 - 2 * t)
end
function Shop.roads(self: any, easy: boolean?, pay: boolean?)
	self.open = { easy = easy ~= false, pay = pay ~= false }
	self:gate(self.k)
end
function Shop.gate(self: any, k: number)
	if self.k == 0 and k > 0 then
		self.kit.sound("places_gate_open", v3(0, 8, Hall.Z0))
	elseif self.k > 0 and k == 0 then
		self.kit.sound("places_gate_shut", v3(0, 8, Hall.Z0))
	end
	self.k = k
	local base = self.model:GetPivot()
	for _, g in self.gates :: { Gate } do
		local on = if g.pay then self.open.pay else self.open.easy
		local a = if on then smooth(k) * 1.72 else 0
		g.part.CFrame = base * cf(g.hinge) * ang(0, a * g.turn, 0) * off(g.part)
	end
	-- today's twists hang on the door this trip drives out of: the first on the leaf in front of the wheel, the second beside it
	for i, b in self.boards do
		for _, g in self.gates :: { Gate } do
			if g.pay == self.open.pay and g.turn == (if g.pay == (i == 1) then 1 else -1) then
				b.part.CFrame = base
					* cf(g.hinge)
					* ang(0, smooth(k) * 1.72 * g.turn, 0)
					* cf(b.at.X * g.turn, b.at.Y, b.at.Z)
					* off(b.part)
			end
		end
	end
end
-- the pictures of today's twists: { "cake" }, { "cake", "dark" }, or none
function Shop.twist(self: any, ids: { string }?)
	local list = ids or {}
	local key = table.concat(list, " ")
	if key == self.twists then
		return
	end
	self.twists = key
	for _, b in self.boards do
		b.part:Destroy()
	end
	self.boards = {}
	if #list == 0 then
		return
	end
	task.spawn(function()
		local places = Board.places(#list)
		for i, id in list do
			-- the engine has room for a few open meshes only and says no when it is busy: ask again
			local t = Board.make()
			for _ = 1, 8 do
				if t or self.twists ~= key then
					break
				end
				task.wait(1)
				t = Board.make()
			end
			if self.twists ~= key then
				return
			elseif t then
				local part = Mesh.place(t, CFrame.identity, self.model)
				Painting.put(part, id, 0.25)
				table.insert(self.boards, { part = part, at = places[i] })
				self:gate(self.k)
			end
		end
	end)
end
-- the board over the counter: the next five trips (Ahead). It hangs in the hall, so it rolls away with it
function Shop.ahead(self: any, signs: { Ahead.Sign }?)
	local list = signs or {}
	local key = ""
	for _, sign in list do
		key ..= sign.trip .. ":" .. table.concat(sign.signs, "+") .. " "
	end
	if key == self.aheadKey then
		return
	end
	self.aheadKey = key
	task.spawn(function()
		local new: { { part: MeshPart, at: CFrame } } = {}
		local function hang(make: () -> MeshPart?, at: CFrame, k: number, id: string?)
			local t = make()
			for _ = 1, 8 do
				if t or self.aheadKey ~= key then
					break
				end
				task.wait(1) -- no room for another open mesh just now
				t = make()
			end
			if t and self.aheadKey == key then
				local p = Mesh.place(t, at, nil, k)
				if id then
					Painting.put(p, id)
				end
				table.insert(new, { part = p, at = p.CFrame })
			end
		end
		if #list > 0 then
			hang(function()
				return Ahead.rack(list)
			end, Ahead.AT, 1)
			for _, q in Ahead.places(list) do
				hang(Ahead.sign, Ahead.AT * q.at, q.k, q.id)
			end
		end
		if self.aheadKey ~= key then
			for _, q in new do
				q.part:Destroy()
			end
			return
		end
		-- the old one hangs until the new one is whole
		for _, p in self.aheads or {} do
			if self.home then
				self.home[p] = nil
			end
			p:Destroy()
		end
		self.aheads = {}
		local base = self.model:GetPivot()
		for _, q in new do
			q.part.CFrame = base * q.at
			q.part.Parent = self.model
			if self.home then
				self.home[q.part] = q.at
			end
			table.insert(self.aheads, q.part)
		end
	end)
end
function Shop.behind(self: any, k: number)
	self.shut = k
	local p = self.hatch :: MeshPart?
	if p then
		p.CFrame = self.model:GetPivot() * cf(0, F + 25.95, Hall.Z1 + 0.2) * ang(-1.42 * (1 - k), 0, 0) * off(p)
	end
end
-- the bus stands before it: up it goes
function Shop.lift(self: any, seconds: number?)
	if not self.lifts and self.shut > 0 then
		self.lifts = { t = 0, long = (seconds or 1.7) * 0.92 }
		self.kit.sound("places_hatch_chain", self.model:GetPivot() * v3(0, 20, Hall.Z1))
	end
end
function Shop.fall(self: any)
	self.lifts = nil
	self.drop = { a = 1 - self.shut, v = 0 }
	self.kit.sound("places_hatch_chain", v3(0, 24, Hall.Z1))
end

-- ---------------------------------------------------------------- the parts
function Shop.show(self: any, id: string, on: boolean)
	local it = self.items[id] :: Item?
	if it and it.shown ~= on then
		it.shown = on
		it.model.Parent = if on then self.model else nil
	end
end
function Shop.parts(self: any, list: { { id: string, own: boolean?, can: boolean? } })
	self.lastParts = list
	local seen: { [string]: boolean } = {}
	for _, q in list do
		seen[q.id] = not q.own
	end
	for id, it in self.items :: { [string]: Item } do
		if not it.by and not it.k then
			self:show(id, seen[id] == true)
			it.at = it.home
			it.model:PivotTo(self.model:GetPivot() * it.home)
		end
	end
end
function Shop.carry(self: any, id: string, by: any?)
	local it = self.items[id] :: Item?
	if not it then
		return
	end
	if by == nil then
		it.by, it.k = nil, nil
		return
	end
	self:show(id, true)
	it.k = nil
	if typeof(by) == "function" then
		it.by = by
	else
		it.by = function(): CFrame?
			local p = Players:GetPlayerByUserId(tonumber(by) or 0)
			local root = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			return if root and root:IsA("BasePart") then root.CFrame else nil
		end
	end
	self.kit.sound("places_part_lift", it.at.Position)
end
function Shop.bolt(self: any, id: string, k: number)
	local it = self.items[id] :: Item?
	if not it then
		return
	end
	if not it.k then
		self:show(id, true)
		it.from, it.last = it.at, 0
		it.done = nil
	end
	it.by = nil
	it.k = math.clamp(k, 0, 1)
end
function Shop.outline(self: any, id: string?)
	if self.chalkId == id then
		return
	end
	self.chalkId = id
	if self.chalk then
		self.chalk:Destroy()
		self.chalk = nil
	end
	if not id then
		return
	end
	task.spawn(function()
		local t = Shop.chalks[id] or Stock.chalk(id)
		Shop.chalks[id] = t
		if t and self.chalkId == id and self.model.Parent then
			self.chalk = Mesh.place(t, self.model:GetPivot(), self.model)
			self.chalkSince = self.t
			self.kit.sound("places_chalk", (Stock.PARTS[id].bus :: CFrame).Position)
		end
	end)
end
Shop.chalks = {} :: { [string]: MeshPart }
function Shop.crane(self: any, id: string?)
	self.craneFor = id
	self.kit.sound(if id then "places_crane_on" else "places_crane_off", self.hookAt)
end
local STAGE: { [string]: number } = { stairs = 1, floor2 = 1, boat = 2, floats = 2, dive = 3, submarine = 3, blimp = 4 }
function Shop.sheet(self: any, id: string?)
	if self.cloth then
		self.cloth:Destroy()
		self.cloth = nil
	end
	if not id then
		return
	end
	local kind = STAGE[id] or 1
	task.spawn(function()
		local t = Shop.cloths[kind] or Nook.cloth(kind)
		Shop.cloths[kind] = t
		if t then
			self.cloth = Mesh.place(t, self.model:GetPivot() * cf(Nook.SHEET + v3(0, 0.9, 0)), self.model)
		end
	end)
end
Shop.cloths = {} :: { [number]: MeshPart }

-- ---------------------------------------------------------------- the break
function Shop.aliens(self: any, n: number)
	for i = #self.crowd + 1, math.min(n, #Nook.SEATS) do
		local f = self.live:figure("alien", 60 + i * 7, {})
		if f then
			f:sit(self.model:GetPivot() * Nook.SEATS[i], true)
			self.crowd[i] = f
		end
	end
end
-- 0 just arrived, 1 everything is ready: then the kettle whistles
-- no number: it is ready now
function Shop.ready(self: any, much: number?)
	local k = much or 1
	if self.heat < 1 and k >= 1 then
		self.kit.sound("places_kettle", Nook.KETTLE.Position)
		self.whistle = self.t
	end
	self.heat = k
end
function Shop.late(self: any)
	self.called = self.t
	self.kit.sound("places_cord", Office.CORD)
end
function Shop.tap(self: any)
	self.tapped = self.t
	self.kit.sound("places_glass_tap", Office.TAP)
end

--[[ The hall stands across the road, so the road has to know it: nothing of the landscape may stand in here, whether the bus
waits, drives out or comes home. And the hatch behind the bus: open while it comes home, shut as soon as it stands. ]]
function Shop.ground(self: any, dt: number)
	local kit: any = self.kit
	local road: any, state: any, plan: any = kit.road, nil, nil
	if kit.state ~= nil and kit.plan ~= nil then
		state, plan = (kit.state :: any)(), (kit.plan :: any)()
	end
	if road == nil or type(road.hold) ~= "function" or state == nil then
		return
	end
	if plan ~= nil and plan ~= self.planned then
		self.planned = plan
		road:plan(plan)
		self:twist(plan.twists)
		self:ahead(plan.ahead)
	end
	local dist: number? = nil
	if self.model.Parent then
		if state.phase == "workshop" then
			dist = road.distance
			road:swap()
			-- the bus takes the gate of the road that the crew has chosen
			local pay = plan ~= nil and plan.road == "pay"
			if not road.waiting then
				road:side(if pay then Hall.PAY.X else Hall.EASY.X)
			end
			if self.open.pay ~= pay or self.open.easy == pay then
				self:roads(not pay, pay)
			end
		elseif self.homeAt then
			dist = (self.homeAt :: any)()
		elseif state.leg <= 1 then
			dist = 0
		else
			dist = road.length
		end
	end
	(road :: any):hold("hall", dist, Shop.BOX, F - 0.12)
	local home = dist ~= nil and state.phase ~= "workshop" and state.leg > 1
	if home and not self.drop then
		if dist and road and plan and state.leg == #plan.legs and dist - road.distance < Tune.GATE - 4 then
			self:lift(0.6) -- whoever joins just now did not hear about it
		end
		local up = self.lifts
		if up then
			up.t += dt
			self.shut = 1 - smooth(up.t / up.long)
		end
		-- every picture: the hall has just been rolled, and that puts the gate back to where it was at first
		self:behind(self.shut)
	elseif state.phase == "workshop" and self.shut < 1 and not self.drop then
		self:fall()
	end
end
Shop.BOX = Rect.new(Hall.X0 - 6, Hall.Z0 - 28.6, Hall.X1 + 6, Hall.Z1 + 28.6)

-- ---------------------------------------------------------------- every frame
function Shop.step(self: any, dt: number)
	self.t += dt
	local t = self.t
	local live = self.live
	live:step(dt)
	self:ground(dt)
	local base: CFrame = self.model:GetPivot()
	-- how dark it is outside. In here the lamps always burn, in the evening sun a little less
	if math.abs(live.dusk - self.dusk) > 0.01 then
		self.dusk = live.dusk
		for _, l in self.lamps do
			l[1].Brightness = l[2] * (0.5 + 0.6 * self.dusk)
			-- a storm makes the picture green: the lamps answer with a little rose
			l[1].Color = l[3]:Lerp(c(255, 176, 138), 0.75 * self.dusk)
		end
		for _, q in self.shafts or {} do
			local k = math.max(0, 1 - self.dusk * 1.6)
			q[1].Enabled = k > 0.02
			q[1].Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1 - 0.17 * k),
				NumberSequenceKeypoint.new(0.5, 1 - 0.12 * k),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
	end
	-- the fire
	if self.glow then
		local k = 0.86 + 0.1 * sin(t * 11) * sin(t * 7.3) + 0.08 * sin(t * 23.7)
		self.glow.Brightness = (1.1 + 0.8 * self.dusk) * k
		if self.fire then
			self.fire.Color = c(255, 236, 220):Lerp(c(200, 150, 130), math.max(1 - k, 0) * 2) -- below 0 the red ran over 255: green fire
		end
	end
	if self.prop then
		self.prop.CFrame = base * cf(Front.PROP) * ang(0, 0, t * 0.5 + 0.4 * sin(t * 0.31)) * off(self.prop)
	end
	-- the kettle: still, then it trembles, then it dances
	if self.kettle then
		local h = self.heat * self.heat
		self.kettle.CFrame = base
			* Nook.KETTLE
			* cf(0, math.max(0, sin(t * 34)) * 0.05 * h, 0)
			* ang(sin(t * 41) * 0.035 * h, 0, cos(t * 37) * 0.05 * h)
			* off(self.kettle)
		self.steam.Rate = 1 + 13 * h
	end
	-- the pigeon looks here, then there; now and then it picks at Marge's papers
	if self.head then
		self.nod -= dt
		if self.nod <= 0 then
			self.nod = 0.7 + ((t * 7.77) % 1) * 2.6
			self.gaze = ((t * 3.31) % 1 - 0.5) * 2.2
			self.peck = if (t * 5.13) % 1 > 0.7 then t else self.peck
		end
		self.turn = (self.turn or 0) + ((self.gaze or 0) - (self.turn or 0)) * (1 - exp(-dt * 22))
		local down = if self.peck
			then math.max(0, sin((t - self.peck) * 13)) * (if t - self.peck < 0.72 then 0.9 else 0)
			else 0
		self.head.CFrame = base * Office.PIGEON * cf(0, 1.4, 0.42) * ang(down, self.turn, 0) * off(self.head)
	end
	-- the map: your lamp breathes, the others burn; pulling the cord makes them all blink
	local call = t - self.called
	for i, p in self.dots do
		local k = if p == self.mine then 0.62 + 0.38 * sin(t * 3) else 0.62 + 0.1 * sin(t * 0.7 + i * 2)
		if call < 1.6 then
			k = if math.floor(call * 7) % 2 == 0 then 1 else 0.25
		end
		p.Color = c(120, 70, 50):Lerp(if p == self.mine then c(255, 210, 96) else c(236, 160, 96), k)
	end
	if self.cordPart then
		local pull = if call < 0.5 then sin(call / 0.5 * pi) * 0.5 else 0
		self.cordPart.CFrame = base
			* cf(Office.CORD - v3(0, pull, 0))
			* ang(sin(t * 1.3) * 0.03 + (if call < 3 then sin(call * 9) * exp(-call * 1.4) * 0.3 else 0), 0, 0)
			* off(self.cordPart)
	end
	-- the hatch falls, hits the floor, jumps up once
	local d = self.drop
	if d then
		local h = math.min(dt, 0.03)
		d.v += 2.6 * h * (1.3 - d.a * 0.6)
		d.a -= d.v * h * 2.2
		if d.a <= 0 then
			d.a = 0
			if d.v > 0.5 then
				if not d.hit then
					d.hit = true
					self.kit.sound("places_hatch_thud", v3(0, F, Hall.Z1))
					self.tool.CFrame = base * cf(0, F + 0.6, Hall.Z1 - 1)
					self.puff:Emit(26)
				end
				d.v *= -0.26
			else
				self.drop = nil
			end
		end
		self:behind(1 - d.a)
	end
	self:move(dt, base)
	if self.chalk then
		-- it draws itself with a small pop, then breathes
		local since = t - (self.chalkSince or t)
		self.chalk.Transparency = math.clamp(1 - since * 5, 0, 1) * 0.9 + 0.12 + 0.1 * sin(t * 3.4)
	end
	if self.cloth then
		self.cloth.CFrame = base
			* cf(Nook.SHEET + v3(0, 0.9, 0))
			* ang(sin(t * 0.8) * 0.006, sin(t * 0.5) * 0.01, 0)
			* off(self.cloth)
	end
end

-- everything that is carried, bolted on, or on its way back to the wall; and the crane that follows it
function Shop.move(self: any, dt: number, base: CFrame)
	local t = self.t
	for id, it in self.items :: { [string]: Item } do
		if not it.shown then
			continue
		end
		local p = Stock.PARTS[id]
		local size = p.size :: Vector3
		local goal: CFrame?, stiff = nil, 9
		if it.by then
			local root = (it.by :: () -> CFrame?)()
			if root then
				-- in front of whoever carries it, its face to him, and it sways with his steps
				goal = base:Inverse()
					* root
					* cf(0, 0.5 - math.min(size.Y / 2, 1.6) + size.Y / 2 + sin(t * 7) * 0.05, -1.6 - size.Z)
					* ang(sin(t * 3.5) * 0.03, 0, sin(t * 7) * 0.025)
			end
		elseif it.k then
			local k = it.k :: number
			local bus = p.bus :: CFrame
			-- first to its place, then each bolt pulls it closer; it trembles while the wrench turns
			local close = smooth(k * 5)
			local gap = (1 - k) * 0.35
			local shake = if k < 1 and k > 0.2 then sin(t * 46) * 0.012 else 0
			goal = it.from:Lerp(bus * cf(0, 0, gap) * ang(shake, 0, shake), close)
			stiff = 40
			local quarter = math.floor(k * 4)
			if quarter > it.last then
				it.last = quarter
				local e, h = if quarter % 2 == 0 then 1 else -1, if quarter > 2 then 1 else -1
				self.tool.CFrame = base * bus * cf(e * size.X * 0.42, h * size.Y * 0.4, 0.4)
				self.sparks:Emit(16)
				self.kit.sound("places_bolt", (bus * cf(0, 0, 0.4)).Position)
				if quarter == 4 then
					it.done = t
					self.puff:Emit(14)
					self.kit.sound("places_part_on", bus.Position)
					self.kit.moment("bolt", { id = id })
				end
			end
			for i = 1, 4 do
				local b = it.bolts[i]
				if not b and k < 1 and close >= 1 then
					b = self.put("Bolt", base * bus) :: MeshPart
					it.bolts[i] = b
				end
				if b then
					local e, h = if i % 2 == 0 then 1 else -1, if i > 2 then 1 else -1
					local q = math.clamp(k * 4 - (i - 1), 0, 1)
					b.CFrame = base
						* bus
						* cf(e * size.X * 0.42, h * size.Y * 0.4, 0.3 + (1 - q) * 0.9)
						* ang(0, 0, q * 14)
						* off(b)
				end
			end
			if it.done and t - it.done > 0.6 and not self.keep then
				-- from here on it is the bus that shows it
				for _, b in it.bolts do
					b:Destroy()
				end
				it.bolts, it.k = {}, nil
				self:show(id, false)
				it.at = it.home
				continue
			end
		else
			goal = it.home
			if (it.at.Position - it.home.Position).Magnitude < 0.02 then
				continue
			end
		end
		if goal then
			it.at = it.at:Lerp(goal, 1 - exp(-dt * stiff))
			it.model:PivotTo(base * it.at)
		end
	end
	-- the crane
	local hook: Vector3 = v3(14, RAIL - 6, 30)
	local on = self.craneFor and self.items[self.craneFor] :: Item?
	if on then
		local size = Stock.PARTS[on.id].size :: Vector3
		hook = (on.at * cf(0, size.Y / 2 + 1.6, size.Z / 2)).Position
	end
	local at: Vector3 = self.hookAt
	at = at:Lerp(hook, 1 - exp(-dt * (if on then 2.6 else 1.2)))
	self.hookAt = at
	if self.beam and self.trolley and self.hook then
		self.beam.CFrame = base * cf(0, RAIL, at.Z) * off(self.beam)
		self.trolley.CFrame = base * cf(at.X, RAIL, at.Z) * off(self.trolley)
		self.hook.CFrame = base * cf(at) * ang(0, 0, sin(t * 1.4) * 0.03) * off(self.hook)
		local long = math.max(RAIL - 2 - at.Y - 1, 0.1)
		self.rope.Size = v3(0.14, long, 0.14)
		self.rope.CFrame = base * cf(at.X, at.Y + 1 + long / 2, at.Z)
	end
end

function Shop.destroy(self: any)
	self.chalkId = nil
	self.live:destroy()
end

return Shop
