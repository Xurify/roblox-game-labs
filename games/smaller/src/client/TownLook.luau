--!strict
-- The tiny town behind the wall, as big as what was brought to it.
--   local t = TownLook.new(parent)
--   t:show(town, except?)        everything that stands there. except = this one still comes (see bring)
--   t:bring(what, from)          the thing goes from your hands to its place, and a new house opens
--   TownLook.place(what, k)      where it stands
--   t:welcome(on)                they come running to the gate
--   t:step(dt, me)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Look = require(script.Parent.Look)
local Figure = require(script.Parent.Figure)
local Things = require(script.Parent.Things)
local Town = require(ReplicatedStorage:WaitForChild("Shared", 10).Sim.Town)

local TownLook = {}
TownLook.__index = TownLook
local rgb, v3, cf, ang = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local WINDOW = rgb(255, 210, 120)

local TALL = {
	clock = 17,
	globe = 15,
	lamp = 13,
	cake = 8,
	music = 10,
	teacup = 7,
	candle = 11,
	boat = 11,
	plant = 12,
	drum = 8,
} :: { [string]: number }
-- where houses stand, in the order in which they are built: x, z, which way they look, kind
local PLOTS = {
	{ 556, 133, -math.pi / 2, "match" },
	{ 556, 168, -math.pi / 2, "thimble" },
	{ 537, 190, math.pi, "book" },
	{ 537, 110, 0, "thimble" },
	{ 502, 114, 0, "book" },
	{ 502, 187, math.pi, "match" },
	{ 574, 178, -2.2, "book" },
	{ 580, 140, -math.pi / 2, "book" },
	{ 486, 126, 0.6, "thimble" },
	{ 486, 178, 2.4, "thimble" },
	{ 558, 108, -0.5, "match" },
	{ 556, 194, -2.6, "match" },
	{ 582, 160, -math.pi / 2, "thimble" },
	{ 486, 196, 2.4, "book" },
}

type Folk = { f: Figure.Figure, home: Vector3, at: Vector3, yaw: number, h: number, hop: number, k: number }
export type TownLook = typeof(setmetatable(
	{} :: {
		folder: Folder,
		live: Folder,
		folk: { Folk },
		come: boolean,
		around: Vector3?, -- what they run to
		wide: number, -- and how close they stand
		flying: { model: Model, from: CFrame, to: CFrame, s0: number, s1: number, t: number, done: (() -> ())? }?,
		pops: { { model: Model, t: number } },
		clock: number,
		houses: number,
	},
	TownLook
))

local function house(parent: Instance, plot: { any }, i: number): Model
	local m = Look.model(parent, "Home")
	local at = cf(plot[1], 0, plot[2]) * ang(0, plot[3], 0) -- the door looks to +z
	local function p(shape: string, size: Vector3, c: CFrame, col: Color3, mat: Enum.Material?): Part
		return Look.part(m, shape, size, at * c, col, mat or M.SmoothPlastic)
	end
	local kind = plot[4]
	local lit: Part
	if kind == "match" then
		p("box", v3(11, 6, 8), cf(0, 3, 0), rgb(226, 190, 120), M.Cardboard)
		p("box", v3(11.2, 5, 0.2), cf(0, 3, -4.05), rgb(120, 60, 50), M.Sand)
		p(
			"box",
			v3(10, 3.4, 7.4),
			cf(1.8, 8, 0) * ang(0, 0, 0.04),
			Color3.fromHSV((i * 0.19) % 1, 0.45, 0.8),
			M.Cardboard
		)
		p("box", v3(2.2, 3.4, 0.4), cf(-2.6, 1.7, 4), rgb(110, 62, 46), M.Wood)
		lit = p("box", v3(2, 2, 0.3), cf(2, 3.4, 4), WINDOW, M.Neon)
		p("box", v3(1.6, 1.4, 0.3), cf(3, 8, 3.7), WINDOW, M.Neon)
	elseif kind == "book" then
		local c = Color3.fromHSV((i * 0.31 + 0.55) % 1, 0.5, 0.5)
		for _, s in { -1, 1 } do
			p("box", v3(0.9, 13, 10), cf(s * 3.6, 5.2, 0) * ang(0, 0, s * 0.62), c, M.Leather)
			p("box", v3(0.9, 12, 9.4), cf(s * 3, 4.9, 0) * ang(0, 0, s * 0.62), rgb(244, 234, 210), M.SmoothPlastic)
		end
		p("box", v3(8, 5, 8), cf(0, 2.5, 0), rgb(196, 170, 130), M.SmoothPlastic)
		p("box", v3(2, 3.2, 0.4), cf(-1.4, 1.6, 4.1), rgb(110, 62, 46), M.Wood)
		lit = p("ball", v3(2, 2, 0.5), cf(1.6, 3, 4.1), WINDOW, M.Neon)
	else
		p("tube", v3(8, 9, 8), cf(0, 4.5, 0), rgb(196, 200, 210), M.DiamondPlate)
		p("egg", v3(8, 5, 8), cf(0, 9, 0), rgb(206, 210, 220), M.Metal)
		p("tube", v3(8.6, 0.8, 8.6), cf(0, 0.4, 0), rgb(222, 180, 96), M.Metal)
		p("box", v3(2, 3.2, 0.6), cf(-0.8, 1.6, 3.9), rgb(110, 62, 46), M.Wood)
		lit = p("ball", v3(1.7, 1.7, 1.7), cf(1.6, 5.4, 3.3), WINDOW, M.Neon)
	end
	Look.light(lit, rgb(255, 190, 100), 1.2, 16)
	m.WorldPivot = at
	return m
end

function TownLook.new(parent: Instance): TownLook
	local folder = Instance.new("Folder")
	folder.Name = "Town"
	folder.Parent = parent
	local a = Town.Area
	local function add(shape: string, size: Vector3, at: CFrame, c: Color3, m: Enum.Material?, clear: number?): Part
		return Look.part(folder, shape, size, at, c, m, clear)
	end
	local ground = Look.box(folder, "townfloor", v3(a.x0, -4, a.z0), v3(a.x1, 0, a.z1))
	ground.Color, ground.Material = rgb(104, 86, 78), M.Cobblestone
	add("tube", v3(46, 0.12, 46), cf(520, 0.04, 150), rgb(150, 124, 100), M.Cobblestone)
	add("box", v3(28, 0.1, 9), cf(486, 0.05, 150), rgb(150, 124, 100), M.Cobblestone)
	for _, s in Town.solids() do
		Look.box(folder, s.kind, v3(s.x0, s.y0, s.z0), v3(s.x1, s.y1, s.z1))
	end
	Look.box(folder, "ceiling", v3(464, 40, 88), v3(600, 44, 212)).Color = rgb(58, 42, 56)
	-- one bulb of a string of lights is their sun
	local wire = rgb(46, 96, 62)
	for i = 0, 9 do
		add(
			"tube",
			v3(0.8, 14, 0.8),
			cf(478 + i * 13, 37 - math.sin(i * 0.9) * 1.4, 150) * ang(0, 0, math.pi / 2),
			wire
		)
	end
	add("tube", v3(3, 4, 3), cf(520, 33.6, 150), wire)
	local sun = add("egg", v3(7, 10, 7), cf(520, 27, 150), rgb(255, 214, 130), M.Neon, 0.05)
	Look.light(sun, rgb(255, 204, 130), 2.2, 110, true)
	for _, at in { v3(560, 24, 120), v3(560, 24, 180), v3(490, 20, 120), v3(490, 20, 180) } do
		Look.light(add("ball", v3(0.2, 0.2, 0.2), cf(at), WINDOW, nil, 1), rgb(255, 184, 120), 0.6, 80)
	end
	-- a gate of two pencils
	for _, z in { 145, 155 } do
		add("tube", v3(1.3, 10, 1.3), cf(480, 5, z), if z < 150 then rgb(232, 178, 66) else rgb(196, 74, 62), M.Wood)
		add("egg", v3(1.2, 2.4, 1.2), cf(480, 10.6, z), rgb(236, 206, 164), M.Wood)
	end
	add("box", v3(0.5, 2, 11.4), cf(480, 9, 150), rgb(244, 236, 214), M.SmoothPlastic)
	local live = Instance.new("Folder")
	live.Name = "Live"
	live.Parent = folder
	return setmetatable({
		folder = folder,
		live = live,
		folk = {},
		come = false,
		around = nil,
		wide = 5,
		flying = nil,
		pops = {},
		clock = 0,
		houses = 0,
	}, TownLook)
end

local function spot(what: string, k: number): CFrame
	local t = Town.Of[what]
	local a = k * 2.4 + t.x
	local off = if k <= 1 then v3() else v3(math.cos(a) * 9, 0, math.sin(a) * 9)
	return cf(v3(t.x, 0, t.z) + off) * ang(0, if t.z > 150 then 0 else math.pi, 0)
end
local function scaleOf(what: string, k: number): number
	return (TALL[what] or 9) / Things.tall[what] * (if k > 1 then 0.6 else 1)
end

-- where the k-th one of a thing stands
function TownLook.place(what: string, k: number): Vector3
	return spot(what, k).Position
end

function TownLook.show(self: TownLook, data: any, except: string?)
	self.live:ClearAllChildren()
	for _, p in self.folk do
		p.f:destroy()
	end
	table.clear(self.folk)
	table.clear(self.pops)
	self.flying, self.around, self.wide = nil, nil, 5
	local n = 0
	for what, count in data.things do
		for k = 1, math.min(count, 5) do
			if not (what == except and k == count) then
				local m = Things.make(what, self.live)
				Things.scale(m, scaleOf(what, k))
				m:PivotTo(spot(what, k))
				n += 1
			end
		end
	end
	-- every little bulb you ever picked up hangs here, up to 48
	local a = Town.Area
	for i = 1, math.min(48, data.bulbs or 0) do
		local k = (i * 7 - 1) % 48 -- spread over the whole string from the start
		local u = (k % 16) / 15
		local at = if k < 16
			then v3(a.x0 + 8 + u * (a.x1 - a.x0 - 16), 0, a.z0 + 1.4)
			elseif k < 32 then v3(a.x0 + 8 + u * (a.x1 - a.x0 - 16), 0, a.z1 - 1.4)
			else v3(a.x1 - 1.4, 0, a.z0 + 6 + u * (a.z1 - a.z0 - 12))
		local hue = ({ 0.12, 0.98, 0.55, 0.36 })[i % 4 + 1]
		Look.part(
			self.live,
			"egg",
			v3(1.1, 1.6, 1.1),
			cf(at + v3(0, 15 - 2.6 * math.sin(u * math.pi * 4) ^ 2, 0)),
			Color3.fromHSV(hue, 0.55, 1),
			M.Neon
		)
	end
	self.houses = math.min(#PLOTS, 3 + n)
	for i = 1, self.houses do
		house(self.live, PLOTS[i], i)
	end
	for i = 1, math.min(12, 3 + n) do
		local plot = PLOTS[(i - 1) % self.houses + 1]
		local home = v3(plot[1] :: number, 0, plot[2] :: number):Lerp(v3(520, 0, 150), 0.32)
			+ v3((i % 3) * 2, 0, (i % 2) * 3)
		table.insert(self.folk, {
			f = Figure.new(self.live, i + 1),
			home = home,
			at = home,
			yaw = i,
			h = 1.45 + (i * 0.37) % 0.5,
			hop = 0,
			k = i,
		})
	end
end

function TownLook.bring(self: TownLook, what: string, k: number, from: CFrame, s0: number, done: (() -> ())?)
	local m = Things.make(what, self.live)
	Things.scale(m, s0)
	self.flying = { model = m, from = from, to = spot(what, k), s0 = s0, s1 = scaleOf(what, k), t = 0, done = done }
	self.around, self.wide = spot(what, k).Position, 2.5 + Things.tall[what] * scaleOf(what, k) * 0.32
end

function TownLook.welcome(self: TownLook, on: boolean)
	self.come = on
end

function TownLook.step(self: TownLook, dt: number, me: Vector3?)
	self.clock += dt
	local fly = self.flying
	if fly then
		fly.t = math.min(1, fly.t + dt / 2.2)
		local u = fly.t
		local e = u * u * (3 - 2 * u)
		local at = fly.from.Position:Lerp(fly.to.Position, e) + v3(0, math.sin(u * math.pi) * 9, 0)
		Things.scale(fly.model, fly.s0 * (fly.s1 / fly.s0) ^ e)
		fly.model:PivotTo(cf(at) * ang(0, e * math.pi * 2, 0) * fly.to.Rotation)
		if u >= 1 then
			self.flying = nil
			if self.houses < #PLOTS then
				self.houses += 1
				local m = house(self.live, PLOTS[self.houses], self.houses)
				table.insert(self.pops, { model = m, t = 0 })
			end
			for _, p in self.folk do
				p.hop = 3.4
			end
			if fly.done then
				fly.done()
			end
		end
	end
	for i = #self.pops, 1, -1 do
		local p = self.pops[i]
		p.t += dt
		local u = math.min(1, p.t / 0.7)
		local s = 1 - (1 - u) ^ 3 * math.cos(u * 9)
		p.model:ScaleTo(math.max(0.05, s))
		if u >= 1 then
			p.model:ScaleTo(1)
			table.remove(self.pops, i)
		end
	end
	if not me or me.X < 380 then
		return
	end
	for _, p in self.folk do
		local goal = p.home
		local mid = self.around or v3(486, 0, me.Z)
		if self.come then
			-- a half circle around what came in, on the side of the gate; with empty hands around you
			local a = math.pi + ((p.k - 0.5) / math.max(1, #self.folk) - 0.5) * 3
			goal = v3(mid.X, 0, mid.Z) + v3(math.cos(a), 0, math.sin(a)) * (self.wide + (p.k % 3) * 1.4)
		else
			goal += v3(math.cos(self.clock * 0.13 + p.k * 2), 0, math.sin(self.clock * 0.17 + p.k)) * 4
		end
		local d = v3(goal.X - p.at.X, 0, goal.Z - p.at.Z)
		local v = 0
		if d.Magnitude > 0.6 then
			v = math.min(if self.come then 15 + p.k % 4 else 3, d.Magnitude * 4)
			p.at += d.Unit * v * dt
		end
		local face = if d.Magnitude > 0.9 then d elseif self.come then v3(mid.X - p.at.X, 0, mid.Z - p.at.Z) else nil
		if face and face.Magnitude > 0.1 then
			local want = math.atan2(-face.X, -face.Z)
			p.yaw += ((want - p.yaw + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-9 * dt))
		end
		p.hop = math.max(0, p.hop - dt)
		local y = if p.hop > 0 then math.abs(math.sin(self.clock * 7 + p.k)) * 0.9 else 0
		p.f:pose(cf(p.at + v3(0, y, 0)) * ang(0, p.yaw, 0), p.h, dt, {
			speed = v / p.h,
			air = y > 0.2,
			wave = self.come and v < 1 and (p.k + math.floor(self.clock)) % 3 == 0,
		})
	end
end

return TownLook
