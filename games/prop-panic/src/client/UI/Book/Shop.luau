--!strict
-- Chapter four: the travelling cart, the overnight present and keepsakes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10)) :: any
local Client = script.Parent.Parent.Parent
local Collector = require(Client.House.Collector)
local Stage = require(Client.Kit.Stage)
local Felt = require(script.Parent.Parent.Felt)
local Names = require(script.Parent.Parent.Names)
local Page = require(script.Parent.Page)

local off, V2 = UDim2.fromOffset, Vector2.new

local KEEPSAKES: { [string]: string } = {
	skin_Aurora = "Aurora cloth",
	skin_Neon = "Neon cloth",
	hunter_Lantern = "Ghost Lantern",
	hunter_Crown = "Pumpkin Crown",
	emote_Dance = "Teapot Dance",
	crate_slot = "Second present",
}

local function rarity(id: string): string
	for _, s in Config.Skins do
		if s.id == id then
			return s.rarity
		end
	end
	return "Common"
end

-- A wrapped present: felt box, lid, ribbon and bow, all patches so it can wiggle.
local function present(parent: Instance, x: number, y: number, k: number): Frame
	local f = Felt.box(parent, "Present", off(130 * k, 120 * k), off(x, y), V2(0.5, 1))
	f.ZIndex = 5
	local body = Felt.patch(f, "Body", 104 * k, 76 * k, Felt.Coral, { radius = 10 * k, shadow = 5 })
	Page.at(body, 13 * k, 42 * k, 1)
	local down = Felt.patch(f, "Down", 20 * k, 78 * k, Felt.Butter, { radius = 3, shadow = 0, stitch = false })
	Page.at(down, 55 * k, 41 * k, 2)
	local lid = Felt.patch(f, "Lid", 122 * k, 28 * k, Felt.Berry, { radius = 9 * k, shadow = 3 })
	Page.at(lid, 4 * k, 26 * k, 3)
	local cross = Felt.patch(f, "Cross", 22 * k, 30 * k, Felt.Butter, { radius = 3, shadow = 0, stitch = false })
	Page.at(cross, 54 * k, 25 * k, 4)
	for _, s in { -1, 1 } do
		local loop = Felt.patch(f, "Loop", 40 * k, 24 * k, Felt.Honey, { radius = 12 * k, shadow = 2 })
		loop.AnchorPoint = V2(0.5, 0.5)
		loop.Position = off(65 * k + s * 19 * k, 15 * k)
		loop.Rotation = s * 24
		loop.ZIndex = 5
	end
	local knot = Felt.patch(f, "Knot", 18 * k, 18 * k, Felt.Butter, { radius = 9 * k, shadow = 1, stitch = false })
	Page.at(knot, 56 * k, 11 * k, 6)
	return f
end

local Chapter: Page.Chapter = {
	id = "Shop",
	name = "Shop",
	icon = "shopping-basket",
	color = Felt.Butter,
	sig = function(st)
		local p = st.profile
		return { st.merchantStock, p.coins, p.skins, p.emotes, p.hunterCos, p.readyCrates, #p.crates, p.crateSlots }
	end,
	left = function(ctx, page)
		local p = ctx.state.profile
		local note = Page.title(page, "Night cart", "", Felt.Butter)
		local asked = false
		ctx.tick(function()
			local left = ctx.state.merchantSecondsLeft - ctx.since()
			if note then
				note.Text = "New cloth in " .. Felt.long(math.max(0, left))
			end
			if left <= 0 and not asked then
				asked = true
				ctx.ask("getState")
			end
		end)
		local cards: { GuiObject } = {}
		for i, item in ctx.state.merchantStock do
			local x, y = (i - 1) % 2 * 240, 62 + (i - 1) // 2 * 208
			local dance = item.kind == "emote"
			local have = if dance then p.emotes[item.id] == true else (p.skins[item.id] or 0) > 0
			local sold = dance and have
			local enough = p.coins >= item.price
			local rare = if dance then "Common" else rarity(item.id)
			local card = Page.card(page, x, y, 228, 198, if dance then Felt.Mint else Page.rarity[rare], function()
				if not sold then
					ctx.ask("buyMerchant", { id = item.id })
				end
			end)
			local toy = Page.toy(
				card.button,
				ctx.keep.toy,
				{ skin = if dance then p.skin else item.id, yaw = 20, pitch = 10, sway = if dance then nil else 24 },
				130,
				0.5,
				0.35,
				4
			)
			if dance then
				ctx.frame(function(t)
					toy.Rotation = math.sin(t * 6 + i) * 11
				end)
			end
			Page.words(
				card.button,
				if dance then Names.dance(item.id) else Names.skin(item.id),
				25,
				6,
				122,
				216,
				30,
				{ center = true, fit = true }
			)
			local strip = Felt.patch(
				card.button,
				"Strip",
				204,
				40,
				if sold then Felt.Leaf else Felt.Cream,
				{ radius = 12, shadow = 0 }
			)
			Page.at(strip, 12, 152, 4)
			if sold then
				Page.words(strip, "Yours", 23, 0, 0, 204, 38, { center = true, color = Felt.Cream })
			else
				Page.price(strip, item.price, 48, 5, enough)
				if have then
					Page.words(
						strip,
						string.format("have %d", p.skins[item.id]),
						20,
						118,
						5,
						78,
						30,
						{ hand = true, right = true, color = Page.Soft }
					)
				end
			end
			if rare ~= "Common" then
				local tag = Felt.patch(card.button, "Rarity", 98, 30, Felt.Night, { radius = 10, shadow = 2 })
				Page.at(tag, 8, 8, 6)
				Page.words(tag, rare, 20, 0, 0, 98, 28, { center = true, color = Page.rarity[rare] })
			end
			table.insert(cards, card.button)
		end
		Page.stagger(ctx, cards)
	end,
	right = function(ctx, page)
		local p = ctx.state.profile
		Page.title(page, "Overnight present", nil, Felt.Coral)
		local bed = Felt.patch(page, "Bed", Page.W, 164, Felt.Violet, { radius = 20, shadow = 5 })
		Page.at(bed, 0, 58, 2)
		local ready = p.readyCrates > 0
		local box = present(bed, 88, 148, 1.1)
		local rays = ready
		ctx.frame(function(t)
			local beat = if rays then math.max(0, math.sin(t * 5)) else 0
			box.Rotation = if rays then math.sin(t * 30) * 5 * beat else math.sin(t * 1.4) * 1.5
		end)
		if not ready and #p.crates == 0 then
			local veil: any = box
			for _, d in veil:GetDescendants() do
				if d:IsA("ImageLabel") then
					d.ImageTransparency = 0.45
				end
			end
		end
		local head = if ready
			then "Something is wriggling!"
			elseif #p.crates > 0 then "Wrapped up tight"
			else "Pack one before bed"
		Page.words(bed, head, 26, 178, 18, 280, 32, { color = Felt.Cream, fit = true })
		local line = Page.words(bed, "", 22, 178, 50, 276, 28, { hand = true, color = Felt.Lavender })
		if ready then
			line.Text = if p.readyCrates > 1
				then string.format("%d presents are ready", p.readyCrates)
				else "Coins and a surprise cloth"
			local b = Felt.tab(bed, "Open it", 200, 56, Felt.Honey, Felt.Ink, function()
				ctx.ask("openCrate")
			end, "gift-box")
			b.button.Position = off(178, 90)
			b.button.ZIndex = 5
		elseif #p.crates > 0 then
			local seam = Felt.seam(bed, 260, 22, Felt.Mint, Felt.Night)
			seam.frame.Position = off(178, 98)
			seam.frame.ZIndex = 5
			local asked = false
			ctx.tick(function()
				local left = (ctx.state.cratesLeft[1] or 0) - ctx.since()
				line.Text = "Ready in " .. Felt.long(math.max(0, left))
				seam.set(1 - math.max(0, left) / Config.Crate.HatchSeconds, true)
				if left <= 0 and not asked then
					asked = true
					ctx.ask("getState")
				end
			end)
			if #p.crates < p.crateSlots then
				local b = Felt.tab(bed, "Pack another", 200, 40, Felt.Coral, Felt.Cream, function()
					ctx.ask("startCrate")
				end)
				b.button.Position = off(178, 122)
				b.button.ZIndex = 5
			end
		else
			line.Text = "Sleeps 8 hours, wakes full of cloth"
			local b = Felt.tab(
				bed,
				string.format("Pack for %d", Config.Crate.StartCost),
				200,
				56,
				Felt.Honey,
				Felt.Ink,
				function()
					ctx.ask("startCrate")
				end,
				"gift-box"
			)
			b.button.Position = off(178, 90)
			b.button.ZIndex = 5
			b.enable(p.coins >= Config.Crate.StartCost)
		end
		Page.words(page, "Keepsakes", 27, 0, 234, 200, 32)
		Page.words(
			page,
			"Just for looks, never for power",
			21,
			170,
			238,
			Page.W - 170,
			28,
			{ hand = true, right = true, color = Page.Soft }
		)
		local cards: { GuiObject } = {}
		for i, item in Config.Store do
			local x, y = (i - 1) % 3 * 159, 274 + (i - 1) // 3 * 102
			local own = (item.kind == "skin" and (p.skins[item.item] or 0) > 0)
				or (item.kind == "emote" and p.emotes[item.item] == true)
				or (item.kind == "hunterCos" and p.hunterCos[item.item] == true)
				or (item.kind == "slot" and p.crateSlots > 1)
			local card = Page.card(
				page,
				x,
				y,
				150,
				94,
				if own then Felt.Paper:Lerp(Felt.Leaf, 0.3) else Felt.Cream,
				function()
					if not own then
						ctx.ask("buyStore", { id = item.id })
					end
				end
			)
			local b = card.button
			if item.kind == "skin" or item.kind == "emote" then
				Page.toy(
					b,
					ctx.keep.toy,
					{ skin = if item.kind == "skin" then item.item else p.skin, pitch = 12 },
					60,
					0.24,
					0.32,
					4
				)
			elseif item.kind == "slot" then
				present(b, 36, 58, 0.44)
			else
				local slot = Felt.box(b, "Hat", off(66, 66), off(36, 30), V2(0.5, 0.5))
				slot.ZIndex = 4
				task.spawn(function()
					local m = Collector.figure("Collector", item.item)
					Stage.show(slot, m, {
						yaw = 196,
						pitch = 3,
						zoom = 2.9,
						lift = 0.36,
						light = Page.Lamp,
						ambient = Page.Fill,
						lightDirection = Page.Front,
					})
					m:Destroy()
				end)
			end
			if own then
				Page.bead(b, "check-large", Felt.Leaf, 108, 30, 34)
			else
				Page.icon(b, "robux", 22, Felt.Ink, 82, 31)
				Page.words(b, tostring(item.robux), 23, 97, 16, 50, 30)
			end
			Page.words(
				b,
				KEEPSAKES[item.id] or item.name,
				20,
				4,
				62,
				142,
				26,
				{ hand = true, center = true, fit = true }
			)
			table.insert(cards, b)
		end
		Page.stagger(ctx, cards)
	end,
}
return Chapter
