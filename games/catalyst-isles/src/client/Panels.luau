--!strict
-- The Atelier: one porcelain slab that holds everything outside of play. Six tiles along its left edge
-- turn the page. Pages are redrawn only when the part of the state they show has changed.
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(ReplicatedStorage.Shared.Sim.ReactionData)
local Art = require(script.Parent.Art)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Theme = require(script.Parent.Theme)
local Trinkets = require(script.Parent.Trinkets)

local LocalPlayer = Players.LocalPlayer
local C = Color3.fromRGB
local px = UDim2.fromOffset
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local TOP = Enum.TextYAlignment.Top
local MID = Vector2.new(0.5, 0.5)

local Panels = {}
Panels.onVisible = nil :: ((boolean) -> ())?

type State = { [string]: any }
local S: State = {}
local gotAt = os.clock()
local remote: RemoteEvent

local W, H = 1150, 566
local SLAB = Vector2.new(1250, 720)

local gui: ScreenGui
local shade: ImageButton
local holder: Frame
local fit: UIScale
local slab: ImageLabel
local bodyScale: UIScale
local body: ScrollingFrame
local page: Frame
local titleLabel: TextLabel
local subLabel: TextLabel
local purse: TextLabel
local blur: BlurEffect
local tabs: { [string]: { b: ImageButton, icon: any, dot: ImageLabel, label: TextLabel } } = {}

local open = false
local current = "gauntlets"
local sub: { [string]: string } = {}
local signature = ""
local pick = { element = "Fire", tile = "melt", codex = "pairs", relic = "ember_idol", boss = 1 }
local ticking: { () -> () } = {}
local shownShards = 0

type Tab = { id: string, name: string, icon: string, line: string }
local TABS: { Tab } = {
	{ id = "gauntlets", name = "Gauntlets", icon = "hand-two-arrows-horizontal", line = "One element for each hand" },
	{ id = "codex", name = "Codex", icon = "book-open", line = "Every reaction you find is painted here" },
	{ id = "isles", name = "Voyages", icon = "compass", line = "Choose where to fight" },
	{ id = "haven", name = "Market", icon = "building-store", line = "Merchant, kiln and weekly cache" },
	{ id = "exchange", name = "Relics", icon = "trophy", line = "Collect, sell and trade" },
	{ id = "wardrobe", name = "Wardrobe", icon = "cursor-stars", line = "Glazes and trails, never power" },
}

local KIND: { [string]: string } = {
	Blast = "A heavy burst that throws everyone near it.",
	Tornado = "Raises a tornado that keeps burning whoever it catches.",
	Field = "Leaves the ground dangerous for a while.",
	Freeze = "Locks the target in ice. Hit it again to shatter it.",
	Stun = "Stops the target cold for a moment.",
	Slow = "Makes everyone near it drag their feet.",
	Pull = "Drags everyone near it into one spot.",
	Shred = "Tears armour open. Best against bosses.",
	Spread = "Jumps to everyone nearby and marks them too.",
	Launch = "Sends the target flying. Aim for the sea.",
	Wall = "Raises a wall of thorns.",
	Burn = "Keeps hurting the target after the hit.",
	Steam = "Hides the area in hot steam.",
}
local TOUCH: { [string]: string } = {
	Frozen = "someone who is frozen",
	Wet = "someone who is wet",
	Water = "someone standing in water",
	Oil = "someone standing in oil",
	Grass = "someone standing on grass",
	Ice = "someone standing on ice",
	Burning = "someone standing in fire",
	Mud = "someone standing in mud",
	Miasma = "someone standing in miasma",
}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end
local function num(v: any, other: number?): number
	return tonumber(v) or other or 0
end
local function tbl(v: any): State
	return if type(v) == "table" then v else {}
end
local function send(kind: string, args: any?)
	remote:FireServer(kind, args or {})
end
local function since(): number
	return os.clock() - gotAt
end
local function every(fn: () -> ())
	table.insert(ticking, fn)
	fn()
end
local function card(parent: Instance, key: string, x: number, y: number, w: number, h: number, k: number?): ImageLabel
	return Theme.plate(parent, key, px(w, h), px(x, y), nil, k or 0.62)
end
local function pip(parent: Instance, on: boolean, x: number, y: number)
	Theme.image(parent, "disc", px(14, 14), px(x, y), if on then Theme.Gold else C(206, 198, 182))
end
-- Shard price or reward: number with the crystal beside it, centred on x.
local function price(parent: Instance, n: number, pos: UDim2, size: number, color: Color3?, prefix: string?): Frame
	local f = Theme.frame(parent, px(0, size + 8), pos, Vector2.new(0.5, 0))
	f.AutomaticSize = Enum.AutomaticSize.X
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 5)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = f
	local l = Theme.text(f, {
		text = (prefix or "") .. Theme.commas(n),
		size = size,
		font = Theme.Bold,
		color = color or Theme.Ink,
		box = px(0, size + 8),
	})
	l.AutomaticSize = Enum.AutomaticSize.X
	l.LayoutOrder = 1
	Theme.image(f, "shardIcon", px(size + 4, size + 4)).LayoutOrder = 2
	return f
end

-- Gauntlets --------------------------------------------------------------------------------------------------

local function loadoutNow(): { string }
	local out = {}
	for _, e in tbl(S.loadout) :: any do
		table.insert(out, tostring(e))
	end
	return out
end
local HANDS = { "Left hand", "Right hand", "Third hand" }

local function wear(slot: number, element: string)
	local list = loadoutNow()
	local was = table.find(list, element)
	if was and was ~= slot then
		list[was], list[slot] = list[slot], element
	else
		list[slot] = element
	end
	send("loadout", { loadout = list })
	Sfx.play(element)
end

local function drawGauntlets(root: Frame)
	local shards, island = num(S.shards), num(S.island, 1)
	local list = loadoutNow()
	local function tile(i: number, element: string)
		local def = (Config.Gauntlets :: any)[element]
		local g = tbl(tbl(S.gauntlets)[element])
		local on = pick.element == element
		local col, row = (i - 1) % 3, (i - 1) // 3
		local b = Theme.press(
			root,
			if on then "sel" else "card",
			px(178, 274),
			px(col * 192, row * 290),
			nil,
			function()
				pick.element = element
				Sfx.play("page")
				Panels.redraw()
			end
		)
		b.Name = "Gauntlet" .. element
		Theme.image(
			b,
			"disc",
			px(128, 128),
			UDim2.new(0.5, 0, 0, 80),
			Art.element(element):Lerp(Theme.Porcelain, if g.owned then 0.25 else 0.72),
			MID
		)
		Theme.glyph(b, element, 92, UDim2.new(0.5, 0, 0, 80), if g.owned then nil else C(150, 156, 168), MID)
		Theme.text(b, {
			text = element,
			size = 30,
			font = Theme.Display,
			box = UDim2.new(1, 0, 0, 34),
			pos = px(0, 148),
			align = CENTER,
		})
		if g.owned then
			local level = math.max(1, num(g.level, 1))
			for p = 1, 5 do
				pip(b, p <= (level - 1) % 5 + 1, 89 - 47 + (p - 1) * 20, 188)
			end
			local slot = table.find(list, element)
			Theme.text(b, {
				text = if slot then HANDS[slot] else `Mastery {level}`,
				size = Theme.S,
				font = if slot then Theme.Bold else Theme.Body,
				color = if slot then Theme.Pink else Theme.Soft,
				box = UDim2.new(1, 0, 0, 24),
				pos = px(0, 214),
				align = CENTER,
			})
		else
			local far = island < def.island
			local lock = Icons.make(b, "lock-closed", 20, Theme.Soft)
			lock.AnchorPoint = MID
			lock.Position = UDim2.new(0.5, 0, 0, 196)
			if far then
				Theme.text(b, {
					text = Config.Islands[def.island].name,
					size = Theme.S,
					color = Theme.Soft,
					box = UDim2.new(1, -16, 0, 24),
					pos = px(8, 214),
					align = CENTER,
				})
			else
				price(b, def.cost, UDim2.new(0.5, 0, 0, 212), 20, if shards >= def.cost then Theme.Good else Theme.Soft)
			end
		end
	end
	for i, element in Config.GauntletOrder do
		tile(i, element)
	end

	-- The chosen gauntlet, turning on its glazed disc.
	local element = pick.element
	local def = (Config.Gauntlets :: any)[element]
	local g = tbl(tbl(S.gauntlets)[element])
	local att = tbl(tbl(S.attune)[element])
	local x, w = 596, W - 596
	local d = card(root, "card", x, 0, w, H, 0.8)
	Theme.image(d, "glow", px(420, 420), px(150, 142), Art.element(element), MID)
	Theme.image(d, "disc", px(212, 212), px(150, 142), Art.element(element):Lerp(Theme.Porcelain, 0.45), MID)
	Trinkets.gauntlet(Theme.frame(d, px(250, 250), px(150, 138), MID), element, { spin = 26, zoom = 1.24 })
	Theme.text(d, { text = def.name, size = 40, font = Theme.Display, box = px(256, 44), pos = px(286, 30) })
	Theme.text(d, {
		text = def.blurb,
		size = 20,
		color = Theme.Soft,
		box = px(244, 76),
		pos = px(286, 78),
		wrap = true,
		valign = TOP,
	})
	local stats = {
		{ "Damage", num(def.damage) / 24 },
		{ "Reach", num(def.range) / 60 },
		{ "Speed", 0.55 / math.max(0.3, num(def.cooldown, 1)) },
	}
	for i, st in stats do
		local y = 128 + i * 34
		Theme.text(
			d,
			{ text = st[1] :: string, size = Theme.S, color = Theme.Soft, box = px(80, 26), pos = px(286, y) }
		)
		local set = Theme.bar(d, px(150, 24), px(374, y + 1), Art.element(element))
		set(st[2] :: number, true)
	end

	if not g.owned then
		local far = island < def.island
		Theme.text(d, {
			text = if far
				then `Waiting on {Config.Islands[def.island].name}`
				else "A new element opens six more reactions.",
			size = 22,
			box = UDim2.new(1, -64, 0, 30),
			pos = px(32, 330),
			align = CENTER,
		})
		Theme.button(d, {
			label = if far then "Sail further to unlock" else `Buy for {def.cost}`,
			name = "BuyGauntlet",
			style = "gold",
			size = px(340, 72),
			pos = UDim2.new(0.5, 0, 0, 390),
			anchor = Vector2.new(0.5, 0),
			text = 24,
			off = far or shards < def.cost,
			shards = not far,
		}, function()
			Sfx.play("forge")
			send("buy", { element = element })
		end)
		return
	end

	Theme.text(d, { text = "Wear it on", size = Theme.S, color = Theme.Soft, box = px(200, 24), pos = px(32, 286) })
	local slots = math.max(2, num(S.slots, 2))
	local bw = (w - 64 - (slots - 1) * 12) / slots
	for s = 1, slots do
		local here = list[s] == element
		Theme.button(d, {
			label = HANDS[s],
			name = `Wear{s}`,
			style = if here then "gold" else "cobalt",
			icon = if here then "check-large" else nil,
			size = px(bw, 64),
			pos = px(32 + (s - 1) * (bw + 12), 314),
			text = 22,
		}, function()
			wear(s, element)
		end)
	end

	local xp, need = num(g.xp), math.max(1, num(att.xpNeed, 240))
	local cost = num(att.cost, 120)
	local level = math.max(1, num(g.level, 1))
	Theme.text(d, {
		text = `Mastery {level}`,
		size = 26,
		font = Theme.Display,
		box = px(240, 32),
		pos = px(32, 398),
	})
	Theme.text(d, {
		text = `{math.min(xp, need)} / {need}`,
		size = Theme.S,
		color = Theme.Soft,
		box = px(200, 32),
		pos = UDim2.new(1, -232, 0, 398),
		align = RIGHT,
	})
	local setXp = Theme.bar(d, UDim2.new(1, -64, 0, 30), px(32, 432), Theme.Gold)
	setXp(xp / need, true)
	if xp >= need then
		Theme.button(d, {
			label = `Fire the next glaze for {cost}`,
			name = "Attune",
			style = "pink",
			size = UDim2.new(1, -64, 0, 64),
			pos = px(32, 476),
			text = 22,
			off = shards < cost,
			shards = true,
		}, function()
			Sfx.play("forge")
			send("attune", { element = element })
		end)
	else
		local perk = if level < 3
			then "At 3 its area grows by 15%."
			elseif level < 5 then "At 5 it earns a signature trail."
			else "At 10 it glows with a mastery aura."
		Theme.text(d, {
			text = `Cast it to learn it. {perk}`,
			size = 20,
			color = Theme.Soft,
			box = UDim2.new(1, -64, 0, 30),
			pos = px(32, 486),
		})
	end
end

-- Codex ------------------------------------------------------------------------------------------------------

type Entry = {
	id: string,
	name: string,
	family: string,
	incoming: string,
	on: string,
	kind: string,
	power: number,
	radius: number,
	armorBreak: number,
	color: { number },
	tier: number,
}
local byPair: { [string]: Entry } = {}
local byId: { [string]: Entry } = {}
local groundRows = { "Frozen", "Wet", "Water", "Oil", "Grass", "Ice", "Burning" }
local pairTotal, groundTotal = 0, 0
for _, r in Data.Reactions :: any do
	local e: Entry = r
	byId[e.id] = e
	byPair[`{e.incoming}+{e.on}`] = e
	if e.family == "pair" then
		byPair[`{e.on}+{e.incoming}`] = e
		pairTotal += 1
	elseif table.find(groundRows, e.on) then
		groundTotal += 1
	end
end

local function painted(e: Entry): boolean
	return tbl(S.codex)[e.id] == true
end

local function codexTile(root: Instance, e: Entry, x: number, y: number, size: number)
	local on, known = pick.tile == e.id, painted(e)
	local color = rgb(e.color)
	local b = Theme.press(
		root,
		if on then "sel" elseif known then "card" else "well",
		px(size, size),
		px(x, y),
		nil,
		function()
			pick.tile = e.id
			Sfx.play(if known then "discover" else "page")
			Panels.redraw()
		end
	)
	Theme.skin(b, if on then "sel" elseif known then "card" else "well", 0.5)
	b.Name = "Tile_" .. e.id
	if known then
		Theme.image(
			b,
			"disc",
			UDim2.fromScale(0.78, 0.78),
			UDim2.fromScale(0.5, 0.48),
			color:Lerp(Theme.Porcelain, 0.35),
			MID
		)
		Theme.glyph(b, e.kind, size * 0.56, UDim2.fromScale(0.5, 0.48), color:Lerp(Theme.Ink, 0.62), MID)
	else
		Theme.image(b, "disc", px(14, 14), UDim2.fromScale(0.5, 0.48), C(196, 186, 168), MID)
	end
end

local function drawCodex(root: Frame)
	local found, foundGround = 0, 0
	for _, e in byId do
		if painted(e) then
			if e.family == "pair" then
				found += 1
			elseif table.find(groundRows, e.on) then
				foundGround += 1
			end
		end
	end
	local order: { string } = Config.GauntletOrder
	local isPairs = pick.codex == "pairs"
	if isPairs then
		-- A staircase of tiles: row element meets column element.
		local size, gap = 78, 6
		for r, a in order do
			Theme.glyph(root, a, 46, px(30, (r - 1) * (size + gap) + size / 2), nil, MID)
			for c = 1, r do
				local e = byPair[`{a}+{order[c]}`]
				if e then
					codexTile(root, e, 62 + (c - 1) * (size + gap), (r - 1) * (size + gap), size)
				end
			end
		end
		for c, a in order do
			Theme.glyph(root, a, 46, px(62 + (c - 1) * (size + gap) + size / 2, 6 * (size + gap) + 26), nil, MID)
		end
		Theme.text(root, {
			text = `{found}`,
			size = 76,
			font = Theme.Display,
			color = Theme.Cobalt,
			box = px(200, 76),
			pos = px(366, 6),
			align = RIGHT,
		})
		Theme.text(root, {
			text = `of {pairTotal} painted`,
			size = 22,
			color = Theme.Soft,
			box = px(200, 28),
			pos = px(366, 78),
			align = RIGHT,
		})
	else
		local size, gap = 64, 6
		for r, on in groundRows do
			Theme.text(root, {
				text = on,
				size = Theme.S,
				font = Theme.Bold,
				color = Theme.elementInk(on),
				box = px(96, size),
				pos = px(0, (r - 1) * (size + gap)),
			})
			for c, a in order do
				local e = byPair[`{a}+{on}`]
				if e then
					codexTile(root, e, 104 + (c - 1) * (size + gap), (r - 1) * (size + gap), size)
				end
			end
		end
		for c, a in order do
			Theme.glyph(root, a, 44, px(104 + (c - 1) * (size + gap) + size / 2, 7 * (size + gap) + 28), nil, MID)
		end
		Theme.text(root, {
			text = `{foundGround} of {groundTotal}`,
			size = 22,
			color = Theme.Soft,
			box = px(100, 28),
			pos = px(0, 7 * (size + gap) + 14),
		})
	end

	-- Two bookmarks and the open entry.
	local x, w = 610, W - 610
	for i, m in { { "pairs", "Two elements" }, { "ground", "Element on ground" } } do
		Theme.button(root, {
			label = m[2],
			name = "Codex_" .. m[1],
			style = if pick.codex == m[1] then "cobalt" else "card",
			size = px(w / 2 - 6, 58),
			pos = px(x + (i - 1) * (w / 2 + 6), 0),
			text = 20,
		}, function()
			if pick.codex ~= m[1] then
				pick.codex = m[1]
				pick.tile = if m[1] == "pairs" then "melt" else "thawblast"
				Sfx.play("page")
				Panels.redraw()
			end
		end)
	end
	local e = byId[pick.tile]
	if not e then
		return
	end
	local known = painted(e)
	local color = rgb(e.color)
	local d = card(root, "card", x, 72, w, H - 72, 0.8)
	if known then
		Theme.image(d, "glow", px(400, 400), UDim2.new(0.5, 0, 0, 128), color, MID)
	end
	Theme.image(
		d,
		"disc",
		px(180, 180),
		UDim2.new(0.5, 0, 0, 128),
		if known then color:Lerp(Theme.Porcelain, 0.3) else C(222, 214, 198),
		MID
	)
	if known then
		Theme.glyph(d, e.kind, 128, UDim2.new(0.5, 0, 0, 126), color:Lerp(Theme.Ink, 0.62), MID)
	else
		local q = Icons.make(d, "circle-question", 80, C(170, 160, 142))
		q.AnchorPoint = MID
		q.Position = UDim2.new(0.5, 0, 0, 128)
	end
	for i, name in { e.incoming, e.on } do
		local gx = if i == 1 then 76 else w - 76
		Theme.image(d, "disc", px(82, 82), px(gx, 128), Art.element(name):Lerp(Theme.Porcelain, 0.5), MID)
		Theme.glyph(d, name, 58, px(gx, 128), nil, MID)
		Theme.text(d, {
			text = name,
			size = Theme.S,
			font = Theme.Bold,
			color = Theme.elementInk(name),
			box = px(120, 24),
			pos = px(gx, 184),
			anchor = MID,
			align = CENTER,
		})
	end
	Theme.text(d, {
		text = if known then e.name else "Not painted yet",
		size = 46,
		font = Theme.Display,
		box = UDim2.new(1, 0, 0, 50),
		pos = px(0, 232),
		align = CENTER,
	})
	Theme.text(d, {
		text = if known
			then KIND[e.kind] or ""
			elseif e.incoming == e.on then `Hit someone with {e.incoming}, then {e.incoming} again.`
			elseif e.family == "pair" then `Hit someone with {e.on}, then with {e.incoming}.`
			else `Cast {e.incoming} at {TOUCH[e.on] or e.on}.`,
		size = 22,
		color = Theme.Soft,
		box = UDim2.new(1, -90, 0, 60),
		pos = px(45, 288),
		align = CENTER,
		wrap = true,
	})
	if known then
		local cells = {
			{ "Power", string.format("%.1fx", e.power) },
			{ "Area", if e.radius > 0 then `{e.radius} studs` else "One target" },
			{ "Armour", if e.armorBreak > 0 then `Breaks {e.armorBreak}` else "None" },
		}
		for i, c in cells do
			local cell = card(d, "well", 30 + (i - 1) * ((w - 60) / 3), 368, (w - 60) / 3 - 8, 96, 0.6)
			Theme.text(cell, {
				text = c[1],
				size = Theme.S,
				color = Theme.Soft,
				box = UDim2.new(1, 0, 0, 24),
				pos = px(0, 14),
				align = CENTER,
			})
			Theme.text(cell, {
				text = c[2],
				size = 26,
				font = Theme.Bold,
				box = UDim2.new(1, 0, 0, 34),
				pos = px(0, 42),
				align = CENTER,
			})
		end
	else
		local cell = card(d, "well", 90, 372, w - 180, 88, 0.6)
		Theme.text(cell, {
			text = "First time pays",
			size = 22,
			box = UDim2.new(0.6, 0, 1, -8),
			pos = px(28, 2),
		})
		price(cell, Config.Rewards.CodexShards, UDim2.new(0.8, 0, 0, 22), 34, Theme.GoldInk, "+")
	end
end

-- Voyages ----------------------------------------------------------------------------------------------------

local ISLE_GLYPH = { "Fire", "Frost", "Storm", "Toxic", "Wind", "Stone", "Blast" }

local function go(kind: string, args: any?)
	Sfx.play("voyage")
	send(kind, args)
	Panels.close()
end

local function poster(root: Instance, i: number, title: string, line: string, tint: Color3): ImageLabel
	local w = (W - 48) / 4
	local p = card(root, "card", (i - 1) * (w + 16), 224, w, H - 224, 0.8)
	p.Name = "Poster" .. title
	local art = Theme.frame(p, UDim2.new(1, -36, 0, 112), px(18, 18))
	art.Name = "Art"
	Theme.image(art, "glow", px(260, 200), UDim2.fromScale(0.5, 0.5), tint, MID).ScaleType = Enum.ScaleType.Stretch
	Theme.text(p, {
		text = title,
		size = 32,
		font = Theme.Display,
		box = UDim2.new(1, 0, 0, 36),
		pos = px(0, 132),
		align = CENTER,
	})
	Theme.text(p, {
		text = line,
		size = Theme.S,
		color = Theme.Soft,
		box = UDim2.new(1, -40, 0, 46),
		pos = px(20, 170),
		align = CENTER,
		valign = TOP,
		wrap = true,
	})
	return p
end

local function drawIsles(root: Frame)
	local island, renown = num(S.island, 1), num(S.renown)
	-- The route: seven medallions on one line of gold.
	local n = #Config.Islands
	local step = (W - 130) / (n - 1)
	local function at(i: number): (number, number)
		return 65 + (i - 1) * step, 56 + math.sin(i * 1.9) * 14
	end
	for i = 1, n - 1 do
		local x0, y0 = at(i)
		local x1, y1 = at(i + 1)
		local k = if island > i then 1 elseif island == i then math.clamp(num(S.progress), 0, 1) else 0
		for j = 1, 6 do
			local t = (j + 0.5) / 7.5
			Theme.image(
				root,
				"disc",
				px(if t <= k then 14 else 10, if t <= k then 14 else 10),
				px(x0 + (x1 - x0) * (0.12 + t * 0.76), y0 + (y1 - y0) * t),
				if t <= k then Theme.Gold else C(196, 188, 172),
				MID
			)
		end
	end
	for i, isl in Config.Islands do
		local x, y = at(i)
		local here, open_ = island == i, island >= i
		local r = if here then 100 else 78
		if here then
			Theme.image(root, "glow", px(210, 210), px(x, y), Theme.Gold, MID)
		end
		Theme.image(root, "disc", px(r + 10, r + 10), px(x, y), if open_ then Theme.Gold else C(196, 188, 172), MID)
		Theme.image(
			root,
			"disc",
			px(r, r),
			px(x, y),
			if open_ then Art.element(ISLE_GLYPH[i]):Lerp(Theme.Porcelain, 0.35) else Theme.Porcelain,
			MID
		)
		if open_ then
			Theme.glyph(root, ISLE_GLYPH[i], r * 0.66, px(x, y), nil, MID)
		else
			local l = Icons.make(root, "lock-closed", 28, C(150, 150, 156))
			l.AnchorPoint = MID
			l.Position = px(x, y)
		end
		Theme.text(root, {
			text = isl.name,
			size = Theme.S,
			font = if here then Theme.Bold else Theme.Body,
			color = if open_ then Theme.Ink else Theme.Soft,
			box = px(step - 6, 24),
			pos = px(x, 124),
			anchor = MID,
			align = CENTER,
		})
	end
	local nextDef = Config.Islands[math.min(n, island + 1)]
	local strip = Theme.frame(root, px(W, 60), px(0, 150))
	local set = Theme.bar(strip, px(300, 32), px(10, 14), Theme.Pink)
	set(num(S.progress), true)
	Theme.text(strip, {
		text = if island >= n
			then `Every isle is open. {Theme.commas(renown)} renown earned.`
			else `{Theme.commas(math.max(0, num(S.nextThreshold) - renown))} renown to {nextDef.name}`,
		size = 20,
		box = px(W - 610, 32),
		pos = px(328, 14),
	})
	local spark = S.spark
	local top = if type(spark) == "table" and num(spark.runs) > 0 then num(spark.top) else 0
	if top == 0 then
		Theme.text(strip, {
			text = "One throw. Break the urns.",
			size = 20,
			box = px(300, 32),
			pos = px(W - 284, 14),
			anchor = Vector2.new(1, 0),
			align = Enum.TextXAlignment.Right,
		})
	end
	Theme.button(strip, {
		label = if top > 0 then `One Spark: best {top}` else "One Spark",
		name = "GoSpark",
		style = if top > 0 then "card" else "gold",
		size = px(262, 58),
		pos = px(W, 30),
		anchor = Vector2.new(1, 0.5),
		text = 20,
	}, function()
		go("to_spark")
	end)

	local bw = (W - 48) / 4 - 36
	-- 1. Battlegrounds
	local p1 = poster(root, 1, "Battlegrounds", "Six mages, one plaza. Bank shards before you fall.", Art.Pink)
	local art1 = p1:FindFirstChild("Art") :: Frame
	for i, k in { "Fire", "Blast", "Frost" } do
		Theme.glyph(
			art1,
			k,
			if i == 2 then 96 else 62,
			UDim2.new(0.5, (i - 2) * 70, 0.5, if i == 2 then 0 else 12),
			nil,
			MID
		)
	end
	Theme.button(p1, {
		label = "Fight now",
		name = "GoBattle",
		style = "pink",
		size = px(bw, 62),
		pos = px(18, 254),
		text = 22,
	}, function()
		go("to_battle")
	end)

	-- 2. Duels
	local rating, played = math.floor(num(S.rating, 1000)), num(S.rankedPlayed)
	local p2 = poster(
		root,
		2,
		"Duels",
		if played < Config.Ranked.RookieMatches
			then `Rookie bracket, {Config.Ranked.RookieMatches - played} to go. First to {Config.Ranked.ScoreToWin}.`
			else `Rating {rating}, {num(S.rankedWins)} wins. First to {Config.Ranked.ScoreToWin}.`,
		Art.Cobalt
	)
	local art2 = p2:FindFirstChild("Art") :: Frame
	Trinkets.gauntlet(
		Theme.frame(art2, px(120, 120), UDim2.new(0.5, -52, 0.5, 0), MID),
		"Storm",
		{ yaw = 60, zoom = 1.3 }
	)
	Trinkets.gauntlet(
		Theme.frame(art2, px(120, 120), UDim2.new(0.5, 52, 0.5, 0), MID),
		"Frost",
		{ yaw = -50, zoom = 1.3 }
	)
	for i, size in Config.Ranked.Sizes do
		local ok = island >= Config.Ranked.SizeIsland[i]
		Theme.button(p2, {
			label = if ok then `{size} v {size}` else "",
			name = `Duel{size}`,
			style = "cobalt",
			icon = if ok then nil else "lock-closed",
			size = px((bw - 12) / 3, 62),
			pos = px(18 + (i - 1) * ((bw - 12) / 3 + 6), 254),
			text = 20,
			off = not ok,
		}, function()
			go("queue_ranked", { size = i })
		end)
	end

	-- 3. Raids, one boss at a time
	local boss = Config.Raid.Bosses[pick.boss]
	local ok3 = island >= boss.island
	local p3 = poster(
		root,
		3,
		boss.name,
		if ok3
			then "Four mages. Only reactions crack its armour."
			else `Waits beyond {Config.Islands[boss.island].name}.`,
		rgb(boss.color)
	)
	Trinkets.boss(
		Theme.frame(p3:FindFirstChild("Art") :: Frame, px(150, 130), UDim2.fromScale(0.5, 0.5), MID),
		rgb(boss.color),
		not ok3
	)
	for i, dir in { -1, 1 } do
		local a = Theme.press(
			p3,
			"card",
			px(52, 52),
			UDim2.new(if i == 1 then 0 else 1, if i == 1 then 14 else -14, 0, 74),
			Vector2.new(if i == 1 then 0 else 1, 0.5),
			function()
				pick.boss = (pick.boss - 1 + dir) % #Config.Raid.Bosses + 1
				Sfx.play("page")
				Panels.redraw()
			end
		)
		Theme.skin(a, "card", 0.5)
		a.Name = if i == 1 then "BossPrev" else "BossNext"
		local c = Icons.make(a, if i == 1 then "chevron-large-left" else "chevron-large-right", 20, Theme.Ink)
		c.AnchorPoint = MID
		c.Position = UDim2.new(0.5, 0, 0.5, -2)
	end
	Theme.button(p3, {
		label = if ok3 then "Start the raid" else "Not yet",
		name = "GoRaid",
		style = "gold",
		size = px(bw, 62),
		pos = px(18, 254),
		text = 22,
		off = not ok3,
	}, function()
		go("queue_raid", { boss = pick.boss })
	end)

	-- 4. The awakening trial
	local aw = tbl(S.awakening)
	local done, ready = S.awakened == true, aw.open == true
	local p4 = poster(
		root,
		4,
		"The Echo",
		if done
			then "You wear three gauntlets at once."
			elseif ready then "Beat your own echo to earn a third gauntlet."
			else tostring(aw.reason or "Opens on your fourth day."),
		Art.Element.Storm
	)
	local art4 = p4:FindFirstChild("Art") :: Frame
	Trinkets.show(Theme.frame(art4, px(150, 130), UDim2.fromScale(0.5, 0.5), MID), "catalyst_core", {
		tint = if done or ready then nil else C(70, 84, 118),
		spin = if ready then 30 else nil,
	})
	Theme.button(p4, {
		label = if done
			then "Earned"
			elseif not ready then "Not yet"
			elseif aw.paid then "Begin"
			else `Begin for {Config.Awakening.TrialShards}`,
		name = "GoTrial",
		style = "gold",
		size = px(bw, 62),
		pos = px(18, 254),
		text = 22,
		off = done or not ready or (not aw.paid and num(S.shards) < Config.Awakening.TrialShards),
		shards = ready and not aw.paid and not done,
	}, function()
		go("trial")
	end)
end

-- Market -----------------------------------------------------------------------------------------------------

local KIND_LINE: { [string]: string } = {
	relic = "Break the seal for one random relic.",
	mutation = "One roll for a rare gauntlet mutation.",
	rush = "Takes four hours off the kiln.",
	xp = "150 mastery for your gauntlets.",
	trail = "A new colour behind your spells.",
	skin = "A new glaze for your gauntlets.",
}

local function goods(parent: GuiObject, o: State)
	if o.kind == "trail" then
		Trinkets.show(parent, "ribbon", {
			color = Trinkets.trailColor(tostring(o.value or string.gsub(tostring(o.name), " .*", ""))),
			yaw = 0,
			pitch = 0,
		})
	elseif o.kind == "skin" then
		Trinkets.gauntlet(parent, "Storm", { color = C(96, 86, 116) })
	else
		Trinkets.show(parent, tostring(o.kind))
	end
end

local function drawHaven(root: Frame)
	local shards = num(S.shards)
	local m = tbl(S.merchant)
	local sw = 684
	Theme.text(
		root,
		{ text = "Today on the stall", size = 30, font = Theme.Display, box = px(320, 38), pos = px(4, 0) }
	)
	local timer = Theme.text(root, {
		size = 20,
		color = Theme.Soft,
		box = px(320, 38),
		pos = px(sw - 320, 0),
		align = RIGHT,
	})
	every(function()
		timer.Text = `New goods in {Theme.clock(num(m.endsIn) - since())}`
	end)
	local offers = tbl(m.offers) :: any
	local cw, ch = (sw - 16) / 2, (H - 48 - 16) / 2
	for i = 1, 4 do
		local o = offers[i]
		if o then
			local col, row = (i - 1) % 2, (i - 1) // 2
			local bought = o.bought == true
			local c = card(root, if bought then "well" else "card", col * (cw + 16), 48 + row * (ch + 16), cw, ch, 0.7)
			c.Name = `Offer{i}`
			local art = Theme.frame(c, px(136, 140), px(10, 16))
			Theme.image(art, "disc", px(116, 116), UDim2.fromScale(0.5, 0.5), C(214, 228, 236), MID)
			goods(art, o)
			Theme.text(c, {
				text = string.gsub(string.gsub(tostring(o.name), " %(.*%)", ""), " trail color", " trail"),
				size = 25,
				font = Theme.Display,
				box = px(cw - 166, 56),
				pos = px(152, 20),
				wrap = true,
				valign = TOP,
			})
			Theme.text(c, {
				text = KIND_LINE[tostring(o.kind)] or "",
				size = Theme.S,
				color = Theme.Soft,
				box = px(cw - 172, 66),
				pos = px(152, 82),
				wrap = true,
				valign = TOP,
			})
			local cost = num(o.price)
			Theme.button(c, {
				label = if bought then "Sold" else Theme.commas(cost),
				name = `Buy{i}`,
				style = "gold",
				icon = if bought then "check-large" else nil,
				size = px(cw - 36, 62),
				pos = px(18, ch - 80),
				text = 24,
				off = bought or shards < cost,
				shards = not bought,
			}, function()
				send("merchant", { id = o.id })
			end)
		end
	end

	-- The kiln: a relic bakes overnight.
	local x, w = sw + 20, W - sw - 20
	local forge = tbl(S.forge) :: any
	local slots = num(S.forgeSlots, 1)
	local locked = num(S.island, 1) < Config.Forge.MinIsland
	local kiln = card(root, "card", x, 0, w, 330, 0.8)
	Theme.text(kiln, { text = "Relic kiln", size = 32, font = Theme.Display, box = px(240, 38), pos = px(28, 20) })
	Theme.text(kiln, {
		text = `{#forge} of {slots} baking`,
		size = Theme.S,
		color = Theme.Soft,
		box = px(150, 38),
		pos = px(w - 178, 20),
		align = RIGHT,
	})
	local first = forge[1]
	local art = Theme.frame(kiln, px(150, 150), px(20, 68))
	Theme.image(art, "glow", px(230, 230), UDim2.fromScale(0.5, 0.5), Art.Element.Fire, MID).Visible = first ~= nil
	Trinkets.show(art, "relic", { tint = if locked or not first then C(120, 128, 148) else nil })
	local big = Theme.text(kiln, { size = 38, font = Theme.Bold, box = px(w - 200, 46), pos = px(178, 88) })
	local line = Theme.text(kiln, {
		size = 20,
		color = Theme.Soft,
		box = px(w - 204, 60),
		pos = px(178, 136),
		wrap = true,
		valign = TOP,
	})
	local left0 = if first then num(first) - num(S.serverNow) else 0
	local isReady = first ~= nil and left0 <= 0
	if locked then
		big.Text = "Cold"
		line.Text = `Lit once you reach {Config.Islands[Config.Forge.MinIsland].name}.`
	elseif first then
		every(function()
			local left = left0 - since()
			big.Text = if left <= 0 then "Ready" else Theme.clock(left)
			big.TextColor3 = if left <= 0 then Theme.Good else Theme.Ink
		end)
		line.Text = if isReady then "Your relic has cooled." else "It keeps baking while you are away."
	else
		big.Text = "Empty"
		line.Text = "Load it before you leave. Eight hours to a relic."
	end
	Theme.button(kiln, {
		label = if isReady then "Take it out" else `Bake for {Config.Forge.Cost}`,
		name = if isReady then "ForgeCollect" else "ForgeStart",
		style = if isReady then "pink" else "gold",
		size = px(w - 56, 64),
		pos = px(28, 242),
		text = 22,
		off = locked or (not isReady and (#forge >= slots or shards < Config.Forge.Cost)),
		shards = not isReady,
	}, function()
		send(if isReady then "forge_collect" else "forge_start")
	end)

	local wk = tbl(S.weekly)
	local cache = card(root, "card", x, 346, w, H - 346, 0.8)
	local el = tostring(wk.element or "Fire")
	Theme.image(cache, "disc", px(96, 96), px(76, 76), Art.element(el):Lerp(Theme.Porcelain, 0.35), MID)
	Theme.glyph(cache, el, 70, px(76, 76), nil, MID)
	Theme.text(cache, {
		text = tostring(wk.season or "Season"),
		size = 28,
		font = Theme.Display,
		box = px(w - 160, 34),
		pos = px(140, 24),
	})
	local reset = Theme.text(cache, {
		size = Theme.S,
		color = Theme.Soft,
		box = px(w - 164, 56),
		pos = px(140, 60),
		wrap = true,
		valign = TOP,
	})
	every(function()
		reset.Text = `{el} learns half again as fast. {Theme.clock(num(wk.endsIn) - since())} left.`
	end)
	local claimed = wk.claimed == true
	Theme.button(cache, {
		label = if claimed then "Next week" else `Weekly cache +{Config.Weekly.ClaimShards}`,
		name = "WeeklyClaim",
		style = "pink",
		icon = if claimed then "check-large" else "gift-box",
		size = px(w - 56, 62),
		pos = px(28, H - 346 - 84),
		text = 21,
		off = claimed,
		shards = not claimed,
	}, function()
		send("weekly_claim")
	end)
end

-- Relics -----------------------------------------------------------------------------------------------------

local RARITY: { [string]: Color3 } = {
	Common = C(92, 122, 140),
	Rare = Theme.Cobalt,
	Epic = C(142, 68, 190),
	Mythic = Theme.GoldInk,
}

local function drawExchange(root: Frame)
	local shards = num(S.shards)
	local owned = tbl(S.relics)
	local incoming = S.trade
	local cw, gap = 174, 14
	local tileH = (H - gap) / 2
	for i, def in Config.Relics do
		local col, row = (i - 1) % 4, (i - 1) // 4
		local n = num(owned[def.id])
		local on = pick.relic == def.id
		local b = Theme.press(
			root,
			if on then "sel" elseif n > 0 then "card" else "well",
			px(cw, tileH),
			px(col * (cw + gap), row * (tileH + gap)),
			nil,
			function()
				pick.relic = def.id
				Sfx.play("page")
				Panels.redraw()
			end
		)
		b.Name = "Relic_" .. def.id
		Trinkets.show(Theme.frame(b, px(150, 164), UDim2.new(0.5, 0, 0, 98), MID), def.id, {
			tint = if n > 0 then nil else C(112, 122, 146),
		})
		Theme.text(b, {
			text = def.name,
			size = 24,
			font = Theme.Display,
			box = UDim2.new(1, 0, 0, 28),
			pos = px(0, 188),
			align = CENTER,
		})
		Theme.text(b, {
			text = def.rarity,
			size = Theme.S,
			font = Theme.Bold,
			color = RARITY[def.rarity],
			box = UDim2.new(1, 0, 0, 24),
			pos = px(0, 218),
			align = CENTER,
		})
		if n > 0 then
			local badge = Theme.image(b, "disc", px(46, 46), UDim2.new(1, -30, 0, 32), Theme.Pink, MID)
			Theme.text(badge, {
				text = tostring(n),
				size = 24,
				font = Theme.Bold,
				color = Theme.Porcelain,
				box = UDim2.fromScale(1, 1),
				align = CENTER,
			})
		end
	end

	local def = Config.Relics[1]
	for _, r in Config.Relics do
		if r.id == pick.relic then
			def = r
		end
	end
	local n = num(owned[def.id])
	local x = 4 * (cw + gap)
	local w = W - x
	local d = card(root, "card", x, 0, w, H, 0.8)
	if type(incoming) == "table" then
		-- Someone is waiting for an answer: that comes first.
		Theme.text(d, {
			text = `{tostring(incoming.from or "A mage")} offers`,
			size = 34,
			font = Theme.Display,
			box = UDim2.new(1, -40, 0, 40),
			pos = px(20, 30),
			align = CENTER,
		})
		for side, offer in { tbl(incoming.give), tbl(incoming.want) } do
			local bx = card(d, "well", 28, 90 + (side - 1) * 170, w - 56, 154, 0.6)
			Theme.text(bx, {
				text = if side == 1 then "You get" else "You give",
				size = 20,
				color = Theme.Soft,
				box = px(140, 28),
				pos = px(20, 14),
			})
			local at = 26
			for id, count in tbl(offer.relics) do
				Trinkets.show(Theme.frame(bx, px(96, 96), px(at, 44)), tostring(id))
				Theme.text(bx, {
					text = `x{count}`,
					size = 22,
					font = Theme.Bold,
					box = px(40, 26),
					pos = px(at + 84, 108),
				})
				at += 130
			end
			if num(offer.shards) > 0 then
				price(bx, num(offer.shards), px(at + 60, 72), 34)
			end
		end
		Theme.button(d, {
			label = "Accept",
			name = "TradeAccept",
			style = "gold",
			size = px((w - 68) / 2, 66),
			pos = px(28, H - 94),
			text = 22,
		}, function()
			send("trade_accept")
		end)
		Theme.button(d, {
			label = "Decline",
			name = "TradeDecline",
			style = "card",
			size = px((w - 68) / 2, 66),
			pos = px(40 + (w - 68) / 2, H - 94),
			text = 22,
		}, function()
			send("trade_decline")
		end)
		return
	end
	Theme.image(d, "glow", px(420, 420), UDim2.new(0.5, 0, 0, 136), RARITY[def.rarity], MID)
	Theme.image(d, "disc", px(210, 210), UDim2.new(0.5, 0, 0, 136), C(222, 234, 240), MID)
	Trinkets.show(Theme.frame(d, px(230, 230), UDim2.new(0.5, 0, 0, 132), MID), def.id, {
		spin = 24,
		tint = if n > 0 then nil else C(112, 122, 146),
	})
	Theme.text(d, {
		text = def.name,
		size = 40,
		font = Theme.Display,
		box = UDim2.new(1, 0, 0, 44),
		pos = px(0, 252),
		align = CENTER,
	})
	Theme.text(d, {
		text = if n > 0 then `{def.rarity}, you own {n}` else `{def.rarity}, not found yet`,
		size = 20,
		color = RARITY[def.rarity],
		font = Theme.Bold,
		box = UDim2.new(1, 0, 0, 28),
		pos = px(0, 296),
		align = CENTER,
	})
	local ask = math.ceil(def.value * 0.9)
	Theme.button(d, {
		label = `Buy one for {ask}`,
		name = "RelicBuy",
		style = "gold",
		size = px(w - 56, 62),
		pos = px(28, 342),
		text = 22,
		off = shards < ask,
		shards = true,
	}, function()
		send("exchange", { give = { shards = ask, relics = {} }, want = def.id })
	end)
	Theme.button(d, {
		label = `Sell one for {math.floor(def.value * 0.6)}`,
		name = "RelicSell",
		style = "cobalt",
		size = px(w - 56, 62),
		pos = px(28, 412),
		text = 22,
		off = n < 1,
		shards = true,
	}, function()
		send("sell", { id = def.id })
	end)
	local partner: Player? = nil
	for _, p in Players:GetPlayers() do
		if p ~= LocalPlayer then
			partner = p
			break
		end
	end
	local who = partner
	local deal = math.floor(def.value * 0.8)
	Theme.button(d, {
		label = if who then `Offer to {string.sub(who.DisplayName, 1, 12)} for {deal}` else "Trade when a friend joins",
		name = "RelicOffer",
		style = "card",
		icon = "two-people",
		size = px(w - 56, 62),
		pos = px(28, 482),
		text = 20,
		off = not who or n < 1,
		shards = who ~= nil,
	}, function()
		if who then
			send("trade_offer", {
				to = who.UserId,
				give = { shards = 0, relics = { [def.id] = 1 } },
				want = { shards = deal, relics = {} },
			})
		end
	end)
end

-- Wardrobe ---------------------------------------------------------------------------------------------------

local SKIN_COLOR: { [string]: Color3 } = {
	Default = Color3.new(1, 1, 1),
	Aurora = C(120, 240, 208),
	Obsidian = C(92, 82, 114),
}

local function drawWardrobe(root: Frame)
	local products: { [string]: any } = {}
	for _, p in Config.Shop.Products do
		products[p.value] = p
	end
	local function shelf(
		title: string,
		slot: string,
		names: { string },
		owned: State,
		worn: string,
		x: number,
		y: number,
		w: number,
		h: number
	)
		local tw = (w - (#names - 1) * 14) / #names
		for i, name in names do
			local has = owned[name] == true
			local on = worn == name
			local product = products[name]
			local b = Theme.press(
				root,
				if on then "sel" elseif has then "card" else "well",
				px(tw, h),
				px(x + (i - 1) * (tw + 14), y),
				nil,
				function()
					if has then
						Sfx.play("forge")
						send("equip", { slot = slot, value = name })
					elseif product then
						send("shop", { id = product.id })
					else
						Sfx.play("dull")
					end
				end
			)
			b.Name = `{slot}_{name}`
			local artH = h - 78
			local art = Theme.frame(b, px(math.min(tw - 16, artH), artH), UDim2.new(0.5, 0, 0, artH / 2 + 8), MID)
			if slot == "skin" then
				Theme.image(art, "disc", UDim2.fromScale(0.84, 0.84), UDim2.fromScale(0.5, 0.5), C(206, 224, 234), MID)
				Trinkets.gauntlet(art, "Fire", { color = SKIN_COLOR[name], spin = if on then 22 else nil })
			else
				Trinkets.show(art, "ribbon", { color = Trinkets.trailColor(name), yaw = 0, pitch = 0 })
			end
			Theme.text(b, {
				text = if name == "Default" then (if slot == "skin" then "Porcelain" else "Plain") else name,
				size = 25,
				font = Theme.Display,
				box = UDim2.new(1, 0, 0, 28),
				pos = UDim2.new(0, 0, 1, -72),
				align = CENTER,
			})
			Theme.text(b, {
				text = if on
					then "Wearing"
					elseif has then "Wear"
					elseif product then `{product.robux} Robux`
					else "Merchant only",
				size = Theme.S,
				font = Theme.Bold,
				color = if on then Theme.Pink elseif has then Theme.Good else Theme.Soft,
				box = UDim2.new(1, 0, 0, 24),
				pos = UDim2.new(0, 0, 1, -42),
				align = CENTER,
			})
		end
		Theme.text(root, { text = title, size = 28, font = Theme.Display, box = px(400, 34), pos = px(x + 4, y - 38) })
	end
	local skins, trails = tbl(S.skins), tbl(S.trails)
	shelf(
		"Gauntlet glazes",
		"skin",
		{ "Default", "Aurora", "Obsidian" },
		skins,
		tostring(S.skin or "Default"),
		0,
		38,
		620,
		254
	)
	shelf(
		"Spell trails",
		"trail",
		{ "Default", "Ember", "Aurora", "Void", "Rainbow", "Gilded" },
		trails,
		tostring(S.trail or "Default"),
		0,
		340,
		W,
		H - 340
	)
	Theme.text(root, { text = "Passes", size = 28, font = Theme.Display, box = px(300, 34), pos = px(644, 0) })
	local passes = tbl(S.passes)
	local lines = {
		RaidPass = { "Raid pass", "One extra chest roll after every raid.", "relic" },
		ForgeSlot = { "Second kiln", "Bake two relics overnight.", "rush" },
	}
	for i, key in { "RaidPass", "ForgeSlot" } do
		local product = products[key]
		local has = passes[key] == true
		local c = card(root, "card", 640, 38 + (i - 1) * 130, W - 640, 124, 0.7)
		Trinkets.show(Theme.frame(c, px(96, 96), px(16, 11)), lines[key][3])
		Theme.text(c, { text = lines[key][1], size = 26, font = Theme.Display, box = px(200, 30), pos = px(122, 18) })
		Theme.text(c, {
			text = lines[key][2],
			size = Theme.S,
			color = Theme.Soft,
			box = px(196, 48),
			pos = px(122, 50),
			wrap = true,
			valign = TOP,
		})
		Theme.button(c, {
			label = if has then "Owned" else `{product.robux} Robux`,
			name = "Pass" .. key,
			style = "gold",
			icon = if has then "check-large" else nil,
			size = px(160, 62),
			pos = px(W - 640 - 178, 28),
			text = 20,
			off = has,
		}, function()
			send("shop", { id = product.id })
		end)
	end
end

-- Frame ------------------------------------------------------------------------------------------------------

local DRAW: { [string]: (Frame) -> () } = {
	gauntlets = drawGauntlets,
	codex = drawCodex,
	isles = drawIsles,
	haven = drawHaven,
	exchange = drawExchange,
	wardrobe = drawWardrobe,
}
-- What each page shows: it is redrawn only when one of these changes.
local WATCH: { [string]: { string } } = {
	gauntlets = { "gauntlets", "loadout", "slots", "island", "shards", "attune" },
	codex = { "codex" },
	isles = { "island", "renown", "rating", "rankedPlayed", "rankedWins", "awakening", "awakened", "shards" },
	haven = { "shards", "merchant", "forge", "forgeSlots", "island", "weekly" },
	exchange = { "relics", "shards", "trade" },
	wardrobe = { "skins", "trails", "skin", "trail", "passes" },
}
local function sign(): string
	local keep: State = {}
	for _, k in WATCH[current] do
		local v = S[k]
		if (k == "merchant" or k == "weekly") and type(v) == "table" then
			v = table.clone(v)
			v.endsIn = nil
		end
		keep[k] = v
	end
	local ok, out = pcall(HttpService.JSONEncode, HttpService, keep)
	return current .. (if ok then out else tostring(os.clock()))
end

local function news(id: string): boolean
	if id == "haven" then
		local f = (tbl(S.forge) :: any)[1]
		return tbl(S.weekly).claimed == false or (f ~= nil and num(f) - num(S.serverNow) - since() <= 0)
	elseif id == "exchange" then
		return type(S.trade) == "table"
	elseif id == "gauntlets" then
		for element, def in Config.Gauntlets :: any do
			local g = tbl(tbl(S.gauntlets)[element])
			if g.owned then
				local att = tbl(tbl(S.attune)[element])
				if num(g.xp) >= num(att.xpNeed, 1e9) and num(S.shards) >= num(att.cost, 1e9) then
					return true
				end
			elseif num(S.island, 1) >= def.island and num(S.shards) >= def.cost then
				return true
			end
		end
	end
	return false
end

local function paintTabs()
	for _, t in TABS do
		local e = tabs[t.id]
		local on = t.id == current
		Theme.skin(e.b, if on then "gold" else "cobalt", 0.6)
		local ink = if on then Theme.Ink else Theme.Porcelain
		e.icon.TextColor3 = ink
		e.label.TextColor3 = ink
		e.dot.Visible = news(t.id) and not on
		Motion.spring(e.b, { Position = px(if on then -14 else 0, (e.b:GetAttribute("Y") :: number) or 0) }, 6, 0.6)
	end
end

function Panels.redraw(fresh: boolean?)
	signature = sign()
	table.clear(ticking)
	for _, c in page:GetChildren() do
		if c ~= bodyScale then
			c:Destroy()
		end
	end
	local ok, err = pcall(DRAW[current], page)
	if not ok then
		warn(`[Menu] {current}: {err}`)
	end
	paintTabs()
	if fresh then
		body.CanvasPosition = Vector2.zero
		page.Position = px(34, 0)
		Motion.spring(page, { Position = px(0, 0) }, 5, 0.8)
		local pieces = {}
		for _, c in page:GetChildren() do
			if c:IsA("ImageButton") then
				table.insert(pieces, c)
				Motion.scaleOf(c).Scale = 0.86
			end
		end
		Motion.stagger(pieces, 0.018, function(c: any)
			if c.Parent then
				Motion.spring(Motion.scaleOf(c), { Scale = 1 }, 5, 0.6)
			end
		end)
	end
end

local function setPage(id: string)
	current = id
	for _, t in TABS do
		if t.id == id then
			titleLabel.Text = t.name
			subLabel.Text = t.line
		end
	end
	Panels.redraw(true)
end

local function layout()
	local v = Screen.viewport()
	local phone = Screen.compact()
	local k = if phone then 0.8 else math.min(v.Y / 800, v.X / 1450)
	fit.Scale = k
	local size = if phone then Vector2.new(math.min(1250, (v.X - 128) / k), (v.Y - 8) / k) else SLAB
	holder.Size = px(size.X, size.Y)
	holder.Position = UDim2.new(0.5, if phone then 40 else 38 * k, 0.5, if phone then 0 else 4)
	local top = if phone then 84 else 112
	body.Position = px(50, top)
	body.Size = UDim2.new(1, -86, 1, -top - (if phone then 18 else 40))
	-- On a narrow phone the page itself shrinks to the width that is left.
	bodyScale.Scale = math.min(1, (size.X - 100) / W)
	body.CanvasSize = px(0, (H + 6) * bodyScale.Scale)
	body.ScrollingEnabled = phone
	body.ScrollBarThickness = if phone then 8 else 0
	for i, t in TABS do
		local e = tabs[t.id]
		-- On a phone the first tab starts below Roblox's own round buttons.
		local from = if phone then Screen.topbar().h / k + 4 else 30
		local h = if phone then math.min(92, (size.Y - from - 4) / #TABS - 3) else 100
		e.b.Size = px(112, h)
		e.b:SetAttribute("Y", from + (i - 1) * (h + (if phone then 3 else 9)))
		e.label.Visible = h > 78
		e.icon.Position = UDim2.new(0.5, 0, 0.5, if h > 78 then -14 else -2)
	end
	titleLabel.TextSize = if phone then 38 else 50
	titleLabel.Position = px(56, if phone then 18 else 26)
	subLabel.Visible = not phone
	paintTabs()
end

function Panels.init(r: RemoteEvent)
	remote = r
	gui = Screen.layer("Menu", 30)
	gui.Enabled = false
	local under = Screen.layer("MenuShade", 29, true)
	shade = Instance.new("ImageButton")
	shade.Name = "Shade"
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = C(12, 32, 66)
	shade.BackgroundTransparency = 1
	shade.Size = UDim2.fromScale(1, 1)
	shade.Visible = false
	shade.Modal = true
	shade.Parent = under
	shade.Activated:Connect(function()
		Panels.close()
	end)
	blur = Instance.new("BlurEffect")
	blur.Name = "MenuBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting

	holder = Theme.frame(gui, px(SLAB.X, SLAB.Y), UDim2.fromScale(0.5, 0.5), MID)
	holder.Name = "Atelier"
	fit = Instance.new("UIScale")
	fit.Parent = holder
	local lift = Theme.frame(holder, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), MID)
	lift.Name = "Lift"
	-- Tabs sit behind the slab's edge, like tiles slipped under it.
	local rail = Theme.frame(lift, UDim2.new(0, 112, 1, 0), px(-84, 0))
	for i, t in TABS do
		local b = Theme.press(rail, "cobalt", px(112, 100), px(0, 30 + (i - 1) * 109), nil, function()
			if current ~= t.id then
				Sfx.play("page")
				setPage(t.id)
			end
		end)
		b.Name = "Tab_" .. t.id
		b:SetAttribute("Y", 30 + (i - 1) * 109)
		local inner = Theme.frame(b, UDim2.new(1, -24, 1, 0))
		local icon = Icons.make(inner, t.icon, 34, Theme.Porcelain)
		icon.AnchorPoint = MID
		local label = Theme.text(inner, {
			text = t.name,
			size = 17,
			font = Theme.Bold,
			color = Theme.Porcelain,
			box = UDim2.new(1, 8, 0, 22),
			pos = UDim2.new(0.5, 2, 1, -36),
			anchor = Vector2.new(0.5, 0),
			align = CENTER,
		})
		local dot = Theme.image(b, "disc", px(22, 22), px(8, 8), Theme.Pink)
		tabs[t.id] = { b = b, icon = icon, dot = dot, label = label }
	end
	slab = Theme.plate(lift, "panel", UDim2.fromScale(1, 1), nil, nil, 1)
	slab.Name = "Slab"
	slab.Active = true
	titleLabel = Theme.text(slab, { size = 50, font = Theme.Display, box = px(420, 56), pos = px(56, 26) })
	titleLabel.AutomaticSize = Enum.AutomaticSize.X
	subLabel = Theme.text(slab, { size = 20, color = Theme.Soft, box = px(500, 26), pos = px(58, 76) })
	local bag = Theme.plate(slab, "well", px(206, 62), UDim2.new(1, -122, 0, 28), Vector2.new(1, 0), 0.7)
	bag.Name = "Purse"
	Theme.image(bag, "shardIcon", px(44, 44), px(12, 7))
	purse = Theme.text(bag, {
		size = 34,
		font = Theme.Bold,
		box = UDim2.new(1, -76, 1, -4),
		pos = px(60, 0),
		align = RIGHT,
	})
	local x = Theme.press(slab, "card", px(66, 66), UDim2.new(1, -44, 0, 26), Vector2.new(1, 0), function()
		Panels.close()
	end)
	x.Name = "Close"
	local xi = Icons.make(x, "x-small", 38, Theme.Ink)
	xi.AnchorPoint = MID
	xi.Position = UDim2.new(0.5, 0, 0.5, -2)

	body = Instance.new("ScrollingFrame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ClipsDescendants = false
	body.ScrollBarImageColor3 = Theme.Gold
	body.ScrollingDirection = Enum.ScrollingDirection.Y
	body.Parent = slab
	page = Theme.frame(body, px(W, H))
	page.Name = "Page"
	bodyScale = Instance.new("UIScale")
	bodyScale.Parent = page
	Screen.onLayout(layout)
	-- Clipping is only needed when the page scrolls.
	Screen.onLayout(function()
		body.ClipsDescendants = Screen.compact()
	end)

	local last = 0
	RunService.Heartbeat:Connect(function()
		if open and os.clock() - last > 0.5 then
			last = os.clock()
			for _, fn in ticking do
				fn()
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(io, typed)
		if open and not typed and (io.KeyCode == Enum.KeyCode.ButtonB or io.KeyCode == Enum.KeyCode.X) then
			Panels.close()
		end
	end)
end

local trinketsLoaded = false

-- The empty strip between the page title and the purse.
function Panels.header(): Vector2?
	if not Panels.isOpen() then
		return nil
	end
	local at, size = slab.AbsolutePosition, slab.AbsoluteSize
	return Vector2.new(at.X + size.X * 0.52, math.max(8, at.Y + size.Y * 0.035))
end

function Panels.isOpen(): boolean
	return open
end

function Panels.open(tab: string?, subTab: string?)
	local id = if tab and DRAW[tab] then tab else current
	if subTab then
		sub[id] = subTab
	end
	if open and id == current then
		return
	end
	local fresh = not open
	open = true
	if not trinketsLoaded then
		trinketsLoaded = true
		task.spawn(Trinkets.load)
	end
	if fresh then
		gui.Enabled = true
		shade.Visible = true
		blur.Enabled = true
		Sfx.play("page")
		shownShards = num(S.shards)
		purse.Text = Theme.commas(shownShards)
		Motion.tween(shade, 0.2, { BackgroundTransparency = 0.42 })
		Motion.tween(blur, 0.25, { Size = 16 })
		local lift = slab.Parent :: Frame
		lift.Position = UDim2.new(0.5, 0, 0.5, 60)
		Motion.enter(lift, 0.92, 5, 0.72)
		Motion.spring(lift, { Position = UDim2.fromScale(0.5, 0.5) }, 5, 0.72)
		if Panels.onVisible then
			Panels.onVisible(true)
		end
	end
	setPage(id)
end

function Panels.close()
	if not open then
		return
	end
	open = false
	Sfx.play("shut")
	Motion.tween(shade, 0.14, { BackgroundTransparency = 1 })
	Motion.tween(blur, 0.14, { Size = 0 })
	local lift = slab.Parent :: Frame
	Motion.tween(lift, 0.12, { Position = UDim2.new(0.5, 0, 0.5, 46) })
	Motion.tween(Motion.scaleOf(lift), 0.12, { Scale = 0.94 })
	if Panels.onVisible then
		Panels.onVisible(false)
	end
	task.delay(0.13, function()
		if not open then
			gui.Enabled = false
			shade.Visible = false
			blur.Enabled = false
			for _, c in page:GetChildren() do
				if c ~= bodyScale then
					c:Destroy()
				end
			end
			table.clear(ticking)
			signature = ""
		end
	end)
end

function Panels.toggle(tab: string?)
	if open and (tab == nil or tab == "" or tab == current) then
		Panels.close()
	else
		Panels.open(tab)
	end
end

function Panels.setState(s: any)
	if type(s) ~= "table" then
		return
	end
	S = s
	gotAt = os.clock()
	if not open then
		return
	end
	local n = num(s.shards)
	if n ~= shownShards then
		Motion.count(purse, shownShards, n, 0.5, Theme.commas)
		Motion.pop(purse, 1)
		purse.TextColor3 = if n > shownShards then Theme.Good else Theme.Bad
		Motion.tween(purse, 0.8, { TextColor3 = Theme.Ink })
		shownShards = n
	end
	if sign() ~= signature then
		Panels.redraw()
	end
end

return Panels
