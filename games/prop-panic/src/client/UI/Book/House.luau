--!strict
-- Chapter three: which house, whose turn, which silly rule.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10)) :: any
local Client = script.Parent.Parent.Parent
local Collector = require(Client.House.Collector)
local Motion = require(Client.Kit.Motion)
local Paint = require(Client.Kit.Paint)
local Stage = require(Client.Kit.Stage)
local Felt = require(script.Parent.Parent.Felt)
local Page = require(script.Parent.Page)

local off, V2 = UDim2.fromOffset, Vector2.new
local C = Color3.fromRGB

-- Two little night scenes painted in crayon: a cosy cottage and a tall manor.
local function scene(target: ImageLabel, manor: boolean)
	local W, H = 222, 138
	local top, low = if manor then C(38, 34, 78) else C(76, 58, 116), if manor then C(96, 92, 156) else C(214, 140, 132)
	local wall = if manor then C(52, 46, 84) else C(116, 72, 98)
	local roof = if manor then C(34, 30, 62) else C(78, 48, 82)
	local hill = if manor then C(44, 58, 82) else C(82, 104, 96)
	local glow = C(255, 214, 128)
	local mx, my = if manor then 176 else 44, 32
	local function inside(x: number, y: number, l: number, t: number, r: number, b: number): boolean
		return x >= l and x <= r and y >= t and y <= b
	end
	local windows: { { number } } = if manor
		then {
			{ 78, 62, 90, 80 },
			{ 104, 50, 118, 72 },
			{ 132, 62, 144, 80 },
			{ 78, 90, 90, 108 },
			{ 132, 90, 144, 108 },
		}
		else { { 84, 78, 102, 96 }, { 124, 78, 142, 96 }, { 106, 48, 120, 60 } }
	Felt.picture("scene" .. tostring(manor), W, H, target, function(x, y)
		local wob = Paint.fbm(x * 0.08, y * 0.08, 4, 2) * 5
		local px, py = x + wob * 0.5, y + wob * 0.5
		local c = top:Lerp(low, math.clamp(y / 104, 0, 1))
		local d = math.sqrt((px - mx) ^ 2 + (py - my) ^ 2)
		c = c:Lerp(C(255, 244, 214), math.clamp(18 - d, 0, 1) * 0.96 + math.clamp(1 - (d - 18) / 34, 0, 1) * 0.22)
		local s = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
		if y < 74 and s - math.floor(s) > 0.9965 then
			c = C(255, 246, 222)
		end
		local ground = 112 - math.sin(x * 0.021 + 0.6) * 9
		local house, cap
		if manor then
			house = inside(px, py, 68, 54, 154, 122) or inside(px, py, 96, 36, 126, 60)
			cap = (py > 34 and py < 56 and math.abs(px - 80) < (py - 32) * 0.62)
				or (py > 34 and py < 56 and math.abs(px - 142) < (py - 32) * 0.62)
				or (py > 8 and py < 38 and math.abs(px - 111) < (py - 6) * 0.56)
		else
			house = inside(px, py, 74, 66, 150, 122)
			cap = (py > 30 and py < 70 and math.abs(px - 112) < (py - 26) * 1.12) or inside(px, py, 132, 28, 142, 56)
		end
		if house then
			c = wall
		end
		if cap then
			c = roof
		end
		if house and inside(px, py, 105, 98, 119, 124) then
			c = roof
		end
		for _, w in windows do
			if inside(px, py, w[1], w[2], w[3], w[4]) then
				local cross = math.abs(px - (w[1] + w[3]) / 2) < 1 or math.abs(py - (w[2] + w[4]) / 2) < 1
				c = if cross then roof else glow
			elseif house or cap then
				local dx = math.max(w[1] - px, px - w[3], 0)
				local dy = math.max(w[2] - py, py - w[4], 0)
				c = c:Lerp(glow, math.clamp(0.34 - math.sqrt(dx * dx + dy * dy) * 0.05, 0, 1))
			end
		end
		if y > ground then
			c = hill:Lerp(C(30, 26, 50), math.clamp((y - ground) / 52, 0, 0.6))
		end
		local wax = Paint.fbm(x * 0.5, y * 0.22, 8, 2) * 0.16
		c = c:Lerp(if wax > 0 then C(255, 250, 240) else C(20, 14, 36), math.abs(wax))
		local edge = math.min(x, y, W - x, H - y) + Paint.fbm(x * 0.2, y * 0.2, 2, 2) * 3
		return c.R, c.G, c.B, math.clamp(edge, 0, 1)
	end)
end

local PLACES = {
	Willow = { name = "Willow House", line = "Warm, cosy, creaky" },
	Manor = { name = "Moonlit Manor", line = "Only the moon for light" },
}
local RULES = {
	{ id = "GiantProps", name = "Giant toys", icon = "arrow-large-up" },
	{ id = "TwoHunters", name = "Two Collectors", icon = "two-people" },
	{ id = "TinyMap", name = "One small room", icon = "two-arrows-to-center" },
}
local SIDES = {
	{ id = "Prop", name = "Toy", icon = "disguise-nose-glasses" },
	{ id = "Either", name = "Surprise me", icon = "two-stacked-dice" },
	{ id = "Hunter", name = "Collector", icon = "hat-fedora" },
}

local Chapter: Page.Chapter = {
	id = "House",
	name = "House",
	icon = "house",
	color = Felt.Mint,
	sig = function(st)
		local p = st.profile
		return {
			st.selectedMapId,
			st.modifiers,
			st.unlockedMaps,
			st.unlockedHunters,
			p.rolePref,
			p.hunterType,
			p.hunterHat,
		}
	end,
	left = function(ctx, page)
		Page.title(page, "Tonight's house", nil, Felt.Mint)
		local cards: { GuiObject } = {}
		for i, m in Config.Maps do
			local open = Page.has(ctx.state.unlockedMaps, m.id)
			local x = (i - 1) * 240
			local card = Page.card(
				page,
				x,
				62,
				228,
				216,
				if open then Felt.Cream else Felt.Paper:Lerp(Felt.Violet, 0.24),
				function()
					if open then
						ctx.ask("selectMap", { id = m.id })
					end
				end
			)
			local pic: any = Instance.new("ImageLabel")
			pic.Size = off(208, 128)
			pic.Position = off(10, 10)
			pic.ZIndex = 4
			pic.ImageColor3 = if open then Color3.new(1, 1, 1) else C(150, 136, 176)
			pic.Parent = card.button
			scene(pic, m.id == "Manor")
			local info = PLACES[m.id] or { name = m.name, line = "" }
			Page.words(card.button, info.name, 25, 8, 142, 212, 30, { center = true })
			local days = math.max(1, math.ceil((m.unlockDay or 0) - ctx.state.daysSinceJoin))
			Page.words(
				card.button,
				if open
					then info.line
					elseif days == 1 then "Opens tomorrow"
					else string.format("Opens in %d days", days),
				21,
				8,
				172,
				212,
				28,
				{ center = true, hand = true, color = Page.Soft }
			)
			if not open then
				Page.bead(card.button, "lock-closed", Felt.Violet, 114, 74, 54)
			end
			card.pick(ctx.state.selectedMapId == m.id)
			table.insert(cards, card.button)
		end
		Page.words(page, "Silly rules", 27, 0, 296, 220, 32)
		Page.words(
			page,
			"For everyone, next night",
			21,
			200,
			300,
			Page.W - 200,
			28,
			{ hand = true, right = true, color = Page.Soft }
		)
		for i, r in RULES do
			local on = ctx.state.modifiers and ctx.state.modifiers[r.id] == true
			local x = (i - 1) * 159
			local card = Page.card(
				page,
				x,
				338,
				150,
				134,
				if on then Felt.Butter else Felt.Paper:Lerp(Felt.Violet, 0.16),
				function()
					ctx.ask("toggleModifier", { name = r.id })
				end
			)
			Page.bead(
				card.button,
				r.icon,
				if on then Felt.Coral else Felt.Lavender,
				75,
				42,
				54,
				if on then Felt.Cream else Felt.Ink
			)
			Page.words(card.button, r.name, 21, 4, 74, 142, 26, { center = true, fit = true })
			Page.words(card.button, if on then "On" else "Off", 21, 4, 100, 142, 24, {
				center = true,
				hand = true,
				color = if on then Felt.Berry else Page.Soft,
			})
			card.pick(on)
			table.insert(cards, card.button)
		end
		Page.stagger(ctx, cards)
	end,
	right = function(ctx, page)
		local p = ctx.state.profile
		Page.title(page, "I want to be", nil, Felt.Mint)
		local cards: { GuiObject } = {}
		for i, s in SIDES do
			local on = p.rolePref == s.id
			local card = Page.card(page, (i - 1) * 159, 62, 150, 112, if on then Felt.Mint else Felt.Cream, function()
				ctx.ask("setRolePref", { pref = s.id })
			end)
			Page.icon(card.button, s.icon, 44, Felt.Ink, 75, 40)
			Page.words(card.button, s.name, 23, 4, 70, 142, 30, { center = true, fit = true })
			card.pick(on)
			table.insert(cards, card.button)
		end
		Page.words(page, "When I carry the lantern", 27, 0, 192, Page.W, 32)
		for i, h in Config.HunterTypes do
			local open = Page.has(ctx.state.unlockedHunters, h.id)
			local on = p.hunterType == h.id
			local card = Page.card(
				page,
				(i - 1) * 240,
				234,
				228,
				238,
				if not open then Felt.Paper:Lerp(Felt.Violet, 0.24) elseif on then Felt.Butter else Felt.Cream,
				function()
					if open then
						ctx.ask("equipHunterType", { id = h.id })
					end
				end
			)
			local slot = Felt.box(card.button, "Figure", off(170, 170), off(114, 82), V2(0.5, 0.5))
			slot.ZIndex = 4
			task.spawn(function()
				local m = Collector.figure(h.id, if open then p.hunterHat else nil)
				Stage.show(slot, m, {
					yaw = 200,
					pitch = 4,
					zoom = 1.3,
					light = Page.Lamp,
					ambient = Page.Fill,
					lightDirection = Page.Front,
					tint = if open then nil else C(84, 64, 108),
				})
				m:Destroy()
			end)
			Page.words(card.button, h.name, 25, 8, 168, 212, 30, { center = true })
			local days = math.max(1, math.ceil((h.unlockDay or 0) - ctx.state.daysSinceJoin))
			Page.words(
				card.button,
				if not open
					then (if days == 1 then "Joins tomorrow" else string.format("Joins in %d days", days))
					elseif h.id == "Warden" then "Hums to make toys blink"
					else "Sniffs out hiding toys",
				21,
				6,
				198,
				216,
				28,
				{ center = true, hand = true, color = Page.Soft, fit = true }
			)
			if not open then
				Page.bead(card.button, "lock-closed", Felt.Violet, 196, 32, 42)
			end
			card.pick(on)
			table.insert(cards, card.button)
			if on and not ctx.fresh then
				Motion.pop(slot, 0.4)
			end
		end
		Page.stagger(ctx, cards)
	end,
}
return Chapter
