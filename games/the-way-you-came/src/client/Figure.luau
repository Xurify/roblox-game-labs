--!strict
-- A copy of the player, real or wooden, that walks where it is put. For the title, the fire and the ending; the dolls
-- in the house are Behind's.
--   local f = Figure.new(parent, owner, wooden, scale?, body?)     yields; nil if there is no avatar to copy. body = one
--                             that is already made (it is taken, not copied)
--   f:loom(at, nod, turn, t, dance)      a giant that bends over the house: at = its feet, leaning
--   f:walk(at, phase, go, t?, dance?)     t, dance: see Dance.luau. at: CFrame on the floor looking where it walks; phase in radians, half a step = pi
--                             (3.4 studs); go 0 standing to 1 walking
--   f:sit(at)                 on something 1.1 studs high
--   f:hide() / f:destroy()
local Behind = require(script.Parent.Behind)
local Dance = require(script.Parent.Dance)

local Figure = {}
Figure.__index = Figure

export type Figure = typeof(setmetatable(
	{} :: {
		model: Model,
		root: BasePart,
		lift: number,
		scale: number,
		joints: { [string]: { motor: Motor6D, rest: CFrame } },
	},
	Figure
))

local JOINTS = {
	{ "Root", "HumanoidRootPart", "LowerTorso" },
	{ "Waist", "LowerTorso", "UpperTorso" },
	{ "Neck", "UpperTorso", "Head" },
	{ "LeftShoulder", "UpperTorso", "LeftUpperArm" },
	{ "LeftElbow", "LeftUpperArm", "LeftLowerArm" },
	{ "LeftWrist", "LeftLowerArm", "LeftHand" },
	{ "RightShoulder", "UpperTorso", "RightUpperArm" },
	{ "RightElbow", "RightUpperArm", "RightLowerArm" },
	{ "RightWrist", "RightLowerArm", "RightHand" },
	{ "LeftHip", "LowerTorso", "LeftUpperLeg" },
	{ "LeftKnee", "LeftUpperLeg", "LeftLowerLeg" },
	{ "LeftAnkle", "LeftLowerLeg", "LeftFoot" },
	{ "RightHip", "LowerTorso", "RightUpperLeg" },
	{ "RightKnee", "RightUpperLeg", "RightLowerLeg" },
	{ "RightAnkle", "RightLowerLeg", "RightFoot" },
}
-- A real avatar comes with whatever joints Roblox gave it; ours can all be turned by hand.
local function rejoint(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("AnimationConstraint") or d:IsA("BallSocketConstraint") or d:IsA("Motor6D") then
			d:Destroy()
		end
	end
	for _, j in JOINTS do
		local p0, p1 = model:FindFirstChild(j[2]) :: BasePart?, model:FindFirstChild(j[3]) :: BasePart?
		local a0 = p0 and p0:FindFirstChild(j[1] .. "RigAttachment") :: Attachment?
		local a1 = p1 and p1:FindFirstChild(j[1] .. "RigAttachment") :: Attachment?
		if p0 and p1 and a0 and a1 then
			local m = Instance.new("Motor6D")
			m.Name = j[1]
			m.C0, m.C1 = a0.CFrame, a1.CFrame
			m.Part0, m.Part1 = p0, p1
			m.Parent = p1
		end
	end
end

function Figure.new(parent: Instance, owner: number, wooden: boolean, scale: number?, body: Model?): Figure?
	local made = body
	if not made then
		local ok, copy = pcall(Behind.copy, owner, wooden)
		made = if ok then copy else nil
	end
	if not made then
		return nil
	end
	local model: Model = made
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		model:Destroy()
		return nil
	end
	if not wooden then
		rejoint(model)
	end
	local lift = hum.HipHeight + root.Size.Y / 2
	if scale then
		lift *= scale
		model:ScaleTo(model:GetScale() * scale)
	end
	root.Anchored = true
	root.Transparency = 1
	local joints: { [string]: { motor: Motor6D, rest: CFrame } } = {}
	for _, j in model:GetDescendants() do
		if j:IsA("Motor6D") then
			joints[j.Name] = { motor = j, rest = j.C0 }
			j.Transform = CFrame.identity
		end
	end
	local self: Figure = setmetatable({
		model = model,
		root = root,
		lift = lift,
		scale = scale or 1,
		joints = joints,
	}, Figure)
	model:PivotTo(CFrame.new(0, -400, 0))
	model.Parent = parent
	return self
end

local function pose(self: Figure, name: string, x: number, y: number?, z: number?)
	local j = self.joints[name]
	if j then
		j.motor.C0 = j.rest * CFrame.Angles(x, y or 0, z or 0)
	end
end

local function dancing(self: Figure, t: number, k: number)
	for name, r in Dance.limbs(t, k) do
		local j = self.joints[name]
		if j then
			j.motor.C0 = j.rest * r
		end
	end
end

function Figure.walk(self: Figure, at: CFrame, phase: number, go: number, t: number?, dance: number?)
	local s = math.sin(phase)
	local move = if t and dance then dance else 0
	local sway = if move > 0 then Dance.body(t :: number, move) else CFrame.identity
	self.model:PivotTo(
		at
			* CFrame.new(0, self.lift + math.abs(math.cos(phase)) * 0.09 * go * self.scale, 0)
			* CFrame.Angles(0, 0, s * 0.035 * go)
			* (sway.Rotation + sway.Position * self.scale)
	)
	pose(self, "LeftHip", s * 0.52 * go)
	pose(self, "RightHip", -s * 0.52 * go)
	pose(self, "LeftKnee", -math.max(0, -s) * 0.3 * go)
	pose(self, "RightKnee", -math.max(0, s) * 0.3 * go)
	pose(self, "LeftShoulder", -s * 0.3 * go, 0, -0.05)
	pose(self, "RightShoulder", s * 0.3 * go, 0, 0.05)
	pose(self, "LeftElbow", 0.12)
	pose(self, "RightElbow", 0.12)
	if move > 0 then
		dancing(self, t :: number, move)
	end
end

function Figure.loom(self: Figure, at: CFrame, nod: number, turn: number, t: number, dance: number)
	local sway = if dance > 0 then Dance.body(t, dance) else CFrame.identity
	self.model:PivotTo(at * CFrame.new(0, self.lift, 0) * (sway.Rotation + sway.Position * self.scale))
	-- it holds on to the edge of the house
	for _, side in { "Left", "Right" } do
		pose(self, side .. "Shoulder", 1.15, 0, if side == "Left" then -0.22 else 0.22)
		pose(self, side .. "Elbow", 0.55)
	end
	pose(self, "Neck", nod, turn)
	if dance > 0 then
		dancing(self, t, dance)
	end
end

function Figure.sit(self: Figure, at: CFrame)
	self.model:PivotTo(at * CFrame.new(0, 2.05, 0))
	for _, side in { "Left", "Right" } do
		pose(self, side .. "Hip", 1.45, 0, if side == "Left" then 0.06 else -0.06)
		pose(self, side .. "Knee", -1.35)
		pose(self, side .. "Shoulder", 0.55, 0, if side == "Left" then 0.1 else -0.1)
		pose(self, side .. "Elbow", 0.5)
	end
	pose(self, "Neck", -0.12)
end

function Figure.hide(self: Figure)
	self.model:PivotTo(CFrame.new(0, -400, 0))
end
function Figure.destroy(self: Figure)
	self.model:Destroy()
end

return Figure
