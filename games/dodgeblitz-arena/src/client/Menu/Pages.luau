--!strict
-- The six pages of the locker room. Each builder fills `c.body` and returns the height it used.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Sim = Shared:WaitForChild("Sim", 10) :: Folder
local Economy = require(Sim:WaitForChild("Economy", 10) :: ModuleScript) :: any
local Trade = require(Sim:WaitForChild("Trade", 10) :: ModuleScript) :: any
local Client = script.Parent.Parent
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local MenuArt = require(Client:WaitForChild("MenuArt", 10) :: ModuleScript) :: any
local ClientKit = Client:WaitForChild("Kit", 10) :: Folder
local Stage = require(ClientKit:WaitForChild("Stage", 10) :: ModuleScript) :: any
local Motion = require(ClientKit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local K = require(script.Parent:WaitForChild("Kit", 10) :: ModuleScript) :: any

local V2 = Vector2.new
local UO = UDim2.fromOffset
local WHITE = Color3.new(1, 1, 1)

export type Ctx = {
	body: ScrollingFrame,
	snap: any,
	cards: { [string]: any },
	picked: string,
	now: () -> number,
	tick: (() -> ()) -> (),
	send: (string, any?) -> (),
	pick: (any) -> (),
	go: (string) -> (),
	refresh: () -> (),
}

local Pages = {}

local COL, GAP, CARD_H = 204, 14, 196

-- Page memory that survives rebuilds.
local shelf = "skin"
local draft = { name = "", pattern = "star", c1 = 1, c2 = 3 }
local trade = { sparks = 0, vault = {} :: { any }, with = 0 }

local function at(i: number, y: number): (number, number)
	return (i % 4) * (COL + GAP), y + (i // 4) * (CARD_H + GAP + 6)
end

local function short(name: string): string
	return (name:gsub(" Skin$", ""):gsub(" Trail$", ""):gsub(" Outfit$", ""):gsub(" Banner$", ""))
end
Pages.short = short

local function chip(parent: Instance, text: string, x: number, y: number, w: number, on: boolean, cb: () -> ())
	local b = Theme.button(parent, {
		text = text,
		position = UO(x, y),
		size = UO(w, 52),
		textSize = 22,
		color = if on then Theme.ink else Theme.paperDark,
		textColor = if on then Theme.gold else Theme.ink,
	}, cb)
	local l = b:FindFirstChild("Label") :: TextLabel?
	if l and on then
		Motion.pop(b, 0.08)
	end
	return b
end

local SHELVES = {
	{ id = "skin", label = "BALLS" },
	{ id = "outfit", label = "KITS" },
	{ id = "banner", label = "FLAGS" },
	{ id = "trail", label = "TRAILS" },
	{ id = "perk", label = "PERKS" },
}
local CLASSIC = {
	skin = { name = "Classic", color = { 255, 181, 46 }, note = "The ball every rooftop starts with." },
	outfit = { name = "Team Kit", color = { 255, 90, 77 }, note = "Your side's colours, nothing extra." },
	banner = {
		name = "No Flag",
		color = { 66, 66, 104 },
		color2 = { 107, 76, 154 },
		pattern = "solid",
		note = "Travel light.",
	},
	trail = { name = "No Trail", color = { 255, 246, 234 }, note = "Just the ball." },
}

function Pages.locker(c: Ctx): number
	local s = c.snap
	for i, shelfInfo in SHELVES do
		chip(c.body, shelfInfo.label, (i - 1) * 172, 0, 162, shelf == shelfInfo.id, function()
			shelf = shelfInfo.id
			c.refresh()
		end)
	end
	local list: { any } = {}
	if shelf == "perk" then
		for _, p in Config.Perks do
			table.insert(list, { id = p.id, kind = "perk", name = p.name, note = p.desc, level = p.level, free = true })
		end
	else
		local base = CLASSIC[shelf]
		table.insert(list, {
			id = "",
			kind = shelf,
			name = base.name,
			color = base.color,
			color2 = base.color2,
			pattern = base.pattern,
			note = base.note,
			free = true,
		})
		local sale: { any }, later: { any } = {}, {}
		for _, it in Config.Catalog do
			if it.kind == shelf then
				if s.owned[it.id] then
					table.insert(list, it)
				elseif it.level then
					table.insert(later, it)
				else
					table.insert(sale, it)
				end
			end
		end
		table.sort(sale, function(p: any, q: any)
			return p.price < q.price
		end)
		table.move(sale, 1, #sale, #list + 1, list)
		table.move(later, 1, #later, #list + 1, list)
	end
	local worn = s.equipped[shelf] or (if shelf == "perk" then "none" else "")
	local n = 0
	for i, it in list do
		local x, y = at(i - 1, 74)
		n = i
		local locked = (it.level or 0) > s.level and not s.owned[it.id]
		local on = worn == it.id
		local price = not locked and not it.free and not it.level and not s.owned[it.id]
		c.cards[it.kind .. it.id] = K.card(c.body, {
			x = x,
			y = y,
			w = COL,
			h = CARD_H,
			name = short(it.name),
			dim = locked,
			tag = if on then "ON" elseif locked then `LV {it.level}` elseif price then K.comma(it.price) else nil,
			tagIcon = if on then "check-large" elseif price then "star" else nil,
			tagColor = if on then Theme.teal elseif price then Theme.gold else Theme.ink,
			tagText = if locked then Theme.gold elseif price then Theme.ink else nil,
			draw = function(art)
				MenuArt.item(art, it)
			end,
		}, function()
			c.pick(it)
		end)
		if on and c.picked == "" then
			c.pick(it)
		end
	end
	return 74 + math.ceil(n / 4) * (CARD_H + GAP + 6) + 20
end

function Pages.shop(c: Ctx): number
	local s = c.snap
	local note = K.section(c.body, "TODAY'S DROP", "", 0, Theme.coral)
	c.tick(function()
		note.Text = `25% off, swaps in {K.time(s.merchantEndsAt - c.now())}`
	end)
	local function sell(it: any, price: number, deal: boolean, x: number, y: number)
		local have = s.owned[it.id]
		local item = table.clone(it)
		item.price = price
		item.deal = deal
		local key = it.kind .. it.id .. (if deal then "!" else "")
		item.key = key
		c.cards[key] = K.card(c.body, {
			x = x,
			y = y,
			w = COL,
			h = CARD_H,
			name = short(it.name),
			tag = if have then "OWNED" else K.comma(price),
			tagIcon = if have then nil else "star",
			tagColor = if have then Theme.teal elseif deal then Theme.coral else Theme.gold,
			tagText = if have or deal then Theme.paper else Theme.ink,
			draw = function(art)
				MenuArt.item(art, it)
			end,
		}, function()
			c.pick(item)
		end)
		if deal and not have then
			local star = MenuArt.sprite(c.cards[key].button, "star", Theme.gold, UO(76, 76), UO(20, 22))
			star.ZIndex = 9
			local t = Theme.text(
				star,
				"big",
				"-25%",
				20,
				Theme.ink,
				{ Size = UDim2.fromScale(1, 1), Rotation = -12, ZIndex = 9 }
			)
			t.TextXAlignment = Enum.TextXAlignment.Center
		end
		if c.picked == "" and not have then
			c.pick(item)
		end
	end
	local hot = {}
	for i, o in s.offers do
		local it = MenuArt.find(o.id)
		if it then
			hot[o.id] = true
			local x, y = at(i - 1, 66)
			sell(it, o.price, true, x, y)
		end
	end
	local y0 = 66 + CARD_H + 30
	K.section(c.body, "ON THE RACK", "always here", y0, Theme.teal)
	local n = 0
	for _, kind in { "skin", "outfit", "trail", "banner" } do
		for _, it in Config.Catalog do
			if it.kind == kind and not it.level and not hot[it.id] then
				local x, y = at(n, y0 + 66)
				sell(it, it.price, false, x, y)
				n += 1
			end
		end
	end
	return y0 + 66 + math.ceil(n / 4) * (CARD_H + GAP + 6) + 20
end

function Pages.boxes(c: Ctx): number
	local s = c.snap
	K.section(c.body, "PRIZE BOXES", "win matches to fill all three", 0, Theme.violet)
	local w = 276
	for i = 1, 3 do
		local x = (i - 1) * (w + 15)
		local box = s.boxes[i]
		local plate = K.strip(c.body, 64, 270, if box then Theme.paper else Theme.paperDark, x, w)
		local tone = if box
			then ({ common = Theme.teal, rare = Theme.violet, epic = Theme.coral })[box.tier] or Theme.teal
			else Theme.inkSoft
		local rays = MenuArt.sprite(plate, "star", tone, UO(220, 220), UO(w / 2, 100), if box then 0.25 else 0.88)
		rays.Rotation = i * 14
		local crate = MenuArt.crate(if box then box.tier else "common")
		if crate then
			local hold = Theme.make(
				"Frame",
				{ BackgroundTransparency = 1, Position = UO(38, 6), Size = UO(200, 160), Parent = plate }
			)
			local view = Stage.show(
				hold,
				crate,
				{ yaw = 26, pitch = 18, zoom = 1.25, tint = if box then WHITE else Color3.new(0, 0, 0) }
			)
			view.ImageTransparency = if box then 0 else 0.86
		end
		if box then
			local head = K.text(plate, "big", string.upper(box.name), 22, Theme.ink, 0, 172, w, 28, "Center")
			head.ZIndex = 3
			Theme.stroke(head, Theme.paper, 5, true)
			local holder =
				Theme.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = plate })
			local mode = ""
			local label: TextLabel? = nil
			c.tick(function()
				local left = box.readyAt - c.now()
				local want = if left <= 0 then "open" else "wait"
				if want ~= mode then
					mode = want
					holder:ClearAllChildren()
					label = nil
					if want == "open" then
						local b = K.button(holder, "OPEN IT", Theme.coral, 28, 200, w - 56, 58, function()
							c.send("openBox", { index = i, rush = false })
						end, nil, 26)
						Motion.pop(b, 0.2)
					else
						label = K.text(holder, "big", "", 30, tone, 20, 200, 130, 54)
						local b = K.button(
							holder,
							tostring(Economy.rushCost(left)),
							Theme.gold,
							140,
							200,
							w - 154,
							56,
							function()
								c.send("openBox", { index = i, rush = true })
							end,
							"star",
							24
						)
						b.Name = "Rush"
					end
				end
				if label then
					label.Text = K.time(left)
					local b = holder:FindFirstChild("Rush")
					local l = b and b:FindFirstChild("Label") :: TextLabel?
					if l then
						l.Text = K.comma(Economy.rushCost(left))
					end
				end
				if want == "open" then
					rays.Rotation += 3
				end
			end)
		else
			K.text(plate, "big", "EMPTY", 26, Theme.inkSoft, 0, 168, w, 32, "Center")
			K.text(plate, "body", "Win a match to fill it", 20, Theme.inkSoft, 0, 202, w, 28, "Center")
		end
	end
	local y0 = 364
	K.section(c.body, "RARE BALLS", "catch a glowing one and it lives here", y0, Theme.coral)
	if #s.vault == 0 then
		K.empty(
			c.body,
			y0 + 62,
			170,
			"star",
			"THE SHELF IS WAITING",
			"Volcanic, Glacial, Void-Forged. They drop on court without warning. Catch one and it is yours to keep, sell or trade.",
			Theme.violet
		)
		return y0 + 260
	end
	for i, v in s.vault do
		local x, y = at(i - 1, y0 + 62)
		local m = MenuArt.mutation(v.mutation)
		local tone = if m then MenuArt.rgb(m.color) else Theme.violet
		local value = math.floor(Trade.value(Config, v.ball, v.mutation) * 0.95)
		local card = K.card(c.body, {
			x = x,
			y = y,
			w = COL,
			h = CARD_H,
			name = if m then m.name else tostring(v.mutation),
			draw = function(art)
				local f = Theme.make("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = tone:Lerp(Theme.ink, 0.5),
					BorderSizePixel = 0,
					Parent = art,
				})
				Theme.make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = f })
				MenuArt.sprite(f, "dots", tone, UO(200, 180), UDim2.fromScale(0.6, 0.6), 0.4)
				MenuArt.ball(art, v.ball, v.mutation, 40)
			end,
		}, function() end)
		local b = K.button(card.button, K.comma(value), Theme.gold, COL - 108, CARD_H - 48, 112, 48, nil, "star", 20)
		b.ZIndex = 7
		K.confirm(b, "SELL?", function()
			c.send("sellVault", { uid = v.uid })
		end)
	end
	return y0 + 62 + math.ceil(#s.vault / 4) * (CARD_H + GAP + 6) + 20
end

function Pages.quests(c: Ctx): number
	local s = c.snap
	local w = s.weekly
	-- this week's remix: the big one
	local hero = K.strip(c.body, 0, 226, Theme.violet)
	MenuArt.sprite(hero, "dots", Theme.coral, UO(420, 210), UDim2.new(1, -230, 0.5, 0), 0.35)
	local burst = MenuArt.sprite(hero, "star", Theme.gold, UO(250, 250), UDim2.new(1, -134, 0.5, -6), 0)
	burst.Rotation = 10
	local crate = MenuArt.crate("rare")
	if crate then
		local hold = Theme.make(
			"Frame",
			{ BackgroundTransparency = 1, Position = UDim2.new(1, -234, 0, 2), Size = UO(200, 176), Parent = hero }
		)
		Stage.show(hold, crate, { yaw = 26, pitch = 16, zoom = 1.2 })
	end
	local ends = K.text(hero, "marker", "", 22, Theme.gold, 26, 14, 500, 30)
	c.tick(function()
		ends.Text = `this week's twist, {K.time(w.endsAt - c.now())} left`
	end)
	local name = K.text(hero, "big", string.upper(w.remix.name), 44, Theme.paper, 26, 42, 560, 54)
	Theme.stroke(name, Theme.ink, 4, true)
	local d = K.text(hero, "body", w.remix.desc, 20, Theme.paper, 26, 96, 540, 50)
	d.TextWrapped = true
	d.TextTruncate = Enum.TextTruncate.None
	d.TextYAlignment = Enum.TextYAlignment.Top
	K.bar(hero, 26, 158, 390, 38, Theme.gold, w.catches / w.goal)
	local count = K.text(
		hero,
		"big",
		`{math.min(w.catches, w.goal)} / {w.goal} CATCHES`,
		20,
		Theme.paper,
		26,
		158,
		390,
		38,
		"Center"
	)
	Theme.stroke(count, Theme.ink, 3, true)
	if w.claimed then
		K.stamp(hero, "CLAIMED", Theme.paper, 724, 176, 26, -8)
	elseif w.catches >= w.goal then
		local b = K.button(hero, "GRAB IT", Theme.coral, 620, 154, 196, 60, function()
			c.send("claimWeekly")
		end, nil, 26)
		Motion.pop(b, 0.2)
	else
		local win = K.text(hero, "big", "RARE BOX + 250", 24, Theme.paper, 604, 182, 240, 34, "Center")
		win.Rotation = -3
		win.ZIndex = 4
		Theme.stroke(win, Theme.ink, 5, true)
	end

	local y = 250
	local note = K.section(c.body, "TODAY", "", y, Theme.coral)
	note.Text = if s.streakDays > 1 then `day {s.streakDays} in a row, keep it going` else "fresh set every day"
	y += 60
	local ICON =
		{ catch = "hand-grip", ko = "lightning-bolt", win = "crown", perfect = "star", special = "cube-question-mark" }
	for i, q in s.quests do
		local done = q.progress >= q.goal
		local row = K.strip(c.body, y, 92, if done then Theme.teal:Lerp(Theme.paper, 0.66) else Theme.paper)
		local badge = MenuArt.sprite(
			row,
			"star",
			if done then Theme.teal else ({ Theme.coral, Theme.gold, Theme.violet })[(i - 1) % 3 + 1],
			UO(88, 88),
			UDim2.new(0, 52, 0.5, -2)
		)
		badge.Rotation = -8 + i * 6
		local ic = Theme.icon(row, if done then "check-large" else (ICON[q.id] or "star"), 34, Theme.paper, Theme.ink)
		ic.AnchorPoint = V2(0.5, 0.5)
		ic.Position = UDim2.new(0, 52, 0.5, -2)
		K.text(row, "big", q.name, 24, Theme.ink, 108, 9, 440, 34)
		K.bar(row, 108, 48, 420, 26, if done then Theme.teal else Theme.coral, q.progress / q.goal)
		K.text(row, "big", `{q.progress}/{q.goal}`, 22, Theme.ink, 540, 44, 90, 32)
		if done then
			K.stamp(row, "DONE", Theme.tealDark, 752, 42, 28, -7)
		else
			local st = MenuArt.sprite(row, "star", Theme.gold, UO(46, 46), UO(698, 26))
			st.Rotation = 10
			K.text(row, "big", `+{q.sparks}`, 26, Theme.ink, 724, 8, 110, 34)
			K.text(row, "bold", `+{q.xp} XP`, 20, Theme.inkSoft, 724, 44, 110, 28)
		end
		y += 102
	end

	y += 10
	local rank = K.strip(c.body, y, 104, Theme.ink:Lerp(Theme.violet, 0.25))
	local cr = Theme.icon(rank, "crown", 48, Theme.gold, Theme.ink)
	cr.AnchorPoint = V2(0.5, 0.5)
	cr.Position = UDim2.new(0, 56, 0.5, -2)
	if s.layers.ranked then
		K.text(rank, "big", `{string.upper(s.rank.name)} LEAGUE`, 28, Theme.paper, 108, 14, 440, 36)
		K.text(
			rank,
			"body",
			if s.rank.nextRp then `{s.rp} RP, next league at {s.rank.nextRp}` else `{s.rp} RP, top of the city`,
			20,
			Theme.gold,
			108,
			52,
			440,
			30
		)
		K.button(
			rank,
			if s.ranked then "RANKED: ON" else "GO RANKED",
			if s.ranked then Theme.teal else Theme.coral,
			604,
			20,
			232,
			60,
			function()
				c.send("toggleRanked")
			end,
			nil,
			24
		)
	else
		K.text(rank, "big", "RANKED LEAGUE", 28, Theme.paper, 108, 14, 440, 36)
		K.text(rank, "body", "Opens on your 4th day. Real stakes, city-wide ladder.", 20, Theme.gold, 108, 52, 600, 30)
		local l = Theme.icon(rank, "lock-closed", 40, Theme.paper)
		l.AnchorPoint = V2(0.5, 0.5)
		l.Position = UDim2.new(1, -60, 0.5, -2)
	end
	return y + 130
end

local PATTERNS = { "star", "stripes", "split", "chevron", "solid" }

local function shade(i: number): Color3
	return MenuArt.rgb(Config.BannerColors[i])
end

function Pages.crew(c: Ctx): number
	local s = c.snap
	local mine: any = nil
	for _, cr in s.crews do
		if cr.id == s.crew then
			mine = cr
		end
	end
	local y = 0
	if mine then
		local hero = K.strip(c.body, 0, 300, Theme.paper)
		MenuArt.sprite(hero, "dots", Theme.violet, UO(460, 280), UDim2.new(1, -240, 0.5, 0), 0.7)
		local flag = MenuArt.crest(
			hero,
			mine.pattern,
			MenuArt.rgb(mine.c1),
			MenuArt.rgb(mine.c2),
			UO(170, 232),
			UO(122, 146),
			mine.tag
		)
		flag.Rotation = -4
		K.text(hero, "marker", "you fly with", 22, Theme.coral, 240, 22, 400, 30)
		K.text(hero, "big", string.upper(mine.name), 44, Theme.ink, 240, 50, 590, 56)
		K.bar(hero, 240, 120, 400, 36, Theme.teal, mine.progress)
		local lv = K.text(hero, "big", `CREW LEVEL {mine.level}`, 20, Theme.paper, 240, 120, 400, 36, "Center")
		Theme.stroke(lv, Theme.ink, 3, true)
		local t = K.text(
			hero,
			"body",
			"Every match any of you plays levels the crew. Crewmates on your side earn you both extra Sparks.",
			20,
			Theme.inkSoft,
			240,
			168,
			560,
			60
		)
		t.TextWrapped = true
		t.TextTruncate = Enum.TextTruncate.None
		t.TextYAlignment = Enum.TextYAlignment.Top
		local b = K.button(hero, "LEAVE CREW", Theme.paperDark, 640, 226, 194, 52, nil, nil, 20)
		local l = b:FindFirstChild("Label") :: TextLabel
		l.TextColor3 = Theme.ink
		for _, st in l:GetChildren() do
			st:Destroy()
		end
		K.confirm(b, "SURE?", function()
			c.send("leaveCrew")
		end)
		y = 324
	else
		local hero = K.strip(c.body, 0, 372, Theme.paper)
		MenuArt.sprite(hero, "dots", Theme.teal, UO(260, 340), UO(120, 180), 0.6)
		local hold = Theme.make("Frame", { BackgroundTransparency = 1, Size = UO(250, 360), Parent = hero })
		local function fly()
			hold:ClearAllChildren()
			local letters = string.upper(string.sub((draft.name:gsub("%s", "")), 1, 3))
			local f = MenuArt.crest(
				hold,
				draft.pattern,
				shade(draft.c1),
				shade(draft.c2),
				UO(186, 260),
				UO(128, 178),
				if #letters > 0 then letters else nil
			)
			f.Rotation = -4
			Motion.pop(f, 0.12)
		end
		fly()
		K.text(hero, "big", "START YOUR OWN CREW", 30, Theme.ink, 268, 16, 560, 40)
		local field = Theme.make("TextBox", {
			Position = UO(268, 64),
			Size = UO(562, 56),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			FontFace = Theme.big,
			TextSize = 26,
			TextColor3 = Theme.ink,
			PlaceholderText = "Name it...",
			PlaceholderColor3 = Color3.fromRGB(128, 118, 136),
			Text = draft.name,
			ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = hero,
		})
		Theme.make("UIPadding", { PaddingLeft = UDim.new(0, 18), Parent = field })
		Theme.make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = field })
		local edge = Theme.stroke(field, Theme.ink, 3)
		field.Focused:Connect(function()
			edge.Color = Theme.coral
		end)
		field.FocusLost:Connect(function()
			edge.Color = Theme.ink
		end)
		field:GetPropertyChangedSignal("Text"):Connect(function()
			if #field.Text > 20 then
				field.Text = string.sub(field.Text, 1, 20)
			end
			draft.name = field.Text
			fly()
		end)
		local rings: { [string]: UIStroke } = {}
		local function mark()
			for key, r in rings do
				local on = key == "p" .. draft.pattern or key == "a" .. draft.c1 or key == "b" .. draft.c2
				r.Color = if on then Theme.coral else Theme.ink
				r.Thickness = if on then 6 else 3
			end
		end
		for i, p in PATTERNS do
			local b = Theme.make("TextButton", {
				Text = "",
				BackgroundTransparency = 1,
				Position = UO(268 + (i - 1) * 76, 138),
				Size = UO(64, 64),
				Parent = hero,
			})
			local cr = MenuArt.crest(b, p, Theme.ink, Theme.gold, UO(48, 60), UDim2.fromScale(0.5, 0.5))
			rings["p" .. p] = cr:FindFirstChildOfClass("UIStroke") :: UIStroke
			Motion.button(b)
			b.Activated:Connect(function()
				draft.pattern = p
				mark()
				fly()
			end)
		end
		for row = 1, 2 do
			for i = 1, #Config.BannerColors do
				local b = Theme.make("TextButton", {
					Text = "",
					AutoButtonColor = false,
					BackgroundColor3 = shade(i),
					BorderSizePixel = 0,
					Position = UO(272 + (i - 1) * 62, 158 + row * 58),
					Size = UO(48, 44),
					Parent = hero,
				})
				Theme.make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = b })
				rings[(if row == 1 then "a" else "b") .. i] = Theme.stroke(b, Theme.ink, 3)
				Motion.button(b)
				b.Activated:Connect(function()
					if row == 1 then
						draft.c1 = i
					else
						draft.c2 = i
					end
					mark()
					fly()
				end)
			end
		end
		mark()
		local cost = Config.Economy and Config.Economy.CrewCreateCost or 250
		K.button(
			hero,
			tostring(cost),
			if s.sparks >= cost then Theme.coral else Theme.gold,
			650,
			136,
			184,
			66,
			function()
				c.send("createCrew", { name = draft.name, pattern = draft.pattern, c1 = draft.c1, c2 = draft.c2 })
			end,
			"star",
			22,
			s.sparks < cost
		)
		y = 396
	end
	K.section(c.body, "CITY CREWS", if #s.crews > 0 then "by total XP" else "", y, Theme.teal)
	y += 60
	if #s.crews == 0 then
		K.empty(
			c.body,
			y,
			150,
			"flag",
			"NO FLAGS UP YET",
			"Raise the first one and every crew after you has to chase it.",
			Theme.teal
		)
		return y + 180
	end
	for i, cr in s.crews do
		local row = K.strip(c.body, y, 92, if cr.id == s.crew then Theme.gold:Lerp(Theme.paper, 0.55) else Theme.paper)
		K.text(row, "big", tostring(i), 34, Theme.coral, 14, 20, 48, 48, "Center")
		MenuArt.crest(row, cr.pattern, MenuArt.rgb(cr.c1), MenuArt.rgb(cr.c2), UO(50, 66), UO(96, 44))
		K.text(row, "big", cr.name, 26, Theme.ink, 140, 12, 420, 36)
		K.text(row, "body", `{cr.tag}, level {cr.level}`, 20, Theme.inkSoft, 140, 48, 400, 28)
		if cr.id == s.crew then
			K.stamp(row, "YOURS", Theme.coralDark, 750, 42, 24, -6)
		elseif not s.crew then
			K.button(row, "JOIN", Theme.teal, 700, 16, 136, 56, function()
				c.send("joinCrew", { id = cr.id })
			end, nil, 24)
		end
		y += 102
	end
	return y + 20
end

local function offerSide(
	_c: Ctx,
	parent: Instance,
	x: number,
	title: string,
	balls: { any },
	sparks: number,
	ready: boolean,
	tone: Color3
)
	local side = K.strip(parent, 0, 236, tone:Lerp(Theme.paper, 0.68), x, 420)
	K.text(side, "big", title, 26, Theme.ink, 20, 10, 270, 36)
	if ready then
		K.stamp(side, "READY", Theme.tealDark, 344, 32, 22, -6)
	end
	for i = 1, 4 do
		local v = balls[i]
		local cell = Theme.make("Frame", {
			Position = UO(18 + (i - 1) * 97, 56),
			Size = UO(90, 96),
			BackgroundColor3 = if v then Theme.ink:Lerp(Theme.violet, 0.4) else Theme.paperDark,
			BorderSizePixel = 0,
			Parent = side,
		})
		Theme.make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = cell })
		Theme.stroke(cell, if v then Theme.ink else Color3.fromRGB(188, 168, 152), 3)
		if v then
			MenuArt.ball(cell, v.ball, v.mutation, 40)
		end
	end
	local ic = Theme.icon(side, "star", 30, Theme.gold, Theme.ink)
	ic.Position = UO(20, 178)
	K.text(side, "big", K.comma(sparks), 30, Theme.ink, 60, 172, 130, 42)
	return side
end

function Pages.trade(c: Ctx): number
	local s = c.snap
	local t = s.trade
	if not t then
		trade = { sparks = 0, vault = {}, with = 0 }
		K.section(c.body, "WHO'S HERE", "swap rare balls and Sparks, both sides must agree", 0, Theme.teal)
		if #s.players == 0 then
			K.empty(
				c.body,
				64,
				170,
				"two-people",
				"JUST YOU RIGHT NOW",
				"Trades open with real players on your rooftop. Bring a friend, or stock the shelf first.",
				Theme.teal
			)
			local y0 = 262
			K.section(c.body, "WORTH SWAPPING", "what each one sells for, and how many you own", y0, Theme.coral)
			for i, m in Config.Mutations do
				local x, y = at(i - 1, y0 + 62)
				local owned = 0
				for _, v in s.vault do
					if v.mutation == m.id then
						owned += 1
					end
				end
				local tone = MenuArt.rgb(m.color)
				local card = K.card(c.body, {
					x = x,
					y = y,
					w = COL,
					h = CARD_H,
					name = m.name,
					draw = function(art)
						local f = Theme.make("Frame", {
							Size = UDim2.fromScale(1, 1),
							BackgroundColor3 = tone:Lerp(Theme.ink, if owned > 0 then 0.4 else 0.72),
							BorderSizePixel = 0,
							Parent = art,
						})
						Theme.make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = f })
						MenuArt.sprite(f, "dots", tone, UO(200, 180), UDim2.fromScale(0.6, 0.6), 0.5)
						MenuArt.ball(art, "rubber", m.id, 40)
					end,
				}, function()
					c.go("boxes")
				end)
				local tag = Theme.panel(card.button, Theme.brush(Theme.ink, 6), UO(112, 40), UO(COL - 110, CARD_H - 46))
				tag.ZIndex = 7
				Theme.text(
					tag,
					"big",
					if owned > 0 then "x" .. owned else K.comma(math.floor(Trade.value(Config, "rubber", m.id) * 0.95)),
					22,
					if owned > 0 then Theme.gold else Theme.paper,
					{ Size = UDim2.fromScale(1, 1), ZIndex = 8 }
				)
			end
			return y0 + 62 + math.ceil(#Config.Mutations / 4) * (CARD_H + GAP + 6) + 20
		end
		for i, p in s.players do
			local row = K.strip(c.body, 64 + (i - 1) * 100, 90)
			local star = MenuArt.sprite(row, "star", Theme.teal, UO(80, 80), UDim2.new(0, 50, 0.5, 0))
			star.Rotation = i * 11
			Theme.text(
				star,
				"big",
				string.upper(string.sub(p.name, 1, 1)),
				32,
				Theme.ink,
				{ Size = UDim2.fromScale(1, 1) }
			)
			K.text(row, "big", p.name, 28, Theme.ink, 108, 22, 500, 42)
			K.button(row, "TRADE", Theme.coral, 676, 14, 160, 58, function()
				c.send("tradeStart", { targetId = p.id })
			end, nil, 24)
		end
		return 84 + #s.players * 100
	end
	if trade.with ~= t.partnerId then
		trade = { sparks = t.mySparks, vault = table.clone(t.myVault), with = t.partnerId }
	end
	local function push(ready: boolean)
		c.send("tradeOffer", { vault = trade.vault, sparks = trade.sparks, ready = ready })
	end
	local mine = {}
	for _, uid in trade.vault do
		for _, v in s.vault do
			if v.uid == uid then
				table.insert(mine, v)
			end
		end
	end
	local left = offerSide(c, c.body, 0, "YOU GIVE", mine, trade.sparks, t.ready, Theme.coral)
	offerSide(
		c,
		c.body,
		438,
		`{string.upper(t.partnerName)} GIVES`,
		t.theirVault or {},
		t.theirSparks or 0,
		t.theirReady == true,
		Theme.teal
	)
	for i, step in { -50, 50 } do
		K.button(left, if step < 0 then "-50" else "+50", Theme.ink, 200 + (i - 1) * 102, 166, 96, 56, function()
			trade.sparks = math.clamp(trade.sparks + step, 0, s.sparks)
			push(false)
		end, nil, 22)
	end
	K.button(
		c.body,
		if t.ready then "WAITING..." else "LOCK IT IN",
		if t.ready then Theme.teal else Theme.coral,
		0,
		254,
		420,
		68,
		function()
			push(not t.ready)
		end,
		"check-large",
		28
	)
	K.button(c.body, "WALK AWAY", Theme.ink, 438, 254, 420, 68, function()
		c.send("tradeCancel")
	end, nil, 26)
	K.section(c.body, "YOUR SHELF", "tap a ball to put it on the table", 346, Theme.violet)
	if #s.vault == 0 then
		K.empty(c.body, 408, 150, "star", "NO RARE BALLS YET", "You can still offer Sparks.", Theme.violet)
		return 580
	end
	for i, v in s.vault do
		local x, y = at(i - 1, 408)
		local m = MenuArt.mutation(v.mutation)
		local tone = if m then MenuArt.rgb(m.color) else Theme.violet
		local spot = table.find(trade.vault, v.uid)
		K.card(c.body, {
			x = x,
			y = y,
			w = COL,
			h = CARD_H,
			name = if m then m.name else "Rare",
			tag = if spot then "IN" else nil,
			tagColor = Theme.teal,
			draw = function(art)
				local f = Theme.make("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = tone:Lerp(Theme.ink, 0.5),
					BorderSizePixel = 0,
					Parent = art,
				})
				Theme.make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = f })
				MenuArt.ball(art, v.ball, v.mutation, 40)
			end,
		}, function()
			local where = table.find(trade.vault, v.uid)
			if where then
				table.remove(trade.vault, where)
			elseif #trade.vault < 4 then
				table.insert(trade.vault, v.uid)
			end
			push(false)
		end)
	end
	return 408 + math.ceil(#s.vault / 4) * (CARD_H + GAP + 6) + 20
end

-- When this string changes the page is stale and gets rebuilt.
function Pages.signature(tab: string, s: any): string
	local out = { tab, tostring(s.level) }
	local function add(v: any)
		table.insert(out, tostring(v))
	end
	local owned = 0
	for _ in s.owned do
		owned += 1
	end
	if tab == "locker" or tab == "shop" then
		add(shelf)
		add(owned)
		for _, k in { "skin", "outfit", "banner", "trail", "perk" } do
			add(s.equipped[k])
		end
		for _, o in s.offers do
			add(o.id)
		end
	elseif tab == "boxes" then
		for _, b in s.boxes do
			add(b.readyAt)
		end
		for _, v in s.vault do
			add(v.uid)
		end
	elseif tab == "quests" then
		add(s.weekly.catches)
		add(s.weekly.claimed)
		add(s.weekly.remix.name)
		add(s.ranked)
		add(s.rp)
		add(s.layers.ranked)
		for _, q in s.quests do
			add(q.id .. q.progress)
		end
	elseif tab == "crew" then
		add(s.crew)
		add(s.sparks >= 250)
		for _, cr in s.crews do
			add(cr.id .. cr.level .. math.floor(cr.progress * 20))
		end
	elseif tab == "trade" then
		for _, p in s.players do
			add(p.id)
		end
		for _, v in s.vault do
			add(v.uid)
		end
		local t = s.trade
		if t then
			add(t.partnerId)
			add(t.ready)
			add(t.mySparks)
			add(#t.myVault)
			add(t.theirSparks)
			add(t.theirReady)
			for _, v in t.theirVault or {} do
				add(v.uid)
			end
		end
	end
	return table.concat(out, "|")
end

function Pages.shelf(kind: string)
	shelf = kind
end

return Pages
