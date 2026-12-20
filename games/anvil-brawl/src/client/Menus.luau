--!strict
-- Tabbed hub menus: Fight (arenas + boss tiers), Bag (slots, temper, materials, skins),
-- Smelter (overnight ore timer), Merchant (2h rotating stock), Blueprint Board (publish +
-- royalties), and Store (Studio monetization stubs for slots & skins).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Net)
local UI = require(script.Parent.UI)

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)

local C = UI.C

local Menus = {}
Menus.onOpen = function() end :: () -> ()
Menus.onEditSlot = function(_slot: number) end :: (number) -> ()

local screen: ScreenGui
local body: ScrollingFrame
local tabButtons: { [string]: TextButton } = {}
local activeTab = "fight"
local isOpen = false

local TABS = {
	{ id = "fight", label = "FIGHT" },
	{ id = "bag", label = "BAG" },
	{ id = "smelter", label = "SMELT" },
	{ id = "merchant", label = "SHOP" },
	{ id = "board", label = "BOARD" },
	{ id = "store", label = "STORE" },
}

local function makeCard(order: number, accent: Color3?): Frame
	local f = UI.frame(body, UDim2.new(1, -10, 0, 0), nil, C.panel)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.LayoutOrder = order
	UI.corner(f, 10)
	UI.stroke(f, accent or C.line, 2)
	UI.pad(f, 10)
	UI.list(f, false, 6)
	return f
end

local function makeRow(parent: Instance, order: number): Frame
	local r = UI.frame(parent, UDim2.fromScale(1, 0), nil, C.panel)
	r.AutomaticSize = Enum.AutomaticSize.Y
	r.BackgroundTransparency = 1
	r.LayoutOrder = order
	local layout = UI.list(r, true, 6)
	layout.Wraps = true
	return r
end

local function leftLabel(
	parent: Instance,
	text: string,
	size: number,
	color: Color3?,
	bold: boolean?,
	order: number
): TextLabel
	local t = UI.text(parent, text, size, color, bold)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.AutomaticSize = Enum.AutomaticSize.Y
	t.Size = UDim2.fromScale(1, 0)
	t.LayoutOrder = order
	return t
end

local function renderFight(s: any)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	-- Weekly modifier & chest card.
	if s.weekly then
		local wk = makeCard(nextOrder(), C.gold)
		leftLabel(wk, "WEEKLY: " .. tostring(s.weekly.name), 18, C.gold, true, 1)
		leftLabel(wk, tostring(s.weekly.text), 15, C.text, false, 2)
		if s.weekly.chestReady then
			local b = UI.button(wk, "CLAIM WEEKLY CHEST (stand near chest)", function()
				Net.send("chest")
			end, C.gold, UDim2.new(1, 0, 0, UI.MinTap))
			b.TextColor3 = C.bg
			b.LayoutOrder = 3
		else
			leftLabel(wk, "Weekly chest claimed · resets Monday", 14, C.dim, false, 3)
		end
	end

	-- Wave Pit (solo/co-op always on).
	local pit = makeCard(nextOrder(), C.accent)
	leftLabel(pit, "WAVE PIT (Solo / Co-op)", 20, C.accent, true, 1)
	leftLabel(
		pit,
		string.format("Always-on waves. Bot allies fill your squad to 3 instantly. Best wave: %d", s.bestWave or 0),
		15,
		C.dim,
		false,
		2
	)
	local pitBtn = UI.button(pit, "ENTER WAVE PIT", function()
		Net.send("enter", { mode = "pit" })
		Menus.close()
	end, C.accent)
	pitBtn.LayoutOrder = 3

	-- Duel Ring.
	local duel = makeCard(nextOrder(), C.info)
	leftLabel(duel, "DUEL RING (1v1)", 20, C.info, true, 1)
	leftLabel(
		duel,
		string.format(
			"1v1 weapon clash. Bot rival joins in 3s if queue is empty. Record: %dW / %d duels",
			s.duelWins or 0,
			s.duels or 0
		),
		15,
		C.dim,
		false,
		2
	)
	local duelBtn = UI.button(duel, "ENTER DUEL RING", function()
		Net.send("enter", { mode = "duel" })
		Menus.close()
	end, C.info)
	duelBtn.TextColor3 = C.bg
	duelBtn.LayoutOrder = 3

	-- Boss Gate tiers.
	local header = leftLabel(body, "BOSS GATE TIERS", 18, C.bad, true, nextOrder())
	header.Size = UDim2.new(1, -10, 0, 26)
	for _, b in s.bossTiers or {} do
		local card = makeCard(nextOrder(), if b.open then C.bad else C.line)
		leftLabel(
			card,
			string.format("Tier %d · %s  (Kills: %d)", b.tier, b.name, b.kills or 0),
			18,
			if b.open then C.text else C.dim,
			true,
			1
		)
		if b.open then
			local btn = UI.button(card, "FIGHT " .. string.upper(b.name), function()
				Net.send("enter", { mode = "boss", tier = b.tier })
				Menus.close()
			end, C.bad)
			btn.LayoutOrder = 2
		else
			leftLabel(card, string.format("Locked · requires Lv %d and Day %d", b.level, b.day), 15, C.dim, false, 2)
		end
	end
end

local function renderBag(s: any)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	-- Temper status summary.
	local top = makeCard(nextOrder(), C.rare)
	leftLabel(
		top,
		string.format(
			"TEMPERING · Cost: ⚙%d  ·  Pity: %d / %d  ·  Catalysts: %d",
			s.temperCost or 40,
			s.pity or 0,
			s.pityMax or 20,
			s.catalysts or 0
		),
		16,
		C.rare,
		true,
		1
	)
	leftLabel(
		top,
		"Roll a weapon mutation. Guaranteed rare at pity cap. Catalysts double rare odds.",
		14,
		C.dim,
		false,
		2
	)

	-- Blueprint slots.
	for i, sl in s.slots or {} do
		local card = makeCard(nextOrder(), if sl.equipped then C.accent else C.line)
		local tag = if sl.equipped then "  [EQUIPPED]" else ""
		leftLabel(card, string.format("#%d %s%s", i, sl.name, tag), 18, if sl.equipped then C.gold else C.text, true, 1)
		leftLabel(
			card,
			string.format(
				"DMG %.1f · CD %.2fs · Reach %.1f · Knock %d  |  %s · %s · Skin: %s",
				sl.damage or 0,
				sl.cooldown or 0,
				sl.reach or 0,
				sl.knock or 0,
				tostring(sl.material),
				tostring(sl.mutationName),
				tostring(sl.skin)
			),
			14,
			if sl.rare then C.rare else C.dim,
			false,
			2
		)
		local row = makeRow(card, 3)
		local eqBtn = UI.button(row, if sl.equipped then "EQUIPPED" else "EQUIP", function()
			if not sl.equipped then
				Net.send("equip", { slot = i })
			end
		end, if sl.equipped then C.good else C.panel2, UDim2.fromOffset(115, UI.MinTap))
		eqBtn.LayoutOrder = 1
		eqBtn.TextSize = 15

		local editBtn = UI.button(row, "EDIT", function()
			Menus.close()
			Menus.onEditSlot(i)
		end, C.accent, UDim2.fromOffset(92, UI.MinTap))
		editBtn.LayoutOrder = 2
		editBtn.TextSize = 15

		local tempBtn = UI.button(row, string.format("TEMPER ⚙%d", s.temperCost or 40), function()
			Net.send("temper", { slot = i })
		end, C.rare, UDim2.fromOffset(150, UI.MinTap))
		tempBtn.LayoutOrder = 3
		tempBtn.TextSize = 15

		if (s.catalysts or 0) > 0 then
			local catBtn = UI.button(row, "+CATALYST", function()
				Net.send("temper", { slot = i, catalyst = true })
			end, C.gold, UDim2.fromOffset(124, UI.MinTap))
			catBtn.TextColor3 = C.bg
			catBtn.LayoutOrder = 4
			catBtn.TextSize = 15
		end
	end

	-- Materials for equipped weapon.
	local eq = s.slots and s.slots[s.equipped]
	local matCard = makeCard(nextOrder(), C.accent)
	leftLabel(matCard, "MATERIALS (applies to equipped weapon)", 17, C.accent, true, 1)
	local matRow = makeRow(matCard, 2)
	for ix, id in s.materials or {} do
		local def = Config.Materials[id]
		if def then
			local active = eq and eq.material == id
			local b = UI.button(matRow, def.name, function()
				Net.send("material", { slot = s.equipped, material = id })
			end, if active then C.good else UI.rgb(def.color), UDim2.fromOffset(120, UI.MinTap))
			b.LayoutOrder = ix
			b.TextSize = 15
		end
	end

	-- Skins for equipped weapon.
	local skinCard = makeCard(nextOrder(), C.info)
	leftLabel(skinCard, "COSMETIC SKINS (applies to equipped weapon)", 17, C.info, true, 1)
	local skinRow = makeRow(skinCard, 2)
	local noneActive = not eq or eq.skin == "none"
	local noneBtn = UI.button(skinRow, "None", function()
		Net.send("skin", { slot = s.equipped, skin = "none" })
	end, if noneActive then C.good else C.panel2, UDim2.fromOffset(96, UI.MinTap))
	noneBtn.LayoutOrder = 1
	noneBtn.TextSize = 15
	for ix, id in s.skins or {} do
		local def = Config.Skins[id]
		if def then
			local active = eq and eq.skin == id
			local b = UI.button(skinRow, def.name, function()
				Net.send("skin", { slot = s.equipped, skin = id })
			end, if active then C.good else UI.rgb(def.color), UDim2.fromOffset(130, UI.MinTap))
			b.LayoutOrder = ix + 1
			b.TextSize = 15
		end
	end
end

local function renderSmelter(s: any)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local status = makeCard(nextOrder(), C.fever)
	leftLabel(status, "OVERNIGHT SMELTER", 20, C.fever, true, 1)
	if s.smelt then
		local def = Config.Ores[s.smelt.ore]
		local matDef = def and Config.Materials[def.material]
		local left = s.smelt.left or 0
		leftLabel(
			status,
			string.format(
				"Smelting %s → %s (%s)",
				if def then def.name else tostring(s.smelt.ore),
				if matDef then matDef.name else "Material",
				if left <= 0 then "READY!" else UI.fmtTime(left) .. " left"
			),
			17,
			C.gold,
			true,
			2
		)
	else
		leftLabel(
			status,
			"Idle. Stand near the Smelter in the hub and drop in an ore to unlock exotic materials while offline.",
			15,
			C.dim,
			false,
			2
		)
	end

	for _, id in { "ember", "void", "star" } do
		local def = Config.Ores[id]
		local mat = Config.Materials[def.material]
		local count = (s.ores and s.ores[id]) or 0
		local card = makeCard(nextOrder(), if count > 0 then C.accent else C.line)
		leftLabel(card, string.format("%s  (Owned: %d)  →  %s", def.name, count, mat.name), 18, C.text, true, 1)
		leftLabel(
			card,
			string.format(
				"Smelt time: %dh · Unlocks %s (%.0f%% DMG, %.0f%% speed)",
				def.smeltHours,
				mat.name,
				(mat.dmg - 1) * 100,
				(mat.speed - 1) * 100
			),
			14,
			C.dim,
			false,
			2
		)
		local b = UI.button(
			card,
			if s.smelt
				then "SMELTER BUSY"
				elseif count > 0 then "SMELT " .. string.upper(def.name)
				else "NEED ORE (bosses / meteors)",
			function()
				Net.send("smelt", { ore = id })
			end,
			if count > 0 and not s.smelt then C.fever else C.panel2
		)
		b.LayoutOrder = 3
	end
end

local function renderMerchant(s: any)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local m = s.merchant or { stock = {}, secs = 0 }
	local head = makeCard(nextOrder(), C.gold)
	leftLabel(head, "ROTATING MERCHANT · refreshes in " .. UI.fmtTime(m.secs or 0), 19, C.gold, true, 1)
	leftLabel(
		head,
		"Stock rotates every 2 hours. Stand near the Merchant stall in the hub to buy.",
		14,
		C.dim,
		false,
		2
	)

	for _, it in m.stock or {} do
		local card = makeCard(nextOrder(), if it.owned then C.good else C.line)
		leftLabel(card, string.format("%s  (%s)", it.name, it.kind), 18, C.text, true, 1)
		local b = UI.button(card, if it.owned then "OWNED" else string.format("BUY  ⚙%d", it.price), function()
			if not it.owned then
				Net.send("buy", { id = it.id })
			end
		end, if it.owned then C.good else C.accent)
		b.LayoutOrder = 2
	end
end

local function renderBoard(s: any)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local head = makeCard(nextOrder(), C.info)
	leftLabel(
		head,
		string.format(
			"BLUEPRINT BOARD · Royalties today: ⚙%d / %d",
			s.royaltyPaid or 0,
			s.royaltyCap or Config.Royalty.DailyCap
		),
		18,
		C.info,
		true,
		1
	)
	leftLabel(
		head,
		string.format(
			"Publish your equipped build (⚙%d) near the Board. Earn ⚙%d every time a player or bot rents it!",
			Config.Royalty.PublishCost,
			Config.Royalty.PerRent
		),
		14,
		C.dim,
		false,
		2
	)
	local eq = s.slots and s.slots[s.equipped]
	local pubBtn = UI.button(
		head,
		string.format("PUBLISH '%s'  (⚙%d)", if eq then eq.name else "Equipped", Config.Royalty.PublishCost),
		function()
			Net.send("publish", { slot = s.equipped })
		end,
		C.accent
	)
	pubBtn.LayoutOrder = 3

	for _, e in s.board or {} do
		local card = makeCard(nextOrder(), if e.mine then C.gold else C.line)
		leftLabel(
			card,
			string.format("%s  by %s%s", e.name, e.author, if e.mine then "  [YOURS]" else ""),
			17,
			if e.mine then C.gold else C.text,
			true,
			1
		)
		leftLabel(
			card,
			string.format("Score %d · %d rents · Lv %d+", e.score or 0, e.rents or 0, e.minLevel or 1),
			14,
			C.dim,
			false,
			2
		)
		if not e.mine then
			local b = UI.button(card, string.format("RENT INTO SLOT  (⚙%d)", Config.Royalty.RentCost), function()
				Net.send("rent", { id = e.id })
			end, C.good)
			b.LayoutOrder = 3
		end
	end
end

local function renderStore(s: any)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local note = makeCard(nextOrder(), C.gold)
	leftLabel(note, "CONVENIENCE & COSMETICS (Studio Stubs)", 19, C.gold, true, 1)
	leftLabel(
		note,
		"Never sells power. Blueprint slots and material skins only. Clicking grants immediately in Studio.",
		14,
		C.dim,
		false,
		2
	)

	-- Blueprint slot stub.
	local slotCard = makeCard(nextOrder(), C.accent)
	local full = (s.slotCount or Config.Slots.Free) >= Config.Slots.Max
	leftLabel(
		slotCard,
		string.format(
			"%s  (%d / %d slots)",
			Config.Monetization.BlueprintSlot.name,
			s.slotCount or Config.Slots.Free,
			Config.Slots.Max
		),
		18,
		C.text,
		true,
		1
	)
	local sb = UI.button(
		slotCard,
		if full
			then "MAX SLOTS UNLOCKED"
			else string.format("UNLOCK  (%d R$ stub)", Config.Monetization.BlueprintSlot.robux),
		function()
			if not full then
				Net.send("store", { product = "slot" })
			end
		end,
		if full then C.good else C.accent
	)
	sb.LayoutOrder = 2

	-- Material skin stubs.
	local ownedSkins: { [string]: boolean } = {}
	for _, id in s.skins or {} do
		ownedSkins[id] = true
	end
	for _, id in Config.Monetization.Skins do
		local def = Config.Skins[id]
		if def then
			local owned = ownedSkins[id] == true
			local card = makeCard(nextOrder(), if owned then C.good else UI.rgb(def.color))
			leftLabel(card, def.name .. " Material Skin", 18, C.text, true, 1)
			local b = UI.button(card, if owned then "OWNED (equip in BAG)" else "UNLOCK SKIN (Studio stub)", function()
				if not owned then
					Net.send("store", { product = id })
				end
			end, if owned then C.good else UI.rgb(def.color))
			b.LayoutOrder = 2
		end
	end
end

local function refresh()
	if not isOpen then
		return
	end
	for _, t in TABS do
		local b = tabButtons[t.id]
		if b then
			b.BackgroundColor3 = if t.id == activeTab then C.accent else C.panel2
		end
	end
	UI.clear(body)
	local s = Net.state
	if not s then
		leftLabel(body, "Loading...", 18, C.dim, false, 1)
		return
	end
	if activeTab == "fight" then
		renderFight(s)
	elseif activeTab == "bag" then
		renderBag(s)
	elseif activeTab == "smelter" then
		renderSmelter(s)
	elseif activeTab == "merchant" then
		renderMerchant(s)
	elseif activeTab == "board" then
		renderBoard(s)
	elseif activeTab == "store" then
		renderStore(s)
	end
end

local function build()
	screen = UI.screen("Menus", 18)
	screen.Enabled = false
	local area = screen.AbsoluteSize
	if area.Y < 100 then
		area = UI.viewport() - Vector2.new(0, 36)
	end
	local w = math.min(area.X - 16, 820)
	local h = math.min(area.Y - 12, 500)

	local shade = UI.frame(screen, UDim2.fromScale(1, 1), nil, Color3.new(0, 0, 0))
	shade.BackgroundTransparency = 0.45

	local panel = UI.frame(screen, UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 0.5), C.bg)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.corner(panel, 14)
	UI.stroke(panel, C.line, 3)

	-- Tab strip (top) + close button.
	local tabBar = UI.frame(panel, UDim2.new(1, -74, 0, 58), UDim2.fromOffset(8, 8), C.bg)
	tabBar.BackgroundTransparency = 1
	UI.list(tabBar, true, 4)
	local tabW = math.max(66, math.floor((w - 98) / #TABS) - 4)
	for ix, t in TABS do
		local b = UI.button(tabBar, t.label, function()
			activeTab = t.id
			refresh()
		end, C.panel2, UDim2.fromOffset(tabW, 56))
		b.TextSize = 14
		b.LayoutOrder = ix
		tabButtons[t.id] = b
	end

	local close = UI.button(panel, "✕", function()
		Menus.close()
	end, C.bad, UDim2.fromOffset(56, 56))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 8)

	-- Scrollable content body.
	body = Instance.new("ScrollingFrame")
	body.Position = UDim2.fromOffset(8, 72)
	body.Size = UDim2.new(1, -16, 1, -80)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ScrollBarThickness = 6
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new()
	body.Parent = panel
	UI.list(body, false, 8)
end

function Menus.isOpen(): boolean
	return isOpen
end

function Menus.open(tab: string?)
	local mapped = if tab == "shop" then "merchant" else (tab or "fight")
	if not tabButtons[mapped] then
		mapped = "fight"
	end
	activeTab = mapped
	Menus.onOpen()
	isOpen = true
	screen.Enabled = true
	refresh()
end

function Menus.close()
	isOpen = false
	screen.Enabled = false
end

function Menus.start()
	build()
	Net.on("state", function()
		if isOpen then
			refresh()
		end
	end)
	Net.on("open", function(d)
		if d.panel and d.panel ~= "forge" then
			Menus.open(d.panel)
		end
	end)
end

return Menus
