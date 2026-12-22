--!strict
-- Trading post: your hold on the left page, the market board on the right.
local Client = script.Parent.Parent.Parent
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local C = Theme.C

local RARE =
	{ Common = C.paper, Uncommon = C.leaf, Rare = C.sky, Epic = C.plum, Mythic = C.saffron } :: { [string]: Color3 }

local function scroller(parent: Instance, props: Theme.Props): ScrollingFrame
	local f = Instance.new("ScrollingFrame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ScrollBarThickness = 8
	f.ScrollBarImageColor3 = C.plum
	f.AutomaticCanvasSize = Enum.AutomaticSize.Y
	f.CanvasSize = UDim2.new()
	for k, v in props do
		(f :: any)[k] = v
	end
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = f
	f.Parent = parent
	return f
end

local function empty(parent: Instance, icon: string, title: string, text: string)
	Theme.icon(parent, icon, 150, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		ImageTransparency = 0.25,
	})
	Theme.text(parent, title, 28, C.ink, {
		FontFace = Theme.Display,
		Position = UDim2.fromScale(0, 0.58),
		Size = UDim2.new(1, 0, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Theme.text(parent, text, 21, C.plum, {
		Position = UDim2.new(0, 40, 0.58, 40),
		Size = UDim2.new(1, -80, 0, 60),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
end

local function row(list: ScrollingFrame, i: number, name: string, sub: string, rarity: string): ImageLabel
	local r = Theme.panel(list, "thin", C.cream, { Size = UDim2.new(1, -16, 0, 78), LayoutOrder = i })
	local d = Theme.panel(r, "disc", RARE[rarity] or C.paper, {
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.fromOffset(64, 64),
	})
	Theme.icon(
		d,
		Theme.relic(name),
		50,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.47, 0.47) }
	)
	local t = Theme.text(r, name, 26, C.ink, {
		FontFace = Theme.Body,
		Position = UDim2.fromOffset(84, 10),
		Size = UDim2.fromOffset(250, 30),
	})
	Page.fit(t, 250, 26)
	Theme.text(r, sub, 18, C.plum, { Position = UDim2.fromOffset(84, 40), Size = UDim2.fromOffset(250, 24) })
	return r
end

local Trading: Page.Screen = {
	title = "Trading Post",
	color = C.leaf,
	sig = function(s: any): string
		local t = {}
		for _, r in s.relics do
			table.insert(t, tostring(r.id))
		end
		for _, l in s.listings do
			table.insert(t, tostring(l.id) .. tostring(l.price <= s.scrap))
		end
		return table.concat(t, "|")
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		local left = Theme.panel(body, "card2", C.paper, { Size = UDim2.fromOffset(640, 610) })
		Page.caption(left, "Your hold", 26, { Position = UDim2.fromOffset(16, -12), Rotation = -1 }, C.saffron)
		if #state.relics == 0 then
			empty(left, "relic", "No relics yet", "Crack crates out on the dunes. Rare finds sell here.")
		else
			local list = scroller(left, { Position = UDim2.fromOffset(18, 48), Size = UDim2.new(1, -30, 1, -72) })
			for i, r in state.relics do
				local f = row(list, i, r.name, `{r.rarity}, worth {Theme.number(r.value)}`, r.rarity)
				Theme.button(f, {
					plate = "card1",
					color = C.sky,
					size = UDim2.fromOffset(94, 60),
					text = "List",
					textSize = 22,
					props = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -172, 0.5, 2) },
				}, function()
					ctx.send("tradeList", { id = r.id, price = r.value })
				end)
				Page.price(f, { { icon = "scrap", n = r.sellPrice, have = math.huge } }, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.5, 2),
					Size = UDim2.fromOffset(154, 60),
				}, function()
					ctx.send("sellRelic", r.id)
				end)
			end
		end
		local right = Theme.panel(body, "card1", C.paper, {
			Size = UDim2.fromOffset(632, 610),
			Position = UDim2.fromOffset(660, 0),
		})
		Page.caption(right, "On the board", 26, { Position = UDim2.fromOffset(16, -12), Rotation = 1 }, C.sky)
		if #state.listings == 0 then
			empty(right, "trade", "Board is bare", "New offers are pinned up every couple of minutes.")
		else
			local list = scroller(right, { Position = UDim2.fromOffset(18, 48), Size = UDim2.new(1, -30, 1, -72) })
			for i, l in state.listings do
				local f = row(list, i, l.relicName, `{l.rarity} from {l.sellerName}`, l.rarity)
				if l.mine then
					Theme.button(f, {
						plate = "card1",
						color = C.coral,
						size = UDim2.fromOffset(170, 60),
						text = "Take back",
						textSize = 22,
						props = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 2) },
					}, function()
						ctx.send("tradeCancel", l.id)
					end)
				else
					Page.price(f, { { icon = "scrap", n = l.price, have = state.scrap } }, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -10, 0.5, 2),
						Size = UDim2.fromOffset(170, 60),
					}, function()
						ctx.send("tradeBuy", l.id)
					end)
				end
			end
		end
		return nil
	end,
}
return Trading
