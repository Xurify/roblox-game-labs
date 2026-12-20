--!strict
-- Builds the whole world from primitives: the hub plaza, the Neon Yard and the Skyway
-- (moving Prismatic platforms over a void). Also lighting, terrain and hub stalls.
local Lighting = game:GetService("Lighting")

local Ctx = require(script.Parent.Ctx)

type ArenaInfo = Ctx.ArenaInfo

local Arena = {}

local HUB_CENTER = Vector3.new(0, 0, -170)
Arena.hubCenter = HUB_CENTER
Arena.hubRadius = 40

local root = Ctx.folder("World")

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	if not props.Parent then
		p.Parent = root
	end
	return p
end

local function sign(parent: BasePart, face: Enum.NormalId, text: string, color: Color3): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	return label
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
end

local function pole(pos: Vector3, color: Color3, parent: Instance)
	part({
		Name = "Pole",
		Size = Vector3.new(1, 18, 1),
		Position = pos + Vector3.new(0, 9, 0),
		Color = Color3.fromRGB(40, 44, 60),
		Material = Enum.Material.Metal,
		Parent = parent,
	})
	local lamp = part({
		Name = "Lamp",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.4, 2.4, 2.4),
		Position = pos + Vector3.new(0, 18.5, 0),
		Color = color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = parent,
	})
	light(lamp, color, 40, 2)
end

local function pad(pos: Vector3, color: Color3, parent: Instance)
	local p = part({
		Name = "BallPad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 6, 6),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = parent,
	})
	light(p, color, 10, 1)
end

local function setupLighting()
	Lighting.Ambient = Color3.fromRGB(70, 70, 90)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 120, 140)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	if not Lighting:FindFirstChildOfClass("Sky") then
		local sky = Instance.new("Sky")
		sky.SunAngularSize = 14
		sky.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local a = Instance.new("Atmosphere")
		a.Density = 0.28
		a.Offset = 0.2
		a.Color = Color3.fromRGB(200, 190, 255)
		a.Decay = Color3.fromRGB(110, 90, 160)
		a.Glare = 0.4
		a.Haze = 1.4
		a.Parent = Lighting
	end
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.15
	cc.Contrast = 0.08
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Parent = Lighting
end

local function setupTerrain()
	local terrain = workspace.Terrain
	local ok = pcall(function()
		terrain:FillBlock(CFrame.new(150, -12, -60), Vector3.new(900, 8, 560), Enum.Material.Grass)
		terrain:FillBlock(CFrame.new(150, -16, -60), Vector3.new(1100, 4, 760), Enum.Material.Water)
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2
			local pos = Vector3.new(math.cos(a) * 330 + 150, -6, math.sin(a) * 250 - 60)
			terrain:FillBall(pos, 26 + (i % 4) * 8, Enum.Material.Rock)
		end
	end)
	if not ok then
		warn("[Dodgeblitz Arena] terrain fill skipped")
	end
end

-- Hub plaza: where players spawn and wait. Stalls open menus through ProximityPrompts.
local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = root
	part({
		Name = "Plaza",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, 100, 100),
		CFrame = CFrame.new(HUB_CENTER + Vector3.new(0, -2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(64, 70, 96),
		Material = Enum.Material.Pavement,
		Parent = hub,
	})
	part({
		Name = "Ring",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 70, 70),
		CFrame = CFrame.new(HUB_CENTER + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(110, 80, 255),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = hub,
	})
	part({
		Name = "RingInner",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 68, 68),
		CFrame = CFrame.new(HUB_CENTER + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(64, 70, 96),
		Material = Enum.Material.Pavement,
		CanCollide = false,
		Parent = hub,
	})
	-- fountain: a glowing ball on a plinth that sprays sparks
	part({
		Name = "Plinth",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3, 12, 12),
		CFrame = CFrame.new(HUB_CENTER + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(40, 44, 60),
		Material = Enum.Material.Marble,
		Parent = hub,
	})
	local orb = part({
		Name = "Orb",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(6, 6, 6),
		Position = HUB_CENTER + Vector3.new(0, 7, 0),
		Color = Color3.fromRGB(255, 90, 70),
		Material = Enum.Material.Neon,
		Parent = hub,
	})
	light(orb, Color3.fromRGB(255, 120, 90), 30, 2)
	local spray = Instance.new("ParticleEmitter")
	spray.Rate = 30
	spray.Speed = NumberRange.new(10, 18)
	spray.SpreadAngle = Vector2.new(25, 25)
	spray.Lifetime = NumberRange.new(1, 1.6)
	spray.Acceleration = Vector3.new(0, -30, 0)
	spray.Color = ColorSequence.new(Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 80, 60))
	spray.Size = NumberSequence.new(0.5, 0)
	spray.LightEmission = 1
	spray.Parent = orb

	local stalls = {
		{ id = "shop", label = "BAZAAR", pos = Vector3.new(-30, 0, 0), color = Color3.fromRGB(255, 190, 60) },
		{ id = "boxes", label = "VAULT", pos = Vector3.new(30, 0, 0), color = Color3.fromRGB(90, 200, 255) },
		{ id = "trade", label = "TRADE", pos = Vector3.new(0, 0, -32), color = Color3.fromRGB(120, 255, 160) },
		{ id = "crew", label = "CREWS", pos = Vector3.new(-22, 0, -24), color = Color3.fromRGB(255, 110, 180) },
		{ id = "locker", label = "LOCKER", pos = Vector3.new(22, 0, -24), color = Color3.fromRGB(190, 140, 255) },
		{ id = "quests", label = "QUESTS", pos = Vector3.new(0, 0, 32), color = Color3.fromRGB(255, 240, 120) },
	}
	for _, s in stalls do
		local base = HUB_CENTER + s.pos
		local look = CFrame.lookAt(base, Vector3.new(HUB_CENTER.X, base.Y, HUB_CENTER.Z))
		local counter = part({
			Name = "Stall_" .. s.id,
			Size = Vector3.new(10, 4, 4),
			CFrame = look * CFrame.new(0, 2, 0),
			Color = Color3.fromRGB(50, 54, 74),
			Material = Enum.Material.WoodPlanks,
			Parent = hub,
		})
		part({
			Name = "Awning",
			Size = Vector3.new(12, 0.6, 6),
			CFrame = look * CFrame.new(0, 9, 0.5) * CFrame.Angles(math.rad(-12), 0, 0),
			Color = s.color,
			Material = Enum.Material.Fabric,
			Parent = hub,
		})
		for _, x in { -5.5, 5.5 } do
			part({
				Name = "Post",
				Size = Vector3.new(0.6, 9, 0.6),
				CFrame = look * CFrame.new(x, 4.5, 2),
				Color = Color3.fromRGB(40, 44, 60),
				Parent = hub,
			})
		end
		local board = part({
			Name = "Board",
			Size = Vector3.new(10, 2.6, 0.4),
			CFrame = look * CFrame.new(0, 7, 1.2),
			Color = Color3.fromRGB(25, 25, 35),
			Parent = hub,
		})
		sign(board, Enum.NormalId.Front, s.label, s.color)
		local glow = part({
			Name = "Glow",
			Size = Vector3.new(10.2, 0.3, 4.2),
			CFrame = look * CFrame.new(0, 4.1, 0),
			Color = s.color,
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = hub,
		})
		light(glow, s.color, 14, 1.2)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open"
		prompt.ObjectText = s.label
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = counter
		local id = s.id
		prompt.Triggered:Connect(function(player)
			if Ctx.hooks.prompt then
				Ctx.hooks.prompt(player, id)
			end
		end)
	end
	-- crew flags around the crew stall
	for i, c in Ctx.Config.BotCrews do
		local base = HUB_CENTER + Vector3.new(-34 + i * 4, 0, -34)
		part({
			Name = "FlagPole",
			Size = Vector3.new(0.4, 12, 0.4),
			Position = base + Vector3.new(0, 6, 0),
			Color = Color3.fromRGB(200, 200, 210),
			Material = Enum.Material.Metal,
			Parent = hub,
		})
		local flag = part({
			Name = "Flag_" .. c.id,
			Size = Vector3.new(0.2, 3, 4),
			Position = base + Vector3.new(0, 10, 2),
			Color = Ctx.color(c.c1),
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = hub,
		})
		sign(flag, Enum.NormalId.Right, c.tag, Ctx.color(c.c2))
		sign(flag, Enum.NormalId.Left, c.tag, Ctx.color(c.c2))
	end
	-- arena gate: the countdown sign
	local gateZ = 45
	for _, x in { -12, 12 } do
		part({
			Name = "GatePillar",
			Size = Vector3.new(3, 22, 3),
			Position = HUB_CENTER + Vector3.new(x, 11, gateZ),
			Color = Color3.fromRGB(40, 44, 60),
			Material = Enum.Material.Metal,
			Parent = hub,
		})
	end
	local lintel = part({
		Name = "GateSign",
		Size = Vector3.new(28, 6, 2),
		Position = HUB_CENTER + Vector3.new(0, 24, gateZ),
		Color = Color3.fromRGB(25, 25, 35),
		Parent = hub,
	})
	Arena.gateLabel = sign(lintel, Enum.NormalId.Back, "NEXT ROUND", Color3.fromRGB(255, 220, 90))
	sign(lintel, Enum.NormalId.Front, "DODGEBLITZ ARENA", Color3.fromRGB(255, 120, 90))
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		pole(HUB_CENTER + Vector3.new(math.cos(a) * 46, 0, math.sin(a) * 46), Color3.fromRGB(255, 180, 120), hub)
	end
end

local arenas: { [string]: ArenaInfo } = {}

local function buildYard(): ArenaInfo
	local f = Instance.new("Folder")
	f.Name = "NeonYard"
	f.Parent = root
	local c = Vector3.new(0, 0, 0)
	part({
		Name = "Floor",
		Size = Vector3.new(170, 4, 120),
		Position = c + Vector3.new(0, -2, 0),
		Color = Color3.fromRGB(46, 50, 70),
		Material = Enum.Material.Concrete,
		Parent = f,
	})
	part({
		Name = "SideA",
		Size = Vector3.new(80, 0.1, 104),
		Position = c + Vector3.new(-42, 0.05, 0),
		Color = Color3.fromRGB(50, 90, 170),
		Transparency = 0.55,
		CanCollide = false,
		Parent = f,
	})
	part({
		Name = "SideB",
		Size = Vector3.new(80, 0.1, 104),
		Position = c + Vector3.new(42, 0.05, 0),
		Color = Color3.fromRGB(180, 60, 60),
		Transparency = 0.55,
		CanCollide = false,
		Parent = f,
	})
	part({
		Name = "Midline",
		Size = Vector3.new(1, 0.2, 104),
		Position = c + Vector3.new(0, 0.1, 0),
		Color = Color3.fromRGB(255, 240, 200),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = f,
	})
	for _, wall in
		{
			{ Vector3.new(0, 12, 56), Vector3.new(170, 24, 2) },
			{ Vector3.new(0, 12, -56), Vector3.new(170, 24, 2) },
			{ Vector3.new(84, 12, 0), Vector3.new(2, 24, 114) },
			{ Vector3.new(-84, 12, 0), Vector3.new(2, 24, 114) },
		}
	do
		part({
			Name = "Wall",
			Size = wall[2],
			Position = c + wall[1],
			Color = Color3.fromRGB(140, 120, 255),
			Material = Enum.Material.ForceField,
			Transparency = 0.3,
			Parent = f,
		})
		part({
			Name = "WallTrim",
			Size = Vector3.new(wall[2].X, 0.6, wall[2].Z) + Vector3.new(0.4, 0, 0.4),
			Position = c + Vector3.new(wall[1].X, 0.3, wall[1].Z),
			Color = Color3.fromRGB(120, 90, 255),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = f,
		})
	end
	for _, pos in { Vector3.new(-34, 0, -24), Vector3.new(-34, 0, 24), Vector3.new(34, 0, -24), Vector3.new(34, 0, 24) } do
		part({
			Name = "Crate",
			Size = Vector3.new(6, 5, 6),
			Position = c + pos + Vector3.new(0, 2.5, 0),
			Color = Color3.fromRGB(70, 76, 100),
			Material = Enum.Material.DiamondPlate,
			Parent = f,
		})
		part({
			Name = "CrateTrim",
			Size = Vector3.new(6.2, 0.3, 6.2),
			Position = c + pos + Vector3.new(0, 5.1, 0),
			Color = Color3.fromRGB(255, 200, 90),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = f,
		})
	end
	for _, x in { -56, 56 } do
		part({
			Name = "LowWall",
			Size = Vector3.new(2, 3, 18),
			Position = c + Vector3.new(x, 1.5, 0),
			Color = Color3.fromRGB(80, 86, 110),
			Material = Enum.Material.Concrete,
			Parent = f,
		})
	end
	local pads = {}
	for _, pos in
		{
			Vector3.new(-12, 0, -32),
			Vector3.new(-12, 0, 0),
			Vector3.new(-12, 0, 32),
			Vector3.new(12, 0, -32),
			Vector3.new(12, 0, 0),
			Vector3.new(12, 0, 32),
		}
	do
		pad(c + pos, Color3.fromRGB(255, 120, 80), f)
		table.insert(pads, c + pos + Vector3.new(0, 2, 0))
	end
	for i = 0, 5 do
		local x = -75 + i * 30
		pole(c + Vector3.new(x, 0, 62), Color3.fromRGB(150, 200, 255), f)
		pole(c + Vector3.new(x, 0, -62), Color3.fromRGB(255, 150, 200), f)
	end
	local spawnsF = {}
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		table.insert(spawnsF, c + Vector3.new(math.cos(a) * 55, 3, math.sin(a) * 38))
	end
	return {
		id = "yard",
		name = "Neon Yard",
		center = c,
		halfWidth = 78,
		halfDepth = 50,
		floorY = 0,
		killY = -30,
		pads = pads,
		spawnsA = {
			c + Vector3.new(-62, 3, -18),
			c + Vector3.new(-62, 3, 0),
			c + Vector3.new(-62, 3, 18),
			c + Vector3.new(-70, 3, 30),
		},
		spawnsB = {
			c + Vector3.new(62, 3, -18),
			c + Vector3.new(62, 3, 0),
			c + Vector3.new(62, 3, 18),
			c + Vector3.new(70, 3, -30),
		},
		spawnsF = spawnsF,
		gap = 0,
	}
end

-- Skyway: two decks in the sky over a void, bridged by sliding platforms (PrismaticConstraint servos).
local platforms: { { cons: PrismaticConstraint, a: number, b: number, period: number, phase: number } } = {}

local function slider(
	parent: Instance,
	anchorPos: Vector3,
	axis: CFrame,
	size: Vector3,
	color: Color3,
	range: number,
	period: number,
	phase: number
)
	local anchor = part({
		Name = "SliderAnchor",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(anchorPos) * axis,
		Transparency = 1,
		CanCollide = false,
		Parent = parent,
	})
	local plat = part({
		Name = "MovingPlatform",
		Anchored = false,
		Size = size,
		CFrame = CFrame.new(anchorPos),
		Color = color,
		Material = Enum.Material.Glass,
		Transparency = 0.1,
		Parent = parent,
	})
	part({
		Name = "PlatformGlow",
		Anchored = false,
		Size = Vector3.new(size.X + 0.2, 0.3, size.Z + 0.2),
		CFrame = CFrame.new(anchorPos - Vector3.new(0, size.Y / 2, 0)),
		Color = color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Massless = true,
		Parent = parent,
	})
	local glow = parent:FindFirstChild("PlatformGlow", false)
	local a0 = Instance.new("Attachment")
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Parent = plat
	a1.WorldCFrame = a0.WorldCFrame
	local cons = Instance.new("PrismaticConstraint")
	cons.Attachment0 = a0
	cons.Attachment1 = a1
	cons.ActuatorType = Enum.ActuatorType.Servo
	cons.ServoMaxForce = 1e8
	cons.Speed = range / (period * 0.4)
	cons.LimitsEnabled = true
	cons.LowerLimit = -range
	cons.UpperLimit = range
	cons.Parent = plat
	if glow and glow:IsA("BasePart") then
		glow.Name = "PlatformGlowWelded"
		local w = Instance.new("WeldConstraint")
		w.Part0 = plat
		w.Part1 = glow
		w.Parent = glow
	end
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = a1
	align.RigidityEnabled = true
	align.CFrame = CFrame.new()
	align.Parent = plat
	table.insert(platforms, { cons = cons, a = -range, b = range, period = period, phase = phase })
	task.defer(function()
		pcall(function()
			plat:SetNetworkOwner(nil)
		end)
	end)
end

local function buildSkyway(): ArenaInfo
	local f = Instance.new("Folder")
	f.Name = "Skyway"
	f.Parent = root
	local c = Vector3.new(600, 40, 0)
	for side = -1, 1, 2 do
		local deck = part({
			Name = "Deck",
			Size = Vector3.new(60, 4, 110),
			Position = c + Vector3.new(side * 48, -2, 0),
			Color = if side < 0 then Color3.fromRGB(50, 80, 150) else Color3.fromRGB(150, 60, 70),
			Material = Enum.Material.Metal,
			Parent = f,
		})
		light(deck, Color3.fromRGB(200, 200, 255), 30, 0.5)
		part({
			Name = "Edge",
			Size = Vector3.new(0.8, 0.4, 110),
			Position = c + Vector3.new(side * 18.2, 0.2, 0),
			Color = Color3.fromRGB(255, 220, 90),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = f,
		})
		part({
			Name = "Rail",
			Size = Vector3.new(60, 3, 1),
			Position = c + Vector3.new(side * 48, 1.5, 55),
			Color = Color3.fromRGB(140, 120, 255),
			Material = Enum.Material.ForceField,
			Parent = f,
		})
		part({
			Name = "Rail",
			Size = Vector3.new(60, 3, 1),
			Position = c + Vector3.new(side * 48, 1.5, -55),
			Color = Color3.fromRGB(140, 120, 255),
			Material = Enum.Material.ForceField,
			Parent = f,
		})
		part({
			Name = "BackRail",
			Size = Vector3.new(1, 3, 110),
			Position = c + Vector3.new(side * 78, 1.5, 0),
			Color = Color3.fromRGB(140, 120, 255),
			Material = Enum.Material.ForceField,
			Parent = f,
		})
		-- an elevator perch on each deck
		slider(
			f,
			c + Vector3.new(side * 60, 1, 30 * side),
			CFrame.Angles(0, 0, math.rad(90)),
			Vector3.new(8, 1, 8),
			Color3.fromRGB(120, 255, 200),
			6,
			6,
			side
		)
	end
	-- three sliding bridges in the gap, moving along Z
	for i = -1, 1 do
		slider(
			f,
			c + Vector3.new(i * 11, -0.5, 0),
			CFrame.Angles(0, math.rad(90), 0),
			Vector3.new(10, 1, 14),
			Color3.fromRGB(255, 160, 80),
			36,
			7 + i,
			i * 1.7
		)
	end
	local pads = {}
	for _, pos in
		{
			Vector3.new(-26, 0, -30),
			Vector3.new(-26, 0, 30),
			Vector3.new(-40, 0, 0),
			Vector3.new(26, 0, -30),
			Vector3.new(26, 0, 30),
			Vector3.new(40, 0, 0),
		}
	do
		pad(c + pos, Color3.fromRGB(120, 255, 200), f)
		table.insert(pads, c + pos + Vector3.new(0, 2, 0))
	end
	local spawnsF = {}
	for i = 1, 8 do
		local side = if i % 2 == 0 then 1 else -1
		table.insert(spawnsF, c + Vector3.new(side * (35 + (i % 3) * 12), 3, -40 + i * 10))
	end
	return {
		id = "skyway",
		name = "Skyway",
		center = c,
		halfWidth = 76,
		halfDepth = 52,
		floorY = 40,
		killY = 10,
		pads = pads,
		spawnsA = {
			c + Vector3.new(-66, 3, -18),
			c + Vector3.new(-66, 3, 0),
			c + Vector3.new(-66, 3, 18),
			c + Vector3.new(-70, 3, 34),
		},
		spawnsB = {
			c + Vector3.new(66, 3, -18),
			c + Vector3.new(66, 3, 0),
			c + Vector3.new(66, 3, 18),
			c + Vector3.new(70, 3, -34),
		},
		spawnsF = spawnsF,
		gap = 18,
	}
end

function Arena.build()
	setupLighting()
	setupTerrain()
	buildHub()
	arenas.yard = buildYard()
	arenas.skyway = buildSkyway()
end

function Arena.get(id: string): ArenaInfo
	return arenas[id] or arenas.yard
end

-- Drives the sliding platforms back and forth (servo targets on a sine schedule).
function Arena.step(now: number)
	for _, p in platforms do
		local s = math.sin((now / p.period + p.phase) * math.pi * 2)
		p.cons.TargetPosition = if s > 0 then p.b else p.a
	end
end

function Arena.hubPoint(rand: () -> number): Vector3
	local a = rand() * math.pi * 2
	local r = 8 + rand() * (Arena.hubRadius - 12)
	return HUB_CENTER + Vector3.new(math.cos(a) * r, 3, math.sin(a) * r)
end

-- Where a ball that ends its flight at `pos` comes to rest: inside the arena, never in the void.
function Arena.landing(info: ArenaInfo, pos: Vector3, preferSide: number?): Vector3
	local c = info.center
	local x = math.clamp(pos.X - c.X, -info.halfWidth + 3, info.halfWidth - 3)
	local z = math.clamp(pos.Z - c.Z, -info.halfDepth + 3, info.halfDepth - 3)
	if info.gap > 0 and math.abs(x) < info.gap + 2 then
		local side = if x ~= 0 then math.sign(x) else (preferSide or 1)
		x = side * (info.gap + 4)
	end
	return Vector3.new(c.X + x, info.floorY + 2, c.Z + z)
end

-- Which half a point is on: -1 (team A), 1 (team B).
function Arena.sideOf(info: ArenaInfo, pos: Vector3): number
	return if pos.X < info.center.X then -1 else 1
end

return Arena
