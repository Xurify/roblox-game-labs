--!strict
-- Small change: puffs, sparks, rings, flashes, tracers. Everything is pooled and nothing lingers.
local Client = script.Parent.Parent
local Mesh = require(Client.Kit.Mesh)
local Look = require(Client.World.Look)
local Air = require(Client.World.Air)

local v3 = Vector3.new
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local GLINT = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local Spark = {}
local folder = Instance.new("Folder")
folder.Name = "Sparks"
folder.Parent = workspace
Spark.folder = folder

local function fade(a: number, b: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a),
		NumberSequenceKeypoint.new(0.5, a + (1 - a) * 0.35),
		NumberSequenceKeypoint.new(1, b),
	})
end

local KIND: { [string]: { tex: string, props: { [string]: any } } } = {
	ember = {
		tex = GLINT,
		props = {
			Color = ColorSequence.new(Look.Amber, Look.Blood),
			Size = NumberSequence.new(0.55, 0),
			Lifetime = NumberRange.new(0.25, 0.7),
			Speed = NumberRange.new(10, 30),
			Acceleration = v3(0, -38, 0),
			Drag = 2,
			LightEmission = 1,
		},
	},
	blood = {
		tex = SMOKE,
		props = {
			Color = ColorSequence.new(Color3.fromHex("C22F1C"), Color3.fromHex("5E140F")),
			Size = NumberSequence.new(0.9, 0.15),
			Lifetime = NumberRange.new(0.3, 0.75),
			Speed = NumberRange.new(9, 24),
			Acceleration = v3(0, -60, 0),
			LightInfluence = 0.6,
		},
	},
	dust = {
		tex = SMOKE,
		props = {
			Color = ColorSequence.new(Color3.fromHex("7F9A8C"), Look.Teal),
			Size = NumberSequence.new(1.6, 5),
			Transparency = fade(0.45, 1),
			Lifetime = NumberRange.new(0.5, 1.2),
			Speed = NumberRange.new(4, 13),
			Drag = 4,
			LightInfluence = 0.8,
		},
	},
	leaf = {
		tex = GLINT,
		props = {
			Color = ColorSequence.new(Color3.fromHex("5E8C54"), Color3.fromHex("2F5A46")),
			Size = NumberSequence.new(0.9, 0.5),
			Lifetime = NumberRange.new(1, 2.4),
			Speed = NumberRange.new(12, 34),
			Acceleration = v3(0, -16, 0),
			Drag = 2.4,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-260, 260),
			LightInfluence = 0.4,
		},
	},
	glow = {
		tex = GLINT,
		props = {
			Color = ColorSequence.new(Look.Glow),
			Size = NumberSequence.new(0.8, 0),
			Lifetime = NumberRange.new(0.5, 1.3),
			Speed = NumberRange.new(3, 11),
			Acceleration = v3(0, 7, 0),
			Drag = 2,
			LightEmission = 1,
		},
	},
	fire = {
		tex = FIRE,
		props = {
			Color = ColorSequence.new(Color3.fromHex("FFD28A"), Look.Blood),
			Size = NumberSequence.new(1.4, 4.4),
			Transparency = fade(0.2, 1),
			Lifetime = NumberRange.new(0.3, 0.65),
			Speed = NumberRange.new(12, 34),
			Drag = 2,
			LightEmission = 0.9,
			Rotation = NumberRange.new(0, 360),
		},
	},
}

type Puff = { part: Part, e: ParticleEmitter }
local pools: { [string]: { Puff } } = {}
local turn: { [string]: number } = {}

local function blank(name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = v3(1, 1, 1)
	return p
end

for kind, k in KIND do
	pools[kind] = {}
	turn[kind] = 0
	for i = 1, 5 do
		local part = blank(kind)
		part.Parent = folder
		local e = Air.emit(part, k.tex, k.props)
		e.Rate = 0
		e.SpreadAngle = Vector2.new(180, 180)
		pools[kind][i] = { part = part, e = e }
	end
end

-- at may carry a direction: with a spread below 180 the puff leaves along its up vector.
function Spark.puff(kind: string, at: Vector3 | CFrame, count: number, size: number?, spread: number?, color: Color3?)
	local pool = pools[kind]
	turn[kind] = turn[kind] % #pool + 1
	local p = pool[turn[kind]]
	p.part.CFrame = if typeof(at) == "CFrame" then at else CFrame.new(at)
	local s = size or 0.5
	p.part.Size = v3(s, s, s)
	p.e.SpreadAngle = Vector2.new(spread or 180, spread or 180)
	if color then
		p.e.Color = ColorSequence.new(color)
	end
	p.e:Emit(count)
end

-- Lights that blink once.
local lamps: { { part: Part, l: PointLight, t: number, time: number, b: number } } = {}
for i = 1, 5 do
	local part = blank("Flash")
	part.Parent = folder
	local l = Instance.new("PointLight")
	l.Brightness = 0
	l.Shadows = false
	l.Parent = part
	lamps[i] = { part = part, l = l, t = 1, time = 1, b = 0 }
end
local lampTurn = 0
function Spark.flash(at: Vector3, color: Color3, brightness: number, range: number, time: number)
	lampTurn = lampTurn % #lamps + 1
	local f = lamps[lampTurn]
	f.part.Position = at
	f.l.Color, f.l.Range = color, range
	f.t, f.time, f.b = 0, time, brightness
end

-- Flat ring that runs along the ground.
-- The band grows with the ring, so one that runs far is cut from a thinner hoop: at 42 studs the wide one is a
-- six stud sheet of light.
local hoops: { [boolean]: MeshPart } = {}
local function hoop(far: boolean): MeshPart?
	if not hoops[far] then
		local b = Mesh.new()
		local inner = if far then 0.965 else 0.86
		local mid = (inner + 1) / 2
		b:lathe({
			Vector2.new(inner, 0),
			Vector2.new(mid, 0.03),
			Vector2.new(1, 0),
			Vector2.new(mid, -0.03),
			Vector2.new(inner, 0),
		}, 40, CFrame.identity, Color3.new(1, 1, 1), true)
		local made = b:build({ material = Enum.Material.Neon, name = "Ring" })
		if made then
			hoops[far] = made
		end
	end
	return hoops[far]
end
function Spark.warm()
	hoop(false)
	hoop(true)
end
local rings: { { part: MeshPart, far: boolean, t: number, time: number, from: number, to: number, a: number } } = {}
local ringPool: { [boolean]: { MeshPart } } = { [false] = {}, [true] = {} }
function Spark.ring(at: Vector3, from: number, to: number, time: number, color: Color3, alpha: number?)
	if #rings > 14 then
		return
	end
	local far = math.max(from, to) > 14
	local pool = ringPool[far]
	local part: MeshPart? = table.remove(pool)
	if not part then
		local base = hoop(far)
		if not base then
			return
		end
		local cloned = base:Clone()
		cloned.Anchored = true
		cloned.CanCollide, cloned.CanQuery, cloned.CanTouch, cloned.CastShadow = false, false, false, false
		cloned.Parent = folder
		part = cloned
	end
	local p = part :: MeshPart
	p.Color = color
	p.Position = at
	p.Size = v3(from * 2, 0.2, from * 2)
	p.Transparency = alpha or 0.25
	table.insert(rings, { part = p, far = far, t = 0, time = time, from = from, to = to, a = alpha or 0.25 })
end

-- Bolts in flight.
type Bolt = { part: Part, from: Vector3, to: Vector3, t: number, time: number, hit: (() -> ())? }
local bolts: { Bolt } = {}
local spare: { Part } = {}
function Spark.bolt(from: Vector3, to: Vector3, color: Color3, hit: (() -> ())?, thick: number?)
	local way = to - from
	if way.Magnitude < 1 or #bolts > 60 then
		return
	end
	local part = table.remove(spare)
	if not part then
		local p = blank("Bolt")
		p.Transparency = 0
		p.Material = Enum.Material.Neon
		p.Shape = Enum.PartType.Cylinder
		p.Parent = folder
		part = p
	end
	local b = part :: Part
	local w = thick or 0.13
	b.Size = v3(math.min(6, way.Magnitude * 0.4), w, w)
	b.Color = color
	table.insert(
		bolts,
		{ part = b, from = from, to = to, t = 0, time = math.max(0.035, way.Magnitude / 420), hit = hit }
	)
end

function Spark.step(dt: number)
	for _, f in lamps do
		if f.t < f.time then
			f.t += dt
			local k = math.max(0, 1 - f.t / f.time)
			f.l.Brightness = f.b * k * k
		end
	end
	if #rings > 0 then
		local cam = workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position * v3(1, 0, 1) else Vector3.zero
		for i = #rings, 1, -1 do
			local r = rings[i]
			r.t += dt
			local k = math.min(1, r.t / r.time)
			local e = 1 - (1 - k) ^ 3
			local w = (r.from + (r.to - r.from) * e) * 2
			r.part.Size = v3(w, 0.35, w)
			-- A wide band running past the lens must not flood the picture.
			local gap = math.abs((v3(r.part.Position.X, 0, r.part.Position.Z) - eye).Magnitude - w / 2)
			local thin = if w > 24 then 0.7 * math.clamp(1 - (gap - 8) / 12, 0, 1) else 0
			r.part.Transparency = math.max(r.a + (1 - r.a) * k * k, thin)
			if k >= 1 then
				r.part.Transparency = 1
				r.part.CFrame = CFrame.new(0, -400, 0)
				local pool = ringPool[r.far]
				if #pool < 16 then
					table.insert(pool, r.part)
				else
					r.part:Destroy()
				end
				table.remove(rings, i)
			end
		end
	end
	for i = #bolts, 1, -1 do
		local b = bolts[i]
		b.t += dt
		local k = b.t / b.time
		if k >= 1 then
			b.part.CFrame = CFrame.new(0, -400, 0)
			table.insert(spare, b.part)
			table.remove(bolts, i)
			if b.hit then
				b.hit()
			end
		else
			local at = b.from:Lerp(b.to, k)
			b.part.CFrame = CFrame.lookAt(at, b.to) * CFrame.Angles(0, math.pi / 2, 0)
		end
	end
end

return Spark
