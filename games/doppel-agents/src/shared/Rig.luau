--!strict
-- Shared collision-light rig (clients dress it with sculpted costumes, see client/Cast) used identically by NPCs, rival bots and players.
-- Because everyone uses the same geometry, hats and empty Animate override,
-- copying an NPC's look produces a pixel-identical disguise.

local Looks = require(script.Parent.Sim.Looks)

export type Look = Looks.Look
export type RGB = Looks.RGB

local Rig = {}
Rig.CROWD = "Crowd"

local MutationColors: { [string]: { color: Color3, light: boolean, sparkle: boolean } } = {
	velvet = { color = Color3.fromRGB(160, 48, 128), light = false, sparkle = true },
	static = { color = Color3.fromRGB(100, 210, 255), light = true, sparkle = true },
	bloom = { color = Color3.fromRGB(130, 80, 220), light = false, sparkle = true },
	gilded = { color = Color3.fromRGB(245, 200, 72), light = true, sparkle = true },
	ghost = { color = Color3.fromRGB(220, 240, 255), light = true, sparkle = true },
	prism = { color = Color3.fromRGB(255, 110, 220), light = true, sparkle = true },
	solar = { color = Color3.fromRGB(255, 175, 45), light = true, sparkle = true },
}

local function rgb(c: RGB): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function makePart(name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CollisionGroup = Rig.CROWD -- a Humanoid turns collision back on for heads and torsos
	part.Massless = true
	return part
end

local function makeMotor(
	parent: BasePart,
	name: string,
	part0: BasePart,
	part1: BasePart,
	c0: CFrame,
	c1: CFrame
): Motor6D
	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0 = part0
	motor.Part1 = part1
	motor.C0 = c0
	motor.C1 = c1
	motor.Parent = parent
	return motor
end

function Rig.mutationColor(mutationId: string?): Color3?
	if mutationId == nil then
		return nil
	end
	local def = MutationColors[mutationId]
	return if def then def.color else nil
end

function Rig.build(name: string, look: Look?): Model
	local model = Instance.new("Model")
	model.Name = name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = true
	root.CollisionGroup = Rig.CROWD
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Parent = model

	local torso =
		makePart("Torso", Vector3.new(1.8, 2.0, 1.0), Color3.fromRGB(150, 150, 160), Enum.Material.SmoothPlastic)
	torso.Parent = model

	local head =
		makePart("Head", Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(234, 192, 150), Enum.Material.SmoothPlastic)
	head.Parent = model

	-- Subtle face eyes & collar detail so forward facing reads clearly.
	for _, side in { -1, 1 } do
		local eye =
			makePart("Eye" .. (if side < 0 then "L" else "R"), Vector3.new(0.16, 0.2, 0.08), Color3.fromRGB(28, 28, 34))
		eye.Parent = head
		local weld = Instance.new("Weld")
		weld.Part0 = head
		weld.Part1 = eye
		weld.C0 = CFrame.new(side * 0.24, 0.12, -0.58)
		weld.Parent = eye
	end

	local leftArm =
		makePart("LeftArm", Vector3.new(0.65, 1.85, 0.72), Color3.fromRGB(150, 150, 160), Enum.Material.SmoothPlastic)
	leftArm.Parent = model
	local rightArm =
		makePart("RightArm", Vector3.new(0.65, 1.85, 0.72), Color3.fromRGB(150, 150, 160), Enum.Material.SmoothPlastic)
	rightArm.Parent = model

	local leftLeg =
		makePart("LeftLeg", Vector3.new(0.72, 1.9, 0.76), Color3.fromRGB(40, 44, 54), Enum.Material.SmoothPlastic)
	leftLeg.Parent = model
	local rightLeg =
		makePart("RightLeg", Vector3.new(0.72, 1.9, 0.76), Color3.fromRGB(40, 44, 54), Enum.Material.SmoothPlastic)
	rightLeg.Parent = model

	local accent =
		makePart("Accent", Vector3.new(0.42, 0.95, 0.14), Color3.fromRGB(230, 190, 70), Enum.Material.SmoothPlastic)
	accent.Parent = torso
	local accentWeld = Instance.new("Weld")
	accentWeld.Part0 = torso
	accentWeld.Part1 = accent
	accentWeld.C0 = CFrame.new(0, 0.28, -0.52)
	accentWeld.Parent = accent

	local hair =
		makePart("Hair", Vector3.new(1.26, 0.42, 1.26), Color3.fromRGB(30, 26, 24), Enum.Material.SmoothPlastic)
	hair.Parent = head
	local hairWeld = Instance.new("Weld")
	hairWeld.Part0 = head
	hairWeld.Part1 = hair
	hairWeld.C0 = CFrame.new(0, 0.48, 0.04)
	hairWeld.Parent = hair

	makeMotor(root, "RootJoint", root, torso, CFrame.new(0, 0.2, 0), CFrame.new(0, 0, 0))
	makeMotor(torso, "Neck", torso, head, CFrame.new(0, 1.05, 0), CFrame.new(0, -0.6, 0))
	makeMotor(torso, "LeftShoulder", torso, leftArm, CFrame.new(-0.72, 0.8, 0.02), CFrame.new(0, 0.72, 0))
	makeMotor(torso, "RightShoulder", torso, rightArm, CFrame.new(0.72, 0.8, 0.02), CFrame.new(0, 0.72, 0))
	makeMotor(torso, "LeftHip", torso, leftLeg, CFrame.new(-0.29, -0.86, 0), CFrame.new(0, 0.95, 0))
	makeMotor(torso, "RightHip", torso, rightLeg, CFrame.new(0.29, -0.86, 0), CFrame.new(0, 0.95, 0))

	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight = 1.9
	humanoid.WalkSpeed = 10
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	humanoid.RequiresNeck = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid.Parent = model

	model.PrimaryPart = root

	if look then
		Rig.applyLook(model, look, nil)
	end

	return model
end

local function clearTag(parent: Instance, tag: string)
	for _, child in parent:GetChildren() do
		if child:GetAttribute(tag) == true then
			child:Destroy()
		end
	end
end

local function attachAccessory(
	head: BasePart,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: Enum.PartType?
)
	local part = makePart(name, size, color, Enum.Material.SmoothPlastic)
	if shape then
		part.Shape = shape
	end
	part:SetAttribute("IsHat", true)
	part.Parent = head
	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
end

function Rig.applyLook(model: Model, look: Look, mutationId: string?)
	local torso = model:FindFirstChild("Torso")
	local head = model:FindFirstChild("Head")
	local leftArm = model:FindFirstChild("LeftArm")
	local rightArm = model:FindFirstChild("RightArm")
	local leftLeg = model:FindFirstChild("LeftLeg")
	local rightLeg = model:FindFirstChild("RightLeg")

	local skinColor = rgb(look.skin)
	local topColor = rgb(look.top)
	local bottomColor = rgb(look.bottom)
	local accentColor = rgb(look.accent)
	local hairColor = rgb(look.hair)

	if torso and torso:IsA("BasePart") then
		torso.Color = topColor
		local accent = torso:FindFirstChild("Accent")
		if accent and accent:IsA("BasePart") then
			accent.Color = accentColor
		end
		clearTag(torso, "IsMutation")
	end
	if leftArm and leftArm:IsA("BasePart") then
		leftArm.Color = topColor
	end
	if rightArm and rightArm:IsA("BasePart") then
		rightArm.Color = topColor
	end
	if leftLeg and leftLeg:IsA("BasePart") then
		leftLeg.Color = bottomColor
	end
	if rightLeg and rightLeg:IsA("BasePart") then
		rightLeg.Color = bottomColor
	end
	if head and head:IsA("BasePart") then
		head.Color = skinColor
		local hair = head:FindFirstChild("Hair")
		if hair and hair:IsA("BasePart") then
			hair.Color = hairColor
		end
		clearTag(head, "IsHat")
		if look.hat == "cap" then
			attachAccessory(head, "HatCap", Vector3.new(1.32, 0.36, 1.32), CFrame.new(0, 0.62, 0), topColor)
			attachAccessory(head, "HatBrim", Vector3.new(1.22, 0.12, 0.56), CFrame.new(0, 0.5, -0.78), accentColor)
		elseif look.hat == "visor" then
			attachAccessory(head, "HatVisor", Vector3.new(1.28, 0.14, 0.54), CFrame.new(0, 0.48, -0.76), accentColor)
		elseif look.hat == "tophat" then
			attachAccessory(
				head,
				"HatBrim",
				Vector3.new(1.75, 0.12, 1.75),
				CFrame.new(0, 0.62, 0),
				Color3.fromRGB(22, 22, 26)
			)
			attachAccessory(
				head,
				"HatCrown",
				Vector3.new(1.1, 0.85, 1.1),
				CFrame.new(0, 1.08, 0),
				Color3.fromRGB(22, 22, 26)
			)
			attachAccessory(head, "HatBand", Vector3.new(1.14, 0.16, 1.14), CFrame.new(0, 0.76, 0), accentColor)
		elseif look.hat == "beret" then
			attachAccessory(
				head,
				"HatBeret",
				Vector3.new(1.48, 0.34, 1.48),
				CFrame.new(0.1, 0.66, 0) * CFrame.Angles(0, 0, math.rad(-10)),
				accentColor
			)
		elseif look.hat == "bun" then
			attachAccessory(
				head,
				"HatBun",
				Vector3.new(0.68, 0.68, 0.68),
				CFrame.new(0, 0.42, 0.74),
				hairColor,
				Enum.PartType.Ball
			)
		end
	end

	model:SetAttribute("Role", look.role)
	model:SetAttribute("Mutation", mutationId or "")
	model:SetAttribute("Look", Looks.encode(look))

	local mutDef = if mutationId then MutationColors[mutationId] else nil
	if mutDef and torso and torso:IsA("BasePart") then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "MutationShimmer"
		emitter:SetAttribute("IsMutation", true)
		emitter.Color = ColorSequence.new(mutDef.color, Color3.new(1, 1, 1))
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.34),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Lifetime = NumberRange.new(0.6, 1.1)
		emitter.Rate = 14
		emitter.Speed = NumberRange.new(0.6, 1.6)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.LightEmission = 0.8
		emitter.Parent = torso
		if mutDef.light then
			local glow = Instance.new("PointLight")
			glow.Name = "MutationGlow"
			glow:SetAttribute("IsMutation", true)
			glow.Color = mutDef.color
			glow.Range = 8
			glow.Brightness = 0.7
			glow.Shadows = false
			glow.Parent = torso
		end
	end
end

return Rig
