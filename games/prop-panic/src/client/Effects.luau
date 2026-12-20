--!strict
-- Client-side game feel: hit-stop, camera shake, world bursts, radar pings,
-- toasts, announcements, round feed and floating coin/XP popups.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent.Theme)

local Effects = {}

local localPlayer = Players.LocalPlayer
local shakeMag = 0
local shakeUntil = 0
local uiRoot: ScreenGui? = nil
local announceLabel: TextLabel? = nil
local announceFrame: Frame? = nil
local toastLabel: TextLabel? = nil
local toastFrame: Frame? = nil
local feedContainer: Frame? = nil
local radarVignette: Frame? = nil
local coinPopContainer: Frame? = nil

local announceToken = 0
local toastToken = 0

local function burst(pos: Vector3, color: Color3, count: number, speed: number, size: number)
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.4, 0.4, 0.4)
	p.Position = pos
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Parent = Workspace
	local att = Instance.new("Attachment")
	att.Parent = p
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color)
	pe.Lifetime = NumberRange.new(0.35, 0.75)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Rate = 0
	pe.LightEmission = 0.6
	pe.Parent = att
	pe:Emit(count)
	Debris:AddItem(p, 1.5)
end

local function ringPulse(pos: Vector3, color: Color3, maxSize: number, dur: number)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.25, 1, 1)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Transparency = 0.25
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = Workspace
	local tw = TweenService:Create(
		p,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.15, maxSize, maxSize), Transparency = 1 }
	)
	tw:Play()
	Debris:AddItem(p, dur + 0.1)
end

local function radarBeacon(pos: Vector3)
	local beacon = Instance.new("Part")
	beacon.Shape = Enum.PartType.Ball
	beacon.Size = Vector3.new(2, 2, 2)
	beacon.Position = pos
	beacon.Color = Color3.fromRGB(255, 65, 80)
	beacon.Material = Enum.Material.Neon
	beacon.Transparency = 0.2
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.CanTouch = false
	beacon.Parent = Workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(52, 52)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 400
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromScale(1, 1)
	dot.BackgroundColor3 = Color3.fromRGB(255, 70, 85)
	dot.BackgroundTransparency = 0.2
	Theme.corner(dot, 26)
	Theme.stroke(dot, Color3.fromRGB(255, 230, 230), 2.5, 0.1)
	dot.Parent = bb
	bb.Parent = beacon

	local tw = TweenService:Create(
		dot,
		TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 1 }
	)
	tw:Play()
	ringPulse(pos, Color3.fromRGB(255, 70, 85), 18, 1.2)
	Debris:AddItem(beacon, 2.6)
end

local function floatingTag(pos: Vector3, text: string, color: Color3)
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Position = pos
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Parent = Workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(140, 38)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	local l = Theme.label(bb, text, 20, color, Theme.TitleFont, Enum.TextXAlignment.Center)
	l.Size = UDim2.fromScale(1, 1)
	l.TextStrokeTransparency = 0.3
	bb.Parent = p
	TweenService:Create(
		p,
		TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = pos + Vector3.new(0, 4.5, 0) }
	):Play()
	TweenService:Create(l, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 })
		:Play()
	Debris:AddItem(p, 1.2)
end

function Effects.shake(amount: number, duration: number)
	shakeMag = math.max(shakeMag, amount)
	shakeUntil = math.max(shakeUntil, os.clock() + duration)
end

function Effects.hitStop()
	local cam = Workspace.CurrentCamera
	if cam == nil then
		return
	end
	local orig = cam.FieldOfView
	cam.FieldOfView = orig - 5
	task.delay(0.12, function()
		TweenService:Create(cam, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			FieldOfView = orig,
		}):Play()
	end)
	Effects.shake(0.55, 0.18)
end

function Effects.announce(text: string, color: Color3?)
	local frame = announceFrame
	local label = announceLabel
	if frame == nil or label == nil then
		return
	end
	announceToken += 1
	local tok = announceToken
	label.Text = text
	label.TextColor3 = color or Theme.Accent
	frame.Visible = true
	frame.BackgroundTransparency = 0.12
	label.TextTransparency = 0
	task.delay(3.4, function()
		if tok ~= announceToken then
			return
		end
		TweenService:Create(frame, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		local tw = TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 })
		tw:Play()
		tw.Completed:Connect(function()
			if tok == announceToken then
				frame.Visible = false
			end
		end)
	end)
end

function Effects.toast(text: string, color: Color3?)
	local frame = toastFrame
	local label = toastLabel
	if frame == nil or label == nil then
		return
	end
	toastToken += 1
	local tok = toastToken
	label.Text = text
	label.TextColor3 = color or Theme.Text
	frame.Visible = true
	frame.BackgroundTransparency = 0.15
	label.TextTransparency = 0
	task.delay(2.6, function()
		if tok ~= toastToken then
			return
		end
		TweenService:Create(frame, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		local tw = TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 1 })
		tw:Play()
		tw.Completed:Connect(function()
			if tok == toastToken then
				frame.Visible = false
			end
		end)
	end)
end

function Effects.feed(text: string)
	local container = feedContainer
	if container == nil then
		return
	end
	local pill = Instance.new("Frame")
	pill.Size = UDim2.new(1, 0, 0, 26)
	pill.BackgroundColor3 = Theme.Bg
	pill.BackgroundTransparency = 0.28
	pill.BorderSizePixel = 0
	Theme.corner(pill, 8)
	local lbl = Theme.label(pill, text, 13, Theme.Text, Theme.BodyFont, Enum.TextXAlignment.Left)
	lbl.Size = UDim2.new(1, -12, 1, 0)
	lbl.Position = UDim2.fromOffset(6, 0)
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	pill.Parent = container
	while #container:GetChildren() > 5 do
		local oldest = container:GetChildren()[1]
		if oldest and oldest:IsA("GuiObject") then
			oldest:Destroy()
		else
			break
		end
	end
	Debris:AddItem(pill, 7)
end

function Effects.coinPop(coins: number, xp: number, reason: string?)
	local container = coinPopContainer
	if container == nil then
		return
	end
	local parts = {}
	if coins > 0 then
		table.insert(parts, string.format("+%d coins", coins))
	end
	if xp > 0 then
		table.insert(parts, string.format("+%d XP", xp))
	end
	if #parts == 0 then
		return
	end
	local msg = table.concat(parts, "  ·  ")
	if reason and reason ~= "" then
		msg = reason .. "   " .. msg
	end
	local l = Theme.label(container, msg, 16, Theme.Accent, Theme.TitleFont, Enum.TextXAlignment.Center)
	l.Size = UDim2.new(1, 0, 0, 26)
	l.TextStrokeTransparency = 0.3
	Debris:AddItem(l, 2.2)
	task.delay(1.3, function()
		if l.Parent then
			TweenService:Create(l, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		end
	end)
end

function Effects.pulseRadar()
	local vig = radarVignette
	if vig == nil then
		return
	end
	vig.BackgroundTransparency = 0.72
	TweenService:Create(vig, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
end

function Effects.onFx(kind: string, payload: any)
	local data: { [string]: any } = if type(payload) == "table" then payload else {}
	local pos: Vector3? = if typeof(data.pos) == "Vector3" then data.pos else nil

	if kind == "Coins" then
		Effects.coinPop(tonumber(data.coins) or 0, tonumber(data.xp) or 0, data.reason)
	elseif kind == "Impulse" then
		local char = localPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and typeof(data.velocity) == "Vector3" then
			root.AssemblyLinearVelocity = data.velocity
		end
	elseif kind == "RadarPing" then
		local pings = data.pings
		if type(pings) == "table" then
			for _, p in pings do
				if typeof(p) == "Vector3" then
					radarBeacon(p)
				end
			end
		end
		Effects.pulseRadar()
	elseif kind == "Morph" and pos then
		burst(pos, Theme.Cyan, 18, 12, 0.9)
		ringPulse(pos, Theme.Cyan, 9, 0.45)
	elseif kind == "Hit" and pos then
		Effects.hitStop()
		if data.decoy then
			burst(pos, Theme.Accent, 24, 16, 1.1)
			floatingTag(pos + Vector3.new(0, 2, 0), "DECOY!", Theme.Accent)
		elseif data.shield then
			burst(pos, Theme.Cyan, 18, 12, 0.9)
			floatingTag(pos + Vector3.new(0, 2, 0), "SHIELD!", Theme.Cyan)
		else
			burst(pos, Theme.Red, 22, 16, 1.0)
		end
	elseif kind == "Swing" and pos then
		if data.miss then
			burst(pos, Color3.fromRGB(220, 220, 235), 6, 7, 0.45)
		end
	elseif kind == "Whiff" and pos then
		burst(pos, Color3.fromRGB(190, 190, 210), 10, 9, 0.6)
		floatingTag(pos + Vector3.new(0, 2, 0), "FAKE!", Theme.Muted)
		Effects.shake(0.25, 0.12)
	elseif kind == "Stun" and pos then
		burst(pos, Theme.Accent, 18, 11, 0.8)
		floatingTag(pos, "STUNNED!", Theme.Accent)
	elseif kind == "KeyWound" and pos then
		burst(pos, Theme.Accent, 28, 16, 1.1)
		ringPulse(pos, Theme.Accent, 22, 0.8)
		floatingTag(pos + Vector3.new(0, 2, 0), "-15s!", Theme.Accent)
	elseif kind == "Rescue" and pos then
		burst(pos, Theme.Green, 26, 16, 1.1)
		ringPulse(pos, Theme.Green, 20, 0.75)
		floatingTag(pos + Vector3.new(0, 5, 0), "RESCUED!", Theme.Green)
	elseif kind == "Dash" and pos then
		burst(pos, Color3.fromRGB(220, 225, 240), 16, 12, 1.1)
	elseif kind == "Spring" and pos then
		ringPulse(pos, Theme.Green, 11, 0.5)
	elseif kind == "Land" and pos then
		burst(pos, Theme.Green, 16, 13, 0.8)
		ringPulse(pos, Theme.Green, 12, 0.4)
		Effects.shake(0.35, 0.16)
	elseif kind == "Rattle" and pos then
		ringPulse(pos, Theme.Purple, (tonumber(data.radius) or 22) * 2, 0.7)
	elseif kind == "RattleObj" and pos then
		burst(pos, Theme.Purple, 14, 9, 0.7)
		ringPulse(pos, Theme.Purple, 10, 0.55)
		floatingTag(pos + Vector3.new(0, 1.5, 0), "!", Theme.Purple)
	elseif kind == "Shimmer" and pos then
		burst(pos, Color3.fromRGB(255, 245, 160), 14, 8, 0.65)
	elseif kind == "Taunt" and pos then
		burst(pos, Theme.Accent, 12, 10, 0.7)
		floatingTag(pos + Vector3.new(0, 1.5, 0), "♪ HEHE!", Theme.Accent)
	end
end

function Effects.mount(gui: ScreenGui)
	uiRoot = gui

	-- Edge vignette flash on Heartbeat Radar pulses
	local vig = Instance.new("Frame")
	vig.Name = "RadarVignette"
	vig.Size = UDim2.fromScale(1, 1)
	vig.BackgroundColor3 = Theme.Red
	vig.BackgroundTransparency = 1
	vig.BorderSizePixel = 0
	vig.ZIndex = 0
	vig.Parent = gui
	radarVignette = vig

	-- Announcement banner (upper center)
	local af = Instance.new("Frame")
	af.Name = "Announce"
	af.Size = UDim2.fromOffset(440, 46)
	af.AnchorPoint = Vector2.new(0.5, 0)
	af.Position = UDim2.new(0.5, 0, 0, 124)
	af.BackgroundColor3 = Theme.Bg
	af.BackgroundTransparency = 0.12
	af.Visible = false
	af.ZIndex = 8
	Theme.corner(af, 12)
	Theme.stroke(af, Theme.Accent, 1.5, 0.35)
	local al = Theme.label(af, "", 17, Theme.Accent, Theme.TitleFont, Enum.TextXAlignment.Center)
	al.Size = UDim2.new(1, -20, 1, 0)
	al.Position = UDim2.fromOffset(10, 0)
	al.ZIndex = 9
	af.Parent = gui
	announceFrame = af
	announceLabel = al

	-- Toast (lower center)
	local tf = Instance.new("Frame")
	tf.Name = "Toast"
	tf.Size = UDim2.fromOffset(360, 40)
	tf.AnchorPoint = Vector2.new(0.5, 1)
	tf.Position = UDim2.new(0.5, 0, 1, -22)
	tf.BackgroundColor3 = Theme.Bg
	tf.BackgroundTransparency = 0.15
	tf.Visible = false
	tf.ZIndex = 8
	Theme.corner(tf, 10)
	Theme.stroke(tf, Theme.Stroke, 1.5, 0.3)
	local tl = Theme.label(tf, "", 15, Theme.Text, Theme.BoldFont, Enum.TextXAlignment.Center)
	tl.Size = UDim2.new(1, -16, 1, 0)
	tl.Position = UDim2.fromOffset(8, 0)
	tl.ZIndex = 9
	tf.Parent = gui
	toastFrame = tf
	toastLabel = tl

	-- Compact coin/XP pop stack
	local cp = Instance.new("Frame")
	cp.Name = "CoinPops"
	cp.Size = UDim2.fromOffset(320, 72)
	cp.AnchorPoint = Vector2.new(0.5, 0)
	cp.Position = UDim2.new(0.5, 0, 0, 176)
	cp.BackgroundTransparency = 1
	cp.ZIndex = 7
	local cpl = Instance.new("UIListLayout")
	cpl.SortOrder = Enum.SortOrder.LayoutOrder
	cpl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cpl.Padding = UDim.new(0, 2)
	cpl.Parent = cp
	cp.Parent = gui
	coinPopContainer = cp

	-- Feed (left side under top bar)
	local feed = Instance.new("Frame")
	feed.Name = "Feed"
	feed.Size = UDim2.fromOffset(250, 150)
	feed.Position = UDim2.fromOffset(12, 124)
	feed.BackgroundTransparency = 1
	feed.ZIndex = 5
	local fl = Instance.new("UIListLayout")
	fl.SortOrder = Enum.SortOrder.LayoutOrder
	fl.Padding = UDim.new(0, 4)
	fl.Parent = feed
	feed.Parent = gui
	feedContainer = feed

	-- Camera shake hook
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now < shakeUntil and shakeMag > 0 then
			local cam = Workspace.CurrentCamera
			if cam then
				local rx = (math.random() - 0.5) * 2 * shakeMag
				local ry = (math.random() - 0.5) * 2 * shakeMag
				cam.CFrame = cam.CFrame * CFrame.new(rx, ry, 0)
			end
		else
			shakeMag = 0
		end
	end)
end

local _ = uiRoot

return Effects
