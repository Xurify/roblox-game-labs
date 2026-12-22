--!strict
-- Block-rig bots. The server keeps plain blocks and Motor6Ds; outfit, finish and held props are
-- attributes that the client turns into sculpted costumes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local Rig = {}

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
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.NameDisplayDistance = 80
	hum.HealthDisplayDistance = 60
	hum.BreakJointsOnDeath = false
	hum.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("BlockRig", true)
	return model
end

-- ---------------------------------------------------------------- costumes
-- The server only says who wears and holds what. The client sculpts it (Cast/Cast.luau).
function Rig.dress(model: Model, outfitId: string, mutation: string?)
	model:SetAttribute("Outfit", if (Config.Outfits :: any)[outfitId] then outfitId else "Contestant")
	model:SetAttribute("Mutation", mutation)
end

function Rig.gear(model: Model, hasBow: boolean, sharpAxe: boolean)
	model:SetAttribute("Armed", true)
	model:SetAttribute("HasBow", hasBow)
	model:SetAttribute("SharpAxe", sharpAxe)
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
