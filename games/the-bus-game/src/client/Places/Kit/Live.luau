--!strict
--[[ Live: what moves in a place and what it answers to the glue. A spot hangs its moving things in here:
  l:hang(piece, at, { amp, speed, phase, axis })   swings around its origin
  l:light(at, range, power, shadows?)   l:smoke(at, k)   l:door(at)   l:figure(kind, look, o)   l.steps: { (l, dt) -> () }
All places are in the frame of the house (Kit/House), see FRAME. ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent.Parent
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Town = require(ReplicatedStorage.Shared.Town)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local Mesh = require(Client.Kit.Mesh)
local Craft = require(script.Parent.Craft)
local House = require(script.Parent.House)
local Surface = require(script.Parent.Parent.Parent.Kit.Surface)

local Live = {}
Live.__index = Live
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, exp = math.sin, math.exp

-- the middle of the front door; x to the right as you look at the house, z towards the bus
Live.WAVES = 0.45 -- at so many homes one of the parents waves
Live.FRAME = CFrame.fromMatrix(BusPlan.FRONT_DOOR.Position, v3(0, 0, 1), v3(0, 1, 0), v3(-1, 0, 0))
local WARM = House.WARM

type Swing = { part: BasePart, at: CFrame, off: CFrame, amp: number, speed: number, phase: number, axis: Vector3 }
export type Live = typeof(setmetatable(
	{} :: {
		kit: TripTypes.Kit,
		model: Model,
		stop: TripTypes.Stop,
		plan: TripTypes.Plan?,
		home: Town.Home?,
		id: string,
		pieces: { [string]: MeshPart },
		t: number,
		here: boolean,
		swings: { Swing },
		wind: number,
		door: { part: MeshPart, at: CFrame, k: number, v: number, to: number, off: CFrame, lights: { { any } } }?,
		figures: { any },
		family: any,
		father: any,
		waved: any, -- the parent who waves at this stop
		parents: { any },
		small: any,
		inside: Vector3,
		steps: { (any, number) -> () },
		onGreet: ((any, { string }) -> ())?,
		confused: boolean,
		look: number,
		lamps: { { any } }, -- real lights: { light, full power }
		shines: { MeshPart }, -- everything that glows by itself
		dusk: number, -- 0 golden evening, 1 storm or night
		seen: number,
		window: { part: Part, light: PointLight, k: number, on: boolean }?, -- lights up when the bus has gone
		waved_: boolean, -- somebody was brought home here
		was: Vector3, -- where the model stood when the figures were moved last
	},
	Live
))

function Live.new(
	kit: TripTypes.Kit,
	model: Model,
	stop: TripTypes.Stop,
	plan: TripTypes.Plan?,
	home: Town.Home?,
	id: string
): Live
	return setmetatable({
		kit = kit,
		model = model,
		stop = stop,
		plan = plan,
		home = home,
		id = id,
		pieces = {},
		t = 0,
		here = false,
		swings = {},
		wind = 1,
		door = nil,
		figures = {},
		was = model:GetPivot().Position,
		family = nil,
		father = nil,
		parents = {},
		small = nil,
		inside = (Live.FRAME * cf(0, 0, -6)).Position,
		steps = {},
		window = nil,
		waved_ = false,
		onGreet = nil,
		confused = false,
		look = 0,
		lamps = {},
		shines = {},
		dusk = -1,
		seen = 0,
	}, Live) :: any
end

-- where a place of the frame is now, also while the road rolls it
function Live.at(self: Live, at: CFrame): CFrame
	return self.model:GetPivot() * Live.FRAME * at
end

function Live.set(self: Live, name: string, at: CFrame): MeshPart?
	local t = self.pieces[name]
	return if t then Mesh.place(t, self:at(at), self.model) else nil
end

export type Hang = { amp: number?, speed: number?, phase: number?, axis: Vector3? }
function Live.hang(self: Live, name: string, at: CFrame, o: Hang?): MeshPart?
	local p = self:set(name, at)
	if p then
		local q: Hang = o or {}
		table.insert(self.swings, {
			part = p,
			at = at,
			off = cf(p:GetAttribute("Offset") :: Vector3),
			amp = q.amp or 0.06,
			speed = q.speed or 1.3,
			phase = q.phase or #self.swings * 1.7,
			axis = q.axis or v3(1, 0, 0.6).Unit,
		})
	end
	return p
end

local function dot(self: Live, at: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Spot"
	p.Size = Vector3.one * 0.2
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = self:at(cf(at))
	p.Parent = self.model
	return p
end
function Live.light(self: Live, at: Vector3, range: number, power: number, shadows: boolean?, col: Color3?): PointLight
	local l = Instance.new("PointLight")
	power, l.Color = Surface.lamp(power, col or WARM)
	l.Range = range
	l.Brightness = power
	l.Shadows = shadows == true
	l.Parent = dot(self, at)
	table.insert(self.lamps, { l, power })
	return l
end

--[[ How dark is it? In the golden evening windows and lamps are only a promise; when the storm has eaten the light, they are
all there is. Looks at the light that the road has made, so nobody has to tell the place. ]]
function Live.adapt(self: Live)
	local to = 1 - math.clamp((Lighting.Brightness - 0.7) / 1.7, 0, 1)
	if math.abs(to - self.dusk) < 0.01 then
		return
	end
	self.dusk = to
	for _, l in self.lamps do
		l[1].Brightness = l[2] * (0.2 + 1.7 * to)
	end
	local col = Color3.new(0.7, 0.62, 0.52):Lerp(Color3.new(0.86, 0.63, 0.43), to)
	for _, p in self.shines do
		p.Color = col
	end
end
function Live.gather(self: Live)
	for _, p in self.model:GetDescendants() do
		if p:IsA("MeshPart") and p:GetAttribute("Glow") then
			table.insert(self.shines, p)
		end
	end
	self:adapt()
end
function Live.smoke(self: Live, at: Vector3, k: number?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	local q = k or 1
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 232, 206), Color3.fromRGB(206, 190, 206))
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7 * q),
		NumberSequenceKeypoint.new(0.4, 2.6 * q),
		NumberSequenceKeypoint.new(1, 5.4 * q),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(4, 6)
	e.Rate = 2.6
	e.Speed = NumberRange.new(2.2, 3.2)
	e.SpreadAngle = Vector2.new(9, 9)
	e.Acceleration = v3(0.5, 0.25, 0.9)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-14, 14)
	e.LightEmission, e.LightInfluence = 0.1, 0.8
	e.Parent = dot(self, at)
	return e
end

-- the front door: hinge at `at`, the leaf goes along +x and opens into the house
function Live.leaf(self: Live, at: CFrame, light: { Vector3 }?)
	local p = self:set("Door", at)
	if p then
		local lights = {}
		for i, q in light or { v3(0, 6, -2.4) } do
			local lamp = self:light(q, if i == 1 then 24 else 12, 0, i == 1)
			table.remove(self.lamps) -- the door decides how bright this one is
			table.insert(lights, { lamp, if i == 1 then 2.4 else 1 })
		end
		self.door =
			{ part = p, at = at, k = 0, v = 0, to = 0, off = cf(p:GetAttribute("Offset") :: Vector3), lights = lights }
	end
end

function Live.stand(self: Live, f: any, at: CFrame)
	local w = self:at(at)
	-- a figure looks along -Z of what it gets, our frame looks along +Z
	w *= ang(0, math.pi, 0)
	local put: any = if f.place then f.place else f.sit
	put(f, w, true)
end
function Live.figure(self: Live, kind: string, look: number, o: { [string]: any }?): any?
	local ok, f = pcall(function()
		return self.kit.folk.new(self.model, kind, look, o) :: any
	end)
	if ok and f then
		table.insert(self.figures, f)
		return f
	end
	return nil
end
-- who opens: a grown-up, and somebody small who also wants to see the bus
-- They are what their kids are (Town.family). In Lantern House many families live together, so every species getting off
-- gets a grown-up of its own kind at the door (no hedgehog kid coming home to only moles or foxes).
function Live.people(self: Live)
	local kinds = Town.familyAt(self.id, self.plan, self.stop)
	self.parents = {}
	if self.id == "lantern" then
		for i, kind in kinds do
			local who = self:figure(kind, 1 + (i - 1) * 19, { grown = true, home = self.id })
			if who then
				table.insert(self.parents, who)
			end
		end
		if #self.parents == 1 then
			local other = self:figure(kinds[1], 40, { grown = true, home = self.id })
			if other then
				table.insert(self.parents, other)
			end
		end
		self.family = self.parents[1]
		self.father = self.parents[2]
	else
		local kind = kinds[2] or kinds[1]
		self.family = self:figure(kind, 1, { grown = true, home = self.id })
		self.father = self:figure(kinds[1], 40, { grown = true, home = self.id })
		if self.family then
			table.insert(self.parents, self.family)
		end
		if self.father then
			table.insert(self.parents, self.father)
		end
	end
	local own = Town.little(self.id, self.plan, self.stop.seed)
	-- (nobody, when they all ride or are gone)
	if own ~= false then
		self.small = if own
			then self:figure(own.kind, own.look, { home = self.id, bowl = Town.airy(own) })
			else self:figure(kinds[1], self.stop.seed + 11, { home = self.id })
		local bowl: any = if own and self.small then self.small.bowl else nil
		if bowl ~= nil then
			(bowl :: any)(self.small, true, nil, true)
		end
	end
	self:hide()
end
function Live.hide(self: Live)
	for i, who in self.parents do
		self:stand(who, cf(-1.6 + (i - 1) * 1.4, 0, -5.4 - (i % 2) * 0.4))
	end
	if self.small then
		self:stand(self.small, cf(1.8, 0, -6))
	end
end

-- a jetty at the height of the window or the roof hatch, when the town is under water
function Live.ledge(self: Live, sink: number)
	if sink == 0 or self.stop.kind ~= "home" then
		return
	end
	local h = -sink
	local p = Craft.piece("Ledge", "boards", function(b)
		local c = Color3.fromRGB
		for i = 0, 10 do
			b:box(
				v3(7.2 + House.hash(i, 1) * 0.6, 0.3, 1.36),
				0.05,
				cf((House.hash(i, 2) - 0.5) * 0.3, -0.15, 0.9 + i * 1.42),
				Craft.vary(c(186, 138, 96), 0.84 + House.hash(i, 3) * 0.3)
			)
		end
		for _, e in { -3.4, 3.4 } do
			for z = 1, 15.5, 4.8 do
				b:box(v3(0.55, 9, 0.55), 0.1, cf(e, -2.4, z), c(132, 92, 68))
				b:box(v3(0.7, 0.2, 0.7), 0.05, cf(e, 2.1, z), c(236, 214, 180))
			end
			b:tube(
				Mesh.curve({ v3(e, 1.7, 1), v3(e, 1.35, 3.4), v3(e, 1.7, 5.8), v3(e, 1.35, 8.2), v3(e, 1.7, 10.6) }, 4),
				0.12,
				6,
				c(226, 200, 150)
			)
		end
	end)
	if p then
		p.CFrame = self:at(cf(0, h, 0) * cf(p:GetAttribute("Offset") :: Vector3))
		p.Parent = self.model
	end
end

-- One window of the house is still dark. When the bus drives off, the light behind it goes on: the kid is in its room.
-- A pane in front of the glass, behind nothing: the bars of the window stand out of it
function Live.evening(self: Live, panes: { { any } })
	local low = -(BusPlan.SINK :: { [string]: number })[self.stop.level] -- below that is the water
	local best, most = nil, 0
	for _, q in panes do
		local at: CFrame = q[1]
		-- beside or above the door, at the front, not behind the family and not where a boat lands
		local ahead = at.LookVector.Z < -0.6 and at.Y > low + 2
		local size: number = q[2] * q[3]
		if ahead and math.abs(at.X) > 3 and size > most then
			best, most = q, size
		end
	end
	if not best then
		return
	end
	local p = Instance.new("Part")
	p.Name = "Evening"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	Surface.put(p, "plain")
	p.Color = Color3.fromRGB(38, 40, 66)
	p.Transparency = 0.25
	p.Size = v3(best[2] - 0.1, best[3] - 0.1, 0.04)
	p.CFrame = self:at((best[1] :: CFrame) * cf(0, 0, -0.14))
	p.Parent = self.model
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = WARM, 16, 0, false
	l.Parent = dot(self, ((best[1] :: CFrame) * cf(0, 0, 1.4)).Position)
	self.window = { part = p, light = l, k = 0, on = false }
end
-- a kid got off here
function Live.bye(self: Live)
	self.waved_ = true
end

-- ---------------------------------------------------------------- what the glue calls
function Live.arrived(self: Live)
	self.here = true
	self:hide()
end
function Live.open(self: Live, on: boolean)
	local d = self.door
	if d and (d.to == 1) ~= on then
		d.to = if on then 1 else 0
		self.kit.sound(if on then "places_door_open" else "places_door_shut", d.part.Position)
	end
end
function Live.greet(self: Live, kids: { string })
	self:open(true)
	local f, k = self.family, self.small
	-- not every time, and never all of them: who does not wave nods
	local rng = Random.new(self.stop.seed * 31 + 7)
	local waves = if rng:NextNumber() < Live.WAVES and #self.parents > 0
		then self.parents[rng:NextInteger(1, #self.parents)]
		else nil
	self.waved = waves
	local function walk(who: any, x: number, z: number, wait: number)
		task.delay(wait, function()
			if not self.model.Parent or not self.here then
				return
			end
			who:walk({ self:at(cf(x, 0, z)).Position }, function()
				self:stand(who, cf(x, 0, z))
				if who == k then
					(who :: any):wave(4)
				elseif who == waves then
					(who :: any):greet(3.4, who ~= f) -- with the outer paw, not into the face of whoever stands beside
				else
					(who :: any):nod()
				end
			end)
		end)
	end
	local n = #self.parents
	if n > 0 then
		for i, who in self.parents do
			local spread = if n <= 2 then 2.4 else math.min(2.2, 6.6 / (n - 1))
			local x = -1.1 + (i - (n + 1) / 2) * spread
			local z = 0.4 + (if i % 2 == 1 then 0.5 else 0)
			walk(who, x, z, 0.25 + (i - 1) * 0.22)
		end
	elseif f then
		walk(f, -2.3, 0.9, 0.25)
	end
	if k then
		walk(k, math.max(1.5, n * 0.7), -1.2, 0.7)
	end
	if self.onGreet then
		self.onGreet(self, kids)
	end
end
-- two of the same stand at the door: the grown-up looks from one to the other, the lamp over the door is bright
function Live.twins(self: Live, on: boolean)
	self.confused = on
	if on then
		self:open(true)
		self.kit.sound("places_huh", self:at(cf(0, 5, 0)).Position)
	end
end
function Live.leaving(self: Live)
	self.confused = false
	self:open(false)
	if self.window and self.waved_ then
		task.delay(0.9, function()
			if self.window then
				self.window.on = true
			end
		end)
	end
end

function Live.step(self: Live, dt: number)
	self.t += dt
	local t = self.t
	self.seen += dt
	if self.seen > 0.25 then
		self.seen = 0
		self:adapt()
	end
	-- the place rolls along with the road: whoever stands or walks here comes too
	local now = self.model:GetPivot().Position
	local by = now - self.was
	if by.Magnitude > 1e-4 then
		self.was = now
		for _, f in self.figures do
			if f.shift then
				f:shift(by)
			end
		end
	end
	local base = self.model:GetPivot() * Live.FRAME
	for _, s in self.swings do
		local gust = 0.6 + 0.4 * sin(t * 0.43 + s.phase * 0.2)
		local a = sin(t * s.speed + s.phase) * s.amp * gust * self.wind
		s.part.CFrame = base * s.at * CFrame.fromAxisAngle(s.axis, a) * s.off
	end
	local e = self.window
	if e and e.on and e.k < 1 then
		e.k = math.min(1, e.k + dt / 0.7)
		local k = e.k * e.k * (3 - 2 * e.k)
		e.part.Color = Color3.fromRGB(38, 40, 66):Lerp(Color3.fromRGB(255, 196, 112), k)
		Surface.put(e.part, if k > 0.4 then "glow" else "plain")
		e.light.Brightness = 1.7 * k
	end
	local d = self.door
	if d then
		-- a soft spring: swings a little too far and comes back
		local h = math.min(dt, 0.03)
		d.v += ((d.to - d.k) * 90 - d.v * 11) * h
		d.k = math.max(0, d.k + d.v * h)
		d.part.CFrame = base * d.at * ang(0, d.k * 1.72, 0) * d.off
		local k = math.clamp(d.k, 0, 1)
		for _, l in d.lights do
			l[1].Brightness = l[2]
				* k
				* (0.45 + 0.75 * self.dusk)
				* (if self.confused then 1.25 + 0.15 * sin(t * 9) else 1)
		end
	end
	if self.confused and self.family then
		-- looks left, right, left
		local to = if sin(t * 2.6) > 0 then 0.75 else -0.75
		self.look += (to - self.look) * (1 - exp(-dt * 9))
		self:stand(self.family, cf(-2.3, 0, 0.9) * ang(0, self.look, 0))
	end
	for _, f in self.figures do
		f:step(dt)
	end
	for _, fn in self.steps do
		fn(self, dt)
	end
end

function Live.destroy(self: Live)
	self.here = false
	for _, f in self.figures do
		f:destroy()
	end
	self.figures = {}
	self.model:Destroy()
end

return Live
