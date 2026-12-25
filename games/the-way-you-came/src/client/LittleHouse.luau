--!strict
-- The little house on a table in the entrance hall. It is this house, now: a little you stands in it, your dolls come in at
-- its front door. Look into it for a moment and the lid of the big one opens, and somebody looks in at you. It does what
-- you do.
--   local h = LittleHouse.new(parent, origin, plan, spot, front, built, me)      yields; the giant comes a little later
--   h:step(now, dt, line, began, pos, cam)     now = night time, line = your dolls, pos = you in the house, or nil outside
--   h.at (world), h.near (you stand at it), h.lid 0 shut to 1 open
--   h:lift()                                   the little crate goes up, and the lid opens to let a hand in
--   h.on = function(what)                      "lift", "lower"
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Lies = require(Shared.Sim.Lies)
local Behind = require(script.Parent.Behind)
local Dance = require(script.Parent.Dance)
local Dollhouse = require(script.Parent.Dollhouse)
local Figure = require(script.Parent.Figure)
local Crate = require(script.Parent.House.Crate)
local Make = require(script.Parent.House.Make)

local LittleHouse = {}
LittleHouse.__index = LittleHouse
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local rgb, Mat = Color3.fromRGB, Enum.Material
local part = Make.part

local TOP = 2.25 -- height of the table
local SMALL = 0.115 -- the people in it are twice as big as they should be, or you would not find yourself
local GIANT = 11
local LID = 11 -- everything of the entrance hall above this height is the lid
local LOOK = 0.9 -- seconds of looking until it opens
local CEILING = 0.6

type Piece = { part: BasePart, at: CFrame }
export type LittleHouse = typeof(setmetatable(
	{} :: {
		folder: Folder,
		origin: Vector3,
		plan: any,
		house: Dollhouse.Dollhouse,
		at: Vector3,
		near: boolean,
		looked: number,
		lid: number,
		open: boolean,
		pieces: { Piece },
		hinge: CFrame,
		me: Figure.Figure?,
		giant: Figure.Figure?,
		glow: SpotLight,
		dolls: { Figure.Figure },
		making: boolean,
		dances: { number },
		phase: number,
		last: Vector3?,
		go: number,
		gone: boolean,
		crate: Model?,
		lifted: number,
		on: (string) -> (),
	},
	LittleHouse
))

-- The ceiling and everything the front of the house has over it.
local function lidOf(front: Instance, room: Instance?, x0: number, x1: number, z0: number, z1: number): { Piece }
	local list: { Piece } = {}
	for _, from in { front, room } :: { any } do
		for _, d in from:GetDescendants() do
			if d:IsA("BasePart") then
				local p = d.Position
				if p.Y > LID - CEILING and p.X > x0 - 9 and p.X < x1 + 9 and p.Z > z0 - 3 and p.Z < z1 + 1 then
					table.insert(list, { part = d, at = d.CFrame })
				end
			end
		end
	end
	return list
end

function LittleHouse.new(
	parent: Instance,
	origin: Vector3,
	plan: any,
	spot: { x: number, z: number },
	front: Instance,
	room: Instance?,
	owner: number,
	stands: any?
): LittleHouse
	local folder = Instance.new("Folder")
	folder.Name = "LittleHouse"
	local wood = rgb(98, 62, 44)
	local at = origin + v3(spot.x, 0, spot.z)
	local wide = Lies.Half * 2
	part(folder, v3(wide, 0.3, wide), cf(at + v3(0, TOP - 0.15, 0)), wood, Mat.Wood)
	part(folder, v3(wide - 0.7, 0.5, wide - 0.7), cf(at + v3(0, TOP - 0.5, 0)), wood:Lerp(Color3.new(), 0.25), Mat.Wood)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			local half = Lies.Half - 0.55
			part(folder, v3(0.42, TOP, 0.42), cf(at + v3(sx * half, TOP / 2, sz * half)), wood, Mat.Wood)
		end
	end
	-- high enough that nobody climbs on it
	local block = part(folder, v3(wide, 9, wide), cf(at + v3(0, 4.5, 0)), wood, nil, true)
	block.Transparency = 1
	block.CanQuery = false
	block.CastShadow = false
	local house = Dollhouse.new(plan, cf(at + v3(0, TOP, 0)), wide - 0.9, folder)
	for id, b in house.lights do
		b.Material = Mat.Neon
		b.Color = rgb(255, 206, 132)
		if id % 3 == 1 then
			local l = Instance.new("PointLight")
			l.Range = 2.4
			l.Brightness = 0.8
			l.Color = rgb(255, 196, 120)
			l.Parent = b
		end
	end
	-- and in there, on its table, stands an even smaller one
	local tiny = house.place(spot.x, spot.z)
	local s = house.scale * wide
	part(folder, v3(s, 0.12, s), cf(tiny + v3(0, 0.06, 0)), wood, Mat.Wood)
	part(folder, v3(s * 0.8, 0.09, s * 0.8), cf(tiny + v3(0, 0.16, 0)), rgb(255, 214, 150), Mat.Neon)
	-- the crate that is in the way, bigger than it should be: it is the first thing you do in this game
	local crate: Model? = nil
	if stands then
		local c = house.place(stands.x, stands.z)
		crate = Crate.box(
			folder,
			cf(c + v3(0, 0.05, 0)) * CFrame.lookAt(Vector3.zero, v3(stands.nx, 0, stands.nz)).Rotation,
			Crate.size * 0.09
		)
	end
	-- one lamp over it, so that you see it from the door
	local bulb = part(folder, Vector3.one * 0.5, cf(at + v3(0, 9.6, 0)), rgb(255, 214, 150), Mat.Neon)
	bulb.Shape = Enum.PartType.Ball
	bulb.CastShadow = false
	part(folder, v3(0.08, 1.4, 0.08), cf(at + v3(0, 10.4, 0)), rgb(56, 52, 74), Mat.Metal)
	local lamp = Instance.new("SpotLight")
	lamp.Face = Enum.NormalId.Bottom
	lamp.Angle = 70
	lamp.Range = 16
	lamp.Brightness = 2
	lamp.Color = rgb(255, 220, 160)
	lamp.Parent = bulb
	-- what falls on whoever looks in comes from down here
	local under = part(folder, Vector3.one * 0.2, cf(origin + v3(plan.start.x, 12, 1)), wood)
	under.Transparency = 1
	under.CanQuery = false
	local glow = Instance.new("SpotLight")
	glow.Face = Enum.NormalId.Front
	glow.Angle = 100
	glow.Range = 60
	glow.Brightness = 0
	glow.Color = rgb(255, 196, 130)
	glow.Parent = under
	under.CFrame = CFrame.lookAt(under.Position, origin + v3(plan.start.x, 36, -13))
	folder.Parent = parent
	local r = plan.rooms[1]
	local x0, x1 = origin.X + r.x * 10, origin.X + (r.x + r.w) * 10
	local z0, z1 = origin.Z + r.z * 10, origin.Z + (r.z + r.d) * 10
	local self: LittleHouse = setmetatable({
		folder = folder,
		origin = origin,
		plan = plan,
		house = house,
		at = at + v3(0, TOP + 0.4, 0),
		near = false,
		looked = 0,
		lid = 0,
		open = false,
		pieces = lidOf(front, room, x0, x1, z0, z1),
		-- the whole lid turns up round the far edge of the hall, like the front of a dolls' house
		hinge = cf((x0 + x1) / 2, origin.Y + LID, z1),
		me = nil :: Figure.Figure?,
		giant = nil :: Figure.Figure?,
		glow = glow,
		dolls = {},
		making = false,
		dances = {},
		phase = 0,
		last = nil :: Vector3?,
		go = 0,
		gone = false,
		crate = crate,
		lifted = -1,
		on = function() end,
	}, LittleHouse) :: any
	task.spawn(function()
		local me = Figure.new(folder, owner, false, SMALL)
		local giant = Figure.new(folder, owner, false, GIANT)
		if self.gone then
			return -- the night ended while they were made
		end
		self.me, self.giant = me, giant
		if giant then
			for _, d in giant.model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CastShadow = false
				end
			end
		end
	end)
	return self
end

-- Wooden ones for your dolls, copied from the first of them.
local function carve(self: LittleHouse, line: Behind.Line)
	local mould = line.mould
	if self.making or not mould or #self.dolls >= 4 then
		return
	end
	self.making = true
	task.spawn(function()
		for i = #self.dolls + 1, 4 do
			if self.gone then
				return
			end
			local f = Figure.new(self.folder, line.owner, true, SMALL, mould:Clone())
			if f then
				self.dolls[i] = f
			end
			task.wait()
		end
	end)
end

function LittleHouse.lift(self: LittleHouse)
	if self.crate and self.lifted < 0 then
		self.lifted = 0
	end
end

function LittleHouse.step(
	self: LittleHouse,
	now: number,
	dt: number,
	line: Behind.Line?,
	began: number?,
	pos: Vector3?,
	cam: CFrame
)
	local place = self.house.place
	local rel = now - (began or now)
	local dancing = Dance.at(self.dances, rel)
	-- you
	local look = cam.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	if pos then
		local was = self.last or pos
		local moved = ((pos - was) * v3(1, 0, 1)).Magnitude
		self.last = pos
		if moved < 6 then
			self.phase += moved / 3.4 * math.pi
			self.go += (math.clamp(moved / math.max(dt, 1e-3) / 8, 0, 1) - self.go) * math.min(1, dt * 10)
		end
	end
	local me = self.me
	if me then
		if pos then
			me:walk(cf(place(pos.X, math.max(pos.Z, -4))) * ang(0, yaw, 0), self.phase, self.go, rel, dancing)
		else
			me:hide()
		end
	end
	-- your dolls
	local n = 0
	if line then
		carve(self, line)
		for _, d in line.dolls do
			local f = self.dolls[n + 1]
			if d.here and f then
				n += 1
				local own = rel - d.walker.delay
				f:walk(
					cf(place(d.pos.X, math.max(d.pos.Z, -4))) * ang(0, d.yaw, 0),
					d.walker.phase,
					math.clamp(d.speed / 7, 0, 1),
					own,
					Dance.at(self.dances, own)
				)
			end
		end
	end
	for i = n + 1, #self.dolls do
		self.dolls[i]:hide()
	end
	local crate = self.crate
	if self.lifted >= 0 and self.lifted < 6 then
		self.lifted += dt
		if crate and self.lifted > 0.15 then
			crate:PivotTo(crate:GetPivot() + v3(0, dt * (0.6 + self.lifted * 2.4), 0))
			if self.lifted > 1.5 then
				crate:Destroy()
				self.crate = nil
			end
		end
	end
	-- looking in
	local far = if pos then ((self.origin + pos - self.at) * v3(1, 0, 1)).Magnitude else 99
	self.near = far < 8.5
	if self.near and look:Dot((self.at - cam.Position).Unit) > 0.8 then
		self.looked += dt
	elseif not self.near then
		self.looked = 0
	end
	local want = self.giant ~= nil
		and ((self.lifted >= 0 and self.lifted < 4.2) or self.looked > LOOK or (self.open and far < 13))
	if want ~= self.open then
		self.open = want
		self.on(if want then "lift" else "lower")
	end
	local lid = math.clamp(self.lid + (if self.open then dt / 1.5 else -dt / 0.8), 0, 1)
	if lid ~= self.lid then
		self.lid = lid
		local k = lid * lid * (3 - 2 * lid)
		local parts: { BasePart }, at: { CFrame } = {}, {}
		local turn = self.hinge * ang(1.75 * k, 0, 0) * self.hinge:Inverse()
		for i, p in self.pieces do
			parts[i], at[i] = p.part, turn * p.at
		end
		workspace:BulkMoveTo(parts, at, Enum.BulkMoveMode.FireCFrameChanged)
		self.glow.Brightness = 2.8 * k
	end
	local giant = self.giant
	if giant then
		if lid > 0 and pos then
			-- it stands in the garden and bends over the house as you bend over the table
			local rise = (1 - lid) * -30
			local x = self.plan.start.x + math.clamp((pos.X - self.plan.start.x) * 1.2, -14, 14)
			local lean = math.clamp((pos.Z - 8) * 0.9, -6, 5)
			local pitch = math.asin(math.clamp(look.Y, -1, 1))
			giant:loom(
				cf(self.origin + v3(x, -7 + rise, -49 + lean)) * ang(0, math.pi, 0) * ang(-0.7, 0, 0),
				-0.42 + math.clamp(pitch, -0.8, 0.8) * 0.25,
				math.clamp(yaw % (2 * math.pi) - math.pi, -0.7, 0.7),
				rel,
				dancing
			)
		else
			giant:hide()
		end
	end
end

function LittleHouse.destroy(self: LittleHouse)
	self.gone = true
	self.folder:Destroy()
end

return LittleHouse
