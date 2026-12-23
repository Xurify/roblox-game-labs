--!strict
-- The dossier: one full-screen spread with paper index tabs. Everything that is not the heist itself lives here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Looks = require(ReplicatedStorage.Shared.Sim.Looks)
local Maps = require(ReplicatedStorage.Shared.Sim.Maps)
local Progression = require(ReplicatedStorage.Shared.Sim.Progression)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Client = script.Parent.Parent
local Cast = require(Client.Cast)
local Icons = require(Client.Kit.Icons)
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local Stage = require(Client.Kit.Stage)
local P = require(Client.Palette)
local Cut = require(script.Parent.Cut)

local Menu = {}
local CENTER = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
local FADED = Color3.fromRGB(110, 78, 50)
local SHADE = Color3.fromRGB(164, 128, 84)

export type Callbacks = { onMeta: (any) -> (), onTrade: (any) -> (), onChange: () -> () }

local Tabs: { { any } } = {
	{ "Wardrobe", "clothes-hanger", P.burgundy, "Your disguises" },
	{ "Tailor", "shirt", P.teal, "New stock every two hours" },
	{ "Decoder", "floppy-disk", P.night, "Reels unlock while you sleep" },
	{ "Agents", "hat-fedora", P.burgundy, "Three ways to slip through a party" },
	{ "Missions", "compass", P.teal, "Where to, and what the client wants" },
	{ "Trade", "two-arrows-switch-right", P.ochre, "Swap disguises" },
	{ "Shop", "coupon", P.red, "Looks and convenience only, never power" },
}

local function when(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 86400 then
		return string.format("%dd %dh", seconds // 86400, seconds % 86400 // 3600)
	elseif seconds >= 3600 then
		return string.format("%dh %02dm", seconds // 3600, seconds % 3600 // 60)
	end
	return Cut.clock(seconds)
end

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end

local function nice(id: string): string
	return (string.gsub(id, "^%l", string.upper))
end

-- Where each disguise comes from: its rank when it is a rank reward, otherwise the shops.
type Entry = { item: Looks.CatalogItem, rank: number?, hint: string }
local function albumOrder(): { Entry }
	local ranks: { [string]: number } = {}
	for r = Config.Progression.MaxRank, 2, -1 do
		local u = Progression.unlockAt(r, Config.Progression)
		if u.kind == "outfit" then
			ranks[u.id] = r
		end
	end
	local out: { Entry } = {}
	for _, item in Looks.Catalog do
		local r = ranks[item.id]
		local hint = if r
			then "Rank " .. r
			elseif item.tier == "premium" then "Shop"
			elseif item.tier == "common" then "Tailor or decoder"
			else "Steal at a gala"
		table.insert(out, { item = item, rank = r, hint = hint })
	end
	table.sort(out, function(a: Entry, b: Entry): boolean
		local x, y = a.rank or 1000, b.rank or 1000
		return if x == y then a.item.id < b.item.id else x < y
	end)
	return out
end

local function buildMenu(cb: Callbacks): any
	local gui = Screen.layer("Dossier", 40, true)
	gui.Enabled = false
	local open = false
	local active = "Wardrobe"
	local profile: any = nil
	local trade: any = nil
	local profileAt = 0
	local lastCred: number? = nil
	local shownLook = ""
	local signature = ""

	-- Backdrop: flat colour, one diagonal blade, one long shadow.
	local back = Instance.new("Frame")
	back.BorderSizePixel = 0
	back.Active = true
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = P.burgundy
	back.Parent = gui
	local blade = Cut.picture(back, "menuBlade", 400, 225, {
		{ poly = { 0, 0, 132, 0, 196, 225, 0, 225 }, color = Color3.fromRGB(255, 255, 255), shadow = 5 },
	}, 1)
	blade.Size = UDim2.fromScale(1, 1)
	blade.ImageColor3 = P.wine
	local spread = Cut.box(back, 1600, 900)
	spread.AnchorPoint = Vector2.new(0.5, 0.5)
	spread.Position = UDim2.fromScale(0.5, 0.5)
	local fit = Instance.new("UIScale")
	fit.Parent = spread
	local function refit()
		local v = Screen.viewport()
		fit.Scale = math.min(v.X / 1600, v.Y / 900)
	end
	Screen.onLayout(refit)
	refit()

	-- Left: you.
	local you = Cut.box(spread, 480, 900, 20, 0)
	local rays = Cut.picture(you, "menuRays", 230, 230, {
		{
			poly = (function(): { number }
				local out = {}
				for i = 0, 35 do
					local a = i / 36 * math.pi * 2
					local r = if i % 2 == 0 then 112 else 74 + (i * 7) % 11
					table.insert(out, 114 + math.cos(a) * r)
					table.insert(out, 114 + math.sin(a) * r)
				end
				return out
			end)(),
			color = P.ochre,
			shadow = 5,
		},
	}, 1.6)
	rays.Size = UDim2.fromOffset(540, 540)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromOffset(236, 400)
	local figure = Cut.box(you, 440, 700, 16, 60)
	figure.ZIndex = 3
	local plate = Cut.scrap(you, { w = 420, h = 158, color = P.ink, seed = 71, jag = 9, cuts = 2, shadow = 7, res = 1 })
	plate.Position = UDim2.fromOffset(30, 716)
	plate.Rotation = -2
	plate.ZIndex = 4
	local rankLine = Cut.head(plate, "RANK 1", 44, P.ivory, { x = 24, y = 8, w = 220, h = 60 })
	local titleLine = Cut.typed(plate, "", 21, P.ochre, { x = 180, y = 20, w = 212, h = 40, align = RIGHT })
	local rail = Instance.new("Frame")
	rail.BorderSizePixel = 0
	rail.BackgroundColor3 = P.wine
	rail.Size = UDim2.fromOffset(368, 14)
	rail.Position = UDim2.fromOffset(24, 76)
	rail.Parent = plate
	local railFill = Instance.new("Frame")
	railFill.BorderSizePixel = 0
	railFill.BackgroundColor3 = P.ochre
	railFill.Size = UDim2.fromScale(0, 1)
	railFill.Parent = rail
	local nextLine = Cut.typed(plate, "", 20, P.ivory, { x = 24, y = 98, w = 372, h = 40 })

	-- Right: the folder.
	local folder = Cut.box(spread, 1080, 770, 500, 104)
	local sheet = Cut.picture(folder, "menuFolder", 540, 385, {
		{ poly = { 3, 32, 536, 30, 538, 376, 270, 381, 5, 378 }, color = P.manila, shadow = 6, grain = 1.4 },
		{ poly = { 14, 40, 526, 38, 527, 366, 13, 368 }, color = P.ivory, shadow = 2 },
	}, 1.6)
	sheet.Size = UDim2.fromOffset(1080, 770)
	sheet.ZIndex = 2
	local heading = Cut.head(folder, "WARDROBE", 50, P.ink, { x = 48, y = 84, w = 500, h = 64 })
	heading.ZIndex = 5
	local subhead = Cut.typed(folder, "", 21, FADED, { x = 400, y = 100, w = 620, h = 40, align = RIGHT })
	subhead.ZIndex = 5
	local body = Instance.new("ScrollingFrame")
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(36, 152)
	body.Size = UDim2.fromOffset(1008, 570)
	body.ScrollBarThickness = 8
	body.ScrollBarImageColor3 = P.burgundy
	body.CanvasSize = UDim2.new()
	body.ScrollingDirection = Enum.ScrollingDirection.Y
	body.ZIndex = 5
	body.Parent = folder

	-- Purse and close.
	local purse = Cut.scrap(spread, { w = 230, h = 66, color = P.ivory, seed = 52, jag = 6, cuts = 1, shadow = 5 })
	purse.Position = UDim2.fromOffset(1220, 14)
	purse.Rotation = 1.5
	Cut.icon(purse, "circle-dollar-sign", 34, P.burgundy, 16, 13)
	local cred = Cut.head(purse, "0", 38, P.ink, { x = 62, w = 120, h = 60 })
	local shut = Cut.button(spread, {
		text = "",
		w = 108,
		h = 66,
		size = 28,
		color = P.ink,
		icon = "circle-x",
		key = if Cut.touch() then nil else "TAB",
		seed = 13,
		onClick = function() end,
	})
	shut.gui.Position = UDim2.fromOffset(1472, 14)

	local tabButtons: { [string]: ImageButton } = {}
	local render: () -> ()
	for i, t in Tabs do
		local b = Instance.new("ImageButton")
		b.AutoButtonColor = false
		b.Name = "Tab" .. t[1]
		b.Size = UDim2.fromOffset(152, 78)
		b.Position = UDim2.fromOffset(14 + (i - 1) * 150, 4)
		Cut.fill(b, "indexTab", 152, 78, {
			{ poly = { 14, 6, 132, 3, 147, 78, 2, 78 }, color = Color3.new(1, 1, 1), shadow = 3 },
		})
		b.Parent = folder
		Cut.icon(b, t[2], 24, P.ivory, 62, 8)
		local l = Cut.head(b, string.upper(t[1]), 21, P.ivory, { y = 32, w = 148, h = 28, align = CENTER })
		l.Name = "Label"
		b.Activated:Connect(function()
			if active ~= t[1] then
				active = t[1]
				Sfx.play("paper")
				signature = ""
				render()
			end
		end)
		b.MouseEnter:Connect(function()
			if active ~= t[1] then
				Sfx.play("paperHover")
				Motion.spring(b, { Position = UDim2.fromOffset(14 + (i - 1) * 150, -6) }, 6, 0.6)
			end
		end)
		b.MouseLeave:Connect(function()
			if active ~= t[1] then
				Motion.spring(b, { Position = UDim2.fromOffset(14 + (i - 1) * 150, 4) }, 6, 0.8)
			end
		end)
		tabButtons[t[1]] = b
	end

	-------------------------------------------------------------- pieces
	local portraits: { [string]: Model } = {}
	local function picture(parent: Instance, look: Looks.Look, o: any, mutation: string?): ViewportFrame
		local key = Looks.encode(look) .. (mutation or "")
		local m = portraits[key]
		if not m then
			m = Cast.portrait(look, mutation)
			portraits[key] = m
		end
		local v = Stage.show(parent, m, o)
		v.LightDirection = Vector3.new(0.7, -0.8, 0.9)
		return v
	end
	local function swatch(parent: Instance, w: number, h: number, color: Color3, x: number, y: number): ImageLabel
		local i = Cut.picture(parent, string.format("swatch%dx%d", w, h), w, h, {
			{ poly = Cut.outline(2, 2, w - 6, h - 7, w, 7, 1), color = Color3.new(1, 1, 1), grain = 1.3 },
		})
		i.ImageColor3 = color
		i.Position = UDim2.fromOffset(x, y)
		return i
	end
	local function card(x: number, y: number, w: number, h: number, seed: number, color: Color3?): ImageLabel
		local c =
			Cut.scrap(body, { w = w, h = h, color = color or P.paper, seed = seed, jag = 7, cuts = 1, shadow = 5 })
		c.Position = UDim2.fromOffset(x, y)
		c.ZIndex = 5
		return c
	end
	-- Paper behind a costume: never the cloth's own colour, near black behind a dyed one.
	local function backdrop(look: Looks.Look?, seed: number, tint: Color3?): Color3
		if tint then
			return tint:Lerp(P.ink, 0.8)
		end
		local sheets = { P.teal, P.burgundy, P.night }
		local pick = sheets[seed % 3 + 1]
		if look then
			local top = Color3.fromRGB(look.top[1], look.top[2], look.top[3])
			for i = 0, 2 do
				local c = sheets[(seed + i) % 3 + 1]
				if math.abs(c.R - top.R) + math.abs(c.G - top.G) + math.abs(c.B - top.B) > 0.6 then
					return c
				end
			end
		end
		return pick
	end
	-- "Prism Opera Black", unless the cloth already says so ("Plum Velvet").
	local function fullName(base: string, mutation: string?): string
		local item = Looks.catalogItem(base)
		local name = if item then item.name else nice(base)
		if mutation and not string.find(string.lower(name), string.lower(mutation), 1, true) then
			name = mutation .. " " .. name
		end
		return string.upper(name)
	end
	local function ribbon(parent: Instance, text: string, x: number, y: number): ImageLabel
		local r = Cut.scrap(parent, { w = 118, h = 40, color = P.red, seed = 57, jag = 5, cuts = 1, shadow = 3 })
		r.Position = UDim2.fromOffset(x, y)
		r.Rotation = -5
		r.ZIndex = 8
		local l = Cut.head(r, string.upper(text), 23, P.ivory, { w = 114, h = 36, align = Enum.TextXAlignment.Center })
		l.ZIndex = 9
		return r
	end
	local function outfitCard(x: number, y: number, seed: number, base: string, mutation: string?): (ImageLabel, string)
		local item = Looks.catalogItem(base)
		local c = card(x, y, 236, 330, seed)
		local tint = if mutation then Rig.mutationColor(mutation) or P.ochre else nil
		swatch(c, 212, 206, backdrop(if item then item.look else nil, seed, tint), 10, 10)
		if item then
			local v = picture(c, item.look, { yaw = 200, pitch = 4, zoom = 1.25 }, mutation)
			v.Size = UDim2.fromOffset(212, 200)
			v.Position = UDim2.fromOffset(10, 12)
		end
		local name = fullName(base, mutation)
		local l = Cut.head(c, name, math.min(27, 440 // #name), P.ink, { x = 14, y = 216, w = 210, h = 34 })
		l.TextTruncate = Enum.TextTruncate.AtEnd
		if mutation then
			ribbon(c, mutation, -8, 4)
		end
		return c, name
	end
	local function press(
		parent: Instance,
		text: string,
		x: number,
		y: number,
		w: number,
		color: Color3,
		on: boolean,
		act: () -> ()
	): Cut.Button
		local b = Cut.button(
			parent,
			{ text = text, w = w, h = 54, size = 25, color = color, seed = w + #text, onClick = act }
		)
		b.gui.Position = UDim2.fromOffset(x, y)
		if not on then
			b.set(nil, false)
		end
		return b
	end
	local clocks: { { label: TextLabel, at: number, before: string } } = {}
	local function countdown(label: TextLabel, left: number, before: string)
		table.insert(clocks, { label = label, at = profileAt + left, before = before })
		label.Text = before .. when(left)
	end

	-------------------------------------------------------------- pages
	local pages: { [string]: () -> number } = {}

	function pages.Wardrobe(): number
		local rows = 0
		for i, o in profile.outfits do
			local col, row = (i - 1) % 4, (i - 1) // 4
			local c = outfitCard(8 + col * 248, 4 + row * 344, i, o.base, o.mutation)
			rows = row + 1
			if o.uid == profile.equipped then
				local s = Cut.stamp(c, "WEARING", 27, P.teal, 150, -4)
				s.Position = UDim2.fromOffset(40, 262)
			else
				press(c, "WEAR", 28, 258, 176, P.burgundy, true, function()
					cb.onMeta({ action = "equip", uid = o.uid })
				end)
			end
		end
		-- The sticker album: every disguise still out there, as a cut-out hole in the page.
		local have: { [string]: boolean } = {}
		for _, o in profile.outfits do
			have[o.base] = true
		end
		local missing: { any } = {}
		for _, e in albumOrder() do
			if not have[e.item.id] then
				table.insert(missing, e)
			end
		end
		local function sticker(e: any, x: number, y: number, w: number, h: number, i: number)
			local c = card(x, y, w, h, 60 + i % 5, P.manila)
			swatch(c, w - 24, h - 84, SHADE, 10, 10)
			local v = picture(c, e.item.look, { yaw = 200, pitch = 4, zoom = 1.25 })
			v.ImageColor3 = P.ink
			v.Size = UDim2.fromOffset(w - 24, h - 86)
			v.Position = UDim2.fromOffset(10, 12)
			Cut.head(v, "?", math.floor(h * 0.22), P.ivory, { y = h * 0.28, w = w - 24, h = h * 0.26, align = CENTER })
			Cut.head(c, string.upper(e.item.name), 21, P.ink, { x = 12, y = h - 76, w = w - 24, h = 30 }).TextTruncate =
				Enum.TextTruncate.AtEnd
			Cut.typed(c, e.hint, 18, P.burgundy, { x = 12, y = h - 48, w = w - 24, h = 28 })
		end
		local n = 0
		for slot = #profile.outfits + 1, rows * 4 do
			n += 1
			if missing[n] then
				sticker(missing[n], 8 + (slot - 1) % 4 * 248, 4 + (rows - 1) * 344, 236, 330, n)
			end
		end
		local y = 4 + rows * 344
		local c = card(8, y, 980, 84, 44, P.manila)
		Cut.icon(c, "star", 38, P.burgundy, 24, 20)
		Cut.head(c, "RARE THREADS", 27, P.ink, { x = 86, y = 4, w = 400, h = 40 })
		Cut.typed(
			c,
			"Steal looks at the gala. A rare one is certain by " .. profile.pityMax,
			20,
			FADED,
			{ x = 86, y = 40, w = 640, h = 34 }
		)
		Cut.head(
			c,
			string.format("%d / %d", profile.pity, profile.pityMax),
			40,
			P.burgundy,
			{ x = 740, y = 10, w = 214, h = 60, align = RIGHT }
		)
		y += 100
		local k = 0
		while missing[n + k + 1] do
			sticker(missing[n + k + 1], 8 + k % 5 * 198, y + k // 5 * 262, 186, 250, k)
			k += 1
		end
		return y + math.ceil(k / 5) * 262
	end

	-- A wide fashion plate: the figure on a strip of cloth, the words beside it.
	local function fashion(
		x: number,
		y: number,
		seed: number,
		look: Looks.Look?,
		cloth: Color3,
		yaw: number?,
		mutation: string?
	): ImageLabel
		local c = card(x, y, 486, 274, seed)
		swatch(c, 190, 250, cloth, 10, 9)
		if look then
			local v = picture(c, look, { yaw = yaw or 200, pitch = 4, zoom = 1.12 }, mutation)
			v.Size = UDim2.fromOffset(196, 250)
			v.Position = UDim2.fromOffset(8, 8)
		end
		return c
	end

	function pages.Tailor(): number
		local m = profile.merchant
		countdown(subhead, m.left, "New stock in ")
		local rows = 0
		for i, o in m.offers do
			local col, row = (i - 1) % 2, (i - 1) // 2
			rows = row + 1
			local item = Looks.catalogItem(o.base)
			local tint = if o.mutation then Rig.mutationColor(o.mutation) or P.ochre else nil
			local c = fashion(
				8 + col * 500,
				4 + row * 284,
				i + 5,
				if item then item.look else nil,
				backdrop(if item then item.look else nil, i, tint),
				nil,
				o.mutation
			)
			local name = fullName(o.base, o.mutation)
			Cut.head(c, name, math.min(36, 520 // #name), P.ink, { x = 216, y = 18, w = 252, h = 48 })
			local tier = if item then item.tier else "common"
			Cut.typed(
				c,
				if o.mutation then "One of a kind" else (string.upper(string.sub(tier, 1, 1)) .. string.sub(tier, 2)),
				22,
				if o.mutation then P.red elseif tier == "common" then FADED else P.teal,
				{ x = 218, y = 66, w = 240, h = 30 }
			)
			if o.mutation then
				ribbon(c, o.mutation, -8, 6)
			end
			if table.find(m.bought, o.id) then
				local s = Cut.stamp(c, "SOLD", 44, P.red, 160, -8)
				s.Position = UDim2.fromOffset(250, 180)
			else
				local can = profile.cred >= o.price
				if not can then
					Cut.typed(
						c,
						commas(o.price - profile.cred) .. " short",
						20,
						FADED,
						{ x = 218, y = 158, w = 240, h = 28 }
					)
				end
				local b = press(c, commas(o.price), 216, 194, 246, if can then P.teal else P.night, can, function()
					cb.onMeta({ action = "buyOffer", offerId = o.id })
				end)
				local coin = Icons.make(b.gui, "circle-dollar-sign", 26, P.ivory)
				coin.Position = UDim2.fromOffset(24, 12)
			end
		end
		return rows * 284 - 6
	end

	function pages.Decoder(): number
		local ready = 0
		for i = 1, Config.Economy.MaxRackSlots do
			local col, row = (i - 1) % 2, (i - 1) // 2
			local drive = profile.rack[i]
			local owned = i <= profile.rackSlots
			local c = card(
				8 + col * 500,
				4 + row * 242,
				486,
				228,
				i + 60,
				if drive then P.night elseif owned then P.manila else Color3.fromRGB(196, 178, 150)
			)
			local reel = Cut.picture(c, "bigReel", 190, 190, {
				{ oval = { 93, 93, 89, 89 }, color = Color3.new(1, 1, 1), shadow = 3, grain = 1 },
				{ oval = { 93, 43, 21, 21 }, color = P.ink },
				{ oval = { 50, 118, 21, 21 }, color = P.ink },
				{ oval = { 136, 118, 21, 21 }, color = P.ink },
				{ oval = { 93, 93, 10, 10 }, color = P.ink },
			})
			reel.Position = UDim2.fromOffset(16, 18)
			reel.ImageColor3 = if drive then P.ochre else Color3.fromRGB(214, 190, 150)
			reel.ImageTransparency = if owned then 0 else 0.55
			if drive then
				local left = drive.readyAt - profile.now
				Cut.head(c, "REEL " .. string.rep("I", drive.tier), 26, P.ivory, { x = 226, y = 20, w = 240, h = 36 })
				if left <= 0 then
					ready += 1
					local s = Cut.stamp(c, "DECODED", 36, P.ochre, 210, -5)
					s.Position = UDim2.fromOffset(230, 66)
				else
					local l = Cut.head(c, "", 50, P.ochre, { x = 226, y = 58, w = 250, h = 66 })
					countdown(l, left, "")
				end
				reel.Name = "Turning"
				local odds = math.floor(Config.Economy.DecryptOutfitChance * drive.tier / 2 * 100 + 0.5)
				Cut.typed(
					c,
					string.format(
						"%s cred inside, and a %d%% chance of a disguise",
						commas(Config.Economy.DecryptCred[drive.tier]),
						odds
					),
					20,
					P.ivory,
					{ x = 226, y = 130, w = 244, h = 82, wrap = true, top = true }
				)
			elseif owned then
				Cut.head(c, "EMPTY SPOOL", 36, FADED, { x = 226, y = 44, w = 250, h = 48 })
				Cut.typed(
					c,
					"A heist often turns up a reel. It lands here.",
					21,
					FADED,
					{ x = 226, y = 98, w = 240, h = 90, wrap = true, top = true }
				)
			else
				Cut.icon(c, "lock-closed", 62, FADED, 80, 80)
				Cut.head(c, "LOCKED", 36, FADED, { x = 226, y = 36, w = 250, h = 48 })
				if i == profile.rackSlots + 1 then
					local cost = Config.Economy.ExtraRackSlotCost
					press(c, commas(cost) .. " CRED", 224, 122, 236, P.teal, profile.cred >= cost, function()
						cb.onMeta({ action = "buyRackSlot" })
					end)
				end
			end
		end
		local y = 4 + math.ceil(Config.Economy.MaxRackSlots / 2) * 242
		press(
			body,
			if ready > 0 then "OPEN " .. ready .. (if ready > 1 then " REELS" else " REEL") else "NOTHING DECODED YET",
			8,
			y + 4,
			986,
			P.burgundy,
			ready > 0,
			function()
				cb.onMeta({ action = "collectDrives" })
				Sfx.play("reward")
			end
		).gui.ZIndex =
			5
		return y + 64
	end

	local AgentLooks = { quill = "trench", lark = "noir", moth = nil :: string? }
	function pages.Agents(): number
		for i, a in Config.Agents do
			local unlocked = profile.rank >= a.unlockRank and profile.accountDay >= a.unlockDay
			local c = card(8 + (i - 1) * 332, 6, 318, 540, i + 80)
			swatch(
				c,
				292,
				300,
				if unlocked then ({ P.burgundy, P.teal, P.night })[i] else Color3.fromRGB(150, 132, 108),
				11,
				12
			)
			local item = Looks.catalogItem((AgentLooks :: any)[a.id] or "")
				or Looks.Catalog[math.min(#Looks.Catalog, i * 3)]
			local v = picture(c, item.look, {
				yaw = 205,
				pitch = 3,
				zoom = 1.2,
				tint = if unlocked then nil else Color3.new(0.06, 0.05, 0.07),
			})
			v.Size = UDim2.fromOffset(292, 294)
			v.Position = UDim2.fromOffset(11, 14)
			Cut.head(c, string.upper(a.name), 40, P.ink, { x = 20, y = 316, w = 280, h = 54 })
			Cut.typed(c, a.blurb, 20, FADED, { x = 21, y = 370, w = 276, h = 80, wrap = true, top = true })
			if profile.agent == a.id then
				local s = Cut.stamp(c, "ON DUTY", 32, P.teal, 180, -5)
				s.Position = UDim2.fromOffset(64, 456)
			elseif unlocked then
				press(
					c,
					"SEND " .. string.upper(string.match(a.name, "%a+$") or a.name),
					44,
					456,
					228,
					P.burgundy,
					true,
					function()
						cb.onMeta({ action = "selectAgent", agentId = a.id })
					end
				)
			else
				Cut.icon(c, "lock-closed", 30, FADED, 24, 466)
				Cut.head(
					c,
					if profile.rank < a.unlockRank then "AT RANK " .. a.unlockRank else "ON DAY " .. a.unlockDay,
					28,
					FADED,
					{ x = 66, y = 458, w = 230, h = 46 }
				)
			end
		end
		return 560
	end

	function pages.Missions(): number
		for i, map in Maps.List do
			local unlocked = profile.accountDay >= map.unlockDay
			local c = card(8 + (i - 1) * 498, 4, 484, 330, i + 90)
			local night = i % 2 == 0
			local art = Cut.picture(
				c,
				"postcard" .. i,
				456,
				180,
				if night
					then {
						{ poly = Cut.outline(2, 2, 450, 172, 5, 6, 1), color = P.night },
						{ oval = { 350, 52, 28, 28 }, color = P.ivory },
						{ poly = { 60, 172, 78, 96, 214, 92, 232, 172 }, color = P.teal, shadow = 4 },
						{ oval = { 146, 94, 66, 50 }, color = P.teal },
						{ poly = { 140, 88, 236, 18, 254, 40, 166, 110 }, color = P.ochre, shadow = 4 },
						{ poly = { 0, 150, 456, 140, 452, 174, 4, 174 }, color = P.ink },
					} :: { Cut.Layer }
					else {
						{ poly = Cut.outline(2, 2, 450, 172, 6, 6, 1), color = P.burgundy },
						{ poly = { 70, 60, 228, 14, 386, 58, 380, 76, 76, 76 }, color = P.ivory, shadow = 4 },
						{ poly = { 88, 78, 116, 78, 114, 150, 90, 150 }, color = P.ochre },
						{ poly = { 148, 78, 176, 78, 174, 150, 150, 150 }, color = P.ochre },
						{ poly = { 212, 78, 244, 78, 242, 150, 214, 150 }, color = P.ink },
						{ poly = { 282, 78, 310, 78, 308, 150, 284, 150 }, color = P.ochre },
						{ poly = { 342, 78, 370, 78, 368, 150, 344, 150 }, color = P.ochre },
						{ poly = { 4, 146, 452, 150, 450, 174, 4, 174 }, color = P.ink, shadow = 3 },
					} :: { Cut.Layer }
			)
			art.Position = UDim2.fromOffset(12, 12)
			if not unlocked then
				art.ImageColor3 = Color3.fromRGB(110, 100, 100)
			end
			Cut.head(c, string.upper(map.name), 32, P.ink, { x = 20, y = 194, w = 300, h = 44 })
			Cut.typed(c, map.blurb, 18, FADED, { x = 21, y = 236, w = 290, h = 76, wrap = true, top = true })
			if unlocked then
				press(c, "GO HERE", 326, 246, 138, P.teal, true, function()
					cb.onMeta({ action = "selectMap", mapId = map.id })
				end)
			else
				Cut.icon(c, "lock-closed", 28, FADED, 330, 256)
				Cut.head(c, "DAY " .. map.unlockDay, 28, FADED, { x = 366, y = 248, w = 100, h = 44 })
			end
		end
		local w = profile.weekly
		local c = card(8, 348, 620, 206, 97, P.manila)
		Cut.head(c, "THIS WEEK'S CLIENT", 24, P.burgundy, { x = 24, y = 10, w = 320, h = 36 })
		countdown(
			Cut.typed(c, "", 19, FADED, { x = 330, y = 12, w = 264, h = 34, align = RIGHT }),
			w.left,
			"Leaves in "
		)
		Cut.head(c, string.upper(w.name), 31, P.ink, { x = 24, y = 46, w = 570, h = 46 })
		local bar = Cut.box(c, 380, 26, 24, 110)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = P.ink
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = P.ochre
		f.Size = UDim2.fromScale(math.clamp(w.progress / w.target, 0, 1), 1)
		f.Parent = bar
		Cut.head(
			c,
			string.format("%d of %d", math.min(w.progress, w.target), w.target),
			24,
			P.ink,
			{ x = 24, y = 142, w = 200, h = 38 }
		)
		Cut.typed(c, "Pays " .. commas(w.cred) .. " cred", 21, P.burgundy, { x = 200, y = 144, w = 220, h = 36 })
		if w.claimed then
			Cut.stamp(c, "PAID", 36, P.red, 130, -8).Position = UDim2.fromOffset(452, 112)
		else
			press(c, "GET PAID", 428, 116, 168, P.burgundy, w.progress >= w.target, function()
				cb.onMeta({ action = "claimWeekly" })
				Sfx.play("reward")
			end)
		end
		local g = card(642, 348, 346, 206, 98, P.ink)
		Cut.icon(g, "music-note", 40, P.ochre, 22, 22)
		Cut.head(g, "GALA NIGHT", 32, P.ivory, { x = 76, y = 14, w = 250, h = 52 })
		local l = Cut.head(g, "", 46, P.ochre, { x = 24, y = 66, w = 300, h = 64 })
		countdown(l, if profile.gala then profile.galaLeft else profile.galaIn, "")
		Cut.typed(
			g,
			if profile.gala then "On now: rare looks come 3x as often" else "until rare looks come 3x as often",
			19,
			P.ivory,
			{
				x = 24,
				y = 132,
				w = 300,
				h = 56,
				wrap = true,
				top = true,
			}
		)
		return 566
	end

	function pages.Trade(): number
		if not (trade and trade.active) then
			local own = Looks.catalogItem("trench")
			for _, o in profile.outfits do
				if o.uid == profile.equipped then
					own = Looks.catalogItem(o.base) or own
				end
			end
			local his = Looks.catalogItem("noir") or own
			-- Two strangers on two coloured sheets, eyeing each other's coat.
			for side, look in { own, his } do
				local mine = side == 1
				local c = card(if mine then 8 else 698, 4, 300, 556, side + 30, if mine then P.teal else P.burgundy)
				if look then
					local v = picture(c, look.look, { yaw = if mine then 222 else 138, pitch = 3, zoom = 1.12 })
					v.Size = UDim2.fromOffset(292, 480)
					v.Position = UDim2.fromOffset(2, 0)
				end
				Cut.head(
					c,
					if mine then "YOU" else "THE FENCE",
					38,
					P.ivory,
					{ x = 0, y = 486, w = 294, h = 52, align = Enum.TextXAlignment.Center }
				)
			end
			Cut.icon(body, "two-arrows-switch-right", 120, P.burgundy, 443, 26).ZIndex = 6
			Cut.head(
				body,
				"A COAT FOR A COAT",
				40,
				P.ink,
				{ x = 318, y = 166, w = 370, h = 56, align = Enum.TextXAlignment.Center }
			).ZIndex =
				6
			Cut.typed(
				body,
				"Put up any disguise you own and he puts up one of his. You both lock, you both shake. Nothing moves until then.",
				23,
				FADED,
				{ x = 334, y = 236, w = 344, h = 190, wrap = true, top = true }
			).ZIndex =
				6
			press(body, "SIT DOWN", 338, 452, 330, P.burgundy, true, function()
				cb.onTrade({ action = "startFence" })
			end).gui.ZIndex =
				6
			return 562
		end
		local function side(x: number, name: string, uids: { any }, locked: boolean, ok: boolean, mine: boolean)
			local c = card(x, 4, 486, 220, if mine then 24 else 25, if mine then P.teal else P.burgundy)
			Cut.head(c, string.upper(name), 28, P.ivory, { x = 20, y = 8, w = 300, h = 42 })
			Cut.typed(
				c,
				if ok then "Confirmed" elseif locked then "Locked" else "Choosing",
				20,
				P.ochre,
				{ x = 300, y = 10, w = 160, h = 38, align = RIGHT }
			)
			for k = 1, 4 do
				local slot = swatch(c, 104, 146, if mine then P.deepTeal else P.wine, 18 + (k - 1) * 112, 56)
				local uid = uids[k]
				if uid ~= nil then
					local id = if type(uid) == "table" then uid.uid else uid
					for _, list in { profile.outfits, trade.otherOutfits or {} } do
						for _, o in list do
							if o.uid == id then
								local item = Looks.catalogItem(o.base)
								if item then
									picture(slot, item.look, { yaw = 200, pitch = 4, zoom = 1.1 }, o.mutation)
								end
								break
							end
						end
					end
				end
			end
		end
		side(8, "You give", trade.myOffer, trade.myLocked, trade.myConfirmed, true)
		side(504, trade.partnerName or "Fence", trade.otherOffer, trade.otherLocked, trade.otherConfirmed, false)
		press(body, "WALK AWAY", 8, 236, 220, P.ink, true, function()
			cb.onTrade({ action = "cancel" })
		end).gui.ZIndex =
			5
		press(
			body,
			if trade.myLocked then "LOCKED" else "LOCK OFFER",
			500,
			236,
			230,
			P.burgundy,
			not trade.myLocked,
			function()
				cb.onTrade({ action = "lock" })
			end
		).gui.ZIndex =
			5
		press(
			body,
			"SHAKE HANDS",
			744,
			236,
			246,
			P.teal,
			trade.myLocked and trade.otherLocked and not trade.myConfirmed,
			function()
				cb.onTrade({ action = "confirm" })
			end
		).gui.ZIndex =
			5
		local n = 0
		for i, o in profile.outfits do
			if o.base ~= "trench" and o.base ~= "noir" then
				local col, row = n % 4, n // 4
				n += 1
				local c = outfitCard(8 + col * 248, 304 + row * 344, i, o.base, o.mutation)
				local at = table.find(trade.myOffer, o.uid)
				press(
					c,
					if at then "TAKE BACK" else "OFFER",
					28,
					258,
					176,
					if at then P.red else P.night,
					true,
					function()
						local offer = table.clone(trade.myOffer)
						local found = table.find(offer, o.uid)
						if found then
							table.remove(offer, found)
						else
							table.insert(offer, o.uid)
						end
						cb.onTrade({ action = "setOffer", uids = offer })
					end
				)
			end
		end
		if n == 0 then
			Cut.typed(
				body,
				"Your two starter coats are not for sale. Buy or steal a disguise first.",
				21,
				FADED,
				{ x = 20, y = 330, w = 960, h = 40 }
			).ZIndex =
				6
		end
		return 304 + math.ceil(n / 4) * 344 + 60
	end

	local ProductIcons: { [string]: string } = {
		noir_pack = "hat-fedora",
		gilded_dart = "crosshairs",
		neon_wire = "lightning-bolt",
		rack_pass = "floppy-disk",
	}
	function pages.Shop(): number
		for i, product in Config.Monetization.Products do
			local col, row = (i - 1) % 2, (i - 1) // 2
			local c = card(8 + col * 498, 6 + row * 264, 484, 248, i + 110)
			swatch(c, 150, 214, ({ P.burgundy, P.ochre, P.teal, P.night })[(i - 1) % 4 + 1], 14, 12)
			Cut.icon(c, ProductIcons[product.id] or "star", 88, P.ivory, 44, 70)
			Cut.head(
				c,
				string.upper(product.name),
				31,
				P.ink,
				{ x = 184, y = 18, w = 284, h = 88, wrap = true, top = true }
			)
			Cut.typed(c, "Studio test: no charge", 18, FADED, { x = 185, y = 108, w = 280, h = 30 })
			if table.find(profile.purchases, product.id) then
				Cut.stamp(c, "YOURS", 34, P.teal, 150, -6).Position = UDim2.fromOffset(200, 162)
			else
				local b = press(c, tostring(product.robux), 186, 164, 190, P.teal, true, function()
					cb.onMeta({ action = "stubPurchase", productId = product.id })
				end)
				Icons.make(b.gui, "robux", 26, P.ivory).Position = UDim2.fromOffset(34, 13)
			end
		end
		return 540
	end

	-------------------------------------------------------------- render
	local function sign(): string
		local parts: { string } = {
			active,
			tostring(profile.cred),
			tostring(profile.equipped),
			tostring(profile.rank),
			tostring(profile.agent),
		}
		for _, o in profile.outfits do
			table.insert(parts, o.uid .. (o.mutation or ""))
		end
		table.insert(parts, #profile.rack .. ":" .. profile.rackSlots)
		for _, d in profile.rack do
			table.insert(parts, tostring(d.readyAt <= profile.now))
		end
		table.insert(parts, profile.merchant.index .. ":" .. #profile.merchant.bought)
		table.insert(
			parts,
			profile.weekly.progress .. tostring(profile.weekly.claimed) .. tostring(profile.gala) .. profile.accountDay
		)
		table.insert(parts, tostring(#profile.purchases))
		if active == "Trade" and trade then
			table.insert(
				parts,
				tostring(trade.active)
					.. tostring(trade.myLocked)
					.. tostring(trade.otherLocked)
					.. tostring(trade.myConfirmed)
			)
			table.insert(parts, #trade.myOffer .. ":" .. #trade.otherOffer .. (trade.myOffer[1] or ""))
		end
		return table.concat(parts, "|")
	end

	render = function()
		if not profile or not open then
			return
		end
		local now = sign()
		if now == signature then
			return
		end
		local turned = signature == ""
		signature = now
		for _, c in body:GetChildren() do
			c:Destroy()
		end
		table.clear(clocks)
		local color = P.burgundy
		for i, t in Tabs do
			local b = tabButtons[t[1]]
			local on = t[1] == active
			b.ImageColor3 = if on then P.ivory else (t[3] :: Color3):Lerp(P.ink, 0.12)
			b.ZIndex = if on then 4 else 1
			for _, l in b:GetChildren() do
				if l:IsA("TextLabel") then
					l.TextColor3 = if on then P.burgundy else P.ivory
				end
			end
			Motion.spring(b, { Position = UDim2.fromOffset(14 + (i - 1) * 150, if on then -4 else 4) }, 6, 0.7)
			if on then
				color = t[3]
				heading.Text = string.upper(t[1])
				subhead.Text = t[4]
			end
		end
		if color == P.ochre then
			color = P.brass
		end
		Motion.tween(back, 0.3, { BackgroundColor3 = color })
		Motion.tween(blade, 0.3, { ImageColor3 = color:Lerp(P.ink, 0.45) })
		local h = pages[active]()
		body.CanvasSize = UDim2.fromOffset(0, h)
		if turned then
			body.CanvasPosition = Vector2.zero
			body.Position = UDim2.fromOffset(36, 180)
			Motion.spring(body, { Position = UDim2.fromOffset(36, 152) }, 4.5, 0.75)
			local n = 0
			for _, c in body:GetChildren() do
				if c:IsA("GuiObject") and n < 10 then
					n += 1
					local s = Motion.scaleOf(c)
					s.Scale = 0.86
					task.delay(n * 0.03, function()
						Motion.spring(s, { Scale = 1 }, 6, 0.6)
					end)
				end
			end
		end

		-- You.
		rankLine.Text = "RANK " .. profile.rank
		titleLine.Text = profile.title or ""
		Motion.tween(railFill, 0.5, { Size = UDim2.fromScale(math.clamp(profile.progress or 0, 0, 1), 1) })
		nextLine.Text = if profile.nextUnlock then "Next: " .. profile.nextUnlock.name else "Every tool unlocked"
		if lastCred ~= profile.cred then
			Motion.count(cred, lastCred or 0, profile.cred, 0.5, commas)
			if lastCred then
				Motion.pop(purse, 0.2)
			end
			lastCred = profile.cred
		end
		for _, o in profile.outfits do
			if o.uid == profile.equipped then
				local item = Looks.catalogItem(o.base)
				local key = o.uid
				if item and key ~= shownLook then
					shownLook = key
					figure:ClearAllChildren()
					local v = picture(figure, item.look, { yaw = 205, pitch = 3, zoom = 1.12, spin = 0 }, o.mutation)
					v.ZIndex = 3
					Motion.pop(figure, 0.12)
					Sfx.play("paper")
				end
			end
		end
	end

	-------------------------------------------------------------- outside
	local self = {}
	function self.isOpen(): boolean
		return open
	end
	function self.toggle()
		open = not open
		if open then
			gui.Enabled = true
			signature = ""
			render()
			Sfx.play("open")
			back.Position = UDim2.fromScale(0, 0)
			spread.Position = UDim2.fromScale(0.5, 0.5)
			folder.Position = UDim2.fromOffset(1700, 180)
			folder.Rotation = 9
			Motion.spring(folder, { Position = UDim2.fromOffset(500, 104), Rotation = 0 }, 3.6, 0.8)
			you.Position = UDim2.fromOffset(-560, 0)
			Motion.spring(you, { Position = UDim2.fromOffset(20, 0) }, 3.6, 0.8)
			back.BackgroundTransparency = 1
			Motion.tween(back, 0.14, { BackgroundTransparency = 0 })
			cb.onChange()
		else
			Sfx.play("paperAway")
			Motion.tween(back, 0.16, { Position = UDim2.fromScale(0, -1.05) })
			cb.onChange()
			task.delay(0.18, function()
				if not open then
					gui.Enabled = false
				end
			end)
		end
	end
	shut.gui.Activated:Connect(function()
		if open then
			self.toggle()
		end
	end)
	-- Returns whether anything in here is waiting for the player.
	function self.profile(p: any): boolean
		profile = p
		profileAt = os.clock()
		render()
		for _, d in p.rack do
			if d.readyAt <= p.now then
				return true
			end
		end
		return p.weekly.progress >= p.weekly.target and not p.weekly.claimed
	end
	function self.trade(t: any)
		local was = trade and trade.active
		trade = t
		if t.active and not was and active ~= "Trade" then
			active = "Trade"
			signature = ""
		end
		render()
	end
	function self.show(tab: string)
		active = tab
		signature = ""
		if open then
			render()
		else
			self.toggle()
		end
	end
	task.spawn(function()
		while gui.Parent do
			task.wait(0.25)
			if open then
				local now = os.clock()
				for _, c in clocks do
					c.label.Text = c.before .. when(c.at - now)
				end
				rays.Rotation += 2.5
				for _, d in body:GetDescendants() do
					if d.Name == "Turning" then
						(d :: ImageLabel).Rotation += 14
					end
				end
			end
		end
	end)
	return self
end

function Menu.create(cb: Callbacks): any
	local built: any = nil
	local pendingProfile: any = nil
	local pendingTrade: any = nil

	local function ensure(): any
		if not built then
			built = buildMenu(cb)
			if pendingProfile then
				built.profile(pendingProfile)
			end
			if pendingTrade then
				built.trade(pendingTrade)
			end
		end
		return built
	end

	local proxy = {}
	function proxy.isOpen(): boolean
		return if built then built.isOpen() else false
	end
	function proxy.toggle()
		ensure().toggle()
	end
	function proxy.show(tab: string)
		ensure().show(tab)
	end
	function proxy.profile(p: any): boolean
		pendingProfile = p
		if built then
			return built.profile(p)
		end
		for _, d in p.rack do
			if d.readyAt <= p.now then
				return true
			end
		end
		return p.weekly.progress >= p.weekly.target and not p.weekly.claimed
	end
	function proxy.trade(t: any)
		pendingTrade = t
		if built then
			built.trade(t)
		end
	end
	return proxy
end

return Menu
