--!strict
--[[ Station: a gas station on the right side of the road, built beside the standing bus. docs/contract.md, "Part B, as built",
The needle and the gas stations.
  Station.load()                      carves the shapes beforehand; otherwise the first new() waits for them
  Station.new(kit) -> station
    station.model
    station:fill(k, on)               the tank, 0 to 1, and is the nozzle in the bus? The pump smiles as far as the tank is full
    station:spill()                   it has run over
    station:loo(busy)                 true: somebody is in the little house. "come": a kid runs to it, the door opens
    station:knock()                   the door answers
    station:step(dt)  station:destroy()
The hose is a rope of its own (Rope). The puddles show the roof: under the holes in the paving lies a flat picture of it that
is made smaller and moved so that it is where a mirror would show it, for this one camera. ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local Words = require(ReplicatedStorage.Shared.Words)
local Mesh = require(Client.Kit.Mesh)
local Craft = require(Client.Places.Kit.Craft)
local Solid = require(Client.Solid)
local Walls = require(ReplicatedStorage.Shared.Sim.Walls)
local Rope = require(script.Rope)
local Shapes = require(script.Shapes)

local Station = {}
Station.__index = Station
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, exp, pi, clamp = math.sin, math.cos, math.exp, math.pi, math.clamp
local c = Color3.fromRGB
local GROUND = cf(0, BusPlan.GROUND, 0)
local WARM = c(255, 196, 124)

-- ---------------------------------------------------------------- the shapes, made once
type Kept = {
	parts: { MeshPart },
	pieces: { [string]: MeshPart },
	triangles: number,
	count: string,
	seconds: number,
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
	local since = os.clock()
	local pace = Mesh.pace
	Mesh.pace = pace or Craft.rest
	local ok, err = pcall(function()
		local s = Craft.set()
		Shapes.carve(s)
		local g = Walls.new({ 9, -50, 62, 46 })
		s:solid(g, BusPlan.GROUND, Solid.KNEE, Solid.HEAD)
		Solid.free(g, CFrame.identity, Solid.STATION)
		local made = s:build("Station")
		local pieces: { [string]: MeshPart } = {}
		local function keep(name: string, p: MeshPart?)
			if p then
				pieces[name] = p
			end
		end
		keep("Paving", Craft.piece("Paving", "stone", Shapes.paving, { low = 1, high = 1, under = 0, grain = 0.03 }))
		keep("Face", Shapes.face())
		keep("Scale", Shapes.scale())
		keep("Needle", Shapes.needle())
		keep("Eye", Shapes.eye())
		keep("Cheek", Shapes.cheek())
		keep("Bell", Shapes.bell())
		keep("Nozzle", Shapes.nozzle())
		keep("LooDoor", Shapes.door())
		keep("Moon", Shapes.moon())
		keep("Bulb", Shapes.bulb())
		keep("Moth", Shapes.moth())
		keep("Spot", Shapes.spot())
		keep("Under", Shapes.under())
		keep("Oil", Shapes.oil())
		kept = {
			parts = made.parts,
			pieces = pieces,
			triangles = made.triangles,
			count = made.count,
			seconds = os.clock() - since,
			solid = g:boxes(),
		}
	end)
	if Mesh.pace == Craft.rest then
		Mesh.pace = pace
	end
	busy = false
	if not ok then
		warn("[Station] " .. tostring(err))
	end
	return kept
end
function Station.load(): Kept?
	return carve()
end

-- ---------------------------------------------------------------- building
local function off(p: BasePart): CFrame
	return cf((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
end
local function still(p: BasePart)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
end

local PLATE, NEAR = 0.075, 110 -- the water lies this high; no mirror pictures further away than this
local FULL = 0.995

function Station.new(kit: TripTypes.Kit): any
	local shapes = carve()
	local m = Instance.new("Model")
	m.Name = "Station"
	m.WorldPivot = CFrame.identity
	local self: any = setmetatable({
		kit = kit,
		model = m,
		k = 0,
		shown = 0, -- the needle
		on = false,
		busy = false,
		t = 0,
		lamps = {},
		shines = {},
		dusk = -1,
		seen = 0,
		moving = {}, -- { part, where it is now } of everything that is set anew when the station has moved
		door = { k = 0, v = 0, to = 0 },
		ring = 0, -- the bell
		happy = 0,
		blink = 2,
		out = 0, -- 0 nozzle at the pump, 1 in the bus
		rattle = 0,
		oilK = 0,
	}, Station)
	if not shapes then
		return self
	end
	local pieces = shapes.pieces
	for _, t in shapes.parts do
		local p = t:Clone()
		p.CFrame = GROUND * t.CFrame
		if p:GetAttribute("Glow") then
			table.insert(self.shines, p)
		end
		p.Parent = m
	end
	-- a part that moves by itself. at = in the frame of the station, y = 0 is the ground
	local function piece(name: string, at: CFrame, shadow: boolean?): any
		local t = pieces[name]
		if not t then
			return nil
		end
		local p = t:Clone()
		still(p)
		p.CastShadow = shadow == true
		p.CFrame = GROUND * at * off(t)
		p.Parent = m
		return { part = p, at = at, off = off(t), size = t.Size }
	end
	local paving = piece("Paving", CFrame.identity)
	if paving then
		paving.part.Material = Enum.Material.Slate
	end
	-- the water under the holes
	for _, q in Shapes.plates() do
		local p = Instance.new("Part")
		p.Name = "Water"
		still(p)
		p.CastShadow = false
		p.Size = v3(q.Y, 0.05, q.Y)
		p.CFrame = GROUND * cf(q.X, PLATE - 0.025, q.Z)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = c(38, 38, 52)
		p.Reflectance = 0.22
		p.Parent = m
	end
	local P, H = Shapes.PUMP, Shapes.HEAD
	self.face = P * cf(0, H, 0.56)
	piece("Face", self.face)
	piece("Scale", self.face * cf(0, 0.2, 0.12))
	self.needle = piece("Needle", self.face * cf(0, 0.2, 0.2))
	self.eyes = {
		piece("Eye", self.face * cf(-0.5, 0.62, 0.1)),
		piece("Eye", self.face * cf(0.5, 0.62, 0.1)),
	}
	self.cheeks = {
		piece("Cheek", self.face * cf(-0.92, 0.1, 0.07)),
		piece("Cheek", self.face * cf(0.92, 0.1, 0.07)),
	}
	-- the scale lights up bead by bead
	self.beads = {}
	for i = 0, 10 do
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Name = "Bead"
		still(b)
		b.CastShadow = false
		b.Size = Vector3.one * 0.15
		b.Material = Enum.Material.SmoothPlastic
		b.Color = c(112, 66, 60)
		b.CFrame = GROUND * self.face * cf(0, 0.2, 0.14) * cf(Shapes.smile(i / 10, 1.04))
		b.Parent = m
		self.beads[i + 1] = { part = b, lit = false }
	end
	self.bell = piece("Bell", P * cf(0, H + 2.05, 0.1))
	-- nozzle and hose
	self.rest = P * cf(1.78, 3.72, 0.2) * ang(0, -pi / 2 - 0.5, 0) * ang(0.7, 0, 0)
	local F = BusPlan.FILLER
	self.fill0 = cf(F.X + 1.35, F.Y - BusPlan.GROUND + 0.18, F.Z) * ang(0, pi / 2, 0) * ang(-0.1, 0, 0)
	self.nozzle = piece("Nozzle", self.rest, true)
	self.from = (P * cf(-1.82, 3.22, -0.3)).Position
	self.rope = Rope.new(m, GROUND, 15, 0.17, c(58, 50, 62))
	self.rope:lay(self.from, self.rest * Shapes.TAIL, 6.6)
	-- the little house
	local L = Shapes.LOO
	self.hinge = L * cf(-1.6, 0, -0.1)
	self.leaf = piece("LooDoor", self.hinge, true)
	self.moon = piece("Moon", self.hinge * cf(1.6, 4.3, 0.16))
	self.bulb = piece("Bulb", L * cf(0, 7.42, 1.5))
	-- bulbs that run along the arrow
	self.chase = {}
	for i, at in Shapes.bulbs() do
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Name = "ArrowBulb"
		still(b)
		b.CastShadow = false
		b.Size = Vector3.one * 0.62
		b.Material = Enum.Material.Neon
		b.Color = Shapes.AMBER
		b.CFrame = GROUND * at
		b.Parent = m
		self.chase[i] = b
	end
	-- moths round the light
	self.moths = {}
	for i = 1, 5 do
		self.moths[i] = piece("Moth", cf(Shapes.ROOF + v3(i, 11, 0)))
	end
	-- the name on the board
	local board = Instance.new("Part")
	board.Name = "Name"
	still(board)
	board.CastShadow = false
	board.Transparency = 1
	board.Size = v3(11.4, 2.6, 0.1)
	board.CFrame = GROUND * Shapes.SIGN * cf(0, Shapes.BOARD, 0.46)
	board.Parent = m
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 36
	gui.LightInfluence = 0
	gui.Brightness = 1.1
	gui.Adornee = board
	gui.Parent = board
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.FontFace = Font.new("rbxasset://fonts/families/DenkOne.json")
	text.TextScaled = true
	text.TextColor3 = c(255, 232, 190)
	text.Text = if Words.has("sign_station") then Words.get("sign_station") else ""
	text.Parent = gui
	-- light
	local function lamp(at: Vector3, range: number, power: number, col: Color3?, shadows: boolean?): PointLight
		local d = Instance.new("Part")
		d.Name = "Lamp"
		still(d)
		d.CastShadow = false
		d.Transparency = 1
		d.Size = Vector3.one * 0.2
		d.CFrame = GROUND * cf(at)
		d.Parent = m
		local l = Instance.new("PointLight")
		l.Color = col or WARM
		l.Range, l.Brightness, l.Shadows = range, power, shadows == true
		l.Parent = d
		table.insert(self.lamps, { l, power })
		return l
	end
	lamp(Shapes.ROOF + v3(-1.5, Shapes.UNDER - 2.2, 0), 30, 1.5, nil, true)
	lamp((P * cf(0, H, 2.6)).Position, 9, 0.7)
	self.looLight = lamp((L * cf(0, 6.6, 2.2)).Position, 13, 0.9)
	lamp((Shapes.SNACK * cf(-0.3, 3.6, 2.4)).Position, 11, 0.7)
	lamp((Shapes.SIGN * cf(0, 24, 5)).Position, 22, 0.8)
	-- what the puddles show
	self.under = piece("Under", cf(Shapes.ROOF))
	self.spots = {}
	local function spot(at: Vector3, y0: number, y1: number, wide: number, col: Color3)
		local p = piece("Spot", cf(at))
		if p then
			p.part.Color = col
			table.insert(self.spots, { p = p, x = at.X, z = at.Z, y0 = y0, y1 = y1, wide = wide })
		end
		return p
	end
	spot((P * cf(0, 0, 0.6)).Position, 5, 8, 1.7, c(255, 224, 190))
	self.wetBulb = spot((L * cf(0, 0, 1.5)).Position, 6.8, 7.8, 0.7, c(255, 200, 130))
	spot((Shapes.SNACK * cf(-0.3, 0, 0.3)).Position, 1.8, 6.2, 1.5, c(255, 176, 130))
	spot(Shapes.KIOSK - v3(5.8, 0, 0), 3, 6.9, 5, c(200, 150, 104))
	spot(Shapes.SIGN.Position, 22, 32, 4.4, c(255, 190, 120))
	-- the drips and the splash
	local drip = Instance.new("Part")
	drip.Name = "Drip"
	still(drip)
	drip.CastShadow = false
	drip.Transparency = 1
	drip.Size = Vector3.one * 0.3
	drip.CFrame = GROUND * cf(F.X + 0.5, F.Y - BusPlan.GROUND - 0.2, F.Z)
	drip.Parent = m
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(c(240, 176, 120), c(180, 120, 170))
	e.Size = NumberSequence.new(0.4, 0.16)
	e.Lifetime = NumberRange.new(0.5, 0.8)
	e.Speed = NumberRange.new(4, 8)
	e.SpreadAngle = Vector2.new(24, 24)
	e.EmissionDirection = Enum.NormalId.Right
	e.Acceleration = v3(0, -34, 0)
	e.Rate, e.Enabled = 60, false
	e.LightInfluence = 0.6
	e.Parent = drip
	self.drip = e
	self:adapt()
	self:write(true)
	Solid.add(m, GROUND, shapes.solid)
	return self
end

-- ---------------------------------------------------------------- what the glue calls
function Station.fill(self: any, k: number, on: boolean)
	local was = self.k
	self.k = clamp(k, 0, 1)
	if on ~= self.on then
		self.on = on
		if on then
			self.ring = math.max(self.ring, 0.35)
		end
	end
	if self.k >= FULL and was < FULL and self.seenFuel then
		self.ring, self.cheer = 1, 3
	end
	if not self.seenFuel then
		self.seenFuel, self.shown = true, self.k
	end
end
function Station.spill(self: any)
	local t = if kept then (kept :: Kept).pieces.Oil else nil
	if self.oil or not t then
		return
	end
	local p = t:Clone()
	still(p)
	p.CastShadow = false
	p.Reflectance = 0.16
	p.Size = v3(0.1, t.Size.Y, 0.1)
	p.Parent = self.model
	self.oil, self.oilSize = p, t.Size
	self.oilAt = cf(BusPlan.FILLER.X + 3.3, Shapes.TOP + 0.03, BusPlan.FILLER.Z + 0.6)
	self.drip.Enabled = true
	task.delay(1.6, function()
		if self.model.Parent then
			self.drip.Enabled = false
		end
	end)
end
function Station.loo(self: any, who: boolean | string)
	local d = self.door
	if who == "come" then
		d.to = 1
		return
	end
	self.busy = who == true
	if self.busy then
		-- in, and the door slams
		if d.k < 0.5 then
			d.v = 14
		end
		d.to = 0
		self.rattle = 0.5
	else
		d.to, d.wait = 1, 1.8
	end
	self.kit.sound(if self.busy then "places_door_shut" else "places_door_open", self:world(self.hinge).Position)
end
function Station.knock(self: any)
	self.rattle = 1
end

function Station.world(self: any, at: CFrame): CFrame
	return self.model:GetPivot() * GROUND * at
end

-- in the golden evening lamps are only a promise; in the dark they are all there is. The same rule as in Places/Kit/Live
function Station.adapt(self: any)
	local to = 1 - clamp((Lighting.Brightness - 0.7) / 1.7, 0, 1)
	if math.abs(to - self.dusk) < 0.01 then
		return
	end
	self.dusk = to
	for _, l in self.lamps do
		l[1].Brightness = l[2] * (0.3 + 0.7 * to) -- more, and the yellow side of the bus burns out
	end
	local col = Color3.new(0.78, 0.7, 0.6):Lerp(Color3.new(0.92, 0.72, 0.54), to)
	for _, p in self.shines do
		p.Color = col
	end
end

-- ---------------------------------------------------------------- the picture in the puddles
local function mirror(self: any)
	local cam = workspace.CurrentCamera
	if not cam or not self.under then
		return
	end
	local base = self.model:GetPivot() * GROUND
	local eye = base:PointToObjectSpace(cam.CFrame.Position)
	local far = (eye - Shapes.ROOF).Magnitude > NEAR or eye.Y < 0.5
	local y = eye.Y - PLATE
	local parts: { BasePart }, at: { CFrame } = {}, {}
	-- a point at height h is seen in the water where the line from the eye to its mirror picture meets the surface
	local function meet(x: number, z: number, h: number): Vector3
		local t = if far then 0 else y / (y + h)
		return v3(eye.X + (x - eye.X) * t, 0, eye.Z + (z - eye.Z) * t)
	end
	local u = self.under
	if far then
		if not self.dry then
			self.dry = true
			u.part.CFrame = base * cf(0, -60, 0)
			for _, s in self.spots do
				s.p.part.CFrame = base * cf(0, -60, 0)
			end
		end
		return
	end
	self.dry = false
	local h = Shapes.UNDER
	local t = y / (y + h)
	local p = meet(Shapes.ROOF.X, Shapes.ROOF.Z, h)
	u.part.Size = v3(u.size.X * t, u.size.Y, u.size.Z * t)
	table.insert(parts, u.part)
	table.insert(at, base * cf(p.X, PLATE + 0.012, p.Z))
	for i, s in self.spots do
		local a, b = meet(s.x, s.z, s.y0), meet(s.x, s.z, s.y1)
		local d = a - b
		local long = math.max(d.Magnitude, 0.05)
		local wide = s.wide * y / (y + (s.y0 + s.y1) / 2)
		s.p.part.Size = v3(wide * 2, 0.02, long * 1.15 + wide * 0.5)
		table.insert(parts, s.p.part)
		local mid = (a + b) / 2 + v3(0, PLATE + 0.018 + i * 0.003, 0)
		table.insert(at, base * (if d.Magnitude > 0.05 then CFrame.lookAt(mid, mid + d) else cf(mid)))
	end
	workspace:BulkMoveTo(parts, at, Enum.BulkMoveMode.FireCFrameChanged)
end

-- ---------------------------------------------------------------- moving
-- where everything that moves is now
function Station.write(self: any, _: boolean?)
	local base = self.model:GetPivot() * GROUND
	local t = self.t
	local function put(x: any, at: CFrame)
		if x then
			x.part.CFrame = base * at * x.off
		end
	end
	-- the needle is a nose that points along the smile
	local a = pi * (1.16 + 0.68 * clamp(self.shown, 0, 1.02))
	put(self.needle, self.face * cf(0, 0.2, 0.2) * ang(0, 0, a + (if self.on then sin(t * 31) * 0.02 else 0)))
	local lid = 1
	if self.blink < 0.14 then
		lid = math.max(0.12, math.abs(self.blink / 0.07 - 1))
	end
	lid = math.min(lid, 1 - 0.62 * self.happy)
	for i, e in self.eyes do
		if e then
			e.part.Size = v3(e.size.X * (1 + 0.2 * self.happy), e.size.Y * lid, e.size.Z)
			put(
				e,
				self.face
					* cf(if i == 1 then -0.5 else 0.5, 0.62 + 0.06 * self.happy, 0.1)
					* cf(self.gaze or Vector3.zero)
			)
		end
	end
	put(self.bell, Shapes.PUMP * cf(0, Shapes.HEAD + 2.05, 0.1) * ang(0, 0, sin(t * 34) * 0.3 * self.ring))
	-- the door of the little house
	local d = self.door
	local shake = if self.rattle > 0 then sin(t * 46) * 0.05 * self.rattle else 0
	local leaf = self.hinge * ang(0, -math.max(0, d.k) * 1.9 - math.max(shake, 0), 0)
	put(self.leaf, leaf)
	put(self.moon, leaf * cf(1.6, 4.3, 0.16))
	put(self.nozzle, self:grip())
	self.rope:draw(base)
	if self.oil then
		local k = self.oilK
		self.oil.Size = v3(self.oilSize.X * 3.6 * k, self.oilSize.Y, self.oilSize.Z * 3 * k)
		self.oil.CFrame = base * self.oilAt * ang(0, t * 0.02, 0)
	end
	for i, moth in self.moths do
		if moth then
			local q = t * (0.9 + i * 0.13) + i * 2.1
			local r = 2.6 + 1.6 * sin(q * 0.37 + i) + 0.4 * sin(q * 5.3)
			local at = Shapes.ROOF
				+ v3(cos(q) * r, Shapes.UNDER - 1.3 + 0.7 * sin(q * 1.7 + i) + 0.2 * sin(q * 7), sin(q) * r)
			put(moth, cf(at) * ang(0, -q, sin(t * 27 + i) * 0.7))
		end
	end
end

-- the nozzle on its way: up from its hook, over, and into the bus
function Station.grip(self: any): CFrame
	local k = self.out
	local s = k * k * (3 - 2 * k)
	local at = self.rest:Lerp(self.fill0, s)
	return at + v3(0, sin(s * pi) * 1.1, sin(s * pi) * 0.8)
end

function Station.step(self: any, dt: number)
	if not self.needle then
		return
	end
	dt = math.min(dt, 0.1)
	self.t += dt
	self.seen += dt
	if self.seen > 0.25 then
		self.seen = 0
		self:adapt()
	end
	self.shown += (self.k - self.shown) * (1 - exp(-dt * 5))
	self.ring = math.max(0, self.ring - dt * 0.6)
	self.cheer = math.max(0, (self.cheer or 0) - dt)
	self.happy += ((if self.cheer > 0 or (self.on and self.k >= FULL) then 1 else 0) - self.happy) * (1 - exp(-dt * 9))
	self.blink -= dt
	if self.blink < 0 then
		self.blink = 1.6 + (sin(self.t * 7.7) + 1) * 1.8
	end
	-- it looks at whoever stands in front of it, and at the hose while it works
	local cam = workspace.CurrentCamera
	if cam then
		local d = self:world(self.face):PointToObjectSpace(cam.CFrame.Position)
		local to = if d.Magnitude < 40 and d.Z > 0
			then v3(clamp(d.X / d.Magnitude, -1, 1) * 0.12, clamp(d.Y / d.Magnitude, -1, 1) * 0.08, 0)
			else Vector3.zero
		local was: Vector3 = self.gaze or Vector3.zero
		self.gaze = was:Lerp(to, 1 - exp(-dt * 4))
	end
	-- the smile lights up
	for i, b in self.beads do
		local lit = self.shown >= (i - 1) / 10 - 0.02
		if lit ~= b.lit then
			b.lit = lit
			b.part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			b.part.Color = if lit then c(255, 164, 84) else c(112, 66, 60)
		end
	end
	local warm = c(214, 176, 150):Lerp(c(255, 150, 140), self.happy)
	for _, q in self.cheeks do
		if q then
			q.part.Color = warm
		end
	end
	-- nozzle and hose
	local to = if self.on then 1 else 0
	if self.out ~= to then
		self.out = if to > self.out then math.min(1, self.out + dt / 0.5) else math.max(0, self.out - dt / 0.5)
	end
	local s = self.out
	self.rope:step(dt, self.from, self:grip() * Shapes.TAIL, 6.6 + 3.2 * s, self.on and self.k < 1)
	-- the little house
	local d = self.door
	if d.wait then
		d.wait -= dt
		if d.wait <= 0 then
			d.wait, d.to = nil, 0
		end
	end
	local h = math.min(dt, 0.03)
	d.v += ((d.to - d.k) * 120 - d.v * 13) * h
	d.k += d.v * h
	if d.k < 0 then
		d.k, d.v = 0, -d.v * 0.25
	end
	self.rattle = math.max(0, self.rattle - dt * 1.5)
	if self.busy ~= self.was then
		self.was = self.busy
		local col = if self.busy then c(255, 74, 52) else c(255, 206, 134)
		if self.bulb then
			self.bulb.part.Color = col
		end
		if self.wetBulb then
			self.wetBulb.part.Color = col
		end
		self.looLight.Color = if self.busy then c(255, 110, 84) else WARM
	end
	if self.moon then
		-- somebody hops in there
		self.moon.part.Color = if self.busy
			then c(255, 206, 140):Lerp(c(110, 78, 66), math.max(0, sin(self.t * 11)) ^ 3)
			else c(120, 92, 82)
	end
	if self.oil and self.oilK < 1 then
		self.oilK = math.min(1, self.oilK + dt * (1.05 - self.oilK) * 1.5)
	end
	-- light runs along the arrow
	local n = #self.chase
	local head = self.t * 9 % (n + 5)
	for i, b in self.chase do
		local near = clamp(1 - (head - i) / 4, 0, 1) * (if head >= i then 1 else 0)
		b.Color = c(150, 96, 66):Lerp(c(255, 204, 128), near)
	end
	self:write()
	mirror(self)
end

function Station.destroy(self: any)
	self.model:Destroy()
end

return Station
