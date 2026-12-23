--!strict
-- Silver cloud-fish: they porpoise through the cloud tops, race a low fast hull and leap over its rail.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Env = require(script.Parent.Env)
local Fleet = require(script.Parent.Fleet)
local Fx = require(script.Parent.Fx)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local Notes = require(script.Parent.ui.Notes)
local Sfx = require(script.Parent.Kit.Sfx)
local ShipArt = require(script.Parent.ShipArt)
local ShipCarry = require(script.Parent.ShipCarry)

local V = Vector3.new
local V2 = Vector2.new
local C = Color3.fromRGB
local sin, cos, pi = math.sin, math.cos, math.pi

local FISH = 14 -- drawn; ten of them leap
local SILVER = C(222, 240, 255)

local Shoals = {}

type Fish = {
	part: MeshPart,
	meshOff: Vector3,
	baseSize: Vector3,
	off: Vector3,
	at: Vector3,
	last: Vector3,
	phase: number,
	size: number,
	side: number,
	gone: boolean,
}
type PooledFish = { part: MeshPart, meshOff: Vector3, baseSize: Vector3 }
type School = {
	home: Part,
	at: CFrame,
	fish: { Fish },
	t: number,
	seen: boolean,
	glint: ParticleEmitter,
	glintOn: boolean,
	shipId: string?,
	shipConn: RBXScriptConnection,
}
local schools: { [Instance]: School } = {}
local fishPool: { PooledFish } = {}
local HIDE_CF = CFrame.new(0, -500, 0)

-- Seven studs nose to tail: a deep silver flank, a slate back, a rose belly and a swept fork.
local function template(): MeshPart?
	return ShipArt.template("silverfish", function()
		local b = Mesh.new()
		local rings, cols = {}, {}
		local prof = {
			{ -3.4, 0.08, 0.1 },
			{ -2.8, 0.42, 0.62 },
			{ -1.6, 0.66, 1.16 },
			{ -0.2, 0.68, 1.3 },
			{ 1.3, 0.44, 0.86 },
			{ 2.4, 0.18, 0.36 },
			{ 2.8, 0.1, 0.3 },
		}
		for i, p in prof do
			rings[i] = Mesh.ring(CFrame.new(0, 0, p[1]), p[2], p[3], 12, 2)
			cols[i] = SILVER
		end
		b:loft(rings, cols)
		b:paint(function(p, _c)
			if p.Y > 0.5 then
				return C(38, 84, 158)
			end
			return if p.Y < -0.6 then C(255, 190, 176) else SILVER
		end)
		local side = CFrame.Angles(0, -pi / 2, 0)
		local fin = C(62, 120, 200)
		b:extrude({ V2(2.5, 0), V2(4.4, 1.9), V2(3.6, 0), V2(4.4, -1.9) }, 0.14, 0.04, side, fin)
		b:extrude({ V2(-1.2, 1.1), V2(0.9, 2.1), V2(1, 0.9) }, 0.12, 0.04, side, fin)
		for _, s in { -1, 1 } do
			b:blob(V(0.16, 0.2, 0.2), 1, CFrame.new(s * 0.46, 0.2, -2.55), C(24, 30, 52))
			b:extrude(
				{ V2(-1.2, 0), V2(0.4, 0), V2(1, 1.6) },
				0.1,
				0.03,
				CFrame.new(s * 0.6, -0.4, 0) * CFrame.Angles(0, 0, -s * 1.9) * side,
				fin
			)
		end
		return b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = "SilverFish" })
	end)
end

local folder = Instance.new("Folder")
folder.Name = "SilverFish"

local function put(f: Fish, cf: CFrame)
	f.part.CFrame = cf * CFrame.new(f.meshOff * f.size)
end

local function makePooledFish(t: MeshPart): PooledFish
	local part = Mesh.place(t, HIDE_CF, folder, 1)
	part.CastShadow = false
	part.Reflectance = 0.12
	part.Transparency = 1
	return {
		part = part,
		meshOff = (t:GetAttribute("Offset") :: Vector3?) or Vector3.zero,
		baseSize = t.Size,
	}
end

local function recycleFish(f: Fish)
	for _, child in f.part:GetChildren() do
		child:Destroy()
	end
	f.part.Transparency = 1
	f.part.Size = f.baseSize
	f.part.CFrame = HIDE_CF
	if #fishPool < FISH * 2 then
		table.insert(fishPool, { part = f.part, meshOff = f.meshOff, baseSize = f.baseSize })
	else
		f.part:Destroy()
	end
end

local function splash(at: Vector3, big: number)
	Fx.burst(V(at.X, Env.SeaLevel + 3, at.Z), {
		texture = "rbxasset://textures/particles/smoke_main.dds",
		color = C(255, 252, 246),
		color2 = C(250, 226, 222),
		n = 5,
		size = 5 * big,
		grow = 2,
		speed = 24 * big,
		life = 0.9,
		gravity = 18,
		alpha = 0.3,
		spread = 26,
		dir = Vector3.yAxis,
	})
end

local function glitter(at: Vector3, n: number, speed: number)
	Fx.burst(at, {
		color = C(255, 255, 255),
		color2 = C(176, 220, 255),
		n = n,
		size = 1.5,
		speed = speed,
		life = 0.8,
		gravity = 22,
		light = 0.9,
	})
end

local function add(home: Instance)
	if not home:IsA("Part") or schools[home] then
		return
	end
	task.spawn(function()
		local t = template()
		if not t or not home.Parent then
			return
		end
		local a = Instance.new("Attachment")
		a.Position = V(0, -2, 0)
		a.Parent = home
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(C(255, 255, 255), C(180, 224, 255))
		e.LightEmission = 0.9
		e.LightInfluence = 0
		e.Rate = 44
		e.Lifetime = NumberRange.new(0.6, 1.4)
		e.Speed = NumberRange.new(4, 16)
		e.SpreadAngle = V2(80, 80)
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, 5.5),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Shape = Enum.ParticleEmitterShape.Box
		e.Parent = home
		home.Size = V(56, 2, 56)
		local s: School = {
			home = home,
			at = home.CFrame,
			fish = {},
			t = 0,
			seen = false,
			glint = e,
			glintOn = true,
			shipId = home:GetAttribute("Ship") :: string?,
			shipConn = nil :: any,
		}
		s.shipConn = home:GetAttributeChangedSignal("Ship"):Connect(function()
			local v = home:GetAttribute("Ship")
			s.shipId = if type(v) == "string" then v else nil
		end)
		for i = 1, FISH do
			local size = 1.45 + (i * 0.37 % 1) * 0.6
			local angle, r = i * 2.4, 6 + (i * 0.61 % 1) * 24
			local off = V(cos(angle) * r, 0, sin(angle) * r)
			local at = home.CFrame:PointToWorldSpace(off)
			local pooled = table.remove(fishPool) or makePooledFish(t)
			local part = pooled.part
			part.Size = pooled.baseSize * size
			part.CFrame = CFrame.new(at.X, -400, at.Z)
			part.Transparency = 0
			table.insert(s.fish, {
				part = part,
				meshOff = pooled.meshOff,
				baseSize = pooled.baseSize,
				off = off,
				at = at,
				last = at,
				phase = i * 0.37 % 1,
				size = size,
				side = if i % 2 == 0 then 1 else -1,
				gone = false,
			})
		end
		schools[home] = s
	end)
end

local function drop(home: Instance)
	local s = schools[home]
	if not s then
		return
	end
	schools[home] = nil
	s.shipConn:Disconnect()
	-- What is left dives back under.
	for _, f in s.fish do
		if not f.gone then
			splash(f.at, 0.7)
			recycleFish(f)
		end
	end
end

local function step(s: School, dt: number)
	s.t += dt
	local id = s.shipId
	local pose = if id then (ShipCarry.read(id)) else nil
	for i, f in s.fish do
		if f.gone then
			continue
		end
		local rate = if pose then 0.95 else 0.5
		local p = (s.t * rate + f.phase) % 1
		local up = if p < 0.7 then sin(p / 0.7 * pi) else -sin((p - 0.7) / 0.3 * pi) * 0.4
		local goal: Vector3
		if pose then
			-- Off either bow, near enough to see the eye.
			local rank = (i - 1) // 2
			local flat = CFrame.lookAlong(pose.Position, V(pose.LookVector.X, 0, pose.LookVector.Z))
			goal = flat:PointToWorldSpace(V(f.side * (15 + rank % 3 * 6), 0, -34 + rank * 7 - (p - 0.3) * 10))
		else
			-- The school rolls slowly round its middle.
			local ring = CFrame.Angles(0, s.t * 0.5, 0) * f.off
			goal = s.at:PointToWorldSpace(ring)
		end
		local k = 1 - math.exp(-dt * (if pose then 5 else 8))
		local flatAt = V(f.at.X, 0, f.at.Z):Lerp(V(goal.X, 0, goal.Z), k)
		local at = V(flatAt.X, Env.SeaLevel + 1 + up * (if pose then 15 else 14), flatAt.Z)
		local dir = at - f.last
		f.at = at
		if dir.Magnitude > 0.02 then
			put(f, CFrame.lookAlong(at, dir) * CFrame.Angles(0, sin(s.t * 14 + i) * 0.16, 0))
		end
		f.last = at
	end
end

-- Nearest shoal nobody else is riding.
function Shoals.near(at: Vector3, range: number): Vector3?
	local best, found = range, nil :: Vector3?
	for _, s in schools do
		local d = s.at.Position - at
		local flat = V(d.X, 0, d.Z).Magnitude
		if flat < best and s.shipId == nil then
			best, found = flat, s.at.Position
		end
	end
	return found
end

-- One fish leaves the cloud, arcs over the rail and lands on the planks.
local function fin(payload: any)
	local id = tostring(payload.shipId)
	local n, of = tonumber(payload.n) or 1, tonumber(payload.of) or 10
	local pose = (ShipCarry.read(id))
	if not pose then
		return
	end
	local pick: Fish? = nil
	for home, s in schools do
		if home:GetAttribute("Ship") == id then
			local side = if n % 2 == 0 then 1 else -1
			for _, f in s.fish do
				if not f.gone and (not pick or f.side == side) then
					pick = f
					if f.side == side then
						break
					end
				end
			end
		end
	end
	if not pick then
		return
	end
	local f = pick
	f.gone = true
	local mine = id == ShipCarry.ownId() or id == ShipCarry.getAttachedShipId()
	local last = n >= of
	local from = pose:PointToObjectSpace(f.at)
	local land = V(-f.side * 2.5, 3.2, -4 + (n % 4) * 3.5)
	local high = if last then 17 else 9
	local time = if last then 1.05 else 0.72
	local size = f.size
	if last then
		f.size = size * 1.5
		f.part.Size *= 1.5
	end
	splash(f.at, 1)
	local trail = Instance.new("Trail")
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V(0, 0.9, 1), V(0, -0.9, 1)
	a0.Parent, a1.Parent = f.part, f.part
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(C(255, 255, 255), C(150, 206, 255))
	trail.LightEmission = 0.7
	trail.Lifetime = 0.35
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0.1)
	trail.Parent = f.part
	local t, prev = 0, f.at
	Fx.job(function(dt)
		t += dt
		local k = math.min(1, t / time)
		local now = (ShipCarry.read(id)) or pose
		local at = now:PointToWorldSpace(from:Lerp(land, k)) + V(0, sin(k * pi) * high, 0)
		local dir = at - prev
		if dir.Magnitude > 0.02 then
			put(f, CFrame.lookAlong(at, dir) * CFrame.Angles(0, sin(t * 26) * 0.3, 0))
		end
		prev = at
		if k < 1 then
			return true
		end
		recycleFish(f)
		glitter(at, if last then 40 else 10, if last then 34 else 15)
		Sfx.play("tally", { step = n - 1, at = if mine then nil else at, vol = if mine then 1.6 else 0.6 })
		Sfx.play("splat", { at = at, vol = 0.25, pitch = 1.8 })
		if mine then
			Motion.shake(if last then 0.3 else 0.08)
			if last then
				Motion.kickFov(5)
			end
		end
		return false
	end)
end

local function ended(payload: any)
	if payload.shipId ~= ShipCarry.ownId() then
		return
	end
	local landed, value = tonumber(payload.landed) or 0, tonumber(payload.value) or 0
	task.delay(if payload.whole then 1.1 else 0.5, function()
		if payload.whole then
			Fleet.cheer(2.4)
			Sfx.play("reward")
			Notes.say(string.format("The whole shoal! %d gleam of silver", value), C(190, 226, 255))
		else
			Notes.say(
				string
					.format("%d silver fish aboard, %d gleam", landed, value)
					:gsub("^1 silver fish", "One silver fish"),
				C(190, 226, 255)
			)
		end
	end)
end

function Shoals.start()
	folder.Parent = Workspace
	Fx.onFin = fin
	Fx.onShoalEnd = ended
	task.spawn(function()
		local list = Workspace:WaitForChild("Shoals", 30)
		if not list then
			return
		end
		list.ChildAdded:Connect(add)
		list.ChildRemoved:Connect(drop)
		for _, c in list:GetChildren() do
			add(c)
		end
	end)
	-- Build the fish mesh and a full school pool behind the title so a shoal appearing mid-flight never stalls.
	task.spawn(function()
		local t = template()
		if not t then
			return
		end
		while #fishPool < FISH do
			table.insert(fishPool, makePooledFish(t))
			task.wait()
		end
	end)
	RunService.PreRender:Connect(function(dt)
		if next(schools) == nil then
			return
		end
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		for _, s in schools do
			if s.shipId or (s.at.Position - eye).Magnitude < 1100 then
				step(s, dt)
			end
			local wantGlint = s.shipId == nil
			if s.glintOn ~= wantGlint then
				s.glintOn = wantGlint
				s.glint.Enabled = wantGlint
			end
		end
	end)
end

return Shoals
