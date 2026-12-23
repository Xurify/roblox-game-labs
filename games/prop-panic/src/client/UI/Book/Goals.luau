--!strict
-- Chapter five: this week's list, the road ahead and the trophy shelf.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10)) :: any
local Felt = require(script.Parent.Parent.Felt)
local Names = require(script.Parent.Parent.Names)
local Page = require(script.Parent.Page)

local off = UDim2.fromOffset

local ERRANDS: { [string]: { icon: string, text: string } } = {
	keys = { icon = "music-note", text = "Wind %d music keys" },
	survive = { icon = "heart", text = "Last %d nights as a toy" },
	catch = { icon = "gift-box", text = "Box %d toys as Collector" },
	forms = { icon = "disguise-nose-glasses", text = "Become %d different toys" },
	rescue = { icon = "two-people", text = "Free %d friends" },
	taunt = { icon = "face-winking", text = "Tease him %d times" },
}
local KINDS: { [string]: { icon: string, color: Color3 } } = {
	coins = { icon = "star", color = Felt.Honey },
	skin = { icon = "clothes-hanger", color = Felt.Coral },
	emote = { icon = "music-note", color = Felt.Lavender },
	class = { icon = "lightning-bolt", color = Felt.Mint },
	hunterCos = { icon = "hat-fedora", color = Felt.Butter },
}

local Chapter: Page.Chapter = {
	id = "Goals",
	name = "Goals",
	icon = "star",
	color = Felt.Lavender,
	sig = function(st)
		local p = st.profile
		return {
			p.weekly,
			p.weeklyClaimed,
			p.level,
			p.xp,
			p.trophies,
			p.streak,
			p.coins >= st.nextTrophyPrice,
			st.weeklyChallenges,
		}
	end,
	left = function(ctx, page)
		local p = ctx.state.profile
		local note = Page.title(page, "This week", "", Felt.Lavender)
		ctx.tick(function()
			if note then
				note.Text = "New list in " .. Felt.long(math.max(0, ctx.state.secondsToWeekReset - ctx.since()))
			end
		end)
		local all = true
		local cards: { GuiObject } = {}
		for i, c in ctx.state.weeklyChallenges do
			local n = math.min(p.weekly[c.id] or 0, c.goal)
			local done = n >= c.goal
			all = all and done
			local e = ERRANDS[c.id]
			local card = Page.card(
				page,
				0,
				62 + (i - 1) * 104,
				Page.W,
				94,
				if done then Felt.Paper:Lerp(Felt.Leaf, 0.34) else Felt.Cream
			)
			Page.bead(
				card.button,
				if done then "check-large" else e.icon,
				if done then Felt.Leaf else Felt.Lavender,
				48,
				47,
				58,
				if done then Felt.Cream else Felt.Ink
			)
			Page.words(card.button, string.format(e.text, c.goal), 25, 92, 12, 366, 32, { fit = true })
			local seam = Felt.seam(card.button, 270, 20, if done then Felt.Leaf else Felt.Coral)
			seam.frame.Position = off(92, 55)
			seam.frame.ZIndex = 4
			seam.set(if ctx.fresh then 0 else n / c.goal, true)
			if ctx.fresh then
				task.delay(0.25 + i * 0.08, function()
					seam.set(n / c.goal)
				end)
			end
			Page.words(card.button, string.format("%d of %d", n, c.goal), 23, 370, 49, 84, 32, { right = true })
			table.insert(cards, card.button)
		end
		local pot = Page.card(page, 0, 378, Page.W, 94, Felt.Violet)
		Page.at(Felt.coin(pot.button, 58), 20, 17, 4)
		Page.words(pot.button, Felt.commas(Config.WeeklyRewardCoins), 34, 92, 12, 160, 40, { color = Felt.Butter })
		Page.words(
			pot.button,
			if p.weeklyClaimed then "Come back next week" else "for finishing all three",
			22,
			92,
			50,
			230,
			28,
			{ hand = true, color = Felt.Lavender }
		)
		if p.weeklyClaimed then
			Page.bead(pot.button, "check-large", Felt.Leaf, 420, 46, 46)
		else
			local b = Felt.tab(pot.button, "Collect", 140, 56, Felt.Honey, Felt.Ink, function()
				ctx.ask("claimWeekly")
			end)
			b.button.Position = off(312, 18)
			b.button.ZIndex = 5
			b.enable(all)
		end
		table.insert(cards, pot.button)
		Page.stagger(ctx, cards)
	end,
	right = function(ctx, page)
		local p = ctx.state.profile
		local info = ctx.state.levelInfo
		Page.title(
			page,
			string.format("Level %d", p.level),
			string.format("%s of %s stars", Felt.commas(info.into), Felt.commas(info.need)),
			Felt.Honey
		)
		local seam = Felt.seam(page, Page.W, 26, Felt.Honey)
		seam.frame.Position = off(0, 66)
		seam.frame.ZIndex = 3
		local part = info.into / math.max(1, info.need)
		seam.set(if ctx.fresh then 0 else part, true)
		if ctx.fresh then
			task.delay(0.3, function()
				seam.set(part)
			end)
		end
		-- the road: next five rewards on one thread
		local road = Instance.new("Frame")
		road.BackgroundColor3 = Felt.Ink
		road.BackgroundTransparency = 0.6
		road.BorderSizePixel = 0
		road.Size = off(376, 4)
		road.Position = off(46, 144)
		road.ZIndex = 2
		road.Parent = page
		local cards: { GuiObject } = {}
		local slot = 0
		for level = p.level + 1, p.level + 40 do
			local r = Config.LevelRewards[level]
			if r and slot < 5 then
				local x = 46 + slot * 94
				slot += 1
				local kind = KINDS[r.kind] or KINDS.coins
				local bead = Page.bead(page, kind.icon, kind.color, x, 146, if slot == 1 then 68 else 56, Felt.Ink)
				Page.words(
					page,
					string.format("Level %d", level),
					20,
					x - 47,
					184,
					94,
					24,
					{ center = true, fit = true }
				)
				Page.words(page, (string.gsub(Names.reward(level) or "", " fabric$", "")), 20, x - 45, 207, 90, 44, {
					center = true,
					hand = true,
					wrap = true,
					color = Page.Soft,
					y = Enum.TextYAlignment.Top,
				})
				table.insert(cards, bead)
			end
		end
		if slot == 0 then
			Page.words(
				page,
				"You have collected every reward on the road!",
				24,
				0,
				130,
				Page.W,
				40,
				{ center = true, hand = true }
			)
		end
		Page.words(page, "Trophy shelf", 27, 0, 262, 240, 32)
		Page.words(
			page,
			string.format("%d on show in the hall", p.trophies),
			21,
			200,
			266,
			Page.W - 200,
			28,
			{ hand = true, right = true, color = Page.Soft }
		)
		local shelf = Felt.patch(page, "Shelf", Page.W, 88, Felt.Plum, { radius = 16, shadow = 5 })
		Page.at(shelf, 0, 300, 2)
		for i = 1, 6 do
			local have = i <= p.trophies
			Page.icon(shelf, "trophy", 40, if have then Felt.Honey else Felt.Violet, 34 + (i - 1) * 46, 43)
		end
		local b = Felt.tab(shelf, Felt.commas(ctx.state.nextTrophyPrice), 152, 56, Felt.Honey, Felt.Ink, function()
			ctx.ask("buyTrophy")
		end, "trophy")
		b.button.Position = off(302, 14)
		b.button.ZIndex = 5
		b.enable(p.coins >= ctx.state.nextTrophyPrice)
		-- small promises
		local left = Page.card(page, 0, 402, 228, 70, Felt.Cream)
		Page.icon(left.button, "flame", 36, Felt.Coral, 32, 34)
		Page.words(
			left.button,
			if p.streak == 1 then "1 day in the house" else string.format("%d days in the house", p.streak),
			22,
			58,
			8,
			164,
			28,
			{ fit = true }
		)
		Page.words(
			left.button,
			"Come back tomorrow",
			20,
			58,
			35,
			164,
			26,
			{ hand = true, color = Page.Soft, fit = true }
		)
		local right = Page.card(page, 240, 402, 228, 70, Felt.Night)
		Page.icon(right.button, "moon", 34, Felt.Butter, 32, 34)
		Page.words(right.button, "Lights out", 22, 58, 8, 164, 28, { color = Felt.Cream })
		local when =
			Page.words(right.button, "", 20, 58, 35, 164, 26, { hand = true, color = Felt.Lavender, fit = true })
		ctx.tick(function()
			when.Text = "in " .. Felt.long(math.max(0, ctx.state.secondsToLightsOut - ctx.since()))
		end)
		table.insert(cards, left.button)
		table.insert(cards, right.button)
		Page.stagger(ctx, cards)
	end,
}
return Chapter
