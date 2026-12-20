--!strict
-- Local visual effects: deterministic ghost balls matching server trajectories,
-- auto lock-on reticle, hit-stop freeze, camera kick, catch/parry callouts, bot motion.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Sim = Shared:WaitForChild("Sim", 10) :: Folder
local Trajectory = require(Sim:WaitForChild("Trajectory", 10) :: ModuleScript) :: any

local Ui = require(script.Parent.Ui)

local Fx = {
	targetId = nil :: string?,
	targetModel = nil :: Model?,
	incomingAt = 0,
	incomingId = nil :: string?,
	onBanner = nil :: ((string, Color3) -> ())?,
}

local player = Players.LocalPlayer
local fxFolder = Instance.new("Folder")
fxFolder.Name = "ClientFx"
fxFolder.Parent = workspace

type Ghost = {
	id: string,
	part: Part,
	plan: any,
	startAt: number,
	endVel: Vector3,
	freezeUntil: number,
	lastPos: Vector3,
	target: string?,
}

local ghosts: { [string]: Ghost } = {}
local shakePower = 0
local hitstopUntil = 0

local lockHighlight = Instance.new("Highlight")
lockHighlight.Name = "LockRing"
lockHighlight.FillTransparency = 0.78
lockHighlight.FillColor = Color3.fromRGB(255, 70, 60)
lockHighlight.OutlineColor = Color3.fromRGB(255, 220, 90)
lockHighlight.OutlineTransparency = 0
lockHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
lockHighlight.Enabled = false
lockHighlight.Parent = fxFolder

local materialMap: { [string]: Enum.Material } = {
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Neon = Enum.Material.Neon,
	ForceField = Enum.Material.ForceField,
	Glass = Enum.Material.Glass,
	Metal = Enum.Material.Metal,
	Marble = Enum.Material.Marble,
	Foil = Enum.Material.Foil,
	Slate = Enum.Material.Slate,
	CrackedLava = Enum.Material.CrackedLava,
	DiamondPlate = Enum.Material.DiamondPlate,
}

local function v3(t: any): Vector3
	if typeof(t) == "Vector3" then
		return t
	end
	return Vector3.new(t.x, t.y, t.z)
end

local function burst(pos: Vector3, color: Color3, count: number, speed: number, radius: number?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	p.Parent = fxFolder
	local em = Instance.new("ParticleEmitter")
	em.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	em.LightEmission = 1
	em.Lifetime = NumberRange.new(0.25, 0.55)
	em.Speed = NumberRange.new(speed * 0.5, speed)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Size = NumberSequence.new(if radius then math.max(0.6, radius * 0.14) else 0.7, 0)
	em.Rate = 0
	em.Parent = p
	em:Emit(count)
	task.delay(0.8, function()
		if p.Parent then
			p:Destroy()
		end
	end)
end

local function ring(pos: Vector3, radius: number, color: Color3, seconds: number)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Material = Enum.Material.ForceField
	p.Color = color
	p.Transparency = 0.25
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	p.Parent = fxFolder
	task.spawn(function()
		local start = os.clock()
		while p.Parent do
			local a = (os.clock() - start) / seconds
			if a >= 1 then
				p:Destroy()
				return
			end
			local s = 2 + radius * 2 * a
			p.Size = Vector3.new(s, s, s)
			p.Transparency = 0.25 + a * 0.75
			task.wait()
		end
	end)
end

local function removeGhost(id: string)
	local g = ghosts[id]
	if g then
		ghosts[id] = nil
		if g.part.Parent then
			g.part:Destroy()
		end
	end
end

local function findFighter(id: string?): Model?
	if not id then
		return nil
	end
	for _, m in CollectionService:GetTagged("Fighter") do
		if m:IsA("Model") and m:GetAttribute("FighterId") == id then
			return m
		end
	end
	return nil
end

local function localTeam(): string
	local char = player.Character
	return if char then tostring(char:GetAttribute("Team") or "hub") else "hub"
end

local function inMatch(): boolean
	local char = player.Character
	return char ~= nil and char:GetAttribute("InMatch") == true
end

local function myFighterId(): string
	return "p" .. player.UserId
end

function Fx.callout(text: string, color: Color3)
	if Fx.onBanner then
		Fx.onBanner(text, color)
	end
end

function Fx.predictCatch()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		ring(root.Position, 3.6, Ui.Palette.blue, 0.22)
	end
end

function Fx.handle(kind: string, data: any)
	local d = if type(data) == "table" then data else {}
	if kind == "throw" then
		removeGhost(d.id)
		local p = Instance.new("Part")
		p.Name = "GhostBall"
		p.Shape = Enum.PartType.Ball
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		local size = tonumber(d.size) or 2.2
		p.Size = Vector3.new(size, size, size)
		p.Color = if typeof(d.color) == "Color3" then d.color else Ui.Palette.accent
		p.Material = materialMap[d.material or "SmoothPlastic"] or Enum.Material.Neon
		p.CFrame = CFrame.new(v3(d.p0))
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, size * 0.3, 0)
		a0.Parent = p
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -size * 0.3, 0)
		a1.Parent = p
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Lifetime = 0.25
		tr.LightEmission = 1
		tr.Color = ColorSequence.new(p.Color)
		tr.Transparency = NumberSequence.new(0.15, 1)
		tr.Parent = p
		p.Parent = fxFolder
		local plan = { p0 = d.p0, p1 = d.p1, p2 = d.p2, duration = d.duration }
		ghosts[d.id] = {
			id = d.id,
			part = p,
			plan = plan,
			startAt = d.startAt,
			endVel = if typeof(d.endVel) == "Vector3" then d.endVel else v3(d.endVel),
			freezeUntil = 0,
			lastPos = v3(d.p0),
			target = d.target,
		}
		if d.target == myFighterId() and (d.flight == "throw" or d.flight == "cannon") then
			Fx.incomingAt = d.startAt + d.duration
			Fx.incomingId = d.id
			Fx.callout("INCOMING!", Ui.Palette.red)
		end
	elseif kind == "flightEnd" then
		removeGhost(d.id)
		if d.id == Fx.incomingId then
			Fx.incomingId = nil
		end
	elseif kind == "pending" then
		local g = ghosts[d.id]
		if g then
			g.freezeUntil = os.clock() + 0.06
		end
	elseif kind == "hit" then
		hitstopUntil = os.clock() + 0.06
		shakePower = math.max(shakePower, if d.id == myFighterId() then 1.4 else 0.45)
		burst(v3(d.pos), Ui.Palette.red, 14, 24)
		if d.id == myFighterId() then
			Fx.callout("HIT!", Ui.Palette.red)
		end
	elseif kind == "ko" then
		shakePower = math.max(shakePower, if d.by == myFighterId() or d.id == myFighterId() then 1.8 else 0.6)
		burst(v3(d.pos), Ui.Palette.gold, 28, 34, 2)
		ring(v3(d.pos), 6, Ui.Palette.accent, 0.35)
		if d.by == myFighterId() then
			Fx.callout("KO!", Ui.Palette.gold)
		elseif d.id == myFighterId() then
			Fx.callout("KNOCKED OUT!", Ui.Palette.red)
		end
	elseif kind == "catch" then
		hitstopUntil = os.clock() + 0.06
		burst(v3(d.pos), if d.perfect then Ui.Palette.gold else Ui.Palette.blue, 18, 24)
		if d.id == myFighterId() then
			Fx.callout(
				if d.perfect then "PERFECT CATCH!" else "CATCH!",
				if d.perfect then Ui.Palette.gold else Ui.Palette.blue
			)
			shakePower = math.max(shakePower, 0.5)
		end
	elseif kind == "parry" then
		burst(v3(d.pos), Ui.Palette.gold, 22, 28)
		ring(v3(d.pos), 5, Ui.Palette.gold, 0.3)
		if d.id == myFighterId() then
			Fx.callout("PARRY!", Ui.Palette.gold)
			shakePower = math.max(shakePower, 0.9)
		end
	elseif kind == "dodge" then
		if d.id == myFighterId() then
			Fx.callout("DODGE!", Ui.Palette.green)
		end
	elseif kind == "explode" then
		local r = tonumber(d.radius) or 10
		local col = if typeof(d.color) == "Color3" then d.color else Ui.Palette.accent
		ring(v3(d.pos), r, col, 0.45)
		burst(v3(d.pos), col, 32, 36, r * 0.4)
		shakePower = math.max(shakePower, 1.3)
	elseif kind == "well" then
		ring(v3(d.pos), tonumber(d.radius) or 14, Ui.Palette.purple, 0.55)
		burst(v3(d.pos), Ui.Palette.purple, 22, 20)
	elseif kind == "cage" then
		local m = findFighter(d.id)
		local root = m and m:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			ring(root.Position, 4.5, Ui.Palette.blue, tonumber(d.seconds) or 2.5)
		end
	elseif kind == "dash" then
		local m = findFighter(d.id)
		local root = m and m:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			burst(root.Position, Ui.Palette.blue, 10, 14)
		end
	elseif kind == "knock" then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local dir = v3(d.dir)
			local flat = Vector3.new(dir.X, 0, dir.Z)
			flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, 1)
			root.AssemblyLinearVelocity = flat * (tonumber(d.power) or 28) + Vector3.new(0, if d.ko then 28 else 14, 0)
		end
	elseif kind == "fake" then
		local m = findFighter(d.id)
		local root = m and m:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			ring(root.Position, 3.2, Ui.Palette.gold, 0.22)
		end
	elseif kind == "blocked" then
		burst(v3(d.pos), Color3.fromRGB(160, 220, 255), 8, 12)
	end
end

local function updateLockOn()
	if not inMatch() then
		Fx.targetId = nil
		Fx.targetModel = nil
		lockHighlight.Enabled = false
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not (root and root:IsA("BasePart") and cam) then
		lockHighlight.Enabled = false
		return
	end
	local team = localTeam()
	local origin = root.Position
	local aim = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	aim = if aim.Magnitude > 0.01 then aim.Unit else root.CFrame.LookVector
	local bestId, bestModel, bestScore = nil :: string?, nil :: Model?, math.huge
	for _, m in CollectionService:GetTagged("Fighter") do
		if not m:IsA("Model") or m == char then
			continue
		end
		if m:GetAttribute("InMatch") ~= true or m:GetAttribute("KO") == true or m:GetAttribute("Curled") == true then
			continue
		end
		if m:GetAttribute("Team") == team then
			continue
		end
		local r = m:FindFirstChild("HumanoidRootPart")
		if not (r and r:IsA("BasePart")) then
			continue
		end
		local to = r.Position - origin
		local d = to.Magnitude
		if d <= Config.Fighter.LockRange and d > 0.1 then
			local flat = Vector3.new(to.X, 0, to.Z)
			local cos = if flat.Magnitude > 0 then flat.Unit:Dot(aim) else 1
			local score = d * (2 - cos) + (if cos < 0.5 then 300 else 0)
			if score < bestScore then
				bestScore = score
				bestId = tostring(m:GetAttribute("FighterId") or "")
				bestModel = m
			end
		end
	end
	Fx.targetId = bestId
	Fx.targetModel = bestModel
	if bestModel then
		lockHighlight.Adornee = bestModel
		lockHighlight.Enabled = true
	else
		lockHighlight.Enabled = false
	end
end

local function animateBots(t: number)
	for _, m in CollectionService:GetTagged("Fighter") do
		if not m:IsA("Model") or m:GetAttribute("IsBot") ~= true then
			continue
		end
		local root = m:FindFirstChild("HumanoidRootPart")
		local torso = m:FindFirstChild("Torso")
		if not (root and root:IsA("BasePart") and torso and torso:IsA("BasePart")) then
			continue
		end
		local vel = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
		local swing = if vel > 1 then math.sin(t * 10) * 0.65 else math.sin(t * 2) * 0.05
		local ls = torso:FindFirstChild("Left Shoulder")
		local rs = torso:FindFirstChild("Right Shoulder")
		local lh = torso:FindFirstChild("Left Hip")
		local rh = torso:FindFirstChild("Right Hip")
		local holding = tostring(m:GetAttribute("Holding") or "") ~= ""
		if ls and ls:IsA("Motor6D") then
			ls.Transform = CFrame.Angles(swing, 0, 0)
		end
		if rs and rs:IsA("Motor6D") then
			rs.Transform = CFrame.Angles(if holding then math.rad(75) else -swing, 0, 0)
		end
		if lh and lh:IsA("Motor6D") then
			lh.Transform = CFrame.Angles(-swing * 0.9, 0, 0)
		end
		if rh and rh:IsA("Motor6D") then
			rh.Transform = CFrame.Angles(swing * 0.9, 0, 0)
		end
	end
end

function Fx.step(dt: number)
	local now = workspace:GetServerTimeNow()
	local clock = os.clock()
	for id, g in ghosts do
		if clock < g.freezeUntil or clock < hitstopUntil then
			continue
		end
		local elapsed = now - g.startAt
		if elapsed < 0 then
			g.part.CFrame = CFrame.new(v3(g.plan.p0))
		elseif elapsed <= g.plan.duration then
			local pt = v3(Trajectory.sample(g.plan, elapsed / g.plan.duration))
			g.lastPos = pt
			g.part.CFrame = CFrame.new(pt)
		else
			local pt = v3(g.plan.p2) + g.endVel * (elapsed - g.plan.duration)
			g.part.CFrame = CFrame.new(pt)
			if elapsed > g.plan.duration + 1.2 then
				removeGhost(id)
			end
		end
	end
	updateLockOn()
	animateBots(clock)
	local cam = workspace.CurrentCamera
	if cam and shakePower > 0.01 then
		cam.CFrame *= CFrame.new(
			(math.random() - 0.5) * shakePower * 0.35,
			(math.random() - 0.5) * shakePower * 0.35,
			0
		)
		shakePower = math.max(0, shakePower - dt * 6)
	end
end

return Fx
