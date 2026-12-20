--!strict
-- Green Room hub modal panels: Wardrobe, Prop Cart, Costume Workshop, Swap Meet (Fennel + player),
-- Weekly Call Sheet, Gift Shop (Studio stubs), and Director's Chair (Queue + Perks + Themes).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local Panels = {}

local sendFn: (action: string, payload: any?) -> () = function(_action: string, _payload: any?) end
local modal: Frame
local titleLabel: TextLabel
local subLabel: TextLabel
local scroll: ScrollingFrame
local openId: string? = nil
local profile: { [string]: any }? = nil
local tradeState: { [string]: any }? = nil
local selectedTradeUids: { number } = {}

local function clearContent()
	for _, child in scroll:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function sectionRow(text: string, height: number?): Frame
	local f = Ui.frame(scroll, UDim2.new(1, -12, 0, height or 62), nil, Ui.Palette.card, 0.05)
	Ui.corner(f, 12)
	Ui.stroke(f, Ui.Palette.border, 1.2, 0.35)
	Ui.label(f, text, UDim2.new(1, -160, 1, -8), UDim2.fromOffset(12, 4), 13, Ui.Palette.text, Enum.Font.GothamBold)
	return f
end

local function renderWardrobe(p: { [string]: any })
	titleLabel.Text = "WARDROBE & CRATES"
	subLabel.Text = `Pity timer: {p.pity}/{Config.PityRolls} until guaranteed mutation • Coins: {p.coins}`
	local crateRow = Ui.frame(scroll, UDim2.new(1, -12, 0, 66), nil, Ui.Palette.bg, 1)
	Ui.list(crateRow, Enum.FillDirection.Horizontal, 8)
	local b1 = Ui.button(
		crateRow,
		`Wardrobe\n{Config.Crates.Wardrobe.price}c`,
		UDim2.fromOffset(132, 58),
		nil,
		Ui.Palette.gold,
		function()
			sendFn("openCrate", { kind = "Wardrobe" })
		end,
		13
	)
	b1.TextColor3 = Color3.fromRGB(22, 16, 36)
	Ui.button(
		crateRow,
		`Free ({p.freeCrates})`,
		UDim2.fromOffset(120, 58),
		nil,
		if (p.freeCrates or 0) > 0 then Ui.Palette.mint else Ui.Palette.card,
		function()
			sendFn("openCrate", { kind = "Free" })
		end,
		13
	).TextColor3 = if (
			p.freeCrates or 0
		) > 0
		then Color3.fromRGB(22, 16, 36)
		else Ui.Palette.muted
	Ui.button(
		crateRow,
		`Encore ({p.encoreCrates})`,
		UDim2.fromOffset(126, 58),
		nil,
		if (p.encoreCrates or 0) > 0 then Ui.Palette.pink else Ui.Palette.card,
		function()
			sendFn("openCrate", { kind = "Encore" })
		end,
		13
	)

	-- Emotes quick row
	local emoteRow = Ui.frame(scroll, UDim2.new(1, -12, 0, 60), nil, Ui.Palette.bg, 1)
	Ui.list(emoteRow, Enum.FillDirection.Horizontal, 6)
	for _, eid in p.emotes or {} do
		local def = (Config.Emotes :: any)[eid]
		if def then
			Ui.button(emoteRow, `{def.icon} {def.name}`, UDim2.fromOffset(126, 56), nil, Ui.Palette.card, function()
				sendFn("emote", { id = eid })
			end, 11)
		end
	end

	for _, it in p.inventory or {} do
		local eq = p.equipped == it.uid
		local row = sectionRow(`{it.label}\n{it.rarity} • Value {it.value}`, 62)
		local rcol = (Ui.RarityColor :: any)[it.rarity] or Ui.Palette.border
		Ui.stroke(row, rcol, 1.5, 0.25)
		local btn = Ui.button(
			row,
			if eq then "EQUIPPED" else "EQUIP",
			UDim2.fromOffset(124, 52),
			UDim2.new(1, -134, 0, 5),
			if eq then Ui.Palette.mint else Ui.Palette.pink,
			function()
				sendFn("equip", { uid = it.uid })
			end,
			13
		)
		if eq then
			btn.TextColor3 = Color3.fromRGB(22, 16, 36)
		end
	end
end

local function renderCart(p: { [string]: any })
	local m = p.merchant
	titleLabel.Text = "PROP CART MERCHANT"
	subLabel.Text = `Rotates in {Ui.formatTime((m.endsAt or p.now) - p.now)} • Coins: {p.coins}`
	for i, s in m.stock or {} do
		local idx = i
		local row = sectionRow(`{s.label}\n{s.rarity} • {s.price} coins`, 66)
		local btn = Ui.button(
			row,
			if s.bought then "SOLD" else `BUY {s.price}c`,
			UDim2.fromOffset(132, 54),
			UDim2.new(1, -140, 0, 6),
			if s.bought then Ui.Palette.card else Ui.Palette.gold,
			function()
				if not s.bought then
					sendFn("buyCart", { slot = idx, epoch = m.epoch })
				end
			end,
			13
		)
		if not s.bought then
			btn.TextColor3 = Color3.fromRGB(22, 16, 36)
		end
	end
end

local function renderWorkshop(p: { [string]: any })
	local jobs = p.workshop or {}
	titleLabel.Text = "COSTUME WORKSHOP"
	subLabel.Text = `Benches used: {#jobs}/{p.workshopSlots} • Come back when stitches finish!`
	local startRow = Ui.frame(scroll, UDim2.new(1, -12, 0, 66), nil, Ui.Palette.bg, 1)
	Ui.list(startRow, Enum.FillDirection.Horizontal, 8)
	for _, jid in { "Quick", "Overnight" } do
		local def = (Config.Workshop.Jobs :: any)[jid]
		Ui.button(
			startRow,
			`{def.name}\n{Ui.formatTime(def.seconds)} • {def.cost}c`,
			UDim2.fromOffset(195, 58),
			nil,
			Ui.Palette.cyan,
			function()
				sendFn("workshopStart", { job = jid })
			end,
			12
		).TextColor3 =
			Color3.fromRGB(20, 14, 34)
	end
	if #jobs == 0 then
		sectionRow("No active stitches. Start a Quick or Overnight job above!", 58)
	end
	for _, j in jobs do
		local left = math.max(0, (j.readyAt or 0) - p.now)
		local ready = left <= 0
		local row =
			sectionRow(`{j.name}\n{if ready then "READY TO COLLECT!" else "Ready in " .. Ui.formatTime(left)}`, 64)
		Ui.button(
			row,
			if ready then "COLLECT" else Ui.formatTime(left),
			UDim2.fromOffset(132, 54),
			UDim2.new(1, -140, 0, 5),
			if ready then Ui.Palette.mint else Ui.Palette.card,
			function()
				sendFn("workshopCollect", {})
			end,
			13
		).TextColor3 = if ready
			then Color3.fromRGB(20, 14, 34)
			else Ui.Palette.muted
	end
end

local function renderTrade(p: { [string]: any })
	titleLabel.Text = "SWAP MEET"
	if tradeState and tradeState.open then
		subLabel.Text = `Trading with {tradeState.partner} • Select outfits to offer`
		local confirmRow = Ui.frame(scroll, UDim2.new(1, -12, 0, 62), nil, Ui.Palette.bg, 1)
		Ui.list(confirmRow, Enum.FillDirection.Horizontal, 8)
		Ui.button(confirmRow, "CONFIRM", UDim2.fromOffset(140, 56), nil, Ui.Palette.mint, function()
			sendFn("tradeConfirm", { version = tradeState and tradeState.version or 0 })
		end, 13).TextColor3 =
			Color3.fromRGB(20, 14, 34)
		Ui.button(confirmRow, "CANCEL", UDim2.fromOffset(120, 56), nil, Ui.Palette.danger, function()
			sendFn("tradeCancel", {})
		end, 13)
		for _, it in p.inventory or {} do
			local uid = it.uid
			local picked = table.find(selectedTradeUids, uid) ~= nil
			local row = sectionRow(`{it.label} (Val {it.value})`, 56)
			Ui.button(
				row,
				if picked then "OFFERED" else "OFFER",
				UDim2.fromOffset(118, 48),
				UDim2.new(1, -126, 0, 4),
				if picked then Ui.Palette.gold else Ui.Palette.card,
				function()
					local i = table.find(selectedTradeUids, uid)
					if i then
						table.remove(selectedTradeUids, i)
					else
						table.insert(selectedTradeUids, uid)
					end
					sendFn("tradeOffer", { uids = selectedTradeUids })
					Panels.render()
				end,
				12
			).TextColor3 = if picked
				then Color3.fromRGB(20, 14, 34)
				else Ui.Palette.text
		end
		return
	end
	subLabel.Text = "Fennel (bot trader) is always online. Select your outfits below, then pick a swap!"
	for i, s in (p.fennel and p.fennel.stock) or {} do
		local slot = i
		local need = math.ceil((s.value or 10) * 0.9)
		local row = sectionRow(`Fennel: {s.label}\n{s.rarity} • Needs {need} trade value`, 64)
		Ui.button(
			row,
			if s.bought then "TRADED" else "SWAP",
			UDim2.fromOffset(120, 54),
			UDim2.new(1, -128, 0, 5),
			if s.bought then Ui.Palette.card else Ui.Palette.mint,
			function()
				if not s.bought then
					sendFn("fennelTrade", { slot = slot, uids = selectedTradeUids })
					selectedTradeUids = {}
				end
			end,
			13
		).TextColor3 = if s.bought
			then Ui.Palette.muted
			else Color3.fromRGB(20, 14, 34)
	end
	-- Offer picker for Fennel
	for _, it in p.inventory or {} do
		local uid = it.uid
		local picked = table.find(selectedTradeUids, uid) ~= nil
		local row = sectionRow(`Your: {it.label} (Val {it.value})`, 52)
		Ui.button(
			row,
			if picked then "PICKED" else "PICK",
			UDim2.fromOffset(108, 44),
			UDim2.new(1, -116, 0, 4),
			if picked then Ui.Palette.gold else Ui.Palette.card,
			function()
				local i = table.find(selectedTradeUids, uid)
				if i then
					table.remove(selectedTradeUids, i)
				else
					table.insert(selectedTradeUids, uid)
				end
				Panels.render()
			end,
			12
		).TextColor3 = if picked
			then Color3.fromRGB(20, 14, 34)
			else Ui.Palette.text
	end
	for _, pl in Players:GetPlayers() do
		if pl ~= Players.LocalPlayer then
			local row = sectionRow(`Player: {pl.DisplayName}`, 56)
			Ui.button(row, "INVITE", UDim2.fromOffset(118, 48), UDim2.new(1, -126, 0, 4), Ui.Palette.cyan, function()
				sendFn("tradeInvite", { userId = pl.UserId })
			end, 12).TextColor3 =
				Color3.fromRGB(20, 14, 34)
		end
	end
end

local function renderWeekly(p: { [string]: any })
	local w = p.weekly
	titleLabel.Text = "WEEKLY CALL SHEET"
	subLabel.Text = `Featured Mutation: {w.featured} • Resets in {Ui.formatTime((w.endsAt or p.now) - p.now)}`
	for _, ch in w.challenges or {} do
		local done = (ch.progress or 0) >= (ch.goal or 1)
		local row = sectionRow(`{ch.label}\n{ch.progress} / {ch.goal}`, 64)
		Ui.button(
			row,
			if ch.claimed then "CLAIMED" elseif done then "CLAIM" else "ACTIVE",
			UDim2.fromOffset(124, 54),
			UDim2.new(1, -132, 0, 5),
			if ch.claimed then Ui.Palette.card elseif done then Ui.Palette.gold else Ui.Palette.card,
			function()
				if done and not ch.claimed then
					sendFn("weeklyClaim", { id = ch.id })
				end
			end,
			13
		).TextColor3 = if done
				and not ch.claimed
			then Color3.fromRGB(20, 14, 34)
			else Ui.Palette.muted
	end
	local fRow = sectionRow(`WEEKLY FINALE\nGuaranteed {w.featured} mutated outfit!`, 68)
	Ui.button(
		fRow,
		if w.bonusClaimed then "CLAIMED" else "CLAIM",
		UDim2.fromOffset(124, 56),
		UDim2.new(1, -132, 0, 6),
		if w.bonusClaimed then Ui.Palette.card else Ui.Palette.pink,
		function()
			if not w.bonusClaimed then
				sendFn("weeklyClaim", { id = "Bonus" })
			end
		end,
		13
	)
end

local function renderShop(p: { [string]: any })
	titleLabel.Text = "GIFT SHOP (COSMETICS ONLY)"
	subLabel.Text = if p.studio then "Studio mode: purchases are simulated for free." else "Opens at launch."
	for _, e in Config.Shop do
		local owned = p.purchases and p.purchases[e.id] == true
		local row = sectionRow(`{e.label}\nCosmetic • R$ {e.robux}`, 62)
		Ui.button(
			row,
			if owned then "OWNED" else `R$ {e.robux}`,
			UDim2.fromOffset(124, 52),
			UDim2.new(1, -132, 0, 5),
			if owned then Ui.Palette.card else Color3.fromRGB(165, 100, 255),
			function()
				if not owned then
					sendFn("shopBuy", { id = e.id })
				end
			end,
			13
		)
	end
end

local function renderDirector(p: { [string]: any })
	titleLabel.Text = "DIRECTOR'S CHAIR"
	local qText = if p.directorQueue then `Queued (#{p.directorQueue})` else "Not queued"
	subLabel.Text = `Tokens: {p.tokens} (cost {Config.Director.TokenCost}) • Day {p.accountDay} • {qText}`
	local qRow =
		sectionRow("Take control of the next episode as Show Director!\nSpend Chaos Energy on 5 arena-wide events.", 68)
	local queued = p.directorQueue ~= nil
	Ui.button(
		qRow,
		if queued then "LEAVE QUEUE" else "JOIN QUEUE",
		UDim2.fromOffset(136, 56),
		UDim2.new(1, -144, 0, 6),
		if queued then Ui.Palette.card else Ui.Palette.danger,
		function()
			sendFn("directorQueue", { leave = queued })
		end,
		12
	)
	for _, pk in p.perks or {} do
		local row = sectionRow(`{pk.name} (Day {pk.unlockDay})\n{pk.desc}`, 62)
		local btn = Ui.button(
			row,
			if not pk.unlocked then `DAY {pk.unlockDay}` elseif pk.equipped then "ON" else "EQUIP",
			UDim2.fromOffset(118, 52),
			UDim2.new(1, -126, 0, 5),
			if not pk.unlocked then Ui.Palette.card elseif pk.equipped then Ui.Palette.mint else Ui.Palette.pink,
			function()
				if pk.unlocked then
					sendFn("perk", { id = pk.id })
				end
			end,
			13
		)
		if pk.equipped then
			btn.TextColor3 = Color3.fromRGB(20, 14, 34)
		end
	end
	for _, tid in p.themes or {} do
		local def = (Config.Themes :: any)[tid]
		local eq = p.equippedTheme == tid
		local row = sectionRow(`Stage Theme: {if def then def.name else tid}`, 56)
		Ui.button(
			row,
			if eq then "ACTIVE" else "USE",
			UDim2.fromOffset(110, 48),
			UDim2.new(1, -118, 0, 4),
			if eq then Ui.Palette.gold else Ui.Palette.card,
			function()
				sendFn("theme", { id = tid })
			end,
			12
		).TextColor3 = if eq
			then Color3.fromRGB(20, 14, 34)
			else Ui.Palette.text
	end
end

function Panels.init(send: (action: string, payload: any?) -> ())
	sendFn = send
	local root = Ui.gui()
	modal = Ui.frame(root, UDim2.fromOffset(500, 440), UDim2.new(0.5, -250, 0.5, -220), Ui.Palette.panel, 0.03)
	Ui.corner(modal, 18)
	Ui.stroke(modal, Ui.Palette.border, 2, 0.2)
	modal.Visible = false

	titleLabel = Ui.label(
		modal,
		"PANEL",
		UDim2.new(1, -86, 0, 32),
		UDim2.fromOffset(16, 12),
		20,
		Ui.Palette.gold,
		Enum.Font.FredokaOne
	)
	subLabel = Ui.label(modal, "", UDim2.new(1, -86, 0, 22), UDim2.fromOffset(16, 42), 12, Ui.Palette.muted)
	Ui.button(modal, "X", UDim2.fromOffset(56, 56), UDim2.new(1, -66, 0, 8), Ui.Palette.card, function()
		Panels.close()
	end, 18)

	scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -24, 1, -82)
	scroll.Position = UDim2.fromOffset(12, 70)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = modal
	Ui.list(scroll, Enum.FillDirection.Vertical, 8)
	Ui.pad(scroll, 4, 4, 8, 4)
end

function Panels.render()
	local p = profile
	if not openId or not p then
		return
	end
	clearContent()
	if openId == "wardrobe" then
		renderWardrobe(p)
	elseif openId == "cart" then
		renderCart(p)
	elseif openId == "workshop" then
		renderWorkshop(p)
	elseif openId == "trade" then
		renderTrade(p)
	elseif openId == "weekly" then
		renderWeekly(p)
	elseif openId == "shop" then
		renderShop(p)
	elseif openId == "director" then
		renderDirector(p)
	end
end

function Panels.open(id: string)
	openId = id
	modal.Visible = true
	sendFn("requestProfile", {})
	Panels.render()
end

function Panels.close()
	openId = nil
	modal.Visible = false
end

function Panels.updateProfile(p: { [string]: any })
	profile = p
	if modal.Visible then
		Panels.render()
	end
end

function Panels.updateTrade(t: { [string]: any })
	tradeState = t
	if t.open then
		openId = "trade"
		modal.Visible = true
	end
	Panels.render()
end

return Panels
