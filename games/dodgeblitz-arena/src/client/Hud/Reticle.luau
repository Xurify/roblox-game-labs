--!strict
-- Centre: a small crosshair that grows a ring of slanted ticks while you charge,
-- and the closing ring that says when to catch.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any
local Controls = require(Client:WaitForChild("Controls", 10) :: ModuleScript) :: any
local Fx = require(Client:WaitForChild("Fx", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Reticle = {}

local TICKS = 16
local root: Frame
local ticks: { Frame } = {}
local tickStrokes: { UIStroke } = {}
local arms: { Frame } = {}
local lit = 0
local ring: ImageLabel -- closing ring
local goal: ImageLabel -- where it must land
local ringRoot: Frame
local prompt: Frame
local promptText: TextLabel
local lobLabel: TextLabel
local catches = 0
local lock: Frame -- brackets round the rival you are locked on
local lockFills: { Frame } = {}
local lockInks: { Frame } = {}
local lockName: TextLabel
local pips: { Frame } = {}
local lockPos, lockSize = Vector2.zero, 90
local lockId = ""
local lastLockColor: Color3? = nil
local lastLockHolding: boolean? = nil
local lastLockName = ""
local lastLockHp = -1
local lastLockTeam = ""

local CORNERS = { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }

local function buildLock(layer: ScreenGui)
	lock = Theme.make("Frame", {
		Name = "Lock",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(90, 90),
		Visible = false,
		Parent = layer,
	})
	Theme.make("UIScale", { Parent = lock })
	for _, c in CORNERS do
		local x, y = c[1], c[2]
		local arm = Theme.make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(x, y),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(26, 26),
			Parent = lock,
		})
		for pass = 1, 2 do
			local w = if pass == 1 then 11 else 6
			local pad = if pass == 1 then 0 else 2.5
			for turn = 0, 1 do
				local bar = Theme.make("Frame", {
					Name = if pass == 1 then "Ink" else "Fill",
					AnchorPoint = Vector2.new(x, y),
					Position = UDim2.new(x, if x == 0 then pad else -pad, y, if y == 0 then pad else -pad),
					Size = if turn == 0 then UDim2.fromOffset(26 - pad * 2, w) else UDim2.fromOffset(w, 26 - pad * 2),
					BackgroundColor3 = if pass == 1 then Theme.ink else Theme.gold,
					BorderSizePixel = 0,
					ZIndex = pass,
					Parent = arm,
				})
				if pass == 1 then
					table.insert(lockInks, bar)
				else
					table.insert(lockFills, bar)
				end
			end
		end
	end
	local plate = Theme.make("Frame", {
		Name = "Who",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -6),
		Size = UDim2.fromOffset(200, 42),
		Parent = lock,
	})
	lockName = Theme.text(plate, "big", "", 22, Theme.paper, { Size = UDim2.new(1, 0, 0, 26) })
	Theme.stroke(lockName, Theme.ink, 3, true)
	for i = 1, 3 do
		local pip = Theme.make("Frame", {
			Size = UDim2.fromOffset(22, 9),
			Position = UDim2.new(0.5, (i - 2) * 27, 0, 34),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BorderSizePixel = 0,
			Rotation = -12,
			Parent = plate,
		})
		Theme.stroke(pip, Theme.ink, 2.5, false)
		pips[i] = pip
	end
end

local function stepLock(live: boolean, holding: boolean, hot: boolean)
	local cam = workspace.CurrentCamera
	local model = Fx.targetModel :: Model?
	local at = if model and Fx.targetId then Athlete.chestOf(Fx.targetId) else nil
	if not live or not cam or not model or not at then
		if lock.Visible then
			lock.Visible = false
		end
		lockId = ""
		return
	end
	local p, on = cam:WorldToViewportPoint(at.Position - Vector3.new(0, 0.3, 0))
	if lock.Visible ~= on then
		lock.Visible = on
	end
	if not on then
		return
	end
	local want =
		math.clamp(6.6 / math.max(p.Z, 1) / math.tan(math.rad(cam.FieldOfView / 2)) * cam.ViewportSize.Y / 2, 58, 260)
	want *= if Controls.charging then 1.18 - Controls.charge * 0.18 elseif holding then 1.18 else 1.06
	local pos = Vector2.new(p.X, p.Y)
	if lockId ~= Fx.targetId then
		lockId = Fx.targetId
		lockSize = want * 1.7
		lockPos = pos
	end
	lockPos = lockPos:Lerp(pos, 0.6)
	lockSize += (want - lockSize) * 0.28
	lock.Position = UDim2.fromOffset(lockPos.X, lockPos.Y)
	lock.Size = UDim2.fromOffset(lockSize * 0.8, lockSize)
	local full = Controls.charging and Controls.charge >= 1
	local color = if hot or full then Theme.coral elseif holding then Theme.gold else Theme.paper
	if color ~= lastLockColor or holding ~= lastLockHolding then
		lastLockColor = color
		lastLockHolding = holding
		local trans = if holding then 0 else 0.45
		for _, f in lockFills do
			f.BackgroundColor3 = color
			f.BackgroundTransparency = trans
		end
		for _, f in lockInks do
			f.BackgroundTransparency = trans
		end
	end
	-- the rival you called out already wears their name under a crown
	local wantName = if Fx.targetId == Athlete.rival
		then ""
		else tostring(model:GetAttribute("DisplayName") or ""):upper()
	if wantName ~= lastLockName then
		lastLockName = wantName
		lockName.Text = wantName
	end
	local hp = (model:GetAttribute("Hp") or 0) :: number
	local team = tostring(model:GetAttribute("Team") or "")
	if hp ~= lastLockHp or team ~= lastLockTeam then
		lastLockHp = hp
		lastLockTeam = team
		local tc = Theme.team(team)
		for i, pip in pips do
			pip.BackgroundColor3 = if i <= hp then tc else Theme.inkSoft
		end
	end
end

local grab: Frame -- gold brackets round the ball worth running for
local grabTag: ImageLabel
local grabBall: BasePart? = nil
local grabSize = 120

local function buildGrab(layer: ScreenGui)
	grab = Theme.make("Frame", {
		Name = "Grab",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false,
		Parent = layer,
	})
	for _, c in CORNERS do
		local x, y = c[1], c[2]
		for pass = 1, 2 do
			local w = if pass == 1 then 12 else 6
			local pad = if pass == 1 then 0 else 3
			for turn = 0, 1 do
				Theme.make("Frame", {
					AnchorPoint = Vector2.new(x, y),
					Position = UDim2.new(x, if x == 0 then pad else -pad, y, if y == 0 then pad else -pad),
					Size = if turn == 0 then UDim2.fromOffset(24 - pad * 2, w) else UDim2.fromOffset(w, 24 - pad * 2),
					BackgroundColor3 = if pass == 1 then Theme.ink else Theme.gold,
					BorderSizePixel = 0,
					ZIndex = pass,
					Parent = grab,
				})
			end
		end
	end
	grabTag = Theme.panel(grab, Theme.slant(Theme.gold, Theme.ink), UDim2.fromOffset(104, 44), UDim2.new(0.5, 0, 0, -8))
	grabTag.AnchorPoint = Vector2.new(0.5, 1)
	Theme.text(grabTag, "big", "GRAB", 24, Theme.ink, { Size = UDim2.new(1, 0, 1, -4) })
end

-- The nearest ball lying loose on your own half; the far half only counts when it is right at the line.
local function nearestBall(from: Vector3): BasePart?
	local best: BasePart? = nil
	local bestCost = math.huge
	for _, b in CollectionService:GetTagged("Ball") do
		if b:IsA("BasePart") and b:GetAttribute("State") == "loose" then
			local d = b.Position - from
			local cost = d.Magnitude
			local over = b.Position.X * (if from.X < 0 then 1 else -1)
			if math.abs(b.Position.X) < 60 and over > 0 then
				cost += over * 3
			end
			if b == grabBall then
				cost -= 5
			end
			if cost < bestCost and math.abs(d.Y) < 12 then
				best, bestCost = b, cost
			end
		end
	end
	return if bestCost < 90 then best else nil
end

local nextBallScan = 0
local BALL_SCAN_INTERVAL = 1 / 15

local function stepGrab(live: boolean, holding: boolean, ko: boolean)
	local cam = workspace.CurrentCamera
	local chest = if live and not holding and not ko then Athlete.chestOf(Fx.me) else nil
	local ball: BasePart? = nil
	if chest then
		local clock = os.clock()
		local stillLoose = grabBall ~= nil and grabBall.Parent ~= nil and grabBall:GetAttribute("State") == "loose"
		if not stillLoose or clock >= nextBallScan then
			nextBallScan = clock + BALL_SCAN_INTERVAL
			ball = nearestBall(chest.Position)
		else
			ball = grabBall
		end
	else
		nextBallScan = 0
	end
	if ball ~= grabBall then
		grabBall = ball
		grabSize = 220
	end

	-- a ball on its way to you matters more than one on the floor
	local wantVisible = ball ~= nil and cam ~= nil and Fx.incomingId == nil
	if grab.Visible ~= wantVisible then
		grab.Visible = wantVisible
	end
	if not ball or not cam or not wantVisible then
		return
	end
	local view = cam.ViewportSize
	local p = cam:WorldToViewportPoint(ball.Position)
	local behind = p.Z < 0
	local m = view.Y * 0.13
	local x: number = math.clamp(if behind then view.X - p.X else p.X, m, view.X - m)
	local y: number = math.clamp(if behind then view.Y else p.Y, m * 1.4, view.Y - m)
	local want =
		math.clamp(3.6 / math.max(p.Z, 1) / math.tan(math.rad(cam.FieldOfView / 2)) * view.Y / 2, 54, view.Y * 0.2)
	grabSize += (want - grabSize) * 0.2
	local beat = 1 + math.abs(math.sin(os.clock() * 4.4)) * 0.1
	grab.Position = UDim2.fromOffset(x, y)
	grab.Size = UDim2.fromOffset(grabSize * beat, grabSize * beat)
	grabTag.Position = UDim2.new(0.5, 0, 0, -6 - (beat - 1) * 90)
end

-- The brackets snap when your ball lands.
function Reticle.hit()
	local s = lock:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = 1.5
		Motion.spring(s, { Scale = 1 }, 5, 0.4)
	end
end

function Reticle.init(layer: ScreenGui)
	root = Theme.make("Frame", {
		Name = "Reticle",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(120, 120),
		Visible = false,
		Parent = layer,
	})
	Theme.make("UIScale", { Parent = root })
	for i = 1, TICKS do
		-- an open ring: the gap sits at the bottom
		local a = math.rad(-90 + (i - (TICKS + 1) / 2) * (300 / TICKS))
		local r = 46
		local t = Theme.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(60 + math.cos(a) * r, 60 + math.sin(a) * r),
			Size = UDim2.fromOffset(14, 7),
			Rotation = math.deg(a) + 20,
			BackgroundColor3 = Theme.paper,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = root,
		})
		Theme.make("UICorner", { CornerRadius = UDim.new(0, 2), Parent = t })
		local s = Theme.stroke(t, Theme.ink, 2)
		s.Transparency = 1
		ticks[i] = t
		tickStrokes[i] = s
	end
	for i = 0, 3 do
		local a = math.rad(i * 90)
		local arm = Theme.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(60 + math.cos(a) * 13, 60 + math.sin(a) * 13),
			Size = UDim2.fromOffset(10, 4),
			Rotation = i * 90,
			BackgroundColor3 = Theme.paper,
			BorderSizePixel = 0,
			Parent = root,
		})
		Theme.stroke(arm, Theme.ink, 1.5)
		arms[i + 1] = arm
	end
	lobLabel = Theme.text(root, "marker", "lob", 22, Theme.gold, {
		Size = UDim2.fromOffset(80, 26),
		Position = UDim2.fromOffset(20, 96),
		Visible = false,
	})
	Theme.stroke(lobLabel, Theme.ink, 3, true)

	buildLock(layer)
	buildGrab(layer)
	ringRoot = Theme.make("Frame", {
		Name = "Incoming",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		Visible = false,
		Parent = layer,
	})
	goal = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(120, 120),
		ImageColor3 = Theme.paper,
		Parent = ringRoot,
	})
	Images.apply(goal, "ring")
	ring = goal:Clone()
	ring.ImageColor3 = Theme.gold
	ring.Parent = ringRoot
	Images.apply(ring, "ring")
	prompt = Theme.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 74),
		Size = UDim2.fromOffset(220, 48),
		Parent = ringRoot,
	})
	local cap = Theme.keycap(prompt, "RMB", 44)
	cap.Position = UDim2.fromOffset(20, 0)
	promptText = Theme.text(prompt, "big", "CATCH", 36, Theme.paper, {
		Position = UDim2.fromOffset(74, 0),
		Size = UDim2.fromOffset(150, 46),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Theme.stroke(promptText, Theme.ink, 3, true)
end

function Reticle.caught()
	catches += 1
end

local lastTickCharging: boolean? = nil
local lastTickN = -1
local lastTickHot: boolean? = nil
local lastTickFull: boolean? = nil
local lastArmSpread = -1
local lastArmColor: Color3? = nil
local lastArmHolding: boolean? = nil
local lastLob: boolean? = nil
local lastPromptVis: boolean? = nil
local lastPromptUrgent: boolean? = nil

function Reticle.step()
	local c = Players.LocalPlayer.Character
	local live: boolean = Controls.live() == true
	local holding = c ~= nil and (c:GetAttribute("Holding") or "") ~= ""
	if root.Visible ~= live then
		root.Visible = live
	end
	stepLock(live, holding, c ~= nil and c:GetAttribute("Heated") == true)
	stepGrab(live, holding, c ~= nil and c:GetAttribute("KO") == true)
	if grab.Visible and lock.Visible then
		-- never two sets of brackets on one spot: the ball you can take wins
		local gap = grab.AbsolutePosition + grab.AbsoluteSize / 2 - lock.AbsolutePosition - lock.AbsoluteSize / 2
		local reach = (grab.AbsoluteSize + lock.AbsoluteSize) / 2
		if math.abs(gap.X) < reach.X and math.abs(gap.Y) < reach.Y then
			lock.Visible = false
		end
	end
	if live then
		local k = Controls.charge
		local hot = c ~= nil and c:GetAttribute("Heated") == true
		local charging = Controls.charging
		local n = if charging then math.max(1, math.floor(k * TICKS + 0.001)) else 0
		local full = k >= 1
		if charging ~= lastTickCharging or n ~= lastTickN or hot ~= lastTickHot or full ~= lastTickFull then
			lastTickCharging = charging
			lastTickN = n
			lastTickHot = hot
			lastTickFull = full
			for i, t in ticks do
				local on = i <= n
				t.BackgroundTransparency = if on then 0 elseif charging then 0.6 else 1
				tickStrokes[i].Transparency = if on then 0 else 1
				t.BackgroundColor3 = if not on
					then Theme.paper
					elseif full or hot then Theme.coral
					else Theme.paper:Lerp(Theme.gold, i / TICKS)
				t.Size = UDim2.fromOffset(if on then 18 else 12, 7)
			end
		end
		if n ~= lit then
			if n == TICKS then
				Motion.pop(root, 1.6)
			end
			lit = n
		end
		local spread = if charging then 13 - k * 5 elseif holding then 13 else 10
		local armColor = if hot then Theme.gold elseif Fx.targetId then Theme.paper else Theme.paperDark
		if math.abs(spread - lastArmSpread) > 0.05 or armColor ~= lastArmColor or holding ~= lastArmHolding then
			lastArmSpread = spread
			lastArmColor = armColor
			lastArmHolding = holding
			local trans = if holding then 0 else 0.35
			for i, arm in arms do
				local a = math.rad((i - 1) * 90)
				arm.Position = UDim2.fromOffset(60 + math.cos(a) * spread, 60 + math.sin(a) * spread)
				arm.BackgroundColor3 = armColor
				arm.BackgroundTransparency = trans
			end
		end
		if Controls.lob ~= lastLob then
			lastLob = Controls.lob
			lobLabel.Visible = Controls.lob
		end
	end

	-- the closing ring sits on your own athlete, where your eyes already are
	local now = workspace:GetServerTimeNow()
	local left = Fx.incomingAt - now
	local threat = live and Fx.incomingId ~= nil and left > -0.12
	local cam = workspace.CurrentCamera
	local chest = if threat then Athlete.chestOf(Fx.me) else nil
	if threat and chest and cam then
		local p, on = cam:WorldToViewportPoint(chest.Position)
		if ringRoot.Visible ~= on then
			ringRoot.Visible = on
		end
		if on then
			ringRoot.Position = UDim2.fromOffset(p.X, p.Y)
			local h = cam.ViewportSize.Y / 900
			local base = 118 * h
			goal.Size = UDim2.fromOffset(base, base)
			local s = base + math.max(left, 0) * 560 * h
			ring.Size = UDim2.fromOffset(s, s)
			local sweet = math.abs(left) < 0.09
			ring.ImageColor3 = if sweet then Theme.gold else Theme.paper:Lerp(Theme.coral, math.clamp(left * 1.6, 0, 1))
			ring.ImageTransparency = math.clamp((left - 0.5) * 0.9, 0, 0.75)
			goal.ImageColor3 = if left < 0.28 then Theme.gold else Theme.paper
			local wantPrompt = catches < 4 and not UserInputService.TouchEnabled
			if wantPrompt ~= lastPromptVis then
				lastPromptVis = wantPrompt
				prompt.Visible = wantPrompt
			end
			if wantPrompt then
				local urgent = left < 0.2
				if urgent ~= lastPromptUrgent then
					lastPromptUrgent = urgent
					promptText.Text = if urgent then "NOW!" else "CATCH"
					promptText.TextColor3 = if urgent then Theme.gold else Theme.paper
				end
			end
		end
	elseif ringRoot.Visible then
		ringRoot.Visible = false
	end
	Reticle.threat = threat
	Reticle.left = left
end
Reticle.threat = false
Reticle.left = 0

return Reticle
