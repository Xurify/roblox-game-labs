--!strict
-- The body of the one behind you: a jointed wooden figure in your clothes. It walks what the server sends and
-- nothing else. In this chapter its eyes are painted shut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Mesh = require(script.Parent.Kit.Mesh)

local Behind = {}
Behind.__index = Behind

type Point = { number } -- t, x, y, z, yaw, pitch

export type Behind = typeof(setmetatable(
	{} :: {
		owner: number,
		model: Model?,
		root: BasePart?,
		lift: number,
		joints: { [string]: { motor: Motor6D, rest: CFrame } },
		list: { Point },
		at: number,
		here: boolean,
		pos: Vector3, -- on the floor, in the house
		yaw: number,
		speed: number,
		stride: number,
		phase: number,
		reach: number,
		origin: Vector3,
	},
	Behind
))

local PINE = Color3.fromRGB(206, 158, 106)
local INK = Color3.fromRGB(34, 24, 24)
local head: MeshPart? = nil

-- A turned wooden head, 1.2 studs. Two shut eyes, a little too far apart and not quite level. No mouth.
function Behind.load()
	local b = Mesh.new()
	local v3 = Vector3.new
	b:blob(v3(1.16, 1.28, 1.14), 3, CFrame.identity, PINE)
	local function on(x: number, y: number, out: number?): Vector3
		local z = math.sqrt(math.max(0.02, 1 - (x / 0.58) ^ 2 - (y / 0.64) ^ 2))
		return v3(x, y, -0.57 * z) * (out or 1.008)
	end
	local function stroke(
		from: number,
		to: number,
		steps: number,
		f: (number) -> (number, number),
		r: number,
		c: Color3
	)
		local line = {}
		for k = 0, steps do
			local x, y = f(from + (to - from) * k / steps)
			table.insert(line, on(x, y))
		end
		b:tube(line, r, 5, c)
	end
	for side = -1, 1, 2 do
		local ex, ey = side * 0.255, if side == 1 then 0.02 else -0.025
		local function lid(d: number): number
			return ey - 0.06 * (1 - (d / 0.135) ^ 2)
		end
		stroke(-0.135, 0.135, 9, function(d)
			return ex + d, lid(d)
		end, 0.015, INK)
		for k = -2, 2 do
			local d = k * 0.05
			b:tube({ on(ex + d, lid(d)), on(ex + d * 1.35, lid(d) - 0.075, 1.02) }, 0.009, 4, INK)
		end
		stroke(-0.11, 0.11, 6, function(d)
			return ex + d, ey + 0.19 + (if side == 1 then 0.035 else 0) - 1.9 * d * d
		end, 0.009, INK)
		local cheek = on(side * 0.3, -0.24, 0.985)
		b:blob(v3(0.22, 0.2, 0.05), 2, CFrame.lookAt(cheek, cheek * 2), Color3.fromRGB(196, 96, 78))
	end
	-- the wood has split from the crown down past one eye
	stroke(0.6, -0.12, 14, function(y)
		return -0.09 - 0.05 * math.sin(y * 11) - (0.6 - y) * 0.06, y
	end, 0.007, Color3.fromRGB(84, 56, 40))
	b:lathe(
		{ Vector2.new(0.2, -0.78), Vector2.new(0.24, -0.62), Vector2.new(0.3, -0.52) },
		12,
		nil,
		PINE:Lerp(INK, 0.35)
	)
	b:shade({ low = 0.8, high = 1.05, grain = 0.04, under = 0.3 })
	head = b:build({ smooth = 50, material = Enum.Material.Wood, name = "WoodenHead", uv = 3 })
end

-- Fresh joints from the rig's own attachments: avatars come with different kinds, and an animated one keeps its pose.
local R15 = {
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
local function rejoint(model: Model)
	for _, d in model:GetDescendants() do
		if
			d:IsA("AnimationConstraint")
			or d:IsA("BallSocketConstraint")
			or d:IsA("NoCollisionConstraint")
			or (d:IsA("Motor6D") and model:FindFirstChild("UpperTorso"))
		then
			d:Destroy()
		end
	end
	for _, j in R15 do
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

-- A wooden copy of a player. Also used for portraits, so it can be asked for with a real face.
function Behind.copy(owner: number, wooden: boolean): Model?
	local player = Players:GetPlayerByUserId(owner)
	local model: Model? = nil
	local c = player and player.Character
	if c then
		local was = c.Archivable
		c.Archivable = true
		local ok, m = pcall(function()
			return c:Clone()
		end)
		c.Archivable = was
		model = if ok then m else nil
	end
	if not model then
		local ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(
				Instance.new("HumanoidDescription"),
				Enum.HumanoidRigType.R15
			)
		end)
		model = if ok then m else nil
	end
	if not model then
		return nil
	end
	for _, d in model:GetDescendants() do
		if
			d:IsA("LuaSourceContainer")
			or d:IsA("Sound")
			or d:IsA("Animator")
			or d:IsA("ForceField")
			or d:IsA("Tool")
			or d:IsA("BillboardGui")
		then
			d:Destroy()
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Smoke") then
			d.Enabled = false
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
			d.Anchored = false
			d.LocalTransparencyModifier = 0
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.EvaluateStateMachine = false
		hum.RequiresNeck = false
	end
	if wooden then
		rejoint(model)
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				p.Color = p.Color:Lerp(PINE, 0.86)
				p.Material = Enum.Material.Wood
				p.Reflectance = 0
			elseif p:IsA("BodyColors") then
				for _, n in
					{
						"HeadColor3",
						"LeftArmColor3",
						"RightArmColor3",
						"LeftLegColor3",
						"RightLegColor3",
						"TorsoColor3",
					}
				do
					(p :: any)[n] = ((p :: any)[n] :: Color3):Lerp(PINE, 0.86)
				end
			end
		end
		local own = model:FindFirstChild("Head") :: BasePart?
		if own then
			for _, d in own:GetChildren() do
				if d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("FaceControls") or d:IsA("SpecialMesh") then
					d:Destroy()
				end
			end
			own.Transparency = 1
			local k = own.Size.Y / 1.2
			if head then
				Mesh.attach(head, own, nil, k)
			else
				own.Transparency = 0
			end
		end
		-- turned joints: a peg in every knee, elbow and wrist
		for _, j in model:GetDescendants() do
			if
				j:IsA("Motor6D")
				and j.Part1
				and j.Part0
				and j.Name ~= "Root"
				and j.Name ~= "RootJoint"
				and j.Name ~= "Waist"
			then
				local p0, p1 = j.Part0 :: BasePart, j.Part1 :: BasePart
				local w = math.min(p0.Size.X, p0.Size.Z, p1.Size.X, p1.Size.Z)
				local ball = Instance.new("Part")
				ball.Shape = Enum.PartType.Ball
				local s = w * (if j.Name == "Neck" then 0.42 else 0.8)
				ball.Size = Vector3.one * s
				ball.Color = PINE:Lerp(Color3.fromRGB(120, 78, 46), 0.45)
				ball.Material = Enum.Material.Wood
				ball.CanCollide = false
				ball.CanQuery = false
				ball.CanTouch = false
				ball.Massless = true
				ball.Name = "Peg"
				-- a WeldConstraint would keep the gap of the step your body was in the middle of when it was copied
				local weld = Instance.new("Weld")
				weld.C0 = CFrame.new(j.C0.Position)
				weld.Part0 = p0
				weld.Part1 = ball
				weld.Parent = ball
				ball.Parent = model
			end
		end
	end
	return model
end

function Behind.new(owner: number, origin: Vector3, parent: Instance): Behind
	local self: Behind = setmetatable({
		owner = owner,
		model = nil :: Model?,
		root = nil :: BasePart?,
		lift = 3,
		joints = {},
		list = {},
		at = 1,
		here = false,
		pos = Vector3.zero,
		yaw = 0,
		speed = 0,
		stride = 0,
		phase = 0,
		reach = 0,
		origin = origin,
	}, Behind) :: any
	local model = Behind.copy(owner, true)
	if model then
		model.Name = "Behind"
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = model:FindFirstChildOfClass("Humanoid")
		if root and hum then
			root.Anchored = true
			root.Transparency = 1
			self.root = root
			self.lift = if hum.RigType == Enum.HumanoidRigType.R6 then 3 else hum.HipHeight + root.Size.Y / 2
			for _, j in model:GetDescendants() do
				if j:IsA("Motor6D") then
					self.joints[j.Name] = { motor = j, rest = j.C0 }
					j.Transform = CFrame.identity
				end
			end
			self.model = model
			model:PivotTo(CFrame.new(origin - Vector3.new(0, 200, 0)))
			model.Parent = parent
		end
	end
	return self
end

function Behind.feed(self: Behind, list: { Point })
	for _, p in list do
		table.insert(self.list, p)
	end
end

local function pose(self: Behind, name: string, r: CFrame)
	local j = self.joints[name]
	if j then
		j.motor.C0 = j.rest * r
	end
end

-- Moves it to where you were a minute ago. Returns true on the frame its foot comes down.
function Behind.step(self: Behind, now: number, dt: number): boolean
	local t = now - Config.Delay
	local list = self.list
	local n = #list
	if n == 0 or t < list[1][1] then
		self.here = false
		return false
	end
	while self.at < n and list[self.at + 1][1] <= t do
		self.at += 1
	end
	local a, b = list[self.at], list[math.min(self.at + 1, n)]
	local k = if b[1] > a[1] then math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1) else 0
	local x, z = a[2] + (b[2] - a[2]) * k, a[4] + (b[4] - a[4]) * k
	local turn = (b[5] - a[5] + math.pi) % (math.pi * 2) - math.pi
	local before = self.pos
	local first = not self.here
	self.here = true
	self.pos = Vector3.new(x, 0, z)
	self.yaw = a[5] + turn * k
	local moved = if first then 0 else (self.pos - before).Magnitude
	-- how fast you were going then, over a third of a second
	local p, q = list[math.max(1, self.at - 3)], list[math.min(n, self.at + 3)]
	local over = q[1] - p[1]
	self.speed = if over > 0.05 then math.sqrt((q[2] - p[2]) ^ 2 + (q[4] - p[4]) ^ 2) / over else 0
	self.stride += moved
	local foot = false
	-- the same stride as yours, so that the steps you hear are the steps you made
	if self.stride > 3.4 then
		self.stride -= 3.4
		foot = true
	end
	self.phase += moved / 3.4 * math.pi
	self.reach = math.max(0, self.reach - dt * 1.7)
	if self.root and self.model then
		-- a doll walks from the hip: straight legs, hardly any arms, and a small tilt from side to side
		local go = math.clamp(self.speed / 6, 0, 1)
		local s = math.sin(self.phase)
		self.model:PivotTo(
			CFrame.new(
				self.origin + self.pos + Vector3.new(0, self.lift + math.abs(math.cos(self.phase)) * 0.09 * go, 0)
			)
				* CFrame.Angles(0, self.yaw, 0)
				* CFrame.Angles(0, 0, s * 0.035 * go)
		)
		local swing = 0.52 * go
		pose(self, "LeftHip", CFrame.Angles(s * swing, 0, 0))
		pose(self, "RightHip", CFrame.Angles(-s * swing, 0, 0))
		pose(self, "LeftKnee", CFrame.Angles(-math.max(0, -s) * 0.22 * go, 0, 0))
		pose(self, "RightKnee", CFrame.Angles(-math.max(0, s) * 0.22 * go, 0, 0))
		pose(self, "LeftShoulder", CFrame.Angles(-s * 0.13 * go, 0, -0.05))
		pose(self, "RightShoulder", CFrame.Angles(s * 0.13 * go + math.sin(self.reach * math.pi) * 1.5, 0, 0.05))
		pose(self, "RightElbow", CFrame.Angles(math.sin(self.reach * math.pi) * 0.35, 0, 0))
		pose(self, "LeftElbow", CFrame.Angles(0.12, 0, 0))
		-- the head sits a little further round than it should
		pose(self, "Neck", CFrame.Angles(-0.06, 0, 0.1))
		-- R6
		pose(self, "Left Hip", CFrame.Angles(0, 0, -s * swing))
		pose(self, "Right Hip", CFrame.Angles(0, 0, -s * swing))
	end
	return foot
end

function Behind.gesture(self: Behind)
	self.reach = 1
end

function Behind.destroy(self: Behind)
	if self.model then
		self.model:Destroy()
	end
end

return Behind
