--!strict
-- Builds the whole map from primitives: wasteland terrain, the hub (garage bays,
-- test range, gates, merchant, refinery, market board), three battle arenas and
-- the Colossus crater. Also owns the storm/rampage atmosphere.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local World = {}

export type Arena = { index: number, center: Vector3, spawns: { [number]: { CFrame } }, radius: number }

World.HubCenter = Vector3.new(0, 0, 0)
World.HubRadius = 170
World.RaidCenter = Vector3.new(0, 0, -900)
World.RaidRadius = 170
World.Arenas = {} :: { Arena }
World.GaragePads = {} :: { CFrame }
World.DummySpots = {} :: { CFrame }
World.HubSpawns = {} :: { CFrame }

local function folder(name: string, parent: Instance): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

World.MapFolder = folder("Map", workspace)
World.MechFolder = folder("Mechs", workspace)
World.DebrisFolder = folder("Debris", workspace)
World.FxFolder = folder("WorldFx", workspace)

local function part(props: {
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	name: string?,
	shape: string?,
	parent: Instance?,
	transparency: number?,
	collide: boolean?,
}): BasePart
	local p: BasePart
	if props.shape == "wedge" then
		p = Instance.new("WedgePart")
	else
		local np = Instance.new("Part")
		if props.shape == "cylinder" then
			np.Shape = Enum.PartType.Cylinder
		elseif props.shape == "ball" then
			np.Shape = Enum.PartType.Ball
		end
		p = np
	end
	p.Anchored = true
	p.Size = props.size
	p.CFrame = props.cf
	p.Color = props.color
	p.Material = props.material or Enum.Material.Concrete
	p.Name = props.name or "Block"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Transparency = props.transparency or 0
	if props.collide == false then
		p.CanCollide = false
		p.CanQuery = false
	end
	p.Parent = props.parent or World.MapFolder
	return p
end
World.part = part

local function sign(parentPart: BasePart, text: string, color: Color3, height: number): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 64)
	bb.StudsOffset = Vector3.new(0, height, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 260
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextStrokeTransparency = 0.2
	label.Parent = bb
	bb.Parent = parentPart
	return bb
end

local function rngFrom(seed: number): () -> number
	local r = Random.new(seed)
	return function(): number
		return r:NextNumber()
	end
end

local RUST = Color3.fromRGB(140, 78, 46)
local STEEL = Color3.fromRGB(96, 100, 108)
local DARK = Color3.fromRGB(46, 46, 52)

local function buildTerrain()
	local terrain = workspace.Terrain
	-- Wasteland dunes and mesas around the playable pads. The pads themselves are
	-- flat parts so mech suspension rays are cheap and predictable.
	local rng = rngFrom(7)
	pcall(function()
		terrain:FillBlock(CFrame.new(800, -14, -300), Vector3.new(3600, 24, 2600), Enum.Material.Sand)
		for _ = 1, 46 do
			local x = -900 + rng() * 3400
			local z = -1500 + rng() * 2200
			local p = Vector3.new(x, -10, z)
			local nearPad = (Vector3.new(x, 0, z) - World.HubCenter).Magnitude < 330
				or (Vector3.new(x, 0, z) - World.RaidCenter).Magnitude < 300
			for _, c in { 700, 1250, 1800 } do
				if (Vector3.new(x, 0, z) - Vector3.new(c, 0, 0)).Magnitude < 330 then
					nearPad = true
				end
			end
			if not nearPad then
				local r = 30 + rng() * 70
				terrain:FillBall(p, r, if rng() < 0.4 then Enum.Material.Rock else Enum.Material.Sandstone)
			end
		end
	end)
end

local function crate(cf: CFrame, size: Vector3, color: Color3?, parent: Instance?)
	part({
		size = size,
		cf = cf,
		color = color or RUST,
		material = Enum.Material.CorrodedMetal,
		name = "Cover",
		parent = parent,
	})
end

local function buildArena(index: number, center: Vector3): Arena
	local f = folder("Arena" .. index, World.MapFolder)
	local size = 340
	part({
		size = Vector3.new(size, 4, size),
		cf = CFrame.new(center - Vector3.new(0, 2, 0)),
		color = Color3.fromRGB(150 - index * 8, 124, 96),
		material = Enum.Material.Ground,
		name = "Floor",
		parent = f,
	})
	-- Low walls with gaps.
	for side = 0, 3 do
		local rot = CFrame.Angles(0, side * math.pi / 2, 0)
		for seg = -2, 2 do
			if seg ~= 0 then
				part({
					size = Vector3.new(56, 10, 4),
					cf = CFrame.new(center) * rot * CFrame.new(seg * 66, 5, -size / 2 + 2),
					color = STEEL,
					material = Enum.Material.DiamondPlate,
					name = "Wall",
					parent = f,
				})
			end
		end
	end
	-- Cover: symmetric so neither team gets the better spawn.
	local rng = rngFrom(100 + index)
	for _ = 1, 9 do
		local x = (rng() * 2 - 1) * 120
		local z = (rng() * 2 - 1) * 70
		local w = 8 + rng() * 18
		local h = 4 + rng() * 9
		local d = 6 + rng() * 10
		local yaw = rng() * math.pi
		for _, s in { 1, -1 } do
			crate(
				CFrame.new(center + Vector3.new(x * s, h / 2, z * s)) * CFrame.Angles(0, yaw, 0),
				Vector3.new(w, h, d),
				nil,
				f
			)
		end
	end
	-- Ramps to jump off.
	for _, s in { 1, -1 } do
		part({
			size = Vector3.new(18, 6, 26),
			cf = CFrame.new(center + Vector3.new(s * 60, 3, 0)) * CFrame.Angles(0, if s > 0 then 0 else math.pi, 0),
			color = Color3.fromRGB(120, 110, 96),
			material = Enum.Material.Metal,
			shape = "wedge",
			name = "Ramp",
			parent = f,
		})
	end
	-- Central pillar of glowing scrap.
	local pillar = part({
		size = Vector3.new(10, 24, 10),
		cf = CFrame.new(center + Vector3.new(0, 12, 0)),
		color = DARK,
		material = Enum.Material.Metal,
		name = "Pillar",
		parent = f,
	})
	part({
		size = Vector3.new(11, 2, 11),
		cf = pillar.CFrame * CFrame.new(0, 8, 0),
		color = Color3.fromRGB(255, 140, 40),
		material = Enum.Material.Neon,
		name = "Band",
		parent = f,
	})
	local spawns: { [number]: { CFrame } } = { {}, {} }
	for i = 1, 4 do
		local x = (i - 2.5) * 34
		table.insert(spawns[1], CFrame.lookAt(center + Vector3.new(x, 0, 140), center + Vector3.new(x, 0, 0)))
		table.insert(spawns[2], CFrame.lookAt(center + Vector3.new(-x, 0, -140), center + Vector3.new(-x, 0, 0)))
	end
	for t = 1, 2 do
		local z = if t == 1 then 150 else -150
		part({
			size = Vector3.new(150, 0.4, 16),
			cf = CFrame.new(center + Vector3.new(0, 0.2, z)),
			color = if t == 1 then Color3.fromRGB(60, 150, 255) else Color3.fromRGB(255, 70, 70),
			material = Enum.Material.Neon,
			name = "SpawnStrip",
			parent = f,
			collide = false,
		})
	end
	return { index = index, center = center, spawns = spawns, radius = 160 }
end

local function buildRaid()
	local f = folder("Crater", World.MapFolder)
	local c = World.RaidCenter
	part({
		size = Vector3.new(4, 420, 420),
		cf = CFrame.new(c - Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(70, 58, 52),
		material = Enum.Material.Basalt,
		shape = "cylinder",
		name = "CraterFloor",
		parent = f,
	})
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * 205, 0, math.sin(a) * 205)
		part({
			size = Vector3.new(30, 18 + (i % 3) * 8, 14),
			cf = CFrame.lookAt(p + Vector3.new(0, 9, 0), c + Vector3.new(0, 9, 0)),
			color = Color3.fromRGB(80, 64, 56),
			material = Enum.Material.Slate,
			name = "Rim",
			parent = f,
		})
	end
	-- Lava cracks for mood.
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + 0.3
		part({
			size = Vector3.new(2, 0.3, 120),
			cf = CFrame.new(c + Vector3.new(math.cos(a) * 90, 0.1, math.sin(a) * 90)) * CFrame.Angles(0, a, 0),
			color = Color3.fromRGB(255, 90, 30),
			material = Enum.Material.Neon,
			name = "Crack",
			parent = f,
			collide = false,
		})
	end
end

local boardLabel: TextLabel? = nil

local function buildHub()
	local f = folder("Hub", World.MapFolder)
	local c = World.HubCenter
	part({
		size = Vector3.new(4, 400, 400),
		cf = CFrame.new(c - Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color = Color3.fromRGB(110, 106, 100),
		material = Enum.Material.Concrete,
		shape = "cylinder",
		name = "Plaza",
		parent = f,
	})
	-- Neon ring lines guide the eye to the BATTLE gate.
	for r = 1, 2 do
		for i = 0, 23 do
			local a = i / 24 * math.pi * 2
			local rad = 60 * r
			part({
				size = Vector3.new(1, 0.2, rad * 0.24),
				cf = CFrame.new(c + Vector3.new(math.cos(a) * rad, 0.1, math.sin(a) * rad)) * CFrame.Angles(0, -a, 0),
				color = Color3.fromRGB(255, 170, 40),
				material = Enum.Material.Neon,
				name = "Ring",
				parent = f,
				collide = false,
			})
		end
	end
	-- Battle gate (north).
	local gate = c + Vector3.new(0, 0, -175)
	for _, s in { -1, 1 } do
		part({
			size = Vector3.new(8, 40, 8),
			cf = CFrame.new(gate + Vector3.new(s * 26, 20, 0)),
			color = STEEL,
			material = Enum.Material.DiamondPlate,
			name = "GatePost",
			parent = f,
		})
	end
	local lintel = part({
		size = Vector3.new(64, 8, 10),
		cf = CFrame.new(gate + Vector3.new(0, 42, 0)),
		color = Color3.fromRGB(255, 120, 30),
		material = Enum.Material.Neon,
		name = "BattleGate",
		parent = f,
	})
	sign(lintel, "BATTLE", Color3.fromRGB(255, 220, 120), 8)
	-- Raid portal (west): a broken Colossus head.
	local raid = c + Vector3.new(-175, 0, 0)
	local head = part({
		size = Vector3.new(28, 22, 22),
		cf = CFrame.new(raid + Vector3.new(0, 11, 0)) * CFrame.Angles(0, 0, 0.15),
		color = Color3.fromRGB(70, 60, 56),
		material = Enum.Material.CorrodedMetal,
		name = "ColossusHead",
		parent = f,
	})
	for _, s in { -1, 1 } do
		part({
			size = Vector3.new(5, 5, 2),
			cf = head.CFrame * CFrame.new(s * 6, 3, 11),
			color = Color3.fromRGB(255, 60, 40),
			material = Enum.Material.Neon,
			name = "Eye",
			parent = f,
		})
	end
	sign(head, "COLOSSUS RAID", Color3.fromRGB(255, 110, 90), 16)
	-- Garage bays (south).
	for i = 1, 8 do
		local x = (i - 4.5) * 34
		local cf = CFrame.new(c + Vector3.new(x, 0.5, 150))
		local pad = part({
			size = Vector3.new(28, 1, 28),
			cf = cf,
			color = Color3.fromRGB(58, 62, 70),
			material = Enum.Material.DiamondPlate,
			name = "Bay" .. i,
			parent = f,
		})
		part({
			size = Vector3.new(28, 0.2, 1),
			cf = cf * CFrame.new(0, 0.6, -13.5),
			color = Color3.fromRGB(255, 200, 40),
			material = Enum.Material.Neon,
			name = "BayEdge",
			parent = f,
			collide = false,
		})
		sign(pad, "BAY " .. i, Color3.fromRGB(255, 210, 90), 3)
		table.insert(World.GaragePads, CFrame.new(c + Vector3.new(x, 1, 150)))
	end
	-- Test range (east) with target lanes.
	local range = c + Vector3.new(150, 0, 0)
	for i = 1, 4 do
		table.insert(World.DummySpots, CFrame.lookAt(range + Vector3.new(30, 0, (i - 2.5) * 30), range))
	end
	local rangeSign = part({
		size = Vector3.new(2, 10, 40),
		cf = CFrame.new(range + Vector3.new(50, 5, 0)),
		color = DARK,
		material = Enum.Material.Metal,
		name = "RangeWall",
		parent = f,
	})
	sign(rangeSign, "TEST RANGE", Color3.fromRGB(120, 255, 160), 9)
	-- Merchant stall, refinery and market board (decor + labels; actions are on the HUD).
	local stall = part({
		size = Vector3.new(20, 10, 12),
		cf = CFrame.new(c + Vector3.new(-110, 5, 100)),
		color = Color3.fromRGB(120, 80, 160),
		material = Enum.Material.Fabric,
		name = "MerchantStall",
		parent = f,
	})
	sign(stall, "DRIFTING MERCHANT", Color3.fromRGB(220, 170, 255), 9)
	local refinery = part({
		size = Vector3.new(14, 36, 14),
		cf = CFrame.new(c + Vector3.new(110, 18, 110)),
		color = RUST,
		material = Enum.Material.CorrodedMetal,
		name = "Refinery",
		shape = nil,
		parent = f,
	})
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate = 6
	smoke.Lifetime = NumberRange.new(4, 6)
	smoke.Speed = NumberRange.new(6, 9)
	smoke.Size = NumberSequence.new(4, 12)
	smoke.Transparency = NumberSequence.new(0.4, 1)
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.Color = ColorSequence.new(Color3.fromRGB(90, 86, 80))
	smoke.Parent = refinery
	sign(refinery, "REFINERY", Color3.fromRGB(255, 180, 110), 22)
	local board = part({
		size = Vector3.new(44, 22, 2),
		cf = CFrame.lookAt(c + Vector3.new(110, 14, -110), c + Vector3.new(0, 14, 0)),
		color = DARK,
		material = Enum.Material.Metal,
		name = "LiveBoard",
		parent = f,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(880, 440)
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	label.TextColor3 = Color3.fromRGB(140, 255, 190)
	label.Font = Enum.Font.Code
	label.TextSize = 30
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Text = "SCRAP TITANS LIVE"
	label.Parent = gui
	gui.Parent = board
	boardLabel = label
	-- Spawn points around the plaza center, facing the gate.
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * 24, 0, 40 + math.sin(a) * 18)
		table.insert(World.HubSpawns, CFrame.lookAt(p, p + Vector3.new(0, 0, -1)))
	end
end

function World.setBoard(text: string)
	if boardLabel then
		boardLabel.Text = text
	end
end

-- Lighting and the hourly storm look.
local atmosphere: Atmosphere
local stormEmitters: { ParticleEmitter } = {}
local correction: ColorCorrectionEffect

local function buildSky()
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") or child:IsA("Sky") or child:IsA("PostEffect") then
			child:Destroy()
		end
	end
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.32
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(230, 190, 150)
	atmosphere.Decay = Color3.fromRGB(150, 100, 70)
	atmosphere.Glare = 0.4
	atmosphere.Haze = 1.6
	atmosphere.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 14
	sky.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.4
	bloom.Parent = Lighting
	correction = Instance.new("ColorCorrectionEffect")
	correction.Saturation = 0.08
	correction.Contrast = 0.08
	correction.TintColor = Color3.fromRGB(255, 246, 236)
	correction.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.05
	rays.Parent = Lighting
	-- Storm emitters above the hub and every arena; off until a Scrapstorm.
	local centers = { World.HubCenter, World.RaidCenter }
	for _, a in World.Arenas do
		table.insert(centers, a.center)
	end
	for _, c in centers do
		local cloud = part({
			size = Vector3.new(420, 1, 420),
			cf = CFrame.new(c + Vector3.new(0, 90, 0)),
			color = Color3.new(0, 0, 0),
			transparency = 1,
			collide = false,
			name = "StormCloud",
			parent = World.FxFolder,
		})
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 120, 40))
		e.LightEmission = 0.8
		e.Rate = 0
		e.Lifetime = NumberRange.new(2.5, 3.5)
		e.Speed = NumberRange.new(30, 45)
		e.Size = NumberSequence.new(0.6, 0.2)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Acceleration = Vector3.new(14, 0, 6)
		e.Parent = cloud
		table.insert(stormEmitters, e)
	end
end

function World.setStorm(active: boolean)
	local info = TweenInfo.new(3)
	TweenService:Create(atmosphere, info, {
		Density = if active then 0.5 else 0.32,
		Color = if active then Color3.fromRGB(255, 160, 90) else Color3.fromRGB(230, 190, 150),
	}):Play()
	TweenService:Create(correction, info, {
		TintColor = if active then Color3.fromRGB(255, 214, 180) else Color3.fromRGB(255, 246, 236),
	}):Play()
	for _, e in stormEmitters do
		e.Rate = if active then 260 else 0
	end
end

function World.setRampage(active: boolean)
	local crack = World.MapFolder:FindFirstChild("Crater")
	if crack then
		for _, p in crack:GetChildren() do
			if p:IsA("BasePart") and p.Name == "Crack" then
				p.Color = if active then Color3.fromRGB(255, 30, 30) else Color3.fromRGB(255, 90, 30)
				p.Size = Vector3.new(if active then 4 else 2, 0.3, 120)
			end
		end
	end
end

function World.build()
	buildTerrain()
	buildHub()
	local centers = { Vector3.new(700, 0, 0), Vector3.new(1250, 0, 0), Vector3.new(1800, 0, 0) }
	for i, c in centers do
		table.insert(World.Arenas, buildArena(i, c))
	end
	buildRaid()
	buildSky()
end

return World
