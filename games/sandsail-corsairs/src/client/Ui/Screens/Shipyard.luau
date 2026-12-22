--!strict
-- Shipyard: your walker turns in the middle of the page with its six parts pinned around it.
local Client = script.Parent.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Stage = require(Client.Kit.Stage)
local Theme = require(Client.Theme)
local Page = require(script.Parent.Parent.Page)
local C = Theme.C

local ICON =
	{ sails = "sail", legs = "leg", hull = "hull", cannons = "cannon", harpoon = "hook", hold = "crate" } :: { [string]: string }
local TINT = {
	sails = C.saffron,
	legs = C.coral,
	hull = C.sky,
	cannons = C.dune,
	harpoon = C.leaf,
	hold = C.sun,
} :: { [string]: Color3 }
local tiers: { [string]: number } = {}

local Shipyard: Page.Screen = {
	title = "Shipyard",
	color = C.coral,
	sig = function(s: any): string
		local t = {}
		for _, m in s.modules do
			table.insert(t, `{m.tier}.{m.mastery}.{m.scrapCost <= s.scrap and m.coreCost <= s.cores}`)
		end
		return table.concat(t, "|")
	end,
	build = function(body: Frame, state: any, ctx: Page.Ctx)
		local mid = Page.picture(body, C.sky, {
			Position = UDim2.fromOffset(414, 0),
			Size = UDim2.fromOffset(464, 606),
		})
		Theme.tone(mid, C.cream, 0.2, {
			Size = UDim2.fromScale(1, 0.75),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
		})
		Theme.panel(mid, "disc", C.sun, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(400, 400),
		})
		local ship = ctx.walker()
		if ship then
			local v = Stage.show(mid, ship, { yaw = 40, pitch = 9, zoom = 1.5, spin = 16 })
			v.Size = UDim2.new(1, 0, 1, -60)
			v.ZIndex = 3
		end
		Page.caption(mid, `Gear score {state.gearScore}`, 28, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -18),
		})
		for i, m in state.modules do
			local left = i <= 3
			local row = (i - 1) % 3
			local card = Theme.panel(body, if i % 2 == 0 then "card1" else "card2", C.cream, {
				Name = "Module_" .. m.id,
				Position = UDim2.fromOffset(if left then 0 else 896, row * 206),
				Size = UDim2.fromOffset(396, 196),
			})
			local chip = Theme.panel(card, "disc", TINT[m.id] or C.saffron, {
				Position = UDim2.fromOffset(12, 12),
				Size = UDim2.fromOffset(100, 100),
			})
			Theme.icon(chip, ICON[m.id] or "hull", 74, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.47, 0.47),
			})
			Theme.text(card, m.name, 27, C.ink, {
				FontFace = Theme.Display,
				Position = UDim2.fromOffset(122, 12),
				Size = UDim2.new(1, -130, 0, 34),
			})
			Theme.text(card, m.blurb, 20, C.plum, {
				Position = UDim2.fromOffset(122, 46),
				Size = UDim2.new(1, -130, 0, 26),
			})
			Page.pips(card, m.tier, 15, TINT[m.id] or C.saffron, 246, { Position = UDim2.fromOffset(122, 80) })
			Theme.text(card, `Tier {m.tier}`, 22, C.ink, {
				FontFace = Theme.Display,
				Position = UDim2.fromOffset(20, 126),
				Size = UDim2.fromOffset(110, 50),
			})
			local costs: { Page.Cost } = { { icon = "scrap", n = m.scrapCost, have = state.scrap } }
			if m.coreCost > 0 then
				table.insert(costs, { icon = "core", n = m.coreCost, have = state.cores })
			end
			Page.price(card, costs, {
				Name = "Upgrade_" .. m.id,
				Position = UDim2.fromOffset(130, 118),
				Size = UDim2.fromOffset(250, 66),
			}, function()
				ctx.send("upgrade", m.id)
			end)
			if tiers[m.id] and tiers[m.id] < m.tier then
				Page.stamp(card, "Fitted!", C.coral, { Position = UDim2.fromOffset(200, 34) }, true)
				Motion.pop(card, 1)
			end
			tiers[m.id] = m.tier
			if ctx.fresh then
				local to = card.Position
				card.Position = to + UDim2.fromOffset(if left then -80 else 80, 0)
				task.delay(row * 0.05, function()
					Motion.spring(card, { Position = to }, 4, 0.6)
				end)
			end
		end
		return nil
	end,
}
return Shipyard
