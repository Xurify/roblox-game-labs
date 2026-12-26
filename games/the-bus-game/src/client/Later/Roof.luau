--!strict
--[[ Roof: something on the roof works loose (the rules: Shared/Sim/Roof). It rocks and slides towards the edge, a strap of it swings
past a window, and through the hatch one sees it lean over the hole. The hatch is the same as under the balloon (Bus/Blimp).
  Roof.new(o) -> self        o = { kit }
  self:set(state, plan)      a whole state. Builds the hatch on a trip on which something can work loose
  self:hear(d)               the message "roof"
  self:step(dt)
  self:road()                the bus has left: what lay at the door is on the roof again ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local SkyWay = require(ReplicatedStorage.Shared.Sim.SkyWay)
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)
local Client = script.Parent.Parent
local Blimp = require(Client.Bus.Blimp)
local Carve = require(Client.Road.Kit.Carve)
local Fx = require(Client.Trouble.Fx)
local Mesh = require(Client.Kit.Mesh)
local Skin = require(Client.Bus.Skin)

local Roof = {}
Roof.__index = Roof
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local c = Color3.fromRGB
local HATCH_Z: number, CEILING: number = BusPlan.HATCH.Z, Blimp.CEILING
local WINDOW_Z: number = BusPlan.ROW_Z[4] -- the last row but one: beside the hatch
local SKIN: any = Skin.new(0, BusPlan.ROOF_Y - 0.1, 0.5, 1.7) -- as in Bus/Shell
local WOOD, DARK, ROPE = c(196, 132, 74), c(74, 52, 60), c(226, 200, 150)
local WET = c(178, 184, 200)
local SKY = { c(74, 92, 120), c(112, 132, 156) }
local REST, EDGE = 5, 7.4 -- x: where it lies when it begins to knock, and when it goes
local AT_DOOR: Vector3 = BusPlan.IN + v3(1.6, 0, 3.6) -- beside the entrance, out of the way

local function handle(b: any, y: number, z: number)
	b:tube(
		Mesh.curve({ v3(-0.45, y, z), v3(-0.3, y + 0.32, z), v3(0.3, y + 0.32, z), v3(0.45, y, z) }, 4),
		0.09,
		7,
		DARK
	)
end
local BUILD: { [string]: (any) -> () } = {
	case = function(b)
		b:box(v3(3.3, 1.5, 2.2), 0.24, cf(0, 0.75, 0), c(206, 98, 78))
		b:box(v3(3.36, 0.1, 2.26), 0.04, cf(0, 0.92, 0), c(150, 66, 60)) -- where it opens
		for _, x in { -0.95, 0.95 } do
			b:box(v3(0.3, 1.58, 2.28), 0.06, cf(x, 0.75, 0), DARK)
			b:box(v3(0.4, 0.34, 0.1), 0.05, cf(x, 0.95, -1.17), c(232, 184, 92))
		end
		for _, x in { -1.56, 1.56 } do
			for _, z in { -1.0, 1.0 } do
				b:box(v3(0.34, 0.4, 0.34), 0.1, cf(x, 1.38, z), c(232, 184, 92))
			end
		end
		handle(b, 0.86, -1.2)
	end,
	parcel = function(b)
		local paper = c(206, 164, 112)
		b:box(v3(2.5, 1.9, 2.1), 0.14, cf(0, 0.95, 0), paper)
		b:box(v3(2.54, 0.1, 0.5), 0.03, cf(0, 1.88, 0), c(188, 146, 96)) -- the fold
		b:box(v3(0.12, 1.96, 2.16), 0.05, cf(-0.3, 0.95, 0), ROPE)
		b:box(v3(2.56, 1.96, 0.12), 0.05, cf(0, 0.95, 0.2), ROPE)
		for _, s in { -1, 1 } do
			local loop = {}
			for i = 0, 10 do
				local a = i / 10 * 2 * pi
				loop[i + 1] = v3(-0.3 + s * (0.34 - 0.34 * cos(a)), 1.98 + 0.12 * sin(a / 2), 0.2 + 0.24 * sin(a) * s)
			end
			b:tube(loop, 0.06, 6, ROPE)
		end
		b:box(v3(0.62, 0.06, 0.5), 0.02, cf(0.72, 1.91, -0.6), c(222, 226, 206)) -- the stamp
		b:box(v3(0.4, 0.07, 0.3), 0.02, cf(0.72, 1.92, -0.6), c(82, 140, 116))
	end,
	ladder = function(b)
		for _, x in { -0.72, 0.72 } do
			b:box(v3(0.26, 0.34, 6.4), 0.08, cf(x, 0.2, 0), WOOD)
		end
		for i = 0, 6 do
			b:tube({ v3(-0.72, 0.2, -2.7 + i * 0.9), v3(0.72, 0.2, -2.7 + i * 0.9) }, 0.13, 8, c(176, 112, 62))
		end
		for _, z in { -3.1, 3.1 } do
			for _, x in { -0.72, 0.72 } do
				b:box(v3(0.32, 0.4, 0.3), 0.07, cf(x, 0.2, z), c(82, 140, 116))
			end
		end
	end,
}
local LEANS = 0.6 -- there is only so much room between the ceiling and the roof
local TOP: { [string]: number } = { case = 1.5, parcel = 1.95, ladder = 0.4 }

-- what flaps at the window: a belt with a buckle. Origin: where it comes over the edge of the roof
local function strap(): any
	local b = Mesh.new()
	local line = {}
	for i = 0, 9 do
		local t = i / 9
		line[i + 1] = v3(0.06 * sin(t * 7), -t * 4.1, 0.16 * sin(t * 5))
	end
	for i = 1, 9 do
		local p, q = line[i], line[i + 1]
		b:box(v3(0.1, (q - p).Magnitude + 0.06, 0.42), 0.03, CFrame.lookAt((p + q) / 2, q) * ang(pi / 2, 0, 0), DARK)
	end
	for _, z in { -0.32, 0.32 } do
		b:box(v3(0.16, 0.74, 0.12), 0.04, cf(line[10] + v3(0, -0.2, z)), c(232, 184, 92))
	end
	for _, y in { 0.1, -0.5 } do
		b:box(v3(0.16, 0.12, 0.74), 0.04, cf(line[10] + v3(0, y, 0)), c(232, 184, 92))
	end
	return b
end
-- the storm over the hole, seen from below
local function sky(): any
	local b = Mesh.new()
	local rows: { { number } } = {}
	for i = 0, 6 do
		rows[i] = {}
		for j = 0, 6 do
			local x, z = -1.12 + i * 0.373, -1.12 + j * 0.373
			local k = 0.5 + 0.5 * math.noise(x * 1.4, z * 0.8, 4)
			rows[i][j] = b:vert(v3(x, 0.08 * cos(x) * cos(z), z), SKY[1]:Lerp(SKY[2], clamp(k, 0, 1)))
		end
	end
	for i = 0, 5 do
		for j = 0, 5 do
			Carve.face(b, rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], v3(0, -1, 0))
		end
	end
	return b
end
-- the frame on the roof, so that the hole is there from outside as well
local function collar(): any
	local b = Mesh.new()
	for _, q in { { 0, -1.4, 3.2, 0.4 }, { 0, 1.4, 3.2, 0.4 }, { -1.4, 0, 0.4, 2.4 }, { 1.4, 0, 0.4, 2.4 } } do
		b:box(v3(q[3], 0.7, q[4]), 0.08, cf(q[1], 0, q[2]), c(166, 106, 60))
	end
	b:shade({ low = 0.86, high = 1.05 })
	return b
end
-- its lid, hinged at the front edge: it opens outwards, so that the hole is free from every side
local function cover(): any
	local b = Mesh.new()
	for i = 0, 4 do
		b:box(v3(0.5, 0.14, 2.7), 0.04, cf(-1.02 + i * 0.51, 0.07, 1.35), if i % 2 == 0 then WOOD else c(182, 122, 68))
	end
	for _, z in { 0.5, 2.2 } do
		b:box(v3(2.5, 0.1, 0.3), 0.03, cf(0, -0.04, z), c(166, 106, 60))
	end
	b:shade({ low = 0.86, high = 1.05 })
	return b
end
-- what a wet thing leaves on the floor
local function pool(): any
	local b = Mesh.new()
	local ring, mid = {}, b:vert(v3(0, 0.05, 0), c(126, 146, 160))
	for i = 1, 28 do
		local a = i / 28 * 2 * pi
		local r = 1 + 0.14 * sin(a * 3 + 1) + 0.08 * sin(a * 5)
		ring[i] = b:vert(v3(cos(a) * 2.2 * r, 0.03, sin(a) * 1.7 * r), c(108, 122, 132))
	end
	for i = 1, 28 do
		Carve.tri(b, mid, ring[i], ring[i % 28 + 1], Vector3.yAxis)
	end
	return b
end

function Roof.new(o: any): any
	return setmetatable({ o = o, open = 0, t = 0, knockAt = 0 }, Roof)
end

local function put(self: any, b: any, name: string, smooth: number?): MeshPart?
	local part = b:build({ smooth = smooth or 45, name = name, of = "plain" })
	if part then
		part.CastShadow = false
		part.Parent = self.folder
	end
	return part
end
local function place(part: BasePart?, at: CFrame, size: Vector3?)
	if part then
		local off = (part:GetAttribute("Offset") :: Vector3?) or Vector3.zero
		part.CFrame = at * cf(if size then off * size else off)
	end
end
function Roof.build(self: any)
	if self.folder then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "LooseRoof"
	self.folder = folder
	local rim = Blimp.HATCH.opening()
	self.rim = put(self, rim, "HatchFrame")
	self.sky = put(self, sky(), "HatchSky", 180)
	self.lid = put(self, Blimp.HATCH.lid(), "HatchLid")
	self.cover = put(self, cover(), "HatchCover")
	self.pool = put(self, pool(), "Wet", 180)
	place(self.pool, cf(AT_DOOR))
	self.belts = {}
	for i = 1, 3 do
		self.belts[i] = Carve.part(folder, v3(0.1, 0.42, 1), CFrame.identity, DARK)
	end
	self.ladder = put(self, Blimp.HATCH.steps(), "HatchLadder")
	self.collar = put(self, collar(), "HatchCollar")
	self.strap = put(self, strap(), "Strap")
	self.full = self.ladder and self.ladder.Size
	self.things, self.leans = {}, {}
	for what, build in BUILD do
		local b = Mesh.new()
		build(b)
		b:shade({ low = 0.8, high = 1.05, under = 0.25 })
		local thing = put(self, b, "Loose")
		self.things[what] = thing
		if thing then
			thing.CastShadow = true
			local second = thing:Clone() -- the one that leans over the hole
			second.CastShadow = false
			second.Size = thing.Size * LEANS
			second.Parent = folder
			self.leans[what] = second
		end
	end
	local hole = cf(0, CEILING - 0.06, HATCH_Z)
	place(self.rim, hole)
	place(self.sky, hole * cf(0, -0.12, 0))
	place(self.collar, cf(0, SKIN:roof(0) + 0.1, HATCH_Z))
	folder.Parent = self.o.kit.parent
	self.built = true
	Roof.draw(self)
end

local function hide(part: BasePart?, away: boolean)
	if part then
		part.Transparency = if away then 1 else 0
	end
end
-- where it is after so many seconds: it hops with every knock
local function hop(self: any): number
	return math.max(0, 1 - (self.t - self.knock) * 3.4) * (self.knock > 0 and 1 or 0)
end
function Roof.draw(self: any)
	if not self.built then -- the meshes are made one by one: the folder is there before its parts are
		return
	end
	local x, t = self.x, self.t
	local loose = x ~= nil and x.step == "loose"
	local h = if loose then hop(self) else 0
	for _, belt in self.belts do
		hide(belt, not loose)
	end
	hide(self.pool, not (x and x.step == "back"))
	for what, thing in self.things do
		local here = x ~= nil and x.what == what
		hide(thing, not here)
		hide(self.leans[what], not (here and loose))
		if not here then
			continue
		end
		thing.Color = if x.step == "back" then WET else Color3.new(1, 1, 1)
		if loose then
			local k = 1 - clamp(x.left / Tune.ROOF.TIME, 0, 1)
			local side = x.side * (REST + (EDGE - REST) * k)
			local lean = math.atan2(SKIN:roof(math.abs(side) - 0.4) - SKIN:roof(math.abs(side) + 0.4), 0.8)
			local turn = if what == "ladder" then 0.12 * x.side + k * 0.2 else 0.4 * x.side + k * 0.5
			place(
				thing,
				cf(side, SKIN:roof(side) + h * 0.35, HATCH_Z - 4.6)
					* ang(0, 0, -x.side * (lean + h * 0.12) + 0.03 * sin(t * 2.3))
					* ang(0, turn, 0)
					* cf(0, -0.1, 0)
			)
			place(
				self.leans[what],
				cf(x.side * 0.72, CEILING - 0.62 + h * 0.14, HATCH_Z - 0.4)
					* ang(0.1 * sin(t * 1.9), 0.5 * x.side, x.side * (0.3 + 0.1 * h)),
				Vector3.one * LEANS
			)
			-- the strap runs over the edge of the roof
			local from = v3(side + x.side * 0.8, SKIN:roof(math.abs(side) + 0.8) + 0.12, HATCH_Z - 4.6)
			for i, belt in self.belts do
				local q = i / #self.belts
				local out = math.abs(side) + 0.8 + (9.15 - math.abs(side) - 0.8) * q
				local to = v3(
					x.side * out,
					SKIN:roof(math.min(out, 8.75)) + (if i == #self.belts then 0 else 0.12),
					HATCH_Z - 4.6 + (WINDOW_Z - HATCH_Z + 4.6) * q
				)
				belt.Size = v3(0.42, 0.1, (to - from).Magnitude + 0.1)
				belt.CFrame = CFrame.lookAt((from + to) / 2, to)
				from = to
			end
		elseif x.step == "fell" then
			-- over the edge and away behind the bus
			local q = self.fall
			if q then
				q.t += self.dt
				local s = q.t
				local from = x.side * EDGE
				place(
					thing,
					cf(from + x.side * 9 * s, SKIN:roof(EDGE) + 4 * s - 26 * s * s, HATCH_Z - 4.6 + 26 * s)
						* ang(s * 3, 0.9 * x.side, -x.side * s * 4)
				)
				if s > 1.1 then
					self.fall = nil
				end
			end
			hide(thing, self.fall == nil)
		else
			-- back, beside the door: a little crooked, with its back to everybody
			place(thing, cf(AT_DOOR) * ang(0, 2.5 + 0.03 * sin(t * 1.4), 0.05) * cf(0, 0.02, 0))
		end
	end
	local swings = self.strap
	hide(swings, not loose)
	if swings and loose then
		local w = SKIN:roof(8.75)
		place(
			swings,
			cf(x.side * 9.2, w, WINDOW_Z)
				* ang(0.34 + 0.3 * sin(t * 3.1) + 0.2 * h, 0, x.side * (0.07 + 0.12 * math.abs(sin(t * 2.2)) + h * 0.2))
		)
	end
	-- the hatch: open as long as there is something to do
	local wide = self.open * self.open * (3 - 2 * self.open)
	-- seen from inside it is shut or gone
	place(self.lid, cf(0, CEILING - 0.2 + math.min(self.open * 4, 1) * 0.6, HATCH_Z - 1.12))
	place(self.cover, cf(0, SKIN:roof(0) + 0.42, HATCH_Z - 1.35) * ang(-wide * 1.9, 0, 0))
	local ladder = self.ladder
	if ladder then
		local down = clamp((self.open - 0.35) / 0.65, 0, 1)
		local size = v3(1, math.max(down, 0.02), 1)
		hide(ladder, down < 0.02)
		ladder.Size = self.full * size
		place(ladder, cf(0, CEILING - 0.25, HATCH_Z + 1.02) * ang(0, 0, 0.02 * sin(t * 0.9)), size)
	end
end

function Roof.set(self: any, state: any, plan: any)
	local can = plan and plan.trip >= Tune.ROOF.FROM and not SkyWay.visits(plan.trip)
	self.x = state.roof and table.clone(state.roof) or nil
	self.fall, self.knock, self.open = nil, 0, if self.x and self.x.step == "loose" then 1 else 0
	if can or self.x then
		task.defer(Roof.build, self)
	end
	if self.folder then
		self.folder.Parent = if can or self.x then self.o.kit.parent else nil
		Roof.draw(self)
	end
end
function Roof.hear(self: any, d: any)
	local kit = self.o.kit
	local over: Vector3 = BusPlan.HATCH + v3((d.side or 1) * 4, 5, -4)
	if d.step == "loose" then
		Roof.build(self)
		self.folder.Parent = kit.parent
		self.x = { step = "loose", what = d.what, side = d.side, left = d.left }
		self.knock, self.knockAt = 0, self.t
	elseif d.step == "tied" then
		self.x = nil
		kit.sound("rope", BusPlan.HATCH)
	elseif d.step == "fell" and self.x then
		self.x.step, self.fall = "fell", { t = 0 }
		kit.sound("mischief_bags", over)
	elseif d.step == "back" and self.folder then
		self.x = { step = "back", what = d.what, side = d.side }
		kit.sound("take_wet", AT_DOOR)
		self.dripAt = self.t
	end
end
function Roof.road(self: any)
	if self.x and self.x.step == "back" then
		self.x = nil
	end
end
function Roof.step(self: any, dt: number)
	if not self.built or not self.folder.Parent then
		return
	end
	self.t += dt
	self.dt = dt
	local x = self.x
	local loose = x ~= nil and x.step == "loose"
	local was = self.open
	self.open = clamp(self.open + (if loose then dt * 1.8 else -dt * 1.4), 0, 1)
	if was == 0 and loose or was == 1 and not loose then
		self.o.kit.sound("door_creak", BusPlan.HATCH + v3(0, 5, 0), 0.6)
	end
	if loose then
		local busy = self.o.state and self.o.state()
		if busy and busy.phase == "road" then
			x.left = math.max(0, x.left - dt)
		end
		if self.t > self.knockAt then
			-- twice, then a while nothing, more often towards the end
			self.twice = not self.twice
			self.knock = self.t
			self.knockAt = self.t + (if self.twice then 0.34 else 1.6 + 2.4 * clamp(x.left / Tune.ROOF.TIME, 0, 1))
			self.o.kit.sound("gate_knock", v3(x.side * REST, 13, HATCH_Z - 4.6), 0.9)
		end
	elseif x and x.step == "back" and self.t > (self.dripAt or 0) then
		self.dripAt = self.t + 0.5
		Fx.fling(self.o.kit.parent, {
			n = 1,
			at = AT_DOOR + v3(0, TOP[x.what] * 0.6, 0),
			spread = v3(2.6, 0, 1.8),
			speed = { 0, 0.4 },
			size = { 0.1, 0.18 },
			color = { c(190, 216, 232) },
			life = { 0.4, 0.6 },
			fall = 20,
			shape = "drop",
			clear = 0.1,
		})
	elseif not x and was == 0 then
		return
	end
	Roof.draw(self)
end

return Roof
