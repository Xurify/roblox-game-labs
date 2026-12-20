--!strict
-- Hub & overlay menu: Bazaar, Vault (lockboxes + mutations), Locker (cosmetics/perks/ranked),
-- Crews, Trade and Quests. Mobile-friendly scrolling layout with large buttons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local MetaRemote = Remotes:WaitForChild("Meta", 10) :: RemoteEvent

local Ui = require(script.Parent.Ui)

local Menus = {}

local panel: Frame? = nil
local content: ScrollingFrame? = nil
local tabButtons: { [string]: TextButton } = {}
local activeTab = "shop"
local lastSnap: any = nil

local TABS = {
	{ id = "shop", label = "BAZAAR" },
	{ id = "boxes", label = "VAULT" },
	{ id = "locker", label = "LOCKER" },
	{ id = "crew", label = "CREWS" },
	{ id = "trade", label = "TRADE" },
	{ id = "quests", label = "QUESTS" },
}

local function send(cmd: string, data: any?)
	MetaRemote:FireServer(cmd, data or {})
end

local function clearContent()
	if not content then
		return
	end
	for _, c in content:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
end

local function row(height: number?): Frame
	local f = Ui.frame({
		Size = UDim2.new(1, -8, 0, height or 58),
		BackgroundColor3 = Ui.Palette.card,
		Parent = content,
	})
	Ui.corner(f, 10)
	return f
end

local function findCatalog(id: string): any?
	for _, it in Config.Catalog do
		if it.id == id then
			return it
		end
	end
	return nil
end

local function renderShop(snap: any)
	local ends = math.max(0, (snap.merchantEndsAt or 0) - (snap.serverNow or 0))
	local header = row(38)
	header.BackgroundColor3 = Ui.Palette.bg
	Ui.label({
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		TextColor3 = Ui.Palette.gold,
		Text = `Bazaar Merchant rotates in {Ui.formatTime(ends)} · You have {snap.sparks or 0} Sparks`,
		Parent = header,
	})
	local owned = snap.owned or {}
	for _, offer in (snap.offers or {}) do
		local it = findCatalog(offer.id)
		if not it then
			continue
		end
		local r = row(58)
		Ui.frame({
			Size = UDim2.fromOffset(28, 28),
			Position = UDim2.fromOffset(12, 15),
			BackgroundColor3 = Ui.color(it.color),
			Parent = r,
		})
		Ui.label({
			Size = UDim2.new(1, -210, 1, 0),
			Position = UDim2.fromOffset(50, 0),
			Text = `{it.name} ({string.upper(it.kind)})`,
			Parent = r,
		})
		local b = Ui.button({
			Size = UDim2.fromOffset(140, 44),
			Position = UDim2.new(1, -150, 0, 7),
			BackgroundColor3 = if owned[it.id] then Ui.Palette.line else Ui.Palette.gold,
			TextColor3 = if owned[it.id] then Ui.Palette.text else Color3.fromRGB(20, 20, 26),
			Text = if owned[it.id] then "OWNED" else `{offer.price} Sparks`,
			Parent = r,
		})
		if not owned[it.id] then
			b.Activated:Connect(function()
				send("buy", { id = it.id, merchant = true })
			end)
		end
	end
	local sub = row(34)
	sub.BackgroundColor3 = Ui.Palette.bg
	Ui.label({
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		TextColor3 = Ui.Palette.muted,
		Text = "Catalog (Robux purchases are Studio stubs)",
		Parent = sub,
	})
	for _, it in Config.Catalog do
		if it.level or it.price <= 0 then
			continue
		end
		local r = row(54)
		Ui.label({
			Size = UDim2.new(1, -260, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			Text = `{it.name} · {string.upper(it.kind)}`,
			Parent = r,
		})
		if owned[it.id] then
			Ui.label({
				Size = UDim2.fromOffset(90, 40),
				Position = UDim2.new(1, -100, 0, 7),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextColor3 = Ui.Palette.green,
				Text = "OWNED",
				Parent = r,
			})
		else
			local buyBtn = Ui.button({
				Size = UDim2.fromOffset(120, 40),
				Position = UDim2.new(1, -130, 0, 7),
				Text = `{it.price} S`,
				Parent = r,
			})
			buyBtn.Activated:Connect(function()
				send("buy", { id = it.id })
			end)
			if it.robux then
				local rBtn = Ui.button({
					Size = UDim2.fromOffset(96, 40),
					Position = UDim2.new(1, -234, 0, 7),
					BackgroundColor3 = Ui.Palette.green,
					TextColor3 = Color3.fromRGB(16, 24, 18),
					Text = `{it.robux} R$`,
					Parent = r,
				})
				rBtn.Activated:Connect(function()
					send("buyRobux", { id = it.id })
				end)
			end
		end
	end
end

local function renderBoxes(snap: any)
	local h1 = row(36)
	h1.BackgroundColor3 = Ui.Palette.bg
	Ui.label({
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		TextColor3 = Ui.Palette.blue,
		Text = `Lockbox Slots ({#(snap.boxes or {})}/{Config.Lockbox.Slots}) — tick offline`,
		Parent = h1,
	})
	if #(snap.boxes or {}) == 0 then
		local r = row(46)
		Ui.label({
			Size = UDim2.new(1, -16, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			TextColor3 = Ui.Palette.muted,
			Text = "Win rounds to earn timed Lockboxes!",
			Parent = r,
		})
	end
	for _, b in (snap.boxes or {}) do
		local r = row(58)
		local ready = (b.remaining or 0) <= 0
		Ui.label({
			Size = UDim2.new(1, -170, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			Text = `{b.name} · {if ready then "READY!" else Ui.formatTime(b.remaining)}`,
			Parent = r,
		})
		local btn = Ui.button({
			Size = UDim2.fromOffset(144, 44),
			Position = UDim2.new(1, -154, 0, 7),
			BackgroundColor3 = if ready then Ui.Palette.green else Ui.Palette.gold,
			TextColor3 = Color3.fromRGB(18, 20, 26),
			Text = if ready then "OPEN" else `RUSH ({b.rushCost} S)`,
			Parent = r,
		})
		btn.Activated:Connect(function()
			send("openBox", { index = b.index, rush = not ready })
		end)
	end
	local h2 = row(36)
	h2.BackgroundColor3 = Ui.Palette.bg
	Ui.label({
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		TextColor3 = Ui.Palette.purple,
		Text = `Mutated Ball Vault ({#(snap.vault or {})})`,
		Parent = h2,
	})
	for _, v in (snap.vault or {}) do
		local r = row(54)
		Ui.label({
			Size = UDim2.new(1, -160, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			Text = `{string.upper(v.mutation)} {string.upper(v.ball)} ({v.uid})`,
			Parent = r,
		})
		local sellBtn = Ui.button({
			Size = UDim2.fromOffset(132, 40),
			Position = UDim2.new(1, -142, 0, 7),
			BackgroundColor3 = Ui.Palette.accent,
			Text = "SELL BID",
			Parent = r,
		})
		sellBtn.Activated:Connect(function()
			send("sellVault", { uid = v.uid })
		end)
	end
end

local function renderLocker(snap: any)
	local layers = snap.layers or {}
	local top = row(56)
	Ui.label({
		Size = UDim2.new(1, -170, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		Text = `Ranked: {if layers.ranked then (if snap.ranked then "ON" else "OFF") else "Unlocks Day 4 + Lv 5"} · Skyway: {if layers.skyway
			then "UNLOCKED"
			else "Day 5"}`,
		TextWrapped = true,
		TextSize = 13,
		Parent = top,
	})
	local rBtn = Ui.button({
		Size = UDim2.fromOffset(140, 42),
		Position = UDim2.new(1, -150, 0, 7),
		BackgroundColor3 = if snap.ranked then Ui.Palette.green else Ui.Palette.card,
		Text = if snap.ranked then "RANKED ON" else "RANKED OFF",
		Parent = top,
	})
	rBtn.Activated:Connect(function()
		send("toggleRanked")
	end)
	local eq = snap.equipped or {}
	for _, perk in Config.Perks do
		local unlocked = (snap.level or 1) >= perk.level
		local r = row(52)
		Ui.label({
			Size = UDim2.new(1, -150, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			Text = `{perk.name} (Lv {perk.level}) — {perk.desc}`,
			TextWrapped = true,
			TextSize = 12,
			Parent = r,
		})
		local b = Ui.button({
			Size = UDim2.fromOffset(120, 40),
			Position = UDim2.new(1, -130, 0, 6),
			BackgroundColor3 = if eq.perk == perk.id
				then Ui.Palette.green
				elseif unlocked then Ui.Palette.blue
				else Ui.Palette.line,
			Text = if eq.perk == perk.id then "EQUIPPED" elseif unlocked then "EQUIP" else "LOCKED",
			Parent = r,
		})
		if unlocked then
			b.Activated:Connect(function()
				send("equip", { slot = "perk", id = perk.id })
			end)
		end
	end
	local owned = snap.owned or {}
	for _, it in Config.Catalog do
		if not owned[it.id] then
			continue
		end
		local r = row(50)
		local isEq = eq[it.kind] == it.id
		Ui.label({
			Size = UDim2.new(1, -140, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			Text = `{it.name} ({string.upper(it.kind)})`,
			Parent = r,
		})
		local b = Ui.button({
			Size = UDim2.fromOffset(120, 38),
			Position = UDim2.new(1, -130, 0, 6),
			BackgroundColor3 = if isEq then Ui.Palette.green else Ui.Palette.card,
			Text = if isEq then "EQUIPPED" else "EQUIP",
			Parent = r,
		})
		b.Activated:Connect(function()
			send("equip", { slot = it.kind, id = if isEq then "" else it.id })
		end)
	end
end

local function renderCrew(snap: any)
	local createRow = row(62)
	local nameBox = Instance.new("TextBox")
	nameBox.Size = UDim2.new(1, -170, 0, 42)
	nameBox.Position = UDim2.fromOffset(10, 10)
	nameBox.BackgroundColor3 = Ui.Palette.bg
	nameBox.TextColor3 = Ui.Palette.text
	nameBox.PlaceholderText = "New crew name (3-20 chars)"
	nameBox.Font = Enum.Font.GothamBold
	nameBox.TextSize = 14
	nameBox.Text = ""
	nameBox.Parent = createRow
	Ui.corner(nameBox, 8)
	local cBtn = Ui.button({
		Size = UDim2.fromOffset(142, 42),
		Position = UDim2.new(1, -152, 0, 10),
		BackgroundColor3 = Ui.Palette.accent,
		Text = `CREATE ({Config.Sparks.CrewCreateCost} S)`,
		TextSize = 12,
		Parent = createRow,
	})
	cBtn.Activated:Connect(function()
		send("createCrew", { name = nameBox.Text, pattern = "stripes", c1 = 1, c2 = 9 })
	end)
	if snap.crew then
		local lRow = row(48)
		local lBtn = Ui.button({
			Size = UDim2.fromOffset(140, 36),
			Position = UDim2.fromOffset(10, 6),
			BackgroundColor3 = Ui.Palette.red,
			Text = "LEAVE CREW",
			Parent = lRow,
		})
		lBtn.Activated:Connect(function()
			send("leaveCrew")
		end)
	end
	for _, c in (snap.crews or {}) do
		local r = row(56)
		Ui.frame({
			Size = UDim2.fromOffset(26, 36),
			Position = UDim2.fromOffset(12, 10),
			BackgroundColor3 = Ui.color(c.c1),
			Parent = r,
		})
		Ui.label({
			Size = UDim2.new(1, -190, 1, 0),
			Position = UDim2.fromOffset(48, 0),
			Text = `[{c.tag}] {c.name} · Lv {c.level}`,
			Parent = r,
		})
		local joined = snap.crew == c.id
		local jBtn = Ui.button({
			Size = UDim2.fromOffset(118, 40),
			Position = UDim2.new(1, -128, 0, 8),
			BackgroundColor3 = if joined then Ui.Palette.green else Ui.Palette.blue,
			Text = if joined then "JOINED" else "JOIN",
			Parent = r,
		})
		if not joined then
			jBtn.Activated:Connect(function()
				send("joinCrew", { id = c.id })
			end)
		end
	end
end

local function renderTrade(snap: any)
	local h = row(40)
	h.BackgroundColor3 = Ui.Palette.bg
	Ui.label({
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		TextColor3 = Ui.Palette.green,
		Text = "Trade mutated balls (5% Sparks tax) or accept Bot Bids in Vault.",
		TextSize = 13,
		Parent = h,
	})
	if snap.trade then
		local t = snap.trade
		local r = row(70)
		Ui.label({
			Size = UDim2.new(1, -20, 0, 26),
			Position = UDim2.fromOffset(12, 6),
			Text = `Trading with {t.partnerName} · Ready: {if t.ready then "YES" else "NO"}`,
			Parent = r,
		})
		local okBtn = Ui.button({
			Size = UDim2.fromOffset(140, 32),
			Position = UDim2.fromOffset(12, 34),
			BackgroundColor3 = Ui.Palette.green,
			TextColor3 = Color3.fromRGB(16, 22, 18),
			Text = "READY / CONFIRM",
			TextSize = 12,
			Parent = r,
		})
		okBtn.Activated:Connect(function()
			local first = (snap.vault or {})[1]
			send("tradeOffer", { vault = if first then { first.uid } else {}, sparks = 0, ready = true })
		end)
		local cxBtn = Ui.button({
			Size = UDim2.fromOffset(110, 32),
			Position = UDim2.fromOffset(162, 34),
			BackgroundColor3 = Ui.Palette.red,
			Text = "CANCEL",
			TextSize = 12,
			Parent = r,
		})
		cxBtn.Activated:Connect(function()
			send("tradeCancel")
		end)
		return
	end
	if #(snap.players or {}) == 0 then
		local r = row(48)
		Ui.label({
			Size = UDim2.new(1, -16, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			TextColor3 = Ui.Palette.muted,
			Text = "No other players in this server. Use Vault -> SELL BID for solo trades.",
			TextWrapped = true,
			TextSize = 13,
			Parent = r,
		})
	end
	for _, pl in (snap.players or {}) do
		local r = row(52)
		Ui.label({
			Size = UDim2.new(1, -150, 1, 0),
			Position = UDim2.fromOffset(12, 0),
			Text = pl.name,
			Parent = r,
		})
		local btn = Ui.button({
			Size = UDim2.fromOffset(120, 38),
			Position = UDim2.new(1, -130, 0, 7),
			BackgroundColor3 = Ui.Palette.green,
			TextColor3 = Color3.fromRGB(16, 22, 18),
			Text = "TRADE",
			Parent = r,
		})
		btn.Activated:Connect(function()
			send("tradeStart", { targetId = pl.id })
		end)
	end
end

local function renderQuests(snap: any)
	local w = snap.weekly or {}
	local wRow = row(74)
	Ui.label({
		Size = UDim2.new(1, -160, 0, 26),
		Position = UDim2.fromOffset(12, 8),
		TextColor3 = Ui.Palette.gold,
		Text = `Weekly Remix: {w.remix and w.remix.name or ""}`,
		Parent = wRow,
	})
	Ui.label({
		Size = UDim2.new(1, -160, 0, 28),
		Position = UDim2.fromOffset(12, 34),
		TextColor3 = Ui.Palette.muted,
		TextWrapped = true,
		TextSize = 12,
		Text = `Catches: {w.catches or 0}/{w.goal or 60} · {w.remix and w.remix.desc or ""}`,
		Parent = wRow,
	})
	local canClaim = not w.claimed and (w.catches or 0) >= (w.goal or 60)
	local wBtn = Ui.button({
		Size = UDim2.fromOffset(132, 46),
		Position = UDim2.new(1, -142, 0, 14),
		BackgroundColor3 = if w.claimed then Ui.Palette.line elseif canClaim then Ui.Palette.green else Ui.Palette.card,
		Text = if w.claimed then "CLAIMED" elseif canClaim then "CLAIM" else "IN PROGRESS",
		TextSize = 12,
		Parent = wRow,
	})
	if canClaim then
		wBtn.Activated:Connect(function()
			send("claimWeekly")
		end)
	end
	for _, q in (snap.quests or {}) do
		local r = row(58)
		Ui.label({
			Size = UDim2.new(1, -140, 0, 26),
			Position = UDim2.fromOffset(12, 6),
			Text = `{q.name} ({q.progress}/{q.goal})`,
			Parent = r,
		})
		Ui.label({
			Size = UDim2.new(1, -140, 0, 20),
			Position = UDim2.fromOffset(12, 30),
			TextColor3 = Ui.Palette.gold,
			TextSize = 12,
			Text = `+{q.sparks} Sparks  +{q.xp} XP`,
			Parent = r,
		})
		Ui.label({
			Size = UDim2.fromOffset(110, 40),
			Position = UDim2.new(1, -120, 0, 9),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = if q.claimed then Ui.Palette.green else Ui.Palette.muted,
			Text = if q.claimed then "DONE" else "ACTIVE",
			Parent = r,
		})
	end
end

local function render()
	if not lastSnap then
		return
	end
	clearContent()
	for id, b in tabButtons do
		b.BackgroundColor3 = if id == activeTab then Ui.Palette.accent else Ui.Palette.card
	end
	if activeTab == "shop" then
		renderShop(lastSnap)
	elseif activeTab == "boxes" then
		renderBoxes(lastSnap)
	elseif activeTab == "locker" then
		renderLocker(lastSnap)
	elseif activeTab == "crew" then
		renderCrew(lastSnap)
	elseif activeTab == "trade" then
		renderTrade(lastSnap)
	elseif activeTab == "quests" then
		renderQuests(lastSnap)
	end
end

function Menus.init(playerGui: PlayerGui)
	local sg = Ui.screen(playerGui, "MenuGui", 20)
	local f = Ui.frame({
		Size = UDim2.fromScale(0.84, 0.78),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Ui.Palette.bg,
		Visible = false,
		Parent = sg,
	})
	Ui.corner(f, 16)
	Ui.stroke(f, Ui.Palette.line, 2)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(680, 500)
	limit.Parent = f
	panel = f

	local bar = Ui.frame({
		Size = UDim2.new(1, -72, 0, 48),
		Position = UDim2.fromOffset(10, 10),
		BackgroundTransparency = 1,
		Parent = f,
	})
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 6)
	layout.Parent = bar
	for _, t in TABS do
		local b = Ui.button({
			Size = UDim2.new(1 / #TABS, -6, 1, 0),
			Text = t.label,
			TextSize = 12,
			BackgroundColor3 = Ui.Palette.card,
			Parent = bar,
		})
		local id = t.id
		b.Activated:Connect(function()
			activeTab = id
			render()
		end)
		tabButtons[id] = b
	end
	local close = Ui.button({
		Size = UDim2.fromOffset(48, 48),
		Position = UDim2.new(1, -58, 0, 10),
		BackgroundColor3 = Ui.Palette.red,
		Text = "X",
		Parent = f,
	})
	close.Activated:Connect(function()
		if panel then
			panel.Visible = false
		end
	end)

	local sc = Instance.new("ScrollingFrame")
	sc.Size = UDim2.new(1, -20, 1, -76)
	sc.Position = UDim2.fromOffset(10, 66)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 6
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.new()
	sc.Parent = f
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = sc
	content = sc
end

function Menus.toggle(tab: string?)
	if not panel then
		return
	end
	if tab then
		activeTab = tab
		panel.Visible = true
		send("sync")
		render()
	else
		panel.Visible = not panel.Visible
		if panel.Visible then
			send("sync")
			render()
		end
	end
end

function Menus.onMeta(snap: any)
	lastSnap = snap
	if panel and panel.Visible then
		render()
	end
end

return Menus
