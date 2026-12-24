--!strict
--[[ A hand lantern that throws its light forwards: you can see where somebody looks. season = whose light it is.
The body hangs from its ring and swings; the light goes exactly where the hand points.

  Lantern.load()                                 draws it once, yields
  local l = Lantern.new(season, parent, mine)     mine = your own: with your hand, and no beam in your face
  l:place(cframe)  l:on(true)  l:fall()  l:destroy() ]]
local Make = require(script.Parent.Make)
local Paint = require(script.Parent.Paint)
local Shape = require(script.Parent.Shape)

local Lantern = {}
Lantern.__index = Lantern

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local pi, sin, cos = math.pi, math.sin, math.cos
local hex = Make.hex

export type Lantern = typeof(setmetatable(
	{} :: {
		rig: Make.Rig,
		aim: BasePart,
		spot: SpotLight,
		glow: PointLight,
		flame: BasePart,
		flames: { BasePart },
		beams: { Beam },
		lit: boolean,
		mine: boolean,
		cf: CFrame,
		drop: number,
		last: Vector3,
		speed: Vector3,
		swing: Vector2,
		turn: Vector2,
		t: number,
		seed: number,
	},
	Lantern
))

local BRASS, COPPER, IRON = hex("E0A04A"), hex("B8663A"), hex("39343B")

local function body(p: Shape.Pens)
	local m = p("metal")
	Shape.turn(
		m,
		{ 0, -0.56, 0.34, -0.56, 0.42, -0.5, 0.42, -0.44, 0.3, -0.4, 0.3, -0.34, 0.22, -0.3, 0, -0.3 },
		20,
		nil,
		BRASS
	)
	Shape.turn(m, {
		0.36,
		0.28,
		0.42,
		0.3,
		0.41,
		0.36,
		0.3,
		0.42,
		0.2,
		0.58,
		0.18,
		0.66,
		0.25,
		0.68,
		0.24,
		0.74,
		0.08,
		0.82,
		0.05,
		0.9,
		0,
		0.92,
	}, 20, nil, BRASS)
	Shape.around(6, 0.23, function(at, a)
		m:box(V(0.05, 0.1, 0.03), 0.01, C(at + V(0, 0.5, 0)) * A(0, -a + pi / 2, 0) * A(0.5, 0, 0), IRON)
	end)
	Shape.around(4, 1, function(at)
		local function rib(r: number, y: number): Vector3
			return V(at.X * r, y, at.Z * r)
		end
		Shape.pipe(
			m,
			{ rib(0.32, -0.42), rib(0.42, -0.2), rib(0.45, 0), rib(0.38, 0.2), rib(0.36, 0.32) },
			0.028,
			6,
			COPPER,
			4
		)
		Shape.ball(m, 0.05, rib(0.42, -0.44), COPPER)
	end)
	Shape.ring(m, 0.45, 0.03, 22, nil, COPPER)
	-- the bow it hangs from
	Shape.pipe(m, {
		V(-0.4, 0.33, 0),
		V(-0.5, 0.62, 0),
		V(-0.36, 1.02, 0),
		V(0, 1.2, 0),
		V(0.36, 1.02, 0),
		V(0.5, 0.62, 0),
		V(0.4, 0.33, 0),
	}, 0.035, 7, IRON, 5)
	Shape.turn(
		p("wood"),
		{ 0.05, -0.16, 0.085, -0.12, 0.09, 0, 0.085, 0.12, 0.05, 0.16 },
		10,
		C(0, 1.2, 0) * A(0, 0, pi / 2),
		hex("8A4B2C")
	)
	Shape.turn(p("china"), { 0.12, -0.32, 0.125, -0.16, 0.1, -0.12, 0, -0.13 }, 14, nil, hex("F4E6C6"))
	Shape.pipe(
		p("china"),
		{ V(0.11, -0.16, 0.02), V(0.135, -0.2, 0.02), V(0.13, -0.27, 0.02) },
		0.024,
		6,
		hex("F4E6C6"),
		3
	)
end
local function glass(p: Shape.Pens)
	Shape.turn(p("glass"), { 0.28, -0.4, 0.38, -0.2, 0.41, 0, 0.35, 0.2, 0.3, 0.3 }, 22, nil, hex("FFE9C4"))
end
local function flameShape(p: Shape.Pens)
	Shape.turn(
		p("glow"),
		{ 0, -0.1, 0.05, -0.08, 0.075, -0.01, 0.055, 0.09, 0.02, 0.19, 0, 0.26 },
		12,
		nil,
		Color3.new(1, 1, 1)
	)
end
Lantern.flame = flameShape
-- a knitted sleeve and a mitten round the grip
local function hand(p: Shape.Pens)
	local wool, skin = hex("7E3A34"), hex("E0A97C")
	local cuff = p("cloth")
	Shape.pipe(
		cuff,
		{ V(0.12, 1.14, 0.12), V(0.36, 0.86, 0.36), V(0.74, 0.3, 0.72), V(1.25, -0.7, 1.2) },
		function(t: number): number
			return 0.19 + 0.1 * t + 0.01 * sin(t * 60)
		end,
		14,
		wool,
		8
	)
	Shape.pipe(cuff, { V(0.14, 1.12, 0.14), V(0.27, 0.97, 0.27) }, 0.23, 14, hex("E9D6AE"))
	local f = p("plain")
	f:blob(V(0.42, 0.34, 0.4), 2, C(0.03, 1.22, 0.02), skin)
	for i = 0, 3 do
		local x = -0.13 + i * 0.09
		Shape.pipe(
			f,
			{ V(x, 1.34, 0.1), V(x, 1.36, -0.08), V(x, 1.22, -0.17), V(x, 1.1, -0.08), V(x, 1.09, 0.03) },
			0.052,
			8,
			skin:Lerp(IRON, i * 0.04),
			4
		)
	end
	Shape.pipe(f, { V(0.2, 1.25, 0.08), V(0.19, 1.3, -0.08), V(0.08, 1.31, -0.18) }, 0.056, 8, skin, 4)
end

function Lantern.load()
	Shape.keep("lantern", body)
	Shape.keep("lantern glass", glass)
	Shape.keep("lantern hand", hand, { low = 0.8, high = 1.05, under = 0.25, grain = 0.02 })
	Shape.keep("flame", flameShape)
end

function Lantern.new(season: number, parent: Instance, mine: boolean?): Lantern
	local rig = Make.rig("Lantern", C(0, -500, 0), parent)
	local k = if mine then 0.62 else 1.15 -- your own is close to your eyes
	rig.mesh(nil, Shape.keep("lantern", body), nil, k)
	rig.mesh(nil, Shape.keep("lantern glass", glass), nil, k)
	if mine then
		rig.joint("hand", C(0, 1.2 * k, 0))
		rig.mesh("hand", Shape.keep("lantern hand", hand), nil, k)
	end
	rig.joint("flame", C(0, -0.1 * k, 0))
	local outer = rig.mesh("flame", Shape.keep("flame", flameShape), C(0, 0, 0), k * 1.25)[1]
	local inner = rig.mesh("flame", Shape.keep("flame", flameShape), C(0, -0.02 * k, 0), k * 0.7)[1]
	local flame: BasePart = outer or Make.part(rig.model, V(0.2, 0.3, 0.2), C(0, -500, 0), Paint.Flame[season], M.Neon)
	flame.Color = Paint.Flame[season]
	if inner then
		inner.Color = Paint.Flame[season]:Lerp(Color3.new(1, 1, 1), 0.7)
	end
	for _, d in rig.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
		end
	end
	local aim = Make.part(rig.model, V(0.05, 0.05, 0.05), C(0, -500, 0), Paint.Ink)
	aim.Transparency = 1
	aim.CastShadow = false
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = if mine then 80 else 62
	spot.Range = if mine then 50 else 40
	spot.Brightness = if mine then 1.3 else 0.85
	spot.Color = Paint.Glow[season]
	spot.Shadows = true
	spot.Parent = aim
	local glow = Instance.new("PointLight")
	glow.Range = if mine then 11 else 13
	glow.Brightness = if mine then 0.55 else 0.35
	glow.Color = Paint.Glow[season]
	glow.Parent = aim
	-- the light in the air: a few thin veils in each other, so that it has no edge
	local beams: { Beam } = {}
	if not mine then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		b.Position = V(0, -0.8, -11)
		a.Parent, b.Parent = aim, aim
		for i = 1, 5 do
			local n = Instance.new("Beam")
			n.Attachment0, n.Attachment1 = a, b
			n.Width0, n.Width1 = 0.1 + i * 0.06, 1 + i * 1.5
			n.FaceCamera = true
			n.LightEmission = 1
			n.LightInfluence = 0
			n.Segments = 1
			n.Color = ColorSequence.new(Paint.Glow[season])
			n.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.9),
				NumberSequenceKeypoint.new(0.4, 0.955),
				NumberSequenceKeypoint.new(1, 1),
			})
			n.Parent = aim
			table.insert(beams, n)
		end
	end
	return setmetatable({
		rig = rig,
		aim = aim :: BasePart,
		spot = spot,
		glow = glow,
		flame = flame,
		flames = { flame, inner } :: { BasePart },
		beams = beams,
		lit = true,
		mine = mine == true,
		cf = C(0, -500, 0),
		drop = 0,
		last = V(0, -500, 0),
		speed = Vector3.zero,
		swing = Vector2.zero,
		turn = Vector2.zero,
		t = os.clock(),
		seed = math.random() * 50,
	}, Lantern) :: Lantern
end

function Lantern.on(self: Lantern, on: boolean)
	self.lit = on
	self.spot.Enabled = on
	self.glow.Enabled = on
	for _, f in self.flames do
		f.Transparency = if on then 0 else 1
	end
	for _, n in self.beams do
		n.Enabled = on
	end
end

function Lantern.place(self: Lantern, cf: CFrame)
	self.cf = cf
	self.aim.CFrame = cf
	local now = os.clock()
	local dt = math.clamp(now - self.t, 0.001, 0.05)
	self.t = now
	-- a weight on a ring: it lags behind the hand and swings out
	local v = (cf.Position - self.last) / dt
	self.last = cf.Position
	if v.Magnitude > 60 then
		v = Vector3.zero
	end
	local push = cf:VectorToObjectSpace(v - self.speed)
	self.speed = self.speed:Lerp(v, math.min(1, dt * 10))
	local w = if self.mine then 0.35 else 1
	self.turn += (Vector2.new(push.Z, -push.X) * 1.1 * w - self.swing * 62 - self.turn * 3.4) * dt
	self.swing += self.turn * dt
	local sw = Vector2.new(math.clamp(self.swing.X, -0.6, 0.6), math.clamp(self.swing.Y, -0.6, 0.6))
	local _, yaw = cf:ToOrientation()
	local k = if self.mine then 0.62 else 1.15
	local top = V(0, 1.2 * k, 0)
	local upright = C(cf.Position) * A(0, yaw, 0)
	if self.mine then
		upright = cf * C(0.14, -0.14, -0.05) * A(0.05, 0, 0)
	end
	self.rig.base = upright * C(top) * A(sw.X, 0, sw.Y) * C(-top)
	self.rig.turn("body", CFrame.identity)
	if self.mine then
		self.rig.turn("hand", A(-sw.X * 0.85, 0, -sw.Y * 0.85))
	end
	-- the flame
	local n = now * 5 + self.seed
	local lean = math.noise(n * 0.7, 3.1)
	self.rig.turn("flame", A(lean * 0.5 - sw.X, 0, math.noise(n * 0.8, 8.2) * 0.5 - sw.Y))
	if self.lit then
		local live = 1 + math.noise(n, 0.4) * 0.22 + math.noise(n * 2.7, 5.4) * 0.12
		self.spot.Brightness = (if self.mine then 1.3 else 0.85) * live
	end
end

-- it falls out of the hand, goes out and lies there for a moment
function Lantern.fall(self: Lantern, floor: number, done: () -> ())
	local start = self.cf
	self.spot.Enabled = false
	for _, n in self.beams do
		n.Enabled = false
	end
	if self.mine then
		self.rig.turn("hand", C(0, -60, 0))
	end
	task.spawn(function()
		local t, height = 0, math.max(start.Y - floor - 0.5, 0.5)
		local time = math.sqrt(height / 24)
		local side = if math.random() < 0.5 then -1 else 1
		while t < 1.7 do
			t += task.wait()
			if not self.rig.model.Parent then
				return
			end
			local f = math.min(t / time, 1)
			local after = math.max(0, t - time)
			local bounce = math.abs(sin(after * 9)) * 0.5 * math.exp(-after * 5)
			local roll = (1 - math.exp(-after * 2.2)) * 1.5 -- it rolls away in a curve
			local at = start.Position
				- V(0, height * f * f - bounce, 0)
				+ (C() * A(0, select(2, start:ToOrientation()), 0)):VectorToWorldSpace(V(roll * side, 0, -roll * 0.6))
			self.rig.base = C(at)
				* A(0, select(2, start:ToOrientation()), 0)
				* A(0, 0, -side * (f * 1.55))
				* A(0, roll * 3 * side, 0)
			self.rig.turn("body", CFrame.identity)
			self.rig.turn("flame", CFrame.identity)
			self.aim.CFrame = C(at)
			self.glow.Brightness = math.max(0, 1.8 * (1 - t / 0.8)) * (0.7 + 0.3 * cos(t * 40))
			for _, p in self.flames do
				p.Transparency = math.clamp(t / 0.8, 0, 1)
			end
		end
		done()
	end)
end

function Lantern.destroy(self: Lantern)
	self.rig.model:Destroy()
end

return Lantern
