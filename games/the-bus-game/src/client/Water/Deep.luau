--!strict
--!native
--[[ Deep: the same street under water. The houses, the road and the lamps are those of trip 1; this adds what the lake brought:
kelp in the front gardens, fish that keep to the right, bubbles out of the chimneys, light that comes down in shafts, a whale
asleep over the roofs, and a pocket of air wherever somebody has to get out.
  local d = Deep.new(parent, road)     carves everything, yields. Only called when a trip dives
  d:leg(plan, n)                       the pockets of air of this road
  d:stand(dist?)                       the bus stands here for a repair: a pocket for that, too. nil = it drives on
  d:hold(at) -> Vector3?               where somebody on foot has to be put back to, so that nobody walks out of the air
  d:step(dt, y, k, speed)              y = height of the surface, k = 0 to 1 how far the camera is under it ]]
local Road = script.Parent.Parent.Road
local Mesh = require(Road.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Look = require(Road.Look)
local Paints = require(script.Parent.Parent.Bus.Paints)
local Stations = require(game:GetService("ReplicatedStorage").Shared.Sim.Stations)
local Tune = require(game:GetService("ReplicatedStorage").Shared.Sim.Tune)
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Deep = {}
Deep.__index = Deep

local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local sin, cos, clamp, floor, pi = math.sin, math.cos, math.clamp, math.floor, math.pi
local AWAY = cf(0, -9000, 0)
local SLOT = 12 -- studs between two plants on one side
local BACK, AHEAD = 60, 300
-- the pockets of air, seen from the bus when it stands there. They touch its door but never reach into it
local STOP = { { v3(31, -3, -16), 22.4 } }
local FIX = { { v3(2, -4, -47), 23 }, { v3(20.5, -3, -21), 12 } }
local PUMPS = { { v3(31, -3, -4), 22.4 }, { v3(24, -3, -20), 15.4 } }

export type Deep = any

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- ---------------------------------------------------------------- carving
local function fish(back: Color3, belly: Color3, fin: Color3): MeshPart?
	local b = Mesh.new()
	b:blob(v3(0.72, 1.2, 2.1), 2, nil, belly, function(d: Vector3): number
		return 1 - 0.34 * math.max(0, d.Z) ^ 2 -- narrower towards the tail
	end)
	b:paint(function(p: Vector3): Color3
		return belly:Lerp(back, smooth((p.Y + 0.24) / 0.46))
	end)
	b:extrude(
		{ v2(0, 0.05), v2(0.85, 0.62), v2(0.62, 0), v2(0.85, -0.62) },
		0.12,
		0.03,
		cf(0, 0, 0.85) * ang(0, -pi / 2, 0),
		fin
	)
	b:extrude(
		{ v2(-0.5, 0), v2(0.46, 0), v2(0.34, 0.42), v2(-0.16, 0.46) },
		0.1,
		0.03,
		cf(0, 0.5, 0.1) * ang(0, -pi / 2, 0),
		fin
	)
	for side = -1, 1, 2 do
		b:blob(v3(0.12, 0.3, 0.3), 1, cf(side * 0.27, 0.12, -0.62), c(34, 30, 44))
		b:blob(v3(0.06, 0.1, 0.1), 1, cf(side * 0.33, 0.18, -0.67), c(255, 255, 255))
		b:blob(v3(0.08, 0.26, 0.42), 1, cf(side * 0.38, -0.14, -0.05) * ang(0.4, side * 0.5, 0), fin)
	end
	return b:build({ smooth = 60, name = "Fish" })
end
local function kelp(seed: number, high: number, low: Color3, top: Color3): MeshPart?
	local b, rng = Mesh.new(), Random.new(seed)
	for n = 1, 5 do
		local a, r = n * 1.26 + rng:NextNumber(), rng:NextNumber(0.3, 1.1)
		local tall = high * rng:NextNumber(0.62, 1)
		local poses: { CFrame } = {}
		for i = 0, 9 do
			local t = i / 9
			local x = cos(a) * r * (1 + t * 0.7) + sin(t * 7 + n) * 0.42 * t
			local z = sin(a) * r * (1 + t * 0.7) + cos(t * 6 + n * 2) * 0.42 * t
			poses[i + 1] = cf(x, t * tall, z) * ang(0, a + t * 1.6, 0)
		end
		local rings = {}
		for i, p in poses do
			local t = (i - 1) / 9
			local w = (0.34 + 0.9 * sin(math.min(1, t * 1.1 + 0.08) * pi) ^ 0.7) * (0.92 + 0.12 * sin(i * 2.4))
			rings[i] = Mesh.ring(p * ang(-pi / 2, 0, 0), w, 0.13, 8)
		end
		b:loft(rings, low)
	end
	b:paint(function(p: Vector3): Color3
		return low:Lerp(top, clamp(p.Y / high, 0, 1) ^ 1.3)
	end)
	b:shade({ low = 0.7, high = 1.05, grain = 0.05 })
	return b:build({ smooth = 70, name = "Kelp" })
end
local function coral(seed: number, tone: Color3): MeshPart?
	local b, rng = Mesh.new(), Random.new(seed)
	for _ = 1, 7 do
		local a = rng:NextNumber(0, pi * 2)
		local lean = rng:NextNumber(0.1, 0.7)
		local long = rng:NextNumber(1.2, 2.8)
		local path = {}
		for i = 0, 4 do
			local t = i / 4
			path[i + 1] = v3(cos(a) * lean * t * long, t * long * (1 - lean * 0.3), sin(a) * lean * t * long)
				+ v3(sin(t * 4 + a) * 0.12, 0, 0)
		end
		b:tube(Mesh.curve(path, 3), 0.24, 8, tone)
		b:blob(Vector3.one * 0.68, 1, cf(path[5]), tone:Lerp(c(255, 244, 226), 0.4))
	end
	b:shade({ low = 0.72, high = 1.05, grain = 0.04 })
	return b:build({ smooth = 70, name = "Coral" })
end
local function whale(): MeshPart?
	local b = Mesh.new()
	local back, belly = c(66, 92, 126), c(196, 214, 216)
	local rings = {}
	for i = 0, 18 do
		local t = i / 18
		local w = 24 * (sin(math.min(1, t * 1.55 + 0.02) * pi / 2) ^ 0.62) * (1 - smooth((t - 0.38) / 0.62) * 0.94)
		rings[i + 1] = Mesh.ring(cf(0, sin(t * 2.4) * 2 - t * t * 5, t * 78 - 34), w, w * 0.78, 24, 2.2)
	end
	b:loft(rings, belly)
	b:paint(function(p: Vector3): Color3
		return belly:Lerp(back, smooth((p.Y + 3.4 + sin(p.Z * 0.3) * 0.7) / 2.6))
	end)
	for side = -1, 1, 2 do
		b:blob(v3(17, 1.6, 7), 2, cf(side * 15, -5, -8) * ang(0.1, side * -0.5, side * -0.42), back)
		b:blob(v3(15, 1.4, 7.6), 2, cf(side * 7, -3.4, 46) * ang(0, side * 0.55, side * 0.12), back)
		-- shut eyes: one soft dark arc on each side
		local lid = {}
		for i = 0, 6 do
			local a = (i / 6 - 0.5) * 2
			lid[i + 1] = v3(side * (11.3 - math.abs(a) * 0.2), -1.4 - (1 - a * a) * 0.8, -22 + a * 1.7)
		end
		b:tube(lid, 0.24, 6, c(30, 38, 58))
	end
	return b:build({ smooth = 80, name = "Whale" })
end

-- ---------------------------------------------------------------- putting it up
function Deep.new(parent: Instance, road: any): Deep
	local folder = Instance.new("Folder")
	folder.Name = "Deep"
	local self: any = setmetatable({
		folder = folder,
		parent = parent,
		road = road,
		time = 0,
		plants = {},
		fishes = {},
		bubbles = {},
		shafts = {},
		pockets = {},
		length = 1,
		on = false,
		push = 0,
		calm = 0,
		whaleAt = nil,
		nextPuff = 0,
	}, Deep)

	local kelps = {
		kelp(3, 15, c(24, 74, 62), c(112, 164, 84)),
		kelp(8, 9, c(30, 82, 72), c(150, 176, 86)),
		kelp(14, 20, c(22, 64, 66), c(92, 150, 96)),
	}
	local corals = { coral(5, c(236, 112, 96)), coral(9, c(240, 170, 92)), coral(12, c(206, 122, 178)) }
	local rng = Random.new(77)
	for i = 0, floor((AHEAD + BACK) / SLOT) * 2 + 1 do
		local small = i % 5 == 3
		local t = if small then corals[i % 3 + 1] else kelps[rng:NextInteger(1, 3)]
		if t then
			local p = t:Clone()
			p.CastShadow = not small
			p.CFrame = AWAY
			p.Parent = folder
			table.insert(self.plants, {
				part = p,
				side = if i % 2 == 0 then -1 else 1,
				n = i // 2,
				small = small,
				offset = t:GetAttribute("Offset") :: Vector3,
			})
		end
	end
	local shoal = {
		fish(c(232, 104, 72), c(255, 222, 176), c(255, 168, 96)),
		fish(c(246, 190, 72), c(255, 246, 214), c(240, 140, 72)),
		fish(c(74, 134, 186), c(222, 240, 240), c(250, 204, 110)),
	}
	-- Fish drive on the right. In files of five, a gap, five more; the small ones in a cloud above the roofs
	for i = 0, 59 do
		local t = shoal[(i // 5) % 3 + 1]
		if t then
			local p = t:Clone()
			local cloud = i >= 40
			local k = if cloud then 0.62 else 1.15 + (i % 5) * 0.09
			p.Size *= k
			p.CastShadow = false
			p.CFrame = AWAY
			p.Parent = folder
			table.insert(self.fishes, {
				part = p,
				offset = (t:GetAttribute("Offset") :: Vector3) * k,
				lane = if cloud then 0 elseif i < 20 then -1 else 1,
				s = if cloud then 150 + rng:NextNumber(-9, 9) else (i % 20 // 5) * 92 + i % 5 * 4.6,
				x = if cloud then rng:NextNumber(-8, 8) else rng:NextNumber(-0.7, 0.7),
				y = if cloud then rng:NextNumber(-3, 3) else 4.6 + (i // 5 % 3) * 1.7 + rng:NextNumber(-0.4, 0.4),
				phase = rng:NextNumber(0, 6),
			})
		end
	end
	for i = 1, 56 do
		local p = Instance.new("Part")
		p.Name = "Bubble"
		p.Shape = Enum.PartType.Ball
		Surface.put(p, "glass")
		p.Color = c(206, 244, 246)
		p.Transparency, p.Reflectance = 0.45, 0.25
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = Vector3.one * 0.3
		p.CFrame = AWAY
		p.Parent = folder
		self.bubbles[i] = { part = p, at = Vector3.zero, up = 0, size = 0.3, phase = i, world = false }
	end
	-- light that comes down through the waves
	local stage = Carve.part(folder, Vector3.one * 0.1, CFrame.identity, c(255, 255, 255))
	stage.Transparency = 1
	stage.Name = "Shafts"
	local soft = Paints.beam()
	for i = 1, 12 do
		local a, z = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, z.Parent = stage, stage
		local beam = Instance.new("Beam")
		if soft then
			(beam :: any).TextureContent = soft
		end
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = 0
		beam.FaceCamera = true
		beam.LightEmission, beam.LightInfluence = 0.8, 0
		beam.Color = ColorSequence.new(c(206, 255, 244), c(96, 206, 206))
		beam.Segments = 10
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.75),
			NumberSequenceKeypoint.new(0.15, 0.45),
			NumberSequenceKeypoint.new(0.55, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Attachment0, beam.Attachment1 = a, z
		beam.Parent = stage
		self.shafts[i] = {
			beam = beam,
			from = a,
			to = z,
			x = (i % 2 * 2 - 1) * (34 + (i * 37 % 40)), -- so far off that none falls through the bus
			s = i * 31,
			wide = 6 + i * 7 % 9,
			phase = i * 1.7,
		}
	end
	-- dust in the light
	local air = Carve.part(folder, v3(70, 26, 90), cf(0, 14, -40), c(255, 255, 255))
	air.Name, air.Transparency = "Dust", 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(c(214, 246, 238))
	e.LightInfluence, e.LightEmission = 0, 0.4
	e.Size = NumberSequence.new(0.11, 0.17)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.35),
		NumberSequenceKeypoint.new(0.8, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(4, 7)
	e.Speed = NumberRange.new(0.1, 0.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 45
	e.Parent = air
	self.dust, self.dustPart = e, air
	local w = whale()
	if w then
		w.CastShadow = false
		w.CFrame = AWAY
		w.Parent = folder
		self.whale, self.whaleOffset, self.whaleSize = w, w:GetAttribute("Offset") :: Vector3, w.Size
	end
	return self
end

-- ---------------------------------------------------------------- pockets of air
local function pocket(self: any, dist: number, shapes: { { any } }, key: string)
	if self.pockets[key] then
		return
	end
	local list = {}
	for _, s in shapes do
		local p = Instance.new("Part")
		p.Name = "Pocket"
		p.Shape = Enum.PartType.Ball
		Surface.raw(p, Enum.Material.ForceField)
		p.Color = c(186, 246, 246)
		p.Transparency = -0.1
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = Vector3.one * s[2] * 2
		p.CFrame = AWAY
		p.Parent = self.folder
		table.insert(list, { part = p, at = s[1] :: Vector3, r = s[2] :: number })
	end
	self.pockets[key] = { dist = dist, list = list }
end
local function pop(self: any, key: string)
	local q = self.pockets[key]
	if q then
		for _, x in q.list do
			x.part:Destroy()
		end
		self.pockets[key] = nil
	end
end
function Deep.leg(self: any, plan: any, n: number)
	-- the one we have just left stays behind the bus for a while
	pop(self, "last")
	local old = self.pockets.stop
	if old then
		old.dist -= self.length
		self.pockets.last, self.pockets.stop = old, nil
	end
	for _, key in { "trouble", "gas", "here" } do
		pop(self, key)
	end
	local l = plan.legs[n]
	if not l then
		return
	end
	self.length = l.seconds * BusPlan.DRIVE
	self.big = plan.trip % 5 == 0
	self.first, self.final = n == 1, n == #plan.legs
	if l.stop.level == "dive" then
		pocket(self, self.length, STOP, "stop")
	end
	if l.water == "dive" and not l.change then
		if l.trouble then
			pocket(self, l.trouble.at * self.length, FIX, "trouble")
		end
		local gas = Stations.of(plan, Tune)[n]
		if gas then
			pocket(self, gas * self.length, PUMPS, "gas")
		end
	end
	self.whaleAt = if l.water == "dive" or l.wave then self.length * (if l.wave then 0.93 else 0.62) else nil
end
function Deep.stand(self: any, dist: number?)
	if not dist then
		pop(self, "here")
		return
	end
	for _, q in self.pockets do
		if math.abs(q.dist - dist) < 14 then
			return -- there is one already
		end
	end
	pocket(self, dist, FIX, "here")
end
function Deep.hold(self: any, at: Vector3): Vector3?
	if math.abs(at.X) < 11.5 and math.abs(at.Z) < 27 then
		return nil -- in the bus or on its step
	end
	local best: Vector3?, far = nil, math.huge
	for _, q in self.pockets do
		for _, x in q.list do
			local mid = x.part.Position
			local dy = at.Y - mid.Y
			local r = math.sqrt(math.max(1, x.r * x.r - dy * dy)) - 1.4
			local flat = v3(at.X - mid.X, 0, at.Z - mid.Z)
			local out = flat.Magnitude - r
			if out <= 0 then
				return nil
			elseif out < far and out < 40 then
				far, best = out, at - flat.Unit * out
			end
		end
	end
	return best
end

-- ---------------------------------------------------------------- once a frame
local function puff(self: any, at: Vector3, size: number, up: number)
	self.nextBubble = (self.nextBubble or 0) % #self.bubbles + 1
	local b = self.bubbles[self.nextBubble]
	b.at, b.up, b.size, b.on = at, up, size, true
	b.part.Size = Vector3.one * size
end
function Deep.burst(self: any, at: Vector3, count: number, wide: number)
	for _ = 1, count do
		puff(
			self,
			at + v3((math.random() - 0.5) * wide, (math.random() - 0.5) * wide * 0.4, (math.random() - 0.5) * wide),
			0.18 + math.random() ^ 2 * 0.9,
			5 + math.random() * 5
		)
	end
end
function Deep.step(self: any, dt: number, y: number, k: number, speed: number)
	local on = k > 0 or y > 4
	if on ~= self.on then
		self.on = on
		self.folder.Parent = if on then self.parent else nil
	end
	if not on then
		return
	end
	self.time += dt
	local t = self.time
	local road = self.road
	local d: number = road.distance or 0
	local sink = cf(0, road.sink or 0, 0)
	-- a swell that goes through everything: when the whale breathes, or when the storm is above
	local breath = sin(t * 0.52)
	local wild = Look.gloom
	-- the big storm of trip 15: every ten seconds a wave up there reaches the street, with its lightning in front of it
	if self.big then
		local was = self.surge or 0
		self.surge = math.max(0, sin(t * 0.63)) ^ 6
		if self.surge > 0.25 and was <= 0.25 and k > 0.5 then
			self.flash = 1
		end
	else
		self.surge = 0
	end
	Look.surge = self.surge * k
	if (self.flash or 0) > 0 then
		self.flash = math.max(0, self.flash - dt * 2.6)
		Look.flash(if self.flash > 0.62 or self.flash < 0.45 then self.flash * 0.5 else 0.05)
	end
	self.push += self.surge * 0.55 * dt
	self.push += (breath * (0.1 + wild * 0.17) - self.push) * (1 - math.exp(-dt * 1.6))
	local near: { { dist: number } } = {}
	for _, q in self.pockets do
		table.insert(near, q)
		local base = sink * road:at(q.dist)
		for i, x in q.list do
			local wob = 1 + sin(t * 1.1 + i * 2) * 0.004
			x.part.Size = Vector3.one * x.r * 2 * wob
			x.part.CFrame = base * cf(x.at)
		end
	end
	local function airy(s: number, more: number): boolean
		for _, q in near do
			if math.abs(s - q.dist) < 42 + more or s > q.dist and s < q.dist + 72 then
				return true
			end
		end
		return false
	end

	local parts, frames = {}, {}
	local count = floor((AHEAD + BACK) / SLOT)
	local first = floor((d - BACK) / SLOT)
	for i, q in self.plants do
		local slot = first + (q.n - first) % count
		local s = slot * SLOT + (if q.side > 0 then 5 else 0)
		if q.slot ~= slot then
			q.slot = slot
			local r = Random.new(slot * 91 + i)
			q.x = q.side * (16.6 + r:NextNumber(0, 6.5))
			q.turn, q.phase = r:NextNumber(0, 6), r:NextNumber(0, 6)
			q.skip = r:NextNumber() < 0.24
		end
		local out = q.skip
			or (q.side > 0 and airy(s, 0))
			or (self.first and s < 120)
			or (self.final and s > self.length - 130)
		parts[#parts + 1] = q.part
		if out then
			frames[#frames + 1] = AWAY
		else
			local lean = if q.small
				then CFrame.identity
				else ang(
					self.push + sin(t * 0.9 + q.phase + s * 0.03) * 0.07,
					0,
					self.push * 0.6 + sin(t * 0.7 + q.phase) * 0.06
				)
			frames[#frames + 1] = sink * road:at(s, q.x, -1.7) * lean * ang(0, q.turn, 0) * cf(q.offset)
		end
	end
	for _, f in self.fishes do
		local s, x, h, yaw
		if f.lane == 0 then
			local round = t * 0.23
			s = d + 90 + f.s - 150 + sin(round) * 60
			x, h = 34 * cos(round) + f.x, 21 + f.y + sin(t * 0.8 + f.phase) * 0.7
			yaw = pi / 2 - round + pi / 2
		else
			local v = if f.lane < 0 then -13 else 19
			s = d - 70 + (f.s + v * t - d + 70) % 368
			x = f.lane * 14.6 + f.x
			h = f.y
			if f.lane > 0 then
				-- over the pockets of air, not through them
				for _, q in near do
					local away = math.abs(s - q.dist - 14)
					h += 22 * smooth(1 - (away - 26) / 26)
				end
			end
			yaw = if f.lane < 0 then pi else 0
		end
		parts[#parts + 1] = f.part
		local wag = sin(t * (7 + f.phase * 0.4) + f.phase * 3)
		frames[#frames + 1] = sink * road:at(s, x, h) * ang(0, yaw + wag * 0.2, 0) * cf(f.offset + v3(wag * 0.05, 0, 0))
	end
	-- bubbles: from the two vents of the bus, from the chimneys, from the pockets
	self.nextPuff -= dt
	if self.nextPuff < 0 and k > 0 then
		self.nextPuff = 0.09
		local n = floor(t * 11)
		if n % 3 == 0 then
			local side = if n % 2 == 0 then -1 else 1
			puff(self, v3(side * 7.6, 0.6, 26.4), 0.16 + math.random() * 0.34, 4.5)
		elseif n % 3 == 1 then
			local s = d + (n * 53 % 220) - 20
			local at = (sink * road:at(s, if n % 2 == 0 then -31 else 33, 17)).Position
			puff(self, at, 0.4 + math.random() * 0.8, 6)
		elseif near[1] then
			local q = self.pockets.stop or self.pockets.here
			if q then
				local x = q.list[1]
				puff(self, x.part.Position + v3(math.random() * 8 - 4, x.r - 0.6, math.random() * 8 - 4), 0.5, 7)
			end
		end
	end
	for _, b in self.bubbles do
		if b.on then
			b.at += v3(sin(t * 3 + b.phase) * dt * 0.9, b.up * dt, speed * dt)
			if b.at.Y > y - 0.6 or b.at.Z > 160 then
				b.on = false
			end
			parts[#parts + 1] = b.part
			frames[#frames + 1] = if b.on then cf(b.at) else AWAY
		end
	end
	local w = self.whale
	if w then
		parts[#parts + 1] = w
		if self.whaleAt and y > 20 and math.abs(self.whaleAt - d) < 420 then
			local grow = 1 + breath * 0.016
			w.Size = self.whaleSize * v3(grow, grow, 1)
			frames[#frames + 1] = sink
				* road:at(self.whaleAt, -56, 20 + breath * 0.5)
				* ang(0, 0.42, 0.05)
				* cf(self.whaleOffset * v3(grow, grow, 1))
		else
			frames[#frames + 1] = AWAY
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	-- light
	local bright = k * (1 - 0.72 * wild) * (1 - Look.black)
	for _, r in self.shafts do
		local s = d - 40 + (r.s - d) % 340
		local base = (sink * road:at(s, r.x, 0)).Position
		local sway = sin(t * 0.31 + r.phase) * 5
		r.from.CFrame = cf(base.X + sway, y + 2, base.Z)
		r.to.CFrame = cf(base.X + 9 + sway * 1.6, y - 40, base.Z + 5)
		r.beam.Width0, r.beam.Width1 = r.wide * 0.8, r.wide * 1.9
		local show = bright * (0.5 + 0.2 * sin(t * 0.6 + r.phase * 2))
		r.beam.Enabled = show > 0.02
		r.beam.LocalTransparencyModifier = 1 - clamp(show, 0, 1)
	end
	self.dust.Enabled = k > 0.5
	self.dustPart.CFrame = cf(0, 14, -40)
	self.dust.Acceleration = v3(0, 0.05, speed * 0.5)
end

return Deep
