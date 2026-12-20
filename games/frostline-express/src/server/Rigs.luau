--!strict
-- Rigs: block-built bot crew, coat dressing for every crew body (coat colour is a public
-- deduction trait), name tags, and cosmetic attachments (trims, lanterns, mutations).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)

local Rigs = {}

local function rgb(t: { number }): Color3
	return Color3.new(t[1], t[2], t[3])
end
Rigs.rgb = rgb

function Rigs.coatColor(coat: number): Color3
	local c = Config.CoatRGB[coat]
	return if c then rgb(c) else Color3.fromRGB(120, 120, 120)
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function block(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Massless = true
	p.Anchored = false
	p.Parent = model
	return p
end

-- A walking crew member built from blocks. HipHeight carries it; limbs never collide.
function Rigs.makeBot(name: string, coat: number, at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	local skin = Color3.fromRGB(226, 186, 150)
	local hrp = block(model, "HumanoidRootPart", Vector3.new(2, 2, 1), at, Color3.new(1, 1, 1))
	hrp.Transparency = 1
	hrp.CanCollide = true
	hrp.Massless = false
	local coatC = Rigs.coatColor(coat)
	local torso =
		block(model, "Coat", Vector3.new(2.3, 2.4, 1.3), at * CFrame.new(0, 0.2, 0), coatC, Enum.Material.Fabric)
	block(
		model,
		"Belt",
		Vector3.new(2.35, 0.35, 1.35),
		at * CFrame.new(0, -0.8, 0),
		Color3.fromRGB(40, 30, 20),
		Enum.Material.Leather
	)
	local head = block(model, "Head", Vector3.new(1.3, 1.3, 1.3), at * CFrame.new(0, 2.05, 0), skin)
	block(
		model,
		"Hat",
		Vector3.new(1.5, 0.5, 1.5),
		at * CFrame.new(0, 2.85, 0),
		Color3.fromRGB(50, 45, 55),
		Enum.Material.Fabric
	)
	block(model, "Eyes", Vector3.new(0.8, 0.18, 0.05), at * CFrame.new(0, 2.15, -0.66), Color3.fromRGB(20, 20, 30))
	block(model, "LeftArm", Vector3.new(0.7, 2.2, 0.8), at * CFrame.new(-1.5, 0.1, 0), coatC, Enum.Material.Fabric)
	block(model, "RightArm", Vector3.new(0.7, 2.2, 0.8), at * CFrame.new(1.5, 0.1, 0), coatC, Enum.Material.Fabric)
	block(
		model,
		"LeftLeg",
		Vector3.new(0.9, 2, 0.9),
		at * CFrame.new(-0.55, -2, 0),
		Color3.fromRGB(45, 40, 40),
		Enum.Material.Fabric
	)
	block(
		model,
		"RightLeg",
		Vector3.new(0.9, 2, 0.9),
		at * CFrame.new(0.55, -2, 0),
		Color3.fromRGB(45, 40, 40),
		Enum.Material.Fabric
	)
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d ~= hrp then
			weld(hrp, d)
		end
	end
	torso:SetAttribute("CoatPart", true)
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2
	hum.WalkSpeed = 14
	hum.DisplayName = name
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	hum.Parent = model
	model.PrimaryPart = hrp
	head.Name = "Head"
	return model
end

-- Name tag: name + coat swatch, visible to everyone (the manifest's public traits).
function Rigs.tag(model: Model, name: string, coat: number, role: string?)
	local head = model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local old = head:FindFirstChild("CrewTag")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "CrewTag"
	bb.Size = UDim2.fromOffset(160, 46)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.MaxDistance = 70
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = bb
	local swatch = Instance.new("Frame")
	swatch.Size = UDim2.fromOffset(16, 16)
	swatch.Position = UDim2.fromOffset(2, 6)
	swatch.BackgroundColor3 = Rigs.coatColor(coat)
	swatch.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = swatch
	swatch.Parent = frame
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Name"
	lbl.Size = UDim2.new(1, -22, 0, 26)
	lbl.Position = UDim2.fromOffset(22, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = name
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeTransparency = 0.2
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = frame
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.Size = UDim2.new(1, -22, 0, 18)
	sub.Position = UDim2.fromOffset(22, 26)
	sub.BackgroundTransparency = 1
	sub.Text = `{Config.Coats[coat] or "?"} coat{if role then " · " .. role else ""}`
	sub.TextColor3 = Rigs.coatColor(coat):Lerp(Color3.new(1, 1, 1), 0.45)
	sub.TextStrokeTransparency = 0.3
	sub.Font = Enum.Font.GothamMedium
	sub.TextScaled = true
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.Parent = frame
	bb.Parent = head
end

function Rigs.setStatusText(model: Model, text: string?)
	local head = model:FindFirstChild("Head")
	local tag = head and head:FindFirstChild("CrewTag")
	if not tag then
		return
	end
	local status = tag:FindFirstChild("Status")
	if not text then
		if status then
			status:Destroy()
		end
		return
	end
	if not status then
		local s = Instance.new("TextLabel")
		s.Name = "Status"
		s.Size = UDim2.new(1, 0, 0, 18)
		s.Position = UDim2.fromOffset(0, -18)
		s.BackgroundTransparency = 1
		s.TextColor3 = Color3.fromRGB(255, 220, 120)
		s.TextStrokeTransparency = 0.2
		s.Font = Enum.Font.GothamBold
		s.TextScaled = true
		s.Parent = tag
		status = s
	end
	(status :: TextLabel).Text = text
end

-- Dress a player character in their voyage coat: a fabric shell over the torso.
function Rigs.dressPlayer(char: Model, coat: number)
	local old = char:FindFirstChild("VoyageCoat")
	if old then
		old:Destroy()
	end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local shell = Instance.new("Part")
	shell.Name = "VoyageCoat"
	shell.Size = torso.Size * Vector3.new(1.18, 1.12, 1.3)
	shell.CFrame = torso.CFrame
	shell.Color = Rigs.coatColor(coat)
	shell.Material = Enum.Material.Fabric
	shell.CanCollide = false
	shell.CanQuery = false
	shell.CanTouch = false
	shell.Massless = true
	shell.Anchored = false
	shell:SetAttribute("CoatPart", true)
	weld(torso, shell)
	shell.Parent = char
	local lower = char:FindFirstChild("LowerTorso")
	if lower and lower:IsA("BasePart") then
		local skirt = shell:Clone()
		skirt.Name = "VoyageCoatTail"
		skirt.Size = lower.Size * Vector3.new(1.2, 1.4, 1.3)
		skirt.CFrame = lower.CFrame * CFrame.new(0, -0.2, 0)
		for _, c in skirt:GetChildren() do
			c:Destroy()
		end
		weld(lower, skirt)
		skirt.Parent = shell
	end
end

-- Cosmetics: equipped item ids per slot -> attachments on a body.
function Rigs.applyCosmetics(char: Model, trim: any, lantern: any)
	for _, n in { "CosTrim", "CosLantern", "CosMutation" } do
		local o = char:FindFirstChild(n)
		if o then
			o:Destroy()
		end
	end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("Coat")
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local function mutate(part: BasePart, mut: string?)
		if not mut then
			return
		end
		local color = Color3.new(1, 1, 1)
		for _, m in Config.Mutations do
			if m.id == mut then
				color = rgb(m.rgb)
			end
		end
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "CosMutation"
		pe.Color = ColorSequence.new(color)
		pe.LightEmission = 1
		pe.Rate = 14
		pe.Lifetime = NumberRange.new(0.6, 1.2)
		pe.Speed = NumberRange.new(0.5, 1.5)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = part
		part.Material = Enum.Material.Neon
	end
	if trim and trim.def then
		local t = Instance.new("Part")
		t.Name = "CosTrim"
		t.Size = Vector3.new(torso.Size.X * 1.25, 0.45, torso.Size.Z * 1.45)
		t.CFrame = torso.CFrame * CFrame.new(0, torso.Size.Y / 2 - 0.1, 0)
		t.Color = rgb(trim.def.rgb)
		t.Material = Enum.Material.Fabric
		t.CanCollide = false
		t.CanQuery = false
		t.Massless = true
		weld(torso, t)
		t.Parent = char
		mutate(t, trim.mut)
	end
	if lantern and lantern.def then
		local l = Instance.new("Part")
		l.Name = "CosLantern"
		l.Size = Vector3.new(0.6, 0.9, 0.6)
		l.CFrame = torso.CFrame * CFrame.new(torso.Size.X / 2 + 0.6, -0.9, -0.3)
		l.Color = rgb(lantern.def.rgb)
		l.Material = Enum.Material.Neon
		l.CanCollide = false
		l.CanQuery = false
		l.Massless = true
		local pl = Instance.new("PointLight")
		pl.Color = rgb(lantern.def.rgb)
		pl.Range = 10
		pl.Brightness = 1.2
		pl.Parent = l
		weld(torso, l)
		l.Parent = char
		mutate(l, lantern.mut)
	end
end

return Rigs
