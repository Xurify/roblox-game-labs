--!strict
--!native
--[[ Foam: everything white on the water, and the light on it. The collar round the hull, the wave the nose pushes, the wake,
spray, and the way the sun takes over the water. ]]
local Road = script.Parent.Parent.Road
local Carve = require(Road.Kit.Carve)
local Mesh = require(Road.Kit.Mesh)
local Pictures = require(script.Parent.Pictures)

local Foam = {}
Foam.__index = Foam
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local clamp, sin = math.clamp, math.sin
local WHITE = c(246, 250, 250)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function seq(list: { { number } }): NumberSequence
	local k = {}
	for i, q in list do
		k[i] = NumberSequenceKeypoint.new(q[1], q[2])
	end
	return NumberSequence.new(k)
end

local function emitter(parent: Instance, at: CFrame, size: Vector3, name: string): (Part, ParticleEmitter)
	local p = Carve.part(parent, size, at, WHITE)
	p.Transparency = 1
	p.CastShadow = false
	p.Name = name
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Color = ColorSequence.new(c(244, 250, 252))
	e.LightInfluence = 0.7
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rate = 0
	e.Parent = p
	return p, e
end

local function beam(parent: Instance, name: string, image: Content?): (Beam, Attachment, Attachment)
	local p = Carve.part(parent, Vector3.one * 0.2, CFrame.identity, WHITE)
	p.Transparency = 1
	p.Name = name
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	local m = Instance.new("Beam")
	m.Attachment0, m.Attachment1 = a, b
	m.Segments = 14
	m.FaceCamera = false
	m.TextureMode = Enum.TextureMode.Static
	if image then
		(m :: any).TextureContent = image
	end
	m.Parent = p
	return m, a, b
end

function Foam.new(parent: Instance, bus: any, lace: Content?): any
	local folder = Instance.new("Folder")
	folder.Name = "Foam"
	folder.Parent = parent
	local s = bus.shell and bus.shell.outer
	local self: any = setmetatable({ folder = folder, collars = {}, bows = {}, time = 0 }, Foam)
	-- a point beside the hull: a along its outline, off studs away from it
	local function hull(a: number, off: number): Vector3
		if s then
			local p, n = s:at(a, -0.2)
			local flat = v3(n.X, 0, n.Z).Unit
			return v3(p.X, 0, p.Z) + flat * off
		end
		return v3(0, 0, 0)
	end
	if s then
		-- foam like cotton wool: three rings of lumps that breathe against each other
		-- a round lump is 320 triangles, and beyond about 35 of them the engine refuses the mesh (too many normals)
		local n = 34
		for k = 1, 3 do
			local b = Mesh.new()
			local rng = Random.new(k * 7)
			for i = 0, n - 1 do
				local a = s.total * (i + (k - 1) / 3) / n
				local size = rng:NextNumber(0.9, 1.7) + (if i % 5 == 0 then 0.5 else 0)
				local p = hull(a, 2.55 + rng:NextNumber(0, 0.9) + (k - 1) * 0.35)
				b:blob(v3(size * 1.8, size * 0.62, size * 1.8), 2, cf(p) * ang(0, rng:NextNumber(0, 6), 0), WHITE)
			end
			b:shade({ low = 0.92, high = 1.04, under = 0.08, grain = 0, tint = c(150, 190, 206) })
			local p = b:build({ smooth = 180, name = "Collar" })
			if p then
				p.CastShadow = false
				p.Parent = folder
				table.insert(self.collars, { part = p, size = p.Size, offset = p:GetAttribute("Offset") })
			end
		end
		-- the wave the nose pushes: lumps that pile up in the middle and roll off to both sides
		local best, front = 0, 1e9
		for i = 0, 400 do
			local p = hull(s.total * i / 400, 0)
			if math.abs(p.X) < 1 and p.Z < front then
				front, best = p.Z, s.total * i / 400
			end
		end
		for k = 1, 2 do
			local b = Mesh.new()
			local rng = Random.new(k * 13)
			for i = 0, 21 do
				local t = i / 21 * 2 - 1 + rng:NextNumber(-0.02, 0.02)
				local a = (best + t * s.total * 0.155) % s.total
				local h = (1 - math.abs(t) ^ 1.7) * 1.25 + 0.35
				for row = 0, 2 do
					local size = (rng:NextNumber(1, 1.5) - row * 0.2) * (0.6 + h * 0.5)
					local p = hull(a, 2.3 + row * 0.85 + rng:NextNumber(-0.2, 0.4))
					b:blob(
						v3(size * 2, size, size * 2),
						if row == 1 then 2 else 1,
						cf(p + v3(0, h * (0.62 - row * 0.3), 0)) * ang(0, rng:NextNumber(0, 6), 0),
						WHITE
					)
				end
			end
			b:shade({ low = 0.84, high = 1.04, under = 0.08, grain = 0, tint = c(130, 176, 196) })
			local p = b:build({ smooth = 180, name = "Bow" })
			if p then
				p.CastShadow = false
				p.Parent = folder
				table.insert(self.bows, { part = p, size = p.Size, offset = p:GetAttribute("Offset") })
			end
		end
	end
	-- the wake: a churned lane behind, and two arms that open
	self.wakes = {}
	for i, w in { { 0, 0, 10, 24, 130 }, { -9, -0.2, 3, 11, 150 }, { 9, 0.2, 3, 11, 150 } } do
		local m, a, z = beam(folder, "Wake" .. i, lace)
		m.Width0, m.Width1 = w[3], w[4]
		m.TextureLength = 26
		m.LightEmission, m.LightInfluence = 0.1, 0.9
		m.Color = ColorSequence.new(WHITE)
		m.Transparency = seq({ { 0, 0.1 }, { 0.4, 0.4 }, { 1, 1 } })
		-- lies flat: its X axis (the surface) looks up
		local dir = ang(0, w[2], 0) * v3(0, 0, 1)
		local at = v3(w[1], 0, 23)
		a.CFrame = CFrame.fromMatrix(at, dir, dir:Cross(Vector3.yAxis))
		z.CFrame = CFrame.fromMatrix(at + dir * w[5], dir, dir:Cross(Vector3.yAxis))
		table.insert(self.wakes, m)
	end
	-- spray at the nose and at the wheels
	self.spray = {}
	for _, x in { -1, 1 } do
		local _, e = emitter(folder, cf(x * 9.4, 0, -24) * ang(-0.5, x * -0.9, 0), v3(2, 0.4, 7), "Spray")
		e.EmissionDirection = Enum.NormalId.Top
		e.Size = seq({ { 0, 0.5 }, { 0.4, 1.7 }, { 1, 2.6 } })
		e.Transparency = seq({ { 0, 0.35 }, { 0.5, 0.65 }, { 1, 1 } })
		e.Speed = NumberRange.new(7, 13)
		e.SpreadAngle = Vector2.new(24, 24)
		e.Acceleration = v3(0, -26, 16)
		e.Lifetime = NumberRange.new(0.6, 1)
		table.insert(self.spray, e)
	end
	-- the sun's way over the water, and the one beam of light through the clouds
	local glints, soft, ray = Pictures.glints(), Pictures.soft(), Pictures.ray()
	local m, a, z = beam(folder, "Glitter", glints)
	m.Width0, m.Width1 = 26, 330
	-- long: seen this flat, a short picture is blurred to one tone and shows its edges
	m.TextureLength = 360
	m.LightEmission, m.LightInfluence = 1, 0
	m.Color = ColorSequence.new(c(255, 232, 190))
	m.Segments = 20
	self.glitter, self.g0, self.g1 = m, a, z
	local disc = Carve.part(folder, v3(300, 0.05, 210), CFrame.identity, WHITE)
	disc.Transparency = 1
	disc.CastShadow = false
	local d = Carve.decal(disc, Enum.NormalId.Top, soft, c(255, 236, 200))
	self.disc, self.pool = disc, d
	self.rays = {}
	for i = 1, 3 do
		local r, from, to = beam(folder, "Ray" .. i, ray)
		r.FaceCamera = true
		r.TextureMode = Enum.TextureMode.Stretch
		r.TextureLength = 1
		r.TextureSpeed = 0
		r.LightEmission, r.LightInfluence = 0.9, 0
		r.Color = ColorSequence.new(c(255, 234, 196))
		r.Width0, r.Width1 = 40 + i * 14, 100 + i * 34
		table.insert(self.rays, { beam = r, from = from, to = to, x = (i - 2) * 46, phase = i * 2.1 })
	end
	return self
end

function Foam.step(
	self: any,
	dt: number,
	y: number,
	swims: number,
	speed: number,
	yaw: CFrame,
	sun: Vector3?,
	wild: number,
	bright: number
)
	self.time += dt
	local t = self.time
	local go = clamp(speed / 46, 0, 1.3)
	-- how deep the hull or the wheels are in it: at the ford only the wheels
	local ford = clamp((y + 2.2) / 0.5, 0, 1) * (1 - swims)
	local hull = clamp((swims - 0.35) / 0.4, 0, 1)
	for i, q in self.collars do
		local breath = 1 + sin(t * (1.1 + i * 0.3) + i * 2) * 0.012
		local high = math.max(0.05, hull * (1 + sin(t * 2.2 + i * 3) * 0.14 + go * 0.3))
		q.part.Size = q.size * v3(breath, high, breath)
		q.part.CFrame = cf(0, y + 0.12, 0) * cf(q.offset * v3(breath, high, breath))
		q.part.Transparency = if hull > 0.03 then 0.04 else 1
	end
	for i, bow in self.bows do
		local k = hull * clamp(go, 0, 1)
		local h = math.max(0.05, k * (1 + sin(t * 5.3 + i * 2.6) * 0.16 + sin(t * 3.1 + i) * 0.1) + wild * 0.5)
		local wide = 1 + sin(t * 4.1 + i * 3.1) * 0.01
		bow.part.Size = bow.size * v3(wide, h, wide)
		bow.part.CFrame = cf(0, y, 0) * cf(bow.offset * v3(wide, h, wide))
		bow.part.Transparency = if k > 0.05 then 0.04 else 1
	end
	for i, w in self.wakes do
		w.Enabled = (hull > 0.05 or ford > 0.3) and go > 0.05
		local p = w.Parent :: BasePart
		p.CFrame = cf(0, y + 0.3 + i * 0.02, 0)
		w.TextureSpeed = -speed / 26
		w.LocalTransparencyModifier = 1 - math.max(hull, ford * 0.7) * clamp(go * 1.4, 0, 1)
	end
	for i, e in self.spray do
		local p = e.Parent :: BasePart
		local x = if i == 1 then -1 else 1
		p.CFrame = cf(x * 9.6, y + 0.2, if ford > 0.5 then -13 else -22) * ang(-0.45, 0, x * -0.6)
		e.Rate = (hull * 26 + ford * 60) * go + wild * 30
	end
	-- light
	local dir = yaw * (sun or v3(0.3, 0.5, -0.8))
	local flat = v3(dir.X, 0, dir.Z).Unit
	local across = flat:Cross(Vector3.yAxis)
	self.glitter.Enabled = sun ~= nil and bright > 0.1
	for _, r in self.rays do
		r.beam.Enabled = self.glitter.Enabled
	end
	self.disc.CFrame = cf(0, y + 0.4, 0) * CFrame.lookAt(flat * 330, flat * 340)
	if self.pool then
		self.pool.Transparency = 1 - 0.5 * bright * (if sun then 1 else 0)
	end
	if self.glitter.Enabled then
		local p = self.glitter.Parent :: BasePart
		p.CFrame = cf(0, y + 0.5, 0)
		self.g0.CFrame = CFrame.fromMatrix(flat * 44, flat, across)
		self.g1.CFrame = CFrame.fromMatrix(flat * 760, flat, across)
		self.glitter.TextureSpeed = -0.012 - speed / 360 * 0.7
		local s = 0.5 + sin(t * 2.7) * 0.06
		self.glitter.Transparency =
			seq({ { 0, 1 }, { 0.16, 1 - s * bright }, { 0.55, 1 - s * 0.8 * bright }, { 1, 1 } })
		for _, r in self.rays do
			local base = flat * 330 + across * r.x
			r.from.CFrame = cf(base + flat * 190 + across * r.x * 0.4 + v3(0, 620, 0))
			r.to.CFrame = cf(base + v3(0, y, 0))
			local k = (0.2 + sin(t * 0.35 + r.phase) * 0.06) * bright
			r.beam.Transparency = seq({ { 0, 1 }, { 0.45, 1 - k }, { 0.8, 1 - k * 0.8 }, { 1, 1 } })
		end
	end
end

return Foam
