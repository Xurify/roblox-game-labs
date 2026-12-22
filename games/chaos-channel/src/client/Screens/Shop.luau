--!strict
-- Channel 7: the gift shop. Looks and convenience only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Icons = require(Client.Kit.Icons)
local Kit = require(script.Parent.Kit)
local P = require(Client.Palette)
local Ui = require(Client.Ui)
local Config = require(ReplicatedStorage.Shared.Config)
local new, label = Ui.new, Ui.label
local off = UDim2.fromOffset

local Shop: Kit.Channel = {
	id = "shop",
	name = "Gift Shop",
	title = "Gift Shop",
	line = "Looks and extras. Nothing here wins fights.",
	icon = "building-store",
	color = Color3.fromRGB(196, 74, 92),
	sign = function(p)
		local s = ""
		for _, e in Config.Shop do
			s ..= tostring(p.purchases[e.id])
		end
		return s
	end,
	draw = function(host, p, ctx)
		local function buy(c: Instance, e: any, size: UDim2, pos: UDim2)
			local owned = p.purchases and p.purchases[e.id] == true
			local b = Ui.button(c, {
				name = "Buy" .. e.item,
				text = if owned then "YOURS" else tostring(e.robux),
				icon = if owned then "check-large" else "robux",
				color = P.Tomato,
				size = size,
				pos = pos,
				px = 24,
				on = function()
					ctx.send("shopBuy", { id = e.id })
				end,
			})
			b.enable(not owned)
		end
		-- two headline costumes in the window
		for i = 1, 2 do
			local e: any = Config.Shop[i]
			local def = (Config.Outfits :: any)[e.item]
			local c = Kit.card(host, off(232, 498), off((i - 1) * 246, 0))
			local b = Kit.backdrop(c, if i == 1 then P.Teal else P.Mustard, off(216, 316), off(8, 8))
			Kit.wearer(b, e.item, nil, { dance = i + 1, zoom = 1.12 }).ZIndex = 3
			Kit.ribbon(c, def.rarity, off(54, 312), off(124, 26))
			label(c, def.name, 28, P.ChocolateDark, { font = Ui.Strong, pos = off(8, 348), size = off(216, 38) })
			buy(c, e, off(200, 62), off(16, 416))
		end
		for i = 3, #Config.Shop do
			local e: any = Config.Shop[i]
			local c = Kit.card(host, off(304, 90), off(492, (i - 3) * 102))
			local disc: Frame = new("Frame", c, {
				Position = off(10, 18),
				Size = off(54, 54),
				BackgroundColor3 = P.Mustard,
				Corner = 31,
				Stroke = { P.ChocolateDark, 3 },
			})
			local icon = "hammer-code"
			if e.kind == "theme" then
				local col = (Config.Themes :: any)[e.item].color
				disc.BackgroundColor3 = Color3.new(col[1], col[2], col[3])
				icon = "sun"
			elseif e.kind == "emote" then
				icon = Ui.EmoteIcon[e.item] or "star"
			end
			Icons.make(disc, icon, 30, P.ChocolateDark).Size = UDim2.fromScale(1, 1)
			local name = (e.label :: string):gsub(" theme", ""):gsub(" emote", "")
			label(
				c,
				name,
				20,
				P.ChocolateDark,
				{ font = Ui.Strong, pos = off(74, 8), size = off(114, 72), wrap = true, align = "left", line = 0.88 }
			)
			buy(c, e, off(106, 56), off(190, 16))
		end
	end,
}
return Shop
