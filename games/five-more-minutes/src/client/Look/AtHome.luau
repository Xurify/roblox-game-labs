--!strict
--[[ What every thing does in your room. One small function each: where it is at time t (from the middle of the floor), and
what it does besides. More than one of a kind makes it bigger.
  AtHome.prepare()            the shelves
  AtHome.set(counts)          { [id] = how many }, everybody's who is here
  AtHome.step(t, dt)
  AtHome.bring(id, from, seconds)     the new one flies in from a place in the world to its own
  AtHome.where(id) -> Vector3 ]]
local Look = script.Parent
local Make = require(Look.Make)
local Room = require(Look.Room)
local Things = require(Look.Things)

local AtHome = {}

type Here = { model: Model, n: number, scale: number, born: number, from: CFrame?, t0: number, length: number }
local here: { [string]: Here } = {}
local counts: { [string]: number } = {}

local C, A, V = CFrame.new, CFrame.Angles, Vector3.new
local rgb = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos

local function emitter(p: BasePart, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = p
	return e
end

-- round the walls, always forwards
local function track(s: number): CFrame
	local w, d, z0 = 12.9, 19, -1
	local whole = 2 * (w * 2 + d)
	s %= whole
	local function side(a: Vector3, b: Vector3, k: number): CFrame
		return CFrame.lookAt(a:Lerp(b, k), b + (b - a))
	end
	local p = { V(-w, 0, z0 - d / 2), V(w, 0, z0 - d / 2), V(w, 0, z0 + d / 2), V(-w, 0, z0 + d / 2) }
	for i = 1, 4 do
		local a, b = p[i], p[i % 4 + 1]
		local l = (b - a).Magnitude
		if s < l then
			return side(a, b, s / l)
		end
		s -= l
	end
	return CFrame.identity
end

local where: { [string]: (number, number) -> CFrame } = {
	sock = function(t)
		local s = t * 0.5
		local inch = (s % 1) ^ 2 + math.floor(s)
		local x = (inch * 0.9) % 16
		return C(-12.2, 1.1 + math.abs(sin(s * pi)) * 0.35, 7 - x) * A(sin(s * pi) * 0.1, 0, 0)
	end,
	button = function(t)
		local x = 5.4 * sin(t * 0.35)
		return C(3 + x, 1.7, 9.6) * A(0, 0, -x / 1.7)
	end,
	sheep = function(t)
		local k = (t / 3.4) % 1
		if k < 0.5 then
			local j = k * 2
			return C(-6 + 12 * j, 1.5 + sin(j * pi) * 5.4, 0.4) * A(sin(j * pi * 2) * 0.35, -pi / 2, 0)
		end
		local j = k * 2 - 1
		return C(6 * cos(j * pi), 1.5 + math.abs(sin(j * pi * 5)) * 0.35, 0.4 + sin(j * pi) * 3.3)
			* A(0, pi / 2 + (0.5 - j) * -2, 0)
	end,
	sea = function(t)
		return C(-13.6, 7, -1) * A(sin(t * 1.1) * 0.09, 0, cos(t * 0.8) * 0.09)
	end,
	cloud = function(t)
		return C(11.4 + sin(t * 0.4) * 0.5, 7.4 + sin(t * 0.9) * 0.25, -9.4)
	end,
	teapot = function(t)
		return C(-12.7, 7.95, -6.4) * A(0, 0, -0.25 - math.max(0, sin(t * 0.7)) * 0.5)
	end,
	moon = function(t)
		return C(3.4 + sin(t * 0.23) * 1.2, 10.4 + sin(t * 0.6) * 0.3, -6)
			* A(0, sin(t * 0.3) * 0.4, sin(t * 0.7) * 0.08)
	end,
	door = function()
		return C(-10.6, 3.6, -10.6) * A(0, pi + 0.25, 0)
	end,
	whale = function(t)
		local a = -t * 0.42
		return C(cos(a) * 6.4, 9.6 + sin(t * 0.8) * 0.5, -1 + sin(a) * 4.6)
			* A(0, -a, 0.12)
			* A(sin(t * 1.4) * 0.07, 0, 0)
	end,
	train = function(t)
		return track(t * 4.2) + V(0, 1.1, 0)
	end,
	sun = function(t)
		return C(8.2, 7.6 + sin(t * 0.3) * 0.5, -9.6) * A(0, pi, sin(t * 0.5) * 0.06)
	end,
	tree = function(t)
		return C(-9.9, 9.3, -5.2) * A(sin(t * 0.7) * 0.03, t * 0.05, cos(t * 0.6) * 0.03)
	end,
	rainbow = function()
		return C(12.6, 1.5, -10.6) * A(0, 0, 0) -- along the wall behind the bed
	end,
	clock = function()
		return C(13.4, 3.6, -4.6) * A(0, pi / 2, 0)
	end,
	light = function()
		return C(4.4, 1.1, -7.2)
	end,
}
-- once, when it moves in
local moveIn: { [string]: (Model, BasePart) -> () } = {
	cloud = function(_, root)
		local a = Instance.new("Part") -- the rain comes out of its whole belly
		a.Size = V(4, 0.2, 2.4)
		a.Transparency = 1
		Make.quiet(a)
		a.CastShadow = false
		Make.weld(root.Parent :: Model, a, C(0, -0.8, 0))
		emitter(a, {
			Color = ColorSequence.new(rgb(170, 210, 255)),
			Size = NumberSequence.new(0.16),
			Lifetime = NumberRange.new(0.75),
			Rate = 34,
			Speed = NumberRange.new(7),
			EmissionDirection = Enum.NormalId.Bottom,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			LightEmission = 0.4,
		})
	end,
	teapot = function(m, root)
		local a = Instance.new("Attachment")
		a.Position = V(2.4, 0.8, 0)
		a.Parent = root
		local e = emitter(root, {
			Color = ColorSequence.new(rgb(255, 232, 150)),
			Size = NumberSequence.new(0.35, 0),
			Lifetime = NumberRange.new(2, 3),
			Rate = 9,
			Speed = NumberRange.new(1.4),
			Acceleration = V(0, -2.2, 0),
			SpreadAngle = Vector2.new(20, 20),
			LightEmission = 1,
		})
		e.Parent = a
		m:SetAttribute("Pours", true)
	end,
	door = function(_, root)
		emitter(root, {
			Color = ColorSequence.new(rgb(220, 220, 255)),
			Size = NumberSequence.new(0.22, 0),
			Lifetime = NumberRange.new(3, 5),
			Rate = 5,
			Speed = NumberRange.new(0.8),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(50, 50),
			LightEmission = 1,
		})
	end,
	tree = function(_, root)
		emitter(root, {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(rgb(140, 200, 150)),
			Size = NumberSequence.new(0.3),
			Lifetime = NumberRange.new(4),
			Rate = 2,
			Speed = NumberRange.new(1),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(40, 40),
			Acceleration = V(0, -0.6, 0),
		})
	end,
	rainbow = function(m, root)
		local colours = {
			rgb(226, 92, 92),
			rgb(240, 160, 84),
			rgb(248, 222, 116),
			rgb(120, 196, 130),
			rgb(96, 156, 220),
			rgb(156, 116, 204),
		}
		for i, c in colours do
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			-- red outside, violet inside: each one a smaller arch
			a.CFrame = C(-0.6 - i * 0.55, 0.6, 0) * A(0, 0, pi / 2)
			b.CFrame = C(-24.6 + i * 0.55, 0.6, 0) * A(0, 0, pi / 2)
			a.Parent, b.Parent = root, root
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a, b
			beam.CurveSize0, beam.CurveSize1 = 15 - i * 0.55, -15 + i * 0.55
			beam.FaceCamera = true
			beam.Segments = 40
			beam.Width0, beam.Width1 = 0.6, 0.6
			beam.Color = ColorSequence.new(c)
			beam.LightEmission = 0.15
			beam.LightInfluence = 0
			beam.Transparency = NumberSequence.new(0.35)
			beam.Parent = m
		end
	end,
	sea = function(_, root)
		local l = Make.light(root, rgb(110, 200, 255), 0.9, 12)
		l.Name = "Ripple"
	end,
}

function AtHome.prepare()
	Make.shape("shelf", "wood", function(b)
		b:box(V(2.9, 0.26, 3.6), 0.08, C(0, 0, 0), rgb(224, 156, 104))
		for _, q in { -1.3, 1.3 } do
			b:tube({ V(-1.3, -1.2, q), V(-0.4, -0.7, q), V(0.9, -0.1, q) }, 0.13, 8, rgb(224, 156, 104))
		end
	end, 40, 3)
end

local shelves: { Instance } = {}
local function shelf(x: number, y: number, z: number)
	local p = Make.copy("shelf", Room.at(x, y, z), Room.folder)
	if not p then
		return
	end
	table.insert(shelves, p)
end

local function size(n: number): number
	return 1 + 0.3 * math.min(n - 1, 3)
end

local function place(id: string, t: number): CFrame
	return Room.at(0, 0, 0) * where[id](t, 0)
end

function AtHome.where(id: string): Vector3
	return place(id, os.clock()).Position
end

function AtHome.set(new: { [string]: number })
	if #shelves == 0 then
		shelf(-13.6, 5.5, -1)
		shelf(-13.2, 6.3, -6.4)
	end
	counts = new
	for id, h in here do
		if not new[id] then
			h.model:Destroy()
			here[id] = nil
		end
	end
	for id, n in new do
		local old = here[id]
		local h: Here
		if old then
			h = old
		else
			local m = Things.build(id)
			local fn = moveIn[id]
			if fn then
				fn(m, m.PrimaryPart :: BasePart)
			end
			for _, l in m:GetDescendants() do -- one lamp stays the light of this room, even with everything in it
				if l:IsA("PointLight") then
					l.Brightness *= 0.35
				end
			end
			m.Parent = Room.folder
			h = { model = m, n = n, scale = size(n), born = os.clock(), from = nil, t0 = 0, length = 0 } :: Here
		end
		here[id] = h
		h.n = n
	end
end

function AtHome.bring(id: string, from: CFrame, seconds: number)
	local h = here[id]
	if h then
		h.from, h.t0, h.length = from, os.clock(), seconds
	end
end

function AtHome.step(_: number, dt: number)
	if not Room.folder.Parent then
		return
	end
	local t = os.clock()
	for id, h in here do
		h.scale += (size(h.n) - h.scale) * math.min(1, dt * 2)
		Make.scale(h.model, h.scale)
		local cf = place(id, t)
		local from = h.from
		if from then
			local k = (t - h.t0) / h.length
			if k >= 1 then
				h.from = nil
			else
				k = k * k * (3 - 2 * k)
				local up = V(0, math.sin(k * pi) * 3, 0)
				cf = from:Lerp(cf, k) + up
			end
		end
		Make.move(h.model, cf)
		if id == "clock" then
			local hand = h.model:FindFirstChild("Hand")
			local w = hand and hand:FindFirstChildOfClass("Weld")
			if w then
				local off, k = (hand :: BasePart):GetAttribute("Offset") :: Vector3, h.model:GetScale()
				w.C0 = C(0, 2.1 * k, -0.98 * k) * A(0, 0, t * 0.9) * CFrame.new(off * k)
			end
		elseif id == "sea" then
			local l = (h.model.PrimaryPart :: BasePart):FindFirstChild("Ripple") :: PointLight?
			if l then
				l.Brightness = 0.35 + 0.14 * sin(t * 2.3) + 0.08 * sin(t * 3.7)
			end
		end
	end
	local plant = Room.plant
	if plant then -- it grows as long as the cloud rains on it
		local c = counts.cloud or 0
		local want = 1 + math.min(c, 4) * 0.45
		local now = plant:GetScale()
		Make.scale(plant, now + (want - now) * math.min(1, dt * 0.25))
	end
end

return AtHome
