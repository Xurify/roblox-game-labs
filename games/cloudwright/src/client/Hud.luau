--!strict
-- Mobile-first HUD, server announcement banner queue, and tabbed Hangar/Bazaar/
-- Charts/Shop drawer. All UI is constructed in code with >=56px touch buttons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local IntentRemote = Remotes:WaitForChild("Intent", 10) :: RemoteEvent

local Hud = {}

local localPlayer = Players.LocalPlayer

local latestState: { [string]: any }? = nil
local latestMarket: { [string]: any }? = nil
local activeTab: string? = nil -- nil | "hangar" | "bazaar" | "charts" | "shop"

-- HUD elements
local gleamLabel: TextLabel? = nil
local zoneLabel: TextLabel? = nil
local shipLabel: TextLabel? = nil
local goalLabel: TextLabel? = nil
local goalFill: Frame? = nil
local surgePill: TextLabel? = nil
local bannerLabel: TextLabel? = nil
local bannerFrame: Frame? = nil
local drawerFrame: Frame? = nil
local drawerScroll: ScrollingFrame? = nil
local tabButtons: { [string]: TextButton } = {}
local bannerToken = 0

local function formatDuration(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	local rem = s % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%dm %02ds", m, rem)
end

local function formatCost(cost: any): string
	local parts: { string } = {}
	if cost.gleam and cost.gleam > 0 then
		table.insert(parts, string.format("%d Gleam", cost.gleam))
	end
	for _, mat in Config.Materials :: { string } do
		if cost[mat] and cost[mat] > 0 then
			table.insert(parts, string.format("%d %s", cost[mat], Config.MaterialNames[mat] or mat))
		end
	end
	if #parts == 0 then
		return "Free"
	end
	return table.concat(parts, " + ")
end

local function makeCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function makeCard(parent: Instance, height: number, order: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -10, 0, height)
	f.LayoutOrder = order
	f.BackgroundColor3 = Color3.fromRGB(26, 34, 48)
	f.BackgroundTransparency = 0.08
	f.Parent = parent
	makeCorner(f, 10)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(92, 124, 168)
	stroke.Transparency = 0.65
	stroke.Thickness = 1
	stroke.Parent = f
	return f
end

local function makeLabel(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	textSize: number,
	color: Color3?,
	bold: boolean?,
	alignX: Enum.TextXAlignment?
): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Size = size
	lbl.Position = pos
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextSize = textSize
	lbl.TextColor3 = color or Color3.fromRGB(240, 246, 255)
	lbl.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	lbl.TextXAlignment = alignX or Enum.TextXAlignment.Left
	lbl.TextWrapped = true
	lbl.Parent = parent
	return lbl
end

local function makeActionBtn(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	bgColor: Color3,
	onClick: () -> ()
): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = bgColor
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 14
	btn.TextWrapped = true
	btn.Text = text
	btn.Parent = parent
	makeCorner(btn, 8)
	btn.Activated:Connect(function()
		onClick()
	end)
	return btn
end

local function clearDrawer()
	if not drawerScroll then
		return
	end
	for _, child in drawerScroll:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function renderHangar(scroll: ScrollingFrame, state: { [string]: any })
	local order = 1
	local wallet = state.wallet or {}
	local owned = state.owned or {}
	local loadout = state.loadout or {}
	local style = state.style or { hull = 1, sail = 1 }
	local rank = tonumber(state.rank) or 1

	-- Wallet summary bar
	local matParts: { string } = { string.format("Gleam: %d", wallet.gleam or 0) }
	for _, mat in Config.Materials :: { string } do
		local qty = wallet[mat] or 0
		if qty > 0 then
			table.insert(matParts, string.format("%s: %d", Config.MaterialNames[mat] or mat, qty))
		end
	end
	local wCard = makeCard(scroll, 48, order)
	order += 1
	makeLabel(
		wCard,
		table.concat(matParts, "  |  "),
		UDim2.new(1, -16, 1, -8),
		UDim2.fromOffset(8, 4),
		13,
		Color3.fromRGB(255, 226, 128),
		true
	)

	-- 5 Modular Ship Systems
	for _, kind in Config.ModuleKinds :: { string } do
		local levels = (Config.Ship :: any)[kind] :: { Config.ModuleLevel }
		local curOwned = tonumber(owned[kind]) or 1
		local curEquipped = tonumber(loadout[kind]) or 1
		local curDef = levels[curEquipped]
		local nextDef = levels[curOwned + 1]

		local card = makeCard(scroll, 82, order)
		order += 1

		makeLabel(
			card,
			string.format("%s Lv.%d — %s", kind, curEquipped, curDef.name),
			UDim2.new(0.62, 0, 0, 22),
			UDim2.fromOffset(10, 6),
			15,
			Color3.fromRGB(165, 232, 255),
			true
		)
		if nextDef then
			makeLabel(
				card,
				string.format("Next: %s (Rank %d) — %s", nextDef.name, nextDef.rank, formatCost(nextDef.cost)),
				UDim2.new(0.62, 0, 0, 44),
				UDim2.fromOffset(10, 30),
				12,
				Color3.fromRGB(215, 226, 240),
				false
			)
			local lockedRank = rank < nextDef.rank
			makeActionBtn(
				card,
				if lockedRank then string.format("Rank %d", nextDef.rank) else "Upgrade",
				UDim2.fromOffset(108, 56),
				UDim2.new(1, -118, 0, 13),
				if lockedRank then Color3.fromRGB(82, 90, 106) else Color3.fromRGB(46, 168, 108),
				function()
					IntentRemote:FireServer("buyModule", { kind = kind })
				end
			)
		else
			makeLabel(
				card,
				"MAX LEVEL — " .. curDef.blurb,
				UDim2.new(0.95, 0, 0, 38),
				UDim2.fromOffset(10, 32),
				12,
				Color3.fromRGB(140, 245, 185),
				false
			)
		end
	end

	-- Hull & Sail Paint Swatches
	local paintCard = makeCard(scroll, 118, order)
	order += 1
	makeLabel(
		paintCard,
		"Hull & Sail Restyle (Saves in Blueprint)",
		UDim2.new(1, -16, 0, 22),
		UDim2.fromOffset(10, 6),
		14,
		Color3.fromRGB(255, 232, 150),
		true
	)

	for idx, rgb in Config.Styles.HullColors :: { { number } } do
		local c = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		local btn = makeActionBtn(
			paintCard,
			if style.hull == idx then "H*" else "H",
			UDim2.fromOffset(40, 34),
			UDim2.fromOffset(10 + (idx - 1) * 46, 32),
			c,
			function()
				IntentRemote:FireServer("setStyle", { hull = idx })
			end
		)
		btn.TextSize = 12
	end
	if state.purchases and state.purchases.hullAurora then
		makeActionBtn(
			paintCard,
			"Aurora",
			UDim2.fromOffset(64, 34),
			UDim2.fromOffset(10 + 6 * 46, 32),
			Color3.fromRGB(90, 235, 200),
			function()
				IntentRemote:FireServer("setStyle", { hull = 99 })
			end
		)
	end

	for idx, rgb in Config.Styles.SailColors :: { { number } } do
		local c = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		local btn = makeActionBtn(
			paintCard,
			if style.sail == idx then "S*" else "S",
			UDim2.fromOffset(40, 34),
			UDim2.fromOffset(10 + (idx - 1) * 46, 74),
			c,
			function()
				IntentRemote:FireServer("setStyle", { sail = idx })
			end
		)
		btn.TextColor3 = Color3.fromRGB(30, 34, 42)
		btn.TextSize = 12
	end
	if state.purchases and state.purchases.sailEmber then
		makeActionBtn(
			paintCard,
			"Ember",
			UDim2.fromOffset(64, 34),
			UDim2.fromOffset(10 + 6 * 46, 74),
			Color3.fromRGB(255, 115, 42),
			function()
				IntentRemote:FireServer("setStyle", { sail = 99 })
			end
		)
	end

	-- Hangar Blueprints (Saves on leave)
	local bpCard = makeCard(scroll, 92, order)
	order += 1
	local bps = state.blueprints or {}
	makeLabel(
		bpCard,
		string.format("Hangar Blueprints (%d/%d slots) — Auto-saves on leave", #bps, tonumber(state.slots) or 2),
		UDim2.new(0.65, 0, 0, 24),
		UDim2.fromOffset(10, 6),
		13,
		Color3.fromRGB(165, 232, 255),
		true
	)
	makeActionBtn(
		bpCard,
		"Save Slot",
		UDim2.fromOffset(108, 44),
		UDim2.new(1, -118, 0, 8),
		Color3.fromRGB(58, 128, 198),
		function()
			IntentRemote:FireServer("saveBlueprint", { name = "Rig " .. tostring(#bps + 1) })
		end
	)
	for idx, bp in bps :: { any } do
		if idx <= 4 then
			makeActionBtn(
				bpCard,
				bp.name,
				UDim2.fromOffset(82, 34),
				UDim2.fromOffset(10 + (idx - 1) * 88, 50),
				Color3.fromRGB(64, 82, 112),
				function()
					IntentRemote:FireServer("loadBlueprint", { index = idx })
				end
			)
		end
	end

	-- Storm Keel Forge (Day 4-6 Abyssal Isles Gate)
	local keelCard = makeCard(scroll, 86, order)
	order += 1
	local keelState = tostring(state.keelState or "none")
	local keelDesc = if keelState == "ready"
		then "STORM KEEL READY! You can now pierce the Storm Wall into the Abyssal Isles!"
		elseif keelState == "forging" then string.format(
			"Forging Storm Keel... %s remaining",
			formatDuration(tonumber(state.keelRemaining) or 0)
		)
		else string.format(
			"Storm Charts: %d/%d (1/day in Gale Reach). Cost: %s",
			tonumber(state.charts) or 0,
			tonumber(state.chartsNeeded) or 4,
			formatCost(Config.Economy.KeelCost)
		)
	makeLabel(
		keelCard,
		"Storm Keel (Day 4-6 Abyssal Layer)",
		UDim2.new(0.65, 0, 0, 22),
		UDim2.fromOffset(10, 6),
		14,
		Color3.fromRGB(130, 215, 255),
		true
	)
	makeLabel(
		keelCard,
		keelDesc,
		UDim2.new(0.64, 0, 0, 48),
		UDim2.fromOffset(10, 30),
		12,
		Color3.fromRGB(220, 232, 248),
		false
	)
	if keelState == "none" then
		makeActionBtn(
			keelCard,
			"Forge Keel\n(8h)",
			UDim2.fromOffset(108, 56),
			UDim2.new(1, -118, 0, 15),
			Color3.fromRGB(92, 112, 212),
			function()
				IntentRemote:FireServer("startKeel", {})
			end
		)
	end

	-- Endless Renown Prestige Sink
	if state.renownOpen then
		local renCard = makeCard(scroll, 76, order)
		order += 1
		makeLabel(
			renCard,
			string.format("Renown %d (Endless Prestige)", tonumber(state.renown) or 0),
			UDim2.new(0.62, 0, 0, 22),
			UDim2.fromOffset(10, 8),
			14,
			Color3.fromRGB(255, 224, 96),
			true
		)
		makeLabel(
			renCard,
			string.format("Cost: %d Gleam. +1 Hangar Slot every 5 Renown.", tonumber(state.renownCost) or 25000),
			UDim2.new(0.62, 0, 0, 36),
			UDim2.fromOffset(10, 32),
			12,
			Color3.fromRGB(220, 228, 240),
			false
		)
		makeActionBtn(
			renCard,
			"Ascend",
			UDim2.fromOffset(108, 56),
			UDim2.new(1, -118, 0, 10),
			Color3.fromRGB(214, 154, 42),
			function()
				IntentRemote:FireServer("buyRenown", {})
			end
		)
	end
end

local function renderBazaar(scroll: ScrollingFrame, state: { [string]: any }, market: { [string]: any }?)
	local order = 1
	if not market then
		local card = makeCard(scroll, 54, order)
		makeLabel(
			card,
			"Loading Sky Bazaar & Merchant...",
			UDim2.new(1, -16, 1, 0),
			UDim2.fromOffset(10, 0),
			14,
			nil,
			true
		)
		return
	end

	-- 2-Hour Rotating Sky Merchant
	local merchHeader = makeCard(scroll, 44, order)
	order += 1
	makeLabel(
		merchHeader,
		string.format(
			"2h Rotating Sky Merchant — Rotates in %s",
			formatDuration(tonumber(market.merchantRemaining) or 0)
		),
		UDim2.new(1, -16, 1, 0),
		UDim2.fromOffset(10, 0),
		14,
		Color3.fromRGB(255, 224, 110),
		true
	)

	for _, offer in (market.merchant or {}) :: { any } do
		local card = makeCard(scroll, 64, order)
		order += 1
		makeLabel(
			card,
			offer.label,
			UDim2.new(0.62, 0, 0, 26),
			UDim2.fromOffset(10, 8),
			14,
			Color3.fromRGB(240, 246, 255),
			true
		)
		makeLabel(
			card,
			string.format("%d Gleam", offer.price),
			UDim2.new(0.62, 0, 0, 22),
			UDim2.fromOffset(10, 34),
			12,
			Color3.fromRGB(255, 224, 110),
			false
		)
		makeActionBtn(
			card,
			"Buy",
			UDim2.fromOffset(100, 48),
			UDim2.new(1, -110, 0, 8),
			Color3.fromRGB(46, 168, 108),
			function()
				IntentRemote:FireServer("merchantBuy", { offerId = offer.id })
			end
		)
	end

	-- Quick-List Player Material onto Sky Bazaar (1-tap for mobile comfort)
	local sellCard = makeCard(scroll, 92, order)
	order += 1
	makeLabel(
		sellCard,
		"Sky Bazaar — Quick-Sell Materials (Bot traders buy fair offers!)",
		UDim2.new(1, -16, 0, 22),
		UDim2.fromOffset(10, 6),
		13,
		Color3.fromRGB(160, 232, 255),
		true
	)
	local quickItems = {
		{ id = "timber", qty = 5 },
		{ id = "brass", qty = 5 },
		{ id = "silk", qty = 3 },
		{ id = "stormglass", qty = 2 },
	}
	local wallet: any = state.wallet
	for idx, entry in quickItems do
		local refPrice = math.floor((Config.ReferencePrice[entry.id] or 10) * entry.qty)
		local have = if type(wallet) == "table" then (tonumber(wallet[entry.id]) or 0) else 0
		makeActionBtn(
			sellCard,
			string.format("Sell %d %s\n(%dG | %d)", entry.qty, Config.MaterialNames[entry.id], refPrice, have),
			UDim2.fromOffset(92, 52),
			UDim2.fromOffset(8 + (idx - 1) * 98, 32),
			if have >= entry.qty then Color3.fromRGB(64, 134, 198) else Color3.fromRGB(72, 82, 98),
			function()
				IntentRemote:FireServer("bazaarList", { item = entry.id, qty = entry.qty, price = refPrice })
			end
		)
	end

	-- Active Bazaar Offers
	for _, offer in (market.offers or {}) :: { any } do
		local card = makeCard(scroll, 64, order)
		order += 1
		local matName = Config.MaterialNames[offer.item] or offer.item
		makeLabel(
			card,
			string.format("%d %s — %d Gleam", offer.qty, matName, offer.price),
			UDim2.new(0.64, 0, 0, 24),
			UDim2.fromOffset(10, 8),
			14,
			Color3.fromRGB(240, 246, 255),
			true
		)
		makeLabel(
			card,
			"Seller: " .. tostring(offer.sellerName),
			UDim2.new(0.64, 0, 0, 20),
			UDim2.fromOffset(10, 34),
			12,
			Color3.fromRGB(190, 205, 225),
			false
		)
		if offer.seller == localPlayer.UserId then
			makeActionBtn(
				card,
				"Cancel",
				UDim2.fromOffset(96, 48),
				UDim2.new(1, -106, 0, 8),
				Color3.fromRGB(186, 82, 72),
				function()
					IntentRemote:FireServer("bazaarCancel", { offerId = offer.id })
				end
			)
		else
			makeActionBtn(
				card,
				"Buy",
				UDim2.fromOffset(96, 48),
				UDim2.new(1, -106, 0, 8),
				Color3.fromRGB(46, 168, 108),
				function()
					IntentRemote:FireServer("bazaarBuy", { offerId = offer.id })
				end
			)
		end
	end

	-- Style Blueprints Marketplace (Royalty Flywheel)
	local bpHeader = makeCard(scroll, 66, order)
	order += 1
	makeLabel(
		bpHeader,
		"Style Blueprints (40G to apply, +12G royalty to author)",
		UDim2.new(0.62, 0, 0, 44),
		UDim2.fromOffset(10, 10),
		13,
		Color3.fromRGB(255, 215, 130),
		true
	)
	makeActionBtn(
		bpHeader,
		"Publish Mine",
		UDim2.fromOffset(112, 48),
		UDim2.new(1, -122, 0, 9),
		Color3.fromRGB(154, 92, 174),
		function()
			IntentRemote:FireServer("publishBlueprint", { name = localPlayer.Name .. "'s Look" })
		end
	)

	for _, bp in (market.blueprints or {}) :: { any } do
		local card = makeCard(scroll, 64, order)
		order += 1
		makeLabel(
			card,
			string.format("%s (%d sales)", bp.name, bp.sales or 0),
			UDim2.new(0.62, 0, 0, 24),
			UDim2.fromOffset(10, 8),
			14,
			Color3.fromRGB(240, 246, 255),
			true
		)
		makeLabel(
			card,
			"By " .. tostring(bp.authorName),
			UDim2.new(0.62, 0, 0, 20),
			UDim2.fromOffset(10, 34),
			12,
			Color3.fromRGB(190, 205, 225),
			false
		)
		makeActionBtn(
			card,
			"Apply (40G)",
			UDim2.fromOffset(106, 48),
			UDim2.new(1, -116, 0, 8),
			Color3.fromRGB(58, 138, 198),
			function()
				IntentRemote:FireServer("buyBlueprint", { blueprintId = bp.id })
			end
		)
	end
end

local function renderCharts(scroll: ScrollingFrame, state: { [string]: any })
	local order = 1

	-- Weekly Charter Card
	local charter = state.charter
	if charter then
		local card = makeCard(scroll, 92, order)
		order += 1
		makeLabel(
			card,
			string.format("Weekly Charter: %s (Week %d)", charter.title, charter.week),
			UDim2.new(1, -16, 0, 22),
			UDim2.fromOffset(10, 8),
			14,
			Color3.fromRGB(255, 224, 110),
			true
		)
		makeLabel(
			card,
			string.format(
				"Bank %d/%d crates from %s. Featured 3x Mutation: %s. Reward: %d Gleam + Dye%s",
				tonumber(state.weeklyCount) or 0,
				tonumber(state.weeklyGoal) or 45,
				charter.zoneName,
				charter.featuredName,
				charter.rewardGleam,
				if state.weeklyClaimed then " [CLAIMED]" else ""
			),
			UDim2.new(1, -20, 0, 52),
			UDim2.fromOffset(10, 32),
			12,
			Color3.fromRGB(220, 232, 248),
			false
		)
	end

	-- Overnight Crew Expedition Card
	local expCard = makeCard(scroll, 92, order)
	order += 1
	local expState = tostring(state.expeditionState or "idle")
	makeLabel(
		expCard,
		"Overnight Crew Expedition",
		UDim2.new(0.6, 0, 0, 22),
		UDim2.fromOffset(10, 8),
		14,
		Color3.fromRGB(145, 235, 255),
		true
	)
	if expState == "idle" then
		makeLabel(
			expCard,
			"Send your bot crew out overnight for Gleam & zone materials.",
			UDim2.new(0.55, 0, 0, 44),
			UDim2.fromOffset(10, 34),
			12,
			Color3.fromRGB(215, 228, 244),
			false
		)
		makeActionBtn(
			expCard,
			"Send 4h",
			UDim2.fromOffset(78, 56),
			UDim2.new(1, -170, 0, 18),
			Color3.fromRGB(58, 134, 196),
			function()
				IntentRemote:FireServer("startExpedition", { hours = 4 })
			end
		)
		makeActionBtn(
			expCard,
			"Send 8h",
			UDim2.fromOffset(78, 56),
			UDim2.new(1, -86, 0, 18),
			Color3.fromRGB(88, 108, 198),
			function()
				IntentRemote:FireServer("startExpedition", { hours = 8 })
			end
		)
	elseif expState == "away" then
		makeLabel(
			expCard,
			string.format(
				"Crew underway! Returns in %s (use Tester +8h in Studio).",
				formatDuration(tonumber(state.expeditionRemaining) or 0)
			),
			UDim2.new(0.95, 0, 0, 44),
			UDim2.fromOffset(10, 34),
			13,
			Color3.fromRGB(255, 224, 128),
			false
		)
	else
		makeLabel(
			expCard,
			"Your crew has returned with salvage!",
			UDim2.new(0.6, 0, 0, 44),
			UDim2.fromOffset(10, 34),
			13,
			Color3.fromRGB(130, 255, 185),
			true
		)
		makeActionBtn(
			expCard,
			"Collect!",
			UDim2.fromOffset(110, 56),
			UDim2.new(1, -120, 0, 18),
			Color3.fromRGB(46, 178, 108),
			function()
				IntentRemote:FireServer("collectExpedition", {})
			end
		)
	end

	-- Streak, Co-Play & Walkable Deck Demo Card
	local infoCard = makeCard(scroll, 108, order)
	order += 1
	makeLabel(
		infoCard,
		string.format(
			"Login Streak: Day %d  |  Co-Play Crew Aboard: +%d%%  |  Live Rival Bots: %d",
			tonumber(state.streak) or 1,
			(tonumber(state.coplayCount) or 0) * 15,
			tonumber(state.botCount) or 0
		),
		UDim2.new(1, -20, 0, 36),
		UDim2.fromOffset(10, 8),
		12,
		Color3.fromRGB(220, 232, 248),
		true
	)
	makeLabel(
		infoCard,
		"Walkable Ship Demo: Toggle 30° Bank Circle, press Walk Deck (E), and jump on deck!",
		UDim2.new(0.6, 0, 0, 44),
		UDim2.fromOffset(10, 52),
		12,
		Color3.fromRGB(165, 232, 255),
		false
	)
	makeActionBtn(
		infoCard,
		if state.circleTest then "Stop Circle" else "30° Bank\nCircle",
		UDim2.fromOffset(112, 52),
		UDim2.new(1, -122, 0, 48),
		if state.circleTest then Color3.fromRGB(204, 78, 56) else Color3.fromRGB(58, 142, 198),
		function()
			IntentRemote:FireServer("toggleCircle", {})
		end
	)
end

local function renderShop(scroll: ScrollingFrame, state: { [string]: any })
	local order = 1
	local header = makeCard(scroll, 44, order)
	order += 1
	makeLabel(
		header,
		"Cosmetics, Slots & Passes Only — Never Pay-to-Win (Studio Stub)",
		UDim2.new(1, -16, 1, 0),
		UDim2.fromOffset(10, 0),
		13,
		Color3.fromRGB(255, 224, 110),
		true
	)

	local purchases = state.purchases or {}
	for _, item in Config.Monetization :: { any } do
		local card = makeCard(scroll, 68, order)
		order += 1
		local owned = purchases[item.id] == true
		makeLabel(
			card,
			item.name,
			UDim2.new(0.62, 0, 0, 24),
			UDim2.fromOffset(10, 8),
			14,
			Color3.fromRGB(240, 246, 255),
			true
		)
		makeLabel(
			card,
			string.format("%s — %d R$ (Stub)", item.kind, item.robux),
			UDim2.new(0.62, 0, 0, 22),
			UDim2.fromOffset(10, 34),
			12,
			Color3.fromRGB(190, 210, 232),
			false
		)
		makeActionBtn(
			card,
			if owned then "Owned" else string.format("%d R$", item.robux),
			UDim2.fromOffset(102, 50),
			UDim2.new(1, -112, 0, 9),
			if owned then Color3.fromRGB(72, 92, 108) else Color3.fromRGB(46, 168, 108),
			function()
				IntentRemote:FireServer("buyShop", { id = item.id })
			end
		)
	end
end

local function rebuildDrawerContent()
	local scroll = drawerScroll
	local state = latestState
	if not drawerFrame or not scroll or not activeTab or not state then
		return
	end
	for key, btn in tabButtons do
		btn.BackgroundColor3 = if key == activeTab then Color3.fromRGB(58, 134, 198) else Color3.fromRGB(36, 46, 66)
	end
	clearDrawer()
	if activeTab == "hangar" then
		renderHangar(scroll, state)
	elseif activeTab == "bazaar" then
		renderBazaar(scroll, state, latestMarket)
	elseif activeTab == "charts" then
		renderCharts(scroll, state)
	elseif activeTab == "shop" then
		renderShop(scroll, state)
	end
end

function Hud.toggleTab(tab: string)
	if not drawerFrame then
		return
	end
	if activeTab == tab then
		activeTab = nil
		drawerFrame.Visible = false
	else
		activeTab = tab
		drawerFrame.Visible = true
		rebuildDrawerContent()
	end
end

function Hud.announce(text: string, color: Color3?)
	local frame = bannerFrame
	local label = bannerLabel
	if not frame or not label then
		return
	end
	bannerToken += 1
	local myToken = bannerToken
	label.Text = text
	label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	frame.Visible = true
	task.delay(4.8, function()
		if bannerToken == myToken and bannerFrame then
			bannerFrame.Visible = false
		end
	end)
end

function Hud.updateState(state: { [string]: any })
	latestState = state
	local wallet = state.wallet or {}
	if gleamLabel then
		gleamLabel.Text = string.format("Gleam: %d   |   Rank %d", wallet.gleam or 0, tonumber(state.rank) or 1)
	end
	if zoneLabel then
		local tag = if state.zonePvp then " [PvP 2x]" else " [SAFE]"
		zoneLabel.Text = tostring(state.zoneName or "Calm Shallows") .. tag
		zoneLabel.TextColor3 = if state.zonePvp then Color3.fromRGB(255, 130, 110) else Color3.fromRGB(155, 240, 195)
	end
	if shipLabel then
		local coplay = if (tonumber(state.coplayCount) or 0) > 0
			then string.format("  |  Co-Play +%d%%", (tonumber(state.coplayCount) or 0) * 15)
			else ""
		shipLabel.Text = string.format(
			"HP %d/%d  |  Hold %d/%d (%dG)  |  %s %dm%s",
			tonumber(state.hp) or 100,
			tonumber(state.maxHp) or 100,
			tonumber(state.holdCount) or 0,
			tonumber(state.cargoMax) or 8,
			tonumber(state.holdValue) or 0,
			tostring(state.dockName or "Haven Spire"),
			tonumber(state.dockDist) or 0,
			coplay
		)
	end
	local goal: any = state.goal
	if goalLabel and goalFill and type(goal) == "table" then
		local pct = math.clamp(tonumber(goal.progress) or 0, 0, 1)
		goalLabel.Text = string.format("Next Unlock: %s (%d%%)", tostring(goal.label), math.floor(pct * 100))
		goalFill.Size = UDim2.fromScale(pct, 1)
	end
	if surgePill then
		if state.surgeActive then
			surgePill.Visible = true
			surgePill.Text = "STORM SURGE (3x Mutations) " .. formatDuration(tonumber(state.surgeTimer) or 0)
			surgePill.BackgroundColor3 = Color3.fromRGB(48, 128, 224)
		else
			surgePill.Visible = true
			surgePill.Text = "Next Surge: " .. formatDuration(tonumber(state.surgeTimer) or 0)
			surgePill.BackgroundColor3 = Color3.fromRGB(34, 44, 62)
		end
	end
	if activeTab then
		rebuildDrawerContent()
	end
end

function Hud.updateMarket(market: { [string]: any })
	latestMarket = market
	if activeTab == "bazaar" then
		rebuildDrawerContent()
	end
end

function Hud.start()
	local playerGui = localPlayer:WaitForChild("PlayerGui", 10)
	if not playerGui then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "CloudwrightHud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- === TOP HUD BAR (compact & phone-readable) ===
	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(0.68, 0, 0, 86)
	topBar.Position = UDim2.new(0.5, 0, 0, 8)
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.BackgroundColor3 = Color3.fromRGB(18, 24, 36)
	topBar.BackgroundTransparency = 0.18
	topBar.Parent = gui
	makeCorner(topBar, 12)

	local topLimit = Instance.new("UISizeConstraint")
	topLimit.MinSize = Vector2.new(280, 82)
	topLimit.MaxSize = Vector2.new(640, 88)
	topLimit.Parent = topBar

	gleamLabel = makeLabel(
		topBar,
		"Gleam: 0   |   Rank 1",
		UDim2.new(0.55, 0, 0, 22),
		UDim2.fromOffset(12, 6),
		15,
		Color3.fromRGB(255, 226, 110),
		true
	)
	zoneLabel = makeLabel(
		topBar,
		"Calm Shallows [SAFE]",
		UDim2.new(0.43, -12, 0, 22),
		UDim2.new(0.57, 0, 0, 6),
		14,
		Color3.fromRGB(155, 240, 195),
		true,
		Enum.TextXAlignment.Right
	)
	shipLabel = makeLabel(
		topBar,
		"HP 100/100  |  Hold 0/8",
		UDim2.new(1, -24, 0, 20),
		UDim2.fromOffset(12, 30),
		13,
		Color3.fromRGB(220, 232, 248),
		false
	)

	-- Next-unlock progress bar (H2 session cliffhanger)
	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -24, 0, 22)
	barBg.Position = UDim2.fromOffset(12, 56)
	barBg.BackgroundColor3 = Color3.fromRGB(36, 46, 66)
	barBg.Parent = topBar
	makeCorner(barBg, 6)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(58, 178, 128)
	fill.Parent = barBg
	makeCorner(fill, 6)
	goalFill = fill

	goalLabel = makeLabel(
		barBg,
		"Next Unlock: Rank 2 (0%)",
		UDim2.new(1, -10, 1, 0),
		UDim2.fromOffset(6, 0),
		12,
		Color3.fromRGB(255, 255, 255),
		true,
		Enum.TextXAlignment.Center
	)

	-- Storm Surge countdown pill (below top bar on right so it never overlaps on phones)
	local surge = Instance.new("TextLabel")
	surge.Name = "SurgePill"
	surge.Size = UDim2.fromOffset(180, 28)
	surge.Position = UDim2.new(1, -12, 0, 100)
	surge.AnchorPoint = Vector2.new(1, 0)
	surge.BackgroundColor3 = Color3.fromRGB(34, 44, 62)
	surge.BackgroundTransparency = 0.15
	surge.TextColor3 = Color3.fromRGB(205, 235, 255)
	surge.Font = Enum.Font.GothamBold
	surge.TextSize = 12
	surge.Text = "Next Surge: --"
	surge.Parent = gui
	makeCorner(surge, 8)
	surgePill = surge

	-- === ANNOUNCEMENT BANNER ===
	local banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.Size = UDim2.new(0.7, 0, 0, 44)
	banner.Position = UDim2.new(0.5, 0, 0, 102)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.BackgroundColor3 = Color3.fromRGB(16, 22, 34)
	banner.BackgroundTransparency = 0.12
	banner.Visible = false
	banner.Parent = gui
	makeCorner(banner, 10)
	bannerFrame = banner

	bannerLabel = makeLabel(
		banner,
		"",
		UDim2.new(1, -20, 1, -6),
		UDim2.fromOffset(10, 3),
		15,
		Color3.fromRGB(255, 255, 255),
		true,
		Enum.TextXAlignment.Center
	)

	-- === TABBED DRAWER (HANGAR / BAZAAR / CHARTS / SHOP) ===
	local drawer = Instance.new("Frame")
	drawer.Name = "Drawer"
	drawer.Size = UDim2.fromScale(0.86, 0.72)
	drawer.Position = UDim2.fromScale(0.5, 0.52)
	drawer.AnchorPoint = Vector2.new(0.5, 0.5)
	drawer.BackgroundColor3 = Color3.fromRGB(16, 22, 34)
	drawer.BackgroundTransparency = 0.05
	drawer.Visible = false
	drawer.Parent = gui
	makeCorner(drawer, 14)
	drawerFrame = drawer

	local dConstraint = Instance.new("UISizeConstraint")
	dConstraint.MinSize = Vector2.new(320, 260)
	dConstraint.MaxSize = Vector2.new(540, 520)
	dConstraint.Parent = drawer

	local tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -16, 0, 44)
	tabRow.Position = UDim2.fromOffset(8, 8)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = drawer

	local tabs = {
		{ id = "hangar", label = "Hangar" },
		{ id = "bazaar", label = "Bazaar" },
		{ id = "charts", label = "Charts" },
		{ id = "shop", label = "Shop" },
	}
	for idx, tDef in tabs do
		local btn = makeActionBtn(
			tabRow,
			tDef.label,
			UDim2.fromScale(0.21, 1),
			UDim2.fromScale((idx - 1) * 0.22, 0),
			Color3.fromRGB(36, 46, 66),
			function()
				activeTab = tDef.id
				rebuildDrawerContent()
			end
		)
		tabButtons[tDef.id] = btn
	end
	makeActionBtn(
		tabRow,
		"X",
		UDim2.fromScale(0.11, 1),
		UDim2.fromScale(0.89, 0),
		Color3.fromRGB(186, 64, 58),
		function()
			activeTab = nil
			drawer.Visible = false
		end
	)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -64)
	scroll.Position = UDim2.fromOffset(8, 58)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.Parent = drawer
	drawerScroll = scroll

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = scroll
end

return Hud
