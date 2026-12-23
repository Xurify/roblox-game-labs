--!strict
-- Client half of the world: sunset, landscape, the dead titan and every prop. The landscape is one
-- set that moves to whichever yard the player is in, so all yards share the same view north.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Art = require(script.Parent.Art)
local Dress = require(script.Parent.Kit.Dress)
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Sky = require(script.Parent.Kit.Sky)
local Shapes = require(script.Shapes)
local TitanMesh = require(script.Titan)

local Scene = {}
Scene.Ready = false
Scene.Center = Vector3.zero

local at = CFrame.new
local rot = CFrame.Angles
local V = Vector3.new
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local TINT = { rgb(226, 74, 58), rgb(52, 98, 206), rgb(255, 196, 40), rgb(238, 230, 214), rgb(176, 98, 66) }
Scene.Tint = TINT

local Bench = require(script.Bench)
local Hangar = require(script.Hangar)
local Lobby = require(script.Lobby)

local root = Instance.new("Folder")
root.Name = "Scenery"
root.Parent = workspace
local backdrop = Instance.new("Model")
backdrop.Name = "Backdrop"
backdrop.Parent = root
local pivot = Instance.new("Part")
pivot.Name = "Pivot"
pivot.Size = Vector3.one
pivot.Transparency = 1
pivot.Anchored = true
pivot.CanCollide = false
pivot.CanQuery = false
pivot.CFrame = CFrame.identity
pivot.Parent = backdrop
backdrop.PrimaryPart = pivot

local T: { [string]: MeshPart } = {}
local atmosphere: Atmosphere
local correction: ColorCorrectionEffect
type Mover = (t: number, dt: number, base: CFrame) -> ()
local movers: { Mover } = {}

function Scene.onStep(fn: Mover)
	table.insert(movers, fn)
end

local function setLight()
	for _, o in Lighting:GetChildren() do
		if o:IsA("Sky") or o:IsA("Atmosphere") or o:IsA("PostEffect") then
			o:Destroy()
		end
	end
	Lighting.Ambient = rgb(98, 92, 136)
	Lighting.OutdoorAmbient = rgb(150, 138, 180)
	Lighting.Brightness = 3
	Lighting.ColorShift_Top = rgb(110, 62, 22)
	Lighting.ColorShift_Bottom = rgb(30, 20, 60)
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.ShadowSoftness = 0.25
	Lighting.ExposureCompensation = 0.05
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.27
	atmosphere.Offset = 0.1
	atmosphere.Color = rgb(244, 156, 116)
	atmosphere.Decay = rgb(120, 70, 120)
	atmosphere.Glare = 0.25
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
	correction = Instance.new("ColorCorrectionEffect")
	correction.Saturation = 0.04
	correction.Contrast = 0.12
	correction.TintColor = rgb(255, 248, 242)
	correction.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 26
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
end

local function paintSky()
	Sky.paint({
		zenith = rgb(46, 34, 92),
		mid = rgb(158, 76, 122),
		horizon = rgb(255, 162, 84),
		ground = rgb(98, 58, 74),
		sun = Lighting:GetSunDirection(),
		sunColor = rgb(255, 214, 140),
		glow = 0.85,
		disc = 0.35,
		clouds = 0.62,
		cloudLight = rgb(255, 170, 120),
		cloudDark = rgb(112, 58, 110),
		cloudScale = 1.5,
		stars = 0.2,
		seed = 12,
		size = 384,
	})
end

-- ---------------------------------------------------------------- landscape
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Height of the junk hills. A valley stays open to the north so the titan sits on the ground.
local function hill(x: number, z: number): number
	local r = math.max(math.abs(x), math.abs(z)) * 0.6 + math.sqrt(x * x + z * z) * 0.4
	local rise = smooth(158, 330, r)
	if rise <= 0 then
		return 0
	end
	local n = math.noise(x * 0.011, z * 0.011, 3.3) * 0.6 + math.noise(x * 0.03, z * 0.03, 9.1) * 0.24
	local h = rise * (34 + n * 74) + smooth(330, 800, r) * 40
	local gap = if z < 0 then math.exp(-((x - 10) / 150) ^ 2) * smooth(-90, -190, z) else 0
	return math.max(0, h * (1 - gap * 0.97))
end
Scene.hill = hill

local function groundColor(x: number, z: number): Color3
	local n = math.noise(x * 0.02, z * 0.02, 1.7) + math.noise(x * 0.07, z * 0.07, 4.4) * 0.5
	local c = rgb(255, 214, 176):Lerp(rgb(206, 160, 152), math.clamp(n + 0.45, 0, 1))
	-- tyre tracks wander north to south
	local lane = x + math.sin(z * 0.02) * 22 + math.sin(z * 0.05 + 1) * 5
	for _, off in { -38, -9, 24, 61 } do
		local d = math.abs(lane - off)
		if d < 4 then
			c = c:Lerp(rgb(128, 98, 112), 0.7 * (1 - d / 4))
		end
	end
	-- pale worn concrete in the middle, oil where machines stood
	local r = math.sqrt(x * x + z * z)
	c = c:Lerp(rgb(255, 236, 205), 0.5 * (1 - smooth(20, 100, r + n * 40)))
	if math.noise(x * 0.045 + 7, z * 0.045, 8.8) > 0.42 then
		c = c:Lerp(rgb(84, 70, 84), 0.55)
	end
	return c
end

local function buildTemplates()
	local tyre = function()
		return Shapes.tyre()
	end
	local jobs: { [string]: () -> MeshPart? } = {
		container = function()
			return Shapes.container():build({ smooth = 20 })
		end,
		car = function()
			return Shapes.car():build({ smooth = 40 })
		end,
		bale1 = function()
			return Shapes.bale(3):build({ smooth = 20 })
		end,
		bale2 = function()
			return Shapes.bale(8):build({ smooth = 20 })
		end,
		tyre = function()
			return tyre():build({ smooth = 50 })
		end,
		barrier = function()
			return Shapes.barrier():build({ smooth = 20, material = Enum.Material.Concrete })
		end,
		flood = function()
			return Shapes.flood():build({ smooth = 20 })
		end,
		gear = function()
			return Shapes.gear(12):build({ smooth = 20 })
		end,
		girder = function()
			return Shapes.girder():build({ smooth = 20 })
		end,
		drum = function()
			return Shapes.drum():build({ smooth = 30 })
		end,
		panels1 = function()
			return Shapes.panels(4):build({ smooth = 10 })
		end,
		panels2 = function()
			return Shapes.panels(9):build({ smooth = 10 })
		end,
		litter1 = function()
			return Shapes.litter(3):build({ smooth = 10 })
		end,
		litter2 = function()
			return Shapes.litter(8):build({ smooth = 10 })
		end,
		shards1 = function()
			return Shapes.shards(2):build({ smooth = 15 })
		end,
		shards2 = function()
			return Shapes.shards(5):build({ smooth = 15 })
		end,
		mast = function()
			return Shapes.craneMast(136):build({ smooth = 10 })
		end,
		jib = function()
			return Shapes.craneJib(112):build({ smooth = 10 })
		end,
		magnet = function()
			return Shapes.magnet():build({ smooth = 40 })
		end,
		titanTorso = function()
			return TitanMesh.torso():build({ smooth = 32 })
		end,
		titanShoulder = function()
			return TitanMesh.shoulder():build({ smooth = 20 })
		end,
		titanArm = function()
			return TitanMesh.arm():build({ smooth = 32 })
		end,
		titanLegs = function()
			return TitanMesh.legs():build({ smooth = 32 })
		end,
		titanHead = function()
			return TitanMesh.head():build({ smooth = 32 })
		end,
		titanEye = function()
			return TitanMesh.eye():build({ smooth = 60 })
		end,
		lostArm = function()
			return TitanMesh.lostArm():build({ smooth = 32 })
		end,
		yard = function()
			local b = Mesh.new()
			b:sheet(380, 380, 76, 76, function(x: number, z: number): (number, Color3)
				return math.noise(x * 0.05, z * 0.05, 2) * 0.12, groundColor(x, z)
			end)
			return b:build({ smooth = 60, material = Enum.Material.Sand })
		end,
		hills = function()
			local b = Mesh.new()
			local spots = { rgb(150, 84, 58), rgb(84, 70, 92), rgb(190, 150, 128), rgb(160, 60, 52), rgb(66, 76, 132) }
			b:sheet(1900, 1900, 92, 92, function(x: number, z: number): (number, Color3)
				local m = math.max(math.abs(x), math.abs(z))
				if m < 170 then
					return -3, rgb(96, 68, 72)
				end
				local h = hill(x, z)
				local c = groundColor(x, z):Lerp(rgb(170, 122, 128), smooth(4, 40, h))
				local k = math.floor((math.noise(x * 0.09, z * 0.09, 6) + 0.5) * 5) % 5 + 1
				c = c:Lerp(spots[k], smooth(3, 20, h) * 0.45)
				return h + (if h > 2 then math.noise(x * 0.12, z * 0.12, 5) * 9 else 0) - 0.15, c
			end)
			return b:build({ smooth = 12, material = Enum.Material.Ground })
		end,
		skyline = function()
			local b = Mesh.new()
			local c = rgb(96, 58, 92)
			local r = Random.new(4)
			for i = -9, 9 do
				local x = i * 74 + r:NextNumber(-20, 20)
				local z = r:NextNumber(-60, 60)
				local kind = r:NextInteger(1, 3)
				if kind == 1 then
					local h = r:NextNumber(120, 210)
					b:lathe({
						Vector2.new(17, 0),
						Vector2.new(11, h * 0.7),
						Vector2.new(12, h),
						Vector2.new(9, h),
						Vector2.new(8, h - 8),
					}, 10, at(x, 0, z), c)
				elseif kind == 2 then
					local h = r:NextNumber(50, 120)
					Shapes.slab(b, V(58, h, 40), at(x, h / 2, z), c)
					Shapes.slab(b, V(20, h * 0.5, 20), at(x + 12, h * 1.2, z), c)
					Shapes.beam(b, V(x - 20, h, z), V(x - 20, h + 46, z), 2.4, c)
				else
					local h = r:NextNumber(90, 150)
					Shapes.beam(b, V(x - 14, 0, z), V(x - 4, h, z), 4, c)
					Shapes.beam(b, V(x + 14, 0, z), V(x + 4, h, z), 4, c)
					Shapes.beam(b, V(x - 50, h, z), V(x + 62, h + 6, z), 5, c)
					b:blob(V(44, 34, 44), 2, at(x + 54, 30, z), c)
				end
			end
			return b:build({ smooth = 30 })
		end,
	}
	T = Mesh.all(jobs)
end

function Scene.template(name: string): MeshPart?
	return T[name]
end

local function put(
	name: string,
	cf: CFrame,
	parent: Instance,
	scale: number?,
	tint: Color3?,
	shadow: boolean?
): MeshPart?
	local t = T[name]
	if not t then
		return nil
	end
	local p = Mesh.place(t, cf, parent, scale)
	if tint then
		p.Color = tint
	end
	p.CastShadow = shadow ~= false
	return p
end
Scene.put = put

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end
Scene.emitter = emitter

local function anchor(cf: CFrame, parent: Instance, size: Vector3?): Part
	local p = Instance.new("Part")
	p.Size = size or Vector3.one
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = cf
	p.Parent = parent
	return p
end
Scene.anchor = anchor

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local function buildBackdrop()
	local b = backdrop
	put("yard", at(0, 0, 0), b, 1, nil, false)
	put("hills", at(0, 0, 0), b, 1, nil, false)
	put("skyline", at(60, -6, -880), b, 1.15, nil, false)
	put("skyline", at(-900, -6, -120) * rot(0, math.pi / 2, 0), b, 1, nil, false)
	put("skyline", at(900, -6, -60) * rot(0, -math.pi / 2, 0), b, 1.1, nil, false)

	-- the dead titan
	local titan = at(-6, -4, -330) * rot(0, 0.1, 0)
	local K = 1.32
	for _, name in { "titanTorso", "titanShoulder", "titanArm", "titanLegs", "titanHead" } do
		put(name, titan, b, K)
	end
	local eye = put("titanEye", titan, b, K, nil, false)
	if eye then
		eye.Material = Enum.Material.Neon
		eye.Color = rgb(255, 150, 60)
		local light = Instance.new("PointLight")
		light.Color = rgb(255, 150, 70)
		light.Range = 60
		light.Brightness = 6
		light.Parent = eye
		Scene.onStep(function(t: number)
			-- long steady glow, then a stutter like a dying tube
			local beat = t % 5.2
			local on = if beat > 4.3
				then (if math.noise(t * 14, 3) > -0.05 then 1 else 0.05)
				else 0.85 + math.sin(t * 2) * 0.15
			light.Brightness = 6 * on
			eye.Color = rgb(64, 32, 30):Lerp(rgb(255, 176, 80), on)
		end)
	end
	-- welders working on it
	for i, p in { V(-40, 150, 30), V(92, 82, 58), V(48, 96, 92) } do
		local a = anchor(titan * at(p * K), b)
		local e = emitter(a, {
			Texture = SPARK,
			Rate = 0,
			Lifetime = NumberRange.new(0.8, 1.6),
			Speed = NumberRange.new(14, 34),
			SpreadAngle = Vector2.new(60, 60),
			Acceleration = V(0, -60, 0),
			Size = NumberSequence.new(1.6, 0.2),
			LightEmission = 1,
			Color = ColorSequence.new(rgb(255, 230, 170), rgb(255, 130, 40)),
		})
		local lastRate = -1
		Scene.onStep(function(t: number)
			local rate = if (t + i * 1.9) % 4.5 < 1.3 then 60 else 0
			if rate ~= lastRate then
				lastRate = rate
				e.Rate = rate
			end
		end)
	end

	-- cranes: one swings a car on its magnet, one picks at the titan
	local function crane(pos: Vector3, k: number, yaw: number, swing: number, speed: number, load: string, drop: number)
		put("mast", at(pos), b, k)
		local jib = put("jib", at(pos + V(0, 136 * k, 0)), b, k)
		local magnet = put("magnet", at(pos), b, k * 1.4)
		local car = put(load, at(pos), b, k * 1.5, TINT[2])
		local cable = anchor(at(pos), b, V(0.6, drop, 0.6))
		cable.Transparency = 0
		cable.Color = rgb(50, 40, 52)
		if jib and magnet and car then
			local jo = (T.jib:GetAttribute("Offset") :: Vector3) * k
			local mo = (T.magnet:GetAttribute("Offset") :: Vector3) * k * 1.4
			local co = (T[load]:GetAttribute("Offset") :: Vector3) * k * 1.5
			Scene.onStep(function(t: number, _: number, base: CFrame)
				local a = yaw + math.sin(t * speed) * swing
				local lag = math.cos(t * speed - 0.5) * 0.11
				local top = base * at(pos + V(0, 136 * k, 0)) * rot(0, a, 0)
				jib.CFrame = top * at(jo)
				local hook = top * at(92 * k, 0, 0) * rot(lag, 0, math.sin(t * 0.7) * 0.03)
				cable.CFrame = hook * at(0, -drop / 2, 0)
				magnet.CFrame = hook * at(0, -drop, 0) * at(mo)
				car.CFrame = hook * at(0, -drop - 7 * k * 1.4 - 2, 0) * rot(0, t * 0.12, 0.06) * at(co)
			end)
		end
	end
	crane(V(190, 0, -250), 1.15, math.pi * 0.86, 0.5, 0.22, "car", 74)
	crane(V(-215, 4, -330), 1.3, -0.2, 0.28, 0.16, "girder", 60)

	-- junk on the hills, biggest pieces furthest out
	local r = Random.new(21)
	local names = {
		"container",
		"container",
		"car",
		"bale1",
		"shards1",
		"shards2",
		"shards2",
		"girder",
		"gear",
		"shards1",
		"tyre",
	}
	local n = 0
	while n < 250 do
		local x, z = r:NextNumber(-430, 430), r:NextNumber(-460, 330)
		local m = math.max(math.abs(x), math.abs(z))
		if m > 164 and not (z < -130 and math.abs(x + 4) < 175) then
			n += 1
			local name = names[r:NextInteger(1, #names)]
			local far = smooth(170, 420, m)
			local k = r:NextNumber(1, 1.7) + far * 1.6
			if name == "shards1" or name == "shards2" then
				k *= 2.4
			elseif name == "gear" then
				k *= 2
			elseif name == "tyre" then
				k *= 1.8
			end
			local tilt = if name == "container" then 0.3 else 0.6
			put(
				name,
				at(x, hill(x, z) + (if name == "container" then 3 * k else 0.4), z)
					* rot(r:NextNumber(-tilt, tilt), r:NextNumber(-3, 3), r:NextNumber(-tilt, tilt)),
				b,
				k,
				if string.find(name, "shards")
					then nil
					else TINT[r:NextInteger(1, 5)]:Lerp(rgb(140, 90, 84), 0.25 + far * 0.25),
				false
			)
			if n % 25 == 0 then
				task.wait()
			end
		end
	end
	-- painted sheet metal all over the slopes, so no hill is one brown lump
	n = 0
	while n < 120 do
		local x, z = r:NextNumber(-330, 330), r:NextNumber(-350, 260)
		local m = math.max(math.abs(x), math.abs(z))
		if m > 150 and not (z < -130 and math.abs(x + 4) < 160) then
			n += 1
			local e = 5
			local slope = V(hill(x - e, z) - hill(x + e, z), e * 2, hill(x, z - e) - hill(x, z + e)).Unit
			local k = r:NextNumber(1.5, 2.6) + smooth(170, 340, m) * 1.8
			local flat = CFrame.lookAt(V(x, hill(x, z), z), V(x, hill(x, z), z) + slope:Cross(Vector3.xAxis), slope)
			put(if n % 2 == 0 then "panels1" else "panels2", flat * rot(0, r:NextNumber(-3, 3), 0), b, k, nil, false)
			if n % 25 == 0 then
				task.wait()
			end
		end
	end
	-- the lost forearm and low clutter between the yard and the titan
	put("lostArm", at(-96, 0, -196) * rot(0, 0.9, 0), b, 1.15)
	for _, row in
		{
			{ "container", 66, 5, -186, 0.3, 1.1, 4 },
			{ "container", 74, 15.8, -190, 0.42, 1.1, 1 },
			{ "container", 100, 5, -176, -0.5, 1.1, 2 },
			{ "bale1", 34, 0, -196, 0.8, 1.6, 3 },
			{ "bale2", 48, 0, -204, 0.2, 1.6, 1 },
			{ "car", -36, 0, -188, 1.2, 1.3, 2 },
			{ "gear", 128, 6, -166, 0.6, 2.2, 5 },
			{ "shards1", 10, 0, -232, 0, 4, 0 },
			{ "shards2", -52, 0, -238, 1, 4.6, 0 },
			{ "shards1", 82, 0, -238, 2, 5, 0 },
			{ "girder", -10, 2, -210, 1.7, 1.8, 5 },
		}
	do
		local d = row :: { any }
		put(d[1], at(d[2], d[3], d[4]) * rot(0, d[5], 0), b, d[6], TINT[d[7]])
	end

	-- light: two flood pools, sweeping searchlight, dust, stacks
	for i, p in { V(-140, 0, -128), V(142, 0, -122), V(-142, 0, 128), V(142, 0, 126) } do
		local cf = CFrame.lookAt(p, V(0, 0, 0))
		put("flood", cf, b, 1.25)
		local lamp = anchor(cf * at(0, 35, -2) * rot(-0.62, 0, 0), b, V(8, 3, 1))
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle = 74
		spot.Range = 120
		spot.Brightness = 2.4
		spot.Color = rgb(255, 214, 150)
		spot.Parent = lamp
		local halo = Instance.new("BillboardGui")
		halo.Size = UDim2.fromScale(26, 26)
		halo.LightInfluence = 0
		halo.MaxDistance = 700
		local glow = Instance.new("Frame")
		glow.Size = UDim2.fromScale(1, 1)
		glow.BackgroundColor3 = rgb(255, 220, 160)
		glow.BorderSizePixel = 0
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0.5, 0)
		cr.Parent = glow
		local grad = Instance.new("UIGradient")
		pcall(function()
			(grad :: any).Type = (Enum :: any).GradientType.Radial
		end)
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(0.16, 0.72),
			NumberSequenceKeypoint.new(0.5, 0.94),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = glow
		glow.Parent = halo
		halo.Parent = lamp
		if i == 3 then
			local lastOn = -1
			Scene.onStep(function(t: number)
				local on = if t % 7 < 0.5 and math.noise(t * 20, 1) > 0 then 0.2 else 1
				if on ~= lastOn then
					lastOn = on
					spot.Brightness = 2.4 * on
					glow.BackgroundTransparency = 1 - on
				end
			end)
		end
	end
	for i, p in { V(-300, 120, -760), V(180, 150, -800), V(420, 110, -700), V(-620, 120, -300), V(640, 110, -240) } do
		emitter(anchor(at(p), b, V(10, 1, 10)), {
			Texture = SMOKE,
			Rate = 1.6,
			Lifetime = NumberRange.new(14, 18),
			Speed = NumberRange.new(9, 13),
			Acceleration = V(2.4, 0.4, 0),
			Size = NumberSequence.new(26, 110),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.12, 0.45),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Color = ColorSequence.new(rgb(150, 84, 110), rgb(236, 150, 120)),
			RotSpeed = NumberRange.new(-6, 6),
			Rotation = NumberRange.new(0, 360),
			LightEmission = 0.1 + i * 0.01,
		})
	end
	emitter(anchor(at(0, 26, -20), b, V(300, 40, 300)), {
		Texture = SMOKE,
		Rate = 7,
		Lifetime = NumberRange.new(8, 12),
		Speed = NumberRange.new(1, 3),
		Acceleration = V(1.2, 0, 0.4),
		Size = NumberSequence.new(14, 34),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 0.93),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(rgb(255, 178, 130)),
		RotSpeed = NumberRange.new(-8, 8),
	})
	emitter(anchor(at(0, 14, 0), b, V(240, 24, 240)), {
		Texture = SPARK,
		Rate = 26,
		Lifetime = NumberRange.new(4, 7),
		Speed = NumberRange.new(1, 4),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = V(1.4, 0.7, 0),
		Size = NumberSequence.new(0.22, 0.05),
		LightEmission = 1,
		Color = ColorSequence.new(rgb(255, 214, 150)),
	})
	-- scrap barge crossing the sky, running lights blinking
	local barge = put("container", at(0, 0, 0), b, 2.2, TINT[5], false)
	if barge then
		local lamp = Instance.new("PointLight")
		lamp.Color = rgb(255, 60, 40)
		lamp.Range = 40
		lamp.Parent = barge
		local lastLamp = -1
		Scene.onStep(function(t: number, _: number, base: CFrame)
			local k = (t * 0.018 + 0.36) % 1
			barge.CFrame = base
				* at(520 - k * 1040, 210 + math.sin(t * 0.4) * 6, -520)
				* rot(0, math.pi / 2, math.sin(t * 0.3) * 0.04)
			local bright = if t % 1.4 < 0.2 then 12 else 0
			if bright ~= lastLamp then
				lastLamp = bright
				lamp.Brightness = bright
			end
		end)
	end
end

-- ---------------------------------------------------------------- props in the yards
local puddleTex: Content?
local function floorMark(
	parent: Instance,
	cf: CFrame,
	w: number,
	d: number,
	image: Content?,
	tint: Color3?,
	clear: number?
)
	if not image then
		return
	end
	local p = anchor(cf, parent, V(w, 0.05, d))
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	local ok = pcall(function()
		(decal :: any).ColorMapContent = image
	end)
	if not ok then
		pcall(function()
			(decal :: any).TextureContent = image
		end)
	end
	decal.Color3 = tint or Color3.new(1, 1, 1)
	decal.Transparency = clear or 0
	decal.Parent = p
end
Scene.floorMark = floorMark

local marks: { [string]: Content? } = {}
local function paintMarks()
	marks.hazard = Paint.image(256, 48, function(x: number, y: number): (number, number, number, number)
		local band = ((x + y) / 24) % 2 < 1
		local wear = Paint.fbm(x * 0.05, y * 0.05, 3, 3)
		local a = if wear > 0.62 then 0.1 else 0.92
		if band then
			return 1, 0.76, 0.1, a
		end
		return 0.1, 0.09, 0.11, a * 0.9
	end)
	marks.ring = Paint.image(256, 256, function(x: number, y: number): (number, number, number, number)
		local dx, dy = x - 128, y - 128
		local d = math.sqrt(dx * dx + dy * dy)
		local a = math.atan2(dy, dx)
		local on = (d > 112 and d < 122) or (d > 92 and d < 96) or (d > 98 and d < 110 and (a * 12 / math.pi) % 2 < 1)
		local wear = Paint.fbm(x * 0.04, y * 0.04, 6, 3)
		return 1, 0.95, 0.86, if on and wear < 0.6 then 0.8 else 0
	end)
	marks.arrow = Paint.image(128, 128, function(x: number, y: number): (number, number, number, number)
		local dx = math.abs(x - 64)
		local on = (y - 20 > dx * 0.9 and y - 58 < dx * 0.9 and dx < 46)
			or (y - 62 > dx * 0.9 and y - 100 < dx * 0.9 and dx < 46)
		local wear = Paint.fbm(x * 0.06, y * 0.06, 9, 3)
		return 1, 0.78, 0.12, if on and wear < 0.62 then 0.85 else 0
	end)
	marks.scorch = Paint.image(128, 128, function(x: number, y: number): (number, number, number, number)
		local dx, dy = (x - 64) / 64, (y - 64) / 64
		local a = math.atan2(dy, dx)
		local d = math.sqrt(dx * dx + dy * dy)
			* (1 + Paint.fbm(math.cos(a) * 3 + 5, math.sin(a) * 3 + 5, 2, 3) * 0.7 - 0.3)
		return 0.08, 0.05, 0.07, math.clamp(1 - d, 0, 1) ^ 0.7 * 0.85
	end)
	marks.tread = Paint.image(96, 384, function(x: number, y: number): (number, number, number, number)
		local lane = if x < 48 then math.abs(x - 20) else math.abs(x - 76)
		local bar = (y + lane * 0.8) % 16 < 9
		local wear = Paint.fbm(x * 0.05, y * 0.03, 5, 3)
		local ends = math.clamp(math.min(y, 384 - y) / 60, 0, 1)
		return 0.2, 0.12, 0.16, if lane < 14 and wear < 0.66 then ends * (if bar then 0.72 else 0.28) else 0
	end)
	-- poured slabs: seams, chipped corners and long cracks, tiled over the whole yard
	marks.slab = Paint.image(512, 512, function(x: number, y: number): (number, number, number, number)
		local wob = (Paint.fbm(x * 0.03, y * 0.03, 4, 3) - 0.5) * 3
		local sx, sy = (x + wob) % 128, (y + wob) % 128
		local edge = math.min(sx, 128 - sx, sy, 128 - sy)
		local tone = math.noise(math.floor(x / 128) * 3.7 + 0.5, math.floor(y / 128) * 5.3 + 0.5, 2.2)
		local crack = math.abs(Paint.fbm(x * 0.012 + 9, y * 0.012, 8, 4) - 0.5)
		if edge < 2.4 then
			return 0.36, 0.22, 0.27, 0.6
		elseif edge < 4.6 then
			return 1, 0.9, 0.78, 0.4
		elseif crack < 0.006 then
			return 0.28, 0.17, 0.22, 0.6
		end
		local chip = Paint.fbm(x * 0.06, y * 0.06, 13, 3)
		if tone > 0 then
			return 0.46, 0.3, 0.36, math.clamp(tone * 0.6 + (chip - 0.5) * 0.3, 0, 0.4)
		end
		return 1, 0.93, 0.82, math.clamp(-tone * 0.6 + (chip - 0.5) * 0.3, 0, 0.35)
	end)
	marks.number = Paint.image(256, 160, function(x: number, y: number): (number, number, number, number)
		-- stencilled 04, bridges and all
		local wear = Paint.fbm(x * 0.05, y * 0.05, 21, 3)
		local on = false
		local u = x - 16
		if u > 0 and u < 96 and y > 12 and y < 148 then
			on = (u < 28 or u > 68 or y < 40 or y > 120) and not (math.abs(u - 48) < 6)
		end
		u = x - 144
		if u > 0 and u < 100 and y > 12 and y < 148 then
			on = (u > 58 and u < 86) or (y > 84 and y < 112) or (u < 28 and y < 112)
			on = on and not (math.abs(u - 50) < 5)
		end
		return 1, 0.95, 0.86, if on and wear < 0.6 then 0.85 else 0
	end)
	puddleTex = Paint.image(192, 192, function(x: number, y: number): (number, number, number, number)
		local dx, dy = (x - 96) / 96, (y - 96) / 96
		local a = math.atan2(dy, dx)
		local edge = 0.62 + Paint.fbm(math.cos(a) * 1.6 + 4, math.sin(a) * 1.6 + 4, 11, 3) * 0.4 - 0.12
		local d = math.sqrt(dx * dx + dy * dy) / edge
		local k = math.clamp((1 - d) * 6, 0, 1)
		-- oil rainbow over a sunset sky
		local h = Paint.fbm(x * 0.02, y * 0.02, 7, 3) * 7
		local sky = y / 192
		return 0.95 - sky * 0.45 + math.sin(h) * 0.12,
			0.52 - sky * 0.25 + math.sin(h + 2) * 0.1,
			0.42 + sky * 0.12 + math.sin(h + 4) * 0.14,
			k * 0.92
	end)
end
Scene.marks = marks

-- Trampled props are squashed where they stand, then pop back up.
local function trample(inst: BasePart, f: Folder)
	local rest: { { part: BasePart, cf: CFrame, size: Vector3 } } = {}
	local function apply()
		local floor = inst.Position.Y - inst.Size.Y / 2
		if inst:GetAttribute("Crushed") then
			table.clear(rest)
			for _, p in f:GetChildren() do
				if p:IsA("BasePart") then
					table.insert(rest, { part = p, cf = p.CFrame, size = p.Size })
					local h = (p.Position.Y - floor) * 0.3
					local out = p.Position - inst.Position
					local spot = V(p.Position.X + out.X * 0.35, floor + h, p.Position.Z + out.Z * 0.35)
					TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = V(p.Size.X * 1.14, p.Size.Y * 0.3, p.Size.Z * 1.06),
						CFrame = CFrame.new(spot) * p.CFrame.Rotation * rot(0, 0.12, 0),
					}):Play()
				end
			end
		else
			for _, r in rest do
				TweenService:Create(r.part, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = r.size, CFrame = r.cf })
					:Play()
			end
		end
	end
	inst:GetAttributeChangedSignal("Crushed"):Connect(apply)
	if inst:GetAttribute("Crushed") then
		apply()
	end
end

-- A prop between the camera and your machine turns to glass while it is there, and only then.
local dressOf: { [Instance]: Folder } = {}
local glass: { [Instance]: number } = {}
function Scene.seeThrough(blocking: { [Instance]: boolean }, dt: number)
	for inst in blocking do
		if glass[inst] == nil and dressOf[inst] then
			glass[inst] = 0
		end
	end
	for inst, was in glass do
		local f = dressOf[inst]
		local now = math.clamp(was + (if blocking[inst] then dt else -dt) * 7, 0, 0.86)
		glass[inst] = if f and (now > 0 or blocking[inst]) then now else nil
		if f and now ~= was then
			for _, p in f:GetChildren() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = now
				end
			end
		end
	end
end

local function dressProp(inst: Instance, keep: Dress.Keep): Folder?
	if not inst:IsA("BasePart") then
		return nil
	end
	local kind = inst:GetAttribute("Kind") :: string
	local tint = TINT[(inst:GetAttribute("Tint") :: number?) or 1]
	local s = inst.Size
	local base = inst.CFrame * at(0, -s.Y / 2, 0)
	local f = Instance.new("Folder")
	f.Name = kind
	f.Parent = root
	keep(f)
	local seed = math.floor(math.abs(base.X * 7 + base.Z * 13)) % 1000
	local r = Random.new(seed)
	if kind == "Container" or kind == "Stack2" then
		put("container", base * at(0, 5, 0), f, 1, tint)
		if kind == "Stack2" then
			put("container", base * at(0.4, 15, 0.6) * rot(0, 0.04, 0), f, 1, TINT[(seed % 5) + 1])
		end
		put("shards1", base * at(6.5, 0, 8) * rot(0, seed, 0), f, 0.7)
		put("drum", base * at(-7, 0, 6), f, 1, TINT[3])
	elseif kind == "Bales" then
		put("bale1", base * at(0, 0, 0) * rot(0, 0.1, 0), f, 1.1, tint)
		put("bale2", base * at(0.3, 3.9, 0.2) * rot(0, -0.16, 0), f, 1.08, TINT[(seed % 5) + 1])
	elseif kind == "Tyres" then
		for i = -1, 1 do
			for k = 0, 2 do
				put(
					"tyre",
					base * at(r:NextNumber(-0.4, 0.4), 1.1 + k * 1.9, i * 5.7) * rot(0, r:NextNumber(0, 3), 0),
					f,
					1.15
				)
			end
		end
	elseif kind == "Barrier" then
		put("barrier", base, f, 1)
	elseif kind == "Car" then
		put("car", base, f, 1, tint)
	elseif kind == "Hand" then
		put("lostArm", base * at(0, -5, -2), f, 0.92)
	elseif kind == "Pylon" or kind == "Gate" then
		local k = s.Y / 136
		local mast = put("mast", base, f, 1)
		if mast then
			mast.Size = V(mast.Size.X * 0.72, mast.Size.Y * k, mast.Size.Z * 0.72)
			mast.CFrame = base * at(0, s.Y / 2, 0)
		end
		put("barrier", base * at(0, 0, 6), f, 0.8)
		if kind == "Gate" and base.X < 0 then
			local mid = CFrame.new(0, 0, base.Z)
			local jib = put("jib", mid * at(30, s.Y, 0) * rot(0, math.pi, 0), f, 0.55)
			if jib then
				jib.CastShadow = true
			end
			for i = -1, 1, 2 do
				local cable = anchor(mid * at(i * 9, s.Y - 5, 0), f, V(0.4, 10, 0.4))
				cable.Transparency = 0
				cable.Color = Art.GunDark
			end
		end
	elseif kind == "Stall" then
		put("container", base * at(0, 5, 0) * rot(0, math.pi / 2, 0), f, 1, Art.Yellow)
		put("container", base * at(2, 15, -1) * rot(0, math.pi / 2 + 0.12, 0), f, 0.96, Art.Red)
		put("gear", base * at(-9, 25, 2), f, 1.2, Art.White)
		for i = 0, 3 do
			put("drum", base * at(-10 + i * 3, 0, 8), f, 1, TINT[i + 1])
		end
	elseif kind == "Refinery" then
		put("container", base * at(0, 5.6, 0), f, 1.1, tint)
		put("mast", base * at(-6, 0, -6), f, 0.24)
		for i = 0, 2 do
			put("drum", base * at(-6 + i * 6, 11, 0), f, 3.4, TINT[(i % 2 == 0) and 4 or 5])
		end
		emitter(anchor(base * at(0, 26, 0), f), {
			Texture = SMOKE,
			Rate = 5,
			Lifetime = NumberRange.new(3, 5),
			Speed = NumberRange.new(5, 9),
			Size = NumberSequence.new(3, 13),
			Transparency = NumberSequence.new(0.6, 1),
			Color = ColorSequence.new(rgb(255, 196, 160)),
			Acceleration = V(3, 0, 0),
		})
	elseif kind == "Banner" then
		for i = -1, 1, 2 do
			put("mast", base * at(i * 20, 0, 0), f, 0.16)
		end
		for i = 0, 2 do
			put("gear", base * at(-13 + i * 13, 11, -1), f, 1.1, if i == 1 then Art.Red else Art.White)
		end
	elseif kind == "Flood" then
		put("flood", base, f, 1)
	end
	if kind ~= "Barrier" and kind ~= "Gate" then
		local w = math.max(s.X, s.Z) * 1.5
		floorMark(f, base * at(0, 0.16, 0), w, w, marks.scorch, nil, 0.35)
	end
	return f
end

local function dressFloor(inst: Instance, keep: Dress.Keep)
	if not inst:IsA("BasePart") then
		return
	end
	Dress.hide(inst)
	inst.CastShadow = false
	local f = Instance.new("Folder")
	f.Name = "FloorPaint"
	f.Parent = root
	keep(f)
	local c = at(inst.Position + V(0, inst.Size.Y / 2, 0))
	local y = 0.14
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			floorMark(
				f,
				c * at(sx * 64, y - 0.06, sz * 64) * rot(0, (sx + sz) * math.pi / 4, 0),
				128,
				128,
				marks.slab,
				nil,
				0.1
			)
		end
	end
	floorMark(f, c * at(0, y, 0), 74, 74, marks.ring, nil, 0.3)
	floorMark(f, c * at(-46, y, 60), 34, 21, marks.number, nil, 0.1)
	floorMark(f, c * at(46, y, -60) * rot(0, math.pi, 0), 34, 21, marks.number, nil, 0.1)
	for i = -1, 1, 2 do
		floorMark(f, c * at(0, y, i * 76), 100, 7, marks.hazard, nil, 0.15)
		for k = 0, 1 do
			floorMark(f, c * at(i * 14, y, 52 - k * 20) * CFrame.Angles(0, math.pi, 0), 11, 11, marks.arrow, nil, 0.25)
		end
	end
	local r = Random.new(math.floor(math.abs(inst.Position.X)) + 5)
	for i = 1, 14 do
		local spot = c * at(r:NextNumber(-95, 95), y + 0.01 * i, r:NextNumber(-90, 90))
		floorMark(f, spot * rot(0, r:NextNumber(-0.8, 0.8), 0), 12, r:NextNumber(52, 84), marks.tread, nil, 0.1)
	end
	for i = 1, 20 do
		local spot = c * at(r:NextNumber(-100, 100), 0, r:NextNumber(-95, 95)) * rot(0, r:NextNumber(-3, 3), 0)
		put(if i % 2 == 0 then "litter1" else "litter2", spot, f, r:NextNumber(0.7, 1.1), nil, false)
	end
	for _ = 1, 12 do
		local w = r:NextNumber(16, 38)
		floorMark(
			f,
			c * at(r:NextNumber(-105, 105), y + r:NextNumber(0.02, 0.1), r:NextNumber(-105, 95)),
			w,
			w * r:NextNumber(0.5, 0.8),
			puddleTex
		)
	end
	for _ = 1, 8 do
		local w = r:NextNumber(14, 30)
		floorMark(f, c * at(r:NextNumber(-110, 110), y - 0.03, r:NextNumber(-110, 110)), w, w, marks.scorch, nil, 0.45)
	end
end

-- ---------------------------------------------------------------- public
Scene.moveBench = Bench.moveTo

function Scene.setCenter(center: Vector3)
	if (center - Scene.Center).Magnitude > 1 then
		Scene.Center = center
		backdrop:PivotTo(at(center))
	end
end

local stormGrit: ParticleEmitter?
local function weather()
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	local function apply()
		local storm, rampage = map:GetAttribute("Storm") == true, map:GetAttribute("Rampage") == true
		TweenService:Create(atmosphere, TweenInfo.new(3), {
			Density = if storm then 0.36 elseif rampage then 0.3 else 0.27,
			Color = if rampage then rgb(255, 128, 60) elseif storm then rgb(92, 104, 168) else rgb(244, 156, 116),
			Haze = if storm then 1.9 else 1.4,
		}):Play()
		TweenService
			:Create(correction, TweenInfo.new(3), {
				TintColor = if rampage
					then rgb(255, 216, 206)
					elseif storm then rgb(226, 232, 255)
					else rgb(255, 248, 242),
			})
			:Play()
		if not stormGrit then
			stormGrit = emitter(anchor(at(Scene.Center + V(-110, 40, 0)), backdrop, V(4, 90, 280)), {
				Texture = SPARK,
				Rate = 0,
				EmissionDirection = Enum.NormalId.Right,
				Lifetime = NumberRange.new(2, 3.4),
				Speed = NumberRange.new(70, 110),
				Acceleration = V(0, -14, 0),
				Size = NumberSequence.new(0.7, 0.2),
				LightEmission = 0.8,
				Color = ColorSequence.new(rgb(255, 206, 130), rgb(255, 120, 50)),
			})
		end
		if stormGrit then
			stormGrit.Rate = if storm then 170 elseif rampage then 50 else 0
		end
	end
	map:GetAttributeChangedSignal("Storm"):Connect(apply)
	map:GetAttributeChangedSignal("Rampage"):Connect(apply)
	apply()
end

function Scene.start()
	setLight()
	Bench.start(root)
	task.spawn(paintSky)
	paintMarks()
	buildTemplates()
	buildBackdrop()
	backdrop:PivotTo(at(Scene.Center))
	Dress.on("ScrapFloor", dressFloor)
	Dress.on("ScrapProp", function(inst, keep)
		Dress.hide(inst);
		(inst :: BasePart).CastShadow = false
		local f = dressProp(inst, keep)
		if f then
			dressOf[inst] = f
			f.Destroying:Once(function()
				dressOf[inst] = nil
			end)
			trample(inst :: BasePart, f)
		end
	end)
	Hangar.start(root)
	Lobby.start(root)
	weather()
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		local base = at(Scene.Center)
		for _, fn in movers do
			fn(clock, dt, base)
		end
	end)
	Scene.Ready = true
	Mesh.pace = 0.003
end

return Scene
