--!strict
-- Hub drawer: Classes, Gear/Maps, Cart & Crates (merchant, overnight crates,
-- weekly challenges, trophy shelf, cosmetic store stubs), Skin Trading
-- (Rummage Bot + live player trades) and Private-Server Modifiers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10)) :: any
local Net = require(Shared:WaitForChild("Net", 10))

local Theme = require(script.Parent.Theme)
local Effects = require(script.Parent.Effects)

local Panels = {}

local panelFrame: Frame? = nil
local scroll: ScrollingFrame? = nil
local statusLabel: TextLabel? = nil
local tabButtons: { [string]: TextButton } = {}
local currentTab = "Classes"
local latestState: any = nil
local selectedGive = ""
local selectedAsk = ""

local TABS = { "Classes", "Gear", "Shop", "Trade", "Rules" }

local function clearScroll()
	local sc = scroll
	if sc == nil then
		return
	end
	for _, ch in sc:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
end

local function invoke(action: string, payload: any?)
	task.spawn(function()
		local ok, res = pcall(function()
			return Net.Request:InvokeServer(action, payload)
		end)
		if not ok then
			Effects.toast("Request failed", Theme.Red)
			return
		end
		if type(res) == "table" then
			if res.state then
				latestState = res.state
			end
			if res.message and res.message ~= "" then
				if statusLabel then
					statusLabel.Text = res.message
					statusLabel.TextColor3 = if res.ok then Theme.Green else Theme.Red
				end
				Effects.toast(res.message, if res.ok then Theme.Green else Theme.Red)
			end
			Panels.render()
		end
	end)
end

local function sectionTitle(parent: Instance, text: string, order: number)
	local l = Theme.label(parent, text, 15, Theme.Accent, Theme.TitleFont, Enum.TextXAlignment.Left)
	l.Size = UDim2.new(1, -4, 0, 26)
	l.LayoutOrder = order
	return l
end

local function rowCard(parent: Instance, height: number, order: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -6, 0, height)
	f.BackgroundColor3 = Theme.Card
	f.BorderSizePixel = 0
	f.LayoutOrder = order
	Theme.corner(f, 10)
	Theme.stroke(f, Theme.Stroke, 1, 0.55)
	Theme.pad(f, 8)
	f.Parent = parent
	return f
end

local function renderClasses(sc: ScrollingFrame, st: any)
	local p = st.profile
	local order = 1
	sectionTitle(sc, "Prop Classes (your level: " .. tostring(p.level) .. ")", order)
	order += 1
	for _, cls in Config.Classes do
		local owned = p.classes[cls.id] == true
		local equipped = p.class == cls.id
		local card = rowCard(sc, 70, order)
		order += 1
		local name =
			Theme.label(card, string.format("%s  (%ds cd)", cls.name, cls.cooldown), 15, Theme.Text, Theme.TitleFont)
		name.Size = UDim2.new(0.65, 0, 0, 22)
		local desc = Theme.label(card, cls.blurb, 12, Theme.Muted, Theme.BodyFont)
		desc.Size = UDim2.new(0.65, 0, 0, 32)
		desc.Position = UDim2.fromOffset(0, 22)
		local btnText = if equipped
			then "EQUIPPED"
			elseif owned then "EQUIP"
			elseif p.level < cls.level then "LV " .. cls.level
			else cls.price .. "c"
		local btnColor = if equipped
			then Theme.Green
			elseif owned then Theme.Cyan
			elseif p.level < cls.level then Theme.Stroke
			else Theme.Accent
		local btn = Theme.button(
			card,
			btnText,
			btnColor,
			if equipped or owned or p.level >= cls.level then Theme.DarkInk else Theme.Text,
			UDim2.new(0.32, 0, 0, 44),
			10
		)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.fromScale(1, 0.5)
		btn.TextSize = 14
		btn.Activated:Connect(function()
			if owned then
				invoke("equipClass", { id = cls.id })
			else
				invoke("buyClass", { id = cls.id })
			end
		end)
	end

	sectionTitle(sc, "Role Preference", order)
	order += 1
	local roleCard = rowCard(sc, 56, order)
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.Padding = UDim.new(0, 6)
	rl.Parent = roleCard
	for _, pref in { "Prop", "Hunter", "Either" } do
		local active = p.rolePref == pref
		local b = Theme.button(
			roleCard,
			pref,
			if active then Theme.Accent else Theme.Panel,
			if active then Theme.DarkInk else Theme.Text,
			UDim2.fromScale(0.31, 1),
			8
		)
		b.TextSize = 14
		b.Activated:Connect(function()
			invoke("setRolePref", { pref = pref })
		end)
	end
end

local function renderGear(sc: ScrollingFrame, st: any)
	local p = st.profile
	local unlockedH: { string } = st.unlockedHunters or { "Collector" }
	local unlockedM: { string } = st.unlockedMaps or { "Willow" }
	local order = 1

	sectionTitle(sc, string.format("Hunters (Day %d — Day 4 unlocks Warden)", st.daysSinceJoin or 0), order)
	order += 1
	for _, h in Config.HunterTypes do
		local isUnlocked = table.find(unlockedH, h.id) ~= nil
		local equipped = p.hunterType == h.id
		local card = rowCard(sc, 62, order)
		order += 1
		local nm = Theme.label(card, h.name, 15, Theme.Text, Theme.TitleFont)
		nm.Size = UDim2.new(0.65, 0, 0, 22)
		local bl = Theme.label(card, h.blurb, 12, Theme.Muted, Theme.BodyFont)
		bl.Size = UDim2.new(0.65, 0, 0, 24)
		bl.Position = UDim2.fromOffset(0, 22)
		local btn = Theme.button(
			card,
			if equipped then "ACTIVE" elseif isUnlocked then "SELECT" else "DAY " .. h.unlockDay,
			if equipped then Theme.Green elseif isUnlocked then Theme.Cyan else Theme.Stroke,
			if isUnlocked then Theme.DarkInk else Theme.Text,
			UDim2.new(0.32, 0, 0, 42),
			10
		)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.fromScale(1, 0.5)
		btn.TextSize = 13
		btn.Activated:Connect(function()
			invoke("equipHunterType", { id = h.id })
		end)
	end

	sectionTitle(sc, "Maps (Day 4 unlocks Moonlit Manor)", order)
	order += 1
	for _, m in Config.Maps do
		local isUnlocked = table.find(unlockedM, m.id) ~= nil
		local selected = st.selectedMapId == m.id
		local card = rowCard(sc, 52, order)
		order += 1
		local nm = Theme.label(card, m.name .. (if m.night then "  (Night)" else ""), 15, Theme.Text, Theme.TitleFont)
		nm.Size = UDim2.fromScale(0.65, 1)
		local btn = Theme.button(
			card,
			if selected then "SELECTED" elseif isUnlocked then "CHOOSE" else "DAY " .. m.unlockDay,
			if selected then Theme.Green elseif isUnlocked then Theme.Accent else Theme.Stroke,
			if isUnlocked then Theme.DarkInk else Theme.Text,
			UDim2.new(0.32, 0, 0, 36),
			10
		)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.fromScale(1, 0.5)
		btn.TextSize = 13
		btn.Activated:Connect(function()
			invoke("selectMap", { id = m.id })
		end)
	end

	sectionTitle(sc, "Owned Prop Skins (shown in Hub & Results)", order)
	order += 1
	local skinCount = 0
	for id, count in p.skins do
		if count > 0 then
			skinCount += 1
			local card = rowCard(sc, 44, order)
			order += 1
			local nm = Theme.label(card, string.format("%s  (x%d)", id, count), 14, Theme.Text, Theme.BoldFont)
			nm.Size = UDim2.fromScale(0.65, 1)
			local eq = p.skin == id
			local btn = Theme.button(
				card,
				if eq then "EQUIPPED" else "WEAR",
				if eq then Theme.Green else Theme.Purple,
				Theme.DarkInk,
				UDim2.new(0.3, 0, 0, 30),
				8
			)
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.fromScale(1, 0.5)
			btn.TextSize = 12
			btn.Activated:Connect(function()
				invoke("equipSkin", { id = id })
			end)
		end
	end
	if skinCount == 0 then
		local empty = rowCard(sc, 38, order)
		order += 1
		local t = Theme.label(empty, "No skins yet. Open a crate or visit Rummage Cart!", 12, Theme.Muted)
		t.Size = UDim2.fromScale(1, 1)
	end

	-- Propdex summary
	local foundForms = 0
	for _ in p.forms do
		foundForms += 1
	end
	local foundRare = 0
	for _ in p.rareForms do
		foundRare += 1
	end
	sectionTitle(
		sc,
		string.format("Propdex: %d/%d forms  ·  %d rare", foundForms, #Config.PropKinds, foundRare),
		order
	)
end

local function renderShop(sc: ScrollingFrame, st: any)
	local p = st.profile
	local order = 1

	-- Overnight crates
	sectionTitle(sc, string.format("Overnight Crate (8h hatch · %d/%d slots)", #p.crates, p.crateSlots), order)
	order += 1
	local crateCard = rowCard(sc, 70, order)
	order += 1
	local crateInfo = string.format("Ready: %d", p.readyCrates)
	local left: { number } = st.cratesLeft or {}
	if #left > 0 then
		crateInfo ..= "  ·  Hatching: " .. Theme.formatDuration(left[1])
	end
	local cl = Theme.label(crateCard, crateInfo, 14, Theme.Text, Theme.BoldFont)
	cl.Size = UDim2.fromScale(0.46, 1)
	local startBtn = Theme.button(
		crateCard,
		"START (" .. Config.Crate.StartCost .. "c)",
		Theme.Accent,
		Theme.DarkInk,
		UDim2.new(0.26, 0, 0, 42),
		8
	)
	startBtn.AnchorPoint = Vector2.new(1, 0.5)
	startBtn.Position = UDim2.fromScale(0.72, 0.5)
	startBtn.TextSize = 12
	startBtn.Activated:Connect(function()
		invoke("startCrate")
	end)
	local openBtn = Theme.button(
		crateCard,
		"OPEN",
		if p.readyCrates > 0 then Theme.Green else Theme.Stroke,
		if p.readyCrates > 0 then Theme.DarkInk else Theme.Text,
		UDim2.new(0.25, 0, 0, 42),
		8
	)
	openBtn.AnchorPoint = Vector2.new(1, 0.5)
	openBtn.Position = UDim2.fromScale(1, 0.5)
	openBtn.TextSize = 13
	openBtn.Activated:Connect(function()
		invoke("openCrate")
	end)

	-- Rummage Cart (2h rotating merchant)
	sectionTitle(sc, "Rummage Cart (rotates in " .. Theme.formatDuration(st.merchantSecondsLeft or 0) .. ")", order)
	order += 1
	for _, offer in st.merchantStock or {} do
		local card = rowCard(sc, 48, order)
		order += 1
		local nm = Theme.label(card, string.format("%s  (%s)", offer.id, offer.kind), 14, Theme.Text, Theme.BoldFont)
		nm.Size = UDim2.fromScale(0.65, 1)
		local btn = Theme.button(card, offer.price .. "c", Theme.Accent, Theme.DarkInk, UDim2.new(0.3, 0, 0, 34), 8)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.fromScale(1, 0.5)
		btn.TextSize = 13
		btn.Activated:Connect(function()
			invoke("buyMerchant", { id = offer.id })
		end)
	end

	-- Weekly Challenges + Featured Rare Kind
	sectionTitle(
		sc,
		string.format(
			"Weekly (featured: %s · %s left)",
			tostring(st.featuredKind or "Teapot"),
			Theme.formatDuration(st.secondsToWeekReset or 0)
		),
		order
	)
	order += 1
	local allDone = true
	for _, ch in st.weeklyChallenges or {} do
		local cur = p.weekly[ch.id] or 0
		if cur < ch.goal then
			allDone = false
		end
		local card = rowCard(sc, 40, order)
		order += 1
		local lbl = Theme.label(
			card,
			string.format("%s  (%d/%d)", ch.text, math.min(cur, ch.goal), ch.goal),
			13,
			if cur >= ch.goal then Theme.Green else Theme.Text
		)
		lbl.Size = UDim2.fromScale(1, 1)
	end
	local claimBtn = Theme.button(
		sc,
		if p.weeklyClaimed
			then "WEEKLY CLAIMED"
			elseif allDone then "CLAIM +" .. Config.WeeklyRewardCoins .. "c"
			else "FINISH ALL 3 FOR " .. Config.WeeklyRewardCoins .. "c",
		if p.weeklyClaimed then Theme.Stroke elseif allDone then Theme.Green else Theme.Card,
		if allDone and not p.weeklyClaimed then Theme.DarkInk else Theme.Text,
		UDim2.new(1, -6, 0, 42),
		10
	)
	claimBtn.LayoutOrder = order
	order += 1
	claimBtn.Activated:Connect(function()
		invoke("claimWeekly")
	end)

	-- Trophy Shelf (endless coin sink)
	sectionTitle(sc, "Hub Trophy Shelf (owned: " .. tostring(p.trophies) .. ")", order)
	order += 1
	local trophyBtn = Theme.button(
		sc,
		"BUY GOLD TROPHY (" .. tostring(st.nextTrophyPrice or 400) .. "c)",
		Theme.Accent,
		Theme.DarkInk,
		UDim2.new(1, -6, 0, 44),
		10
	)
	trophyBtn.LayoutOrder = order
	order += 1
	trophyBtn.Activated:Connect(function()
		invoke("buyTrophy")
	end)

	-- Cosmetic Store stubs (never power)
	sectionTitle(sc, "Boutique (Cosmetics Only · Studio Stubs)", order)
	order += 1
	for _, item in Config.Store do
		local card = rowCard(sc, 48, order)
		order += 1
		local nm = Theme.label(card, item.name, 13, Theme.Text, Theme.BoldFont)
		nm.Size = UDim2.fromScale(0.65, 1)
		local btn = Theme.button(card, item.robux .. " R$", Theme.Purple, Theme.Text, UDim2.new(0.3, 0, 0, 34), 8)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.fromScale(1, 0.5)
		btn.TextSize = 13
		btn.Activated:Connect(function()
			invoke("buyStore", { id = item.id })
		end)
	end
end

local function renderTrade(sc: ScrollingFrame, st: any)
	local p = st.profile
	local order = 1
	sectionTitle(sc, "Trade Skins with Rummage Bot", order)
	order += 1

	local mySkins: { string } = {}
	for id, c in p.skins do
		if c > 0 and id ~= "Classic" then
			table.insert(mySkins, id)
		end
	end
	table.sort(mySkins)
	local botSkins: { string } = {}
	for id, c in st.botTrader or {} do
		if c > 0 then
			table.insert(botSkins, id)
		end
	end
	table.sort(botSkins)

	if selectedGive == "" and #mySkins > 0 then
		selectedGive = mySkins[1]
	end
	if selectedAsk == "" and #botSkins > 0 then
		selectedAsk = botSkins[1]
	end

	local pickGiveCard = rowCard(sc, 44, order)
	order += 1
	local gLabel = Theme.label(
		pickGiveCard,
		if #mySkins > 0 then "You give: " .. selectedGive else "No tradeable skins yet (get one via Crate or Tester!)",
		13,
		Theme.Cyan,
		Theme.BoldFont
	)
	gLabel.Size = UDim2.fromScale(0.68, 1)
	if #mySkins > 1 then
		local cycleG = Theme.button(pickGiveCard, "NEXT", Theme.Panel, Theme.Text, UDim2.new(0.28, 0, 0, 30), 8)
		cycleG.AnchorPoint = Vector2.new(1, 0.5)
		cycleG.Position = UDim2.fromScale(1, 0.5)
		cycleG.TextSize = 12
		cycleG.Activated:Connect(function()
			local idx = table.find(mySkins, selectedGive) or 0
			selectedGive = mySkins[(idx % #mySkins) + 1]
			Panels.render()
		end)
	end

	local pickAskCard = rowCard(sc, 44, order)
	order += 1
	local aLabel = Theme.label(pickAskCard, "Bot gives: " .. selectedAsk, 13, Theme.Accent, Theme.BoldFont)
	aLabel.Size = UDim2.fromScale(0.68, 1)
	if #botSkins > 1 then
		local cycleA = Theme.button(pickAskCard, "NEXT", Theme.Panel, Theme.Text, UDim2.new(0.28, 0, 0, 30), 8)
		cycleA.AnchorPoint = Vector2.new(1, 0.5)
		cycleA.Position = UDim2.fromScale(1, 0.5)
		cycleA.TextSize = 12
		cycleA.Activated:Connect(function()
			local idx = table.find(botSkins, selectedAsk) or 0
			selectedAsk = botSkins[(idx % #botSkins) + 1]
			Panels.render()
		end)
	end

	local swapBtn = Theme.button(
		sc,
		"SWAP WITH RUMMAGE BOT",
		if #mySkins > 0 and selectedAsk ~= "" then Theme.Green else Theme.Stroke,
		if #mySkins > 0 then Theme.DarkInk else Theme.Text,
		UDim2.new(1, -6, 0, 44),
		10
	)
	swapBtn.LayoutOrder = order
	order += 1
	swapBtn.Activated:Connect(function()
		invoke("tradeBot", { give = selectedGive, ask = selectedAsk })
	end)

	-- Incoming player-to-player offers
	sectionTitle(sc, "Incoming Player Offers", order)
	order += 1
	local offers = st.pendingOffers or {}
	if #offers == 0 then
		local empty = rowCard(sc, 38, order)
		order += 1
		local t = Theme.label(empty, "No pending player trades right now.", 12, Theme.Muted)
		t.Size = UDim2.fromScale(1, 1)
	else
		for _, o in offers do
			local card = rowCard(sc, 62, order)
			order += 1
			local txt =
				Theme.label(card, string.format("%s offers %s for %s", o.fromName, o.give, o.ask), 13, Theme.Text)
			txt.Size = UDim2.fromScale(0.55, 1)
			local acc = Theme.button(card, "YES", Theme.Green, Theme.DarkInk, UDim2.new(0.2, 0, 0, 38), 8)
			acc.AnchorPoint = Vector2.new(1, 0.5)
			acc.Position = UDim2.fromScale(0.77, 0.5)
			acc.TextSize = 12
			acc.Activated:Connect(function()
				invoke("tradeAccept", { offerId = o.id })
			end)
			local dec = Theme.button(card, "NO", Theme.Red, Theme.Text, UDim2.new(0.2, 0, 0, 38), 8)
			dec.AnchorPoint = Vector2.new(1, 0.5)
			dec.Position = UDim2.fromScale(1, 0.5)
			dec.TextSize = 12
			dec.Activated:Connect(function()
				invoke("tradeDecline", { offerId = o.id })
			end)
		end
	end
end

local function renderRules(sc: ScrollingFrame, st: any)
	local mods: { [string]: boolean } = st.modifiers or {}
	local order = 1
	sectionTitle(sc, "Private-Server Modifiers (next round)", order)
	order += 1
	for _, id in Config.Modifiers do
		local on = mods[id] == true
		local card = rowCard(sc, 56, order)
		order += 1
		local nm = Theme.label(card, Config.ModifierNames[id] or id, 15, Theme.Text, Theme.TitleFont)
		nm.Size = UDim2.fromScale(0.65, 1)
		local btn = Theme.button(
			card,
			if on then "ON" else "OFF",
			if on then Theme.Green else Theme.Panel,
			if on then Theme.DarkInk else Theme.Muted,
			UDim2.new(0.3, 0, 0, 38),
			10
		)
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.fromScale(1, 0.5)
		btn.Activated:Connect(function()
			invoke("toggleModifier", { name = id })
		end)
	end

	sectionTitle(sc, "How to Win", order)
	order += 1
	local info = rowCard(sc, 108, order)
	local txt = Theme.label(
		info,
		"• Props (4): tap objects to disguise, wind 5s brass keys (-15s each), survive 4 min.\n"
			.. "• Hunter (1): tag disguised props (2 hearts each). Final 60s unlocks Heartbeat Radar.\n"
			.. "• Lights Out runs every hour for 2x Coins & XP!",
		12,
		Theme.Muted,
		Theme.BodyFont
	)
	txt.Size = UDim2.fromScale(1, 1)
end

function Panels.render()
	local sc = scroll
	if sc == nil or latestState == nil then
		return
	end
	for name, btn in tabButtons do
		local active = name == currentTab
		btn.BackgroundColor3 = if active then Theme.Accent else Theme.Card
		btn.TextColor3 = if active then Theme.DarkInk else Theme.Text
	end
	clearScroll()
	if currentTab == "Classes" then
		renderClasses(sc, latestState)
	elseif currentTab == "Gear" then
		renderGear(sc, latestState)
	elseif currentTab == "Shop" then
		renderShop(sc, latestState)
	elseif currentTab == "Trade" then
		renderTrade(sc, latestState)
	elseif currentTab == "Rules" then
		renderRules(sc, latestState)
	end
end

function Panels.setState(st: any)
	latestState = st
	if panelFrame and panelFrame.Visible then
		Panels.render()
	end
end

function Panels.toggle(tab: string?)
	local pf = panelFrame
	if pf == nil then
		return
	end
	if tab then
		currentTab = tab
		pf.Visible = true
	else
		pf.Visible = not pf.Visible
	end
	if pf.Visible then
		if latestState == nil then
			invoke("getState")
		else
			Panels.render()
		end
	end
end

function Panels.mount(gui: ScreenGui)
	local frame = Instance.new("Frame")
	frame.Name = "HubDrawer"
	frame.Size = UDim2.new(0, 410, 0.78, 0)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.5, 16)
	frame.BackgroundColor3 = Theme.Panel
	frame.Visible = false
	frame.ZIndex = 20
	Theme.corner(frame, 16)
	Theme.stroke(frame, Theme.Accent, 2, 0.35)
	Theme.pad(frame, 12)
	frame.Parent = gui
	panelFrame = frame

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MaxSize = Vector2.new(430, 560)
	sizeConstraint.MinSize = Vector2.new(300, 320)
	sizeConstraint.Parent = frame

	local title = Theme.label(frame, "PROP PANIC HUB", 20, Theme.Accent, Theme.TitleFont)
	title.Size = UDim2.new(0.7, 0, 0, 30)
	title.ZIndex = 21

	local closeBtn = Theme.button(frame, "X", Theme.Red, Theme.Text, UDim2.fromOffset(38, 32), 8)
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.fromScale(1, 0)
	closeBtn.ZIndex = 22
	closeBtn.Activated:Connect(function()
		frame.Visible = false
	end)

	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, 0, 0, 36)
	tabBar.Position = UDim2.fromOffset(0, 36)
	tabBar.BackgroundTransparency = 1
	tabBar.ZIndex = 21
	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.Padding = UDim.new(0, 5)
	tl.Parent = tabBar
	tabBar.Parent = frame

	for _, name in TABS do
		local b = Theme.button(tabBar, name, Theme.Card, Theme.Text, UDim2.fromScale(0.19, 1), 8)
		b.TextSize = 12
		b.ZIndex = 22
		b.Activated:Connect(function()
			currentTab = name
			Panels.render()
		end)
		tabButtons[name] = b
	end

	local sc = Instance.new("ScrollingFrame")
	sc.Size = UDim2.new(1, 0, 1, -108)
	sc.Position = UDim2.fromOffset(0, 80)
	sc.BackgroundTransparency = 1
	sc.ScrollBarThickness = 5
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.fromOffset(0, 0)
	sc.ZIndex = 21
	local sl = Instance.new("UIListLayout")
	sl.SortOrder = Enum.SortOrder.LayoutOrder
	sl.Padding = UDim.new(0, 7)
	sl.Parent = sc
	sc.Parent = frame
	scroll = sc

	local stLabel = Theme.label(frame, "", 12, Theme.Muted, Theme.BodyFont, Enum.TextXAlignment.Center)
	stLabel.Size = UDim2.new(1, 0, 0, 22)
	stLabel.AnchorPoint = Vector2.new(0, 1)
	stLabel.Position = UDim2.fromScale(0, 1)
	stLabel.ZIndex = 21
	statusLabel = stLabel
end

return Panels
