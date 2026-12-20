--!strict
-- Builds the whole place from engine primitives: terrain, lighting, the hub with its
-- stations, and three arenas. No asset ids anywhere.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local World = {}

World.Hub = Vector3.new(0, 0, 0)
World.Spawn = Vector3.new(0, 3, 34)
World.Anvil = Vector3.new(-20, 0, 6)
World.Smelter = Vector3.new(-30, 0, -12)
World.Merchant = Vector3.new(24, 0, -6)
World.Board = Vector3.new(24, 0, 14)
World.Chest = Vector3.new(-8, 0, -8)
World.Dummies = { Vector3.new(-7, 0, 20), Vector3.new(0, 0, 18), Vector3.new(7, 0, 20) }
World.Portals = (
	{
		pit = Vector3.new(-14, 0, -30),
		boss = Vector3.new(0, 0, -36),
		duel = Vector3.new(14, 0, -30),
	}
) :: { [string]: Vector3 }
export type ArenaDef = { center: Vector3, radius: number }
World.Arenas = (
	{
		pit = { center = Vector3.new(0, 0, -260), radius = 46 },
		boss = { center = Vector3.new(260, 0, 0), radius = 50 },
		duel = { center = Vector3.new(-260, 0, 0), radius = 26 },
	}
) :: { [string]: ArenaDef }

local root: Folder
World.Stations = {} :: { [string]: BasePart }

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end
World.rgb = rgb

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = props.Parent or root
	return p
end
World.part = part

local function light(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

local function sign(parent: BasePart, text: string, color: Color3, height: number)
	local bb = Instance.new("BillboardGui")
	-- Stud-based size scales naturally with distance so hub signs never pile up from spawn.
	bb.Size = UDim2.fromScale(6.5, 1.4)
	bb.StudsOffset = Vector3.new(0, height, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 75
	bb.LightInfluence = 0
	bb.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextStrokeTransparency = 0.25
	t.Parent = bb
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 10
	limit.MaxTextSize = 26
	limit.Parent = t
end
World.sign = sign

local function prompt(parent: BasePart, action: string, object: string, key: Enum.KeyCode): ProximityPrompt
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.KeyboardKeyCode = key
	pp.GamepadKeyCode = Enum.KeyCode.ButtonX
	pp.MaxActivationDistance = 14
	pp.HoldDuration = 0
	pp.RequiresLineOfSight = false
	pp.Parent = parent
	return pp
end
World.prompt = prompt

local function fire(parent: BasePart, color: Color3, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color, Color3.fromRGB(255, 230, 120))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(3, 6)
	e.SpreadAngle = Vector2.new(18, 18)
	e.Rate = rate
	e.Parent = parent
end

local function lighting()
	Lighting.Ambient = Color3.fromRGB(70, 60, 60)
	Lighting.FogEnd = 900
	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.32
	atmo.Haze = 1.4
	atmo.Color = Color3.fromRGB(255, 205, 170)
	atmo.Decay = Color3.fromRGB(120, 80, 90)
	atmo.Glare = 0.4
	atmo.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 14
	sky.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.12
	cc.Contrast = 0.08
	cc.TintColor = Color3.fromRGB(255, 244, 232)
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Parent = Lighting
end

local function terrain()
	local t = Workspace.Terrain
	t:FillBlock(CFrame.new(0, -6, 0), Vector3.new(760, 12, 760), Enum.Material.Ground)
	t:FillBlock(CFrame.new(0, -0.5, 10), Vector3.new(120, 1, 110), Enum.Material.Cobblestone)
	t:FillBlock(CFrame.new(0, -0.5, -150), Vector3.new(16, 1, 220), Enum.Material.Basalt)
	t:FillBlock(CFrame.new(150, -0.5, 0), Vector3.new(220, 1, 16), Enum.Material.Basalt)
	t:FillBlock(CFrame.new(-150, -0.5, 0), Vector3.new(220, 1, 16), Enum.Material.Basalt)
	-- Grass patches and a rocky rim so the horizon is not flat.
	for i = 1, 26 do
		local a = i / 26 * math.pi * 2
		local r = 330 + (i % 3) * 18
		t:FillBall(Vector3.new(math.cos(a) * r, 6, math.sin(a) * r), 40 + (i % 4) * 8, Enum.Material.Rock)
	end
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2 + 0.3
		t:FillCylinder(
			CFrame.new(math.cos(a) * 75, -0.2, math.sin(a) * 75),
			1,
			14 + (i % 3) * 4,
			Enum.Material.LeafyGrass
		)
	end
end

local function hub()
	-- Plaza ring and central brazier.
	part({
		Name = "Plaza",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 70, 70),
		CFrame = CFrame.new(0, -0.35, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(78, 72, 70),
	})
	local brazier = part({
		Name = "Brazier",
		Size = Vector3.new(4, 3, 4),
		Position = Vector3.new(0, 1.5, 4),
		Material = Enum.Material.CorrodedMetal,
		Color = Color3.fromRGB(60, 50, 48),
	})
	local flame = Instance.new("Fire")
	flame.Size = 7
	flame.Heat = 12
	flame.Parent = brazier
	light(brazier, Color3.fromRGB(255, 150, 80), 28, 2)

	-- Anvil + forge.
	local base = part({
		Name = "ForgeBase",
		Size = Vector3.new(14, 1, 12),
		Position = World.Anvil + Vector3.new(-2, 0.5, 0),
		Material = Enum.Material.Brick,
		Color = Color3.fromRGB(110, 60, 45),
	})
	local anvil = part({
		Name = "Anvil",
		Size = Vector3.new(4, 2.4, 2),
		Position = World.Anvil + Vector3.new(0, 2.2, 0),
		Material = Enum.Material.DiamondPlate,
		Color = Color3.fromRGB(70, 72, 80),
	})
	part({
		Name = "AnvilHorn",
		Size = Vector3.new(2, 1, 1.2),
		Position = World.Anvil + Vector3.new(2.6, 3, 0),
		Material = Enum.Material.DiamondPlate,
		Color = Color3.fromRGB(70, 72, 80),
	})
	local furnace = part({
		Name = "Furnace",
		Size = Vector3.new(5, 7, 5),
		Position = World.Anvil + Vector3.new(-6, 4, -2),
		Material = Enum.Material.Brick,
		Color = Color3.fromRGB(90, 50, 40),
	})
	local mouth = part({
		Name = "FurnaceMouth",
		Size = Vector3.new(3, 2.4, 0.4),
		Position = World.Anvil + Vector3.new(-6, 2.2, 0.6),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 120, 40),
	})
	fire(mouth, Color3.fromRGB(255, 110, 30), 20)
	light(furnace, Color3.fromRGB(255, 130, 60), 24, 3)
	sign(anvil, "⚒ FORGE", Color3.fromRGB(255, 200, 120), 5)
	World.Stations.forge = anvil
	local _ = base

	-- Smelter (overnight timers).
	local smelter = part({
		Name = "Smelter",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(8, 6, 6),
		CFrame = CFrame.new(World.Smelter + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.CorrodedMetal,
		Color = Color3.fromRGB(80, 70, 66),
	})
	local crucible = part({
		Name = "Crucible",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(3, 3, 3),
		Position = World.Smelter + Vector3.new(0, 8.5, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 150, 60),
	})
	fire(crucible, Color3.fromRGB(255, 90, 30), 10)
	sign(smelter, "♨ SMELTER", Color3.fromRGB(255, 170, 110), 7)
	World.Stations.smelter = smelter

	-- Merchant stall.
	local stall = part({
		Name = "MerchantStall",
		Size = Vector3.new(10, 3, 4),
		Position = World.Merchant + Vector3.new(0, 1.5, 0),
		Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(140, 96, 60),
	})
	part({
		Name = "MerchantAwning",
		Size = Vector3.new(12, 0.4, 6),
		CFrame = CFrame.new(World.Merchant + Vector3.new(0, 7, 1)) * CFrame.Angles(math.rad(-12), 0, 0),
		Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(60, 130, 160),
	})
	for _, dx in { -5.5, 5.5 } do
		part({
			Name = "MerchantPost",
			Size = Vector3.new(0.6, 7, 0.6),
			Position = World.Merchant + Vector3.new(dx, 3.5, 2.6),
			Material = Enum.Material.WoodPlanks,
			Color = Color3.fromRGB(100, 70, 45),
		})
	end
	sign(stall, "⚖ TRAVELLING MERCHANT", Color3.fromRGB(140, 220, 255), 7)
	World.Stations.merchant = stall

	-- Blueprint board.
	local board = part({
		Name = "BlueprintBoard",
		Size = Vector3.new(10, 6, 0.6),
		CFrame = CFrame.new(World.Board + Vector3.new(0, 4, 0)) * CFrame.Angles(0, math.rad(-90), 0),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(70, 90, 140),
	})
	sign(board, "📜 BLUEPRINT BOARD", Color3.fromRGB(170, 200, 255), 5)
	World.Stations.board = board

	-- Weekly chest.
	local chest = part({
		Name = "WeeklyChest",
		Size = Vector3.new(4, 2.6, 2.6),
		Position = World.Chest + Vector3.new(0, 1.3, 0),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(150, 100, 50),
	})
	part({
		Name = "ChestBand",
		Size = Vector3.new(4.2, 0.5, 2.8),
		Position = World.Chest + Vector3.new(0, 2.2, 0),
		Material = Enum.Material.Foil,
		Color = Color3.fromRGB(255, 210, 80),
	})
	sign(chest, "🎁 WEEKLY CHEST", Color3.fromRGB(255, 220, 120), 4)
	World.Stations.chest = chest

	-- Portals.
	local portalInfo = {
		pit = { "WAVE PIT", Color3.fromRGB(255, 120, 50), "co-op waves" },
		boss = { "BOSS GATE", Color3.fromRGB(180, 90, 255), "boss tiers" },
		duel = { "DUEL RING", Color3.fromRGB(80, 200, 255), "1v1" },
	}
	for id, pos in World.Portals do
		local info = portalInfo[id]
		local pad = part({
			Name = "Portal_" .. id,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.6, 10, 10),
			CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Material = Enum.Material.Neon,
			Color = info[2],
			Transparency = 0.15,
		})
		local arch = part({
			Name = "PortalArch_" .. id,
			Size = Vector3.new(10, 0.8, 0.8),
			Position = pos + Vector3.new(0, 9, 0),
			Material = Enum.Material.Slate,
			Color = Color3.fromRGB(60, 56, 54),
		})
		for _, dx in { -4.6, 4.6 } do
			part({
				Name = "PortalPillar",
				Size = Vector3.new(0.9, 9, 0.9),
				Position = pos + Vector3.new(dx, 4.5, 0),
				Material = Enum.Material.Slate,
				Color = Color3.fromRGB(60, 56, 54),
			})
		end
		local swirl = Instance.new("ParticleEmitter")
		swirl.Color = ColorSequence.new(info[2])
		swirl.LightEmission = 1
		swirl.Rate = 18
		swirl.Lifetime = NumberRange.new(1, 1.6)
		swirl.Speed = NumberRange.new(4, 7)
		swirl.Size = NumberSequence.new(0.4, 0)
		swirl.Parent = pad
		light(pad, info[2], 18, 2)
		sign(arch, info[1], info[2], 2)
		World.Stations["portal_" .. id] = pad
	end

	-- Low walls around the plaza.
	for i = 1, 18 do
		local a = i / 18 * math.pi * 2
		if math.abs(math.sin(a)) > 0.2 or math.cos(a) > 0 then
			part({
				Name = "Wall",
				Size = Vector3.new(10, 2.4, 1.6),
				CFrame = CFrame.new(math.cos(a) * 52, 1.2, math.sin(a) * 52 + 6)
					* CFrame.Angles(0, -a + math.pi / 2, 0),
				Material = Enum.Material.Cobblestone,
				Color = Color3.fromRGB(110, 104, 98),
			})
		end
	end
end

local function arena(id: string, floorColor: Color3, rimColor: Color3, mat: Enum.Material)
	local a = World.Arenas[id]
	local c, r = a.center, a.radius
	part({
		Name = "Floor_" .. id,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, r * 2, r * 2),
		CFrame = CFrame.new(c + Vector3.new(0, -0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = mat,
		Color = floorColor,
	})
	local n = math.floor(r / 2.2)
	for i = 1, n do
		local ang = i / n * math.pi * 2
		local pos = c + Vector3.new(math.cos(ang) * (r + 1), 3, math.sin(ang) * (r + 1))
		part({
			Name = "Rim",
			Size = Vector3.new(r * 2 * math.pi / n + 0.6, 6 + (i % 3), 2),
			CFrame = CFrame.lookAt(pos, Vector3.new(c.X, 3, c.Z)),
			Material = Enum.Material.Basalt,
			Color = Color3.fromRGB(52, 48, 50),
		})
		if i % 4 == 0 then
			local torch = part({
				Name = "Torch",
				Size = Vector3.new(0.8, 0.8, 0.8),
				Position = pos + Vector3.new(0, 4.4, 0),
				Material = Enum.Material.Neon,
				Color = rimColor,
			})
			light(torch, rimColor, 26, 1.6)
			fire(torch, rimColor, 6)
		end
	end
	-- Return pad.
	local back = part({
		Name = "ReturnPad_" .. id,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 7, 7),
		CFrame = CFrame.new(c + Vector3.new(0, 0.25, r - 6)) * CFrame.Angles(0, 0, math.rad(90)),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(120, 255, 160),
		Transparency = 0.3,
	})
	sign(back, "◀ HUB", Color3.fromRGB(140, 255, 170), 3)
	World.Stations["return_" .. id] = back
end

function World.build(): Folder
	root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = Workspace
	lighting()
	terrain()
	hub()
	arena("pit", Color3.fromRGB(70, 52, 46), Color3.fromRGB(255, 120, 40), Enum.Material.Slate)
	arena("boss", Color3.fromRGB(48, 40, 62), Color3.fromRGB(180, 100, 255), Enum.Material.CrackedLava)
	arena("duel", Color3.fromRGB(56, 70, 84), Color3.fromRGB(90, 200, 255), Enum.Material.DiamondPlate)
	local fx = Instance.new("Folder")
	fx.Name = "Fx"
	fx.Parent = Workspace
	World.fx = fx
	local mobs = Instance.new("Folder")
	mobs.Name = "Actors"
	mobs.Parent = Workspace
	World.actors = mobs
	return root
end

World.fx = nil :: Folder?
World.actors = nil :: Folder?

-- Random point on an arena floor, kept inside the rim.
function World.arenaPoint(id: string, rng: Random, inner: number?): Vector3
	local a = World.Arenas[id]
	local ang = rng:NextNumber(0, math.pi * 2)
	local d = rng:NextNumber(inner or 0, a.radius - 6)
	return a.center + Vector3.new(math.cos(ang) * d, 0, math.sin(ang) * d)
end

return World
