--!strict
-- The chart: a hand-inked map of the whole sky. Places ink themselves in as you visit them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local WorldGen = require(ReplicatedStorage.Shared.Sim.WorldGen)

local Art = require(script.Parent.Parent.Art)
local Env = require(script.Parent.Parent.Env)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Paint = require(script.Parent.Parent.Kit.Paint)
local Sfx = require(script.Parent.Parent.Kit.Sfx)
local ShipCarry = require(script.Parent.Parent.ShipCarry)
local Flight = require(script.Parent.Flight)
local Look = require(script.Parent.Look)

local Chart = {}

local C = Color3.fromRGB
local W, H = 930, 640
local CX, CY, R = 488, 322, 296
local EDGE = 2600

local ZONE_LINE: { [string]: string } = {
	calm = "Gentle air. Good for a first hold.",
	gale = "Side winds and richer wrecks.",
	contested = "Rival crews fire on sight. Heavy holds.",
	abyss = "Behind the storm. The best hauls in the sky.",
}

local function squash(r: number): number
	return R * math.min(1, r / EDGE) ^ 0.7
end

local function spot(x: number, z: number): Vector2
	local r = math.sqrt(x * x + z * z)
	if r < 1 then
		return Vector2.new(CX, CY)
	end
	local k = squash(r) / r
	return Vector2.new(CX + x * k, CY + z * k)
end

local function zoneOf(x: number, z: number): any
	return WorldGen.zoneAt(Config, x, z)
end

-- Washes, contour lines and the storm wall, painted once.
local function seaPicture(): Content?
	-- Drawn in 0.8 units, painted at 0.6: a soft wash hides it and it is ready twice as fast.
	local s, fine = 0.8, 0.6 / 0.8
	local w, h = math.floor(W * 0.6), math.floor(H * 0.6)
	local sector = { 50, 130 }
	for _, z in Config.World.Zones :: { any } do
		if z.sector then
			sector = z.sector
		end
	end
	local calmR, galeR, wallR = squash(850), squash(1650), squash(1735)
	local contestedR = squash(900)
	return Paint.image(w, h, function(ix, iy)
		local px, py = ix / fine, iy / fine
		local x, y = px / s - CX, py / s - CY
		local wob = (Paint.fbm(px * 0.02, py * 0.02, 5, 3) - 0.5) * 22
		local r = math.sqrt(x * x + y * y)
		local rr = r + wob
		local deg = (math.deg(math.atan2(x, -y)) + 360) % 360
		local cr, cg, cb, a = 0.24, 0.15, 0.13, 0.0
		local function over(nr: number, ng: number, nb: number, na: number)
			local out = na + a * (1 - na)
			if out > 0 then
				cr = (nr * na + cr * a * (1 - na)) / out
				cg = (ng * na + cg * a * (1 - na)) / out
				cb = (nb * na + cb * a * (1 - na)) / out
			end
			a = out
		end
		-- Watercolour pools: darker at the drying edge.
		local grain = 0.82 + 0.36 * Paint.fbm(px * 0.011, py * 0.011, 9, 3)
		if rr < calmR then
			over(0.98, 0.72, 0.45, (0.3 + 0.28 * Paint.smooth(calmR - 26, calmR, rr)) * grain)
		elseif rr < galeR then
			if deg > sector[1] and deg < sector[2] and rr > contestedR then
				local stripe = (px + py) % 11
				over(0.86, 0.3, 0.2, (0.2 + (if stripe < 2 then 0.34 else 0)) * grain)
			else
				over(0.3, 0.6, 0.62, (0.3 + 0.25 * Paint.smooth(galeR - 24, galeR, rr)) * grain)
			end
		elseif rr < wallR then
			local swirl = math.sin(deg * 0.55 + r * 0.55 + wob * 0.5)
			over(0.2, 0.17, 0.34, 0.62 + 0.24 * swirl)
		elseif rr < R + 4 then
			over(0.27, 0.27, 0.52, (0.34 + 0.3 * Paint.smooth(R - 34, R, rr)) * grain)
		end
		-- Cloud contours.
		local n = Paint.fbm(px * 0.0085 + 40, py * 0.0085, 21, 4) * 7
		local band = math.abs(n - math.floor(n) - 0.5)
		if rr < R + 4 and band < 0.035 then
			over(0.34, 0.2, 0.16, 0.2)
		end
		-- Ink where one air meets the next, and the wind-rose lines.
		for _, edge in { calmR, R + 4 } do
			local d = math.abs(rr - edge)
			if d < 2 then
				over(0.27, 0.15, 0.12, 0.72 * (2 - d) / 2 + 0.15)
			end
		end
		local ray = math.abs(((deg + 11.25) % 22.5) - 11.25) * math.rad(1) * r
		if ray < 0.9 and r > 30 then
			over(0.45, 0.25, 0.16, if r > R + 6 then 0.24 else 0.13)
		end
		return cr, cg, cb, a
	end)
end

-- One inked islet with its hanging roots, tinted by the zone it floats in.
local function islePicture(seed: number, top: Color3): Content?
	return Paint.image(72, 72, function(x, y)
		local dx, dy = (x - 36) / 30, (y - 27) / 13
		local a = math.atan2(dy, dx)
		local r = math.sqrt(dx * dx + dy * dy) + 0.13 * math.sin(a * 3 + seed) + 0.08 * math.sin(a * 5 + seed * 2)
		local ink = { 0.25, 0.14, 0.12 }
		if r < 0.86 then
			local light = 0.86 + 0.3 * Paint.smooth(0.9, -0.9, dy)
			local tuft = Paint.fbm(x * 0.16, y * 0.16, seed, 2) > 0.56
			local k = if tuft then 0.8 else 1
			return top.R * light * k, top.G * light * k, top.B * light * k, 1
		elseif r < 1 then
			return ink[1], ink[2], ink[3], 1
		end
		local depth = (y - 27) / 36
		if depth > 0 and depth < 1 then
			local half = (1 - depth) ^ 0.8 * (0.86 + 0.12 * math.sin(y * 0.7 + seed))
			local e = math.abs(dx) / math.max(half, 0.01)
			if e < 1 then
				if e > 0.84 or depth > 0.9 then
					return ink[1], ink[2], ink[3], 1
				end
				local hatch = if dx > 0 and (x + y) % 5 < 1.6 then 0.55 else 0.86
				return 0.72 * hatch, 0.47 * hatch, 0.33 * hatch, 1
			end
		end
		return 0, 0, 0, 0
	end)
end

type Mark = { place: any, face: ImageButton, art: GuiObject?, word: TextLabel, seen: boolean? }

local TOPS: { [string]: Color3 } = {
	calm = C(150, 176, 98),
	gale = C(104, 160, 140),
	contested = C(220, 134, 86),
	abyss = C(150, 128, 200),
}

function Chart.make(frame: Frame): any
	local state: any = nil
	local marks: { Mark } = {}
	local chosen: any = nil
	local isShown = false
	local pictures: { [string]: Content } = {}

	Look.panel(frame, "note", W, H).ZIndex = 1
	local sea = Instance.new("ImageLabel")
	sea.BackgroundTransparency = 1
	sea.Size = UDim2.fromOffset(W, H)
	sea.ImageTransparency = 1
	sea.ZIndex = 2
	sea.Parent = frame
	local sheet = Look.box(frame, W, H)
	sheet.ZIndex = 3

	local name = Look.title(sheet, "The Known Sky", 40, Art.Ink)
	Look.at(name, 30, 18, 300, 48)
	local count = Look.text(sheet, "", 20, Art.InkSoft, true)
	Look.at(count, 32, 64, 260, 28)
	local rose = Look.box(sheet, 104, 104, UDim2.fromOffset(90, H - 96), Vector2.new(0.5, 0.5))
	local star = Icons.make(rose, "compass", 84, Art.Copper)
	star.AnchorPoint = Vector2.new(0.5, 0.5)
	star.Position = UDim2.fromScale(0.5, 0.5)
	local north = Look.title(rose, "N", 28, Art.Red)
	Look.at(north, 32, -28, 40, 34)
	Look.centre(north)
	for _, w in
		{
			{ "Calm Shallows", squash(850) * 0.74, Art.Copper },
			{ "Gale Reach", (squash(850) + squash(1650)) / 2, Art.Teal },
			{ "Beyond the wall", (squash(1650) + R) / 2, Art.Indigo },
		} :: { { any } }
	do
		-- Lettered along the south-west curve, where the fewest isles are.
		local l = Look.title(sheet, w[1], 23, w[3])
		Look.at(l, CX - w[2] * 0.72 - 104, CY + w[2] * 0.69 - 14, 208, 28)
		l.Rotation = 45
		Look.centre(l)
		l.TextTransparency = 0.12
		Look.rim(l, C(250, 230, 196), 2)
	end

	-- Your lantern, burning where you left it.
	local flame = Look.box(sheet, 44, 44, nil, Vector2.new(0.5, 0.5))
	flame.ZIndex = 8
	flame.Visible = false
	local halo = Look.box(flame, 38, 38, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	halo.BackgroundTransparency = 0
	halo.BackgroundColor3 = Art.Gold
	local hc = Instance.new("UICorner")
	hc.CornerRadius = UDim.new(1, 0)
	hc.Parent = halo
	local hs = Instance.new("UIStroke")
	hs.Thickness = 3
	hs.Color = Art.Cream
	hs.Parent = halo
	local wick = Icons.make(flame, "flame", 26, Art.Red)
	wick.AnchorPoint = Vector2.new(0.5, 0.5)
	wick.Position = UDim2.fromScale(0.5, 0.5)
	wick.ZIndex = 2

	-- The dashed course from your ship to where you want to be.
	local dashes: { Frame } = {}
	for i = 1, 26 do
		local d = Look.box(sheet, 9, 4, nil, Vector2.new(0.5, 0.5))
		d.BackgroundTransparency = 0
		d.BackgroundColor3 = Art.Red
		d.Visible = false
		d.ZIndex = 4
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = d
		dashes[i] = d
	end
	local you = Look.box(sheet, 46, 46, nil, Vector2.new(0.5, 0.5))
	you.ZIndex = 9
	local disc = Look.box(you, 40, 40, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	disc.BackgroundTransparency = 0
	disc.BackgroundColor3 = Art.Red
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = disc
	local ds = Instance.new("UIStroke")
	ds.Thickness = 3
	ds.Color = Art.Cream
	ds.Parent = disc
	local arrow = Icons.make(you, "arrow-large-up", 26, Art.Cream)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.ZIndex = 2
	local ping = Look.box(sheet, 46, 46, nil, Vector2.new(0.5, 0.5))
	ping.ZIndex = 8
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(1, 0)
	pc.Parent = ping
	local ps = Instance.new("UIStroke")
	ps.Color = Art.Red
	ps.Thickness = 3
	ps.Parent = ping
	local ring = Look.box(sheet, 60, 60, nil, Vector2.new(0.5, 0.5))
	ring.ZIndex = 5
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(1, 0)
	rc.Parent = ring
	local rs = Instance.new("UIStroke")
	rs.Color = Art.Red
	rs.Thickness = 3
	rs.Parent = ring

	-- The note beside the chart.
	local card = Look.box(frame, 490, H, UDim2.fromOffset(950, 0))
	card.ZIndex = 3
	Look.panel(card, "note", 490, H).ZIndex = 1
	local body = Look.box(card, 490, H)
	body.ZIndex = 2
	local zoneTag = Look.panel(body, "teal", 250, 44, UDim2.fromOffset(34, 34))
	local zoneWord = Look.text(zoneTag, "", 20, Art.Cream, true)
	zoneWord.Size = UDim2.fromScale(1, 1)
	Look.centre(zoneWord)
	local title = Look.title(body, "", 48, Art.Ink)
	Look.at(title, 34, 88, 430, 58)
	local line = Look.text(body, "", 21, Art.InkSoft)
	Look.at(line, 34, 148, 424, 60)
	line.TextWrapped = true
	line.TextYAlignment = Enum.TextYAlignment.Top
	local facts: { TextLabel } = {}
	for i, f in { { "location-pin", "Distance" }, { "cloud", "Height" }, { "gift-box", "Finds" } } do
		local y = 232 + (i - 1) * 62
		local icon = Icons.make(body, f[1], 28, Art.Copper)
		icon.Position = UDim2.fromOffset(36, y + 2)
		Look.at(Look.text(body, f[2], 21, Art.InkSoft, true), 78, y, 160, 32)
		local v = Look.text(body, "", 28, Art.Ink, true)
		Look.at(v, 200, y - 2, 256, 36)
		Look.right(v)
		facts[i] = v
		if i < 3 then
			local rule = Look.box(body, 420, 2, UDim2.fromOffset(35, y + 46))
			rule.BackgroundTransparency = 0.7
			rule.BackgroundColor3 = Art.InkSoft
		end
	end
	local go: Look.Button
	local pips: { Frame } = {}

	local function isSeen(p: any): boolean
		return p.dock == true or (state and state.seen and state.seen[p.id]) == true
	end

	local function drawCard()
		local p = chosen
		if not p then
			return
		end
		local seen = p.lantern or isSeen(p)
		local zone = zoneOf(p.x, p.z)
		local id = if zone then zone.id else "abyss"
		Look.dress(zoneTag, if id == "contested" then "red" elseif id == "calm" then "calm" else "teal")
		zoneWord.Text = if zone then zone.name else "Storm wall"
		title.Text = if seen then p.name else "Uncharted isle"
		line.Text = if p.lantern
			then "Salvage drifts to its light. Take it in for everything it has gathered."
			elseif p.dock then "Ring the dock bell here to bank your hold and refit."
			elseif seen then ZONE_LINE[id] or ""
			else string.format("Fly close to ink it in and earn %d gleam.", Config.Economy.IsleGleam)
		local cf = ShipCarry.read()
		local d = if cf then (Vector3.new(p.x, cf.Position.Y, p.z) - cf.Position).Magnitude else 0
		facts[1].Text = Art.commas(math.floor(d))
		facts[2].Text = Art.commas(math.floor(p.y))
		facts[3].Text = if p.lantern
			then string.format(
				"%d of 3 crates",
				math.min(3, tonumber(state and state.lantern and state.lantern.crates) or 0)
			)
			elseif p.dock then "Bell, market"
			else string.format("%d a crate", if zone then zone.crateValue else 0)
		local here = Flight.course and Flight.course.id == p.id
		go.set(if here then "Clear course" else "Set course", if here then "sail" else "red", true)
	end

	local function choose(p: any, quiet: boolean?)
		chosen = p
		local at = spot(p.x, p.z)
		ring.Position = UDim2.fromOffset(at.X, at.Y)
		local s = Motion.scaleOf(ring)
		s.Scale = 1.7
		Motion.spring(s, { Scale = 1 }, 4, 0.55)
		if not quiet then
			Sfx.play("hover")
			Motion.pop(title, 0.06)
		end
		drawCard()
	end

	go = Look.button(body, {
		name = "SetCourse",
		text = "Set course",
		w = 420,
		h = 72,
		kind = "red",
		icon = "flag",
		size = 28,
		pos = UDim2.fromOffset(35, 438),
		sound = "page",
		click = function()
			local p = chosen
			if not p then
				return
			end
			if Flight.course and Flight.course.id == p.id then
				Flight.course = nil
			else
				Flight.course =
					{ id = p.id, name = if p.lantern or isSeen(p) then p.name else "Uncharted isle", x = p.x, z = p.z }
			end
			drawCard()
		end,
	})
	local flamePlace: any = { id = "lantern", name = "Your lantern", lantern = true, x = 0, y = 0, z = 0 }
	local flameHit = Instance.new("TextButton")
	flameHit.Name = "LanternMark"
	flameHit.Text = ""
	flameHit.BackgroundTransparency = 1
	flameHit.Size = UDim2.fromScale(1.3, 1.3)
	flameHit.Position = UDim2.fromScale(0.5, 0.5)
	flameHit.AnchorPoint = Vector2.new(0.5, 0.5)
	flameHit.ZIndex = 5
	flameHit.Parent = flame
	flameHit.Activated:Connect(function()
		choose(flamePlace)
	end)
	local function drawFlame()
		local l = state and state.lantern
		flame.Visible = type(l) == "table" and l.lit == true
		if flame.Visible then
			flamePlace.x, flamePlace.y, flamePlace.z = l.x, l.y, l.z
			local at = spot(l.x, l.z)
			flame.Position = UDim2.fromOffset(at.X, at.Y)
		end
	end

	local pipWord = Look.text(body, "Isles inked", 20, Art.InkSoft, true)
	Look.at(pipWord, 36, 532, 300, 28)

	local places = WorldGen.places(Config, Rng, Env.SEED)
	table.sort(places, function(a: any, b: any)
		return a.z < b.z
	end)
	for i in places do
		local pip = Look.box(body, 15, 15, UDim2.fromOffset(36 + (i - 1) * 21.4, 572))
		pip.BackgroundTransparency = 0.75
		pip.BackgroundColor3 = Art.InkSoft
		pip.Rotation = 45
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 4)
		c.Parent = pip
		pips[i] = pip
	end

	local function dressMark(m: Mark, seen: boolean)
		if m.seen == seen and (m.art or next(pictures) == nil) then
			return
		end
		m.seen = seen
		if m.art then
			m.art:Destroy()
			m.art = nil
		end
		local p = m.place
		local zone = zoneOf(p.x, p.z)
		local id = if zone then zone.id else "abyss"
		m.word.Visible = seen
		if p.dock then
			local seal = Look.box(m.face, 38, 38, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			seal.BackgroundTransparency = 0
			seal.BackgroundColor3 = Art.Teal
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = seal
			local s = Instance.new("UIStroke")
			s.Thickness = 3
			s.Color = Art.Gold
			s.Parent = seal
			local bell = Icons.make(seal, "bell", 22, Art.Gold)
			bell.AnchorPoint = Vector2.new(0.5, 0.5)
			bell.Position = UDim2.fromScale(0.5, 0.5)
			m.art = seal
		elseif seen then
			local pic = Instance.new("ImageLabel")
			pic.BackgroundTransparency = 1
			pic.AnchorPoint = Vector2.new(0.5, 0.5)
			pic.Position = UDim2.fromScale(0.5, 0.55)
			pic.Size = UDim2.fromOffset(50, 50)
			if pictures[id] then
				pic.ImageContent = pictures[id]
			end
			pic.Parent = m.face
			m.art = pic
		else
			local q = Look.box(m.face, 34, 34, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = q
			q.BackgroundTransparency = 0.45
			q.BackgroundColor3 = Art.Parchment
			local s = Instance.new("UIStroke")
			s.Thickness = 2
			s.Color = Art.InkSoft
			s.Transparency = 0.35
			s.Parent = q
			local l = Look.title(q, "?", 25, Art.Ink)
			l.Size = UDim2.fromScale(1, 1)
			Look.centre(l)
			m.art = q
		end
	end

	for _, p in places do
		local at = spot(p.x, p.z)
		local b = Instance.new("ImageButton")
		b.Name = "Mark_" .. p.id
		b.BackgroundTransparency = 1
		b.AutoButtonColor = false
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromOffset(at.X, at.Y)
		b.Size = UDim2.fromOffset(56, 56)
		b.ZIndex = if p.dock then 7 else 6
		b.Parent = sheet
		local word = Look.title(b, p.name, if p.dock then 23 else 19, Art.Ink)
		word.AnchorPoint = Vector2.new(0.5, 0)
		word.Position = UDim2.new(0.5, 0, 1, -8)
		word.Size = UDim2.fromOffset(200, 24)
		Look.centre(word)
		Look.rim(word, C(250, 230, 196), 2.4)
		local m: Mark = { place = p, face = b, art = nil, word = word, seen = nil }
		table.insert(marks, m)
		Motion.button(b)
		b.Activated:Connect(function()
			choose(p)
		end)
	end

	-- A "?" never hides under a harbour. Each name takes the clearest side of its mark, and an isle's name steps out if every side is taken.
	local function untangle()
		type Rect = { x: number, y: number, w: number, h: number }
		local taken: { Rect } = {}
		local function block(x: number, y: number, size: number)
			table.insert(taken, { x = x - size / 2, y = y - size / 2, w = size, h = size })
		end
		for _, m in marks do
			local at = m.face.Position
			if not m.place.dock and not isSeen(m.place) then
				for _, o in marks do
					local dx = o.face.Position.X.Offset - at.X.Offset
					local dy = o.face.Position.Y.Offset - at.Y.Offset
					if o.place.dock and dx * dx + dy * dy <= 34 * 34 then
						m.face.Visible = false
					end
				end
			end
			if m.face.Visible then
				block(at.X.Offset, at.Y.Offset, 36)
			end
		end
		local cf = ShipCarry.read()
		if cf then
			local at = spot(cf.Position.X, cf.Position.Z)
			block(at.X, at.Y, 48)
		end
		for pass = 1, 2 do
			for _, m in marks do
				if (m.place.dock == true) ~= (pass == 1) or not isSeen(m.place) then
					continue
				end
				local x, y = m.face.Position.X.Offset, m.face.Position.Y.Offset
				local w = math.max(m.word.TextBounds.X, #m.place.name * 7) + 6
				local sides: { { rect: Rect, anchor: Vector2, pos: UDim2, align: Enum.TextXAlignment } } = {
					{
						rect = { x = x - w / 2, y = y + 20, w = w, h = 24 },
						anchor = Vector2.new(0.5, 0),
						pos = UDim2.new(0.5, 0, 1, -8),
						align = Enum.TextXAlignment.Center,
					},
					{
						rect = { x = x - w / 2, y = y - 44, w = w, h = 24 },
						anchor = Vector2.new(0.5, 1),
						pos = UDim2.new(0.5, 0, 0, 8),
						align = Enum.TextXAlignment.Center,
					},
					{
						rect = { x = x + 24, y = y - 12, w = w, h = 24 },
						anchor = Vector2.new(0, 0.5),
						pos = UDim2.new(1, -3, 0.5, 0),
						align = Enum.TextXAlignment.Left,
					},
					{
						rect = { x = x - 24 - w, y = y - 12, w = w, h = 24 },
						anchor = Vector2.new(1, 0.5),
						pos = UDim2.new(0, 3, 0.5, 0),
						align = Enum.TextXAlignment.Right,
					},
				}
				local best, least = sides[1], math.huge
				for _, side in sides do
					local r, hit = side.rect, 0
					for _, t in taken do
						local ox = math.min(r.x + r.w, t.x + t.w) - math.max(r.x, t.x)
						local oy = math.min(r.y + r.h, t.y + t.h) - math.max(r.y, t.y)
						if ox > 0 and oy > 0 then
							hit += ox * oy
						end
					end
					if hit < least - 1 then
						best, least = side, hit
					end
				end
				m.word.AnchorPoint = best.anchor
				m.word.Position = best.pos
				m.word.TextXAlignment = best.align
				m.word.Visible = m.place.dock == true or least < 160
				if m.word.Visible then
					table.insert(taken, best.rect)
				end
			end
		end
	end

	local function redraw()
		local n = 0
		for i, m in marks do
			local seen = isSeen(m.place)
			dressMark(m, seen)
			if seen then
				n += 1
				pips[n].BackgroundColor3 = Art.Copper
				pips[n].BackgroundTransparency = 0
			end
			if i == #marks then
				count.Text = string.format("%d of %d places inked", n, #marks)
			end
			m.face.Visible = true
		end
		untangle()
	end

	task.spawn(function()
		local picture = seaPicture()
		if picture then
			sea.ImageContent = picture
			Motion.tween(sea, 0.6, { ImageTransparency = 0 })
		end
		for i, id in { "calm", "gale", "contested", "abyss" } do
			local pic = islePicture(i * 2.3, TOPS[id])
			if pic then
				pictures[id] = pic
			end
		end
		for _, m in marks do
			m.seen = nil
		end
		redraw()
	end)

	RunService.RenderStepped:Connect(function()
		if not isShown then
			return
		end
		local cf = ShipCarry.read()
		if not cf then
			return
		end
		local at = spot(cf.Position.X, cf.Position.Z)
		you.Position = UDim2.fromOffset(at.X, at.Y)
		local _, yaw = cf:ToOrientation()
		arrow.Rotation = -math.deg(yaw)
		local k = (os.clock() * 0.7) % 1
		ping.Position = you.Position
		ping.Size = UDim2.fromOffset(40 + k * 46, 40 + k * 46)
		ps.Transparency = k
		local goal = Flight.course
		local to = goal and spot(goal.x, goal.z)
		local long = if to then (to - at).Magnitude else 0
		local n = if to then math.min(#dashes, math.floor((long - 40) / 17)) else 0
		for i, d in dashes do
			d.Visible = i <= n
			if to and i <= n then
				local dir = (to - at).Unit
				local p = at + dir * (22 + ((i - 1) + (os.clock() * 0.9) % 1) * 17)
				d.Position = UDim2.fromOffset(p.X, p.Y)
				d.Rotation = math.deg(math.atan2(dir.Y, dir.X))
			end
		end
	end)

	return {
		frame = frame,
		update = function(s: any)
			state = s
			drawFlame()
			if chosen and chosen.lantern and not flame.Visible then
				chosen = places[1]
			end
			redraw()
			drawCard()
		end,
		shown = function(on: boolean)
			isShown = on
			if on then
				redraw()
			end
			if on and not chosen then
				-- Start on the nearest place still waiting for ink.
				local cf = ShipCarry.read()
				local best, bestD = places[1], math.huge
				for _, p in places do
					local d = if cf
						then (Vector3.new(p.x, 0, p.z) - cf.Position * Vector3.new(1, 0, 1)).Magnitude
						else 0
					if not isSeen(p) and d < bestD then
						best, bestD = p, d
					end
				end
				choose(best, true)
			elseif on then
				drawCard()
			end
		end,
	}
end

return Chart
