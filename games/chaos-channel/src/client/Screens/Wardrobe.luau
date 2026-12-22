--!strict
-- Channel 2: every outfit in the show, the dressing-room mirror and prize trunks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Hud = require(Client.Hud)
local Kit = require(script.Parent.Kit)
local Motion = require(Client.Kit.Motion)
local P = require(Client.Palette)
local Icons = require(Client.Kit.Icons)
local Ui = require(Client.Ui)
local Config = require(ReplicatedStorage.Shared.Config)
local new, label = Ui.new, Ui.label
local off = UDim2.fromOffset

local RANK = { Legendary = 1, Epic = 2, Rare = 3, Common = 4 } :: { [string]: number }
local chosen: string? = nil

local Wardrobe: Kit.Channel = {
	id = "wardrobe",
	name = "Wardrobe",
	title = "Wardrobe",
	line = "Look sharp, you're on in five",
	icon = "clothes-hanger",
	color = P.Tomato,
	news = function(p)
		return (p.freeCrates or 0) + (p.encoreCrates or 0) > 0
	end,
	sign = function(p)
		local n = 0
		for _, it in p.inventory do
			n += it.value
		end
		return `{#p.inventory}{n}{p.equipped}{p.freeCrates}{p.encoreCrates}{p.pity}{p.coins}{#p.emotes}{chosen}`
	end,
	draw = function(host, p, ctx)
		local list = table.clone(p.inventory or {})
		table.sort(list, function(a: any, b: any)
			local ra, rb = RANK[a.rarity] or 9, RANK[b.rarity] or 9
			return if ra ~= rb then ra < rb elseif a.value ~= b.value then a.value > b.value else a.uid < b.uid
		end)
		local sel: any = nil
		local have: { [string]: boolean } = {}
		for _, it in list do
			have[it.outfit] = true
			if it.uid == (chosen or p.equipped) then
				sel = it
			end
		end
		sel = sel or list[1]

		-- mirror with bulbs
		local mirror = Kit.card(host, off(256, 498), nil, P.ChocolateDark)
		local glass = Kit.backdrop(mirror, P.Teal, off(204, 300), off(26, 24))
		if sel then
			Kit.wearer(glass, sel.outfit, sel.mutation, { idle = true, zoom = 1.12 }).ZIndex = 3
		else
			Kit.wearer(glass, "Contestant", nil, { idle = true, zoom = 1.12 }).ZIndex = 3
		end
		for i = 0, 6 do
			for _, x in { 6, 236 } do
				new("Frame", mirror, {
					Position = off(x, 26 + i * 46),
					Size = off(14, 14),
					BackgroundColor3 = P.Light,
					Corner = 7,
					Stroke = { P.Mustard, 2 },
				})
			end
		end
		label(
			mirror,
			if sel then sel.label else "House costume",
			22,
			P.Cream,
			{ font = Ui.Strong, pos = off(8, 330), size = UDim2.new(1, -16, 0, 28) }
		)
		if sel then
			Kit.ribbon(mirror, sel.rarity, off(68, 362), off(120, 24))
			local on = sel.uid == p.equipped
			local b = Ui.button(mirror, {
				name = "Wear",
				text = if on then "WEARING" else "WEAR IT",
				icon = if on then "check-large" else "tshirt",
				color = if on then P.Teal else P.Tomato,
				size = off(208, 56),
				pos = off(24, 398),
				px = 22,
				on = function()
					if not on then
						ctx.send("equip", { uid = sel.uid })
					end
				end,
			})
			local _ = b
		end
		-- emotes, played on the set so everyone sees them
		for i, id in p.emotes or {} do
			if i <= 5 then
				local e: TextButton = new("TextButton", mirror, {
					Name = "Emote" .. id,
					Position = off(14 + (i - 1) * 46, 456),
					Size = off(40, 40),
					BackgroundTransparency = 0,
					BackgroundColor3 = P.Mustard,
					Corner = 20,
					Stroke = { P.ChocolateDark, 2 },
				})
				Icons.make(e, Ui.EmoteIcon[id] or "star", 23, P.ChocolateDark).Size = UDim2.fromScale(1, 1)
				Motion.button(e)
				e.Activated:Connect(function()
					ctx.go(nil)
					ctx.send("emote", { id = id })
				end)
			end
		end

		-- rail of outfits, unseen ones as silhouettes
		local rail = Kit.scroll(host, UDim2.new(1, -266, 0, 346), off(266, -5), Vector2.new(121, 158), 10)
		local n = 0
		for _, it in list do
			n += 1
			Kit.outfit(rail, {
				outfit = it.outfit,
				mutation = it.mutation,
				label = it.label,
				rarity = it.rarity,
				order = n,
				worn = it.uid == p.equipped,
				picked = sel ~= nil and it.uid == sel.uid and it.uid ~= p.equipped,
			}, function()
				chosen = it.uid
				ctx.redraw()
			end)
		end
		local ids = {}
		for id in Config.Outfits :: any do
			table.insert(ids, id)
		end
		table.sort(ids)
		local got = 0
		for _, id in ids do
			if have[id] then
				got += 1
			else
				n += 1
				Kit.outfit(rail, {
					outfit = id,
					label = "?",
					rarity = (Config.Outfits :: any)[id].rarity,
					order = n + 100,
					dim = true,
				})
			end
		end

		-- prize trunk counter
		local desk = Kit.card(host, UDim2.new(1, -270, 0, 146), off(270, 352))
		local art: Frame =
			new("Frame", desk, { Position = off(4, 4), Size = off(140, 136), BackgroundTransparency = 1 })
		Hud.prop(art, "PrizeTrunk", { yaw = 30, pitch = 16, zoom = 1.05 })
		label(
			desk,
			`{got} of {#ids} costumes`,
			23,
			P.ChocolateDark,
			{ font = Ui.Strong, pos = off(150, 14), size = off(210, 28), align = "left" }
		)
		label(
			desk,
			`Mutation sure by trunk {Config.PityRolls}`,
			19,
			P.TomatoDark,
			{ font = Ui.Strong, pos = off(150, 42), size = off(230, 24), align = "left" }
		)
		local pity =
			Ui.meter(desk, { Position = UDim2.new(1, -150, 0, 38), Size = off(130, 28) }, P.Mustard, P.MustardDark)
		pity.root.BackgroundColor3 = P.CreamDark
		Ui.stroke(pity.root, P.ChocolateDark, 3)
		label(
			desk,
			"LUCK",
			17,
			P.ChocolateDark,
			{ font = Ui.Display, pos = UDim2.new(1, -150, 0, 12), size = off(130, 22) }
		)
		label(pity.root, `{p.pity or 0} / {Config.PityRolls}`, 17, P.ChocolateDark, { font = Ui.Wide, z = 4 })
		pity.set((p.pity or 0) / Config.PityRolls, true)
		local free, encore = p.freeCrates or 0, p.encoreCrates or 0
		local kind = if free > 0 then "Free" elseif encore > 0 then "Encore" else "Wardrobe"
		local price = Config.Crates.Wardrobe.price
		local b = Ui.button(desk, {
			name = "OpenCrate",
			text = if kind == "Wardrobe"
				then "OPEN"
				elseif kind == "Free" then `OPEN FREE x{free}`
				else `ENCORE x{encore}`,
			icon = "gift-box",
			coins = if kind == "Wardrobe" then price else nil,
			color = P.Mustard,
			ink = P.ChocolateDark,
			size = off(252, 60),
			pos = off(150, 74),
			px = 23,
			on = function()
				ctx.send("openCrate", { kind = kind })
			end,
		})
		b.enable(kind ~= "Wardrobe" or p.coins >= price)
	end,
}
return Wardrobe
