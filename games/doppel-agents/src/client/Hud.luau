--!strict
-- Mobile-first HUD, Safehouse drawer, Results overlay and Studio-only Tester Panel.
-- All buttons in the thumb cluster are >= 56 px; every label is legible on phone screens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Looks = require(Shared.Sim.Looks)
local Maps = require(Shared.Sim.Maps)

export type Callbacks = {
	onAction: () -> (),
	onSprintToggle: (boolean) -> (),
	onGadget: (string) -> (),
	onLoud: () -> (),
	onMeta: ({ [string]: any }) -> (),
	onTrade: ({ [string]: any }) -> (),
	onTester: ({ [string]: any }) -> (),
}

local Hud = {}

local COLORS = {
	bg = Color3.fromRGB(16, 18, 24),
	panel = Color3.fromRGB(24, 28, 38),
	gold = Color3.fromRGB(238, 192, 74),
	teal = Color3.fromRGB(78, 214, 178),
	red = Color3.fromRGB(232, 72, 72),
	amber = Color3.fromRGB(242, 162, 58),
	blue = Color3.fromRGB(98, 188, 248),
	text = Color3.fromRGB(242, 244, 248),
	muted = Color3.fromRGB(158, 166, 182),
}

local function formatTime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	local rem = s % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%d:%02d", m, rem)
end

local function makeCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function makeStroke(parent: Instance, color: Color3, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1.5
	stroke.Transparency = 0.25
	stroke.Parent = parent
end

local function makeFrame(parent: Instance, name: string, size: UDim2, pos: UDim2, bg: Color3, alpha: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = pos
	frame.BackgroundColor3 = bg
	frame.BackgroundTransparency = alpha or 0.14
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

local function makeLabel(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	fontSize: number,
	color: Color3?,
	align: Enum.TextXAlignment?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = pos
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = fontSize
	label.TextColor3 = color or COLORS.text
	label.TextXAlignment = align or Enum.TextXAlignment.Left
	label.Text = text
	label.Parent = parent
	return label
end

local function makeButton(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	bg: Color3,
	fontSize: number?
): TextButton
	local button = Instance.new("TextButton")
	button.Size = size
	button.Position = pos
	button.BackgroundColor3 = bg
	button.BackgroundTransparency = 0.08
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = fontSize or 14
	button.TextColor3 = COLORS.text
	button.Text = text
	button.AutoButtonColor = true
	button.Parent = parent
	makeCorner(button, 10)
	return button
end

function Hud.create(playerGui: PlayerGui, callbacks: Callbacks)
	local gui = Instance.new("ScreenGui")
	gui.Name = "DoppelHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local sprintActive = false
	local latestProfile: any = nil
	local latestTrade: any = nil
	local activeTab = "Wardrobe"
	local toastUntil = 0

	-- TOP BAR ------------------------------------------------------------------
	local topBar = makeFrame(gui, "TopBar", UDim2.new(1, -24, 0, 56), UDim2.fromOffset(12, 16), COLORS.bg, 0.2)
	makeCorner(topBar, 12)
	makeStroke(topBar, COLORS.gold, 1)

	local phaseLabel =
		makeLabel(topBar, "INFILTRATE · 6:00", UDim2.fromOffset(210, 24), UDim2.fromOffset(14, 6), 15, COLORS.gold)
	local intelLabel = makeLabel(
		topBar,
		"INTEL 0/2 · VAULT 0/9",
		UDim2.fromOffset(240, 20),
		UDim2.fromOffset(14, 30),
		12,
		COLORS.teal
	)

	local rankLabel = makeLabel(
		topBar,
		"R1 · 0%",
		UDim2.fromOffset(170, 20),
		UDim2.new(0.5, -85, 0, 8),
		13,
		COLORS.text,
		Enum.TextXAlignment.Center
	)
	local xpBg =
		makeFrame(topBar, "XpBg", UDim2.fromOffset(150, 10), UDim2.new(0.5, -75, 0, 33), Color3.fromRGB(46, 52, 68), 0)
	makeCorner(xpBg, 5)
	local xpFill = makeFrame(xpBg, "XpFill", UDim2.fromScale(0, 1), UDim2.fromOffset(0, 0), COLORS.gold, 0)
	makeCorner(xpFill, 5)

	local galaBadge =
		makeFrame(topBar, "GalaBadge", UDim2.fromOffset(90, 26), UDim2.new(1, -268, 0, 15), COLORS.gold, 0.1)
	makeCorner(galaBadge, 13)
	galaBadge.Visible = false
	makeLabel(
		galaBadge,
		"★ GALA",
		UDim2.fromScale(1, 1),
		UDim2.fromOffset(0, 0),
		12,
		Color3.fromRGB(26, 20, 8),
		Enum.TextXAlignment.Center
	)

	local menuButton = makeButton(topBar, "HUB", UDim2.fromOffset(74, 42), UDim2.new(1, -84, 0, 7), COLORS.panel, 13)
	makeStroke(menuButton, COLORS.teal, 1.2)

	local testerButton =
		makeButton(topBar, "F2", UDim2.fromOffset(56, 42), UDim2.new(1, -148, 0, 7), Color3.fromRGB(72, 54, 110), 13)
	testerButton.Visible = RunService:IsStudio()

	-- TOAST BANNER -------------------------------------------------------------
	local toastFrame = makeFrame(gui, "Toast", UDim2.new(0.9, 0, 0, 40), UDim2.new(0.5, 0, 0, 80), COLORS.bg, 0.12)
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	local toastLimit = Instance.new("UISizeConstraint")
	toastLimit.MaxSize = Vector2.new(440, 44)
	toastLimit.Parent = toastFrame
	makeCorner(toastFrame, 10)
	makeStroke(toastFrame, COLORS.gold, 1.5)
	toastFrame.Visible = false
	local toastLabel = makeLabel(
		toastFrame,
		"",
		UDim2.new(1, -20, 1, 0),
		UDim2.fromOffset(10, 0),
		14,
		COLORS.gold,
		Enum.TextXAlignment.Center
	)

	-- BOTTOM-LEFT STATUS -------------------------------------------------------
	local statusBox = makeFrame(gui, "StatusBox", UDim2.fromOffset(224, 98), UDim2.new(0, 14, 1, -112), COLORS.bg, 0.2)
	makeCorner(statusBox, 12)
	makeStroke(statusBox, Color3.fromRGB(70, 78, 98), 1)

	local roleLabel =
		makeLabel(statusBox, "GUEST · PUBLIC", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 8), 13, COLORS.teal)
	makeLabel(statusBox, "HEAT", UDim2.fromOffset(46, 18), UDim2.fromOffset(12, 34), 11, COLORS.muted)
	local heatBg = makeFrame(
		statusBox,
		"HeatBg",
		UDim2.new(1, -72, 0, 12),
		UDim2.fromOffset(58, 37),
		Color3.fromRGB(44, 50, 62),
		0
	)
	makeCorner(heatBg, 6)
	local heatFill = makeFrame(heatBg, "HeatFill", UDim2.fromScale(0, 1), UDim2.fromOffset(0, 0), COLORS.teal, 0)
	makeCorner(heatFill, 6)

	makeLabel(statusBox, "HP", UDim2.fromOffset(46, 18), UDim2.fromOffset(12, 58), 11, COLORS.muted)
	local hpBg =
		makeFrame(statusBox, "HpBg", UDim2.new(1, -72, 0, 12), UDim2.fromOffset(58, 61), Color3.fromRGB(44, 50, 62), 0)
	makeCorner(hpBg, 6)
	local hpFill =
		makeFrame(hpBg, "HpFill", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), Color3.fromRGB(92, 220, 132), 0)
	makeCorner(hpFill, 6)

	local hintLabel = makeLabel(
		statusBox,
		"Move near an NPC to copy look",
		UDim2.new(1, -20, 0, 16),
		UDim2.fromOffset(12, 78),
		11,
		COLORS.muted
	)

	-- BOTTOM-RIGHT THUMB CLUSTER (every button >= 56 px) -----------------------
	local cluster =
		makeFrame(gui, "ThumbCluster", UDim2.fromOffset(290, 198), UDim2.new(1, -304, 1, -212), COLORS.bg, 1)

	local actButton = makeButton(
		cluster,
		"COPY LOOK",
		UDim2.fromOffset(138, 68),
		UDim2.new(1, -138, 1, -68),
		Color3.fromRGB(48, 138, 118),
		15
	)
	makeStroke(actButton, COLORS.teal, 2)
	local channelBar = makeFrame(actButton, "Channel", UDim2.fromOffset(0, 6), UDim2.new(0, 0, 1, -6), COLORS.gold, 0)
	makeCorner(channelBar, 3)

	local sprintButton =
		makeButton(cluster, "WALK", UDim2.fromOffset(72, 60), UDim2.new(1, -218, 1, -64), COLORS.panel, 12)
	local loudButton = makeButton(
		cluster,
		"LOUD",
		UDim2.fromOffset(62, 60),
		UDim2.new(1, -288, 1, -64),
		Color3.fromRGB(152, 46, 46),
		12
	)

	local gadgetButtons: { [string]: TextButton } = {}
	local gadgetShort: { [string]: string } = { tranq = "TRANQ", decoy = "DECOY", tripwire = "WIRE", emp = "EMP" }
	for index, gId in Config.GadgetOrder do
		local x = (index - 1) * 72
		local button = makeButton(
			cluster,
			gadgetShort[gId],
			UDim2.fromOffset(64, 60),
			UDim2.new(0, x + 4, 1, -138),
			COLORS.panel,
			11
		)
		makeStroke(button, COLORS.blue, 1)
		gadgetButtons[gId] = button
		button.Activated:Connect(function()
			callbacks.onGadget(gId)
		end)
	end

	actButton.Activated:Connect(function()
		callbacks.onAction()
	end)
	sprintButton.Activated:Connect(function()
		sprintActive = not sprintActive
		sprintButton.Text = if sprintActive then "SPRINT" else "WALK"
		sprintButton.BackgroundColor3 = if sprintActive then COLORS.amber else COLORS.panel
		callbacks.onSprintToggle(sprintActive)
	end)
	loudButton.Activated:Connect(function()
		callbacks.onLoud()
	end)

	-- SAFEHOUSE DRAWER ---------------------------------------------------------
	local drawer =
		makeFrame(gui, "SafehouseDrawer", UDim2.fromScale(0.94, 0.82), UDim2.fromScale(0.5, 0.5), COLORS.bg, 0.06)
	drawer.AnchorPoint = Vector2.new(0.5, 0.5)
	local drawerLimit = Instance.new("UISizeConstraint")
	drawerLimit.MaxSize = Vector2.new(580, 420)
	drawerLimit.Parent = drawer
	makeCorner(drawer, 16)
	makeStroke(drawer, COLORS.gold, 1.5)
	drawer.Visible = false

	local drawerTitle =
		makeLabel(drawer, "SAFEHOUSE", UDim2.fromOffset(200, 32), UDim2.fromOffset(18, 12), 18, COLORS.gold)
	local credLabel = makeLabel(
		drawer,
		"150 CRED",
		UDim2.fromOffset(180, 28),
		UDim2.new(1, -240, 0, 14),
		15,
		COLORS.teal,
		Enum.TextXAlignment.Right
	)
	local closeDrawer = makeButton(drawer, "X", UDim2.fromOffset(42, 34), UDim2.new(1, -54, 0, 10), COLORS.red, 14)

	local tabRow = makeFrame(drawer, "Tabs", UDim2.new(1, -24, 0, 36), UDim2.fromOffset(12, 50), COLORS.panel, 1)
	local tabs = { "Wardrobe", "Tailor", "Rack", "Trade", "Agents", "Weekly", "Maps", "Shop" }
	local tabButtons: { [string]: TextButton } = {}

	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.Size = UDim2.new(1, -24, 1, -104)
	content.Position = UDim2.fromOffset(12, 92)
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.ScrollBarThickness = 6
	content.CanvasSize = UDim2.fromOffset(0, 0)
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.Parent = drawer

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = content

	local function clearContent()
		for _, child in content:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
	end

	local function addRow(
		title: string,
		subtitle: string,
		buttonText: string?,
		buttonColor: Color3?,
		onClick: (() -> ())?
	)
		local row = makeFrame(content, "Row", UDim2.new(1, -10, 0, 56), UDim2.fromOffset(0, 0), COLORS.panel, 0.1)
		makeCorner(row, 10)
		makeLabel(row, title, UDim2.new(1, -145, 0, 22), UDim2.fromOffset(12, 8), 14, COLORS.text)
		makeLabel(row, subtitle, UDim2.new(1, -145, 0, 20), UDim2.fromOffset(12, 30), 12, COLORS.muted)
		if buttonText and onClick then
			local button = makeButton(
				row,
				buttonText,
				UDim2.fromOffset(118, 40),
				UDim2.new(1, -128, 0, 8),
				buttonColor or COLORS.teal,
				12
			)
			button.Activated:Connect(function()
				onClick()
			end)
		end
	end

	local renderDrawer: () -> ()

	for index, tabName in tabs do
		local button = makeButton(
			tabRow,
			tabName,
			UDim2.new(1 / #tabs, -3, 1, 0),
			UDim2.fromScale((index - 1) / #tabs, 0),
			COLORS.panel,
			10
		)
		tabButtons[tabName] = button
		button.Activated:Connect(function()
			activeTab = tabName
			renderDrawer()
		end)
	end

	renderDrawer = function()
		if not latestProfile then
			return
		end
		drawerTitle.Text = "SAFEHOUSE · " .. activeTab:upper()
		credLabel.Text = string.format("%d CRED", latestProfile.cred)
		for name, button in tabButtons do
			button.BackgroundColor3 = if name == activeTab then COLORS.gold else COLORS.panel
			button.TextColor3 = if name == activeTab then Color3.fromRGB(22, 20, 14) else COLORS.text
		end
		clearContent()

		if activeTab == "Wardrobe" then
			addRow(
				string.format("Mutation Pity: %d / %d", latestProfile.pity, latestProfile.pityMax),
				"Copy NPC looks during heists to pull rare mutations (3x during Gala Night!)."
			)
			for _, outfit in latestProfile.outfits do
				local item = Looks.catalogItem(outfit.base)
				local name = if item then item.name else outfit.base
				local mut = if outfit.mutation then " ★ " .. outfit.mutation:upper() else ""
				local equipped = outfit.uid == latestProfile.equipped
				addRow(
					name .. mut,
					if equipped then "Equipped (shown in Safehouse & on exposure)" else "UID " .. outfit.uid,
					if equipped then "EQUIPPED" else "EQUIP",
					if equipped then COLORS.panel else COLORS.teal,
					function()
						callbacks.onMeta({ action = "equip", uid = outfit.uid })
					end
				)
			end
		elseif activeTab == "Tailor" then
			local merchant = latestProfile.merchant
			addRow("Rotating Stock", "Refreshes in " .. formatTime(merchant.left))
			for _, offer in merchant.offers do
				local item = Looks.catalogItem(offer.base)
				local name = (if item then item.name else offer.base)
					.. (if offer.mutation then " ★ " .. offer.mutation:upper() else "")
				local sold = table.find(merchant.bought, offer.id) ~= nil
				addRow(
					name,
					string.format("%d Cred", offer.price),
					if sold then "SOLD" else "BUY",
					if sold then COLORS.panel else COLORS.gold,
					function()
						callbacks.onMeta({ action = "buyOffer", offerId = offer.id })
					end
				)
			end
		elseif activeTab == "Rack" then
			addRow(
				string.format("Decrypt Rack (%d / %d slots)", #latestProfile.rack, latestProfile.rackSlots),
				"Overnight timers reward Cred & outfits.",
				"COLLECT",
				COLORS.teal,
				function()
					callbacks.onMeta({ action = "collectDrives" })
				end
			)
			for _, drive in latestProfile.rack do
				local left = drive.readyAt - latestProfile.now
				addRow(
					string.format("Encrypted Drive Tier %d", drive.tier),
					if left <= 0 then "READY TO COLLECT!" else "Decrypting: " .. formatTime(left)
				)
			end
			if latestProfile.rackSlots < Config.Economy.MaxRackSlots then
				addRow(
					"Extra Rack Slot",
					string.format("%d Cred", Config.Economy.ExtraRackSlotCost),
					"BUY SLOT",
					COLORS.blue,
					function()
						callbacks.onMeta({ action = "buyRackSlot" })
					end
				)
			end
		elseif activeTab == "Trade" then
			if latestTrade and latestTrade.active then
				addRow(
					"Trading with " .. latestTrade.partnerName,
					string.format("Your offers: %d  |  Their offers: %d", #latestTrade.myOffer, #latestTrade.otherOffer),
					"CANCEL",
					COLORS.red,
					function()
						callbacks.onTrade({ action = "cancel" })
					end
				)
				addRow(
					"Step 1: Lock Offer",
					if latestTrade.myLocked then "Locked!" else "Lock to review before swapping.",
					if latestTrade.myLocked then "LOCKED" else "LOCK",
					COLORS.amber,
					function()
						callbacks.onTrade({ action = "lock" })
					end
				)
				addRow(
					"Step 2: Confirm Swap",
					if latestTrade.otherLocked then "Partner locked. Ready!" else "Waiting on partner lock.",
					"CONFIRM",
					COLORS.teal,
					function()
						callbacks.onTrade({ action = "confirm" })
					end
				)
				for _, outfit in latestProfile.outfits do
					if outfit.base ~= "trench" and outfit.base ~= "noir" then
						local selected = table.find(latestTrade.myOffer, outfit.uid) ~= nil
						addRow(
							outfit.base .. (if outfit.mutation then " ★ " .. outfit.mutation:upper() else ""),
							if selected then "In your offer" else "Tap to offer",
							if selected then "REMOVE" else "OFFER",
							if selected then COLORS.red else COLORS.blue,
							function()
								local nextOffer = table.clone(latestTrade.myOffer)
								local found = table.find(nextOffer, outfit.uid)
								if found then
									table.remove(nextOffer, found)
								else
									table.insert(nextOffer, outfit.uid)
								end
								callbacks.onTrade({ action = "setOffer", uids = nextOffer })
							end
						)
					end
				end
			else
				addRow(
					"Bot Fence Trade",
					"Always-available solo trade partner for testing & swapping outfits.",
					"TRADE FENCE",
					COLORS.gold,
					function()
						callbacks.onTrade({ action = "startFence" })
					end
				)
			end
		elseif activeTab == "Agents" then
			for _, agent in Config.Agents do
				local unlocked = latestProfile.rank >= agent.unlockRank and latestProfile.accountDay >= agent.unlockDay
				local equipped = latestProfile.agent == agent.id
				addRow(
					agent.name
						.. (
							if unlocked
								then ""
								else string.format(" (Rank %d / Day %d)", agent.unlockRank, agent.unlockDay)
						),
					agent.blurb,
					if equipped then "ACTIVE" elseif unlocked then "SELECT" else "LOCKED",
					if equipped then COLORS.gold elseif unlocked then COLORS.teal else COLORS.panel,
					function()
						callbacks.onMeta({ action = "selectAgent", agentId = agent.id })
					end
				)
			end
		elseif activeTab == "Weekly" then
			local w = latestProfile.weekly
			local done = w.progress >= w.target
			addRow(
				w.name,
				string.format("Progress: %d / %d  ·  Resets in %s", w.progress, w.target, formatTime(w.left)),
				if w.claimed then "CLAIMED" elseif done then "CLAIM" else "ACTIVE",
				if done and not w.claimed then COLORS.gold else COLORS.panel,
				function()
					callbacks.onMeta({ action = "claimWeekly" })
				end
			)
			addRow(
				if latestProfile.gala then "GALA NIGHT ACTIVE!" else "Next Gala Night",
				if latestProfile.gala
					then "Bonus Vault + 3x mutations · Ends in " .. formatTime(latestProfile.galaLeft)
					else "Starts in " .. formatTime(latestProfile.galaIn)
			)
		elseif activeTab == "Maps" then
			for _, mapDef in Maps.List do
				local unlocked = latestProfile.accountDay >= mapDef.unlockDay
				addRow(
					mapDef.name .. (if unlocked then "" else string.format(" (Day %d Layer)", mapDef.unlockDay)),
					mapDef.blurb,
					if unlocked then "DEPLOY" else "LOCKED",
					if unlocked then COLORS.teal else COLORS.panel,
					function()
						callbacks.onMeta({ action = "selectMap", mapId = mapDef.id })
					end
				)
			end
		elseif activeTab == "Shop" then
			addRow("Cosmetics & Convenience Only", "Studio purchases are stubbed with zero charge.")
			for _, product in Config.Monetization.Products do
				local owned = table.find(latestProfile.purchases, product.id) ~= nil
				addRow(
					product.name,
					string.format("%d Robux (stub)", product.robux),
					if owned then "OWNED" else "UNLOCK",
					if owned then COLORS.panel else COLORS.gold,
					function()
						callbacks.onMeta({ action = "stubPurchase", productId = product.id })
					end
				)
			end
		end
	end

	menuButton.Activated:Connect(function()
		drawer.Visible = not drawer.Visible
		if drawer.Visible then
			renderDrawer()
		end
	end)
	closeDrawer.Activated:Connect(function()
		drawer.Visible = false
	end)

	-- RESULTS OVERLAY ----------------------------------------------------------
	local resultsFrame =
		makeFrame(gui, "Results", UDim2.fromScale(0.88, 0.52), UDim2.fromScale(0.5, 0.5), COLORS.bg, 0.06)
	resultsFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	local resultsLimit = Instance.new("UISizeConstraint")
	resultsLimit.MaxSize = Vector2.new(400, 240)
	resultsLimit.Parent = resultsFrame
	makeCorner(resultsFrame, 16)
	makeStroke(resultsFrame, COLORS.gold, 2)
	resultsFrame.Visible = false
	local resultsTitle = makeLabel(
		resultsFrame,
		"HEIST COMPLETE",
		UDim2.new(1, -24, 0, 32),
		UDim2.fromOffset(12, 14),
		20,
		COLORS.gold,
		Enum.TextXAlignment.Center
	)
	local resultsBody = makeLabel(
		resultsFrame,
		"",
		UDim2.new(1, -30, 0, 100),
		UDim2.fromOffset(15, 56),
		14,
		COLORS.text,
		Enum.TextXAlignment.Center
	)
	resultsBody.TextWrapped = true
	local resultsClose =
		makeButton(resultsFrame, "OK", UDim2.fromOffset(120, 44), UDim2.new(0.5, -60, 1, -56), COLORS.teal, 14)
	resultsClose.Activated:Connect(function()
		resultsFrame.Visible = false
	end)

	-- TESTER PANEL (Studio only) -----------------------------------------------
	local testerFrame =
		makeFrame(gui, "TesterPanel", UDim2.new(0, 236, 1, -104), UDim2.new(1, -248, 0, 80), COLORS.bg, 0.08)
	makeCorner(testerFrame, 12)
	makeStroke(testerFrame, Color3.fromRGB(165, 120, 255), 1.5)
	testerFrame.Visible = false

	makeLabel(
		testerFrame,
		"STUDIO TESTER (F2)",
		UDim2.new(1, -20, 0, 28),
		UDim2.fromOffset(12, 6),
		13,
		Color3.fromRGB(195, 160, 255)
	)
	local testerScroll = Instance.new("ScrollingFrame")
	testerScroll.Size = UDim2.new(1, -16, 1, -44)
	testerScroll.Position = UDim2.fromOffset(8, 36)
	testerScroll.BackgroundTransparency = 1
	testerScroll.BorderSizePixel = 0
	testerScroll.ScrollBarThickness = 5
	testerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	testerScroll.Parent = testerFrame
	local testerLayout = Instance.new("UIListLayout")
	testerLayout.Padding = UDim.new(0, 6)
	testerLayout.Parent = testerScroll

	local testerActions = {
		{ label = "Time +1 Hour", payload = { action = "skipTime", seconds = 3600 } },
		{ label = "Time +1 Day", payload = { action = "skipTime", seconds = 86400 } },
		{ label = "Time +7 Days", payload = { action = "skipTime", seconds = 604800 } },
		{ label = "Grant +1000 Cred", payload = { action = "grantCred", amount = 1000 } },
		{ label = "Grant Encrypted Drive", payload = { action = "grantDrive" } },
		{ label = "Grant Mutated Outfit", payload = { action = "grantOutfit" } },
		{ label = "Grant +1 Rank XP", payload = { action = "grantXp" } },
		{ label = "Jump: Rank 3 (Tripwire)", payload = { action = "jumpStage", stage = "rank3" } },
		{ label = "Jump: Rank 5 (EMP)", payload = { action = "jumpStage", stage = "rank5" } },
		{ label = "Jump: Day 4 (Map + Moth)", payload = { action = "jumpStage", stage = "day4" } },
		{ label = "Trigger Gala Night", payload = { action = "triggerGala" } },
		{ label = "Trigger Blackout", payload = { action = "triggerBlackout" } },
		{ label = "Trigger Gala Toast", payload = { action = "triggerToast" } },
		{ label = "Open Main Vault", payload = { action = "openVault" } },
		{ label = "Switch Map", payload = { action = "switchMap" } },
		{ label = "Spawn Bot Spy", payload = { action = "spawnBot" } },
		{ label = "Remove Bot Spy", payload = { action = "removeBot" } },
		{ label = "End Heist -> Results", payload = { action = "endHeist" } },
		{ label = "Simulate Leave & Rejoin", payload = { action = "rejoin" } },
		{ label = "Reset Profile", payload = { action = "resetProfile" } },
	}
	for _, entry in testerActions do
		local button =
			makeButton(testerScroll, entry.label, UDim2.new(1, -10, 0, 34), UDim2.fromOffset(0, 0), COLORS.panel, 12)
		button.Activated:Connect(function()
			callbacks.onTester(entry.payload)
		end)
	end

	local function toggleTester()
		if RunService:IsStudio() then
			testerFrame.Visible = not testerFrame.Visible
		end
	end
	testerButton.Activated:Connect(toggleTester)

	return {
		toggleTester = toggleTester,
		toggleDrawer = function()
			drawer.Visible = not drawer.Visible
			if drawer.Visible then
				renderDrawer()
			end
		end,
		updateState = function(state: any)
			local phaseText = state.phase:upper()
			phaseLabel.Text =
				string.format("%s · %s · %s", phaseText, formatTime(state.phaseLeft or 0), state.mapName or "")
			intelLabel.Text = string.format(
				"INTEL %d/2 · VAULT %d/%d",
				state.intel or 0,
				state.banked or 0,
				state.vaultThreshold or 9
			)
			galaBadge.Visible = state.gala == true

			local heat = math.clamp((state.heat or 0) / 100, 0, 1)
			heatFill.Size = UDim2.fromScale(heat, 1)
			heatFill.BackgroundColor3 = if (state.exposed or 0) > 0
				then COLORS.red
				elseif heat > 0.65 then COLORS.amber
				else COLORS.teal

			hpFill.Size = UDim2.fromScale(math.clamp((state.health or 100) / 100, 0, 1), 1)

			local zoneTag = string.upper(tostring(state.zone or "public"))
			local roleTag = string.upper(tostring(state.role or "guest"))
			if state.trespassing then
				roleLabel.Text = string.format("%s · %s ⚠ TRESPASS", roleTag, zoneTag)
				roleLabel.TextColor3 = COLORS.red
			else
				roleLabel.Text = string.format("%s · %s", roleTag, state.roomName or zoneTag)
				roleLabel.TextColor3 = COLORS.teal
			end

			actButton.Text = state.prompt or "ACT"
			hintLabel.Text = state.promptHint or ""

			local channelFrac = if state.channel then math.clamp(1 - (state.channelLeft or 0) / 3, 0.1, 1) else 0
			channelBar.Size = UDim2.new(channelFrac, 0, 0, 6)

			local cooldowns = state.cooldowns or {}
			for gId, button in gadgetButtons do
				local cd = cooldowns[gId] or 0
				button.Text = if cd > 0 then string.format("%s\n%.0fs", gadgetShort[gId], cd) else gadgetShort[gId]
				button.BackgroundColor3 = if cd > 0 then Color3.fromRGB(36, 40, 50) else COLORS.panel
			end
		end,
		updateProfile = function(profile: any)
			latestProfile = profile
			rankLabel.Text = string.format(
				"R%d · %d%% -> %s",
				profile.rank,
				math.floor((profile.progress or 0) * 100),
				profile.nextUnlock.name
			)
			xpFill.Size = UDim2.fromScale(math.clamp(profile.progress or 0, 0, 1), 1)
			if drawer.Visible then
				renderDrawer()
			end
		end,
		updateTrade = function(tradeState: any)
			latestTrade = tradeState
			if drawer.Visible and activeTab == "Trade" then
				renderDrawer()
			end
		end,
		showToast = function(text: string, colorRgb: { number }?)
			toastLabel.Text = text
			toastLabel.TextColor3 = if colorRgb
				then Color3.fromRGB(colorRgb[1] * 255, colorRgb[2] * 255, colorRgb[3] * 255)
				else COLORS.gold
			toastFrame.Visible = true
			toastUntil = os.clock() + 4.2
		end,
		showResults = function(results: any)
			resultsTitle.Text = if results.won then "EXTRACTED · VICTORY!" else "HEIST COMPLETE"
			local driveLine = if results.drive
				then string.format("\n+ Encrypted Drive (Tier %d) sent to Rack!", results.drive.tier)
				else ""
			resultsBody.Text = string.format(
				"Winner: %s\n+%d Cred  ·  +%d XP\nRank %d (%d%% to %s)%s",
				results.winner or "None",
				results.cred or 0,
				results.xp or 0,
				results.rank or 1,
				math.floor((results.progress or 0) * 100),
				results.nextUnlock.name,
				driveLine
			)
			resultsFrame.Visible = true
		end,
		step = function()
			if toastFrame.Visible and os.clock() >= toastUntil then
				toastFrame.Visible = false
			end
		end,
	}
end

return Hud
