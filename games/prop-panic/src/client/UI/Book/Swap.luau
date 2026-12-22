--!strict
-- Chapter six: swap spare cloth with the Rummage Bot or anyone in the house.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10)) :: any
local Client = script.Parent.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Felt = require(script.Parent.Parent.Felt)
local Names = require(script.Parent.Parent.Names)
local Page = require(script.Parent.Page)

local off = UDim2.fromOffset

local function def(id: string): any
	for _, s in Config.Skins do
		if s.id == id then
			return s
		end
	end
	return Config.Skins[1]
end
local function others(ctx: Page.Ctx): (string, { [string]: number }, number?)
	for _, o in ctx.state.otherPlayers do
		if o.userId == ctx.keep.partner then
			return o.name, o.skins, o.userId
		end
	end
	return "Rummage Bot", ctx.state.botTrader, nil
end

local function chooser(
	ctx: Page.Ctx,
	page: Frame,
	y: number,
	title: string,
	key: string,
	skins: { [string]: number },
	empty: string
): { GuiObject }
	Page.words(page, title, 25, 0, y, Page.W, 30)
	local cards: { GuiObject } = {}
	local i = 0
	local found = false
	for _, s in Config.Skins do
		local n = skins[s.id] or 0
		if s.id ~= "Classic" and n > 0 then
			local x, cy = i % 6 * 79, y + 36 + i // 6 * 79
			i += 1
			local card = Page.card(page, x, cy, 72, 72, Page.rarity[s.rarity], function()
				ctx.keep[key] = s.id
				ctx.redraw()
			end)
			Page.toy(card.button, ctx.keep.toy, { skin = s.id, pitch = 12 }, 66, 0.5, 0.48)
			if n > 1 then
				local tag =
					Felt.patch(card.button, "Count", 26, 24, Felt.Night, { radius = 9, shadow = 0, stitch = false })
				Page.at(tag, 46, 47, 7)
				Page.words(tag, tostring(n), 20, 0, 0, 26, 23, { center = true, color = Felt.Cream })
			end
			if ctx.keep[key] == s.id then
				found = true
				card.pick(true)
			end
			table.insert(cards, card.button)
		end
	end
	if not found then
		ctx.keep[key] = nil
	end
	if i == 0 then
		local hole =
			Felt.patch(page, "Empty", Page.W, 104, Felt.Paper:Lerp(Felt.Violet, 0.14), { radius = 18, shadow = 0 })
		Page.at(hole, 0, y + 38, 2)
		Page.words(
			hole,
			empty,
			23,
			20,
			0,
			Page.W - 40,
			104,
			{ center = true, hand = true, wrap = true, color = Page.Soft }
		)
	end
	return cards
end

local Chapter: Page.Chapter = {
	id = "Swap",
	name = "Swap",
	icon = "hand-two-arrows-horizontal",
	color = Color3.fromRGB(150, 196, 232),
	sig = function(st)
		return { st.profile.skins, st.botTrader, st.pendingOffers, st.otherPlayers }
	end,
	left = function(ctx, page)
		Page.title(page, "Swap with", nil, Color3.fromRGB(150, 196, 232))
		local name = others(ctx)
		local cards: { GuiObject } = {}
		local function partner(i: number, id: number?, title: string, line: string, draw: (ImageButton) -> ())
			local card = Page.card(
				page,
				0,
				62 + (i - 1) * 86,
				Page.W,
				78,
				if name == title then Felt.Butter else Felt.Cream,
				function()
					ctx.keep.partner = id
					ctx.keep.want = nil
					ctx.redraw()
				end
			)
			draw(card.button)
			Page.words(card.button, title, 26, 92, 10, 350, 32, { fit = true })
			Page.words(card.button, line, 21, 92, 41, 350, 26, { hand = true, color = Page.Soft })
			card.pick(name == title)
			table.insert(cards, card.button)
		end
		partner(1, nil, "Rummage Bot", "Always up for a fair swap", function(b)
			Page.toy(b, "Toaster", { skin = "Marble", pitch = 10 }, 76, 0.1, 0.48)
		end)
		local people = 0
		for _, o in ctx.state.otherPlayers do
			if people < 2 then
				people += 1
				partner(people + 1, o.userId, o.name, "In the house right now", function(b)
					local pic: any = Instance.new("ImageLabel")
					pic.Size = off(58, 58)
					pic.Position = off(18, 10)
					pic.BackgroundColor3 = Felt.Lavender
					pic.ZIndex = 5
					pic.Parent = b
					local round = Instance.new("UICorner")
					round.CornerRadius = UDim.new(0.5, 0)
					round.Parent = pic
					task.spawn(function()
						local ok, url = pcall(function()
							return Players:GetUserThumbnailAsync(
								math.max(1, o.userId),
								Enum.ThumbnailType.HeadShot,
								Enum.ThumbnailSize.Size100x100
							)
						end)
						if ok and pic.Parent then
							pic.Image = url
						end
					end)
				end)
			end
		end
		local y = 62 + (people + 1) * 86 + 8
		Page.words(page, "Offers for you", 27, 0, y, 300, 32)
		local offers = ctx.state.pendingOffers
		if #offers == 0 then
			local h = Page.H - y - 44
			local hole =
				Felt.patch(page, "Empty", Page.W, h, Felt.Paper:Lerp(Felt.Violet, 0.14), { radius = 18, shadow = 0 })
			Page.at(hole, 0, y + 40, 2)
			if h > 150 then
				local toy = Page.toy(
					hole,
					ctx.keep.toy,
					{ skin = ctx.state.profile.skin, pitch = 10, yaw = 24 },
					130,
					0.5,
					0.36
				)
				ctx.frame(function(t)
					toy.Rotation = math.sin(t * 1.6) * 5
				end)
				Page.words(
					hole,
					"Nobody has asked yet. Invite a friend to play!",
					23,
					20,
					h - 76,
					Page.W - 40,
					60,
					{ center = true, hand = true, wrap = true, color = Page.Soft }
				)
			else
				Page.words(
					hole,
					"Nobody has asked yet.",
					23,
					20,
					0,
					Page.W - 40,
					h,
					{ center = true, hand = true, color = Page.Soft }
				)
			end
		end
		for i, o in offers do
			local cy = y + 40 + (i - 1) * 100
			if cy + 92 > Page.H + 4 then
				break
			end
			local card = Page.card(page, 0, cy, Page.W, 92, Felt.Mint)
			Page.words(
				card.button,
				string.format("%s offers", o.fromName),
				21,
				14,
				4,
				240,
				26,
				{ hand = true, fit = true }
			)
			Page.toy(card.button, ctx.keep.toy, { skin = o.give, pitch = 12 }, 64, 0.1, 0.62)
			Page.icon(card.button, "two-arrows-left-right", 28, Felt.Ink, 104, 58)
			Page.toy(card.button, ctx.keep.toy, { skin = o.ask, pitch = 12 }, 64, 0.34, 0.62)
			for k, act in { { "Swap", "tradeAccept", Felt.Leaf }, { "No", "tradeDecline", Felt.Coral } } :: { { any } } do
				local b = Felt.tab(card.button, act[1], if k == 1 then 110 else 82, 54, act[3], Felt.Cream, function()
					ctx.ask(act[2], { offerId = o.id })
				end)
				b.button.Position = off(if k == 1 then 252 else 372, 20)
				b.button.ZIndex = 5
			end
			table.insert(cards, card.button)
		end
		Page.stagger(ctx, cards)
	end,
	right = function(ctx, page)
		local name, theirs, id = others(ctx)
		local cards = chooser(
			ctx,
			page,
			0,
			"You give",
			"give",
			ctx.state.profile.skins,
			"No spare cloth yet. Open a present or play a few nights, then come back."
		)
		for _, c in
			chooser(
				ctx,
				page,
				200,
				if id then name .. " gives" else "The bot gives",
				"want",
				theirs,
				"Nothing to swap here yet."
			)
		do
			table.insert(cards, c)
		end
		local give, want = ctx.keep.give, ctx.keep.want
		local note = "Pick one from each side"
		local ok = false
		if give and want then
			if give == want then
				note = "Those are the same!"
			elseif id then
				ok = true
				note = string.format("%s for %s", Names.skin(give), Names.skin(want))
			else
				ok = def(give).value >= def(want).value * 0.9
				note = if ok then "The bot likes this swap" else "The bot wants something rarer"
			end
		end
		Page.words(
			page,
			note,
			23,
			0,
			414,
			280,
			56,
			{ hand = true, wrap = true, color = if ok then Felt.Ink else Page.Soft }
		)
		local b = Felt.tab(page, if id then "Send offer" else "Swap", 176, 58, Felt.Coral, Felt.Cream, function()
			if id then
				ctx.ask("tradePropose", { toUserId = id, give = give, ask = want })
			else
				ctx.ask("tradeBot", { give = give, ask = want })
			end
		end)
		b.button.Position = off(Page.W - 178, 412)
		b.button.ZIndex = 5
		b.enable(ok)
		if ok and not ctx.fresh then
			Motion.pop(b.button, 0.6)
		end
		Page.stagger(ctx, cards)
	end,
}
return Chapter
