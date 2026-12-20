--!strict
-- Scenery: client-side scrolling taiga (pines, poles, snow drifts), falling snow/blizzard,
-- Aurora Night sky ribbons and Lighting mood, and gentle train rumble tied to speed.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Scenery = {}

type Prop = { model: Part, x: number, z: number, speedMult: number, span: number }

local props: { Prop } = {}
local ribbons: { BasePart } = {}
local snowPart: BasePart? = nil
local snowEmitter: ParticleEmitter? = nil
local currentSpeed = 0
local currentBlizzard = false
local currentAurora = false
local currentPhase = "Depot"
local atmosphere: Atmosphere? = nil
local grade: ColorCorrectionEffect? = nil
local bobTime = 0

local function makePart(name: string, size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = mat
	return p
end

local function buildScenery()
	local existing = Workspace:FindFirstChild("FrostlineScenery")
	if existing then
		existing:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "FrostlineScenery"
	root.Parent = Workspace
	table.clear(props)
	table.clear(ribbons)

	local rng = Random.new(42)
	-- pine silhouettes and telegraph poles scroll along both sides of the track
	for i = 1, 36 do
		local side = if i % 2 == 0 then -1 else 1
		local z = side * (26 + rng:NextNumber(8, 80))
		local x = rng:NextNumber(-260, 260)
		local h = rng:NextNumber(14, 28)
		local pine = makePart(
			"Pine",
			Vector3.new(rng:NextNumber(6, 11), h, rng:NextNumber(6, 11)),
			Vector3.new(x, h * 0.5 - 1, z),
			Color3.fromRGB(36, 58, 56),
			Enum.Material.Slate
		)
		pine.Parent = root
		table.insert(props, { model = pine, x = x, z = z, speedMult = 1, span = 520 })
	end
	for i = 0, 15 do
		local x = -240 + i * 32
		local pole = makePart(
			"Pole",
			Vector3.new(0.8, 16, 0.8),
			Vector3.new(x, 7, -14),
			Color3.fromRGB(70, 50, 38),
			Enum.Material.Wood
		)
		pole.Parent = root
		table.insert(props, { model = pole, x = x, z = -14, speedMult = 1, span = 512 })
	end
	-- distant ridges for parallax
	for i = 1, 10 do
		local x = -360 + i * 72
		local z = -150 - rng:NextNumber(0, 70)
		local h = rng:NextNumber(42, 84)
		local ridge = makePart(
			"Ridge",
			Vector3.new(rng:NextNumber(65, 110), h, rng:NextNumber(40, 70)),
			Vector3.new(x, h * 0.45 - 6, z),
			Color3.fromRGB(165, 185, 215),
			Enum.Material.Snow
		)
		ridge.Parent = root
		table.insert(props, { model = ridge, x = x, z = z, speedMult = 0.25, span = 720 })
	end

	-- Aurora Night glowing ribbons high overhead
	for i = 1, 4 do
		local ribbon = makePart(
			"AuroraRibbon",
			Vector3.new(340, 22, 2),
			Vector3.new((i - 2.5) * 35, 105 + i * 10, -110 - i * 18),
			if i % 2 == 0 then Color3.fromRGB(70, 255, 185) else Color3.fromRGB(120, 190, 255),
			Enum.Material.Neon
		)
		ribbon.Transparency = 1
		ribbon.Parent = root
		table.insert(ribbons, ribbon)
	end

	-- overhead snow volume
	local sp = makePart(
		"SnowVolume",
		Vector3.new(180, 1, 60),
		Vector3.new(0, 42, 4),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic
	)
	sp.Transparency = 1
	sp.Parent = root
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.2) })
	emitter.Lifetime = NumberRange.new(3.5, 5.5)
	emitter.Rate = 45
	emitter.Speed = NumberRange.new(8, 14)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.Acceleration = Vector3.new(6, -2, 0)
	emitter.Parent = sp
	snowPart = sp
	snowEmitter = emitter

	atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	grade = Lighting:FindFirstChild("Grade") :: ColorCorrectionEffect?
end

function Scenery.applySnapshot(snap: any)
	currentSpeed = tonumber(snap.speed) or 0
	currentBlizzard = snap.blizzard == true
	currentAurora = snap.aurora == true
	currentPhase = tostring(snap.phase or "Depot")
end

function Scenery.init()
	buildScenery()
	RunService.RenderStepped:Connect(function(dt: number)
		local moveSpeed = if currentPhase == "Travel" then currentSpeed * 58 else 0
		for _, prop in props do
			prop.x += moveSpeed * prop.speedMult * dt
			local half = prop.span * 0.5
			if prop.x > half then
				prop.x -= prop.span
			end
			prop.model.Position = Vector3.new(prop.x, prop.model.Position.Y, prop.z)
		end

		local emitter = snowEmitter
		if emitter then
			emitter.Rate = if currentBlizzard then 220 else 45
			emitter.Acceleration = if currentBlizzard then Vector3.new(34, -8, 12) else Vector3.new(6, -2, 0)
			emitter.Speed = if currentBlizzard then NumberRange.new(18, 28) else NumberRange.new(8, 14)
		end

		local atmo = atmosphere or Lighting:FindFirstChildOfClass("Atmosphere")
		if atmo then
			atmosphere = atmo
			local targetDensity = if currentBlizzard then 0.58 else 0.34
			atmo.Density += (targetDensity - atmo.Density) * math.min(1, dt * 2)
			local targetColor = if currentAurora
				then Color3.fromRGB(115, 220, 195)
				elseif currentBlizzard then Color3.fromRGB(185, 200, 225)
				else Color3.fromRGB(198, 214, 235)
			atmo.Color = atmo.Color:Lerp(targetColor, math.min(1, dt * 1.5))
		end

		local targetClock = if currentAurora then 22.8 elseif currentBlizzard then 15.8 else 17.6
		Lighting.ClockTime += (targetClock - Lighting.ClockTime) * math.min(1, dt * 1.2)

		local cc = grade or Lighting:FindFirstChild("Grade") :: ColorCorrectionEffect?
		if cc then
			grade = cc
			local tint = if currentAurora
				then Color3.fromRGB(205, 255, 235)
				elseif currentBlizzard then Color3.fromRGB(215, 230, 255)
				else Color3.fromRGB(235, 242, 255)
			cc.TintColor = cc.TintColor:Lerp(tint, math.min(1, dt * 1.5))
		end

		bobTime += dt
		for i, ribbon in ribbons do
			local targetT = if currentAurora then 0.45 + 0.15 * math.sin(bobTime * 1.4 + i) else 1
			ribbon.Transparency += (targetT - ribbon.Transparency) * math.min(1, dt * 2)
			if currentAurora then
				ribbon.Position = Vector3.new(
					(i - 2.5) * 35 + math.sin(bobTime * 0.4 + i) * 18,
					105 + i * 10 + math.cos(bobTime * 0.7 + i) * 4,
					-110 - i * 18
				)
			end
		end

		-- keep snow volume over the camera X
		local sp = snowPart
		local cam = Workspace.CurrentCamera
		if sp and cam then
			sp.Position = Vector3.new(cam.CFrame.Position.X, 42, 4)
		end

		-- subtle train chug sway on the camera when moving
		if cam and moveSpeed > 1 then
			local amp = math.min(0.06, moveSpeed * 0.0007)
			cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, math.sin(bobTime * 6.5) * amp * dt * 8)
		end
	end)
end

return Scenery
