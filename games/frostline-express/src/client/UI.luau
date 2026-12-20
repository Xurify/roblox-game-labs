--!strict
-- UI: mobile-first railway interface built entirely from code.
-- Every interactive button is >= 56 px tall so thumbs never miss on a phone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder

local Action = Remotes:WaitForChild("Action", 10) :: RemoteEvent
local MetaAction = Remotes:WaitForChild("MetaAction", 10) :: RemoteEvent
local Tester = Remotes:WaitForChild("Tester", 10) :: RemoteEvent

local UI = {}

local BG = Color3.fromRGB(16, 22, 32)
local PANEL = Color3.fromRGB(24, 32, 46)
local CARD = Color3.fromRGB(34, 44, 62)
local BRASS = Color3.fromRGB(224, 178, 86)
local ICE = Color3.fromRGB(122, 204, 245)
local AURORA = Color3.fromRGB(78, 245, 176)
local DANGER = Color3.fromRGB(235, 78, 72)
local GOOD = Color3.fromRGB(92, 210, 128)
local TEXT = Color3.fromRGB(242, 246, 252)
local MUTED = Color3.fromRGB(164, 178, 200)

local player = Players.LocalPlayer
local gui: ScreenGui
local lastSnap: any = nil
local lastProf: any = nil
local activeOverlay = "" -- "" | "Ping" | "Manifest" | "Hub" | "Tester"
local activeTab = "Merchant"
local pendingOfferId: number? = nil

-- HUD refs
local phaseLabel: TextLabel
local timerLabel: TextLabel
local legBar: Frame
local statusBadges: TextLabel
local meters: { [string]: { fill: Frame, val: TextLabel } } = {}
local roleLabel: TextLabel
local abilityBtn: TextButton
local strikeBtn: TextButton
local traitorBar: Frame
local sabEngineBtn: TextButton
local sabBrakesBtn: TextButton
local poisonBtn: TextButton
local snapBtn: TextButton
local clueChip: TextButton
local toastLabel: TextLabel
local announceBanner: TextLabel
local toastUntil = 0
local announceUntil = 0

-- Overlays
local overlays: { [string]: Frame } = {}
local hearingFrame: Frame
local hearingList: ScrollingFrame
local hearingInfo: TextLabel
local pingGrid: ScrollingFrame
local manifestList: ScrollingFrame
local hubContent: ScrollingFrame
local hubTabs: { [string]: TextButton } = {}
local resultsFrame: Frame
local resultsBody: TextLabel
local resultsBar: Frame
local resultsTimer: TextLabel
local offerBanner: Frame
local offerText: TextLabel

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: GuiObject, color: Color3, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	color: Color3?,
	fontSize: number?,
	align: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.Text = text
	l.TextColor3 = color or TEXT
	l.Font = Enum.Font.GothamBold
	l.TextSize = fontSize or 15
	l.TextWrapped = true
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function button(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	bg: Color3,
	onClick: () -> ()
): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg
	b.Text = text
	b.TextColor3 = TEXT
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextWrapped = true
	b.AutoButtonColor = true
	corner(b, 10)
	stroke(b, Color3.fromRGB(255, 255, 255):Lerp(bg, 0.7), 1)
	b.Parent = parent
	b.Activated:Connect(function()
		onClick()
	end)
	return b
end

local function fmtTime(sec: number): string
	local s = math.max(0, math.floor(sec))
	if s >= 3600 then
		return string.format("%dh %dm", math.floor(s / 3600), math.floor((s % 3600) / 60))
	end
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function rgbColor(t: { number }?): Color3
	if not t then
		return Color3.new(1, 1, 1)
	end
	return Color3.new(t[1] or 1, t[2] or 1, t[3] or 1)
end

local function setOverlay(name: string)
	if activeOverlay == name then
		activeOverlay = ""
	else
		activeOverlay = name
	end
	for key, frame in overlays do
		frame.Visible = key == activeOverlay
	end
	if activeOverlay == "Hub" then
		UI.refreshHub()
	elseif activeOverlay == "Manifest" then
		UI.refreshManifest()
	elseif activeOverlay == "Ping" then
		UI.refreshPing()
	end
end

function UI.toggleOverlay(name: string)
	setOverlay(name)
end

function UI.openHub(tab: string)
	activeTab = tab
	activeOverlay = "Hub"
	for key, frame in overlays do
		frame.Visible = key == "Hub"
	end
	UI.refreshHub()
end

function UI.notice(kind: string, text: string, data: any?)
	if kind == "OpenMenu" then
		local validTabs = {
			Merchant = true,
			Loom = true,
			Bulletin = true,
			Locker = true,
			SwapPost = true,
		}
		UI.openHub(if validTabs[text] then text else "Merchant")
		return
	end
	if kind == "TradeOffer" and data and type(data.offer) == "number" then
		pendingOfferId = data.offer
		offerText.Text = text
		offerBanner.Visible = true
		return
	end
	if kind == "Announce" or kind == "Alarm" or kind == "Horn" then
		announceBanner.Text = text
		announceBanner.BackgroundColor3 = if kind == "Alarm"
			then Color3.fromRGB(120, 26, 26)
			elseif kind == "Horn" then Color3.fromRGB(120, 90, 24)
			else Color3.fromRGB(26, 78, 62)
		announceBanner.Visible = true
		announceUntil = os.clock() + 5.5
	else
		toastLabel.Text = text
		toastLabel.Visible = true
		toastUntil = os.clock() + 3.8
	end
end

-- ---------------------------------------------------------------- builders

local function buildTopHud()
	local bar = Instance.new("Frame")
	bar.Name = "TopHud"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Size = UDim2.new(0.6, 0, 0, 92)
	bar.Position = UDim2.new(0.5, 0, 0, 10)
	bar.BackgroundColor3 = BG
	bar.BackgroundTransparency = 0.16
	corner(bar, 12)
	stroke(bar, BRASS, 1.5)
	local barConstraint = Instance.new("UISizeConstraint")
	barConstraint.MinSize = Vector2.new(310, 88)
	barConstraint.MaxSize = Vector2.new(740, 94)
	barConstraint.Parent = bar
	bar.Parent = gui

	phaseLabel = label(bar, "Connecting...", UDim2.new(0.62, -12, 0, 24), UDim2.fromOffset(12, 6), BRASS, 16)
	timerLabel =
		label(bar, "", UDim2.new(0.36, -12, 0, 24), UDim2.new(0.64, 0, 0, 6), TEXT, 15, Enum.TextXAlignment.Right)

	local legTrack = Instance.new("Frame")
	legTrack.Size = UDim2.new(1, -24, 0, 6)
	legTrack.Position = UDim2.fromOffset(12, 32)
	legTrack.BackgroundColor3 = Color3.fromRGB(45, 55, 72)
	corner(legTrack, 3)
	legTrack.Parent = bar
	legBar = Instance.new("Frame")
	legBar.Size = UDim2.fromScale(0, 1)
	legBar.BackgroundColor3 = ICE
	corner(legBar, 3)
	legBar.Parent = legTrack

	local meterDefs: { { key: string, label: string, color: Color3 } } = {
		{ key = "fire", label = "FIRE", color = Color3.fromRGB(255, 145, 58) },
		{ key = "coal", label = "COAL", color = Color3.fromRGB(160, 170, 185) },
		{ key = "warm", label = "HEAT", color = Color3.fromRGB(245, 100, 85) },
		{ key = "food", label = "FOOD", color = Color3.fromRGB(140, 210, 105) },
		{ key = "freeze", label = "FROST", color = Color3.fromRGB(115, 225, 255) },
	}
	for i, def in meterDefs do
		local w = 1 / #meterDefs
		local box = Instance.new("Frame")
		box.Size = UDim2.new(w, -8, 0, 28)
		box.Position = UDim2.new((i - 1) * w, 8, 0, 44)
		box.BackgroundColor3 = CARD
		corner(box, 6)
		box.Parent = bar
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0.5, 1)
		fill.BackgroundColor3 = def.color
		fill.BackgroundTransparency = 0.25
		corner(fill, 6)
		fill.Parent = box
		local txt =
			label(box, `{def.label} --`, UDim2.fromScale(1, 1), UDim2.new(), TEXT, 12, Enum.TextXAlignment.Center)
		meters[def.key] = { fill = fill, val = txt }
	end

	statusBadges = label(bar, "", UDim2.new(1, -24, 0, 16), UDim2.fromOffset(12, 74), AURORA, 12)
end

local function buildControls()
	-- top-right utilities below top bar
	local util = Instance.new("Frame")
	util.BackgroundTransparency = 1
	util.Size = UDim2.fromOffset(220, 62)
	util.Position = UDim2.new(1, -230, 0, 108)
	util.Parent = gui

	button(util, "HUB", UDim2.fromOffset(102, 58), UDim2.fromOffset(0, 0), CARD, function()
		UI.toggleOverlay("Hub")
	end)
	if RunService:IsStudio() then
		button(
			util,
			"TEST F2",
			UDim2.fromOffset(108, 58),
			UDim2.fromOffset(110, 0),
			Color3.fromRGB(92, 58, 126),
			function()
				UI.toggleOverlay("Tester")
			end
		)
	end

	-- bottom-left info + manifest
	local left = Instance.new("Frame")
	left.BackgroundTransparency = 1
	left.Size = UDim2.fromOffset(230, 132)
	left.Position = UDim2.new(0, 10, 1, -142)
	left.Parent = gui
	roleLabel = label(left, "Role: --", UDim2.new(1, 0, 0, 56), UDim2.fromOffset(0, 0), TEXT, 13)
	roleLabel.BackgroundTransparency = 0.25
	roleLabel.BackgroundColor3 = BG
	corner(roleLabel, 8)
	clueChip = button(left, "CREW & CLUES (0)", UDim2.fromOffset(220, 60), UDim2.fromOffset(0, 64), CARD, function()
		UI.toggleOverlay("Manifest")
	end)

	-- bottom-right thumb cluster (every button >= 56px)
	local right = Instance.new("Frame")
	right.BackgroundTransparency = 1
	right.Size = UDim2.fromOffset(286, 136)
	right.Position = UDim2.new(1, -296, 1, -146)
	right.Parent = gui

	abilityBtn = button(
		right,
		"ABILITY\n(Q)",
		UDim2.fromOffset(90, 62),
		UDim2.fromOffset(0, 70),
		Color3.fromRGB(52, 118, 152),
		function()
			Action:FireServer("Ability")
		end
	)
	strikeBtn = button(
		right,
		"STRIKE\n(F)",
		UDim2.fromOffset(90, 62),
		UDim2.fromOffset(98, 70),
		Color3.fromRGB(168, 74, 52),
		function()
			Action:FireServer("Strike")
		end
	)
	button(
		right,
		"PING\n(P)",
		UDim2.fromOffset(90, 62),
		UDim2.fromOffset(196, 70),
		Color3.fromRGB(70, 96, 128),
		function()
			UI.toggleOverlay("Ping")
		end
	)

	traitorBar = Instance.new("Frame")
	traitorBar.BackgroundTransparency = 1
	traitorBar.Size = UDim2.fromOffset(286, 62)
	traitorBar.Position = UDim2.fromOffset(0, 0)
	traitorBar.Visible = false
	traitorBar.Parent = right

	sabEngineBtn = button(traitorBar, "SAB\nENG", UDim2.fromOffset(68, 60), UDim2.fromOffset(0, 0), DANGER, function()
		Action:FireServer("Sabotage", "Engine")
	end)
	sabBrakesBtn = button(traitorBar, "CUT\nBRK", UDim2.fromOffset(68, 60), UDim2.fromOffset(72, 0), DANGER, function()
		Action:FireServer("Sabotage", "Brakes")
	end)
	poisonBtn = button(
		traitorBar,
		"POISON\nSTEW",
		UDim2.fromOffset(68, 60),
		UDim2.fromOffset(144, 0),
		Color3.fromRGB(145, 58, 165),
		function()
			Action:FireServer("Sabotage", "Poison")
		end
	)
	snapBtn = button(
		traitorBar,
		"COLD\nSNAP",
		UDim2.fromOffset(68, 60),
		UDim2.fromOffset(216, 0),
		Color3.fromRGB(58, 118, 210),
		function()
			Action:FireServer("ColdSnap")
		end
	)
end

local function makeModal(name: string, title: string, wScale: number, hScale: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = UDim2.fromScale(wScale, hScale)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.54)
	f.BackgroundColor3 = PANEL
	f.BackgroundTransparency = 0.05
	f.Visible = false
	corner(f, 14)
	stroke(f, BRASS, 2)
	f.Parent = gui
	label(f, title, UDim2.new(1, -80, 0, 38), UDim2.fromOffset(16, 10), BRASS, 18)
	button(f, "X", UDim2.fromOffset(58, 56), UDim2.new(1, -66, 0, 4), CARD, function()
		setOverlay("")
	end)
	overlays[name] = f
	return f
end

local function buildOverlays()
	-- Ping wheel
	local ping = makeModal("Ping", "Quick Ping (No Typing Needed)", 0.88, 0.62)
	pingGrid = Instance.new("ScrollingFrame")
	pingGrid.Size = UDim2.new(1, -24, 1, -76)
	pingGrid.Position = UDim2.fromOffset(12, 64)
	pingGrid.BackgroundTransparency = 1
	pingGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
	pingGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	pingGrid.ScrollBarThickness = 6
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.48, 0, 0, 60)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.Parent = pingGrid
	pingGrid.Parent = ping

	-- Crew manifest
	local mani = makeModal("Manifest", "Crew Manifest & Clues", 0.9, 0.72)
	manifestList = Instance.new("ScrollingFrame")
	manifestList.Size = UDim2.new(1, -24, 1, -76)
	manifestList.Position = UDim2.fromOffset(12, 64)
	manifestList.BackgroundTransparency = 1
	manifestList.CanvasSize = UDim2.new(0, 0, 0, 0)
	manifestList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	manifestList.ScrollBarThickness = 6
	local mlist = Instance.new("UIListLayout")
	mlist.Padding = UDim.new(0, 8)
	mlist.Parent = manifestList
	manifestList.Parent = mani

	-- Hub / Depot Menu
	local hub = makeModal("Hub", "Frostline Depot", 0.92, 0.76)
	local tabScroll = Instance.new("ScrollingFrame")
	tabScroll.Size = UDim2.new(1, -24, 0, 62)
	tabScroll.Position = UDim2.fromOffset(12, 62)
	tabScroll.BackgroundTransparency = 1
	tabScroll.ScrollBarThickness = 4
	tabScroll.ScrollingDirection = Enum.ScrollingDirection.X
	tabScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	tabScroll.CanvasSize = UDim2.new()
	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.Padding = UDim.new(0, 6)
	tl.Parent = tabScroll
	tabScroll.Parent = hub

	for _, tname in { "Merchant", "Loom", "Locker", "SwapPost", "Bulletin", "Pass", "Shop", "Roles" } do
		local b = button(tabScroll, tname, UDim2.fromOffset(96, 56), UDim2.new(), CARD, function()
			activeTab = tname
			UI.refreshHub()
		end)
		hubTabs[tname] = b
	end

	hubContent = Instance.new("ScrollingFrame")
	hubContent.Size = UDim2.new(1, -24, 1, -140)
	hubContent.Position = UDim2.fromOffset(12, 130)
	hubContent.BackgroundTransparency = 1
	hubContent.AutomaticCanvasSize = Enum.AutomaticSize.Y
	hubContent.CanvasSize = UDim2.new()
	hubContent.ScrollBarThickness = 6
	local hl = Instance.new("UIListLayout")
	hl.Padding = UDim.new(0, 8)
	hl.Parent = hubContent
	hubContent.Parent = hub

	-- Station Hearing (auto-visible during Hearing)
	hearingFrame = Instance.new("Frame")
	hearingFrame.Name = "Hearing"
	hearingFrame.Size = UDim2.fromScale(0.9, 0.68)
	hearingFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	hearingFrame.Position = UDim2.fromScale(0.5, 0.56)
	hearingFrame.BackgroundColor3 = PANEL
	hearingFrame.Visible = false
	corner(hearingFrame, 14)
	stroke(hearingFrame, DANGER, 2)
	hearingFrame.Parent = gui
	label(
		hearingFrame,
		"STATION HEARING — VOTE",
		UDim2.new(1, -24, 0, 32),
		UDim2.fromOffset(12, 10),
		BRASS,
		18,
		Enum.TextXAlignment.Center
	)
	hearingInfo = label(
		hearingFrame,
		"",
		UDim2.new(1, -24, 0, 22),
		UDim2.fromOffset(12, 42),
		MUTED,
		13,
		Enum.TextXAlignment.Center
	)
	hearingList = Instance.new("ScrollingFrame")
	hearingList.Size = UDim2.new(1, -24, 1, -80)
	hearingList.Position = UDim2.fromOffset(12, 68)
	hearingList.BackgroundTransparency = 1
	hearingList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	hearingList.CanvasSize = UDim2.new()
	hearingList.ScrollBarThickness = 6
	local hgrid = Instance.new("UIGridLayout")
	hgrid.CellSize = UDim2.new(0.48, 0, 0, 62)
	hgrid.CellPadding = UDim2.fromOffset(8, 8)
	hgrid.Parent = hearingList
	hearingList.Parent = hearingFrame

	-- End of voyage results
	resultsFrame = Instance.new("Frame")
	resultsFrame.Name = "Results"
	resultsFrame.Size = UDim2.fromScale(0.84, 0.72)
	resultsFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	resultsFrame.Position = UDim2.fromScale(0.5, 0.55)
	resultsFrame.BackgroundColor3 = PANEL
	resultsFrame.Visible = false
	corner(resultsFrame, 14)
	stroke(resultsFrame, BRASS, 2.5)
	resultsFrame.Parent = gui
	resultsBody = label(
		resultsFrame,
		"",
		UDim2.new(1, -32, 0.62, 0),
		UDim2.fromOffset(16, 12),
		TEXT,
		15,
		Enum.TextXAlignment.Center
	)
	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(0.82, 0, 0, 18)
	barBg.Position = UDim2.fromScale(0.09, 0.72)
	barBg.BackgroundColor3 = CARD
	corner(barBg, 9)
	barBg.Parent = resultsFrame
	resultsBar = Instance.new("Frame")
	resultsBar.Size = UDim2.fromScale(0, 1)
	resultsBar.BackgroundColor3 = AURORA
	corner(resultsBar, 9)
	resultsBar.Parent = barBg
	resultsTimer = label(
		resultsFrame,
		"",
		UDim2.new(1, -32, 0, 26),
		UDim2.fromScale(0.02, 0.83),
		BRASS,
		14,
		Enum.TextXAlignment.Center
	)

	-- Studio Tester Panel
	if RunService:IsStudio() then
		local tp = makeModal("Tester", "Studio Tester Panel (F2)", 0.9, 0.72)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, -24, 1, -76)
		scroll.Position = UDim2.fromOffset(12, 64)
		scroll.BackgroundTransparency = 1
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.CanvasSize = UDim2.new()
		scroll.ScrollBarThickness = 6
		local tgrid = Instance.new("UIGridLayout")
		tgrid.CellSize = UDim2.new(0.31, 0, 0, 58)
		tgrid.CellPadding = UDim2.fromOffset(8, 8)
		tgrid.Parent = scroll
		scroll.Parent = tp
		local cmds: { { string | any } } = {
			{
				"+1 HOUR",
				function()
					Tester:FireServer("SkipTime", 3600)
				end,
				CARD,
			},
			{
				"+1 DAY",
				function()
					Tester:FireServer("SkipTime", 86400)
				end,
				CARD,
			},
			{
				"+7 DAYS",
				function()
					Tester:FireServer("SkipTime", 7 * 86400)
				end,
				CARD,
			},
			{
				"+500 EMBERS",
				function()
					Tester:FireServer("GrantEmbers", 500)
				end,
				Color3.fromRGB(115, 92, 34),
			},
			{
				"GRANT ITEM",
				function()
					Tester:FireServer("GrantItem")
				end,
				Color3.fromRGB(70, 98, 128),
			},
			{
				"VOID-FORGED",
				function()
					Tester:FireServer("GrantMutated")
				end,
				Color3.fromRGB(98, 42, 150),
			},
			{
				"AURORA TOGGLE",
				function()
					Tester:FireServer("ToggleAurora")
				end,
				Color3.fromRGB(36, 126, 92),
			},
			{
				"BLIZZARD",
				function()
					Tester:FireServer("TriggerBlizzard")
				end,
				Color3.fromRGB(58, 92, 140),
			},
			{
				"JUNCTION RT",
				function()
					Tester:FireServer("StartJunction")
				end,
				Color3.fromRGB(58, 108, 130),
			},
			{
				"SAB ENGINE",
				function()
					Tester:FireServer("Sabotage", "Engine")
				end,
				DANGER,
			},
			{
				"SAB BRAKES",
				function()
					Tester:FireServer("Sabotage", "Brakes")
				end,
				DANGER,
			},
			{
				"SAB POISON",
				function()
					Tester:FireServer("Sabotage", "Poison")
				end,
				Color3.fromRGB(140, 55, 160),
			},
			{
				"SKIP TO STOP",
				function()
					Tester:FireServer("SkipPhase", "Stop")
				end,
				CARD,
			},
			{
				"TO HEARING",
				function()
					Tester:FireServer("SkipPhase", "Hearing")
				end,
				CARD,
			},
			{
				"TO TRAVEL",
				function()
					Tester:FireServer("SkipPhase", "Travel")
				end,
				CARD,
			},
			{
				"WIN CREW",
				function()
					Tester:FireServer("SkipPhase", "EndCrew")
				end,
				Color3.fromRGB(48, 130, 76),
			},
			{
				"WIN TRAITOR",
				function()
					Tester:FireServer("SkipPhase", "EndTraitors")
				end,
				DANGER,
			},
			{
				"NEW VOYAGE",
				function()
					Tester:FireServer("SkipPhase", "NextVoyage")
				end,
				Color3.fromRGB(70, 105, 145),
			},
			{
				"SPAWN BOT",
				function()
					Tester:FireServer("SpawnBot")
				end,
				CARD,
			},
			{
				"REMOVE BOT",
				function()
					Tester:FireServer("RemoveBot")
				end,
				CARD,
			},
			{
				"FORCE TRAITOR",
				function()
					Tester:FireServer("ForceTraitor")
				end,
				Color3.fromRGB(150, 50, 50),
			},
			{
				"STAGE: ROOKIE",
				function()
					Tester:FireServer("JumpStage", "Rookie")
				end,
				CARD,
			},
			{
				"STAGE: DAY 4",
				function()
					Tester:FireServer("JumpStage", "Day4")
				end,
				Color3.fromRGB(60, 102, 136),
			},
			{
				"STAGE: MAX",
				function()
					Tester:FireServer("JumpStage", "MaxRank")
				end,
				Color3.fromRGB(115, 92, 34),
			},
			{
				"SIM REJOIN",
				function()
					Tester:FireServer("SimRejoin")
				end,
				Color3.fromRGB(72, 108, 92),
			},
			{
				"RESET SAVE",
				function()
					Tester:FireServer("ResetProfile")
				end,
				Color3.fromRGB(130, 42, 42),
			},
		}
		for _, c in cmds do
			button(scroll, c[1], UDim2.fromOffset(100, 58), UDim2.new(), c[3], c[2])
		end
	end

	-- Trade offer banner
	offerBanner = Instance.new("Frame")
	offerBanner.Size = UDim2.new(0.86, 0, 0, 74)
	offerBanner.AnchorPoint = Vector2.new(0.5, 0)
	offerBanner.Position = UDim2.new(0.5, 0, 0, 178)
	offerBanner.BackgroundColor3 = Color3.fromRGB(36, 56, 78)
	offerBanner.Visible = false
	corner(offerBanner, 10)
	stroke(offerBanner, BRASS, 1.5)
	offerBanner.Parent = gui
	offerText = label(offerBanner, "", UDim2.new(0.56, 0, 1, -8), UDim2.fromOffset(10, 4), TEXT, 13)
	button(offerBanner, "ACCEPT", UDim2.fromOffset(82, 58), UDim2.new(1, -176, 0, 8), GOOD, function()
		if pendingOfferId then
			MetaAction:FireServer("Answer", pendingOfferId, true)
		end
		offerBanner.Visible = false
	end)
	button(offerBanner, "NO", UDim2.fromOffset(82, 58), UDim2.new(1, -88, 0, 8), DANGER, function()
		if pendingOfferId then
			MetaAction:FireServer("Answer", pendingOfferId, false)
		end
		offerBanner.Visible = false
	end)

	-- Banners
	announceBanner =
		label(gui, "", UDim2.new(0.52, 0, 0, 52), UDim2.new(0.5, 0, 0, 110), TEXT, 16, Enum.TextXAlignment.Center)
	announceBanner.AnchorPoint = Vector2.new(0.5, 0)
	announceBanner.BackgroundTransparency = 0.08
	announceBanner.BackgroundColor3 = Color3.fromRGB(120, 26, 26)
	announceBanner.Visible = false
	corner(announceBanner, 10)
	stroke(announceBanner, BRASS, 1.5)
	local bannerConstraint = Instance.new("UISizeConstraint")
	bannerConstraint.MinSize = Vector2.new(280, 48)
	bannerConstraint.MaxSize = Vector2.new(680, 60)
	bannerConstraint.Parent = announceBanner

	toastLabel =
		label(gui, "", UDim2.new(0.68, 0, 0, 38), UDim2.new(0.16, 0, 1, -200), TEXT, 14, Enum.TextXAlignment.Center)
	toastLabel.BackgroundTransparency = 0.15
	toastLabel.BackgroundColor3 = BG
	toastLabel.Visible = false
	corner(toastLabel, 8)
end

-- ---------------------------------------------------------------- refreshers

local function clearContent(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function UI.refreshPing()
	clearContent(pingGrid)
	local quick = {
		{ "Engine sabotaged!", "Engine" },
		{ "Need coal!", "Coal" },
		{ "Clue here!", "Clue" },
		{ "Follow me!", "Follow" },
		{ "Vote skip", "Skip" },
	}
	for _, q in quick do
		button(pingGrid, q[1], UDim2.fromOffset(100, 60), UDim2.new(), CARD, function()
			Action:FireServer("Ping", q[2])
			setOverlay("")
		end)
	end
	if lastSnap and lastSnap.crew then
		for _, c in lastSnap.crew do
			if c.status == "Active" and (not lastSnap.me or c.id ~= lastSnap.me.id) then
				button(
					pingGrid,
					`Suspect {c.name}`,
					UDim2.fromOffset(100, 60),
					UDim2.new(),
					Color3.fromRGB(115, 48, 48),
					function()
						Action:FireServer("Ping", "Suspect", c.id)
						setOverlay("")
					end
				)
			end
		end
	end
end

function UI.refreshManifest()
	clearContent(manifestList)
	if not lastSnap then
		return
	end
	local clues = lastSnap.clues or {}
	local clueHeader =
		label(manifestList, `DISCOVERED CLUES ({#clues})`, UDim2.new(1, -8, 0, 22), UDim2.new(), BRASS, 14)
	clueHeader.LayoutOrder = 1
	for i, c in clues do
		local row = label(
			manifestList,
			`• {c.text} ({c.car}){if c.bonus then " [AURORA BONUS]" else ""}`,
			UDim2.new(1, -8, 0, 24),
			UDim2.new(),
			if c.bonus then AURORA else ICE,
			13
		)
		row.LayoutOrder = 10 + i
	end
	local crewHeader =
		label(manifestList, "CREW MANIFEST (Coat + Boot Tread)", UDim2.new(1, -8, 0, 26), UDim2.new(), BRASS, 14)
	crewHeader.LayoutOrder = 100
	local isDoc = lastSnap.me and lastSnap.me.role == "Doctor"
	for i, c in lastSnap.crew or {} do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -8, 0, 68)
		card.BackgroundColor3 = CARD
		card.LayoutOrder = 110 + i
		corner(card, 10)
		card.Parent = manifestList

		local swatch = Instance.new("Frame")
		swatch.Size = UDim2.fromOffset(22, 46)
		swatch.Position = UDim2.fromOffset(10, 11)
		swatch.BackgroundColor3 = rgbColor(Config.CoatRGB[c.coatId])
		corner(swatch, 6)
		swatch.Parent = card

		local status = if c.traitor
			then " [TRAITOR]"
			elseif c.status == "Brig" then " [BRIG]"
			elseif c.status == "Spirit" then " [SPIRIT]"
			elseif c.mutineer then ` [MUTINEER +{Config.Match.MutineerBounty}]`
			elseif c.ko then " [KO]"
			else ""
		label(
			card,
			`{c.name}{status}`,
			UDim2.new(0.55, -36, 0, 24),
			UDim2.fromOffset(40, 8),
			if c.traitor or c.mutineer then DANGER else TEXT,
			15
		)
		label(
			card,
			`{c.coat} coat · {c.tread} prints · Car {c.car}`,
			UDim2.new(0.55, -36, 0, 22),
			UDim2.fromOffset(40, 34),
			MUTED,
			12
		)

		if not lastSnap.me or c.id ~= lastSnap.me.id then
			if isDoc then
				button(
					card,
					"DIAGNOSE",
					UDim2.fromOffset(88, 56),
					UDim2.new(1, -184, 0, 6),
					Color3.fromRGB(52, 130, 120),
					function()
						Action:FireServer("Ability", c.id)
						setOverlay("")
					end
				)
			end
			button(
				card,
				"SUSPECT",
				UDim2.fromOffset(86, 56),
				UDim2.new(1, -92, 0, 6),
				Color3.fromRGB(140, 50, 50),
				function()
					Action:FireServer("Ping", "Suspect", c.id)
					setOverlay("")
				end
			)
		end
	end
end

local function hubCard(order: number, height: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -8, 0, height)
	f.BackgroundColor3 = CARD
	f.LayoutOrder = order
	corner(f, 10)
	f.Parent = hubContent
	return f
end

function UI.refreshHub()
	for name, b in hubTabs do
		b.BackgroundColor3 = if name == activeTab then Color3.fromRGB(70, 108, 146) else CARD
	end
	clearContent(hubContent)
	local p = lastProf
	if not p then
		label(hubContent, "Loading profile...", UDim2.new(1, 0, 0, 40), UDim2.new(), MUTED, 15)
		return
	end

	local summary = hubCard(1, 66)
	label(
		summary,
		`Rank {p.rank} · {p.embers} Embers · Day {p.day} · {p.voyages} voyages ({p.wins} wins)`,
		UDim2.new(1, -16, 0, 26),
		UDim2.fromOffset(10, 8),
		BRASS,
		15
	)
	label(summary, `Next goal: {p.nextGoal}`, UDim2.new(1, -16, 0, 24), UDim2.fromOffset(10, 36), MUTED, 12)

	-- Route switcher
	local routeCard = hubCard(2, 70)
	local jLabel = if p.junction then "JUNCTION (Unlocked)" else `JUNCTION ({p.junctionNeeds})`
	label(routeCard, "Route for next voyage:", UDim2.new(0.4, 0, 0, 56), UDim2.fromOffset(10, 7), TEXT, 13)
	button(
		routeCard,
		"CLASSIC",
		UDim2.fromOffset(110, 56),
		UDim2.new(0.44, 0, 0, 7),
		Color3.fromRGB(60, 96, 128),
		function()
			Action:FireServer("SetRoute", "Classic")
		end
	)
	button(
		routeCard,
		jLabel,
		UDim2.fromOffset(156, 56),
		UDim2.new(0.66, 0, 0, 7),
		if p.junction then Color3.fromRGB(48, 126, 102) else Color3.fromRGB(58, 60, 68),
		function()
			Action:FireServer("SetRoute", "Junction")
		end
	)

	if activeTab == "Merchant" then
		local hdr = label(
			hubContent,
			`Wandering Merchant — rotates in {fmtTime(p.merchantIn)}`,
			UDim2.new(1, -8, 0, 24),
			UDim2.new(),
			ICE,
			14
		)
		hdr.LayoutOrder = 5
		for i, item in p.merchant do
			local c = hubCard(10 + i, 68)
			label(
				c,
				`{item.name} ({item.rarity} {item.slot})`,
				UDim2.new(0.65, 0, 0, 28),
				UDim2.fromOffset(10, 8),
				TEXT,
				15
			)
			label(
				c,
				if item.owned then "Already owned" else `{item.price} Embers`,
				UDim2.new(0.65, 0, 0, 24),
				UDim2.fromOffset(10, 36),
				MUTED,
				13
			)
			button(
				c,
				"BUY",
				UDim2.fromOffset(96, 56),
				UDim2.new(1, -104, 0, 6),
				if p.embers >= item.price then GOOD else Color3.fromRGB(64, 68, 76),
				function()
					MetaAction:FireServer("Buy", item.id)
				end
			)
		end
	elseif activeTab == "Loom" then
		local c = hubCard(10, 120)
		if p.loomIn == nil then
			label(
				c,
				`Coat Loom (8h overnight weave)\nCost: {p.loomCost} Embers. Rolls rare cosmetics + mutation pity.`,
				UDim2.new(0.66, 0, 0, 96),
				UDim2.fromOffset(12, 12),
				TEXT,
				14
			)
			button(
				c,
				"START\nWEAVE",
				UDim2.fromOffset(120, 64),
				UDim2.new(1, -132, 0, 28),
				Color3.fromRGB(58, 126, 158),
				function()
					MetaAction:FireServer("StartLoom")
				end
			)
		elseif p.loomIn > 0 then
			label(
				c,
				`Weaving in progress!\nReady in {fmtTime(p.loomIn)}\nTip: use Tester +1 DAY to finish now.`,
				UDim2.new(1, -24, 0, 96),
				UDim2.fromOffset(12, 12),
				ICE,
				15
			)
		else
			label(c, "Your weave is ready to collect!", UDim2.new(0.62, 0, 0, 80), UDim2.fromOffset(12, 20), AURORA, 16)
			button(c, "COLLECT", UDim2.fromOffset(124, 64), UDim2.new(1, -136, 0, 28), GOOD, function()
				MetaAction:FireServer("CollectLoom")
			end)
		end
	elseif activeTab == "Locker" then
		local hdr = label(
			hubContent,
			`Locker ({#p.items}/{p.slots}) · Reforge costs {p.reforgeCost} Embers`,
			UDim2.new(1, -8, 0, 24),
			UDim2.new(),
			ICE,
			14
		)
		hdr.LayoutOrder = 5
		for i, item in p.items do
			local c = hubCard(10 + i, 68)
			local mutText = if item.mut then ` [{string.upper(item.mut)}]` else ""
			label(
				c,
				`{item.name}{mutText}`,
				UDim2.new(0.55, 0, 0, 28),
				UDim2.fromOffset(10, 8),
				if item.mut then AURORA else TEXT,
				14
			)
			label(c, `{item.slot} · {item.rarity}`, UDim2.new(0.55, 0, 0, 22), UDim2.fromOffset(10, 38), MUTED, 12)
			button(
				c,
				"REFORGE",
				UDim2.fromOffset(92, 56),
				UDim2.new(1, -192, 0, 6),
				Color3.fromRGB(110, 56, 150),
				function()
					MetaAction:FireServer("Reforge", item.uid)
				end
			)
			button(
				c,
				if item.equipped then "ON" else "EQUIP",
				UDim2.fromOffset(88, 56),
				UDim2.new(1, -94, 0, 6),
				if item.equipped then GOOD else Color3.fromRGB(60, 100, 130),
				function()
					MetaAction:FireServer("Equip", item.uid)
				end
			)
		end
	elseif activeTab == "SwapPost" then
		local c = hubCard(10, 80)
		label(
			c,
			`Player-to-bot trading & Swap Post rerolls ({p.swapFee} Embers).`,
			UDim2.new(0.62, 0, 0, 64),
			UDim2.fromOffset(12, 8),
			TEXT,
			14
		)
		button(
			c,
			"BOT OFFER",
			UDim2.fromOffset(118, 58),
			UDim2.new(1, -128, 0, 11),
			Color3.fromRGB(145, 76, 62),
			function()
				MetaAction:FireServer("BotOffer")
			end
		)
		for i, item in p.items do
			local row = hubCard(20 + i, 68)
			label(
				row,
				`{item.name}{if item.mut then " [" .. item.mut .. "]" else ""}`,
				UDim2.new(0.62, 0, 0, 50),
				UDim2.fromOffset(12, 9),
				TEXT,
				14
			)
			button(
				row,
				"SWAP POST",
				UDim2.fromOffset(116, 56),
				UDim2.new(1, -124, 0, 6),
				Color3.fromRGB(120, 74, 145),
				function()
					MetaAction:FireServer("SwapPost", item.uid)
				end
			)
		end
	elseif activeTab == "Bulletin" then
		local w = p.weekly
		local c = hubCard(10, 128)
		label(c, `Weekly Line Bulletin (Week {w.week})`, UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 10), BRASS, 16)
		label(
			c,
			`{w.text}\nProgress: {w.progress}/{w.goal}\nReward: {w.reward}\nResets in {fmtTime(w.endsIn)}`,
			UDim2.new(1, -24, 0, 82),
			UDim2.fromOffset(12, 38),
			if w.claimed then GOOD else TEXT,
			14
		)
	elseif activeTab == "Pass" then
		local pass = p.pass
		local c = hubCard(10, 110)
		label(
			c,
			`Season Pass — Tier {pass.tier}/{pass.tiers} ({if pass.premium then "PREMIUM" else "FREE"})`,
			UDim2.new(1, -24, 0, 28),
			UDim2.fromOffset(12, 10),
			BRASS,
			16
		)
		label(
			c,
			`Next tier progress: {math.floor(pass.into * 100)}%\nCosmetic track only — never power.`,
			UDim2.new(1, -24, 0, 58),
			UDim2.fromOffset(12, 42),
			TEXT,
			14
		)
	elseif activeTab == "Shop" then
		for i, prod in p.products do
			local c = hubCard(10 + i, 68)
			label(c, `{prod.name} — {prod.robux} R$`, UDim2.new(0.65, 0, 0, 26), UDim2.fromOffset(12, 8), TEXT, 15)
			label(c, `{prod.text} (Studio stub)`, UDim2.new(0.65, 0, 0, 24), UDim2.fromOffset(12, 36), MUTED, 12)
			button(
				c,
				"STUB BUY",
				UDim2.fromOffset(108, 56),
				UDim2.new(1, -116, 0, 6),
				Color3.fromRGB(56, 130, 86),
				function()
					MetaAction:FireServer("Purchase", prod.id)
				end
			)
		end
	elseif activeTab == "Roles" then
		for i, r in p.roles do
			local c = hubCard(10 + i, 70)
			local tag = if r.unlocked then "UNLOCKED" else `Rank {r.rank}`
			label(
				c,
				`{r.id} — {tag}`,
				UDim2.new(1, -20, 0, 24),
				UDim2.fromOffset(12, 8),
				if r.unlocked then AURORA else MUTED,
				15
			)
			label(c, r.blurb, UDim2.new(1, -20, 0, 34), UDim2.fromOffset(12, 32), TEXT, 13)
		end
	end
end

function UI.applyProfile(profile: any)
	lastProf = profile
	if activeOverlay == "Hub" then
		UI.refreshHub()
	end
end

function UI.applySnapshot(snap: any)
	lastSnap = snap
	-- top bar
	local phaseText = if snap.phase == "Depot"
		then "BOARDING AT DEPOT"
		elseif snap.phase == "Travel" then `LEG {snap.leg}/{snap.legs} · {if snap.engineBroken
			then "ENGINE DOWN!"
			elseif snap.brakesCut then "BRAKES CUT!"
			else "MOVING"}`
		elseif snap.phase == "Stop" then `STOP: {snap.station}`
		elseif snap.phase == "Hearing" then "STATION HEARING"
		else `VOYAGE OVER — {snap.winner or "?"} WIN`
	phaseLabel.Text = phaseText
	timerLabel.Text = if snap.phaseLeft and snap.phaseLeft > 0
		then fmtTime(snap.phaseLeft)
		else `{math.floor((snap.legProgress or 0) * 100)}%`
	legBar.Size = UDim2.fromScale(math.clamp(snap.legProgress or 0, 0, 1), 1)

	local fire = meters.fire
	fire.fill.Size = UDim2.fromScale(math.clamp(snap.firebox / 100, 0, 1), 1)
	fire.val.Text = `FIRE {math.floor(snap.firebox)}`
	local coal = meters.coal
	coal.fill.Size = UDim2.fromScale(math.clamp(snap.coalStock / 100, 0, 1), 1)
	coal.val.Text = `COAL {math.floor(snap.coalStock)}`
	local warm = meters.warm
	warm.fill.Size = UDim2.fromScale(math.clamp(snap.warmth / 100, 0, 1), 1)
	warm.val.Text = `HEAT {math.floor(snap.warmth)}`
	local food = meters.food
	food.fill.Size = UDim2.fromScale(math.clamp(snap.food / 100, 0, 1), 1)
	food.val.Text = `FOOD {math.floor(snap.food)}`
	local freeze = meters.freeze
	freeze.fill.Size = UDim2.fromScale(math.clamp(snap.freeze / (snap.freezeLimit or 40), 0, 1), 1)
	freeze.val.Text = `FROST {math.floor(snap.freeze)}/{snap.freezeLimit or 40}`

	local badges = {}
	if snap.aurora then
		table.insert(badges, "AURORA NIGHT (Bonus Clues + 3x Mut)")
	end
	if snap.blizzard then
		table.insert(badges, "BLIZZARD")
	end
	if snap.rookie then
		table.insert(badges, "ROOKIE SHIELD")
	end
	if snap.route == "Junction" then
		table.insert(badges, `JUNCTION: {snap.branch}`)
	end
	if (snap.bondPct or 0) > 0 then
		table.insert(badges, `CREW BOND +{snap.bondPct}%`)
	end
	if snap.poisoned then
		table.insert(badges, "POISON IN STEW!")
	end
	statusBadges.Text = table.concat(badges, "  ·  ")

	-- me / controls
	local me = snap.me
	if me then
		local team = if me.traitor then " · TRAITOR" else ""
		local st = if me.status ~= "Active" then ` ({me.status})` elseif me.mutineer then " (MUTINEER)" else ""
		roleLabel.Text = `  {me.role}{team}{st}\n  {me.roleAbility}`
		abilityBtn.Text = if me.abilityLeft > 0 then `CD\n{math.ceil(me.abilityLeft)}s` else `{me.roleAbility}\n(Q)`
		strikeBtn.Text = if me.disarmedLeft > 0 then `DISARM\n{math.ceil(me.disarmedLeft)}s` else "STRIKE\n(F)"
		traitorBar.Visible = me.traitor == true and me.status == "Active"
		if traitorBar.Visible then
			local sabTxt = if me.sabotageLeft > 0 then `{math.ceil(me.sabotageLeft)}s` else nil
			sabEngineBtn.Text = sabTxt or "SAB\nENG"
			sabBrakesBtn.Text = sabTxt or "CUT\nBRK"
			poisonBtn.Text = sabTxt or "POISON\nSTEW"
			snapBtn.Text = if me.snapLeft > 0 then `SNAP\n{math.ceil(me.snapLeft)}s` else "COLD\nSNAP"
		end
	end
	clueChip.Text = `CREW & CLUES ({#(snap.clues or {})})`

	-- hearing overlay
	hearingFrame.Visible = snap.phase == "Hearing"
	if hearingFrame.Visible then
		hearingInfo.Text =
			`Ends in {fmtTime(snap.phaseLeft or 0)} · Your vote: {snap.myVote or "none"} · Skip votes: {snap.skipVotes or 0}`
		clearContent(hearingList)
		button(hearingList, `SKIP ({snap.skipVotes or 0})`, UDim2.fromOffset(100, 62), UDim2.new(), CARD, function()
			Action:FireServer("Vote", "skip")
		end)
		for _, c in snap.crew or {} do
			if c.status == "Active" then
				button(
					hearingList,
					`{c.name} ({c.coat})\nVotes: {c.votes or 0}`,
					UDim2.fromOffset(100, 62),
					UDim2.new(),
					if snap.myVote == c.id then Color3.fromRGB(145, 62, 52) else Color3.fromRGB(64, 48, 56),
					function()
						Action:FireServer("Vote", c.id)
					end
				)
			end
		end
	end

	-- results overlay
	resultsFrame.Visible = snap.phase == "Ended"
	if resultsFrame.Visible then
		local r = snap.result
		if r then
			local dropText = if r.drop
				then `\nDrop: {r.drop.name}{if r.drop.mut then " [" .. r.drop.mut .. "]" else ""}`
				else ""
			resultsBody.Text =
				`{snap.winner or "?"} WIN!\n{snap.endReason or ""}\n\n+{r.xp} XP · +{r.embers} Embers (Bond x{string.format(
					"%.1f",
					r.bond
				)}){dropText}\nRank {r.rank} · Next: {r.nextUnlock}`
			resultsBar.Size = UDim2.fromScale(math.clamp(r.progress or 0, 0, 1), 1)
		else
			resultsBody.Text = `{snap.winner or "?"} WIN!\n{snap.endReason or ""}`
		end
		resultsTimer.Text = `Next voyage departs in {math.ceil(snap.phaseLeft or 0)}s`
	end

	if activeOverlay == "Manifest" then
		UI.refreshManifest()
	end
end

function UI.init()
	local playerGui = player:WaitForChild("PlayerGui", 10)
	if not playerGui then
		return
	end
	local existing = playerGui:FindFirstChild("FrostlineUI")
	if existing then
		existing:Destroy()
	end
	gui = Instance.new("ScreenGui")
	gui.Name = "FrostlineUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	buildTopHud()
	buildControls()
	buildOverlays()

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if toastLabel.Visible and now >= toastUntil then
			toastLabel.Visible = false
		end
		if announceBanner.Visible and now >= announceUntil then
			announceBanner.Visible = false
		end
	end)
end

return UI
