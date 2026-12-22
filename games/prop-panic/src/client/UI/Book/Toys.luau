--!strict
-- Chapter one, the album: every toy you have been, and the closest he ever came to finding out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10)) :: any
local Client = script.Parent.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Skins = require(Client.House.Skins)
local Felt = require(script.Parent.Parent.Felt)
local Names = require(script.Parent.Parent.Names)
local Photo = require(script.Parent.Parent.Photo)
local Page = require(script.Parent.Page)

local off, V2 = UDim2.fromOffset, Vector2.new
local NIGHT = Color3.fromRGB(150, 132, 172)

local function rares(p: any, kind: string): number
	local n = 0
	for _, m in Config.Mutations.List do
		if p.rareForms[m.id .. ":" .. kind] then
			n += 1
		end
	end
	return n
end

local Chapter: Page.Chapter = {
	id = "Toys",
	name = "Album",
	icon = "disguise-nose-glasses",
	color = Felt.Honey,
	sig = function(st)
		return { st.profile.photos, st.profile.forms, st.profile.rareForms, st.featuredKind }
	end,
	left = function(ctx, page)
		local p = ctx.state.profile
		local kind = ctx.keep.toy
		local met = p.forms[kind] == true
		local shot = p.photos and p.photos[kind]
		if shot then
			local times = tonumber(shot.n) or 1
			local line = string.format(
				"He walked past %s. %.1f m",
				if times == 1 then "once" elseif times == 2 then "twice" else tostring(times) .. " times",
				tonumber(shot.d) or 0
			)
			local print = Photo.print(page, 316, shot.shot, line, true)
			print.frame.AnchorPoint = V2(0.5, 0.5)
			print.frame.Position = off(Page.W / 2, 160)
			print.frame.Rotation = -2.5
			print.frame.ZIndex = 3
			local s = Motion.scaleOf(print.frame)
			s.Scale = 0.86
			Motion.spring(s, { Scale = 1 }, 4, 0.55)
		else
			local stage = Felt.box(page, "Stage", off(340, 318), off(Page.W / 2, 172), V2(0.5, 0.5))
			stage.ZIndex = 3
			Photo.corners(stage, 340, 318, if met then Felt.Violet else Felt.Lavender)
			local toy = Page.toy(
				stage,
				kind,
				if met
					then { yaw = 20, pitch = 10, sway = 24 }
					else { yaw = 20, pitch = 10, eyes = false, tint = NIGHT },
				270,
				0.5,
				0.46
			)
			Page.standUp(toy, if ctx.fresh then 0.18 else 0)
			if met then
				Page.words(
					stage,
					"no photo yet",
					26,
					0,
					270,
					340,
					34,
					{ center = true, hand = true, color = Page.Soft }
				)
			end
		end
		if ctx.state.featuredKind == kind then
			local tag = Felt.patch(page, "Lucky", 170, 40, Felt.Coral, { radius = 14, shadow = 4 })
			Page.at(tag, 298, 4, 9)
			tag.Rotation = 7
			Page.words(tag, "Lucky this week", 22, 0, 1, 170, 38, { center = true, color = Felt.Cream })
		end
		Page.words(page, if met then Names.toy(kind) else "Not met yet", 34, 0, 338, Page.W, 40, { center = true })
		if met then
			local n = rares(p, kind)
			Page.words(
				page,
				if n > 0
					then "Rare cloths you have worn as this toy"
					else "Now and then a toy pops up in rare cloth. Keep changing!",
				22,
				0,
				372,
				Page.W,
				28,
				{ center = true, hand = true, color = Page.Soft }
			)
			for i, m in Config.Mutations.List do
				local x = Page.W / 2 + (i - 3) * 62
				local on = p.rareForms[m.id .. ":" .. kind] == true
				local f = Felt.box(page, "Rare", off(48, 48), off(x, 432), V2(0.5, 0.5))
				f.ZIndex = 4
				Felt.cloth(f, 48, 48, if on then Skins.get(m.id).swatch else Felt.Paper:Lerp(Felt.Ink, 0.14), {
					radius = 24,
					shadow = if on then 4 else 1,
				})
				if on then
					Page.icon(f, "star", 24, Felt.Cream, 24, 23)
				end
			end
		else
			Page.words(
				page,
				"Find one in the house, walk up to it and press E to become it.",
				23,
				40,
				374,
				Page.W - 80,
				60,
				{ center = true, hand = true, wrap = true, color = Page.Soft }
			)
		end
	end,
	right = function(ctx, page)
		local p = ctx.state.profile
		local taken = 0
		for _, kind in Config.PropKinds do
			if p.photos and p.photos[kind] then
				taken += 1
			end
		end
		Page.title(page, "Closest shaves", string.format("%d of %d photos", taken, #Config.PropKinds), Felt.Honey)
		local marker = Felt.box(page, "Marker", off(80, 80), off(0, 0), V2(0.5, 0.5))
		marker.ZIndex = 5
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 20)
		c.Parent = marker
		local st = Instance.new("UIStroke")
		st.Color = Felt.Berry
		st.Thickness = 4
		st.Parent = marker
		local cards: { GuiObject } = {}
		for i, kind in Config.PropKinds do
			local col, row = (i - 1) % 6, (i - 1) // 6
			local x, y = col * 79, 64 + row * 82
			local on = p.forms[kind] == true
			local shot = p.photos and p.photos[kind]
			local card = Page.card(
				page,
				x,
				y,
				72,
				74,
				if on then Felt.Cream else Felt.Paper:Lerp(Felt.Violet, 0.26),
				function()
					ctx.keep.toy = kind
					Motion.spring(marker, { Position = off(x + 36, y + 37) }, 5, 0.7)
					ctx.redraw("left")
				end
			)
			Page.toy(
				card.button,
				kind,
				if on then { pitch = 12 } else { pitch = 12, eyes = false, tint = NIGHT },
				if shot then 54 else 62,
				0.5,
				if shot then 0.36 else 0.48
			)
			if shot then
				Page.words(
					card.button,
					string.format("%.1f m", tonumber(shot.d) or 0),
					19,
					0,
					48,
					72,
					24,
					{ center = true, hand = true, color = Felt.Berry }
				).ZIndex =
					7
			elseif on then
				Photo.corners(card.button, 72, 74, Felt.Lavender)
			end
			if ctx.state.featuredKind == kind then
				Page.bead(card.button, "star", Felt.Coral, 64, 8, 24)
			end
			if kind == ctx.keep.toy then
				marker.Position = off(x + 36, y + 37)
			end
			table.insert(cards, card.button)
		end
		Page.stagger(ctx, cards)
	end,
}
return Chapter
