--!strict
-- Roblox avatars that hold a pose. "you" is the person who plays; the others wear free items made by Roblox and stand in
-- for whoever joins. Joints are worked out here from the rig's own attachments, so any R15 body works.
local Players = game:GetService("Players")

local Cast = {}
Cast.__index = Cast
local ang = CFrame.Angles

type Joint = { child: string, parent: string, at: string, key: string }
local JOINTS: { Joint } = {
	{ child = "UpperTorso", parent = "LowerTorso", at = "WaistRigAttachment", key = "waist" },
	{ child = "Head", parent = "UpperTorso", at = "NeckRigAttachment", key = "neck" },
}
for _, side in { "Left", "Right" } do
	local s = if side == "Left" then "l" else "r"
	for _, j in
		{
			{ side .. "UpperArm", "UpperTorso", side .. "ShoulderRigAttachment", s .. "Shoulder" },
			{ side .. "LowerArm", side .. "UpperArm", side .. "ElbowRigAttachment", s .. "Elbow" },
			{ side .. "Hand", side .. "LowerArm", side .. "WristRigAttachment", s .. "Wrist" },
			{ side .. "UpperLeg", "LowerTorso", side .. "HipRigAttachment", s .. "Hip" },
			{ side .. "LowerLeg", side .. "UpperLeg", side .. "KneeRigAttachment", s .. "Knee" },
			{ side .. "Foot", side .. "LowerLeg", side .. "AnkleRigAttachment", s .. "Ankle" },
		}
	do
		table.insert(JOINTS, { child = j[1], parent = j[2], at = j[3], key = j[4] })
	end
end

-- Degrees: x (forward +), y (turn left +), z (left tilt). Left arm out = -z, right arm out = +z.
export type Pose = { [string]: { number } }
export type Actor = typeof(setmetatable(
	{} :: { model: Model, parts: { [string]: BasePart }, link: { [string]: { CFrame } } },
	Cast
))

type Who = { hair: number, shirt: number, pants: number, face: number, skin: Color3 }
local FRIENDS: { [string]: Who } = {
	ada = {
		hair = 376527350,
		shirt = 398633584,
		pants = 398635338,
		face = 20418658,
		skin = Color3.fromRGB(234, 184, 146),
	},
	ben = {
		hair = 376524487,
		shirt = 382538059,
		pants = 382538503,
		face = 20418658,
		skin = Color3.fromRGB(204, 142, 105),
	},
	cleo = {
		hair = 451221329,
		shirt = 398634295,
		pants = 398634487,
		face = 20418658,
		skin = Color3.fromRGB(242, 204, 174),
	},
	sam = {
		hair = 62234425,
		shirt = 398635081,
		pants = 398633812,
		face = 20418658,
		skin = Color3.fromRGB(234, 184, 146),
	},
}

local templates: { [string]: Model } = {}
local function describe(name: string): HumanoidDescription
	local player = Players.LocalPlayer
	if name == "you" and player and player.UserId > 0 then
		local ok, d = pcall(function()
			return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
		end)
		if ok and d then
			return d
		end
	end
	local f = FRIENDS[name] or FRIENDS.sam
	local d = Instance.new("HumanoidDescription")
	d.HeadColor, d.LeftArmColor, d.RightArmColor = f.skin, f.skin, f.skin
	d.TorsoColor, d.LeftLegColor, d.RightLegColor = f.skin, f.skin, f.skin
	d.HairAccessory = tostring(f.hair)
	d.Shirt, d.Pants, d.Face = f.shirt, f.pants, f.face
	return d
end

function Cast.load(names: { string })
	local left = 0
	for _, name in names do
		if not templates[name] then
			left += 1
			task.spawn(function()
				local ok, m = pcall(function()
					return Players:CreateHumanoidModelFromDescriptionAsync(describe(name), Enum.HumanoidRigType.R15)
				end)
				if ok and m then
					templates[name] = m
				else
					warn("[Cast] " .. name .. ": " .. tostring(m))
				end
				left -= 1
			end)
		end
	end
	local t0 = os.clock()
	while left > 0 and os.clock() - t0 < 20 do
		task.wait()
	end
end

function Cast.new(parent: Instance, name: string): Actor?
	Cast.load({ name })
	local from = templates[name]
	if not from then
		return nil
	end
	local model = from:Clone()
	local parts: { [string]: BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery = false, false, false
			if d.Parent == model then
				parts[d.Name] = d
			end
		end
	end
	local link: { [string]: { CFrame } } = {}
	for _, j in JOINTS do
		local a, b = parts[j.parent], parts[j.child]
		local pa = a and a:FindFirstChild(j.at) :: Attachment?
		local pb = b and b:FindFirstChild(j.at) :: Attachment?
		if pa and pb then
			link[j.key] = { pa.CFrame, pb.CFrame:Inverse() }
		end
	end
	for _, d in model:GetDescendants() do
		if
			d:IsA("Motor6D")
			or d.ClassName == "AnimationConstraint"
			or d:IsA("BallSocketConstraint")
			or d:IsA("LuaSourceContainer")
			or d:IsA("Animator")
		then
			d:Destroy()
		end
	end
	local human = model:FindFirstChildOfClass("Humanoid")
	if human then
		human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		human.EvaluateStateMachine = false
	end
	for _, p in parts do
		p.Anchored = true
	end
	if parts.HumanoidRootPart then
		parts.HumanoidRootPart.Transparency = 1
	end
	model.Parent = parent
	return setmetatable({ model = model, parts = parts, link = link }, Cast)
end

local function turn(t: { number }?): CFrame
	if not t then
		return CFrame.identity
	end
	return ang(0, math.rad(t[2] or 0), 0) * ang(math.rad(t[1] or 0), 0, 0) * ang(0, 0, math.rad(t[3] or 0))
end

-- at: where they stand, looking along -z. pose.root tilts the hips. free: at is the middle of the hips, no ground.
function Cast.pose(self: Actor, at: CFrame, pose: Pose, free: boolean?)
	local where: { [string]: CFrame } = { LowerTorso = turn(pose.root) }
	for _, j in JOINTS do
		local l, base = self.link[j.key], where[j.parent]
		if l and base then
			where[j.child] = base * l[1] * turn(pose[j.key]) * l[2]
		end
	end
	local low = 0
	if not free then
		low = math.huge
		for _, name in { "LeftFoot", "RightFoot", "LeftLowerLeg", "RightLowerLeg", "LowerTorso" } do
			local p, w = self.parts[name], where[name]
			if p and w then
				local h = p.Size / 2
				for x = -1, 1, 2 do
					for y = -1, 1, 2 do
						for z = -1, 1, 2 do
							low = math.min(low, (w * Vector3.new(h.X * x, h.Y * y, h.Z * z)).Y)
						end
					end
				end
			end
		end
	end
	local base = at * CFrame.new(0, -low, 0)
	for name, w in where do
		local p = self.parts[name]
		if p then
			p.CFrame = base * w
		end
	end
	local root = self.parts.HumanoidRootPart
	if root then
		root.CFrame = base * where.LowerTorso
	end
end

return Cast
