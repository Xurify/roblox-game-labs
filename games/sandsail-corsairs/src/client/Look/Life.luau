--!strict
-- Life: everything that moves without the player. Walkers striding past the colossus, a file of pack
-- beetles, gliding rays, wind-blown sand. All of it exists only on this client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Ink = require(script.Parent.Ink)
local Walkers = require(script.Parent.Walkers)

local Life = {}
local V, C, K = Vector3.new, Color3.fromRGB, Ink.C

local function beetle(col: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		b:blob(V(1.7, 1.25, 2.3), 2, CFrame.new(0, 2.1, 0.2), col)
		b:blob(V(1.05, 0.85, 0.9), 1, CFrame.new(0, 1.8, -2.3), K.plumDeep)
		b:tube({ V(0, 2.2, -2.8), V(0, 3, -3.7), V(0, 4.1, -3.5) }, function(t: number)
			return 0.36 * (1 - t) + 0.04
		end, 6, K.bone)
		b:box(V(0.14, 0.2, 4.2), 0.04, CFrame.new(0, 3.32, 0.4), K.ink)
		for _, side in { -1, 1 } do
			b:blob(V(0.24, 0.3, 0.2), 1, CFrame.new(side * 0.7, 2.15, -2.95), K.cream)
			-- packs and rolled carpets
			b:box(
				V(0.9, 1.3, 1.9),
				0.25,
				CFrame.new(side * 1.75, 2.4, 0.5) * CFrame.Angles(0, 0, side * 0.2),
				K.woodPale
			)
			b:box(
				V(0.95, 0.3, 1.95),
				0.08,
				CFrame.new(side * 1.77, 2.55, 0.5) * CFrame.Angles(0, 0, side * 0.2),
				K.cream
			)
		end
		b:tube({ V(-1.7, 3.7, 0.9), V(0, 4, 0.9), V(1.7, 3.7, 0.9) }, 0.42, 7, K.coral)
		b:tube({ V(-1.5, 3.6, 1.9), V(0, 3.8, 1.9), V(1.5, 3.6, 1.9) }, 0.36, 7, K.saffron)
		return Ink.done(b, { line = 0.13, name = "Beetle" })
	end
end

local function beetleLegs(): MeshPart?
	local b = Mesh.new()
	for i = -1, 1 do
		for _, side in { -1, 1 } do
			local z = i * 1.3
			b:tube(
				{ V(side * 0.9, 1.7, z), V(side * 2.3, 2.3, z + i * 0.4), V(side * 2.9, 0, z + i * 0.7) },
				0.2,
				5,
				K.ink
			)
		end
	end
	return Ink.done(b, { line = 0, name = "BeetleLegs" })
end

local function ray(): MeshPart?
	local b = Mesh.new()
	b:blob(V(1, 0.55, 2.6), 1, nil, K.cream)
	b:tube({ V(0, 0, 2.2), V(0, 0.3, 5), V(0, 0, 8) }, function(t: number)
		return 0.22 * (1 - t) + 0.03
	end, 5, K.ink)
	return Ink.done(b, { line = 0.16, name = "Ray" })
end

local function wing(): MeshPart?
	local b = Mesh.new()
	local top, tip = K.coral, K.cream
	for _, up in { 1, -1 } do
		local y = 0.08 * up
		local a = b:vert(V(0.4, y, -2.2), top)
		local c = b:vert(V(5.8, y, 0.2), tip)
		local d = b:vert(V(2.2, y, 0.9), top)
		local e = b:vert(V(0.4, y, 1.9), top)
		if up == 1 then
			b:quad(a, e, d, c)
		else
			b:quad(a, c, d, e)
		end
	end
	return Ink.done(b, { line = 0.16, name = "Wing", flat = true })
end

function Life.jobs(): { [string]: () -> MeshPart? }
	return {
		beetleA = beetle(K.teal),
		beetleB = beetle(K.indigo),
		beetleLegs = beetleLegs,
		ray = ray,
		wing = wing,
	}
end

-- A walker pacing along a line and back, always riding the sand.
local function patrol(from: Vector3, to: Vector3, speed: number, start: number): (number) -> CFrame?
	local span = (to - from).Magnitude
	local dir = (to - from).Unit
	local heading = math.atan2(dir.X, dir.Z)
	local at = start * span
	local y: number? = nil
	return function(dt)
		at += speed * dt
		if at > span then
			at -= span
			y = nil
		end
		local p = from + dir * at
		local want = Dunes.ride(p.X, p.Z, heading, 40) + 21
		local cur = if y then y + (want - y) * math.min(1, dt * 1.5) else want
		y = cur
		return CFrame.new(p.X, cur, p.Z) * CFrame.Angles(0, heading + math.pi, 0)
	end
end

local function offsetOf(t: MeshPart, k: number): Vector3
	local o = t:GetAttribute("Offset")
	return if typeof(o) == "Vector3" then o * k else Vector3.zero
end

function Life.start(t: { [string]: MeshPart })
	local folder = Instance.new("Folder")
	folder.Name = "Life"
	folder.Parent = workspace

	-- traffic past the colossus
	Walkers.ambient("escort", { Guns = 2 }, patrol(V(322, 0, -520), V(322, 0, 560), 13, 0.36))
	Walkers.ambient("caravan", { Guns = 0 }, patrol(V(800, 0, 700), V(800, 0, -700), 9, 0.32))

	-- moored neighbours: they leave when a real captain takes the berth
	local moored = {
		{ berth = 2, sail = "sail_jade", sails = 5, guns = 3, legs = 1, hull = 1 },
		{ berth = 3, sail = "sail_crimson", sails = 1, guns = 2, legs = 6, hull = 5 },
		{ berth = 4, sail = "sail_indigo", sails = 10, guns = 4, legs = 1, hull = 1 },
	}
	for _, m in moored do
		local z = Layout.Berths[m.berth]
		local at = CFrame.new(Layout.BerthX, 6, z) * CFrame.Angles(0, -math.pi / 2, 0)
		local acc, gone = 0, false
		Walkers.ambient("corsair", {
			SailId = m.sail,
			Sails = m.sails,
			Guns = m.guns,
			Legs = m.legs,
			HullTier = m.hull,
			Hold = 4,
		}, function(dt)
			acc += dt
			if acc > 1 then
				acc = 0
				local ships = workspace:FindFirstChild("Ships")
				for _, ship in if ships then ships:GetChildren() else {} do
					local deck = ship:FindFirstChild("Deck")
					if deck and deck:IsA("BasePart") and (deck.Position - at.Position).Magnitude < 40 then
						gone = true
					end
				end
			end
			return if gone then nil else at
		end)
	end

	local movers: { (number, number, Vector3) -> () } = {}

	-- pack beetles in file below the terrace
	local beetleA: MeshPart?, beetleB: MeshPart?, legsT: MeshPart? = t.beetleA, t.beetleB, t.beetleLegs
	if beetleA and beetleB and legsT then
		for i = 1, 6 do
			local shell = Mesh.place(if i % 2 == 0 then beetleA else beetleB, CFrame.identity, folder, 1.25)
			local legs = Mesh.place(legsT, CFrame.identity, folder, 1.25)
			local so = offsetOf(beetleA, 1.25)
			local lo = offsetOf(legsT, 1.25)
			local s = 150 - i * 11.5
			table.insert(movers, function(now: number, dt: number, eye: Vector3)
				if eye.X > 1400 then
					return
				end
				s += dt * 7
				if s > 420 then
					s = -420
				end
				local z = s
				local x = 142 + math.sin(z * 0.018) * 16
				local x2 = 142 + math.sin((z + 1) * 0.018) * 16
				local y = Dunes.height(x, z)
				local y2 = Dunes.height(x2 + 0, z + 2)
				local cf = CFrame.lookAt(V(x, y, z), V(x2, (y + y2) / 2, z + 1))
				local gait = now * 9 + i
				shell.CFrame = cf
					* CFrame.new(0, math.abs(math.sin(gait)) * 0.35, 0)
					* CFrame.Angles(math.sin(gait) * 0.05, 0, math.cos(gait) * 0.07)
					* CFrame.new(so)
				legs.CFrame = cf * CFrame.Angles(0, math.sin(gait) * 0.16, 0) * CFrame.new(lo)
			end)
		end
	end

	-- sky rays wheel around the crown
	local rayT: MeshPart?, wingT: MeshPart? = t.ray, t.wing
	if rayT and wingT then
		for i = 1, 7 do
			local k = 1.1 + (i % 3) * 0.35
			local body = Mesh.place(rayT, CFrame.identity, folder, k)
			local wl = Mesh.place(wingT, CFrame.identity, folder, k)
			local wr = Mesh.place(wingT, CFrame.identity, folder, k)
			for _, p in { body, wl, wr } do
				p.CastShadow = false
			end
			local bo = offsetOf(rayT, k)
			local wo = offsetOf(wingT, k)
			local r = 78 + i * 13
			local h = 92 + (i * 37 % 50)
			local w = 0.12 + (i % 4) * 0.018
			table.insert(movers, function(now: number, _dt: number, eye: Vector3)
				if eye.X > 1400 then
					return
				end
				local a = now * w + i * 0.7
				local p = V(395 + math.cos(a) * r, h + math.sin(now * 0.6 + i) * 6, math.sin(a) * r * 1.3)
				local n = V(395 + math.cos(a + 0.05) * r, h, math.sin(a + 0.05) * r * 1.3)
				local cf = CFrame.lookAt(p, V(n.X, p.Y, n.Z)) * CFrame.Angles(0, 0, -0.22)
				local beat = math.sin(now * (2.6 + (i % 3) * 0.4) + i * 2)
				local flap = (if math.sin(now * 0.5 + i) > -0.2 then beat * 0.5 else 0.12) + 0.08
				body.CFrame = cf * CFrame.new(bo)
				wr.CFrame = cf * CFrame.Angles(0, 0, flap) * CFrame.new(wo)
				-- the left wing is the right one turned over, so one mesh serves both
				wl.CFrame = cf * CFrame.Angles(0, 0, math.pi - flap) * CFrame.new(wo)
			end)
		end
	end

	-- out at sea a pack train crosses the dunes near whoever is looking, always a few hundred studs off
	if beetleA and beetleB and legsT then
		local k = 2.6
		local train: { { shell: MeshPart, legs: MeshPart } } = {}
		for i = 1, 6 do
			table.insert(train, {
				shell = Mesh.place(if i % 2 == 0 then beetleA else beetleB, CFrame.identity, folder, k),
				legs = Mesh.place(legsT, CFrame.identity, folder, k),
			})
		end
		local so, lo = offsetOf(beetleA, k), offsetOf(legsT, k)
		local lead, dir = V(0, -500, 0), V(0, 0, 1)
		table.insert(movers, function(now: number, dt: number, eye: Vector3)
			if eye.X < 1500 then
				return
			end
			if ((lead - eye) * V(1, 0, 1)).Magnitude > 560 then
				local a = now * 1.7
				local out = V(math.cos(a), 0, math.sin(a))
				dir = V(-out.Z, 0, out.X)
				lead = V(eye.X, 0, eye.Z) + out * 230 - dir * 330
			end
			lead += dir * dt * 11
			for i, b in train do
				local p = lead - dir * ((i - 1) * 24)
				local side = V(-dir.Z, 0, dir.X) * math.sin((p.X + p.Z) * 0.02) * 10
				local q = p + dir * 3
				local y, y2 = (Dunes.height(p.X + side.X, p.Z + side.Z)), (Dunes.height(q.X + side.X, q.Z + side.Z))
				local cf = CFrame.lookAt(V(p.X, y, p.Z) + side, V(q.X, y2, q.Z) + side)
				local gait = now * 7 + i
				b.shell.CFrame = cf
					* CFrame.new(0, math.abs(math.sin(gait)) * 0.6, 0)
					* CFrame.Angles(math.sin(gait) * 0.05, 0, math.cos(gait) * 0.06)
					* CFrame.new(so)
				b.legs.CFrame = cf * CFrame.Angles(0, math.sin(gait) * 0.16, 0) * CFrame.new(lo)
			end
		end)
	end

	-- dust devils: two thin columns that wander the open sand
	for i = 1, 2 do
		local foot = Instance.new("Part")
		foot.Anchored = true
		foot.CanCollide = false
		foot.CanQuery = false
		foot.CanTouch = false
		foot.Transparency = 1
		foot.Size = V(5, 1, 5)
		foot.Position = V(0, -500, 0)
		foot.Parent = folder
		local d = Instance.new("ParticleEmitter")
		d.Texture = "rbxasset://textures/particles/smoke_main.dds"
		d.Color = ColorSequence.new(C(255, 206, 156), C(236, 150, 116))
		d.LightInfluence = 0
		d.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 3),
			NumberSequenceKeypoint.new(0.6, 8),
			NumberSequenceKeypoint.new(1, 17),
		})
		d.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.6, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		d.Lifetime = NumberRange.new(3, 3.6)
		d.Rate = 16
		d.Speed = NumberRange.new(17, 21)
		d.SpreadAngle = Vector2.new(4, 4)
		d.RotSpeed = NumberRange.new(160, 240)
		d.Rotation = NumberRange.new(0, 360)
		d.Parent = foot
		local at = V(0, -500, 0)
		local enabled = false
		d.Enabled = false
		table.insert(movers, function(now: number, dt: number, eye: Vector3)
			local want = eye.X > 1500
			if want ~= enabled then
				enabled = want
				d.Enabled = want
			end
			if not want then
				return
			end
			if ((at - eye) * V(1, 0, 1)).Magnitude > 460 then
				local a = now * 2.3 + i * 2.6
				at = V(eye.X + math.cos(a) * 300, 0, eye.Z + math.sin(a) * 300)
			end
			local w = now * 0.21 + i * 2
			at += V(math.cos(w), 0, math.sin(w * 1.3)) * dt * 13
			foot.CFrame = CFrame.new(at.X, (Dunes.height(at.X, at.Z)) + 1, at.Z)
		end)
	end

	-- wind: low ribbons of sand sliding over the crests around the camera
	local wind = Instance.new("Part")
	wind.Anchored = true
	wind.CanCollide = false
	wind.CanQuery = false
	wind.CanTouch = false
	wind.Transparency = 1
	wind.Size = V(300, 1, 300)
	wind.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(C(255, 220, 178))
	e.LightInfluence = 0
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 3),
		NumberSequenceKeypoint.new(1, 9),
	})
	e.Squash = NumberSequence.new(-1.6)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(3, 5)
	e.Rate = 16
	e.Speed = NumberRange.new(0)
	e.Acceleration = V(-5, 0.3, 7)
	e.Rotation = NumberRange.new(-8, 8)
	e.Parent = wind
	local windAcc = 0
	table.insert(movers, function(_now: number, dt: number, eye: Vector3)
		windAcc += dt
		if windAcc < 0.1 then
			return
		end
		windAcc = 0
		local cam = workspace.CurrentCamera
		if cam then
			local p = eye + cam.CFrame.LookVector * V(1, 0, 1) * 140
			wind.CFrame = CFrame.new(p.X, Dunes.height(p.X, p.Z) + 2, p.Z)
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local now = os.clock()
		local eye = cam.CFrame.Position
		for _, m in movers do
			m(now, dt, eye)
		end
	end)
end

return Life
