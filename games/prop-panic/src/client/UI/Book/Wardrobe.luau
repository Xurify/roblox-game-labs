--!strict
-- Chapter two: cloth, tricks, dances and the Collector's hats.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10)) :: any
local Client = script.Parent.Parent.Parent
local Collector = require(Client.House.Collector)
local Motion = require(Client.Kit.Motion)
local Stage = require(Client.Kit.Stage)
local Felt = require(script.Parent.Parent.Felt)
local Names = require(script.Parent.Parent.Names)
local Page = require(script.Parent.Page)

local off, V2 = UDim2.fromOffset, Vector2.new
local NIGHT = Color3.fromRGB(176, 162, 194)

local DRAWERS = {
	{ id = "Cloth", text = "Cloth" },
	{ id = "Tricks", text = "Tricks" },
	{ id = "Dances", text = "Dances" },
	{ id = "Hats", text = "Hats" },
}
local TRICKS: { [string]: { icon: string, blurb: string, color: Color3 } } = {
	Decoy = {
		icon = "two-stacked-squares",
		blurb = "Leave a fake copy of yourself. If he bonks it, he sees stars.",
		color = Felt.Butter,
	},
	Shifter = {
		icon = "two-arrows-to-center",
		blurb = "Shrink to half your size for 8 seconds.",
		color = Felt.Mint,
	},
	Smoke = {
		icon = "cloud",
		blurb = "Dash away in a cloud of cotton stuffing.",
		color = Felt.Lavender,
	},
	Spring = {
		icon = "arrow-large-up",
		blurb = "Boing! Land on his hat to make him dizzy.",
		color = Felt.Coral,
	},
}
local HATS = {
	{ id = "", name = "Plain hat", how = "" },
	{ id = "Antlers", name = "Antlers", how = "Reach level 30" },
	{ id = "Halo", name = "Halo", how = "Reach level 40" },
	{ id = "Lantern", name = "Ghost Lantern", how = "On the shop page" },
	{ id = "Crown", name = "Pumpkin Crown", how = "On the shop page" },
}
local HOW: { [string]: string } = { Dance = "On the shop page" }
for level, r in Config.LevelRewards do
	if r.id and r.kind ~= "class" and not HOW[r.id] then
		HOW[r.id] = string.format("Reach level %d", level)
	end
end

local function dance(id: string, slot: Frame): (number) -> ()
	local home = slot.Position
	return function(t: number)
		if id == "Wobble" then
			slot.Rotation = math.sin(t * 9) * 12
		elseif id == "Spin" then
			slot.Rotation = (t * 200) % 360
		elseif id == "Moonwalk" then
			slot.Position = home + off(math.sin(t * 1.8) * 60, 0)
			slot.Rotation = -7 + math.sin(t * 12) * 2
		else
			slot.Position = home + off(math.sin(t * 4) * 26, -math.abs(math.sin(t * 8)) * 26)
			slot.Rotation = math.sin(t * 4) * 16
		end
	end
end

local function hero(page: Frame, color: Color3): Frame
	local stage = Felt.box(page, "Stage", off(280, 280), off(Page.W / 2, 152), V2(0.5, 0.5))
	stage.ZIndex = 3
	Felt.cloth(stage, 280, 280, color, { radius = 140, shadow = 6 })
	return stage
end

local function under(page: Frame, name: string, line: string)
	Page.words(page, name, 36, 0, 302, Page.W, 42, { center = true })
	Page.words(page, line, 23, 24, 344, Page.W - 48, 56, {
		center = true,
		hand = true,
		wrap = true,
		color = Page.Soft,
		y = Enum.TextYAlignment.Top,
	})
end

local function deed(page: Frame, text: string, color: Color3, ink: Color3, icon: string?, fn: (() -> ())?): Felt.Tab
	local tab = Felt.tab(page, text, 290, 60, color, ink, fn, icon)
	tab.button.AnchorPoint = V2(0.5, 0.5)
	tab.button.Position = off(Page.W / 2, 438)
	tab.button.ZIndex = 6
	if not fn then
		tab.enable(false)
		tab.label.TextTransparency = 0
	end
	return tab
end

local function wearing(page: Frame, text: string)
	deed(page, text, Felt.Paper:Lerp(Felt.Leaf, 0.35), Felt.Ink, "check-large", nil)
end
local function locked(page: Frame, text: string)
	deed(page, text, Felt.Paper:Lerp(Felt.Violet, 0.3), Felt.Ink, "lock-closed", nil)
end

local left: { [string]: (Page.Ctx, Frame) -> () } = {}
function left.Cloth(ctx, page)
	local p = ctx.state.profile
	local id = ctx.keep.skin or p.skin
	local def: any
	for _, s in Config.Skins do
		if s.id == id then
			def = s
		end
	end
	local own = (p.skins[id] or 0) > 0
	local stage = hero(page, if own then Page.rarity[def.rarity] else Felt.Lavender)
	local toy = Page.toy(stage, ctx.keep.toy, { skin = id, yaw = 20, pitch = 10, sway = 24 }, 292, 0.5, 0.46)
	Page.standUp(toy, if ctx.fresh then 0.18 else 0)
	local tag = Felt.patch(page, "Rarity", 132, 38, Page.rarity[def.rarity], { radius = 14, shadow = 4 })
	Page.at(tag, 330, 10, 6)
	tag.Rotation = 6
	Page.words(tag, def.rarity, 23, 0, 0, 132, 36, { center = true })
	local n = p.skins[id] or 0
	under(
		page,
		def.name,
		if id == "Classic"
			then "The way every toy leaves the workshop."
			elseif own then (if n > 1 then string.format("You have %d. Swap a spare one!", n) else "Yours to keep.")
			else "Turns up in presents, on the cart and in lucky changes."
	)
	if p.skin == id then
		wearing(page, "Wearing it")
	elseif own then
		deed(page, "Wear it", Felt.Coral, Felt.Cream, "clothes-hanger", function()
			ctx.ask("equipSkin", { id = id })
		end)
	else
		locked(page, HOW[id] or "Find it first")
	end
end

function left.Tricks(ctx, page)
	local p = ctx.state.profile
	local id = ctx.keep.trick or p.class
	local def: any
	for _, c in Config.Classes do
		if c.id == id then
			def = c
		end
	end
	local look = TRICKS[id]
	local stage = hero(page, look.color)
	local toy = Page.toy(stage, ctx.keep.toy, { skin = p.skin, yaw = 20, pitch = 10 }, 220, 0.5, 0.48)
	local ghost: Frame? = nil
	if id == "Decoy" then
		ghost = Page.toy(stage, ctx.keep.toy, { skin = p.skin, yaw = -20, pitch = 10, eyes = false }, 150, 0.8, 0.62, 4)
	end
	local home, big = toy.Position, toy.Size
	ctx.frame(function(t)
		local k = t % 2.6
		if id == "Shifter" then
			local s = if k < 1.3 then 1 else 0.5
			toy.Size = toy.Size:Lerp(off(big.X.Offset * s, big.Y.Offset * s), 0.18)
		elseif id == "Smoke" then
			local x = if k < 1.3 then -70 else 70
			toy.Position = toy.Position:Lerp(home + off(x, 0), 0.16)
			toy.Rotation = (toy.Position.X.Offset - x) * 0.14
		elseif id == "Spring" then
			local h = k % 1.3 / 1.3
			toy.Position = home + off(0, 30 - math.sin(h * math.pi) * 110)
			toy.Size = off(big.X.Offset, big.Y.Offset * (if h < 0.08 or h > 0.94 then 0.82 else 1))
		elseif ghost then
			ghost.Rotation = math.sin(t * 5) * 3
			toy.Rotation = math.sin(t * 2.4) * 5
		end
	end)
	under(page, def.name, look.blurb)
	if p.class == id then
		wearing(page, "In your pocket")
	elseif p.classes[id] then
		deed(page, "Take this trick", Felt.Coral, Felt.Cream, look.icon, function()
			ctx.ask("equipClass", { id = id })
		end)
	elseif p.level < def.level then
		locked(page, string.format("Reach level %d", def.level))
	elseif p.coins < def.price then
		locked(page, string.format("%s more coins", Felt.commas(def.price - p.coins)))
	else
		deed(page, string.format("Learn for %s", Felt.commas(def.price)), Felt.Honey, Felt.Ink, nil, function()
			ctx.ask("buyClass", { id = id })
		end)
	end
end

function left.Dances(ctx, page)
	local p = ctx.state.profile
	local id = ctx.keep.dance or (if p.emote ~= "" then p.emote else "Wobble")
	local own = p.emotes[id] == true
	local stage = hero(page, if own then Felt.Coral else Felt.Lavender)
	local toy = Page.toy(stage, ctx.keep.toy, { skin = p.skin, yaw = 20, pitch = 10 }, 210, 0.5, 0.5)
	ctx.frame(dance(id, toy))
	under(page, Names.dance(id), "You do this one when you taunt. Bold!")
	if p.emote == id then
		wearing(page, "Your taunt dance")
	elseif own then
		deed(page, "Dance this one", Felt.Coral, Felt.Cream, "music-note", function()
			ctx.ask("equipEmote", { id = id })
		end)
	else
		locked(page, HOW[id] or "Not yours yet")
	end
end

function left.Hats(ctx, page)
	local p = ctx.state.profile
	local id = ctx.keep.hat or p.hunterHat
	local own = id == "" or p.hunterCos[id] == true
	local stage = hero(page, if own then Felt.Mint else Felt.Lavender)
	local slot = Felt.box(stage, "Figure", off(300, 300), UDim2.fromScale(0.5, 0.44), V2(0.5, 0.5))
	slot.ZIndex = 5
	task.spawn(function()
		local m = Collector.figure(p.hunterType, id)
		Stage.show(slot, m, {
			yaw = 196,
			pitch = 3,
			zoom = 2,
			lift = 0.24,
			sway = 14,
			light = Page.Lamp,
			ambient = Page.Fill,
			lightDirection = Page.Front,
		})
		m:Destroy()
	end)
	Page.standUp(slot, if ctx.fresh then 0.18 else 0)
	local how = ""
	local name = ""
	for _, h in HATS do
		if h.id == id then
			name, how = h.name, h.how
		end
	end
	under(page, name, "Worn when it is your turn to carry the lantern.")
	if p.hunterHat == id then
		wearing(page, "On his head")
	elseif own then
		deed(page, "Put it on", Felt.Coral, Felt.Cream, "hat-fedora", function()
			ctx.ask("equipHunterHat", { id = id })
		end)
	else
		locked(page, how)
	end
end

local right: { [string]: (Page.Ctx, Frame) -> { GuiObject } } = {}
local function choose(ctx: Page.Ctx, key: string, id: string)
	ctx.keep[key] = id
	ctx.redraw()
end
function right.Cloth(ctx, page)
	local p = ctx.state.profile
	local cards: { GuiObject } = {}
	local now = ctx.keep.skin or p.skin
	for i, s in Config.Skins do
		local x, y = (i - 1) % 4 * 119, 122 + (i - 1) // 4 * 120
		local own = (p.skins[s.id] or 0) > 0
		local card = Page.card(
			page,
			x,
			y,
			111,
			112,
			if own then Page.rarity[s.rarity] else Felt.Paper:Lerp(Felt.Violet, 0.26),
			function()
				choose(ctx, "skin", s.id)
			end
		)
		Page.toy(
			card.button,
			ctx.keep.toy,
			{ skin = s.id, pitch = 12, tint = if own then nil else NIGHT, eyes = own },
			88,
			0.5,
			0.42
		)
		Page.words(card.button, s.name, 20, 4, 83, 103, 24, { hand = true, center = true, fit = true, z = 6 })
		if p.skin == s.id then
			Page.bead(card.button, "check-large", Felt.Leaf, 100, 12, 28)
		elseif not own then
			Page.bead(card.button, "lock-closed", Felt.Violet, 100, 12, 26)
		end
		card.pick(now == s.id)
		table.insert(cards, card.button)
	end
	return cards
end

local function row(
	ctx: Page.Ctx,
	page: Frame,
	i: number,
	o: {
		id: string,
		key: string,
		icon: string,
		color: Color3,
		name: string,
		note: string,
		own: boolean,
		worn: boolean,
		picked: boolean,
		step: number,
	}
): GuiObject
	local h = o.step - 10
	local card = Page.card(
		page,
		0,
		122 + (i - 1) * o.step,
		Page.W,
		h,
		if o.own then Felt.Cream else Felt.Paper:Lerp(Felt.Violet, 0.2),
		function()
			choose(ctx, o.key, o.id)
		end
	)
	Page.bead(card.button, o.icon, o.color, 40, h / 2, math.min(52, h - 14), Felt.Ink)
	Page.words(card.button, o.name, 26, 80, h / 2 - 29, 290, 30)
	Page.words(card.button, o.note, 21, 80, h / 2 + 1, 300, 26, { hand = true, color = Page.Soft })
	if o.worn then
		Page.bead(card.button, "check-large", Felt.Leaf, Page.W - 36, h / 2, 36)
	elseif not o.own then
		Page.bead(card.button, "lock-closed", Felt.Violet, Page.W - 36, h / 2, 34)
	end
	card.pick(o.picked)
	return card.button
end

function right.Tricks(ctx, page)
	local p = ctx.state.profile
	local cards: { GuiObject } = {}
	for i, c in Config.Classes do
		local own = p.classes[c.id] == true
		local note = if own
			then string.format("Ready again after %d s", c.cooldown)
			elseif p.level < c.level then string.format("Level %d, %s coins", c.level, Felt.commas(c.price))
			else string.format("%s coins", Felt.commas(c.price))
		table.insert(
			cards,
			row(ctx, page, i, {
				id = c.id,
				key = "trick",
				icon = TRICKS[c.id].icon,
				color = TRICKS[c.id].color,
				name = c.name,
				note = note,
				own = own,
				worn = p.class == c.id,
				picked = (ctx.keep.trick or p.class) == c.id,
				step = 89,
			})
		)
	end
	return cards
end
function right.Dances(ctx, page)
	local p = ctx.state.profile
	local cards: { GuiObject } = {}
	for i, id in Config.Emotes do
		local own = p.emotes[id] == true
		table.insert(
			cards,
			row(ctx, page, i, {
				id = id,
				key = "dance",
				icon = "music-note",
				color = ({ Felt.Butter, Felt.Mint, Felt.Lavender, Felt.Coral })[i],
				name = Names.dance(id),
				note = if own then "Yours" else HOW[id] or "",
				own = own,
				worn = p.emote == id,
				picked = (ctx.keep.dance or p.emote) == id,
				step = 89,
			})
		)
	end
	return cards
end
function right.Hats(ctx, page)
	local p = ctx.state.profile
	local cards: { GuiObject } = {}
	for i, h in HATS do
		local own = h.id == "" or p.hunterCos[h.id] == true
		table.insert(
			cards,
			row(ctx, page, i, {
				id = h.id,
				key = "hat",
				icon = if h.id == "Crown" then "crown" elseif h.id == "Halo" then "sun" else "hat-fedora",
				color = ({ Felt.Lavender, Felt.Honey, Felt.Butter, Felt.Mint, Felt.Coral })[i],
				name = h.name,
				note = if own then "Yours" else h.how,
				own = own,
				worn = p.hunterHat == h.id,
				picked = (ctx.keep.hat or p.hunterHat) == h.id,
				step = 71,
			})
		)
	end
	return cards
end

local Chapter: Page.Chapter = {
	id = "Wardrobe",
	name = "Wardrobe",
	icon = "clothes-hanger",
	color = Felt.Coral,
	sig = function(st)
		local p = st.profile
		return { p.skins, p.skin, p.classes, p.class, p.emotes, p.emote, p.hunterCos, p.hunterHat, p.level, p.coins }
	end,
	left = function(ctx, page)
		left[ctx.keep.drawer or "Cloth"](ctx, page)
	end,
	right = function(ctx, page)
		local open = ctx.keep.drawer or "Cloth"
		Page.title(page, "Wardrobe", nil, Felt.Coral)
		for i, d in DRAWERS do
			local on = d.id == open
			local tab = Felt.tab(
				page,
				d.text,
				111,
				46,
				if on then Felt.Coral else Felt.Paper:Lerp(Felt.Violet, 0.2),
				if on then Felt.Cream else Felt.Ink,
				function()
					ctx.keep.drawer = d.id
					ctx.redraw()
				end
			)
			tab.button.Position = off((i - 1) * 119, 62)
			tab.button.ZIndex = 4
			if on and not ctx.fresh then
				Motion.pop(tab.button, 0.5)
			end
		end
		Page.stagger(ctx, right[open](ctx, page))
	end,
}
return Chapter
