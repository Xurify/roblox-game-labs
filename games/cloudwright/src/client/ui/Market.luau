--!strict
-- The market: a striped awning over the merchant's crates, other captains' stalls, and your own.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bazaar = require(ReplicatedStorage.Shared.Sim.Bazaar)
local Config = require(ReplicatedStorage.Shared.Config)

local Art = require(script.Parent.Parent.Art)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local ShipArt = require(script.Parent.Parent.ShipArt)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Intent = Remotes:WaitForChild("Intent", 10) :: RemoteEvent

local Market = {}

local C = Color3.fromRGB
local W, H = 930, 640
local STALLS = 6
local NAMES = Config.MaterialNames :: any

local function round(f: Instance, r: UDim?)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(1, 0)
	c.Parent = f
end

-- Red and cream canvas with a scalloped hem.
local function awning(parent: Frame, w: number)
	local n = 20
	local step = w / n
	local shade = Look.box(parent, w - 8, 18, UDim2.fromOffset(4, 62))
	shade.BackgroundTransparency = 0.82
	shade.BackgroundColor3 = C(80, 40, 30)
	shade.ZIndex = 3
	for i = 0, n - 1 do
		local color = if i % 2 == 0 then Art.Red else C(255, 240, 214)
		local strip = Look.box(parent, step + 1, 74, UDim2.fromOffset(i * step, -14))
		strip.BackgroundTransparency = 0
		strip.BackgroundColor3 = color
		strip.ZIndex = 5
		round(strip, UDim.new(0, 16))
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C(255, 255, 255)),
			ColorSequenceKeypoint.new(0.7, C(240, 226, 220)),
			ColorSequenceKeypoint.new(0.76, C(196, 170, 170)),
			ColorSequenceKeypoint.new(0.82, C(255, 250, 244)),
			ColorSequenceKeypoint.new(1, C(226, 204, 200)),
		})
		g.Parent = strip
	end
	local pole = Look.panel(parent, "brass", w + 20, 14, UDim2.fromOffset(-10, -20))
	pole.ZIndex = 6
end

-- A pot of dye, in the colour it paints.
local function pot(parent: Instance, color: Color3, size: number, pos: UDim2): Frame
	local f = Look.box(parent, size, size, pos, Vector2.new(0.5, 0.5))
	local cup = Look.box(f, size * 0.74, size * 0.62, UDim2.fromScale(0.5, 0.98), Vector2.new(0.5, 1))
	cup.BackgroundTransparency = 0
	cup.BackgroundColor3 = Art.Copper
	round(cup, UDim.new(0.3, 0))
	local edge = Instance.new("UIStroke")
	edge.Color = Art.TimberDark
	edge.Thickness = 2.5
	edge.Parent = cup
	local top = Look.box(f, size * 0.84, size * 0.36, UDim2.fromScale(0.5, 0.4), Vector2.new(0.5, 0.5))
	top.BackgroundTransparency = 0
	top.BackgroundColor3 = color
	round(top)
	local rim = edge:Clone()
	rim.Parent = top
	local glint = Look.box(top, size * 0.24, size * 0.08, UDim2.fromScale(0.34, 0.36), Vector2.new(0.5, 0.5))
	glint.BackgroundTransparency = 0.4
	glint.BackgroundColor3 = C(255, 255, 255)
	round(glint)
	return f
end

local function dyeColor(item: string): Color3
	local kind, index = string.match(item, "^(%a+)_(%w+)$")
	local i = if index == "prism" then 99 else tonumber(index) or 1
	return if kind == "sail" then ShipArt.sailColor(i) else ShipArt.hullColor(i)
end

function Market.make(frame: Frame): any
	local state: any = nil
	local market: any = nil
	local restock = 0 -- os.clock when the merchant sails
	local isShown = false

	Look.panel(frame, "note", W, H).ZIndex = 1
	local left = Look.box(frame, W, H)
	left.ZIndex = 2
	awning(left, W)
	local head = Look.title(left, "The merchant's crates", 36, Art.Ink)
	Look.at(head, 32, 78, 420, 46)
	local clock = Icons.make(left, "clock", 24, Art.Copper)
	clock.Position = UDim2.fromOffset(628, 90)
	local timer = Look.text(left, "", 21, Art.InkSoft, true)
	Look.at(timer, 660, 88, 244, 30)
	Look.right(timer)
	local shelf = Look.box(left, W, 220, UDim2.fromOffset(0, 128))
	shelf.ZIndex = 3
	local second = Look.title(left, "Other captains' stalls", 32, Art.Ink)
	Look.at(second, 32, 356, 420, 40)
	local lane = Look.box(left, W, 230, UDim2.fromOffset(0, 402))
	lane.ZIndex = 3

	-- Your own stall.
	local card = Look.box(frame, 490, H, UDim2.fromOffset(950, 0))
	card.ZIndex = 2
	Look.panel(card, "note", 490, H).ZIndex = 1
	local mine = Look.box(card, 490, H)
	mine.ZIndex = 2
	Look.at(Look.title(mine, "Your stall", 40, Art.Ink), 32, 22, 260, 50)
	local ask = Look.text(mine, "Pick something to sell", 20, Art.InkSoft)
	Look.at(ask, 34, 70, 420, 28)

	local item = "timber"
	local qty, price = 5, 0
	local wares: { [string]: { face: ImageButton, count: TextLabel, tick: Frame } } = {}
	local qtyWord: TextLabel, priceWord: TextLabel
	local put: Look.Button

	local function band(): (number, number)
		return Bazaar.priceBand(Config, item, qty)
	end
	local function have(): number
		return tonumber(state and state.wallet and state.wallet[item]) or 0
	end
	local function drawSale(moved: boolean?)
		for id, w in wares do
			local n = tonumber(state and state.wallet and state.wallet[id]) or 0
			w.count.Text = Art.short(n)
			w.tick.Visible = id == item
			w.face.ImageTransparency = if n > 0 then 0 else 0.45
			w.count.TextTransparency = if n > 0 then 0 else 0.4
		end
		local own = have()
		ask.Text = if own > 0
			then string.format("%s: you carry %s", Goods.name(item, NAMES), Art.commas(own))
			else string.format("No %s in your stores yet", string.lower(Goods.name(item, NAMES)))
		qtyWord.Text = tostring(qty)
		priceWord.Text = Art.commas(price)
		if moved then
			Motion.pop(qtyWord, 0.12)
			Motion.pop(priceWord, 0.12)
		end
		put.set(if own >= qty then "Put it out" else "Not enough", if own >= qty then "red" else "off", own >= qty)
	end
	local function fair()
		price = math.floor(((Config.ReferencePrice :: any)[item] or 10) * qty)
	end
	fair()

	for i, id in Goods.Order do
		local col, row = (i - 1) % 6, 0
		local b = Look.button(mine, {
			name = "Ware_" .. id,
			text = "",
			w = 64,
			h = 84,
			kind = "sail",
			pos = UDim2.fromOffset(32 + col * 72, 108 + row * 92),
			click = function()
				item = id
				qty = math.clamp(qty, 1, 99)
				fair()
				drawSale(true)
			end,
		})
		Goods.icon(b.face, id, 44, UDim2.new(0.5, 0, 0.5, -12), Vector2.new(0.5, 0.5))
		local count = Look.text(b.face, "0", 19, Art.Ink, true)
		count.AnchorPoint = Vector2.new(0.5, 1)
		count.Position = UDim2.new(0.5, 0, 0.5, 38)
		count.Size = UDim2.fromOffset(64, 24)
		Look.centre(count)
		local tick = Look.box(b.face, 40, 5, UDim2.new(0.5, 0, 0.5, 44), Vector2.new(0.5, 0))
		tick.BackgroundTransparency = 0
		tick.BackgroundColor3 = Art.Red
		round(tick)
		wares[id] = { face = b.face, count = count, tick = tick }
	end

	local function stepper(y: number, word: string, coin: boolean, step: (number) -> ()): TextLabel
		Look.at(Look.text(mine, word, 21, Art.InkSoft, true), 36, y + 14, 130, 30)
		for _, s in { -1, 1 } do
			Look.button(mine, {
				name = word .. (if s < 0 then "Less" else "More"),
				text = if s < 0 then "-" else "+",
				w = 58,
				h = 56,
				kind = "brass",
				size = 32,
				pos = UDim2.fromOffset(if s < 0 then 170 else 394, y),
				click = function()
					step(s)
				end,
			})
		end
		if coin then
			Look.coin(mine, 32, UDim2.fromOffset(258, y + 28), Vector2.new(0.5, 0.5))
		end
		local l = Look.text(mine, "", 32, Art.Ink, true)
		Look.at(l, if coin then 278 else 236, y + 8, if coin then 108 else 150, 40)
		Look.centre(l)
		return l
	end
	qtyWord = stepper(206, "Amount", false, function(s)
		local was = qty
		qty = math.clamp(if qty == 1 and s > 0 then 5 else qty + s * 5, 1, 99)
		if qty ~= was then
			price = math.floor(price / was * qty + 0.5)
		end
		drawSale(true)
	end)
	priceWord = stepper(272, "Price", true, function(s)
		local lo, hi = band()
		price = math.clamp(price + s * math.max(1, math.floor(price * 0.1)), lo, hi)
		drawSale(true)
	end)
	put = Look.button(mine, {
		name = "PutOut",
		text = "Put it out",
		w = 420,
		h = 62,
		kind = "red",
		size = 26,
		pos = UDim2.fromOffset(35, 342),
		sound = "stow",
		click = function()
			Intent:FireServer("bazaarList", { item = item, qty = qty, price = price })
		end,
	})
	local rule = Look.box(mine, 420, 2, UDim2.fromOffset(35, 424))
	rule.BackgroundColor3 = Art.InkSoft
	rule.BackgroundTransparency = 0.65
	Look.at(Look.title(mine, "Ship paints for sale", 30, Art.Ink), 34, 430, 400, 40)
	local plans = Look.box(mine, 490, 150, UDim2.fromOffset(0, 474))

	local function purse(): number
		return tonumber(state and state.wallet and state.wallet.gleam) or 0
	end

	-- A price tag you press: brass when you can pay, faded when you cannot.
	local function tag(
		parent: Instance,
		name: string,
		cost: number,
		w: number,
		pos: UDim2,
		click: () -> ()
	): Look.Button
		local ok = purse() >= cost
		local b = Look.button(parent, {
			name = name,
			text = "",
			w = w,
			h = 52,
			kind = if ok then "brass" else "off",
			pos = pos,
			sound = "buy",
			click = click,
		})
		b.set("", nil, ok)
		local text = Art.commas(cost)
		local tw = #text * 14
		Look.coin(b.face, 28, UDim2.new(0.5, -tw / 2 - 4, 0.5, 0), Vector2.new(0.5, 0.5))
		local l = Look.text(b.face, text, 25, if ok then Art.Ink else Art.InkSoft, true)
		l.AnchorPoint = Vector2.new(0, 0.5)
		l.Position = UDim2.new(0.5, -tw / 2 + 16, 0.5, 0)
		l.Size = UDim2.fromOffset(tw + 20, 32)
		return b
	end

	local function drawShelf()
		shelf:ClearAllChildren()
		for i, o in market.merchant or {} do
			local x = 28 + (i - 1) * 220
			local cell = Look.box(shelf, 208, 214, UDim2.fromOffset(x, 0))
			local back = Look.panel(cell, "sail", 208, 206)
			back.ZIndex = 1
			local art = Look.box(cell, 208, 100, UDim2.fromOffset(0, 8))
			art.ZIndex = 2
			if o.kind == "dye" then
				pot(art, dyeColor(o.item), 78, UDim2.fromScale(0.5, 0.52))
			else
				Goods.icon(art, o.item, 86, UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
				local n = Look.text(art, "x" .. o.qty, 23, Art.Ink, true)
				Look.at(n, 142, 72, 52, 28)
				Look.right(n)
			end
			local rare = string.find(o.item, "prism") ~= nil
			local word = Look.text(
				cell,
				if o.kind == "dye" then o.label else Goods.name(o.item, NAMES),
				21,
				if rare then Art.Red else Art.Ink,
				true
			)
			Look.at(word, 8, 110, 192, 28)
			Look.centre(word)
			word.ZIndex = 2
			local owned = o.kind == "dye" and state and state.dyes and state.dyes[o.item]
			if owned then
				local b = Look.button(cell, {
					name = "Offer" .. i,
					text = "Yours",
					w = 176,
					h = 52,
					kind = "off",
					icon = "check-large",
					size = 22,
					pos = UDim2.fromOffset(16, 142),
					click = function() end,
				})
				b.set("Yours", nil, false)
				b.face.ZIndex = 3
			else
				tag(cell, "Offer" .. i, o.price, 176, UDim2.fromOffset(16, 142), function()
					Intent:FireServer("merchantBuy", { offerId = o.id })
				end).face.ZIndex =
					3
			end
		end
	end

	local function drawLane()
		lane:ClearAllChildren()
		local me = Players.LocalPlayer.UserId
		local list: { any } = {}
		for _, o in (market.offers or {}) :: { any } do
			table.insert(list, o :: any)
		end
		table.sort(list, function(a: any, b: any): boolean
			local am, bm = a.seller == me, b.seller == me
			if am ~= bm then
				return am
			end
			return a.id < b.id
		end)
		if #list == 0 then
			local empty = Look.text(lane, "All quiet. Put something out and be the first stall today.", 21, Art.InkSoft)
			Look.at(empty, 34, 60, 860, 40)
			Look.centre(empty)
			return
		end
		for i = 1, math.min(STALLS, #list) do
			local o = list[i]
			local own = o.seller == me
			local x, y = 28 + ((i - 1) % 2) * 440, math.floor((i - 1) / 2) * 76
			local cell = Look.box(lane, 428, 70, UDim2.fromOffset(x, y))
			Look.panel(cell, if own then "teal" else "sail", 428, 66).ZIndex = 1
			local top = Look.box(cell, 428, 66)
			top.ZIndex = 2
			Goods.icon(top, o.item, 50, UDim2.fromOffset(38, 33), Vector2.new(0.5, 0.5))
			local ink = if own then Art.Cream else Art.Ink
			local what = Look.text(top, string.format("%d %s", o.qty, Goods.name(o.item, NAMES)), 21, ink, true)
			Look.at(what, 72, 7, 210, 27)
			local who = Look.text(
				top,
				if own then "Your stall" else tostring(o.sellerName),
				18,
				if own then Art.Peach else Art.InkSoft
			)
			Look.at(who, 72, 33, 210, 24)
			who.TextTruncate = Enum.TextTruncate.AtEnd
			if own then
				Look.button(top, {
					name = "TakeBack",
					text = "Take back",
					w = 126,
					h = 50,
					kind = "sail",
					size = 19,
					pos = UDim2.fromOffset(292, 8),
					click = function()
						Intent:FireServer("bazaarCancel", { offerId = o.id })
					end,
				})
			else
				tag(top, "Buy" .. i, o.price, 126, UDim2.fromOffset(292, 7), function()
					Intent:FireServer("bazaarBuy", { offerId = o.id })
				end)
			end
		end
	end

	local function drawPlans()
		plans:ClearAllChildren()
		local list = market.blueprints or {}
		if #list == 0 then
			local l = Look.text(
				plans,
				"Nobody has published a paint scheme yet. Yours could be first: see Paints.",
				20,
				Art.InkSoft
			)
			Look.at(l, 36, 14, 420, 60)
			l.TextWrapped = true
			return
		end
		for i = 1, math.min(2, #list) do
			local b = list[i]
			local y = (i - 1) * 74
			local swatch = Look.box(plans, 60, 60, UDim2.fromOffset(36, y + 2))
			swatch.BackgroundTransparency = 0
			swatch.BackgroundColor3 = ShipArt.sailColor(b.sail)
			round(swatch, UDim.new(0, 12))
			local low = Look.box(swatch, 60, 26, UDim2.fromOffset(0, 34))
			low.BackgroundTransparency = 0
			low.BackgroundColor3 = ShipArt.hullColor(b.hull)
			round(low, UDim.new(0, 10))
			local s = Instance.new("UIStroke")
			s.Color = Art.TimberDark
			s.Thickness = 2.5
			s.Parent = swatch
			local nm = Look.text(plans, b.name, 21, Art.Ink, true)
			Look.at(nm, 108, y + 4, 200, 28)
			nm.TextTruncate = Enum.TextTruncate.AtEnd
			local by = Look.text(plans, "by " .. tostring(b.authorName), 18, Art.InkSoft)
			Look.at(by, 108, y + 32, 200, 24)
			by.TextTruncate = Enum.TextTruncate.AtEnd
			tag(plans, "Plan" .. i, Config.Economy.BlueprintPrice, 134, UDim2.fromOffset(321, y + 5), function()
				Intent:FireServer("buyBlueprint", { blueprintId = b.id })
			end)
		end
	end

	local lastPurse = -1
	local key = ""
	local function redraw()
		if not market or not state then
			return
		end
		-- Only rebuild when something a reader could notice has changed.
		local parts = { tostring(math.floor(purse())) }
		for _, o in market.merchant or {} do
			table.insert(parts, o.id)
		end
		for _, o in market.offers or {} do
			table.insert(parts, tostring(o.id))
		end
		for _, b in market.blueprints or {} do
			table.insert(parts, "b" .. b.id)
		end
		local dyes = 0
		for _ in state.dyes or {} do
			dyes += 1
		end
		table.insert(parts, "d" .. dyes)
		local now = table.concat(parts, ",")
		if now == key then
			return
		end
		key = now
		lastPurse = purse()
		drawShelf()
		drawLane()
		drawPlans()
	end

	task.spawn(function()
		while frame.Parent do
			if isShown then
				local leftover = math.max(0, restock - os.clock())
				timer.Text = "New crates in " .. Art.time(leftover)
			end
			task.wait(0.5)
		end
	end)

	return {
		frame = frame,
		update = function(s: any)
			state = s
			drawSale()
			if purse() ~= lastPurse then
				redraw()
			end
		end,
		market = function(m: any)
			market = m
			restock = os.clock() + (tonumber(m.merchantRemaining) or 0)
			redraw()
		end,
		shown = function(on: boolean)
			isShown = on
		end,
	}
end

Market.pot = pot

return Market
