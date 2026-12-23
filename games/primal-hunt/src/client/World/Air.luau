--!strict
-- Everything that moves when nothing is happening: mist, fireflies, leaves, birds, falling water.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Look = require(script.Parent.Look)

local Air = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local birds: { { l: MeshPart, r: MeshPart, body: MeshPart, a: number, k: number } } = {}
local bursts: { { parts: { MeshPart }, at: Vector3, t0: number, seed: number } } = {}
local wing: MeshPart?, breast: MeshPart?
local leaves: Part?
local root: Instance

local function anchor(at: Vector3, size: Vector3, name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Transparency = 1
	part.Size = size
	part.Position = at
	part.Parent = root
	return part
end

local function emit(at: BasePart, texture: string, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = at
	return e
end
Air.emit = emit

local function mist(at: Vector3, spread: number)
	emit(anchor(at, Vector3.new(spread, 2, spread), "Mist"), SMOKE, {
		Color = ColorSequence.new(Look.Fog),
		Size = NumberSequence.new(20, 34),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.8),
			NumberSequenceKeypoint.new(0.7, 0.83),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(11, 16),
		Rate = 1,
		Speed = NumberRange.new(0.5, 1.4),
		SpreadAngle = Vector2.new(80, 80),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-4, 4),
		LightInfluence = 0.7,
		LightEmission = 0.1,
	}):Emit(3)
end

local function fireflies(at: Vector3, spread: number, warm: boolean)
	emit(anchor(at, Vector3.new(spread, 7, spread), "Fireflies"), SPARK, {
		Color = ColorSequence.new(if warm then Look.Amber else Look.Glow),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, 0.42),
			NumberSequenceKeypoint.new(0.5, 0.12),
			NumberSequenceKeypoint.new(0.7, 0.42),
			NumberSequenceKeypoint.new(1, 0),
		}),
		LightEmission = 1,
		LightInfluence = 0,
		Lifetime = NumberRange.new(4, 7),
		Rate = 3,
		Speed = NumberRange.new(0.6, 2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0.2, 0.15, 0),
	}):Emit(8)
end

local function waterfall(top: Vector3, fall: number, width: number, run: Vector3)
	local a, b = anchor(top, Vector3.one, "Spill"), anchor(top + run - Vector3.new(0, fall, 0), Vector3.one, "Pool")
	for i = 1, 3 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0, (i - 2) * width * 0.28)
		a1.Position = Vector3.new(0, 0, (i - 2) * width * 0.34)
		a0.Orientation, a1.Orientation = Vector3.new(0, 0, 0), Vector3.new(0, 0, -90)
		a0.Parent, a1.Parent = a, b
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = SMOKE
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = 14 + i * 5
		beam.TextureSpeed = 1.1 + i * 0.35
		beam.Width0, beam.Width1 = width * 0.6, width * 0.95
		beam.CurveSize0, beam.CurveSize1 = 7, 4
		beam.Color = ColorSequence.new(Color3.fromHex("D9F3EA"), Look.Fog)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.2, 0.15),
			NumberSequenceKeypoint.new(1, 0.35),
		})
		beam.LightEmission = 0.25
		beam.LightInfluence = 0.6
		beam.FaceCamera = true
		beam.Segments = 14
		beam.Parent = a
	end
	emit(b, SMOKE, {
		Color = ColorSequence.new(Color3.fromHex("D9F3EA")),
		Size = NumberSequence.new(5, 13),
		Transparency = NumberSequence.new(0.75, 1),
		Lifetime = NumberRange.new(1.4, 2.6),
		Rate = 5,
		Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(50, 50),
		Rotation = NumberRange.new(0, 360),
	})
end

local function wingMesh(): MeshPart?
	local b = Mesh.new()
	b:extrude({
		Vector2.new(0, 0.5),
		Vector2.new(0, -0.6),
		Vector2.new(1.6, -0.35),
		Vector2.new(3.4, -1),
		Vector2.new(2.6, 0.1),
		Vector2.new(1.5, 0.8),
	}, 0.08, 0.02, CFrame.Angles(math.pi / 2, 0, 0), Color3.fromHex("14302F"))
	return b:build({ name = "Wing" })
end

local function breastMesh(): MeshPart?
	local b = Mesh.new()
	b:blob(Vector3.new(0.7, 0.6, 2.2), 1, nil, Color3.fromHex("14302F"))
	return b:build({ smooth = 60, name = "Bird" })
end

function Air.build(land: any, parent: Instance)
	root = parent
	local function g(x: number, z: number, up: number): Vector3
		return Vector3.new(x, land.height(x, z) + up, z)
	end
	for _, m in
		{
			{ -40, 50, 46 },
			{ 44, 66, 46 },
			{ 0, 98, 40 },
			{ -30, 160, 40 },
			{ 20, 215, 50 },
			{ -110, 360, 60 },
			{ 115, 365, 60 },
			{ -105, 575, 60 },
			{ 110, 565, 60 },
			{ 0, 440, 60 },
			{ 0, 560, 50 },
		}
	do
		mist(g(m[1], m[2], 2), m[3])
	end
	for _, f in
		{
			{ -22, 30, 30 },
			{ 26, 58, 34 },
			{ 0, 140, 30 },
			{ -14, 240, 40 },
			{ -80, 400, 60 },
			{ 80, 420, 60 },
			{ 0, 500, 60 },
			{ 90, 560, 60 },
			{ -90, 590, 60 },
		}
	do
		fireflies(g(f[1], f[2], 5), f[3], f[2] < 50)
	end
	waterfall(Vector3.new(-78, 40, 100), 40, 12, Vector3.new(10, 0, 0))
	waterfall(Vector3.new(-196, 44, 470), 46, 18, Vector3.new(14, 0, 0))

	local fall = anchor(Vector3.new(0, 60, 0), Vector3.new(110, 1, 110), "Leaves")
	leaves = fall
	emit(fall, "rbxasset://textures/particles/sparkles_main.dds", {
		Color = ColorSequence.new(Color3.fromHex("6E9A6C"), Look.Hide),
		Size = NumberSequence.new(0.28),
		Squash = NumberSequence.new(-0.6),
		Lifetime = NumberRange.new(9, 13),
		Rate = 9,
		Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0.4, -0.4, 0.2),
		RotSpeed = NumberRange.new(-160, 160),
		LightEmission = 0,
	})

	wing, breast = wingMesh(), breastMesh()
	if wing and breast then
		local flap, chest = wing, breast
		for i = 1, 11 do
			local l = Mesh.place(flap, CFrame.identity, root)
			local r = Mesh.place(flap, CFrame.identity, root)
			local body = Mesh.place(chest, CFrame.identity, root)
			for _, p in { l, r, body } do
				p.CastShadow = false
			end
			table.insert(birds, { l = l, r = r, body = body, a = i * 0.57, k = 1 + (i % 3) * 0.16 })
		end
	end
end

-- A flock goes up where something big just moved: the oldest tell in the forest.
function Air.flock(at: Vector3)
	local flap, chest = wing, breast
	if not flap or not chest then
		return
	end
	local parts = {}
	for _ = 1, 9 do
		table.insert(parts, Mesh.place(flap, CFrame.new(at), root))
		table.insert(parts, Mesh.place(flap, CFrame.new(at), root))
		table.insert(parts, Mesh.place(chest, CFrame.new(at), root))
	end
	for _, p in parts do
		p.CastShadow = false
	end
	table.insert(bursts, { parts = parts, at = at, t0 = os.clock(), seed = math.random() * 100 })
end

local function pose(
	parts: { BasePart },
	frames: { CFrame },
	cf: CFrame,
	l: BasePart,
	r: BasePart,
	body: BasePart,
	flap: number
)
	table.insert(parts, l)
	table.insert(frames, cf * CFrame.Angles(0, 0, flap) * CFrame.new(1.9, 0, 0))
	table.insert(parts, r)
	table.insert(frames, cf * CFrame.Angles(0, 0, -flap) * CFrame.Angles(0, math.pi, 0) * CFrame.new(1.9, 0, 0))
	table.insert(parts, body)
	table.insert(frames, cf)
end

local moveParts: { BasePart } = {}
local moveFrames: { CFrame } = {}
local lastLeavesEye = Vector3.new(1e9, 1e9, 1e9)

function Air.step(eye: Vector3)
	local now = os.clock()
	if leaves and (eye - lastLeavesEye).Magnitude > 2 then
		lastLeavesEye = eye
		leaves.Position = Vector3.new(eye.X, math.max(eye.Y + 34, 40), eye.Z)
	end
	table.clear(moveParts)
	table.clear(moveFrames)
	-- A loose ring of birds turns round the horns of the gate.
	if eye.Z < 360 then
		for _, b in birds do
			local a = now * 0.16 * b.k + b.a
			local r = 46 + math.sin(b.a * 5) * 14
			local p =
				Vector3.new(math.cos(a) * r, 88 + math.sin(a * 2 + b.a) * 9 + b.a * 2, 118 + math.sin(a) * r * 0.7)
			local a2 = a + 0.05
			local ahead =
				Vector3.new(math.cos(a2) * r, 88 + math.sin(a2 * 2 + b.a) * 9 + b.a * 2, 118 + math.sin(a2) * r * 0.7)
			local glide = math.max(0, math.sin(now * 0.7 + b.a * 3))
			pose(
				moveParts,
				moveFrames,
				CFrame.lookAt(p, ahead) * CFrame.Angles(0, 0, 0.3),
				b.l,
				b.r,
				b.body,
				math.sin(now * 8 + b.a) * 0.6 * glide + 0.15
			)
		end
	end
	for i = #bursts, 1, -1 do
		local f = bursts[i]
		local t = now - f.t0
		if t > 7 then
			for _, p in f.parts do
				p:Destroy()
			end
			table.remove(bursts, i)
		else
			for k = 1, #f.parts / 3 do
				local a = f.seed + k * 0.7
				local ca, sa = math.cos(a), math.sin(a)
				local spRate = 9 + k % 4 * 2
				local upRate = 15 + k % 3 * 3
				local spread1 = 4 + t * spRate
				local t2 = t + 0.1
				local spread2 = 4 + t2 * spRate
				local p1 = f.at + Vector3.new(ca * spread1 + t * 6, 8 + t * upRate, sa * spread1)
				local p2 = f.at + Vector3.new(ca * spread2 + t2 * 6, 8 + t2 * upRate, sa * spread2)
				local n = (k - 1) * 3
				pose(
					moveParts,
					moveFrames,
					CFrame.lookAt(p1, p2),
					f.parts[n + 1],
					f.parts[n + 2],
					f.parts[n + 3],
					math.sin(now * 21 + k) * 0.8
				)
			end
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Air
