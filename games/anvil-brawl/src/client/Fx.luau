--!strict
-- Game feel: swing tweens with wind-up, hit-stop, camera shake, damage numbers,
-- knockback and boost impulses, boss telegraphs and shockwaves.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Net)

local Fx = {}

local lp = Players.LocalPlayer
local REST = CFrame.new(1.4, 0.1, -0.9) * CFrame.Angles(math.rad(-55), 0, 0)
local folder = Instance.new("Folder")
folder.Name = "ClientFx"
folder.Parent = workspace

-- ── camera shake + FOV punch ──────────────────────────────────────────────────
local shakeAmp = 0
local fovKick = 0
function Fx.shake(amount: number)
	shakeAmp = math.min(shakeAmp + amount, 1.6)
end
function Fx.kick(amount: number)
	fovKick = math.min(fovKick + amount, 10)
end

RunService:BindToRenderStep("AnvilShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if shakeAmp > 0.01 then
		local t = os.clock() * 40
		local off = Vector3.new(math.noise(t, 0, 1), math.noise(0, t, 2), 0) * shakeAmp
		cam.CFrame = cam.CFrame * CFrame.new(off * 0.4) * CFrame.Angles(0, 0, math.noise(t, 3) * shakeAmp * 0.02)
		shakeAmp = math.max(0, shakeAmp - dt * 4)
	end
	cam.FieldOfView = 70 + fovKick
	fovKick = math.max(0, fovKick - dt * 40)
end)

-- ── swings ────────────────────────────────────────────────────────────────────
local active: { [Instance]: Tween } = {}
local localTween: Tween? = nil

local function gripOf(m: Instance?): Motor6D?
	if not m then
		return nil
	end
	local root = m:FindFirstChild("HumanoidRootPart")
	local g = root and root:FindFirstChild("WeaponGrip")
	return if g and g:IsA("Motor6D") then g else nil
end

type Step = { cf: CFrame, t: number, ease: Enum.EasingStyle }

local function chain(motor: Motor6D, steps: { Step }, isLocal: boolean)
	task.spawn(function()
		for _, s in steps do
			if not motor.Parent then
				return
			end
			local tw = TweenService:Create(motor, TweenInfo.new(s.t, s.ease, Enum.EasingDirection.Out), { C0 = s.cf })
			active[motor] = tw
			if isLocal then
				localTween = tw
			end
			tw:Play()
			tw.Completed:Wait()
		end
		active[motor] = nil
	end)
end

function Fx.swing(m: Instance?, windUp: number, isLocal: boolean)
	local motor = gripOf(m)
	if not motor then
		return
	end
	local prev = active[motor]
	if prev then
		prev:Cancel()
	end
	chain(motor, {
		{
			cf = REST * CFrame.Angles(math.rad(75), 0, math.rad(-10)),
			t = math.max(windUp, 0.06),
			ease = Enum.EasingStyle.Quad,
		},
		{ cf = REST * CFrame.Angles(math.rad(-75), 0, math.rad(15)), t = 0.07, ease = Enum.EasingStyle.Linear },
		{ cf = REST, t = 0.22, ease = Enum.EasingStyle.Back },
	}, isLocal)
end

function Fx.whirl(m: Instance?, windUp: number)
	local motor = gripOf(m)
	if not motor then
		return
	end
	local steps: { Step } = {
		{ cf = REST * CFrame.Angles(math.rad(60), 0, 0), t = windUp, ease = Enum.EasingStyle.Quad },
	}
	for i = 1, 4 do
		table.insert(steps, {
			cf = CFrame.Angles(0, math.rad(i * 90), 0) * REST,
			t = 0.07,
			ease = Enum.EasingStyle.Linear,
		})
	end
	table.insert(steps, { cf = REST, t = 0.15, ease = Enum.EasingStyle.Back })
	chain(motor, steps, false)
end

-- Hit-stop: freeze the local swing for a few frames so contact reads as weight.
function Fx.hitStop(secs: number)
	local tw = localTween
	if tw and tw.PlaybackState == Enum.PlaybackState.Playing then
		tw:Pause()
		task.delay(secs, function()
			if tw.PlaybackState == Enum.PlaybackState.Paused then
				tw:Play()
			end
		end)
	end
end

-- ── world-space text ──────────────────────────────────────────────────────────
function Fx.float(pos: Vector3, text: string, color: Color3, size: number, life: number?)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos
	anchor.Parent = folder
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 60)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.2
	t.Font = Enum.Font.GothamBlack
	t.TextSize = size
	t.Parent = bb
	local l = life or 0.9
	TweenService:Create(anchor, TweenInfo.new(l, Enum.EasingStyle.Quad), { Position = pos + Vector3.new(0, 4, 0) })
		:Play()
	TweenService:Create(t, TweenInfo.new(l * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, l * 0.4), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, l + 0.1)
end

local function burst(pos: Vector3, color: Color3, count: number, speed: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Position = pos
	p.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.Lifetime = NumberRange.new(0.25, 0.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(0.5, 0)
	e.Rate = 0
	e.Parent = p
	e:Emit(count)
	Debris:AddItem(p, 1)
end
Fx.burst = burst

local function ring(pos: Vector3, radius: number, color: Color3, life: number, startRadius: number?)
	local r = Instance.new("Part")
	r.Shape = Enum.PartType.Cylinder
	r.Anchored = true
	r.CanCollide = false
	r.CanQuery = false
	r.CanTouch = false
	r.Material = Enum.Material.Neon
	r.Color = color
	r.Transparency = 0.3
	local s = (startRadius or 0.5) * 2
	r.Size = Vector3.new(0.3, s, s)
	r.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	r.Parent = folder
	TweenService:Create(r, TweenInfo.new(life, Enum.EasingStyle.Quad), {
		Size = Vector3.new(0.3, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(r, life + 0.1)
end

-- ── impulses on the local character ──────────────────────────────────────────
local function impulse(v: Vector3, secs: number)
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and hum) then
		return
	end
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	local a = Instance.new("Attachment")
	a.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = a
	lv.MaxForce = 1e6
	lv.VectorVelocity = v
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	root.AssemblyLinearVelocity = v
	task.delay(secs, function()
		lv:Destroy()
		a:Destroy()
	end)
end

function Fx.start()
	Net.on("swing", function(d)
		local isLocal = lp.Character ~= nil and d.m == lp.Character
		Fx.swing(d.m, d.w or 0.12, isLocal)
	end)
	Net.on("special", function(d)
		if d.w then
			Fx.whirl(d.m, 0.15)
		else
			Fx.swing(d.m, 0.2, false)
		end
		local root = d.m and d.m:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			ring(
				root.Position - Vector3.new(0, 2.5, 0),
				12,
				if d.g then Color3.fromRGB(120, 200, 255) else Color3.fromRGB(255, 160, 60),
				0.4
			)
		end
	end)
	Net.on("dmg", function(d)
		if d.t then
			Fx.float(d.p, d.t, Color3.fromRGB(200, 220, 255), 22, 0.7)
			return
		end
		local color = if d.h
			then Color3.fromRGB(255, 90, 80)
			elseif d.c then Color3.fromRGB(255, 220, 60)
			else Color3.new(1, 1, 1)
		Fx.float(d.p, if d.c then tostring(d.n) .. "!" else tostring(d.n), color, if d.c then 34 else 26)
		burst(d.p, color, if d.c then 14 else 6, 18)
	end)
	Net.on("hit", function(d)
		Fx.hitStop(if d.c then 0.1 else 0.06)
		Fx.shake(if d.c then 0.8 else 0.35)
		Fx.kick(if d.c then 5 else 2.5)
	end)
	Net.on("hurt", function(d)
		Fx.shake(math.clamp(d.n / 15, 0.3, 1.2))
	end)
	Net.on("knock", function(d)
		impulse(d.v, 0.15)
		Fx.shake(0.6)
	end)
	Net.on("boost", function(d)
		local char = lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local cam = workspace.CurrentCamera
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local dir = if hum and hum.MoveDirection.Magnitude > 0.1
				then hum.MoveDirection
				else (if cam then cam.CFrame.LookVector else root.CFrame.LookVector)
			dir = Vector3.new(dir.X, 0, dir.Z)
			dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, -1)
			root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
			impulse(dir * d.s + Vector3.new(0, 18, 0), 0.22)
			Fx.kick(8)
		end
	end)
	Net.on("boostfx", function(d)
		local root = d.m and d.m:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			burst(root.Position, Color3.fromRGB(255, 150, 40), 24, 26)
		end
	end)
	Net.on("telegraph", function(d)
		-- Filling disc: the slam lands when the inner disc meets the outer ring.
		ring(d.p, d.r, Color3.fromRGB(255, 40, 30), d.t, 0.5)
	end)
	Net.on("shock", function(d)
		ring(d.p, d.r * 1.3, Color3.fromRGB(255, 190, 120), 0.35, d.r * 0.4)
		burst(d.p + Vector3.new(0, 1, 0), Color3.fromRGB(255, 140, 60), 30, 40)
		local char = lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local dist = (root.Position - d.p).Magnitude
			if dist < d.r * 3 then
				Fx.shake(1.2 * (1 - dist / (d.r * 3)) + 0.2)
			end
		end
	end)
	Net.on("loot", function(d)
		local text = d.text or string.format("+%d scrap  +%d xp", d.s or 0, d.x or 0)
		Fx.float(d.p, text, Color3.fromRGB(255, 205, 70), 24, 1.3)
	end)
end

return Fx
