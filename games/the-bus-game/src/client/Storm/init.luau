--!strict
--!native
--[[ Storm: what comes after you. A bank of soft cloud behind the bus, as far away as the lead; a ceiling that creeps over it and
leaves a strip of evening light in front; wind with things out of other people's gardens in it; lightning; islands of lamp light
where kids wait at the kerb; and the covered bridge in which it all falls silent. docs/contract.md, part 5.
  Storm.new(kit) -> s
  s:lead(seconds)  s:wave(k)  s:caught(k)  s:bridge(dist?)  s:strike(at?)  s:step(dt)
  s.look   what the bear in it shows right now (Sim/Bear), also for the mirror
Once caught, the same six pieces of wall close to a ring that turns round the bus. ]]
local Client = script.Parent
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Fx = require(Client.Trouble.Fx)
local Clouds = require(script.Clouds)
local Things = require(script.Things)
local Bridge = require(script.Bridge)
local Within = require(script.Within)
local Kerb = require(script.Kerb) :: any
local Drawn = require(script.Bear)
local Bear = require(game:GetService("ReplicatedStorage").Shared.Sim.Bear)
local Look: any = (require :: any)(Client.Road.Look)

local Storm = {}
Storm.__index = Storm
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, clamp, exp = math.pi, math.sin, math.cos, math.clamp, math.exp
local AWAY = cf(0, -900, 0)
local ME = game:GetService("Players").LocalPlayer :: Player

local PIECES = 6
local LEAF = { c(214, 142, 58), c(196, 100, 48), c(150, 146, 64), c(228, 174, 78), c(168, 84, 62) }

-- its cloud in the light of the land it stands over: lit side and shade
local COATS: { [string]: { Color3 } } = {
	evening = { c(226, 170, 178), c(112, 90, 136) },
	near = { c(160, 142, 172), c(72, 66, 110) },
	sky = { c(228, 174, 184), c(118, 98, 146) },
	deep = { c(128, 160, 186), c(30, 62, 102) },
	within = { c(255, 222, 204), c(176, 138, 190) }, -- trip 20: inside it is light and warm
}

-- quick jobs that wait for nothing: one after the other, while the bus stands in the workshop
local function load(self: any)
	-- soft pictures, two layers each like the bear (Storm/Bear): of clay they were white cliffs beside a bear of cloud
	local Fur = script.Fur
	local looks: { { Content? } } = {}
	for i, name in { "BankA", "BankB" } do
		local shade, light = Drawn.layers((require :: any)(Fur:FindFirstChild(name)))
		looks[i] = { shade, light }
	end
	for i = 1, PIECES do
		local p = Fx.part(self.box, v3(300, 200, 0.2), AWAY, Color3.new(1, 1, 1))
		p.Name, p.Transparency, p.CastShadow = "Wall", 1, false
		local g = Instance.new("SurfaceGui")
		g.Face, g.LightInfluence, g.MaxDistance = Enum.NormalId.Front, 0, 3000
		g.SizingMode, g.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(744, 496)
		local layers = {}
		for n = 1, 2 do
			local image = Instance.new("ImageLabel")
			image.BackgroundTransparency, image.Size, image.ZIndex = 1, UDim2.fromScale(1, 1), n
			local picture = looks[(i - 1) % 2 + 1][n]
			if picture then
				image.ImageContent = picture
			else
				image.Visible = false
			end
			image.Parent = g
			layers[n] = image
		end
		g.Parent = p
		self.walls[i] = { part = p, shade = layers[1], light = layers[2], wide = 0 }
	end
	self.tint = nil -- they are still white: colour them in the next frame
	-- far away there is weather inside it: a light behind the heaps, without a sound
	local soft = Clouds.glow()
	for i = 1, 3 do
		local p = Fx.part(self.box, Vector3.one, AWAY, Color3.new(1, 1, 1))
		p.Transparency = 1
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromScale(190, 150)
		g.LightInfluence, g.MaxDistance, g.Adornee = 0, 1500, p
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency, image.ImageTransparency, image.Size = 1, 1, UDim2.fromScale(1, 1)
		if soft then
			image.ImageContent = soft
		else
			image.Visible = false
		end
		image.Parent = g
		g.Parent = p
		self.sheets[i] = { part = p, image = image, wait = i * 1.7, age = 9, ring = false }
	end
	do
		-- two panels side by side that stand still at the end of the world. A picture that turns to the camera stood right before
		-- your eyes as soon as you looked to the side: at every stop near the storm the houses were washed out in yellow
		local picture = Clouds.evening()
		local halves = {}
		for i = 0, 1 do
			local p = Fx.part(self.box, v3(1450, 560, 1), AWAY, Color3.new(1, 1, 1))
			p.Transparency, p.CastShadow = 1, false
			local g = Instance.new("SurfaceGui")
			g.Face, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, 0, 3000
			g.SizingMode, g.CanvasSize, g.ClipsDescendants =
				Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(725, 280), true
			-- the picture is graded grey and green in the wave: it has to shine to stay gold
			g.Brightness = 3.4
			local image = Instance.new("ImageLabel")
			image.BackgroundTransparency, image.ImageTransparency = 1, 1
			image.Size, image.Position = UDim2.fromScale(2, 1), UDim2.fromScale(-i, 0)
			if picture then
				image.ImageContent = picture
			else
				image.Visible = false
			end
			image.Parent = g
			g.Parent = p
			halves[i + 1] = { part = p, image = image, x = -725 + i * 1450 }
		end
		self.evening = { halves = halves, k = 0 }
	end
	-- from below no lamp reaches it: lit like everything else it was one flat dark board over the windscreen
	local lid = Clouds.lid():build({ smooth = 70, material = Enum.Material.Neon, name = "Lid" })
	if lid then
		lid.CastShadow = false
		lid.CFrame = AWAY
		lid.Name = "Lid"
		lid.Parent = self.box
		self.lid, self.lidOff = lid, cf(lid:GetAttribute("Offset") :: Vector3)
	end
	for i = 1, 3 do
		local b = Clouds.bolt(i * 13)
			:build({ smooth = 60, material = Enum.Material.Neon, color = c(214, 232, 214), name = "Bolt" })
		if b then
			b.CastShadow, b.Transparency, b.CFrame = false, 1, AWAY
			b.Parent = self.box
			self.bolts[i] = { part = b, off = cf(b:GetAttribute("Offset") :: Vector3) }
		end
	end
	Fx.load()
	Kerb.load()
	Bridge.load()
	for i, make in Things.LIST do
		local b = make()
		b:shade({ low = 0.7, high = 1.08, grain = 0.04, tint = c(70, 70, 90) })
		local t = b:build({ smooth = 40, name = "Taken" })
		if t then
			t.CastShadow = false
			t.CFrame = AWAY
			t.Parent = self.box
			table.insert(
				self.things,
				{ part = t, off = cf(t:GetAttribute("Offset") :: Vector3), wait = i * 1.4, on = false }
			)
		end
	end
	for i = 1, 26 do
		local p = Fx.shape("leaf", v3(0.8, 0.5, 1.1) * (0.8 + i % 4 * 0.2), AWAY, LEAF[i % #LEAF + 1], self.box)
		self.leaves[i] = { part = p, x = 0, y = 0, z = 400, seed = i * 1.7, on = false }
	end
	-- what comes later in the trip is carved now
	for _, name in { "Trouble", "Dangers" } do
		local folder = Client:FindFirstChild(name)
		if folder then
			(require :: any)(folder).load()
		end
	end
end

-- a line of wind: runs ahead, turns once round itself, runs on
local function curl(self: any, i: number)
	local p = Fx.part(self.box, Vector3.one * 0.1, AWAY, Color3.new(1, 1, 1))
	p.Transparency = 1
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = v3(0, 0.07, 0), v3(0, -0.07, 0)
	a.Parent, b.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a, b
	t.FaceCamera = true
	t.Lifetime = 0.8
	t.LightInfluence = 0.3
	-- a stroke of a brush: thin, thick, thin. As a band of one width it looked like bent wire close by
	t.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(0.35, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	t.Color = ColorSequence.new(c(232, 242, 226))
	t.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.66),
		NumberSequenceKeypoint.new(1, 1),
	})
	t.Enabled = false
	t.Parent = p
	return { part = p, trail = t, t = i * 0.4, x = 0, y = 0, z = 0, on = false, seed = i }
end

function Storm.new(kit: any): any
	local self: any = setmetatable({}, Storm)
	self.kit = kit
	self.box = Instance.new("Folder")
	self.box.Name = "Storm"
	self.box.Parent = kit.parent
	self.walls, self.bolts, self.things, self.leaves, self.curls = {}, {}, {}, {}, {}
	self.sheets = {}
	self.far, self.shown = 75, 75
	self.want, self.k = 0, 0 -- the wave
	self.inside, self.ring = 0, 0 -- caught
	self.t, self.turn, self.gloom, self.hush = 0, 0, 0, 0
	self.kerbs, self.leg, self.lamps = {}, -1, {}
	self.rng = Random.new()
	self.flash, self.next = 0, 4
	for i = 1, 5 do
		self.curls[i] = curl(self, i)
	end
	self.bear = Drawn.new(kit, self.box)
	self.within, self.enter = 0, 0 -- trip 20: how far we are inside it, and how far on our way into it
	self.coat = COATS.evening
	Storm.last = self -- for the test runs
	task.spawn(load, self)
	return self
end
function Storm.lead(self: any, seconds: number)
	self.far = seconds
end
function Storm.wave(self: any, k: number)
	if k > 0 and self.want == 0 then
		self.next = 3
	end
	self.want = k
end
function Storm.caught(self: any, k: number)
	if k > 0 and self.inside == 0 then
		self.turn = 0
		self.kit.sound("storm_closes", nil)
		self.next = 1.6
	elseif k == 0 and self.inside > 0 then
		-- out: the ring tears in front of the bus
		self.kit.sound("storm_tears", nil)
		-- two pieces look alike every third of a turn, so the way back to their place behind the bus is short
		self.turn = (self.turn + pi / 3) % (2 * pi / 3) - pi / 3
		self.flash = 0.8
	end
	self.inside = k
end
-- the glue says when the wave is over; the bridge has stood there since the wave began
function Storm.bridge(self: any, _: number?)
	self.kit.sound("storm_bridge", nil)
end

-- ---------------------------------------------------------------- lightning
function Storm.strike(self: any, at: Vector3?)
	if #self.bolts == 0 then
		return
	end
	local rng: Random = self.rng
	local b = self.bolts[rng:NextInteger(1, #self.bolts)]
	local p = at
	if not p then
		local s = if rng:NextNumber() < 0.5 then -1 else 1
		p = v3(s * rng:NextNumber(70, 190), -4, -rng:NextNumber(150, 330))
	end
	if self.hot then
		-- the last one was not finished yet: without this it would stand in the sky for good
		self.hot.part.CFrame = AWAY
	end
	b.part.CFrame = cf(p :: Vector3) * ang(0, rng:NextNumber(-0.6, 0.6), 0) * b.off
	b.age = 0
	self.hot = b
	self.flash = 1
	self.kit.sound("storm_flash", p)
	task.delay(0.35 + (p :: Vector3).Magnitude / 900, function()
		self.kit.sound("storm_thunder", p)
	end)
end
local function lightning(self: any, dt: number)
	local b = self.hot
	if b then
		b.age += dt
		local a: number = b.age
		-- on, off, on again, gone
		local on = a < 0.07 or (a > 0.13 and a < 0.3)
		b.part.Transparency = if on then 0 else 1
		if a > 0.4 then
			b.part.CFrame = AWAY
			self.hot = nil
		end
	end
	if self.flash > 0 then
		self.flash = math.max(0, self.flash - dt * 2.6)
		Look.flash(self.flash ^ 1.5)
	end
	-- a lamp in the bus went out just now: that was this one
	local state = self.kit.state()
	if state and state.lamps then
		local out = false
		for i, on in state.lamps do
			if self.lamps[i] and not on then
				out = true
			end
			self.lamps[i] = on
		end
		if out and (self.want > 0 or self.inside > 0) and self.flash < 0.3 then
			self:strike(nil)
			self.next = 7
		end
	end
	if self.want > 0 or self.inside > 0 then
		self.next -= dt
		if self.next < 0 and self.hush < 0.3 then
			-- between those that count, only for the eyes. Never two at once
			self.next = self.rng:NextNumber(5, 9)
			self:strike(nil)
		end
	end
end

-- ---------------------------------------------------------------- the wall and the ceiling
local function clouds(self: any, dt: number)
	local far = 90 + math.max(self.shown, 0) * 7
	local near = math.max(self.k * (1 - self.hush), self.ring)
	local R = far + (math.min(far, 190) - far) * near
	R += (168 - R) * self.ring
	R += (230 - R) * self.within
	self.turn += dt * 0.16 * self.ring
	local turn = self.turn * clamp(self.ring * 1.3, 0, 1)
	-- from far away the front is low at its ends, from near it stands all around. Back only slowly, when they are far
	-- again: from close by, round heaps look like boulders
	local close = clamp(math.max(near * 2, (21 - self.shown) / 8), 0, 1)
	if self.close then
		close = math.max(close, self.close - dt * 0.3)
	end
	-- how much of the horizon one piece covers from the middle. Far away the front stays behind the bus, near it reaches
	-- round it; in front it is always open: the last strip of evening over the road is where everybody wants to go
	local step = math.min(0.55 + 0.25 * close, 2 * math.atan(160 / R) * 0.8)
	step += (pi / 3 - step) * math.max(self.ring, self.within)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local t: number = self.t
	self.close = close
	for i, w in self.walls do
		local a = (i - 3.5) * step + turn + sin(t * 0.21 + i) * 0.02
		local r = R + (i % 2) * 46 * (1 - self.ring) + sin(t * 0.5 + i * 2.1) * 9
		-- toward its two ends the front gets lower and stays behind, or one would see where the rain is cut off
		local out = (math.abs(i - 3.5) / 2.5) ^ 2 * (1 - close) * (1 - self.within)
		r += out * 130
		-- wide enough that its soft sides lie over the next one
		local wide = math.floor(2 * r * math.tan(step / 2) * 1.62 / 4 + 0.5) * 4
		local high = clamp(wide * 0.62, 190, 330)
		if wide ~= w.wide then
			w.wide, w.high = wide, high
			w.part.Size = v3(wide, high, 0.2)
		end
		local y = high * 0.5 - 40 - out * 110 + sin(t * 0.33 + i * 1.3) * 5
		local at = v3(sin(a) * r, y, cos(a) * r)
		local place = CFrame.lookAt(at, v3(0, at.Y, 0)) * ang(0, 0, sin(t * 0.27 + i * 2) * 0.02)
		table.insert(parts, w.part)
		table.insert(frames, if self.deep then AWAY else place) -- it does not reach under water
	end
	-- the colours of the land, a little darker than the bear: it has to stand out from its own weather
	local coat: { Color3 } = self.coat
	local lit, dark = coat[1]:Lerp(coat[2], 0.16), coat[2]:Lerp(c(30, 30, 62), 0.1)
	lit = lit:Lerp(coat[1], self.within)
	dark = dark:Lerp(coat[2], self.within)
	lit = lit:Lerp(dark, 0.42 * (if self.look then self.look.body else 0)):Lerp(c(236, 238, 255), self.flash * 0.35)
	if not self.tint or math.abs(lit.R - self.tint.R) + math.abs(dark.R - self.shadeOf.R) > 0.004 then
		self.tint, self.shadeOf = lit, dark
		for _, w in self.walls do
			w.shade.ImageColor3, w.light.ImageColor3 = dark, lit
		end
	end
	for i, q in self.sheets do
		q.wait -= dt
		if self.ring > 0.6 and not q.ring then
			q.wait = math.min(q.wait, i * 0.6)
		end
		q.age += dt
		if q.wait < 0 then
			q.wait, q.age, q.ring = self.rng:NextNumber(3, 8), 0, self.ring > 0.6
			local a = self.rng:NextNumber(-1.5, 1.5) * step + turn
			local r, y = R - 24, self.rng:NextNumber(60, 200)
			q.image.ImageColor3 = c(255, 224, 188):Lerp(c(206, 232, 236), near)
			if q.ring then
				-- inside the storm: a slow glow in the cloud itself, low enough for the windows. Without it they were black
				q.wait, a, r, y =
					self.rng:NextNumber(1.2, 2.6), self.rng:NextNumber(-pi, pi), R - 34, self.rng:NextNumber(0, 26)
				q.image.ImageColor3 = c(170, 186, 236)
			end
			q.part.CFrame = cf(sin(a) * r, y, cos(a) * r)
		end
		-- twice, the second time weaker
		local k = math.max(1 - q.age * 5, 0.8 - math.abs(q.age - 0.32) * 2.6, 0)
		if q.ring then
			k = sin(clamp(q.age / 1.9, 0, 1) * pi) ^ 2 * 0.9
		end
		q.image.ImageTransparency = 1 - k * 0.75
	end
	self.reach = R
	-- over the road ahead there is always a strip of evening left, until the ring has closed
	local evening = self.evening
	if evening then
		local k = clamp(math.max(near, (24 - self.shown) / 24), 0, 1) * (1 - self.ring)
		if k ~= evening.k then
			evening.k = k
			for _, h in evening.halves do
				h.image.ImageTransparency = 1 - k
			end
		end
		for _, h in evening.halves do
			table.insert(parts, h.part)
			table.insert(frames, if k > 0.01 then cf(h.x, 226, -960) else AWAY)
		end
	end
	if self.lid then
		-- its edge: behind the wall while the storm is far, high above the road ahead of the bus in the wave
		local edge = far - 170 + 330 * clamp((self.shown - 12) / 22, 0, 1)
		edge += (-330 - edge) * near
		edge += (-620 - edge) * self.ring
		table.insert(parts, self.lid)
		table.insert(
			frames,
			if self.shown > 38 and near < 0.02
				then AWAY -- far away its heaps stuck out over the bank
				else cf(sin(t * 0.07) * 30, 14 - near * 34 + sin(t * 0.2) * 4, edge) * self.lidOff
		)
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- ---------------------------------------------------------------- the bear in it
-- trip 20: the road to the second bus leads through it. It waits ahead, we fly in, and inside no wind blows
local function into(self: any, dt: number, state: any, leg: any)
	local enter, within = 0, 0
	if leg and leg.stop.kind == "wreck" then
		if state.phase == "road" then
			local part = Fx.dist(self.kit) / (leg.seconds * BusPlan.DRIVE)
			enter = clamp((part - 0.4) / 0.3, 0, 1)
			within = if part > 0.66 then 1 else 0
		elseif state.phase == "stop" then
			enter, within = 1, 1
		end
	end
	self.enter += (enter - self.enter) * math.min(1, dt * 0.8)
	self.within += clamp(within - self.within, -dt * 0.25, dt * 0.25)
	if self.within > 0 and not self.collected then
		self.collected = Within.new(self.box)
	end
	if self.collected then
		local wreck = state and state.wreck
		self.collected:step(dt, self.within, wreck ~= nil and wreck.step ~= "broken" and wreck.step ~= "choose")
		if self.within == 0 and within == 0 then
			self.collected:remove()
			self.collected = nil
		end
	end
end
local function bear(self: any, dt: number, state: any, plan: any, leg: any)
	if not plan or not state then
		return
	end
	if self.bearOf ~= plan then
		self.bearOf, self.mind = plan, Bear.new(plan.trip)
		self.bear.side = -1 -- left, where neither the mirror nor the kerb with the kids is in its way
	end
	local lit = false
	for _, on in state.lamps or {} do
		lit = lit or on
	end
	local deep = state.water == "dive"
	self.deep = deep
	local road = state.phase == "road"
	local part = if leg and road then Fx.dist(self.kit) / (leg.seconds * BusPlan.DRIVE) else 0
	local test = ME:GetAttribute("BearTest")
	if test then
		ME:SetAttribute("BearTest", nil)
		self.mind.stage, self.mind.blinkAt, self.mind.told = if test == "reveal" then "bear" else "blink", 0, false
		self.mind.reveal, self.mind.seen = if test == "reveal" then 0 else nil, false
	end
	local look = Bear.step(self.mind, dt, {
		lead = self.shown,
		wave = self.want > 0,
		caught = self.inside > 0,
		still = state.phase == "stop",
		calm = road and leg ~= nil and not leg.wave and not state.danger and part > 0.2 and part < 0.7,
		dark = not lit,
		land = if deep
			then "DEEP"
			elseif self.kit.road.kind == "SKY" then "SKY"
			elseif state.water ~= "dry" and state.water then "RIVER"
			else "HILL",
	})
	self.look = look
	if look.body > 0.9 and not self.known then
		self.known = true
		ME:SetAttribute("BearSeen", true)
	end
	if look.event == "reveal" then
		self.kit.sound("storm_closes", v3(0, 30, 120), 0.35)
	end
	local coat: { Color3 } = if deep then COATS.deep elseif self.kit.road.kind == "SKY" then COATS.sky else COATS.evening
	local k = if deep then 0 else clamp(math.max(self.k, (16 - self.shown) / 16), 0, 1)
	local near: { Color3 }, within: { Color3 } = COATS.near, COATS.within
	local w: number = self.within
	self.coat = {
		coat[1]:Lerp(near[1], k):Lerp(within[1], w),
		coat[2]:Lerp(near[2], k):Lerp(within[2], w),
	}
	Drawn.step(self.bear, dt, {
		look = look,
		far = self.reach or 200,
		lit = self.coat[1],
		dark = self.coat[2],
		flash = self.flash,
		enter = self.enter,
		within = w,
		asleep = if self.collected then self.collected.asleep else 0,
	})
end

-- ---------------------------------------------------------------- wind
local function wind(self: any, dt: number)
	local force = math.max(self.k, self.ring) * (1 - self.hush)
	-- a little of it already when the storm is close
	force = math.max(force, clamp((22 - self.shown) / 22, 0, 1) * 0.5 * (1 - self.hush))
	-- when it lifts its head the wind holds its breath
	force *= (1 - (if self.look then self.look.hush else 0)) * (1 - self.within)
	local rng: Random = self.rng
	local speed = Fx.speed(self.kit)
	local t: number = self.t
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	-- things: one after the other, never over the kerb where kids stand
	for i, x in self.things do
		if not x.on then
			x.wait -= dt * math.max(force, self.within)
			if x.wait < 0 then
				x.on, x.p = true, 0
				local left = rng:NextNumber() < 0.55
				x.x = if left then -rng:NextNumber(15, 34) else rng:NextNumber(26, 44)
				x.y = rng:NextNumber(6, 17)
				x.spin = v3(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 0.6), rng:NextNumber(-1.2, 1.2))
				x.go = rng:NextNumber(26, 42)
			end
			continue
		end
		x.p += dt
		local z = 90 - x.p * x.go
		if self.within > 0.4 then
			-- what it has collected hangs in the air and turns, very slowly
			local a = x.p * 0.05 + i * 0.7
			local r = 62 + i * 9
			table.insert(
				frames,
				cf(sin(a) * r, 22 + x.y * 1.4 + sin(t * 0.4 + i) * 3, cos(a) * r)
					* ang(x.spin.X * x.p * 0.2, x.spin.Y * x.p * 0.3, x.spin.Z * x.p * 0.2)
					* x.off
			)
			z = 0
		elseif self.ring > 0.5 then
			-- round and round with the ring
			local a = x.p * 0.55 + i
			local r = 44 + i * 5
			table.insert(
				frames,
				cf(sin(a) * r, x.y + sin(t + i) * 4, cos(a) * r)
					* ang(x.spin.X * x.p, x.spin.Y * x.p, x.spin.Z * x.p)
					* x.off
			)
		else
			local y = x.y + sin(x.p * 1.7 + i) * 2.4
			table.insert(
				frames,
				cf(x.x + sin(x.p * 0.9) * 3, y, z) * ang(x.spin.X * x.p, x.spin.Y * x.p, x.spin.Z * x.p) * x.off
			)
		end
		table.insert(parts, x.part)
		if z < -230 or (force < 0.05 and z < -60) then
			x.on, x.wait = false, rng:NextNumber(9, 16)
			frames[#frames] = AWAY
		end
	end
	for _, l in self.leaves do
		if not l.on then
			if force > 0.05 and rng:NextNumber() < dt * force * 1.6 then
				l.on = true
				local s = if rng:NextNumber() < 0.5 then -1 else 1
				l.x, l.y, l.z = s * rng:NextNumber(10.5, 30), rng:NextNumber(0, 14), 60
				l.go = rng:NextNumber(24, 46)
			end
			continue
		end
		l.z -= l.go * dt
		local q = t * 4 + l.seed
		table.insert(parts, l.part)
		table.insert(frames, cf(l.x + sin(q * 0.4) * 1.6, l.y + sin(q * 0.7) * 1.2, l.z) * ang(q, q * 0.6, q * 0.3))
		if l.z < -110 then
			l.on = false
			frames[#frames] = AWAY
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, w in self.curls do
		w.t -= dt
		if w.t < 0 then
			w.on = force > 0.2
			w.t = rng:NextNumber(2.6, 4)
			w.age = 0
			local s = if rng:NextNumber() < 0.5 then -1 else 1
			w.x, w.y = s * rng:NextNumber(16, 28), rng:NextNumber(4, 13)
			w.trail.Enabled = false
			w.part.CFrame = cf(w.x, w.y, 24)
			continue
		end
		if w.on then
			w.age += dt
			local u = w.age / 2.1
			-- the loop in the middle of the line
			local a = Fx.ease((u - 0.34) / 0.4) * 2 * pi
			local z = 24 - u * 96 + sin(a) * -7
			w.part.CFrame = cf(w.x, w.y + (1 - cos(a)) * 2.6 + sin(u * 5 + w.seed) * 0.7, z)
			w.trail.Enabled = u > 0.02 and u < 1
			if u > 1.5 then
				w.on = false
			end
		end
	end
	-- spray from the road when the bus is fast
	self.spray = (self.spray or 0) - dt
	if force > 0.4 and speed > 20 and self.spray < 0 then
		self.spray = 0.07
		local s = if rng:NextNumber() < 0.5 then -1 else 1
		Fx.fling(self.box, {
			n = 1,
			at = v3(s * 9.8, BusPlan.GROUND + 0.4, -14 + rng:NextNumber(-3, 3)),
			dir = v3(s * 0.8, 0.8, 0.6),
			speed = { 4, 9 },
			cone = 0.3,
			size = { 0.18, 0.42 },
			color = { c(206, 224, 226), c(174, 196, 204) },
			life = { 0.4, 0.7 },
			fall = 20,
			drift = v3(0, 0, speed * 0.5),
			shape = "drop",
		})
	end
end

-- ---------------------------------------------------------------- the leg: kids at the kerb, the bridge, holes in the road
local function begin(self: any, state: any)
	for _, k in self.kerbs do
		k.it.remove()
	end
	self.kerbs = {}
	self.leg, self.legFrom = state.leg, self.kit.plan()
	self.ready = false
	if self.house then
		local old = self.house
		self.house = nil
		task.delay(8, function()
			old.carry.remove()
			old.model:Destroy()
		end)
	end
end
local function furnish(self: any, leg: any, length: number)
	local road: any = self.kit.road
	self.ready = true
	if leg.change and leg.change.to == "roofs" and leg.turn then
		-- between the roofs the town is so low that the viaduct and the crowns over the road would come in at the windows.
		-- The end counts as the middle of the free stretch: near the middle the road thinks there is a roof, and there is one
		local last = leg.turn.at * length + 100
		road:clear(last, -24, 24, 0, last)
	end
	if leg.bridge and leg.wave then
		-- the storm ends where the roof begins
		local at = leg.wave.to * length + 34 + Bridge.LONG / 2
		road:halt(at)
		local mine: number = self.leg
		task.spawn(function()
			local model = Bridge.build()
			if self.leg ~= mine then
				model:Destroy()
				return
			end
			road:clear(at, -40, 40, -Bridge.LONG / 2 - 14, Bridge.LONG / 2 + 14)
			model.Parent = self.box
			-- it floats: between the roofs its beams would hang at the height of the seats
			self.house = { model = model, at = at, carry = road:carry(model, at, 170, BusPlan.SINK.boat) }
		end)
	end
end
local function islands(self: any, leg: any, length: number, state: any)
	local d = Fx.dist(self.kit)
	for n, k in leg.wave.kids do
		local at = k.at * length
		if not self.kerbs[n] and at - d < 300 and at - d > 14 then
			self.kerbs[n] = { it = Kerb.new(self.box, at, n), at = at, id = k.wait.rider.id, done = false }
		end
	end
	for _, k in self.kerbs do
		if k.gone then
			continue
		end
		if not k.done then
			for _, r in state.riders do
				if r.rider.id == k.id then
					k.done = true
					k.it.done()
					-- in out of the rain: the drops stay behind
					self.kit.sound("storm_caught_kid", BusPlan.DOOR.Position)
					Fx.fling(self.box, {
						n = 16,
						at = BusPlan.DOOR.Position + v3(1.4, 3, 0),
						spread = v3(1.4, 2.4, 2.4),
						dir = v3(0.6, 0.6, 0.9),
						speed = { 4, 12 },
						cone = 0.6,
						size = { 0.16, 0.36 },
						color = { c(222, 238, 240), c(255, 226, 164) },
						life = { 0.4, 0.8 },
						fall = 20,
						drift = v3(0, 0, 12),
						shape = "drop",
					})
				end
			end
			if d - k.at > BusPlan.CATCH_Z + 6 then
				k.done = true
				k.it.done()
			end
		end
		if d - k.at > 100 then
			k.gone = true
			k.it.remove()
		end
	end
end
function Storm.step(self: any, dt: number)
	dt = math.min(dt, 0.1)
	self.t += dt
	self.shown += (self.far - self.shown) * math.min(1, dt)
	self.k += (self.want - self.k) * math.min(1, dt * 0.7)
	self.ring += (self.inside - self.ring) * math.min(1, dt * (if self.inside > self.ring then 0.9 else 2.2))
	local kit = self.kit
	-- the glue names the light from one frame to the next; the eye needs three seconds for it
	local light: number = Look.gloom
	self.gloom += (light - self.gloom) * (1 - exp(-dt * 0.9))
	if math.abs(light - self.gloom) < 0.004 then
		self.gloom = light
	end
	Look.storm(self.gloom)
	local state: any, plan: any = kit.state(), kit.plan()
	-- the quiet trip: no cloud anywhere, until the bus is on its way home
	local clear = state ~= nil and state.sunny == true
	if clear ~= (self.clear == true) then
		self.clear = clear
		self.box.Parent = if clear then nil else kit.parent
	end
	if clear then
		return
	end
	local leg: any = if plan and state then plan.legs[state.leg] else nil
	if state and (self.leg ~= state.leg or self.legFrom ~= plan) then
		begin(self, state)
	end
	if leg and (state.phase == "road" or state.phase == "caught") then
		local length = leg.seconds * BusPlan.DRIVE
		if not self.ready and Fx.ready(kit) and kit.road.scene then
			furnish(self, leg, length)
		end
		if leg.wave and self.ready then
			islands(self, leg, length, state)
		end
	end
	for _, k in self.kerbs do
		if not k.gone then
			k.it.step(self.t, dt)
		end
	end
	-- under the roof of the bridge: no rain, no wind, drops from the beams
	local hush = 0
	if self.house then
		local z = Fx.dist(kit) - self.house.at
		local half = Bridge.LONG / 2
		hush = clamp((half + 26 - math.abs(z)) / 30, 0, 1)
		local covered = math.abs(z) < half - 4
		if covered ~= self.covered then
			self.covered = covered
			local weather = kit.road.weather
			if weather and weather.cover then
				(weather :: any):cover(covered)
			end
			self.shade = if covered then 1 else 0
		end
		self.dim = (self.dim or 0) + ((self.shade or 0) - (self.dim or 0)) * math.min(1, dt * 4)
		if math.abs((self.dimmed or 0) - self.dim) > 0.01 then
			self.dimmed = self.dim
			Look.dark(self.dim * 0.55)
		end
		if covered then
			self.drip = (self.drip or 0) - dt
			if self.drip < 0 then
				self.drip = 0.16
				kit.sound("storm_drip", v3(0, 20, -40), 0.4)
				Fx.fling(self.box, {
					n = 1,
					at = v3(self.rng:NextNumber(-12, 12), 25, self.rng:NextNumber(-90, -30)),
					size = { 0.16, 0.26 },
					color = { c(222, 236, 240) },
					life = { 1.2, 1.4 },
					fall = 40,
					drift = v3(0, 0, Fx.speed(kit)),
					shape = "drop",
				})
			end
		end
	elseif self.covered then
		-- the trip ended under the roof: light and rain come back
		self.covered, self.shade, self.dim, self.dimmed = false, 0, 0, 0
		Look.dark(0)
		local weather = kit.road.weather
		if weather and weather.cover then
			(weather :: any):cover(false)
		end
	end
	self.hush = hush
	clouds(self, dt)
	into(self, dt, state, leg)
	bear(self, dt, state, plan, leg)
	wind(self, dt)
	lightning(self, dt)
end

return Storm
