--!strict
-- Channel 3: the travelling prop cart. Four costumes, new ones every two hours.
local Client = script.Parent.Parent
local Kit = require(script.Parent.Kit)
local P = require(Client.Palette)
local Ui = require(Client.Ui)
local new, label = Ui.new, Ui.label
local off = UDim2.fromOffset

local Cart: Kit.Channel = {
	id = "cart",
	name = "Prop Cart",
	title = "Prop Cart",
	line = "New stock every two hours",
	icon = "shopping-cart",
	color = P.Orange,
	sign = function(p)
		local s = `{p.merchant.epoch}{p.coins}`
		for _, it in p.merchant.stock do
			s ..= tostring(it.bought)
		end
		return s
	end,
	draw = function(host, p, ctx)
		local m = p.merchant
		for i, s in m.stock or {} do
			local c = Kit.card(host, off(188, 412), off((i - 1) * 200, 0))
			local b = Kit.backdrop(c, P.dark(Ui.rarity(s.rarity), 0.92), off(172, 234), off(8, 8))
			Kit.wearer(b, s.outfit, s.mutation, { idle = not s.bought, yaw = 16 + i * 4, zoom = 1.08 }).ZIndex = 3
			Kit.ribbon(c, s.rarity, off(34, 230), off(120, 26))
			label(
				c,
				s.label,
				21,
				P.ChocolateDark,
				{ font = Ui.Strong, pos = off(8, 264), size = off(172, 52), wrap = true, line = 0.9 }
			)
			local buy = Ui.button(c, {
				name = "Buy" .. i,
				text = if s.bought then "SOLD" else nil,
				coins = if s.bought then nil else s.price,
				color = P.Tomato,
				size = off(160, 60),
				pos = off(14, 334),
				px = 24,
				on = function()
					ctx.send("buyCart", { slot = i, epoch = m.epoch })
				end,
			})
			buy.enable(not s.bought and p.coins >= s.price)
			if s.bought then
				local stamp: Frame = new("Frame", c, {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = off(94, 120),
					Size = off(150, 48),
					Rotation = -14,
					BackgroundColor3 = P.Tomato,
					Corner = 8,
					Stroke = { P.Cream, 4 },
					ZIndex = 8,
				})
				label(stamp, "YOURS", 30, P.Cream, { font = Ui.Display, z = 9 })
			end
		end
		-- awning strip with the clock
		local strip = Kit.card(host, UDim2.new(1, 0, 0, 68), off(0, 430), P.ChocolateDark)
		label(
			strip,
			"The cart rolls out in",
			23,
			P.Cream,
			{ font = Ui.Strong, pos = off(24, 0), size = UDim2.new(0, 300, 1, 0), align = "left" }
		)
		local t = label(
			strip,
			"",
			34,
			P.Mustard,
			{ font = Ui.Wide, pos = UDim2.new(1, -320, 0, 0), size = UDim2.new(0, 296, 1, 0), align = "right" }
		)
		Kit.timer(ctx, t, m.endsAt or 0, nil, "Restocking")
	end,
}
return Cart
