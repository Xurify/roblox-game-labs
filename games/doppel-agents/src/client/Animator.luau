--!strict
-- Procedural limb animation applied identically to every character (NPCs, bots, players,
-- decoys) so movement cadence and silhouette never betray a player spy.

local Animator = {}

type RigJoints = {
	leftShoulder: Motor6D?,
	rightShoulder: Motor6D?,
	leftHip: Motor6D?,
	rightHip: Motor6D?,
	neck: Motor6D?,
	rootJoint: Motor6D?,
	root: BasePart,
	phase: number,
}

local tracked: { [Model]: RigJoints } = {}

local function track(model: Model)
	if tracked[model] then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local torso = model:FindFirstChild("Torso")
	if not root or not root:IsA("BasePart") or not torso then
		return
	end
	local leftShoulder = torso:FindFirstChild("LeftShoulder")
	local rightShoulder = torso:FindFirstChild("RightShoulder")
	local leftHip = torso:FindFirstChild("LeftHip")
	local rightHip = torso:FindFirstChild("RightHip")
	local neck = torso:FindFirstChild("Neck")
	local rootJoint = root:FindFirstChild("RootJoint")
	tracked[model] = {
		leftShoulder = if leftShoulder and leftShoulder:IsA("Motor6D") then leftShoulder else nil,
		rightShoulder = if rightShoulder and rightShoulder:IsA("Motor6D") then rightShoulder else nil,
		leftHip = if leftHip and leftHip:IsA("Motor6D") then leftHip else nil,
		rightHip = if rightHip and rightHip:IsA("Motor6D") then rightHip else nil,
		neck = if neck and neck:IsA("Motor6D") then neck else nil,
		rootJoint = if rootJoint and rootJoint:IsA("Motor6D") then rootJoint else nil,
		root = root,
		phase = (math.abs(root.Position.X * 13 + root.Position.Z * 7) % 628) / 100,
	}
end

function Animator.step(dt: number, crowdFolder: Folder?, players: { Player })
	if crowdFolder then
		for _, child in crowdFolder:GetChildren() do
			if child:IsA("Model") then
				track(child)
			end
		end
	end
	local fxFolder = workspace:FindFirstChild("FX")
	if fxFolder then
		for _, child in fxFolder:GetChildren() do
			if child:IsA("Model") then
				track(child)
			end
		end
	end
	for _, player in players do
		if player.Character then
			track(player.Character)
		end
	end

	local now = os.clock()
	for model, joints in tracked do
		if not model.Parent or not joints.root.Parent then
			tracked[model] = nil
		else
			local velocity = joints.root.AssemblyLinearVelocity
			local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			local moving = math.clamp(speed / 10, 0, 1.8)
			joints.phase += dt * (2.2 + speed * 0.72)

			local swing = math.sin(joints.phase) * 0.58 * moving
			local bob = math.abs(math.sin(joints.phase)) * 0.14 * moving
			local breathe = math.sin(now * 2.1 + joints.phase * 0.1) * 0.04

			if joints.leftHip then
				joints.leftHip.Transform = CFrame.Angles(swing, 0, 0)
			end
			if joints.rightHip then
				joints.rightHip.Transform = CFrame.Angles(-swing, 0, 0)
			end
			if joints.leftShoulder then
				joints.leftShoulder.Transform = CFrame.Angles(-swing * 0.85, 0, -breathe)
			end
			if joints.rightShoulder then
				joints.rightShoulder.Transform = CFrame.Angles(swing * 0.85, 0, breathe)
			end
			if joints.rootJoint then
				joints.rootJoint.Transform = CFrame.new(0, bob + breathe * 0.4, 0)
			end
			if joints.neck then
				joints.neck.Transform =
					CFrame.Angles(0, math.sin(now * 0.7 + joints.phase * 0.05) * 0.08 * (1 - math.min(moving, 1)), 0)
			end
		end
	end
end

return Animator
