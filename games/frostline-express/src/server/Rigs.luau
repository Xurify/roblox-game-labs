--!strict
-- Rigs: the bodies the server simulates. A crew member is a root part and a Humanoid with attributes that
-- say who they are; the client sculpts the figure, its clothes and its animation from those.
local CollectionService = game:GetService("CollectionService")

local Rigs = {}

function Rigs.rgb(c: { number }): Color3
	return Color3.new(c[1], c[2], c[3])
end

function Rigs.makeBot(name: string, coat: number, at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanQuery = false
	root.CFrame = at
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	-- crew never shove each other out of doorways
	root.CollisionGroup = "Crew"
	root.Parent = model
	model.PrimaryPart = root
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 2
	humanoid.WalkSpeed = 13
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = model
	model:SetAttribute("Coat", coat)
	return model
end

-- Names the figure. `id` is the member id used in snapshots.
function Rigs.tag(model: Model, id: string, name: string, coat: number, role: string?)
	model:SetAttribute("CrewId", id)
	model:SetAttribute("CrewName", name)
	model:SetAttribute("Coat", coat)
	model:SetAttribute("Role", role or "Passenger")
	CollectionService:AddTag(model, "Crew")
end

function Rigs.setStatusText(model: Model, text: string?)
	if model:GetAttribute("Status") ~= text then
		model:SetAttribute("Status", text)
	end
end

function Rigs.setWork(model: Model, kind: string?)
	if model:GetAttribute("Work") ~= kind then
		model:SetAttribute("Work", kind)
	end
end

-- Cosmetics travel as colours and a mutation name; the client paints the scarf and hangs the lantern.
function Rigs.applyCosmetics(char: Model, trim: any, lantern: any)
	char:SetAttribute("Trim", if trim and trim.def then Rigs.rgb(trim.def.rgb) else nil)
	char:SetAttribute("TrimMut", if trim then trim.mut else nil)
	char:SetAttribute("Lantern", if lantern and lantern.def then Rigs.rgb(lantern.def.rgb) else nil)
	char:SetAttribute("LanternMut", if lantern then lantern.mut else nil)
end

return Rigs
