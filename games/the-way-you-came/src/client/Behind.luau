--!strict
-- The body of the one behind you: a jointed wooden figure in your clothes. It walks what the server sends and
-- nothing else. In this chapter its eyes are painted shut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Paint = require(script.Parent.Kit.Paint)
local Make = require(script.Parent.House.Make)

local Behind = {}
Behind.__index = Behind

type Point = { number } -- t, x, y, z, yaw, pitch

export type Behind = typeof(setmetatable(
	{} :: {
		owner: number,
		model: Model?,
		root: BasePart?,
		lift: number,
		joints: { [string]: Motor6D },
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

local PINE = Color3.fromRGB(214, 176, 128)
local face: Content? = nil

-- Two shut eyes with painted lashes, a little too far apart and not quite level, two round cheeks. No mouth.
local function paintFace(): Content?
	if face then
		return face
	end
	local function near(a: number, b: number, x: number): number
		return Paint.smooth(b, a, x)
	end
	face = Paint.image(192, 192, function(px, py)
		local x, y = px / 192 - 0.5, py / 192 - 0.5
		local ink, blush = 0, 0
		for s = -1, 1, 2 do
			local ex, ey = s * 0.215, if s == 1 then 0.0 else 0.022
			local dx, dy = x - ex, y - ey
			-- the lid: an arc that hangs down
			local arc = 0.055 - 4.6 * dx * dx
			if math.abs(dx) < 0.105 then
				ink = math.max(ink, near(0.009, 0.015, math.abs(dy - arc)))
			end
			for k = -3, 3 do
				local lx = dx - k * 0.028
				local top = 0.055 - 4.6 * (k * 0.028) ^ 2
				local t = (dy - top) / 0.05
				if t > 0 and t < 1 then
					ink = math.max(ink, near(0.0045, 0.008, math.abs(lx - k * 0.007 * t)) * (1 - t * 0.3))
				end
			end
			-- brow: one thin stroke, higher on one side
			local by = dy + 0.13 + (if s == 1 then 0.018 else 0) + 1.6 * dx * dx
			if math.abs(dx) < 0.09 then
				ink = math.max(ink, near(0.004, 0.009, math.abs(by)) * 0.8)
			end
			blush = math.max(blush, near(0.05, 0.085, math.sqrt((x - s * 0.25) ^ 2 + (y - 0.17) ^ 2)) * 0.5)
		end
		local a = math.max(ink, blush)
		-- the paint has cracked in places
		a *= 1 - 0.5 * Paint.smooth(0.28, 0.4, math.abs(math.noise(px * 0.09, py * 0.09, 2)))
		if ink >= blush then
			return 0.09, 0.06, 0.06, a
		end
		return 0.72, 0.25, 0.2, a
	end)
	return face
end
Behind.paintFace = paintFace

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
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
				p.Color = p.Color:Lerp(PINE, 0.72)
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
					(p :: any)[n] = ((p :: any)[n] :: Color3):Lerp(PINE, 0.72)
				end
			end
		end
		local head = model:FindFirstChild("Head") :: BasePart?
		if head then
			for _, d in head:GetChildren() do
				if d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("FaceControls") then
					d:Destroy()
				end
			end
			if head:IsA("MeshPart") then
				head.TextureID = ""
			end
			Make.decal(head, Enum.NormalId.Front, paintFace())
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
				local w = math.min(p1.Size.X, p1.Size.Z)
				local ball = Instance.new("Part")
				ball.Shape = Enum.PartType.Ball
				local s = w * (if j.Name == "Neck" then 0.42 else 0.78)
				ball.Size = Vector3.one * s
				ball.Color = PINE:Lerp(Color3.fromRGB(120, 78, 46), 0.45)
				ball.Material = Enum.Material.Wood
				ball.CanCollide = false
				ball.CanQuery = false
				ball.CanTouch = false
				ball.Massless = true
				ball.Name = "Peg"
				ball.CFrame = p0.CFrame * j.C0
				local weld = Instance.new("WeldConstraint")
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
					self.joints[j.Name] = j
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
		j.Transform = r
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
	self.speed += ((moved / math.max(dt, 1e-3)) - self.speed) * math.min(1, dt * 14)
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
