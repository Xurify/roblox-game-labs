--!strict
--[[ Twist: what you see of a twist inside the bus (the rules: Shared/Sim/Twist). Ride tells it everything.
  Twist.new(kit) -> twist          nothing is built before a trip needs it
  twist:set(snapshot?)             what the server says about cake, bags, mirror and wind. nil: no twist on this trip
  twist:step(dt, figures, seated)  seated(id) -> true while this kid sits in its place
  Twist.cakeAt() -> Vector3        where a paw reaches for the cake ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Craft = require(script.Parent.Places.Kit.Craft)
local Mesh = require(script.Parent.Kit.Mesh)
local Goods = require(script.Parent.Folk.Goods)
local Surface = require(script.Parent.Kit.Surface)

local Twist = {}
Twist.__index = Twist
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB

local TOP = 2.75 -- the table top
-- radius, height, the cake, the icing
local LAYERS: { { r: number, h: number, body: Color3, icing: Color3 } } = {
	{ r = 1.2, h = 0.86, body = c(232, 150, 150), icing = c(255, 240, 220) },
	{ r = 0.88, h = 0.76, body = c(250, 226, 176), icing = c(236, 128, 128) },
	{ r = 0.58, h = 0.66, body = c(128, 190, 180), icing = c(255, 240, 220) },
}
local LEAN = 0.3 -- so far it goes before the upper layer slides off, in radians

local function layer(n: number): MeshPart?
	local r, h = LAYERS[n].r, LAYERS[n].h
	local body, icing = LAYERS[n].body, LAYERS[n].icing
	return Craft.piece("CakeLayer" .. n, "soft", function(b)
		b:lathe({ v2(0, 0), v2(r - 0.05, 0), v2(r, 0.05), v2(r, h - 0.08) }, 30, nil, body)
		-- the icing lies on top and runs down in drops, each a little longer or shorter
		b:lathe(
			{ v2(r + 0.03, h - 0.2), v2(r + 0.05, h - 0.06), v2(r - 0.04, h + 0.03), v2(0, h + 0.04) },
			30,
			nil,
			icing
		)
		local drops = math.floor(r * 11)
		for i = 1, drops do
			local a = i / drops * 2 * pi
			local long = 0.2 + 0.16 * math.abs(sin(i * 2.4 + n))
			b:blob(v3(0.24, long * 2, 0.12), 2, ang(0, -a, 0) * cf(0, h - 0.2, -r - 0.01), icing)
		end
		-- a string of small balls around the foot
		local balls = math.floor(r * 15)
		for i = 1, balls do
			local a = i / balls * 2 * pi
			b:blob(Vector3.one * 0.2, 1, cf(cos(a) * r, 0.08, sin(a) * r), icing)
		end
	end, nil, true)
end
local function candles(): MeshPart?
	return Craft.piece("CakeCandles", "soft", function(b)
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			local x, z = cos(a) * 0.26, sin(a) * 0.26
			b:tube({ v3(x, 0, z), v3(x, 0.5, z) }, 0.055, 8, if i == 1 then c(236, 128, 128) else c(255, 240, 220))
		end
	end, nil, true)
end
local function flames(): MeshPart?
	return Craft.piece("CakeFlames", "glow", function(b)
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			b:blob(v3(0.13, 0.26, 0.13), 2, cf(cos(a) * 0.26, 0.64, sin(a) * 0.26), c(255, 196, 96))
		end
	end, nil, true)
end
local function stand(): MeshPart?
	return Craft.piece("CakeTable", "wood", function(b)
		local wood, dark = c(178, 122, 78), c(140, 92, 60)
		b:lathe({
			v2(0, TOP - 0.24),
			v2(1.5, TOP - 0.24),
			v2(1.6, TOP - 0.16),
			v2(1.6, TOP - 0.06),
			v2(1.52, TOP),
			v2(0, TOP),
		}, 32, nil, wood)
		b:lathe({ v2(0.24, 0.3), v2(0.2, 1.2), v2(0.3, TOP - 0.3), v2(0.6, TOP - 0.22) }, 16, nil, dark)
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + pi / 4
			b:tube(
				{ v3(0, 0.62, 0), v3(cos(a) * 0.7, 0.42, sin(a) * 0.7), v3(cos(a) * 1.15, 0.1, sin(a) * 1.15) },
				0.13,
				8,
				dark
			)
		end
	end, nil, true)
end

function Twist.cakeAt(): Vector3
	return BusPlan.CAKE + v3(0, TOP + 0.9, 0)
end

export type Bag = { part: BasePart, off: CFrame, home: string }
function Twist.new(kit: any): any
	return setmetatable({
		kit = kit,
		now = nil :: any,
		cake = nil :: any,
		tilt = 0,
		bags = {} :: { [number]: Bag },
		homes = {} :: { [number]: string },
		air = nil :: any,
		blow = 0,
		side = 1,
		misty = false,
	}, Twist)
end

-- ---------------------------------------------------------------- the cake
local kept: any = { layers = {} }
local function bake(self: any)
	if self.cake or self.baking then
		return
	end
	self.baking = true
	task.spawn(function()
		-- a shape can fail when the memory for meshes is full: only what is missing is made again
		kept.stand = kept.stand or stand()
		for i = 1, 3 do
			kept.layers[i] = kept.layers[i] or layer(i)
		end
		kept.candles = kept.candles or candles()
		kept.flames = kept.flames or flames()
		if
			not (kept.stand and kept.layers[1] and kept.layers[2] and kept.layers[3] and kept.candles and kept.flames)
		then
			task.wait(2)
			self.baking = false
			return
		end
		self.baking = false
		if not (self.now and self.now.cake) or self.cake then
			return
		end
		local model = Instance.new("Model")
		model.Name = "Cake"
		local foot = cf(BusPlan.CAKE)
		local cake: any = { model = model, layers = {}, falls = {}, foot = foot }
		Mesh.place(kept.stand, foot, model)
		for i, t in kept.layers do
			cake.layers[i] = Mesh.place(t, foot, model)
		end
		cake.candles = Mesh.place(kept.candles, foot, model)
		cake.flames = Mesh.place(kept.flames, foot, model)
		model.Parent = self.kit.parent
		self.cake = cake
		self.left = self.now.cake.left
		for i = self.left + 1, 3 do
			cake.layers[i].Parent = nil
		end
	end)
end
local function off(p: BasePart): CFrame
	return cf((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
end
local function stepCake(self: any, dt: number)
	local cake, now = self.cake, self.now.cake
	if not cake then
		return
	end
	local want = if now.done then 0 else now.tilt * now.side
	self.tilt += (want - self.tilt) * (1 - math.exp(-dt * 5))
	-- it bends more the higher you look, with a small wobble that grows
	local lean = self.tilt * LEAN + sin(os.clock() * 5) * 0.02 * math.abs(self.tilt)
	local at = cake.foot * cf(0, TOP, 0)
	while self.left > now.left do
		local p = cake.layers[self.left]
		if p then
			table.insert(cake.falls, { p = p, at = cake.top or at, v = v3(-now.side * 5, 2.5, 0), t = 0 })
		end
		self.left -= 1
	end
	for i = 1, self.left do
		at *= ang(0, 0, -lean * (0.35 + i * 0.3))
		cake.top = at
		cake.layers[i].CFrame = at * off(cake.layers[i])
		at *= cf(0, LAYERS[i].h + 0.03, 0)
	end
	for _, p in { cake.candles, cake.flames } do
		p.Transparency = if self.left > 0 then 0 else 1
		p.CFrame = at * off(p)
	end
	for i = #cake.falls, 1, -1 do
		local f = cake.falls[i]
		f.t += dt
		f.v -= v3(0, 26 * dt, 0)
		f.at = (cf(f.v * dt) * f.at) * ang(0, 0, f.v.X * -0.5 * dt)
		f.p.CFrame = f.at * off(f.p)
		if f.at.Position.Y < 0.4 or f.t > 1.2 then
			f.p:Destroy()
			table.remove(cake.falls, i)
		end
	end
end

-- ---------------------------------------------------------------- the bags on the laps
local LAP = cf(0, 0.78, -1.02) * ang(-0.32, 0, 0)
local function bagsOff(self: any)
	for _, b in self.bags do
		b.part:Destroy()
	end
	self.bags = {}
end
local function stepBags(self: any, figures: any, seated: (number) -> boolean)
	local laps = self.now.laps or {}
	for id, b in self.bags do
		local owner = laps[tostring(id)]
		if not owner or self.homes[owner] ~= b.home or not figures[id] then
			b.part:Destroy()
			self.bags[id] = nil
		end
	end
	for key, owner in laps do
		local id = tonumber(key) :: number
		local home = self.homes[owner]
		local fig = figures[id]
		if not (fig and fig.seat and home) then
			continue
		end
		local b = self.bags[id]
		if not b then
			if self.sews then
				continue
			end
			self.sews = true
			task.spawn(function()
				local part, o = Goods.part("bag_" .. home)
				self.sews = false
				local still = self.now and self.now.laps and self.now.laps[key]
				if part and still and self.homes[still] == home and not self.bags[id] then
					part.Size *= 1.3
					self.bags[id] = { part = part, off = cf(o.Position * 1.3), home = home }
				elseif part then
					part:Destroy()
				end
			end)
			continue
		end
		local on = seated(id)
		if on then
			b.part.CFrame = BusPlan.SEATS[fig.seat].at * LAP * b.off
		end
		b.part.Parent = if on then self.kit.parent else nil
	end
end

-- ---------------------------------------------------------------- the wind: streaks and leaves cross the road in front
local function breeze(): any
	local model = Instance.new("Model")
	model.Name = "Gust"
	local list = {}
	for i = 1, 22 do
		local leaf = i > 12
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		Surface.put(p, "plain")
		p.Size = if leaf then v3(0.7, 0.05, 0.45) else v3(7 + i % 4 * 2, 0.07, 0.07)
		p.Color = if leaf then (if i % 2 == 0 then c(206, 118, 58) else c(190, 158, 70)) else c(236, 240, 244)
		p.Parent = model
		list[i] = {
			p = p,
			leaf = leaf,
			x = (i * 0.618) % 1,
			y = (i * 0.37) % 1,
			z = (i * 0.73) % 1,
			v = 1 + (i * 0.29) % 0.6,
		}
	end
	model.Parent = nil
	return { model = model, list = list }
end
local function stepWind(self: any, dt: number)
	local gust = self.now and self.now.gust
	if gust then
		self.side = gust.side
	end
	self.blow += ((if gust then 1 else 0) - self.blow) * (1 - math.exp(-dt * (if gust then 6 else 2.5)))
	if self.blow < 0.02 then
		if self.air and self.air.model.Parent then
			self.air.model.Parent = nil
		end
		return
	end
	self.air = self.air or breeze()
	self.air.model.Parent = self.kit.parent
	local t = os.clock()
	for i, q in self.air.list do
		q.x = (q.x + dt * q.v * (if q.leaf then 0.62 else 1.1)) % 1
		local x = (q.x * 2 - 1) * 46 * self.side
		local y = 1.5 + q.y * 14 + sin(t * 3 + i) * (if q.leaf then 1.2 else 0.25)
		local at = cf(x, y, -30 - q.z * 34)
		q.p.CFrame = if q.leaf then at * ang(t * 5 + i, t * 3 + i * 2, 0) else at * ang(0, 0, sin(t * 2 + i) * 0.05)
		q.p.Transparency = 1 - self.blow * (if q.leaf then 1 else 0.5)
	end
end

-- ----------------------------------------------------------------
function Twist.set(self: any, now: any?)
	local was = self.now
	self.now = now
	local cake = now and now.cake
	if cake then
		if self.cake and self.left < cake.left then
			-- a new trip, a new cake
			self.cake.model:Destroy()
			self.cake = nil
		end
		bake(self)
	elseif self.cake then
		self.cake.model:Destroy()
		self.cake, self.tilt = nil, 0
	end
	if not (now and now.laps) then
		bagsOff(self)
	end
	local misty = now ~= nil and now.mist == true
	if misty ~= self.misty then
		self.misty = misty
		local mirror = self.kit.bus and self.kit.bus.mirror
		if mirror and mirror.mist then
			mirror:mist(misty)
		end
	end
	if now and now.gust and not (was and was.gust) then
		self.kit.sound("body_creak")
	end
end
-- the number on every bag: whose kid, which house
function Twist.know(self: any, riders: { any })
	for _, r in riders do
		self.homes[r.rider.id] = r.rider.home
	end
end
function Twist.step(self: any, dt: number, figures: any, seated: (number) -> boolean)
	stepWind(self, dt)
	if not self.now then
		return
	end
	if self.now.cake then
		stepCake(self, dt)
	end
	if self.now.laps then
		stepBags(self, figures, seated)
	end
end

return Twist
