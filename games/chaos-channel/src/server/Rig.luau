--!strict
-- Block-rig bots and costumes. Bots are built from parts + Motor6Ds (the client swings
-- their limbs procedurally). Costumes (outfit vest + hat + mutation effect) fit both
-- bot rigs and default player avatars.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local Rig = {}

local function rgb(t: { number }): Color3
	return Color3.new(t[1], t[2], t[3])
end

local function part(parent: Instance, name: string, size: Vector3, color: Color3, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Massless = true
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function motor(name: string, p0: BasePart, p1: BasePart, c0: CFrame, c1: CFrame)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = c0
	m.C1 = c1
	m.Parent = p0
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local SKIN = {
	Color3.fromRGB(255, 220, 180),
	Color3.fromRGB(230, 180, 140),
	Color3.fromRGB(180, 130, 95),
	Color3.fromRGB(120, 85, 60),
	Color3.fromRGB(255, 205, 160),
}

-- A Humanoid block rig. R15 rig type + HipHeight lets a custom rig walk with MoveTo.
function Rig.bot(name: string, at: CFrame, seed: number): Model
	local model = Instance.new("Model")
	model.Name = name
	local skin = SKIN[(seed % #SKIN) + 1]
	local root = part(model, "HumanoidRootPart", Vector3.new(2, 2, 1), Color3.new(1, 1, 1), {
		Transparency = 1,
		CanCollide = true,
		Massless = false,
	})
	root.CFrame = at
	local torso = part(model, "Torso", Vector3.new(2, 2, 1), Color3.new(0.8, 0.8, 0.8))
	local head = part(model, "Head", Vector3.new(1.6, 1.4, 1.4), skin)
	local la = part(model, "Left Arm", Vector3.new(1, 2, 1), skin)
	local ra = part(model, "Right Arm", Vector3.new(1, 2, 1), skin)
	local ll = part(model, "Left Leg", Vector3.new(1, 2, 1), Color3.fromRGB(50, 50, 70))
	local rl = part(model, "Right Leg", Vector3.new(1, 2, 1), Color3.fromRGB(50, 50, 70))
	-- eyes
	for side = -1, 1, 2 do
		local eye = part(model, "Eye", Vector3.new(0.22, 0.32, 0.1), Color3.fromRGB(20, 20, 30))
		eye.CFrame = at * CFrame.new(side * 0.32, 1.6, -0.71)
		weld(head, eye)
	end
	motor("RootJoint", root, torso, CFrame.new(), CFrame.new())
	motor("Neck", torso, head, CFrame.new(0, 1, 0), CFrame.new(0, -0.7, 0))
	motor("Left Shoulder", torso, la, CFrame.new(-1.5, 0.5, 0), CFrame.new(0, 0.5, 0))
	motor("Right Shoulder", torso, ra, CFrame.new(1.5, 0.5, 0), CFrame.new(0, 0.5, 0))
	motor("Left Hip", torso, ll, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
	motor("Right Hip", torso, rl, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))
	-- place limbs so the eye welds line up before the joints take over
	torso.CFrame = at
	head.CFrame = at * CFrame.new(0, 1.7, 0)
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2
	hum.DisplayName = name
	hum.MaxHealth = Config.Combat.MaxHealth
	hum.Health = Config.Combat.MaxHealth
	hum.WalkSpeed = Config.Combat.WalkSpeed
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	hum.NameDisplayDistance = 80
	hum.HealthDisplayDistance = 60
	hum.BreakJointsOnDeath = false
	hum.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("BlockRig", true)
	return model
end

-- ---------------------------------------------------------------- costumes
local function torsoOf(model: Model): BasePart?
	return (model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")) :: BasePart?
end

local function hat(folder: Instance, head: BasePart, kind: string, color: Color3)
	local top = head.CFrame * CFrame.new(0, head.Size.Y / 2, 0)
	local cyl = CFrame.Angles(0, 0, math.rad(90))

	local function add(size: Vector3, cf: CFrame, col: Color3, shape: Enum.PartType?, mat: Enum.Material?)
		local p = part(folder, "Hat", size, col, { CanQuery = false, CanTouch = false })
		if shape then
			p.Shape = shape
		end
		if mat then
			p.Material = mat
		end
		p.CFrame = cf
		weld(head, p)
	end
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.35)
	if kind == "Cap" then
		add(Vector3.new(0.6, 1.7, 1.7), top * CFrame.new(0, 0.25, 0) * cyl, color, Enum.PartType.Cylinder)
		add(Vector3.new(0.15, 1.2, 1.4), top * CFrame.new(0, 0.05, -0.9), dark)
	elseif kind == "Tall" then
		add(Vector3.new(2, 1.3, 1.3), top * CFrame.new(0, 1, 0) * cyl, color, Enum.PartType.Cylinder)
		add(Vector3.new(0.15, 2, 2), top * CFrame.new(0, 0.05, 0) * cyl, dark, Enum.PartType.Cylinder)
	elseif kind == "Helmet" then
		add(Vector3.new(2, 2, 2), top * CFrame.new(0, -0.2, 0), color, Enum.PartType.Ball, Enum.Material.Glass)
	elseif kind == "Beanie" then
		add(Vector3.new(1.7, 1.2, 1.7), top * CFrame.new(0, 0.2, 0), color, Enum.PartType.Ball, Enum.Material.Fabric)
		add(Vector3.new(0.5, 0.5, 0.5), top * CFrame.new(0, 0.85, 0), dark, Enum.PartType.Ball)
	elseif kind == "Visor" then
		add(Vector3.new(1.7, 0.3, 1.2), top * CFrame.new(0, -0.15, -0.6), color)
	elseif kind == "Bucket" then
		add(
			Vector3.new(0.9, 1.6, 1.6),
			top * CFrame.new(0, 0.35, 0) * cyl,
			color,
			Enum.PartType.Cylinder,
			Enum.Material.Fabric
		)
		add(Vector3.new(0.15, 2.3, 2.3), top * CFrame.new(0, 0, 0) * cyl, dark, Enum.PartType.Cylinder)
	elseif kind == "Beret" then
		add(
			Vector3.new(0.4, 1.9, 1.9),
			top * CFrame.new(0.15, 0.15, 0) * CFrame.Angles(0, 0, math.rad(80)),
			color,
			Enum.PartType.Cylinder,
			Enum.Material.Fabric
		)
	elseif kind == "Wide" then
		add(Vector3.new(0.7, 1.5, 1.5), top * CFrame.new(0, 0.35, 0) * cyl, color, Enum.PartType.Cylinder)
		add(Vector3.new(0.15, 3, 3), top * CFrame.new(0, 0.05, 0) * cyl, dark, Enum.PartType.Cylinder)
	elseif kind == "Bob" then
		add(Vector3.new(1.8, 1.2, 1.7), top * CFrame.new(0, -0.1, 0.15), color, nil, Enum.Material.Fabric)
	elseif kind == "Crown" then
		add(
			Vector3.new(0.5, 1.6, 1.6),
			top * CFrame.new(0, 0.2, 0) * cyl,
			Color3.fromRGB(255, 210, 60),
			Enum.PartType.Cylinder,
			Enum.Material.Neon
		)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			add(
				Vector3.new(0.3, 0.6, 0.3),
				top * CFrame.new(math.cos(a) * 0.7, 0.65, math.sin(a) * 0.7),
				Color3.fromRGB(255, 230, 120),
				nil,
				Enum.Material.Neon
			)
		end
	end
end

-- Dress any character (bot rig or player avatar) in an outfit, with an optional mutation.
function Rig.dress(model: Model, outfitId: string, mutation: string?)
	local old = model:FindFirstChild("Costume")
	if old then
		old:Destroy()
	end
	local outfit = (Config.Outfits :: any)[outfitId] or Config.Outfits.Contestant
	local torso = torsoOf(model)
	local head = model:FindFirstChild("Head") :: BasePart?
	if not torso or not head then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Costume"
	folder.Parent = model
	local color = rgb(outfit.color)
	local mut: any = nil
	for _, m in Config.Mutations do
		if m.id == mutation then
			mut = m
		end
	end
	local vest =
		part(folder, "Vest", torso.Size + Vector3.new(0.2, 0.1, 0.2), color, { CanQuery = false, CanTouch = false })
	vest.CFrame = torso.CFrame
	weld(torso, vest)
	-- bot rigs: tint the arms in the outfit colour too
	if model:GetAttribute("BlockRig") then
		for _, n in { "Left Arm", "Right Arm" } do
			local arm = model:FindFirstChild(n) :: BasePart?
			if arm then
				arm.Color = color:Lerp(Color3.new(1, 1, 1), 0.15)
			end
		end
	end
	hat(folder, head, outfit.hat, color)
	if mut then
		local mc = rgb(mut.color)
		if mut.id == "Golden" then
			vest.Material = Enum.Material.Foil
			vest.Color = Color3.fromRGB(255, 200, 60)
			local s = Instance.new("Sparkles")
			s.SparkleColor = mc
			s.Parent = vest
		elseif mut.id == "VoidForged" then
			vest.Material = Enum.Material.Neon
			vest.Color = mc
			local pe = Instance.new("ParticleEmitter")
			pe.Color = ColorSequence.new(mc, Color3.new(0, 0, 0))
			pe.Rate = 18
			pe.Lifetime = NumberRange.new(0.6, 1.2)
			pe.Speed = NumberRange.new(1, 2)
			pe.Size = NumberSequence.new(0.6, 0)
			pe.LightEmission = 0.4
			pe.Parent = vest
		elseif mut.id == "Prismatic" then
			local h = Instance.new("Highlight")
			h.FillColor = mc
			h.FillTransparency = 0.65
			h.OutlineColor = Color3.new(1, 1, 1)
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = folder
			h.Adornee = model
			folder:SetAttribute("Prismatic", true)
		elseif mut.id == "Volcanic" then
			local fire = Instance.new("Fire")
			fire.Heat = 4
			fire.Size = 3
			fire.Color = mc
			fire.SecondaryColor = Color3.fromRGB(255, 220, 80)
			fire.Parent = vest
			vest.Material = Enum.Material.CrackedLava
		elseif mut.id == "Static" then
			local pe = Instance.new("ParticleEmitter")
			pe.Color = ColorSequence.new(mc)
			pe.Rate = 10
			pe.Lifetime = NumberRange.new(0.15, 0.3)
			pe.Speed = NumberRange.new(4, 8)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Size = NumberSequence.new(0.25, 0)
			pe.LightEmission = 1
			pe.Parent = vest
		end
	end
	model:SetAttribute("Outfit", outfitId)
	model:SetAttribute("Mutation", mutation)
end

-- Held props: an axe (sharpened = steel) and a bow when crafted.
function Rig.gear(model: Model, hasBow: boolean, sharpAxe: boolean)
	local old = model:FindFirstChild("Gear")
	if old then
		old:Destroy()
	end
	local hand = (model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")) :: BasePart?
	local lhand = (model:FindFirstChild("LeftHand") or model:FindFirstChild("Left Arm")) :: BasePart?
	if not hand then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Gear"
	folder.Parent = model
	local grip = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, -0.2)
	local handle = part(
		folder,
		"AxeHandle",
		Vector3.new(0.3, 3, 0.3),
		Color3.fromRGB(120, 80, 45),
		{ CanQuery = false, CanTouch = false, Material = Enum.Material.Wood }
	)
	handle.CFrame = grip * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, 1, 0)
	weld(hand, handle)
	local headCol = if sharpAxe then Color3.fromRGB(200, 220, 240) else Color3.fromRGB(110, 110, 110)
	local blade = part(
		folder,
		"AxeHead",
		Vector3.new(0.25, 0.9, 1.2),
		headCol,
		{ CanQuery = false, CanTouch = false, Material = if sharpAxe then Enum.Material.Neon else Enum.Material.Metal }
	)
	blade.CFrame = handle.CFrame * CFrame.new(0, 1.2, -0.45)
	weld(hand, blade)
	if hasBow and lhand then
		local bow = part(
			folder,
			"Bow",
			Vector3.new(0.3, 4, 0.3),
			Color3.fromRGB(150, 90, 40),
			{ CanQuery = false, CanTouch = false, Material = Enum.Material.Wood }
		)
		bow.CFrame = lhand.CFrame * CFrame.new(0, -lhand.Size.Y / 2, -0.4)
		weld(lhand, bow)
	end
end

-- Make a bot face a point on the flat plane (used when it attacks).
function Rig.face(model: Model, target: Vector3)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local p = root.Position
	local flat = Vector3.new(target.X, p.Y, target.Z)
	if (flat - p).Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(p, flat)
	end
end

function Rig.parentToWorld(model: Model, folder: Instance?)
	model.Parent = folder or Workspace
	local root = model.PrimaryPart
	if root and root:IsDescendantOf(Workspace) then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
end

return Rig
