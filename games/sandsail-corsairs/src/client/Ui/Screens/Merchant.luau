--!strict
-- The Drifting Merchant: four crates under a striped awning, gone when the clock runs out.
local Client = script.Parent.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Stage = require(Client.Kit.Stage)
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local C = Theme.C

local ICON =
	{ cores = "core", glass = "glass", relic = "relic", charm = "star", cosmetic = "sail" } :: { [string]: string }
local COLORS = { C.coral, C.sky, C.saffron, C.plum }

local Merchant: Page.Screen = {
	title = "Drifting Merchant",
	color = C.indigo,
	sig = function(s: any): string
		local t = {}
		for _, o in s.merchant do
			table.insert(t, `{o.id}{o.bought}{o.price <= s.scrap}`)
		end
		return table.concat(t, "|")
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		-- the merchant's cart on the left
		local cart = Page.picture(body, C.indigo, { Size = UDim2.fromOffset(350, 606) })
		Theme.tone(cart, C.sky, 0.3)
		local art = ctx.art("stall_Drifting Merchant")
		if art then
			local v = Stage.show(cart, art, { yaw = 205, pitch = 10, zoom = 1.25 })
			v.Position = UDim2.fromOffset(0, -20)
		end
		local says = Theme.panel(cart, "box1", C.cream, {
			Position = UDim2.fromOffset(18, 20),
			Size = UDim2.fromOffset(304, 92),
			ZIndex = 5,
		})
		Theme.text(says, "Everything fell off a caravan. I was driving it.", 22, C.ink, {
			Position = UDim2.fromOffset(16, 0),
			Size = UDim2.new(1, -32, 1, 0),
			TextWrapped = true,
			ZIndex = 6,
		})
		Theme.panel(cart, "tail", C.cream, {
			Position = UDim2.fromOffset(120, 106),
			Size = UDim2.fromOffset(38, 32),
			ZIndex = 6,
		})
		local clock = Theme.panel(cart, "card1", C.saffron, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 18, 1, -18),
			Size = UDim2.fromOffset(304, 92),
			ZIndex = 5,
		})
		Theme.text(clock, "Drifts on in", 20, C.ink, {
			Position = UDim2.fromOffset(20, 8),
			Size = UDim2.new(1, -40, 0, 24),
			ZIndex = 6,
		})
		local time = Theme.text(clock, "", 38, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(20, 32),
			Size = UDim2.new(1, -40, 0, 44),
			ZIndex = 6,
		})
		-- striped awning over the wares
		for i = 0, 11 do
			Theme.panel(body, "disc", if i % 2 == 0 then C.coral else C.cream, {
				Position = UDim2.fromOffset(384 + i * 75, 26),
				Size = UDim2.fromOffset(82, 62),
				ZIndex = 1,
			})
			Theme.frame(body, {
				Position = UDim2.fromOffset(386 + i * 75, 0),
				Size = UDim2.fromOffset(75, 54),
				BackgroundTransparency = 0,
				BackgroundColor3 = if i % 2 == 0 then C.coral else C.cream,
				ZIndex = 2,
			})
		end
		for i, o in state.merchant do
			local col, row = (i - 1) % 2, (i - 1) // 2
			local card = Theme.panel(body, if i % 2 == 0 then "card1" else "card2", C.cream, {
				Name = "Offer_" .. i,
				Position = UDim2.fromOffset(386 + col * 456, 108 + row * 252),
				Size = UDim2.fromOffset(440, 240),
			})
			local disc = Theme.panel(card, "disc", COLORS[(i - 1) % 4 + 1], {
				Position = UDim2.fromOffset(18, 24),
				Size = UDim2.fromOffset(160, 160),
			})
			Theme.icon(disc, if o.kind == "relic" then Theme.relic(o.name) else ICON[o.kind] or "relic", 116, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.47, 0.47),
				Rotation = -6,
			})
			Theme.text(card, o.name, if #o.name > 30 then 24 else 31, C.ink, {
				FontFace = Theme.Body,
				Position = UDim2.fromOffset(194, 26),
				Size = UDim2.fromOffset(226, 96),
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Top,
			})
			if o.bought then
				Page.stamp(card, "Sold", C.coral, { Position = UDim2.fromOffset(240, 136) }, not ctx.fresh)
				disc.ImageTransparency = 0.5
			else
				Page.price(card, { { icon = "scrap", n = o.price, have = state.scrap } }, {
					Name = "Buy_" .. i,
					Position = UDim2.fromOffset(194, 140),
					Size = UDim2.fromOffset(222, 74),
				}, function()
					ctx.send("buyMerchant", o.id)
				end)
			end
			if ctx.fresh then
				Motion.scaleOf(card).Scale = 0.5
				task.delay(i * 0.05, function()
					Motion.spring(Motion.scaleOf(card), { Scale = 1 }, 4.4, 0.55)
				end)
			end
		end
		local function live(s: any)
			time.Text = Theme.clock(s.events.merchantLeft or 0)
		end
		live(state)
		return live
	end,
}
return Merchant
