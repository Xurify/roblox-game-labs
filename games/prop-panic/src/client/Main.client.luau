--!strict
-- Client entry point: mobile-first HUD, one-tap "Become Prop" with target
-- highlight, camera lock, thumb-sized controls (mouse/touch/keyboard/gamepad),
-- channel progress bar, results card and effects. Server remains authoritative.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10)) :: any
local Net = require(Shared:WaitForChild("Net", 10))

local Theme = require(script.Parent.Theme)
local Effects = require(script.Parent.Effects)
local Panels = require(script.Parent.Panels)
local TesterUI = require(script.Parent.TesterUI)

local House = require(script.Parent.House)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui", 10) :: PlayerGui

-- Hide the default PlayerList so it never covers the wallet card or HUB/TEST buttons.
task.spawn(function()
	for _ = 1, 5 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		if ok then
			break
		end
		task.wait(0.25)
	end
end)

-- Root ScreenGui
local gui = Instance.new("ScreenGui")
gui.Name = "PropPanicGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

House.start()
Effects.mount(gui)
Panels.mount(gui)
TesterUI.mount(gui)

-- State --------------------------------------------------------------------

local myRole = "none"
local myState = "free"
local myHearts = Config.Round.PropHearts
local myLocked = false
local myKind = ""
local myClass = "Decoy"
local myHunterType = "Collector"
local myLastAbility = -999
local myInfo: Configuration? = nil
local hasDisguisedOnce = false

local channelActive = false
local channelKind = ""
local channelEndsAt = 0
local channelDuration = 5

local latestProfileState: any = nil
local targetedProp: Model? = nil
local targetHighlight = Instance.new("Highlight")
targetHighlight.Name = "TargetOutline"
targetHighlight.FillColor = Theme.Cyan
targetHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
targetHighlight.FillTransparency = 0.72
targetHighlight.OutlineTransparency = 0.1
targetHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
targetHighlight.Enabled = false
targetHighlight.Parent = gui

-- Helpers ------------------------------------------------------------------

local function findMyInfo(): Configuration?
	if myInfo and myInfo.Parent then
		return myInfo
	end
	local name = "P" .. localPlayer.UserId
	local found = Net.ActorInfo:FindFirstChild(name)
	if found and found:IsA("Configuration") then
		myInfo = found
		return found
	end
	return nil
end

local function classCooldown(): number
	if myRole == "hunter" then
		return if myHunterType == "Warden" then Config.Hunter.NetCooldown else Config.Round.RattleCooldown
	end
	for _, c in Config.Classes do
		if c.id == myClass then
			return c.cooldown
		end
	end
	return 20
end

local function sendIntent(action: string, payload: any?)
	Net.Intent:FireServer(action, payload)
end

-- Top Bar ------------------------------------------------------------------

local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, -24, 0, 56)
topBar.Position = UDim2.fromOffset(12, 60)
topBar.BackgroundTransparency = 1
topBar.ZIndex = 6
topBar.Parent = gui

-- Left cluster: Phase + Clock + Keys + Alive
local statusPill = Instance.new("Frame")
statusPill.Size = UDim2.new(0, 290, 1, 0)
statusPill.BackgroundColor3 = Theme.Bg
statusPill.BackgroundTransparency = 0.18
statusPill.BorderSizePixel = 0
Theme.corner(statusPill, 14)
Theme.stroke(statusPill, Theme.Stroke, 1.5, 0.35)
statusPill.Parent = topBar

local phaseLabel = Theme.label(statusPill, "LOBBY", 13, Theme.Accent, Theme.TitleFont, Enum.TextXAlignment.Left)
phaseLabel.Size = UDim2.fromOffset(86, 20)
phaseLabel.Position = UDim2.fromOffset(12, 6)

local clockLabel = Theme.label(statusPill, "0:10", 22, Theme.Text, Theme.TitleFont, Enum.TextXAlignment.Left)
clockLabel.Size = UDim2.fromOffset(86, 28)
clockLabel.Position = UDim2.fromOffset(12, 24)

local statsLabel = Theme.label(statusPill, "Keys 0/5\nProps 4/4", 12, Theme.Muted, Theme.BoldFont)
statsLabel.Size = UDim2.fromOffset(120, 42)
statsLabel.Position = UDim2.fromOffset(102, 7)

local eventBadge = Theme.label(statusPill, "", 11, Theme.Accent, Theme.TitleFont, Enum.TextXAlignment.Right)
eventBadge.Size = UDim2.fromOffset(82, 40)
eventBadge.AnchorPoint = Vector2.new(1, 0.5)
eventBadge.Position = UDim2.new(1, -10, 0.5, 0)

-- Right cluster: Coins/Lv + Menu + Studio Test
local rightBar = Instance.new("Frame")
rightBar.Size = UDim2.new(0, 320, 1, 0)
rightBar.AnchorPoint = Vector2.new(1, 0)
rightBar.Position = UDim2.fromScale(1, 0)
rightBar.BackgroundTransparency = 1
rightBar.Parent = topBar

local rl = Instance.new("UIListLayout")
rl.FillDirection = Enum.FillDirection.Horizontal
rl.HorizontalAlignment = Enum.HorizontalAlignment.Right
rl.VerticalAlignment = Enum.VerticalAlignment.Center
rl.Padding = UDim.new(0, 8)
rl.Parent = rightBar

local walletPill = Instance.new("Frame")
walletPill.Size = UDim2.fromOffset(146, 56)
walletPill.BackgroundColor3 = Theme.Bg
walletPill.BackgroundTransparency = 0.18
walletPill.BorderSizePixel = 0
walletPill.LayoutOrder = 1
Theme.corner(walletPill, 14)
Theme.stroke(walletPill, Theme.Stroke, 1.5, 0.35)
walletPill.Parent = rightBar

local coinsLabel = Theme.label(walletPill, "0 c", 16, Theme.Accent, Theme.TitleFont, Enum.TextXAlignment.Center)
coinsLabel.Size = UDim2.new(1, -10, 0, 22)
coinsLabel.Position = UDim2.fromOffset(5, 5)

local levelLabel = Theme.label(walletPill, "Lv 1", 12, Theme.Cyan, Theme.BoldFont, Enum.TextXAlignment.Center)
levelLabel.Size = UDim2.new(1, -10, 0, 16)
levelLabel.Position = UDim2.fromOffset(5, 27)

local xpBg = Instance.new("Frame")
xpBg.Size = UDim2.new(1, -20, 0, 6)
xpBg.Position = UDim2.fromOffset(10, 44)
xpBg.BackgroundColor3 = Theme.Card
xpBg.BorderSizePixel = 0
Theme.corner(xpBg, 3)
xpBg.Parent = walletPill

local xpFill = Instance.new("Frame")
xpFill.Size = UDim2.fromScale(0, 1)
xpFill.BackgroundColor3 = Theme.Cyan
xpFill.BorderSizePixel = 0
Theme.corner(xpFill, 3)
xpFill.Parent = xpBg

local menuBtn = Theme.button(rightBar, "HUB", Theme.Accent, Theme.DarkInk, UDim2.fromOffset(64, 56), 14)
menuBtn.LayoutOrder = 2
menuBtn.TextSize = 14
menuBtn.Activated:Connect(function()
	Panels.toggle(nil)
end)

local testBtn: TextButton? = nil
if RunService:IsStudio() then
	local tb = Theme.button(rightBar, "TEST", Theme.Cyan, Theme.DarkInk, UDim2.fromOffset(64, 56), 14)
	tb.LayoutOrder = 3
	tb.TextSize = 14
	tb.Activated:Connect(function()
		TesterUI.toggle()
	end)
	testBtn = tb
end
local _ = testBtn

-- Hearts + Form chip (bottom-left) ---------------------------------------

local infoChip = Instance.new("Frame")
infoChip.Name = "InfoChip"
infoChip.Size = UDim2.fromOffset(196, 54)
infoChip.AnchorPoint = Vector2.new(0, 1)
infoChip.Position = UDim2.new(0, 14, 1, -18)
infoChip.BackgroundColor3 = Theme.Bg
infoChip.BackgroundTransparency = 0.2
infoChip.BorderSizePixel = 0
Theme.corner(infoChip, 14)
Theme.stroke(infoChip, Theme.Stroke, 1.5, 0.35)
infoChip.Parent = gui

local roleChipLabel = Theme.label(infoChip, "HUB · Free Roam", 14, Theme.Text, Theme.TitleFont)
roleChipLabel.Size = UDim2.new(1, -18, 0, 22)
roleChipLabel.Position = UDim2.fromOffset(10, 6)

local heartsLabel = Theme.label(infoChip, "Tap an object to morph", 12, Theme.Cyan, Theme.BoldFont)
heartsLabel.Size = UDim2.new(1, -18, 0, 20)
heartsLabel.Position = UDim2.fromOffset(10, 28)

-- First-minute H1 hint (disappears once you disguise!) ---------------------

local hintPill = Instance.new("Frame")
hintPill.Name = "FirstActionHint"
hintPill.Size = UDim2.fromOffset(300, 38)
hintPill.AnchorPoint = Vector2.new(0.5, 1)
hintPill.Position = UDim2.new(0.5, 0, 1, -96)
hintPill.BackgroundColor3 = Theme.Bg
hintPill.BackgroundTransparency = 0.14
Theme.corner(hintPill, 12)
Theme.stroke(hintPill, Theme.Cyan, 2, 0.2)
hintPill.Parent = gui

local hintText = Theme.label(
	hintPill,
	"Aim at a prop → tap BECOME PROP",
	14,
	Theme.Cyan,
	Theme.TitleFont,
	Enum.TextXAlignment.Center
)
hintText.Size = UDim2.fromScale(1, 1)

-- Channel progress bar (center) -------------------------------------------

local chanFrame = Instance.new("Frame")
chanFrame.Name = "ChannelBar"
chanFrame.Size = UDim2.fromOffset(260, 46)
chanFrame.AnchorPoint = Vector2.new(0.5, 1)
chanFrame.Position = UDim2.new(0.5, 0, 1, -144)
chanFrame.BackgroundColor3 = Theme.Bg
chanFrame.BackgroundTransparency = 0.15
chanFrame.Visible = false
Theme.corner(chanFrame, 12)
Theme.stroke(chanFrame, Theme.Accent, 2, 0.25)
chanFrame.Parent = gui

local chanLabel =
	Theme.label(chanFrame, "Winding Key...", 14, Theme.Accent, Theme.TitleFont, Enum.TextXAlignment.Center)
chanLabel.Size = UDim2.new(1, -12, 0, 22)
chanLabel.Position = UDim2.fromOffset(6, 2)

local chanBg = Instance.new("Frame")
chanBg.Size = UDim2.new(1, -24, 0, 12)
chanBg.Position = UDim2.fromOffset(12, 26)
chanBg.BackgroundColor3 = Theme.Card
chanBg.BorderSizePixel = 0
Theme.corner(chanBg, 6)
chanBg.Parent = chanFrame

local chanFill = Instance.new("Frame")
chanFill.Size = UDim2.fromScale(0, 1)
chanFill.BackgroundColor3 = Theme.Accent
chanFill.BorderSizePixel = 0
Theme.corner(chanFill, 6)
chanFill.Parent = chanBg

-- Results card -------------------------------------------------------------

local resultsFrame = Instance.new("Frame")
resultsFrame.Name = "Results"
resultsFrame.Size = UDim2.fromOffset(360, 240)
resultsFrame.AnchorPoint = Vector2.new(0.5, 0.5)
resultsFrame.Position = UDim2.fromScale(0.5, 0.5)
resultsFrame.BackgroundColor3 = Theme.Panel
resultsFrame.Visible = false
resultsFrame.ZIndex = 18
Theme.corner(resultsFrame, 18)
Theme.stroke(resultsFrame, Theme.Accent, 2.5, 0.2)
Theme.pad(resultsFrame, 16)
resultsFrame.Parent = gui

local resTitle = Theme.label(resultsFrame, "PROPS WIN!", 28, Theme.Accent, Theme.TitleFont, Enum.TextXAlignment.Center)
resTitle.Size = UDim2.new(1, 0, 0, 38)
resTitle.ZIndex = 19

local resSub = Theme.label(resultsFrame, "", 16, Theme.Text, Theme.BoldFont, Enum.TextXAlignment.Center)
resSub.Size = UDim2.new(1, 0, 0, 30)
resSub.Position = UDim2.fromOffset(0, 42)
resSub.ZIndex = 19

local resBody = Theme.label(resultsFrame, "", 13, Theme.Muted, Theme.BodyFont, Enum.TextXAlignment.Center)
resBody.Size = UDim2.new(1, 0, 0, 100)
resBody.Position = UDim2.fromOffset(0, 76)
resBody.ZIndex = 19

local resClose = Theme.button(resultsFrame, "OK", Theme.Green, Theme.DarkInk, UDim2.fromOffset(120, 42), 10)
resClose.AnchorPoint = Vector2.new(0.5, 1)
resClose.Position = UDim2.fromScale(0.5, 1)
resClose.ZIndex = 19
resClose.Activated:Connect(function()
	resultsFrame.Visible = false
end)

-- Action buttons (thumb-sized, bottom-right, >= 64x64 px) -----------------

local actionCluster = Instance.new("Frame")
actionCluster.Name = "Actions"
actionCluster.Size = UDim2.fromOffset(230, 152)
actionCluster.AnchorPoint = Vector2.new(1, 1)
actionCluster.Position = UDim2.new(1, -14, 1, -14)
actionCluster.BackgroundTransparency = 1
actionCluster.ZIndex = 7
actionCluster.Parent = gui

local function thumbBtn(text: string, bg: Color3, pos: UDim2, size: UDim2, darkInk: boolean): TextButton
	local b = Theme.button(actionCluster, text, bg, if darkInk then Theme.DarkInk else Theme.Text, size, 16)
	b.Position = pos
	b.TextSize = 13
	b.TextWrapped = true
	b.ZIndex = 8
	return b
end

-- Prop/Lobby buttons
local propBtn = thumbBtn("PROP\n[E]", Theme.Cyan, UDim2.fromOffset(148, 76), UDim2.fromOffset(80, 74), true)
local lockBtn = thumbBtn("LOCK\n[Q]", Theme.Card, UDim2.fromOffset(72, 76), UDim2.fromOffset(68, 74), false)
local skillBtn = thumbBtn("SKILL\n[F]", Theme.Purple, UDim2.fromOffset(148, 0), UDim2.fromOffset(80, 68), false)
local interactBtn = thumbBtn("KEY\n[R]", Theme.Accent, UDim2.fromOffset(72, 0), UDim2.fromOffset(68, 68), true)
local tauntBtn = thumbBtn("TAUNT\n[T]", Theme.Card, UDim2.fromOffset(0, 76), UDim2.fromOffset(64, 74), false)

-- Hunter buttons
local tagBtn = thumbBtn("TAG!\n[F / Click]", Theme.Red, UDim2.fromOffset(118, 58), UDim2.fromOffset(110, 92), false)
local hSkillBtn = thumbBtn("RATTLE\n[Q]", Theme.Purple, UDim2.fromOffset(14, 76), UDim2.fromOffset(96, 74), false)
tagBtn.Visible = false
hSkillBtn.Visible = false

-- Disguise targeting -------------------------------------------------------

local function findDisguisableModel(inst: Instance?): Model?
	local cur: Instance? = inst
	while cur and cur ~= Workspace do
		if cur:IsA("Model") and cur:GetAttribute("Disguisable") then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

local function updateTarget()
	if myRole == "hunter" or myState ~= "free" then
		targetedProp = nil
		targetHighlight.Enabled = false
		return
	end
	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		targetedProp = nil
		targetHighlight.Enabled = false
		return
	end
	local range = Config.Prop.DisguiseRange
	local pos = root.Position
	local cam = Workspace.CurrentCamera
	local best: Model? = nil

	-- Prefer object under camera center ray
	if cam then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char :: Instance }
		local hit = Workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 65, params)
		if hit then
			local m = findDisguisableModel(hit.Instance)
			if m and (m:GetPivot().Position - pos).Magnitude <= range then
				best = m
			end
		end
	end

	-- Fallback: nearest disguisable object inside range
	if best == nil then
		local world = Workspace:FindFirstChild("PropPanicWorld")
		if world then
			local bestD = range
			for _, desc in world:GetDescendants() do
				if desc:IsA("Model") and desc:GetAttribute("Disguisable") then
					local d = (desc:GetPivot().Position - pos).Magnitude
					if d < bestD then
						bestD = d
						best = desc
					end
				end
			end
		end
	end

	targetedProp = best
	if best then
		targetHighlight.Adornee = best
		targetHighlight.Enabled = true
	else
		targetHighlight.Adornee = nil
		targetHighlight.Enabled = false
	end
end

local function doBecomeProp(explicitTarget: Instance?)
	local tgt = explicitTarget or targetedProp
	if tgt == nil then
		Effects.toast("Move closer to a prop object!", Theme.Muted)
		return
	end
	hasDisguisedOnce = true
	sendIntent("disguise", { target = tgt })
end

-- Button actions -----------------------------------------------------------

propBtn.Activated:Connect(function()
	doBecomeProp(nil)
end)
lockBtn.Activated:Connect(function()
	sendIntent("lock", { on = not myLocked })
end)
skillBtn.Activated:Connect(function()
	sendIntent("ability", {})
end)
interactBtn.Activated:Connect(function()
	if myState == "boxed" then
		sendIntent("rattle", {})
	else
		sendIntent("interact", {})
	end
end)
tauntBtn.Activated:Connect(function()
	sendIntent("taunt", {})
end)
tagBtn.Activated:Connect(function()
	sendIntent("tag", {})
end)
hSkillBtn.Activated:Connect(function()
	sendIntent("ability", {})
end)

-- Input bindings (keyboard, mouse tap/click, gamepad) ---------------------

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	local kc = input.KeyCode
	if kc == Enum.KeyCode.F2 and RunService:IsStudio() then
		TesterUI.toggle()
	elseif kc == Enum.KeyCode.B then
		Panels.toggle(nil)
	elseif myRole == "hunter" then
		if
			kc == Enum.KeyCode.F
			or kc == Enum.KeyCode.E
			or kc == Enum.KeyCode.ButtonX
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			sendIntent("tag", {})
		elseif kc == Enum.KeyCode.Q or kc == Enum.KeyCode.R or kc == Enum.KeyCode.ButtonY then
			sendIntent("ability", {})
		end
	else
		if kc == Enum.KeyCode.E or kc == Enum.KeyCode.ButtonX then
			doBecomeProp(nil)
		elseif kc == Enum.KeyCode.Q or kc == Enum.KeyCode.ButtonB then
			sendIntent("lock", { on = not myLocked })
		elseif kc == Enum.KeyCode.F or kc == Enum.KeyCode.ButtonY then
			sendIntent("ability", {})
		elseif kc == Enum.KeyCode.R or kc == Enum.KeyCode.ButtonR1 then
			if myState == "boxed" then
				sendIntent("rattle", {})
			else
				sendIntent("interact", {})
			end
		elseif kc == Enum.KeyCode.T then
			sendIntent("taunt", {})
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			-- Clicking directly on a disguisable object morphs into it in one tap!
			local cam = Workspace.CurrentCamera
			if cam then
				local ray = cam:ScreenPointToRay(input.Position.X, input.Position.Y)
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				if localPlayer.Character then
					params.FilterDescendantsInstances = { localPlayer.Character }
				end
				local hit = Workspace:Raycast(ray.Origin, ray.Direction * 80, params)
				if hit then
					local m = findDisguisableModel(hit.Instance)
					if m then
						doBecomeProp(m)
					end
				end
			end
		end
	end
end)

-- Remote listeners ---------------------------------------------------------

Net.Profile.OnClientEvent:Connect(function(st: any)
	latestProfileState = st
	Panels.setState(st)
	if type(st) == "table" and st.profile then
		local p = st.profile
		coinsLabel.Text = tostring(p.coins) .. " c"
		levelLabel.Text = "Lv " .. tostring(p.level)
		if st.levelInfo then
			local pct = math.clamp((st.levelInfo.into or 0) / math.max(1, st.levelInfo.needed or 1), 0, 1)
			xpFill.Size = UDim2.fromScale(pct, 1)
		end
	end
end)

Net.Fx.OnClientEvent:Connect(function(kind: string, payload: any)
	Effects.onFx(kind, payload)
end)

Net.Notify.OnClientEvent:Connect(function(kind: string, payload: any)
	local data: { [string]: any } = if type(payload) == "table" then payload else {}
	if kind == "announce" then
		Effects.announce(tostring(data.text or ""), data.color)
	elseif kind == "toast" then
		Effects.toast(tostring(data.text or ""), data.color)
	elseif kind == "feed" then
		Effects.feed(tostring(data.text or ""))
	elseif kind == "unlock" then
		Effects.announce(
			string.format("LEVEL %d UNLOCK: %s", tonumber(data.level) or 0, tostring(data.text or "")),
			Theme.Cyan
		)
	elseif kind == "channel" then
		channelActive = data.active == true
		if channelActive then
			channelKind = tostring(data.kind or "key")
			channelDuration = tonumber(data.duration) or 5
			channelEndsAt = tonumber(data.endsAt) or (Workspace:GetServerTimeNow() + channelDuration)
			chanLabel.Text = if channelKind == "rescue" then "Freeing teammate..." else "Winding key (-15s)..."
			chanFill.BackgroundColor3 = if channelKind == "rescue" then Theme.Green else Theme.Accent
		end
		chanFrame.Visible = channelActive
	elseif kind == "radarWarn" then
		Effects.announce("RADAR PULSE IN 1s! HOLD STILL!", Theme.Red)
		Effects.pulseRadar()
	elseif kind == "radarPulse" then
		if myRole == "prop" then
			Effects.pulseRadar()
		end
	elseif kind == "phase" then
		local ph = tostring(data.phase or "")
		if ph == "Hide" then
			resultsFrame.Visible = false
			Effects.announce(
				string.format(
					"HIDE! %s%s",
					tostring(data.mapName or ""),
					if data.lightsOut then " · LIGHTS OUT 2x!" else ""
				),
				if data.lightsOut then Theme.Accent else Theme.Cyan
			)
		elseif ph == "Hunt" then
			Effects.announce(if myRole == "hunter" then "HUNT! Tag every prop!" else "THE HUNTER IS LOOSE!", Theme.Red)
		elseif ph == "Lobby" then
			resultsFrame.Visible = false
		end
	elseif kind == "results" then
		local won = data.won == true
		resTitle.Text = if won then "VICTORY!" else "CAUGHT!"
		resTitle.TextColor3 = if won then Theme.Green else Theme.Red
		resSub.Text = string.format(
			"+%d coins  ·  +%d XP%s",
			tonumber(data.coins) or 0,
			tonumber(data.xp) or 0,
			if (tonumber(data.multiplier) or 1) > 1 then string.format("  (%.1fx)", data.multiplier) else ""
		)
		local tags = {}
		if data.lightsOut then
			table.insert(tags, "Lights Out 2x")
		end
		if data.rareForm then
			table.insert(tags, "Rare Form 2x")
		end
		local lines = { string.format("Winner: %s", tostring(data.winner or ""):upper()) }
		if #tags > 0 then
			table.insert(lines, table.concat(tags, " · "))
		end
		if type(data.summary) == "table" then
			for _, row in data.summary do
				table.insert(
					lines,
					string.format("%s (%s) — %dc", tostring(row.name), tostring(row.role), tonumber(row.coins) or 0)
				)
			end
		end
		resBody.Text = table.concat(lines, "\n")
		resultsFrame.Visible = true
	end
end)

-- Initial state fetch
task.spawn(function()
	local ok, res = pcall(function()
		return Net.Request:InvokeServer("getState")
	end)
	if ok and type(res) == "table" and res.state then
		latestProfileState = res.state
		Panels.setState(res.state)
	end
end)

-- Frame loop: keep HUD, cooldowns, channel bar and targeting crisp ----------

RunService.RenderStepped:Connect(function()
	local info = findMyInfo()
	if info then
		myRole = tostring(info:GetAttribute("Role") or "none")
		myState = tostring(info:GetAttribute("State") or "free")
		myHearts = tonumber(info:GetAttribute("Hearts")) or Config.Round.PropHearts
		myLocked = info:GetAttribute("Locked") == true
		myKind = tostring(info:GetAttribute("Kind") or "")
		myClass = tostring(info:GetAttribute("Class") or "Decoy")
		myHunterType = tostring(info:GetAttribute("HunterType") or "Collector")
		myLastAbility = tonumber(info:GetAttribute("LastAbility")) or -999
		if myKind ~= "" then
			hasDisguisedOnce = true
		end
	end

	local ri = Net.RoundInfo
	local phase = tostring(ri:GetAttribute("Phase") or "Lobby")
	local now = Workspace:GetServerTimeNow()
	local clock = tonumber(ri:GetAttribute("Clock")) or 0
	local phaseEndsAt = tonumber(ri:GetAttribute("PhaseEndsAt")) or 0
	local keysDone = tonumber(ri:GetAttribute("KeysDone")) or 0
	local keysTotal = tonumber(ri:GetAttribute("KeysTotal")) or Config.Round.KeysPerRound
	local propsAlive = tonumber(ri:GetAttribute("PropsAlive")) or 0
	local propsTotal = tonumber(ri:GetAttribute("PropsTotal")) or 0
	local lightsOut = ri:GetAttribute("LightsOut") == true
	local radarOn = ri:GetAttribute("RadarOn") == true

	phaseLabel.Text = phase:upper()
	if phase == "Lobby" then
		local left = math.max(0, math.ceil(phaseEndsAt - now))
		clockLabel.Text = Theme.formatClock(left)
		clockLabel.TextColor3 = Theme.Text
		statsLabel.Text = string.format(
			"Bots: %d\nNext: %s",
			tonumber(ri:GetAttribute("BotCount")) or 0,
			tostring(ri:GetAttribute("MapId") or "Willow")
		)
	elseif phase == "Hide" then
		local left = math.max(0, math.ceil(phaseEndsAt - now))
		clockLabel.Text = Theme.formatClock(left)
		clockLabel.TextColor3 = Theme.Cyan
		statsLabel.Text = string.format("HIDE!\nKeys %d/%d", keysDone, keysTotal)
	elseif phase == "Hunt" then
		clockLabel.Text = Theme.formatClock(clock)
		clockLabel.TextColor3 = if radarOn then Theme.Red elseif lightsOut then Theme.Accent else Theme.Text
		statsLabel.Text = string.format("Keys %d/%d\nProps %d/%d", keysDone, keysTotal, propsAlive, propsTotal)
	else
		clockLabel.Text = "END"
		clockLabel.TextColor3 = Theme.Accent
		statsLabel.Text = tostring(ri:GetAttribute("Winner") or ""):upper() .. " WIN"
	end

	if lightsOut then
		eventBadge.Text = "LIGHTS OUT\n2x COINS"
		eventBadge.TextColor3 = Theme.Accent
	elseif radarOn then
		eventBadge.Text = "RADAR\nACTIVE"
		eventBadge.TextColor3 = Theme.Red
	else
		local nextLO = tonumber(ri:GetAttribute("SecondsToLightsOut")) or 0
		eventBadge.Text = "Lights Out\n" .. Theme.formatDuration(nextLO)
		eventBadge.TextColor3 = Theme.Muted
	end

	-- Role toggle buttons
	local isHunter = myRole == "hunter"
	propBtn.Visible = not isHunter
	lockBtn.Visible = not isHunter
	skillBtn.Visible = not isHunter
	interactBtn.Visible = not isHunter
	tauntBtn.Visible = not isHunter
	tagBtn.Visible = isHunter
	hSkillBtn.Visible = isHunter

	local cdLeft = math.max(0, math.ceil(myLastAbility + classCooldown() - now))
	if isHunter then
		roleChipLabel.Text = "HUNTER · " .. myHunterType
		roleChipLabel.TextColor3 = Theme.Red
		heartsLabel.Text = if myHunterType == "Warden" then "Net + Lantern" else "Tag + Rattle"
		hSkillBtn.Text = (if myHunterType == "Warden" then "NET" else "RATTLE")
			.. (if cdLeft > 0 then string.format("\n%ds", cdLeft) else "\n[Q]")
	else
		if myState == "boxed" then
			roleChipLabel.Text = "BOXED! (Toy Box)"
			roleChipLabel.TextColor3 = Theme.Red
			heartsLabel.Text = "Tap RATTLE to distract!"
			interactBtn.Text = "RATTLE\n[R]"
			interactBtn.BackgroundColor3 = Theme.Purple
			interactBtn.TextColor3 = Theme.Text
		else
			local formTxt = if myKind ~= "" then myKind else "Human"
			roleChipLabel.Text = if myRole == "prop" then "PROP · " .. formTxt else "HUB · " .. formTxt
			roleChipLabel.TextColor3 = Theme.Cyan
			local heartsStr = if myRole == "prop"
				then string.rep("♥ ", math.max(0, myHearts)) .. string.rep(
					"♡ ",
					math.max(0, Config.Round.PropHearts - myHearts)
				)
				else "Free roam · practice!"
			heartsLabel.Text = heartsStr
			interactBtn.Text = if (tonumber(ri:GetAttribute("PropsBoxed")) or 0) > 0 then "KEY/BOX\n[R]" else "KEY\n[R]"
			interactBtn.BackgroundColor3 = Theme.Accent
			interactBtn.TextColor3 = Theme.DarkInk
		end
		skillBtn.Text = myClass:upper() .. (if cdLeft > 0 then string.format("\n%ds", cdLeft) else "\n[F]")
		lockBtn.Text = if myLocked then "LOCKED\n[Q]" else "LOCK\n[Q]"
		lockBtn.BackgroundColor3 = if myLocked then Theme.Accent else Theme.Card
		lockBtn.TextColor3 = if myLocked then Theme.DarkInk else Theme.Text
	end

	-- Target highlight & Become Prop button glow
	updateTarget()
	if targetedProp and myState == "free" and not isHunter then
		local tKind = tostring(targetedProp:GetAttribute("Kind") or "Prop")
		propBtn.Text = "BE " .. tKind:upper() .. "\n[E]"
		propBtn.BackgroundColor3 = Theme.Cyan
	else
		propBtn.Text = "PROP\n[E]"
		propBtn.BackgroundColor3 = Theme.Card
	end

	hintPill.Visible = (not hasDisguisedOnce) and not isHunter and myState == "free"

	-- Channel progress bar
	if channelActive then
		local frac = math.clamp(1 - (channelEndsAt - now) / math.max(0.1, channelDuration), 0, 1)
		chanFill.Size = UDim2.fromScale(frac, 1)
	end
end)

local _ = latestProfileState

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
