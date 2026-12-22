--!strict
-- Shipyard: your own ship on a blueprint. Pick a part tag, see it bolted on, read what changes, build it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Sim.Economy)
local Intent = (ReplicatedStorage:WaitForChild("Remotes", 10) :: Instance):WaitForChild("Intent", 10) :: RemoteEvent
local Art = require(script.Parent.Parent.Art)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Paint = require(script.Parent.Parent.Kit.Paint)
local Sfx = require(script.Parent.Parent.Kit.Sfx)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local ShipView = require(script.Parent.ShipView)

local C = Color3.fromRGB
local V = Vector3.new
local Shipyard = {}

local BLUE_W, BLUE_H = 930, 640
local CARD_W = 490

type Part = {
	kind: string,
	word: string,
	icon: string,
	at: Vector2, -- tag centre on the paper
	stats: { { any } },
}
local PARTS: { Part } = {
	{
		kind = "Rig",
		word = "Rigging",
		icon = "flag",
		at = Vector2.new(132, 196),
		stats = {
			{ "turn", "Turning", 1, "" },
			{ "climb", "Climb", 1, "" },
			{ "maxAlt", "Highest flight", 1, "" },
			{ "gustResist", "Gust grip", 100, "%" },
		},
	},
	{
		kind = "Engine",
		word = "Engine",
		icon = "flame",
		at = Vector2.new(132, 470),
		stats = { { "speed", "Top speed", 1, "" }, { "accel", "Push", 1, "" } },
	},
	{
		kind = "Winch",
		word = "Winch",
		icon = "chain-link",
		at = Vector2.new(798, 196),
		stats = { { "range", "Reach", 1, "" }, { "reel", "Reel speed", 1, "" } },
	},
	{
		kind = "Hull",
		word = "Hull",
		icon = "cube",
		at = Vector2.new(798, 470),
		stats = { { "hp", "Strength", 1, "" }, { "cargo", "Crates carried", 1, "" }, { "length", "Length", 1, "" } },
	},
	{
		kind = "Cannons",
		word = "Cannons",
		icon = "crosshairs",
		at = Vector2.new(465, 578),
		stats = { { "mounts", "Guns", 1, "" }, { "damage", "Shot power", 1, "" } },
	},
}

local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII" }

local function spot(kind: string, l: number, b: number): Vector3
	if kind == "Hull" then
		return V(b * 0.46, -0.6, l * 0.04)
	elseif kind == "Rig" then
		return V(0, 8.6 + b * 0.62, -l * 0.13)
	elseif kind == "Engine" then
		return V(0, 0, l * 0.5)
	elseif kind == "Cannons" then
		return V(b * 0.42, 3, -l * 0.08)
	end
	return V(0, 2.6, -l * 0.42)
end

-- yaw, pitch, zoom, focus height, focus along the keel (-1 bow .. 1 stern)
local POSES: { [string]: { number } } = {
	Rig = { 62, 5, 1.02, 7.5, -0.06 },
	Engine = { 34, 10, 1.2, 5, 0.14 },
	Winch = { 128, 14, 1.2, 5, -0.16 },
	Hull = { 76, 3, 1.1, 5, 0 },
	Cannons = { 96, 12, 1.15, 5, 0 },
}

local grid: Content? = nil
function Shipyard.paper(parent: Instance, w: number, h: number): ImageLabel
	local plate = Paint.plate({
		w = 420,
		h = 300,
		look = "paper",
		shape = "torn",
		color = C(44, 104, 122),
		color2 = C(26, 72, 94),
		edge = C(206, 226, 214),
		border = 2,
		bevel = 0.2,
		grain = 0.5,
		wear = 0.5,
		shadow = 12,
		rough = 0.6,
		seed = 71,
	})
	local paper = Instance.new("ImageLabel")
	paper.Name = "Blueprint"
	Paint.apply(paper, plate)
	paper.Size = UDim2.fromOffset(w + plate.pad * 2, h + plate.pad * 2)
	paper.Position = UDim2.fromOffset(-plate.pad, -plate.pad)
	paper.Parent = parent
	if not grid then
		grid = Paint.image(120, 120, function(x, y)
			local function line(v: number, step: number, width: number): number
				local d = math.abs((v + step / 2) % step - step / 2)
				return 1 - Paint.smooth(width * 0.4, width, d)
			end
			local fine = math.max(line(x, 24, 1), line(y, 24, 1)) * 0.13
			local bold = math.max(line(x, 120, 1.6), line(y, 120, 1.6)) * 0.3
			return 0.86, 0.97, 0.95, math.max(fine, bold)
		end)
	end
	local lines = Instance.new("ImageLabel")
	lines.BackgroundTransparency = 1
	lines.Size = UDim2.fromOffset(w - 36, h - 36)
	lines.Position = UDim2.fromOffset(plate.pad + 18, plate.pad + 18)
	lines.ScaleType = Enum.ScaleType.Tile
	lines.TileSize = UDim2.fromOffset(120, 120)
	if grid then
		lines.ImageContent = grid
	end
	lines.Parent = paper
	-- Drafting circles, the mark of a compass left on the page.
	for _, r in { 250, 200 } do
		local ring = Look.box(paper, r * 2, r * 2, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = ring
		local s = Instance.new("UIStroke")
		s.Color = C(214, 240, 232)
		s.Transparency = 0.72
		s.Thickness = if r == 250 then 2 else 1.2
		s.Parent = ring
	end
	return paper
end

type Tag = {
	part: Part,
	face: ImageButton,
	name: TextLabel,
	pips: { Frame },
	dot: ImageLabel,
	line: Frame,
	knob: Frame,
	home: Vector2,
}

-- The first part, in the order the yard shows them, that this captain could buy and fit right now.
function Shipyard.fits(s: any): string?
	if type(s) ~= "table" or type(s.wallet) ~= "table" or type(s.owned) ~= "table" then
		return nil
	end
	for _, kind in Config.ModuleKinds :: { string } do
		local up = (Config.Ship :: any)[kind][(tonumber(s.owned[kind]) or 1) + 1]
		if up and up.rank <= (tonumber(s.rank) or 1) then
			local can = true
			for item, cost in up.cost do
				can = can and (tonumber(s.wallet[item]) or 0) >= cost
			end
			if can then
				return up.name
			end
		end
	end
	return nil
end

function Shipyard.make(frame: Frame): any
	local state: any = nil
	local chosen = PARTS[2]
	local pick: { [string]: number } = {}
	local tags: { Tag } = {}
	local shownKey = ""
	local waiting: string? = nil

	local paper = Shipyard.paper(frame, BLUE_W, BLUE_H)
	paper.ZIndex = 1
	local stageBox = Look.box(frame, BLUE_W, BLUE_H)
	stageBox.ZIndex = 2
	local view: any
	local shipName = Look.title(frame, "", 46, C(240, 250, 240))
	Look.at(shipName, 40, 22, 560, 56)
	shipName.ZIndex = 4
	local shipLine = Look.text(frame, "", 19, C(190, 224, 220))
	Look.at(shipLine, 42, 74, 560, 26)
	shipLine.ZIndex = 4

	-- The part card.
	local card = Look.box(frame, CARD_W, BLUE_H, UDim2.fromOffset(950, 0))
	card.ZIndex = 3
	Look.panel(card, "note", CARD_W, BLUE_H).ZIndex = 1
	local body = Look.box(card, CARD_W, BLUE_H)
	body.ZIndex = 2
	local kindIcon = Icons.make(body, "flame", 24, Art.Copper)
	kindIcon.Position = UDim2.fromOffset(34, 28)
	local kindWord = Look.text(body, "", 20, Art.Copper, true)
	Look.at(kindWord, 66, 26, 300, 28)
	local title = Look.title(body, "", 44, Art.Ink)
	Look.at(title, 32, 52, 430, 54)
	local blurb = Look.text(body, "", 20, Art.InkSoft)
	Look.at(blurb, 34, 106, 424, 28)
	local statBox = Look.box(body, CARD_W, 232, UDim2.fromOffset(0, 150))
	local stepBox = Look.box(body, CARD_W, 76, UDim2.fromOffset(0, 388))
	local priceBox = Look.box(body, CARD_W, 50, UDim2.fromOffset(0, 482))
	local buy: Look.Button

	local function levelOf(kind: string, which: string): number
		return (state and state[which] and tonumber(state[which][kind])) or 1
	end

	local function preview()
		if not state or not view then
			return
		end
		local loadout: { [string]: number } = {}
		for _, p in PARTS do
			loadout[p.kind] = levelOf(p.kind, "loadout")
		end
		loadout[chosen.kind] = pick[chosen.kind] or loadout[chosen.kind]
		local style = state.style or { hull = 1, sail = 1 }
		local key = string.format(
			"%d%d%d%d%d_%d_%d",
			loadout.Hull,
			loadout.Rig,
			loadout.Engine,
			loadout.Cannons,
			loadout.Winch,
			style.hull,
			style.sail
		)
		if key ~= shownKey then
			shownKey = key
			view.set(loadout, style.hull, style.sail, function()
				view.kick()
			end)
		end
		local pose = POSES[chosen.kind]
		local hull = (Config.Ship :: any).Hull[loadout.Hull]
		view.pose(pose[1], pose[2], pose[3], V(0, pose[4] * hull.beam / 12, pose[5] * hull.length))
	end

	local function drawStats(spec: any, fitted: any, isFitted: boolean)
		statBox:ClearAllChildren()
		for i, s in chosen.stats do
			local key, word, mul, unit = s[1], s[2], s[3], s[4]
			local y = (i - 1) * 56
			local best = 0
			for _, l in (Config.Ship :: any)[chosen.kind] do
				best = math.max(best, tonumber(l[key]) or 0)
			end
			local now, nextUp = tonumber(fitted[key]) or 0, tonumber(spec[key]) or 0
			local l = Look.text(statBox, word, 19, Art.InkSoft, true)
			Look.at(l, 34, y, 200, 26)
			local function num(n: number): string
				local v = n * mul
				return (if v == math.floor(v) then tostring(math.floor(v)) else string.format("%.1f", v)) .. unit
			end
			local value = Look.text(statBox, num(nextUp), 26, Art.Ink, true)
			Look.at(value, 300, y - 3, 156, 30)
			Look.right(value)
			if not isFitted and nextUp ~= now then
				local up = nextUp > now
				value.TextColor3 = if up then C(52, 124, 84) else Art.Red
				local old = Look.text(statBox, num(now), 19, Art.InkSoft, true)
				local w = #value.Text * 15 + 34
				Look.at(old, 300, y, 156 - w, 26)
				Look.right(old)
				local arrow = Icons.make(statBox, "arrow-large-right", 17, value.TextColor3)
				arrow.Position = UDim2.fromOffset(456 - w + 8, y + 4)
			end
			local groove = Look.panel(statBox, "groove", 422, 16, UDim2.fromOffset(34, y + 29))
			groove.ZIndex = 1
			local function fill(k: number, color: Color3, z: number): Frame
				local f = Instance.new("Frame")
				f.BorderSizePixel = 0
				f.BackgroundColor3 = color
				f.Position = UDim2.fromOffset(38, y + 33)
				f.Size = UDim2.fromOffset(414 * k, 8)
				f.ZIndex = z
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(1, 0)
				c.Parent = f
				f.Parent = statBox
				return f
			end
			local a, b = now / math.max(best, 0.001), nextUp / math.max(best, 0.001)
			if isFitted then
				fill(b, Art.Brass, 3)
			else
				fill(math.min(a, b), Art.Brass, 3)
				local gain = fill(math.min(a, b), if b >= a then C(98, 190, 128) else Art.Red, 2)
				Motion.spring(gain, { Size = UDim2.fromOffset(414 * math.max(a, b), 8) }, 3, 0.7)
			end
		end
	end

	local drawCard: () -> ()

	local function drawSteps()
		stepBox:ClearAllChildren()
		local list = (Config.Ship :: any)[chosen.kind]
		local owned, fitted = levelOf(chosen.kind, "owned"), levelOf(chosen.kind, "loadout")
		local rail = Look.panel(stepBox, "groove", 380, 14, UDim2.fromOffset(CARD_W / 2, 34), Vector2.new(0.5, 0.5))
		rail.ZIndex = 1
		for i = 1, #list do
			local on = i == pick[chosen.kind]
			local kind: Look.Kind = if i <= owned then "brass" elseif i == owned + 1 then "sail" else "off"
			local b = Look.button(stepBox, {
				name = "Step" .. i,
				text = ROMAN[i] or tostring(i),
				w = if on then 66 else 54,
				h = if on then 66 else 54,
				kind = kind,
				size = 23,
				pos = UDim2.fromOffset(CARD_W / 2 + (i - (#list + 1) / 2) * 84, 34),
				anchor = Vector2.new(0.5, 0.5),
				click = function()
					pick[chosen.kind] = i
					drawCard()
					preview()
				end,
			})
			b.face.ZIndex = 3
			b.label.FontFace = Art.Display
			if i == fitted then
				local tick = Icons.make(b.face, "check-large", 20, C(52, 124, 84))
				tick.AnchorPoint = Vector2.new(0.5, 0.5)
				tick.Position = UDim2.new(1, -14, 0, 14)
				tick.ZIndex = 5
				Look.rim(tick, Art.Cream, 3)
			end
			if on then
				local ring = Instance.new("UIStroke")
				ring.Color = Art.Red
				ring.Thickness = 3
				local halo = Look.box(b.face, 72, 72, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(0, 18)
				round.Parent = halo
				ring.Parent = halo
			end
		end
	end

	local function cardKey(): string
		local parts = { chosen.kind, tostring(pick[chosen.kind]) }
		for _, p in PARTS do
			table.insert(parts, levelOf(p.kind, "owned") .. ":" .. levelOf(p.kind, "loadout"))
		end
		for _, item in { "gleam", table.unpack(Goods.Order) } do
			table.insert(parts, tostring(state.wallet[item]))
		end
		table.insert(parts, tostring(state.rank))
		return table.concat(parts, "|")
	end
	local lastCard = ""

	drawCard = function()
		if not state then
			return
		end
		local key = cardKey()
		if key == lastCard then
			return
		end
		lastCard = key
		local kind = chosen.kind
		local list = (Config.Ship :: any)[kind]
		local level = pick[kind]
		local owned, fitted = levelOf(kind, "owned"), levelOf(kind, "loadout")
		local spec = list[level]
		Icons.set(kindIcon, chosen.icon)
		kindWord.Text = chosen.word
		title.Text = spec.name
		title.TextSize = if #spec.name > 17 then 38 else 44
		blurb.Text = spec.blurb
		drawStats(spec, list[fitted], level == fitted)
		drawSteps()
		priceBox:ClearAllChildren()
		if level > owned then
			local x = 34
			local missing: string? = nil
			local items: { string } = {}
			for _, item in { "gleam", table.unpack(Goods.Order) } do
				if spec.cost[item] then
					table.insert(items, item)
				end
			end
			for _, item in items do
				local have = tonumber(state.wallet[item]) or 0
				local w = Goods.price(priceBox, item, spec.cost[item], have, x, 4, if #items > 3 then 34 else 42)
				if have < spec.cost[item] and not missing then
					missing = Goods.name(item, Config.MaterialNames):lower()
				end
				x += w + 10
			end
			if level > owned + 1 then
				buy.set("Build " .. list[owned + 1].name .. " first", "off", false)
			elseif spec.rank > (tonumber(state.rank) or 1) then
				local short = Economy.totalXpForRank(Config.Economy, spec.rank) - (tonumber(state.xp) or 0)
				buy.set(string.format("Bank %d more gleam to open", math.max(1, math.ceil(short))), "off", false)
			elseif missing then
				buy.set("Bring home more " .. missing, "off", false)
			else
				buy.set("Build it", "go", true)
			end
		elseif level == fitted then
			buy.set("On your ship", "off", false)
		else
			buy.set("Fit it", "calm", true)
		end
	end

	buy = Look.button(card, {
		name = "BuildPart",
		text = "Build it",
		w = 424,
		h = 66,
		size = 25,
		kind = "go",
		sound = "hammer",
		pos = UDim2.fromOffset(CARD_W / 2, 548),
		anchor = Vector2.new(0.5, 0),
		click = function()
			local kind = chosen.kind
			local level = pick[kind]
			if level > levelOf(kind, "owned") then
				waiting = kind
				Intent:FireServer("buyModule", { kind = kind })
			else
				Intent:FireServer("equipModule", { kind = kind, level = level })
			end
		end,
	})
	buy.face.ZIndex = 4

	local function choose(p: Part)
		chosen = p
		for _, t in tags do
			local on = t.part == p
			Look.dress(t.face, if on then "note" else "noteDark")
			Motion.spring(t.face, { Rotation = if on then 0 else (if t.home.X < 465 then -2 else 2) }, 4, 0.4)
			t.line.BackgroundColor3 = if on then Art.Gold else C(206, 232, 226)
			t.knob.BackgroundColor3 = t.line.BackgroundColor3
		end
		drawCard()
		preview()
	end

	for _, p in PARTS do
		local line = Instance.new("Frame")
		line.BorderSizePixel = 0
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.BackgroundColor3 = C(206, 232, 226)
		line.ZIndex = 3
		line.Parent = frame
		local knob = Instance.new("Frame")
		knob.BorderSizePixel = 0
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Size = UDim2.fromOffset(12, 12)
		knob.ZIndex = 3
		knob.Parent = frame
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = knob
		local b = Look.button(frame, {
			name = "Part_" .. p.kind,
			text = "",
			w = 224,
			h = 82,
			kind = "noteDark",
			sound = "tap",
			pos = UDim2.fromOffset(p.at.X, p.at.Y),
			anchor = Vector2.new(0.5, 0.5),
			click = function()
				choose(p)
			end,
		})
		b.face.ZIndex = 5
		local pad = Look.plate("noteDark").pad
		local icon = Icons.make(b.face, p.icon, 30, Art.Copper)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromOffset(pad + 32, pad + 40)
		local name = Look.text(b.face, "", 19, Art.Ink, true)
		Look.at(name, pad + 60, pad + 13, 160, 26)
		local pips: { Frame } = {}
		for i = 1, #(Config.Ship :: any)[p.kind] do
			local pip = Look.box(b.face, 18, 10, UDim2.fromOffset(pad + 61 + (i - 1) * 24, pad + 49))
			pip.BackgroundTransparency = 0
			pip.BorderSizePixel = 0
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = pip
			pips[i] = pip
		end
		local dot = Look.panel(b.face, "red", 22, 22, UDim2.fromOffset(pad + 218, pad + 6), Vector2.new(0.5, 0.5))
		dot.Visible = false
		table.insert(tags, {
			part = p,
			face = b.face,
			name = name,
			pips = pips,
			dot = dot,
			line = line,
			knob = knob,
			home = p.at,
		})
	end

	view = ShipView.new(stageBox, function()
		-- Tags stay tied to their parts while the ship turns.
		local l, b = view.size()
		local k = BLUE_W / math.max(1, view.frame.AbsoluteSize.X)
		for _, t in tags do
			local p = view.project(spot(t.part.kind, l, b)) * k
			local from = t.home
				+ (if t.home.Y > 540 then Vector2.new(0, -40) else Vector2.new(if t.home.X < 465 then 110 else -110, 0))
			local d = p - from
			t.line.Position = UDim2.fromOffset((p.X + from.X) / 2, (p.Y + from.Y) / 2)
			t.line.Size = UDim2.fromOffset(d.Magnitude, if t.part == chosen then 3 else 2)
			t.line.Rotation = math.deg(math.atan2(d.Y, d.X))
			t.line.BackgroundTransparency = if t.part == chosen then 0 else 0.55
			t.knob.Position = UDim2.fromOffset(p.X, p.Y)
			t.knob.BackgroundTransparency = t.line.BackgroundTransparency
		end
	end)

	local function canBuy(kind: string): boolean
		local up = (Config.Ship :: any)[kind][levelOf(kind, "owned") + 1]
		if not up or up.rank > (tonumber(state.rank) or 1) then
			return false
		end
		for item, cost in up.cost do
			if (tonumber(state.wallet[item]) or 0) < cost then
				return false
			end
		end
		return true
	end

	local function nearness(kind: string): number
		if canBuy(kind) then
			return 10
		end
		local up = (Config.Ship :: any)[kind][levelOf(kind, "owned") + 1]
		if not up then
			return -1
		end
		if up.rank > (tonumber(state.rank) or 1) then
			return 1 / up.rank
		end
		return 1 + math.min(1, (tonumber(state.wallet.gleam) or 0) / math.max(1, up.cost.gleam or 1))
	end

	return {
		frame = frame,
		shown = function(on: boolean)
			view.live = on
			if on and state then
				-- Open on whatever the captain can build right now.
				-- or, failing that, on the part closest to being theirs.
				local best = -1
				for _, p in PARTS do
					local near = nearness(p.kind)
					if near > best then
						best = near
						chosen = p
					end
				end
				for _, p in PARTS do
					pick[p.kind] = math.min(levelOf(p.kind, "owned") + 1, #(Config.Ship :: any)[p.kind])
				end
				choose(chosen)
				for i, t in tags do
					local s = Motion.scaleOf(t.face)
					s.Scale = 0.5
					task.delay(0.08 + i * 0.05, function()
						Motion.spring(s, { Scale = 1 }, 4.5, 0.5)
					end)
				end
			end
		end,
		update = function(s: any)
			local before = state
			state = s
			for _, p in PARTS do
				pick[p.kind] = pick[p.kind] or math.min(levelOf(p.kind, "owned") + 1, #(Config.Ship :: any)[p.kind])
			end
			local hull = (Config.Ship :: any).Hull[levelOf("Hull", "loadout")]
			shipName.Text = "The " .. hull.name
			shipLine.Text = string.format("Rank %d captain, room for %d crates", tonumber(s.rank) or 1, hull.cargo)
			for _, t in tags do
				local kind = t.part.kind
				local fitted, owned = levelOf(kind, "loadout"), levelOf(kind, "owned")
				t.name.Text = (Config.Ship :: any)[kind][fitted].name
				for i, pip in t.pips do
					-- An empty cannon mount fills nothing.
					local on = i <= owned and not (kind == "Cannons" and owned == 1)
					pip.BackgroundColor3 = if on then Art.Brass else C(190, 158, 126)
					pip.BackgroundTransparency = if on then 0 else 0.5
				end
				t.dot.Visible = canBuy(kind)
			end
			if waiting and before and (tonumber(before.owned[waiting]) or 1) < levelOf(waiting, "owned") then
				-- Built. Let the yard celebrate.
				local kind = waiting
				waiting = nil
				Sfx.play("fanfare")
				view.kick()
				pick[kind] = levelOf(kind, "owned")
				for _, t in tags do
					if t.part.kind == kind then
						Motion.pop(t.face, 2)
					end
				end
				Motion.pop(card, 0.6)
			end
			drawCard()
			preview()
		end,
	}
end

return Shipyard
