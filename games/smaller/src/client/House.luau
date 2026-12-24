--!strict
-- Draws the room and the hall. Everything solid comes from Room.Solids: an unseen box for the camera, and over it what
-- you really see (Big/Walls, Big/Furniture, Big/Hall), with the same outline.
--   local h = House.new(parent)      build (once, yields)
--   h:prepared(id, now)              something was prepared; now = true: already there, without the movement
--   h:reset()                        a new evening
--   h:step(dt, t, close, focus, size, flap)   fire, fish, clock, snow, wool around you
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = require(script.Parent.Look)
local Make = require(script.Parent.Kit.Make)
local Walls = require(script.Parent.Big.Walls)
local Furniture = require(script.Parent.Big.Furniture)
local Hall = require(script.Parent.Big.Hall)
local Sim = ReplicatedStorage:WaitForChild("Shared", 10).Sim
local Room = require(Sim.Room)
local Train = require(Sim.Train)

local House = {}
House.__index = House
local rgb, v3, cf, ang = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local pi, sin, cos = math.pi, math.sin, math.cos
local FIRE, MOON = rgb(255, 142, 66), rgb(120, 156, 255)
local HIGH = Room.High
type Pen = Make.Pen

type Tuft = { part: BasePart, tall: number }
export type House = typeof(setmetatable(
	{} :: {
		folder: Folder,
		drawers: { { box: BasePart, model: Model, open: CFrame, shut: CFrame, at: number, want: number, wait: number } },
		wool: { { model: Model, home: CFrame, at: number, want: number, wait: number } },
		ruler: { box: BasePart, model: Model, home: CFrame, at: number, want: number },
		dust: { { model: Model, home: CFrame, out: CFrame, at: number, want: number, wait: number } },
		crumbs: Model,
		lever: { model: Model, at: number, want: number },
		flap: Model,
		flapAt: number,
		fires: { PointLight },
		flames: { { part: BasePart, home: Vector3, k: number } },
		fish: { { model: Model, r: number, y: number, v: number, a: number } },
		hands: { BasePart },
		pendulum: Model,
		tufts: { BasePart },
		tuftAt: Vector3,
		tuftSize: number,
		bulbs: { { part: BasePart, colour: Color3, a: number } },
		marks: { [string]: Model }, -- what to light up for each preparation
		winds: { ParticleEmitter },
		clock: number,
		done: { [string]: boolean },
	},
	House
))

-- goes to its goal like something on a spring that is nearly still
local function ease(t: number): number
	local u = 1 - t
	return 1 - u * u * u * (1 - 2.2 * t)
end

function House.new(parent: Instance): House
	local folder = Instance.new("Folder")
	folder.Name = "House"
	folder.Parent = parent
	local self = setmetatable({
		folder = folder,
		drawers = {},
		wool = {},
		ruler = nil :: any,
		dust = {},
		crumbs = nil :: any,
		lever = nil :: any,
		flap = nil :: any,
		flapAt = 0,
		fires = {},
		flames = {},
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
	local jobs: { () -> () } = {}
	local function put(name: string, draw: (Pen) -> (), at: CFrame, into: Instance?, then_: ((Model) -> ())?)
		table.insert(jobs, function()
			local m = Make.put(name, draw, at, into or folder)
			if then_ then
				then_(m)
			end
		end)
	end
	local function light(at: Vector3, c: Color3, bright: number, range: number, shadows: boolean?): PointLight
		return Look.light(Look.part(folder, "box", v3(0.2, 0.2, 0.2), cf(at), c, nil, 1), c, bright, range, shadows)
	end
	local function spot(from: Vector3, to: Vector3, c: Color3, bright: number, angle: number, shadows: boolean?)
		local l = Instance.new("SpotLight")
		l.Color, l.Brightness, l.Range, l.Angle, l.Shadows = c, bright, 120, angle, shadows == true
		l.Parent = Look.part(folder, "box", v3(0.2, 0.2, 0.2), CFrame.lookAt(from, to), c, nil, 1)
	end
	local function ray(from: Vector3, to: Vector3, w0: number, w1: number, c: Color3, clear: number)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		local base = Look.part(folder, "box", v3(0.2, 0.2, 0.2), cf(from), c, nil, 1)
		a0.Parent, a1.Parent = base, base
		a1.WorldPosition = to
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Width0, b.Width1 = a0, a1, w0, w1
		b.FaceCamera, b.Segments = true, 1
		b.LightEmission, b.LightInfluence = 1, 0
		b.Color = ColorSequence.new(c)
		b.Transparency = NumberSequence.new(clear, 0.5 + clear / 2 + 0.02)
		b.Parent = base
	end
	local function add(shape: string, size: Vector3, at: CFrame, c: Color3, m: Enum.Material?, clear: number?): Part
		return Look.part(folder, shape, size, at, c, m, clear)
	end

	-- ---------------------------------------------------------- the unseen boxes
	for _, s in Room.Solids do
		local a, b = v3(s.x0, s.y0, s.z0), v3(s.x1, s.y1, s.z1)
		if s.need == "drawers" then
			if not s.climb then
				local p = Look.box(folder, "drawer", a, b)
				p.Transparency = 1
				local i = #self.drawers + 1
				local mid = cf(s.x0 + (s.x1 - s.x0) / 2, s.y0, 113)
				local shut = mid + v3(213.6 - s.x0, 0, 0)
				local d = {
					box = p,
					model = nil :: any,
					open = mid,
					shut = shut,
					at = 0,
					want = 0,
					wait = 0,
				}
				self.drawers[i] = d :: any
				-- drawn for its full depth; closed, most of it is inside the chest
				put(
					"drawer" .. i,
					Furniture.drawer(s.y1 - s.y0, s.x1 - s.x0),
					shut * ang(0, pi / 2, 0),
					self.marks.drawers,
					function(m)
						d.model = m
					end
				)
			else
				local home = cf(s.x0 + 0.5, s.y0, (s.z0 + s.z1) / 2) * ang(0, pi / 2, 0)
				local i = #self.wool + 1
				local w = { model = nil :: any, home = home, at = 0, want = 0, wait = 0 }
				self.wool[i] = w :: any
				put("wool" .. i, Furniture.wool(s.y1 - s.y0), home - v3(0, 400, 0), folder, function(m)
					w.model = m
				end)
			end
		elseif s.need == "ruler" then
			local p = Look.box(folder, "ruler", a, b)
			p.Transparency = 1
			p.CanQuery = false
			local r = { box = p, model = nil :: any, home = cf(s.x0 + 1.7, s.y0, (s.z0 + s.z1) / 2), at = 0, want = 0 }
			self.ruler = r :: any
			put(
				"layruler",
				function(q)
					q("wood"):box(v3(3.4, 0.4, 22), 0.08, cf(0, 0.2, 0), rgb(236, 190, 104))
					for i = -21, 21 do
						local long = if i % 5 == 0 then 1.4 else 0.7
						q("paint"):box(v3(long, 0.03, 0.09), 0, cf(1.68 - long / 2, 0.41, i * 0.5), rgb(66, 42, 34))
					end
					q("brass"):box(v3(0.16, 0.44, 22.02), 0.04, cf(-1.68, 0.2, 0), rgb(255, 255, 255))
				end,
				r.home - v3(0, 400, 0),
				folder,
				function(m)
					r.model = m
				end
			)
		elseif s.kind ~= "flap" and not s.hidden then
			local p = Look.box(folder, s.kind, a, b)
			if s.kind == "inwall" then
				p.Color, p.Transparency = rgb(70, 50, 44), 0
				p.Material = M.WoodPlanks
			else
				p.Transparency = 1
				p.CastShadow = false
			end
			if s.r then
				p.Shape = Enum.PartType.Cylinder
				p.Size = v3(s.y1 - s.y0, s.r * 2, s.r * 2)
				p.CFrame *= ang(0, 0, pi / 2)
			end
		end
	end
	local function dark(a: Vector3, b: Vector3, c: Color3, kind: string?)
		local p = Look.box(folder, kind or "back", a, b)
		p.Color, p.Material = c, M.SmoothPlastic
	end
	-- floors and ceilings for the camera, and dark behind the thin walls
	for _, q in
		{
			{ v3(0, -4, 0), v3(456, -0.4, 188) },
			{ v3(240, -4, 16), v3(360, 0, 50) },
			{ v3(452, -4, 140), v3(474, 0, 160) },
		}
	do
		dark(q[1], q[2], rgb(78, 54, 44), "floor")
	end
	dark(v3(-8, HIGH + 3, -8), v3(456, HIGH + 5, 188), rgb(20, 18, 24), "ceiling")
	dark(v3(-8, HIGH - 0.2, -8), v3(456, HIGH, -7), rgb(20, 18, 24))
	dark(v3(242, HIGH, -8), v3(248, HIGH + 4, 188), rgb(20, 18, 24))

	-- ---------------------------------------------------------- walls, floors, ceilings
	-- boards run the way you go
	put("boards", Walls.floor("boards", 180, 244), cf(122, 0, 90) * ang(0, pi / 2, 0))
	put("tiles", Walls.floor("tiles", 200, 130), cf(348, 0, 115))
	put("ceil1", Walls.ceiling(244, 184, rgb(226, 208, 184), rgb(110, 70, 48)), cf(120, HIGH, 90))
	put("ceil2", Walls.ceiling(204, 134, rgb(150, 164, 196), nil), cf(348, HIGH, 115))
	local L, C = Walls.living, Walls.hall
	put("wallA", Walls.wall(180, L), cf(0, 0, 90) * ang(0, -pi / 2, 0)) -- behind the shelves, looks to +x
	put("wallB", Walls.wall(240, L), cf(120, 0, 0) * ang(0, pi, 0)) -- with the fire, looks to +z
	put("wallC", Walls.wall(240, L, { { x = 3, w = 54, y0 = 39, y1 = 75 } }), cf(120, 0, 180)) -- window, looks to -z
	-- towards the hall, looks to -x. Along the wall: x of the drawing = 90 - z
	put(
		"wallD",
		Walls.wall(180, L, {
			{ x = 90 - 160, w = 24, y0 = 26, y1 = 52 },
			{ x = 90 - 70, w = 24, y0 = 0, y1 = 66 },
			{ x = 90 - 24, w = 6, y0 = 0, y1 = 3.6 },
		}),
		cf(240, 0, 90) * ang(0, pi / 2, 0)
	)
	put(
		"hallE",
		Walls.wall(208, C, { { x = 315 - 352, w = 30, y0 = 39, y1 = 75 }, { x = 371 - 352, w = 30, y0 = 39, y1 = 75 } }),
		cf(352, 0, 180)
	)
	put("hallF", Walls.wall(208, C, { { x = 1, w = 6, y0 = 0, y1 = 3.6 } }), cf(352, 0, 50) * ang(0, pi, 0))
	put(
		"hallG",
		Walls.wall(130, C, { { x = 115 - 150, w = 6, y0 = 0, y1 = 2.7 }, { x = 115 - 78, w = 39, y0 = 0, y1 = 67 } }),
		cf(448, 0, 115) * ang(0, pi / 2, 0)
	)
	-- back to the living room, looks to +x: x of the drawing = z - 115
	put(
		"hallH",
		Walls.wall(130, C, { { x = 70 - 115, w = 24, y0 = 0, y1 = 66 }, { x = 160 - 115, w = 24, y0 = 26, y1 = 52 } }),
		cf(248, 0, 115) * ang(0, -pi / 2, 0)
	)

	-- windows on the winter night
	put("window1", Walls.window(54, 36), cf(123, 39, 180))
	put("window2", Walls.window(30, 36), cf(315, 39, 180))
	put("window2", Walls.window(30, 36), cf(371, 39, 180))
	put("hatch", function(p)
		local c = rgb(236, 220, 192)
		for side = -1, 1, 2 do
			for _, s in { -1, 1 } do
				p("paint"):box(v3(2, 28, 2), 0.4, cf(s * 12.6, 13, side * 4.6), c)
			end
			p("paint"):box(v3(28, 2.4, 2.4), 0.5, cf(0, 27, side * 4.6), c)
		end
		-- glass left and right, and the small pane that is open: from 8 to 14 of 24, 5.6 high
		p("glass"):box(v3(10, 25, 0.4), 0, cf(-7, 12.6, 0), rgb(190, 214, 250))
		p("glass"):box(v3(8, 25, 0.4), 0, cf(8, 12.6, 0), rgb(190, 214, 250))
		p("glass"):box(v3(6, 19.8, 0.4), 0, cf(1, 15.8, 0), rgb(190, 214, 250))
		for _, x in { -2, 4 } do
			p("paint"):box(v3(0.7, 26, 1), 0.2, cf(x, 13, 0), c)
		end
		p("paint"):box(v3(24, 0.7, 1), 0.2, cf(0, 16, 0), c)
		p("paint"):box(v3(6, 0.6, 1), 0.2, cf(1, 5.8, 0), c)
	end, cf(244, 26, 160) * ang(0, pi / 2, 0))
	put("sillL", function(p)
		p("fine"):box(v3(26, 1.5, 9), 0.4, cf(0, -0.75, 0), rgb(236, 220, 192))
	end, cf(235.5, 26, 159) * ang(0, pi / 2, 0))
	put("sillH", function(p)
		p("fine"):box(v3(32, 1.5, 10), 0.4, cf(0, -0.75, 0), rgb(176, 190, 212))
	end, cf(253, 26, 164) * ang(0, pi / 2, 0))
	local red = rgb(150, 26, 38)
	put("curtainL", Walls.curtain(20, 78, -1, red), cf(123 - 32, 79, 176.6))
	put("curtainR", Walls.curtain(20, 78, 1, red), cf(123 + 32, 79, 176.6))
	put("rod", Walls.rod(92), cf(123, 79.6, 176))
	for _, x in { 315, 371 } do
		put("curtainl", Walls.curtain(11, 44, -1, rgb(58, 74, 124)), cf(x - 19, 79, 176.8))
		put("curtainr", Walls.curtain(11, 44, 1, rgb(58, 74, 124)), cf(x + 19, 79, 176.8))
		put("rod2", Walls.rod(54), cf(x, 79.6, 176.4))
	end
	for _, w in { { 123, 50 }, { 315, 27 }, { 371, 27 } } do
		local snow = Instance.new("ParticleEmitter")
		snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		snow.Color = ColorSequence.new(rgb(214, 226, 255))
		snow.Size = NumberSequence.new(0.7, 0.7)
		snow.Rate, snow.Lifetime = w[2] * 0.7, NumberRange.new(6, 9)
		snow.Speed, snow.SpreadAngle = NumberRange.new(4, 6), Vector2.new(14, 4)
		snow.EmissionDirection = Enum.NormalId.Bottom
		snow.LightInfluence, snow.LightEmission = 0, 0.3
		snow.Parent = add("box", v3(w[2], 0.2, 0.1), cf(w[1], 74, 180.3), MOON, nil, 1)
	end

	-- ---------------------------------------------------------- the living room
	put("fireplace", Walls.fireplace, cf(120, 0, 0))
	put("sofa", Furniture.sofa, cf(224, 0, 28.5) * ang(0, pi / 2, 0))
	put("armchair", Furniture.armchair, cf(146, 0, 156))
	put("table", Furniture.table, cf(141, 0, 76))
	put("tea", Furniture.tea, cf(139, 14, 69) * ang(0, 0.6, 0))
	put("glasses", Furniture.glasses, cf(137, 14, 84) * ang(0, 0.5, 0))
	put("shelves", Furniture.shelves, cf(7, 0, 85) * ang(0, -pi / 2, 0))
	put("books1", Furniture.row(55, 3), cf(7.4, 53.5, 57.6) * ang(0, -pi / 2, 0))
	put("books2", Furniture.row(3.4, 8), cf(7.4, 31.5, 57.6) * ang(0, -pi / 2, 0))
	put("books3", Furniture.row(4.4, 5), cf(7.4, 31.5, 107.8) * ang(0, -pi / 2, 0))
	put("chest", Furniture.chest, cf(227, 0, 113) * ang(0, pi / 2, 0))
	put("clock", Furniture.clock, cf(204, 0, 174))
	put("sideboard", Furniture.sideboard, cf(180, 0, 7) * ang(0, pi, 0))
	put("tank", Furniture.tank, cf(180, 23, 7) * ang(0, pi, 0))
	put("toybox", Furniture.toybox, cf(108, 0, 169))
	put("basket", Furniture.basket, cf(176, 0, 27))
	put("floorlamp", Furniture.floorlamp, cf(171, 0, 174))
	put("station1", Furniture.station(7.8), cf(87.5, 0, 125))
	put("pot", Furniture.pot, cf(46, 0, 140))
	for i, s in { { 24, 33, 7, 146, 154 }, { 52, 60, 5, 118, 126 }, { 30, 37, 4.5, 120, 128 }, { 56, 64, 9, 150, 157 } } do
		local c = ({ rgb(38, 92, 108), rgb(206, 60, 52), rgb(232, 172, 74), rgb(62, 110, 78) })[i]
		local r = ({ rgb(246, 216, 140), rgb(246, 232, 202), rgb(176, 40, 46), rgb(246, 216, 140) })[i]
		put(
			"present" .. i,
			Furniture.present(s[2] - s[1], s[3], s[5] - s[4], c, r),
			cf((s[1] + s[2]) / 2, 0, (s[4] + s[5]) / 2)
		)
	end
	-- on the mantelpiece and in front of it
	put("garland", Walls.garland(v3(-30, 42, 16.4), v3(30, 42, 16.4), 3.4, 34), cf(120, 0, 0))
	for i, x in { -22, -11, 10, 21 } do
		local c = ({ rgb(190, 40, 44), rgb(52, 104, 84), rgb(230, 166, 64), rgb(48, 84, 130) })[i]
		put(
			"stocking" .. i,
			Walls.stocking(c, rgb(246, 236, 216)),
			cf(120 + x, 39.6, 16.8) * ang(0, pi / 2, 0) * ang(0, (i % 2 - 0.5) * 0.2, 0)
		)
	end
	put("frame1", Walls.picture(1, 18, 18), cf(120, 62, 10) * ang(0, pi, 0))
	put("frame2", Walls.picture(4, 11, 11), cf(58, 50, 0) * ang(0, pi, 0))
	put("frame3", Walls.picture(6, 13, 13), cf(40, 56, 0) * ang(0, pi, 0))
	put("frame4", Walls.picture(14, 12, 12), cf(22, 48, 0) * ang(0, pi, 0))
	put("frame5", Walls.picture(2, 14, 14), cf(224, 50, 0) * ang(0, pi, 0))
	put("frame6", Walls.picture(10, 10, 12), cf(240, 50, 104) * ang(0, pi / 2, 0) * ang(0, 0, 0))
	put("frame7", Walls.picture(9, 10, 12), cf(240, 46, 122) * ang(0, pi / 2, 0))
	put("frame8", Walls.picture(7, 13, 13), cf(240, 50, 36) * ang(0, pi / 2, 0))
	for _, q in { { 97, 1.2 }, { 101, 0.8 }, { 143, 1 } } do
		put("mantelcandle", function(p)
			p("brass"):lathe({
				Vector2.new(1.9, 0),
				Vector2.new(2, 0.4),
				Vector2.new(0.6, 0.8),
				Vector2.new(0.5, 3),
				Vector2.new(1.3, 3.6),
				Vector2.new(1.2, 3.8),
				Vector2.new(0, 3.8),
			}, 18, nil, rgb(255, 255, 255))
			p("paint"):lathe(
				{ Vector2.new(0.8, 3.7), Vector2.new(0.8, 8.4), Vector2.new(0, 8.5) },
				14,
				nil,
				rgb(246, 226, 190)
			)
			p("glow"):lathe(
				{ Vector2.new(0.0005, 8.6), Vector2.new(0.46, 9.4), Vector2.new(0.34, 10.2), Vector2.new(0.0005, 11.6) },
				10,
				nil,
				rgb(236, 112, 46)
			)
		end, cf(q[1], 42.6, 8))
	end

	-- the rug: one middle, a frame of dark and light, fringes at both ends
	put("rug", function(p)
		local wool = Room.Wool
		local w, d = wool.x1 - wool.x0, wool.z1 - wool.z0
		p("rug"):box(v3(w - 11, 0.34, d - 11), 0.01, cf(0, 0.09, 0), rgb(255, 255, 255))
		local function frame(inset: number, wide: number, pen: string, c: Color3, y: number)
			for _, s in { -1, 1 } do
				p(pen):box(v3(w - inset * 2, 0.34, wide), 0.1, cf(0, y, s * (d / 2 - inset - wide / 2)), c)
				p(pen):box(v3(wide, 0.34, d - inset * 2), 0.1, cf(s * (w / 2 - inset - wide / 2), y, 0), c)
			end
		end
		frame(0, 3.2, "bigknit", rgb(150, 26, 40), 0.1)
		frame(3, 1, "bigknit#2", rgb(246, 226, 188), 0.12)
		frame(3.9, 1.8, "bigknit#3", rgb(30, 48, 88), 0.1)
		for i = 0, math.floor(d / 1.1) do
			local z = -d / 2 + 0.5 + i * 1.1
			for _, s in { -1, 1 } do
				p("linen"):tube({
					v3(s * w / 2, 0.2, z),
					v3(s * (w / 2 + 2), 0.14, z + sin(i * 2) * 0.3),
					v3(s * (w / 2 + 3.4), 0.12, z + sin(i * 2 + 1) * 0.6),
				}, 0.24, 6, rgb(250, 226, 188))
			end
		end
	end, cf(144, 0, 64))
	-- the wool that stands up around you
	table.insert(jobs, function()
		local m = Make.get("tuft", function(p)
			local down: { Color3 } = {} -- dark between the loops, light on top
			for i = 0, 12 do
				local y = 1 - math.abs(i / 12 - 0.5) * 2
				down[i + 1] = rgb(255, 255, 255):Lerp(rgb(70, 60, 66), (1 - y) ^ 1.4)
			end
			for i = 0, 3 do -- loops of yarn, open in the middle
				local at = ang(0, i * 0.8 + 0.2, 0) * cf(0, 0, (i % 2 - 0.5) * 0.3) * ang((i - 1.5) * 0.2, 0, 0)
				local tall = 0.8 + (i * 5 % 4) * 0.08
				p("paint"):tube(
					Make.Mesh.curve({
						at * v3(-0.2, 0, 0),
						at * v3(-0.42, tall * 0.6, 0.05),
						at * v3(0, tall, 0),
						at * v3(0.42, tall * 0.56, -0.05),
						at * v3(0.2, 0, 0),
					}, 3),
					0.095,
					6,
					down
				)
			end
		end)
		local src = m:FindFirstChildWhichIsA("BasePart")
		for i = 1, if src then 240 else 0 do
			local t = (src :: BasePart):Clone()
			t.CFrame = cf(0, -40, 0)
			t.CastShadow = false
			t.Parent = folder
			self.tufts[i] = t
		end
	end)

	-- the tree
	for i = 0, 7 do
		local r = 21.5 - i * 2.55
		put("boughs" .. i, Furniture.boughs(r, 13 - i, i * 0.7), cf(46, 13.4 + i * 7, 140))
		if i < 7 then
			put("boughs" .. i, Furniture.boughs(r, 13 - i, i * 0.7), cf(46, 16.6 + i * 7, 140) * ang(0, 0.3 + i, 0))
		end
		local list = { rgb(206, 34, 44), rgb(244, 188, 84), rgb(52, 110, 150), rgb(236, 226, 210), rgb(150, 60, 110) }
		for k = 0, 8 - i do
			local a = k / (9 - i) * pi * 2 + i * 0.7
			local kind, c = (k + i) % 3 + 1, (k * 2 + i) % #list + 1
			local at = cf(46 + cos(a) * r * 0.93, 12.2 + i * 7, 140 + sin(a) * r * 0.93)
			put("bauble" .. kind .. "_" .. c, Furniture.bauble(list[c], kind), at * ang(0, a, 0))
		end
		for k = 0, 11 - i do
			local a = k / (12 - i) * pi * 2 + i * 1.3
			local c = ({ rgb(232, 100, 42), rgb(232, 108, 52), rgb(214, 44, 32), rgb(232, 100, 42) })[(k + i) % 4 + 1]
			local b = add(
				"egg",
				v3(1.1, 1.7, 1.1),
				cf(46 + cos(a) * r * 0.86, 15 + i * 7, 140 + sin(a) * r * 0.86),
				c,
				M.Neon
			)
			b.CastShadow = false
			table.insert(self.bulbs, { part = b :: BasePart, colour = c, a = a * 3 + i })
		end
	end
	put("star", Furniture.star, cf(46, 75, 140) * ang(0, pi / 3, 0))
	put("treetop", Furniture.boughs(4, 6, 0.4), cf(46, 68, 140))

	-- lost on the floor: beside the way you go, flat enough to walk over
	put("yarn", Furniture.yarn(rgb(226, 120, 60)), cf(117, 0, 150) * ang(0, 2.4, 0))
	put("slipper", Furniture.slipper, cf(136, 0, 130) * ang(0, 0.3, 0))
	put("slipper", Furniture.slipper, cf(143.4, 0, 131.6) * ang(0, -0.24, 0))
	put("pencil", Furniture.pencil, cf(160, 0, 118) * ang(0, 0.5, 0))
	put("crumbs", Furniture.crumbs, cf(168, 0, 112))
	put("crumbs", Furniture.crumbs, cf(150, 0.3, 90))
	put("openbook", Furniture.openbook, cf(100, 0, 88) * ang(0, 0.5, 0))
	for i, q in { { 172, 122, 1.5 }, { 132, 108, 1.1 }, { 206, 92, 1.3 }, { 218, 18, 1.2 }, { 76, 98, 1.2 } } do
		put(
			"lost" .. i,
			function(p)
				local c = ({
					rgb(64, 118, 146),
					rgb(226, 150, 60),
					rgb(190, 58, 58),
					rgb(236, 220, 186),
					rgb(92, 130, 88),
				})[i]
				p("ink"):lathe({
					Vector2.new(1, 0),
					Vector2.new(1.02, 0.12),
					Vector2.new(0.96, 0.2),
					Vector2.new(0.8, 0.22),
					Vector2.new(0.72, 0.14),
					Vector2.new(0, 0.14),
				}, 26, CFrame.identity, c)
				for k = 0, 3 do
					local a = k * pi / 2 + 0.78
					p("ink"):lathe(
						{ Vector2.new(0.13, 0.14), Vector2.new(0.13, 0.16), Vector2.new(0, 0.16) },
						10,
						cf(cos(a) * 0.27, 0, sin(a) * 0.27),
						Make.dim(c, 0.3)
					)
				end
			end,
			cf(q[1], 0, q[2]) * ang(0, i, 0),
			nil,
			function(m)
				m:ScaleTo(q[3])
			end
		)
	end

	-- ---------------------------------------------------------- fire
	for i = 1, 9 do
		put(
			"flame",
			function(p)
				p("glow"):lathe(
					{
						Vector2.new(0.0005, -0.1),
						Vector2.new(0.8, 0.5),
						Vector2.new(1, 1.2),
						Vector2.new(0.7, 2.4),
						Vector2.new(0.3, 3.4),
						Vector2.new(0.0005, 4.4),
					},
					9,
					nil,
					{
						rgb(255, 200, 90),
						rgb(255, 170, 60),
						rgb(255, 130, 40),
						rgb(250, 90, 30),
						rgb(220, 56, 24),
						rgb(180, 40, 20),
					}
				)
			end,
			cf(120 + (i - 5) * 2.3, 5, 6.6 + (i % 3) * 1.4),
			folder,
			function(m)
				local p = m:FindFirstChildWhichIsA("BasePart")
				if p then
					p.Transparency = 0.12
					table.insert(
						self.flames,
						{ part = p, home = v3(120 + (i - 5) * 2.3, 4, 6.6 + (i % 3) * 1.4), k = i }
					)
					p:SetAttribute("Tall", 2 + 1.1 * (1 - math.abs(i - 5) / 5))
					p:SetAttribute("Full", p.Size)
				end
			end
		)
	end
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(rgb(255, 170, 80), rgb(255, 80, 30))
	sparks.Size = NumberSequence.new(0.5, 0)
	sparks.Rate, sparks.Lifetime, sparks.Speed = 9, NumberRange.new(1, 2.2), NumberRange.new(6, 11)
	sparks.SpreadAngle, sparks.LightEmission = Vector2.new(22, 22), 1
	sparks.Acceleration = v3(0, 3, 2)
	sparks.Parent = add("box", v3(16, 0.2, 4), cf(120, 5, 8), FIRE, nil, 1)
	for i, q in { { v3(120, 11, 19), 1.5, 80 }, { v3(120, 20, 46), 0.8, 60 }, { v3(150, 9, 40), 0.5, 50 } } do
		table.insert(self.fires, light(q[1] :: any, FIRE, q[2] :: any, q[3] :: any, i == 1))
	end

	-- ---------------------------------------------------------- fish
	for i = 1, 5 do
		local c = ({ rgb(255, 122, 40), rgb(250, 200, 60), rgb(236, 80, 90), rgb(255, 140, 60), rgb(120, 200, 230) })[i]
		put(
			"fish" .. i,
			function(p)
				p("ink"):blob(v3(2.8, 1.9, 0.9), 2, cf(0, 0, 0), c)
				p("leaf"):extrude(
					{ Vector2.new(0.4, 0), Vector2.new(-1.3, 1.2), Vector2.new(-1, 0), Vector2.new(-1.3, -1.2) },
					0.14,
					0.04,
					cf(-1.3, 0, 0),
					c
				)
				p("leaf"):extrude(
					{ Vector2.new(0.7, 0), Vector2.new(-0.8, 0.9), Vector2.new(-0.9, 0) },
					0.12,
					0.04,
					cf(-0.1, 0.8, 0),
					Make.dim(c, 0.85)
				)
				for _, s in { -1, 1 } do
					p("ink"):blob(v3(0.36, 0.36, 0.16), 1, cf(0.9, 0.2, s * 0.36), rgb(24, 20, 30))
				end
			end,
			cf(180, 30, 7),
			folder,
			function(m)
				table.insert(self.fish, {
					model = m,
					r = 5 + i * 1.6,
					y = 26.5 + i * 1.9,
					v = (if i % 2 == 0 then 1 else -1) * (0.3 + i * 0.05),
					a = i * 1.7,
				})
			end
		)
	end
	light(v3(180, 33, 17), rgb(90, 200, 230), 0.9, 44)

	-- the grandfather clock: the big hand is at twelve when the little door shuts
	self.hands[1] = add("box", v3(0.6, 5.2, 0.24), cf(204, 58, 167.5), rgb(30, 26, 40))
	self.hands[2] = add("box", v3(0.9, 3.6, 0.24), cf(204, 58, 167.6), rgb(30, 26, 40))
	put(
		"pendulum",
		function(p)
			p("brass"):lathe(
				{ Vector2.new(0.0005, 0.7), Vector2.new(2, 0.5), Vector2.new(2.3, 0) },
				22,
				cf(0, -19.5, 0) * ang(-pi / 2, 0, 0),
				rgb(255, 255, 255)
			)
			p("brass"):box(v3(0.4, 18, 0.2), 0.08, cf(0, -9, 0), rgb(255, 255, 255))
		end,
		cf(204, 42, 173),
		folder,
		function(m)
			self.pendulum = m
		end
	)

	-- ---------------------------------------------------------- light in the living room
	light(v3(171, 47, 170), rgb(255, 186, 116), 1.1, 60) -- lamp by the armchair
	light(v3(171, 40, 160), rgb(255, 186, 116), 0.5, 40)
	light(v3(66, 26, 120), rgb(255, 170, 90), 0.8, 46) -- the tree
	light(v3(30, 42, 116), rgb(255, 170, 90), 0.6, 40)
	light(v3(62, 60, 132), rgb(255, 170, 90), 0.5, 40)
	light(v3(46, 72, 132), rgb(255, 214, 130), 0.6, 30)
	light(v3(17, 46, 74), rgb(255, 214, 160), 0.9, 28) -- the shelf with the four things
	light(v3(17, 46, 96), rgb(255, 214, 160), 0.9, 28)
	light(v3(40, 58, 60), rgb(150, 144, 220), 0.75, 90)
	light(v3(58, 30, 84), rgb(255, 178, 108), 0.4, 60)
	light(v3(200, 56, 110), rgb(140, 140, 220), 0.45, 60)
	light(v3(200, 40, 60), rgb(255, 190, 140), 0.35, 60)
	spot(v3(123, 74, 178), v3(112, 0, 112), MOON, 3.4, 78, true) -- moon through the window
	light(v3(232, 38, 108), rgb(255, 190, 120), 0.5, 26)
	for i = -1, 1 do -- and its light in the air
		ray(v3(123 + i * 11, 62, 178), v3(114 + i * 14, 0, 122 + i * 4), 9, 17, rgb(110, 136, 226), 0.93)
	end
	-- one ray under the sofa
	spot(v3(206, 7, 34), v3(232, 0, 22), rgb(255, 190, 120), 1.6, 40)

	-- ---------------------------------------------------------- the hall
	put("stairs", Hall.stairs, cf(324, 0, 57))
	for i, q in { { 258, 300 }, { 304, 346 }, { 350.4, 392 }, { 396, 441 } } do
		put("coatshelf" .. i, Hall.shelf(q[2] - q[1]), cf((q[1] + q[2]) / 2, 26, 176))
	end
	for i, x in { 268, 288, 312, 336, 360, 382, 406, 428 } do
		local c = ({ rgb(150, 54, 58), rgb(48, 72, 116), rgb(206, 148, 62), rgb(58, 104, 92) })[i % 4 + 1]
		put(
			"coat" .. i % 4,
			Hall.coat(c, ({ rgb(236, 222, 196), rgb(120, 80, 60), rgb(70, 60, 80) })[i % 3 + 1]),
			cf(x, 23, 176) * ang(0, (i % 3 - 1) * 0.1, 0)
		)
	end
	for i, q in { { 280, 4 }, { 326, 3 }, { 372, 4 }, { 420, 3 } } do
		put(
			"hat" .. i,
			Hall.hat(({ rgb(72, 58, 96), rgb(140, 62, 54), rgb(56, 84, 76), rgb(120, 92, 62) })[i], q[2]),
			cf(q[1], 26, 177.4) * ang(0, i, 0)
		)
	end
	local brown, moss, blue = rgb(150, 78, 48), rgb(70, 104, 82), rgb(60, 86, 130)
	put("shoe1", Hall.shoe(brown, 3.9), cf(274.5, 0, 163.5))
	put("shoe1", Hall.shoe(brown, 3.9), cf(274.5, 0, 170.5))
	put("shoe2", Hall.shoe(blue, 3.9), cf(378.5, 0, 136.5))
	put("shoe2", Hall.shoe(blue, 3.9), cf(404.5, 0, 114.5))
	put("boot", Hall.shoe(moss, 4.9), cf(324, 0, 152.5))
	put("boot", Hall.shoe(moss, 4.9), cf(343.5, 0, 120.5))
	put("bag", Hall.bag, cf(299, 0, 94) * ang(0, pi, 0))
	put("umbrellas", Hall.umbrellas, cf(440, 0, 100))
	put("front", Hall.front, cf(447.8, 0, 78) * ang(0, pi / 2, 0))
	put("station2", Furniture.station(5.8), cf(433.5, 0, 122.5))
	put("inner", Hall.inner, cf(244, 0, 70) * ang(0, pi / 2, 0))
	put("flap", Hall.flap, cf(243.6, 5.7, 70) * ang(0, pi / 2, 0), folder, function(m)
		self.flap = m
	end)
	put("mat", function(p)
		p("cloth"):box(v3(30, 0.3, 16), 0.1, cf(0, 0.15, 0), rgb(150, 104, 66))
		p("cloth"):box(v3(26, 0.32, 12), 0.05, cf(0, 0.16, 0), rgb(120, 40, 46))
	end, cf(436, 0, 76) * ang(0, pi / 2, 0))
	put("hframe1", Walls.picture(6, 15, 15), cf(300, 56, 50) * ang(0, pi, 0))
	put("hframe2", Walls.picture(8, 12, 12), cf(276, 48, 50) * ang(0, pi, 0))
	put("hframe3", Walls.picture(10, 11, 13), cf(248, 56, 104) * ang(0, -pi / 2, 0))
	for _, x in { 315, 371 } do
		spot(v3(x, 72, 178), v3(x - 6, 0, 118), MOON, 2.4, 62, true)
		light(v3(x - 6, 12, 124), MOON, 0.5, 50)
		ray(v3(x, 60, 179), v3(x - 8, 0, 116), 26, 40, rgb(110, 144, 230), 0.93)
	end
	light(v3(290, 46, 104), rgb(96, 124, 230), 0.6, 60)
	light(v3(400, 46, 90), rgb(96, 124, 230), 0.6, 60)
	light(v3(436, 30, 78), rgb(255, 170, 110), 0.6, 40)
	light(v3(254, 6, 70), rgb(255, 170, 100), 0.7, 24) -- from the warm room, through the flap

	-- the little door, wide open, and light behind it
	put("little", Hall.little, cf(447.4, 0, 150) * ang(0, pi / 2, 0))
	light(v3(444.6, 3.2, 146), rgb(255, 176, 92), 1.6, 34, true)
	light(v3(452, 1.9, 150), rgb(255, 190, 110), 1.4, 14)
	light(v3(466, 2, 150), rgb(255, 190, 110), 1.6, 18)

	-- inside the walls: planks, and light that falls in through the cracks
	put("plankA", Hall.planks(100, 6, 0.6), cf(298, 0, 21))
	put("plankA", Hall.planks(100, 6, 0.6), cf(298, 0, 27.0))
	put("plankB", Hall.planks(23, 6, 0.6), cf(348, 0, 38.6) * ang(0, pi / 2, 0))
	put("plankB", Hall.planks(29, 6, 0.6), cf(354, 0, 35.6) * ang(0, pi / 2, 0))
	put("plankC", Hall.planks(16, 6, 0.5), cf(464, 0, 146.9))
	put("plankC", Hall.planks(16, 6, 0.5), cf(464, 0, 153.1))
	for i, at in
		{
			v3(262, 3.2, 26.2),
			v3(290, 3.2, 21.8),
			v3(318, 3.2, 26.2),
			v3(344, 3.2, 21.8),
			v3(353.4, 3.2, 40),
			v3(348.6, 3.2, 58),
		}
	do
		put("walllamp", function(p)
			p("glow"):blob(v3(0.7, 1, 0.7), 2, cf(0, -0.4, 0), rgb(255, 150, 60))
			p("paint"):lathe(
				{ Vector2.new(0.2, 0.5), Vector2.new(0.24, 0), Vector2.new(0.16, -0.1) },
				8,
				nil,
				rgb(34, 60, 52)
			)
			p("paint"):tube({ v3(0, 0.4, 0), v3(0, 0.9, 0) }, 0.05, 4, rgb(34, 60, 52))
		end, cf(at))
		light(at - v3(0, 0.8, 0), rgb(255, 176, 104), 1.7, 26, i % 2 == 1)
	end

	for i, q in
		{ { 258, 21.34, pi }, { 276, 26.66, 0 }, { 296, 21.34, pi }, { 314, 26.66, 0 }, { 334, 21.34, pi } } :: { { number } }
	do
		put("alley" .. i % 3 + 1, Hall.alley(i % 3 + 1), cf(q[1], 0, q[2]) * ang(0, q[3], 0))
	end
	put("alley2", Hall.alley(2), cf(353.7, 0, 42) * ang(0, pi / 2, 0))
	-- between the two wallpapers: without these the camera looks into nothing on the way in
	for _, q in { { 0, 17, 6, 20.9 }, { 0, 27.1, 6, 31 }, { 3.7, 20.9, 6, 27.1 } } do
		Look.box(folder, "inwall", v3(240.8, q[1], q[2]), v3(248, q[3], q[4]))
	end
	put("sticksA", Hall.sticks(113), cf(297.5, 0, 24))
	put("sticksB", Hall.sticks(23), cf(351, 0, 38.2) * ang(0, pi / 2, 0))
	put("sticksC", Hall.sticks(20), cf(462, 0, 150))
	put("ribbonA", Hall.ribbon(108), cf(295, 0, 24))
	put("ribbonB", Hall.ribbon(26), cf(351, 0, 37) * ang(0, pi / 2, 0))
	put("ribbonC", Hall.ribbon(24), cf(462, 0, 150))
	-- lights along the coat shelf: the high way
	for i, q in { { 258, 300 }, { 304, 346 }, { 350.4, 392 }, { 396, 441 } } do
		put("shelflights" .. i, Walls.garland(v3(q[1], 25, 171.6), v3(q[2], 25, 171.6), 2.4, 30), CFrame.identity)
		light(v3((q[1] + q[2]) / 2, 30, 165), rgb(255, 170, 96), 0.8, 44)
	end
	-- somebody left the light on upstairs, and the street lamp comes in through the coloured glass
	light(v3(300, 60, 64), rgb(255, 176, 104), 0.9, 60)
	for i, q in { { 214, 62, 50 }, { 255, 176, 72 }, { 70, 150, 230 }, { 80, 190, 130 } } do
		spot(v3(444, 50, 72 + i * 2.6), v3(414 - i % 2 * 8, 0, 64 + i * 12), rgb(q[1], q[2], q[3]), 3, 22)
	end

	-- ---------------------------------------------------------- draughts: streaks of snow dust, a moment before they push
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

	-- ---------------------------------------------------------- the lever, the rails
	put("leverfoot", function(p)
		p("fine"):box(v3(4.4, 1.2, 5), 0.3, cf(0, 0.6, 0), rgb(56, 104, 148))
		p("brass"):lathe(
			{ Vector2.new(1.1, 0), Vector2.new(1.1, 0.5), Vector2.new(0, 0.6) },
			18,
			cf(0.3, 1.4, 0) * ang(0, 0, 0),
			rgb(255, 255, 255)
		)
	end, cf(88, 0, 145))
	put(
		"leverstick",
		function(p)
			p("silver"):tube({ v3(0, 0, 0), v3(0, 5.4, 0) }, 0.32, 9, rgb(255, 255, 255))
			p("ink"):blob(v3(2, 2, 2), 2, cf(0, 6.2, 0), rgb(214, 40, 40))
		end,
		cf(88, 1.4, 145) * ang(0.6, 0, 0),
		self.marks.points,
		function(m)
			self.lever = { model = m, at = 0, want = 0 }
		end
	)
	put("rails", function(p)
		local function piece(s0: number, step: number, n: number)
			local left, right = {}, {}
			for i = 0, n do
				local x, z, dx, dz = Train.at(s0 + i * step)
				local at = CFrame.lookAt(v3(x, 0, z), v3(x + dx, 0, z + dz))
				table.insert(left, at * v3(-1.35, 0.34, 0))
				table.insert(right, at * v3(1.35, 0.34, 0))
				if i % 2 == 0 then
					p("wood"):box(
						v3(4.6, 0.2, 1.1),
						0.04,
						at * cf(0, 0.1, 0),
						Make.dim(rgb(150, 96, 60), 0.8 + (i * 5 % 4) * 0.1)
					)
				end
			end
			p("silver"):tube(left, 0.16, 4, rgb(255, 255, 255))
			p("silver"):tube(right, 0.16, 4, rgb(255, 255, 255))
		end
		local n = 142
		piece(-0.01 - n * (2 * pi * 34 / n), 2 * pi * 34 / n, n)
		piece(0, 1.7, math.floor(Train.Long / 1.7))
	end, CFrame.identity)

	-- dust animals in front of the hole behind the sofa, and the crumbs they want
	for i = 1, 6 do
		local home = cf(237.4 - (i % 2) * 1.6, 0.9 + (i % 3) * 0.7, 20 + i * 1.3) * ang(0, pi / 2, 0)
		local out = cf(207 + (i % 3) * 2.4, 0.9, 24 + i * 1.7) * ang(0, i * 1.4, 0)
		put(
			"dust" .. i % 3,
			function(p)
				local c = ({ rgb(166, 160, 178), rgb(190, 180, 186), rgb(140, 138, 164) })[i % 3 + 1]
				p("fur"):blob(v3(1.9, 1.7, 2), 2, nil, c, Make.Mesh.rough(0.1, 4, i))
				for k = 0, 90 do
					local y = 1 - (k + 0.5) / 91 * 2
					local a = k * 2.4
					local r = math.sqrt(1 - y * y)
					local d = v3(cos(a) * r, y, sin(a) * r)
					if not (d.Z < -0.5 and math.abs(d.Y) < 0.5) then
						p("fur"):tube(
							{ d * 0.8, d * 1.24 + v3(sin(k) * 0.12, 0.05, cos(k) * 0.12) },
							function(t: number)
								return 0.1 * (1 - t * 0.9)
							end,
							3,
							c
						)
					end
				end
				for _, s in { -1, 1 } do
					p("ink"):blob(v3(0.4, 0.5, 0.2), 1, cf(s * 0.3, 0.2, -0.94), rgb(26, 20, 32))
					p("glow"):blob(v3(0.12, 0.12, 0.06), 0, cf(s * 0.3 - 0.06, 0.32, -1.04), rgb(230, 230, 230))
					p("paint"):blob(v3(0.4, 0.24, 0.5), 1, cf(s * 0.44, -0.76, -0.4), Make.dim(c, 0.6))
				end
			end,
			home,
			self.marks.biscuit,
			function(m)
				table.insert(self.dust, { model = m, home = home, out = out, at = 0, want = 0, wait = 0 })
			end
		)
	end
	put("biscuitcrumbs", Furniture.crumbs, cf(206, -400, 29), folder, function(m)
		m:ScaleTo(1.3)
		self.crumbs = m
	end)
	Make.all(jobs)
	return self
end

local WHEN = { drawers = 0.55, wool = 0.4, ruler = 0.5, dust = 1.6 }
function House.prepared(self: House, id: string, now: boolean?)
	if self.done[id] then
		return
	end
	self.done[id] = true
	local start = if now then 1 else 0
	if id == "drawers" then
		for i, d in self.drawers do
			d.want, d.at, d.wait = 1, start, (i - 1) * 0.28
		end
		for i, w in self.wool do
			w.want, w.at, w.wait = 1, start, 0.3 + i * 0.2
		end
	elseif id == "ruler" then
		self.ruler.want, self.ruler.at = 1, start
		self.ruler.box.CanQuery = true
	elseif id == "points" then
		self.lever.want = 1
	elseif id == "biscuit" then
		self.crumbs:PivotTo(cf(206, 0, 29))
		for i, d in self.dust do
			d.want, d.at, d.wait = 1, start, 0.4 + i * 0.12
		end
	end
	if now then
		self:settle()
	end
end

local FAR = v3(0, -400, 0)
-- puts everything where its movement is right now
function House.settle(self: House)
	for _, d in self.drawers do
		local at = d.shut:Lerp(d.open, ease(d.at))
		d.box.CFrame = at * cf(0, d.box.Size.Y / 2, 0)
		d.model:PivotTo(at * ang(0, pi / 2, 0))
	end
	for _, w in self.wool do
		w.model:PivotTo(if w.at <= 0 then w.home + FAR else w.home + v3(0, (1 - ease(w.at)) * 3, 0))
	end
	local r = self.ruler
	if r.at <= 0 then
		r.model:PivotTo(r.home + FAR)
	else
		local u = r.at
		local drop = if u < 0.6 then 1 - (u / 0.6) ^ 2 else 0.07 * sin((u - 0.6) / 0.4 * pi)
		r.model:PivotTo((r.home + v3(0, drop * 6, 0)) * ang(drop * 0.3, 0, 0))
	end
	for _, d in self.dust do
		d.model:PivotTo(d.home:Lerp(d.out, d.at * d.at * (3 - 2 * d.at)))
	end
end

function House.reset(self: House)
	table.clear(self.done)
	for _, list in { self.drawers :: { any }, self.wool :: { any }, self.dust :: { any } } do
		for _, d in list do
			d.at, d.want = 0, 0
		end
	end
	self.ruler.at, self.ruler.want = 0, 0
	self.ruler.box.CanQuery = false
	self.lever.want = 0
	self.crumbs:PivotTo(cf(206, -400, 29))
	self:settle()
end

-- the colour of the rug at a place, as in Kit/Weave
local CREAM, GOLD, REDS, BLUE = rgb(250, 230, 190), rgb(236, 166, 70), rgb(190, 40, 54), rgb(40, 60, 104)
local function rugAt(x: number, z: number): Color3
	local wool = Room.Wool
	local edge = math.min(x - wool.x0, wool.x1 - x, z - wool.z0, wool.z1 - z)
	if edge < 5.6 then
		return if edge < 3 then rgb(160, 32, 46) elseif edge < 4 then CREAM else BLUE
	end
	local u, v = ((x - 144) / 16) % 1, ((z - 64) / 16) % 1
	local dx, dy = math.abs(u - 0.5), math.abs(v - 0.5)
	local inner = dx + dy < 0.5
	if not inner then
		dx, dy = 0.5 - dx, 0.5 - dy
	end
	local d = dx + dy
	if d > 0.455 then
		return CREAM
	elseif d > 0.42 or d < 0.05 then
		return GOLD
	end
	local m, n = math.max(dx, dy), math.min(dx, dy)
	if (m < 0.2 and n < (0.2 - m) * 0.9 + 0.012) or (n > 0.02 and m < 0.15 and m - n < 0.042) then
		return CREAM
	end
	return if inner then REDS else BLUE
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
		local step = 2.7
		for i = -8, 8 do
			for j = -8, 8 do
				if n < #self.tufts and i * i + j * j < 72 then
					local gx, gz = at.X // step + i, at.Z // step + j
					local r = (sin(gx * 12.9 + gz * 78.2) * 43758.5) % 1
					local q = (sin(gx * 39.3 + gz * 11.1) * 24634.6) % 1
					local x, z = (gx + r) * step, (gz + q) * step
					if x > wool.x0 and x < wool.x1 and z > wool.z0 and z < wool.z1 then
						n += 1
						local p = self.tufts[n]
						local tall = (1.3 + r * 1) * grow
						local wide = 1.5 + q * 0.7
						p.Size = v3(wide, tall, wide)
						p.CFrame = cf(x, tall * 0.44, z) * ang((q - 0.5) * 0.4, r * 6, (r - 0.5) * 0.4)
						p.Color = rugAt(x, z)
					end
				end
			end
		end
	end
	for i = n + 1, #self.tufts do
		if self.tufts[i].Position.Y < -10 then
			break
		end
		self.tufts[i].CFrame = cf(0, -40, 0)
	end
end

-- t = second of the evening, close = when the door shuts
function House.step(self: House, dt: number, t: number, close: number, focus: Vector3, size: number, flap: boolean)
	self.clock += dt
	local c = self.clock
	-- what is being prepared moves to its place
	local busy = false
	local function go(d: any, time: number)
		if d.at < d.want then
			busy = true
			d.wait = (d.wait or 0) - dt
			if d.wait <= 0 then
				d.at = math.min(d.want, d.at + dt / time)
			end
		end
	end
	for _, d in self.drawers do
		go(d, WHEN.drawers)
	end
	for _, w in self.wool do
		go(w, WHEN.wool)
	end
	for _, d in self.dust do
		go(d, WHEN.dust)
	end
	go(self.ruler, WHEN.ruler)
	if busy then
		self:settle()
	end
	local lever = self.lever
	if lever.at ~= lever.want then
		lever.at += math.clamp(lever.want - lever.at, -dt * 6, dt * 6)
		lever.model:PivotTo(cf(88, 1.4, 145) * ang(0.6 - 1.2 * ease(lever.at), 0, 0))
	end

	-- the smaller you are, the slower everything seems
	local slow = math.clamp(size / 20, 0.35, 1)
	if focus.X < 260 then
		for i, l in self.fires do
			local full = if i == 1 then 1.5 elseif i == 2 then 0.8 else 0.5
			l.Brightness = full * (0.88 + 0.1 * sin(c * 9 + i * 2) + 0.12 * sin(c * 23 + i) * sin(c * 5.3))
		end
		for _, f in self.flames do
			local full = f.part:GetAttribute("Full") :: Vector3
			local tall = (f.part:GetAttribute("Tall") :: number)
				* (0.8 + 0.26 * sin(c * 7 * slow + f.k * 2.1) + 0.16 * sin(c * 13 * slow + f.k))
			f.part.Size = v3(full.X * 1.5, full.Y * tall, full.Z * 1.2)
			f.part.CFrame = cf(f.home + v3(sin(c * 3 * slow + f.k) * 0.5, full.Y * tall / 2, 0))
				* ang(0, c * 0.6 + f.k, 0)
				* ang(0, 0, sin(c * 5 * slow + f.k * 1.7) * 0.1)
		end
		for _, f in self.fish do
			f.a += f.v * dt * slow
			local x, z = 180 + cos(f.a) * f.r, 7 + sin(f.a) * 2.6
			local dir = if f.v > 0 then 1 else -1
			local face = v3(-sin(f.a) * f.r * dir, 0, cos(f.a) * 2.6 * dir)
			f.model:PivotTo(
				CFrame.lookAt(v3(x, f.y + sin(f.a * 3) * 0.6, z), v3(x, f.y + sin(f.a * 3) * 0.6, z) + face)
					* ang(0, pi / 2 + sin(c * 8 * slow + f.r) * 0.16, 0)
			)
		end
		local a = math.clamp((close - t) / 300, 0, 1) * pi * 2
		self.hands[1].CFrame = cf(204, 58, 167.5) * ang(0, 0, a) * cf(0, 2.2, 0)
		self.hands[2].CFrame = cf(204, 58, 167.6) * ang(0, 0, a / 12) * cf(0, 1.5, 0)
		self.pendulum:PivotTo(cf(204, 42, 173) * ang(0, 0, sin(c * pi) * 0.1))
		for i, b in self.bulbs do
			if (i + math.floor(c * 60)) % 6 == 0 then
				b.part.Color = b.colour:Lerp(rgb(70, 40, 30), 0.36 + 0.34 * sin(c * 1.4 + b.a))
			end
		end
	end
	for i, w in Room.Winds do
		local strength, soon = Room.blow(w, t)
		self.winds[i].Enabled = size < 8 and (strength > 0 or soon < 0.5)
	end
	local want = if flap then 1 else 0
	if self.flapAt ~= want or want == 1 then
		self.flapAt += math.clamp(want - self.flapAt, -dt * 4, dt * 9)
		local swing = self.flapAt * (1.1 + 0.12 * sin(c * 7))
		self.flap:PivotTo(cf(243.6, 5.7, 70) * ang(0, 0, swing) * ang(0, pi / 2, 0))
	end
	if self.done.biscuit and focus.X < 300 then
		for i, d in self.dust do
			if d.at >= 1 then
				d.model:PivotTo(
					d.out
						* cf(0, math.abs(sin(c * 5 * slow + i)) * 0.35, 0)
						* ang(0, sin(c * 1.1 + i * 2) * 0.8, sin(c * 9 * slow + i) * 0.1)
				)
			end
		end
	end
	tuft(self, focus, size)
end

return House
