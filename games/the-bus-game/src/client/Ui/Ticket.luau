--!strict
--[[ Ticket: a night is over, the machine prints it: who came home and where they sat, the black thread of the one who never
got on, the best night. Its stub says Again: press, it tears off.
  Ticket.show(parent, result, again)     result = "end" of the server (docs/messages.md), riders with row and side when known
  Ticket.hide()                          at once, unless it is already falling
  Ticket.press()                         what E does ]]
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Canvas = require(script.Parent.Canvas)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Machine = require(script.Parent.Machine)
local Move = require(script.Parent.Move)
local Shelf = require(script.Parent.Shelf)

local Ticket = {}
Ticket.NAME = "The Bus Game"
local W, H = Shelf.LONG.X, Shelf.LONG.Y + Shelf.STUB.Y
local EDGE = Shelf.EDGE
local BIG = 1.32 -- how much bigger the drawing of the bus is than it was painted
local PLAN = Shelf.BUS * BIG
local BUS = Vector2.new((W - PLAN.X) / 2 + EDGE, 249) -- where the drawing begins
local WHEEL, DOOR = Shelf.WHEEL * BIG, Shelf.DOOR * BIG
local ROW, FOOT = 507, 562 -- the numbers along the edge, and what it was worth
local FACE = 78 -- a stamp
local OUT = 12 -- so much of it stays in the machine
local hex = Color3.fromHex

local run = 0
local page: Frame? = nil
local go: (() -> ())? = nil
local falling = false

local function wide(text: string, font: Font, size: number): number
	local p = Instance.new("GetTextBoundsParams")
	p.Text, p.Font, p.Size, p.Width = text, font, size, 4000
	local ok, v = pcall(TextService.GetTextBoundsAsync, TextService, p)
	return if ok then v.X else #text * size * 0.55
end

local function group(parent: Instance, name: string, x: number, y: number, w: number, h: number, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = z
	f.Parent = parent
	return f
end
local function word(
	parent: Instance,
	name: string,
	text: string,
	font: Font,
	size: number,
	colour: Color3,
	x: number,
	y: number,
	w: number,
	z: number,
	align: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(
		if align == Enum.TextXAlignment.Left then 0 elseif align == Enum.TextXAlignment.Right then 1 else 0.5,
		0.5
	)
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, size * 1.2)
	l.FontFace = font
	l.TextSize = size
	l.TextColor3 = colour
	l.Text = text
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.ZIndex = z
	l.Parent = parent
	return l
end
-- printed: it is there at once, a hair too big, and the paper gives way
local function strike(o: GuiObject, from: number, seconds: number)
	o.Visible = true
	local s = o:FindFirstChildOfClass("UIScale") or Move.scale(o)
	local to = s.Scale
	s.Scale = to * from
	Move.to(s, seconds, { Scale = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

-- ---------------------------------------------------------------- the thread
local STEP = 8
local function lay(parent: Instance, line: { Vector2 }, alive: () -> boolean)
	local last = line[1]
	for i = 2, #line do
		local p = line[i]
		local d = p - last
		local turn = math.deg(math.atan2(d.Y, d.X))
		local m = (p + last) / 2
		local size = Vector2.new(d.Magnitude + 5, 5)
		local under = Goods.image(parent, "strand", m.X + 1, m.Y + 3.4, size)
		under.ImageColor3 = Color3.new(0, 0, 0)
		under.ImageTransparency = 0.74
		under.Rotation = turn
		under.ZIndex = 1
		local s = Goods.image(parent, "strand", m.X, m.Y, size)
		s.Rotation = turn
		s.ZIndex = 2
		last = p
		if i % 2 == 0 then
			task.wait()
			if not alive() then
				break
			end
		end
	end
end
-- one loose stitch from a to b
local function thread(parent: Instance, a: Vector2, b: Vector2, bow: number, alive: () -> boolean)
	local mid = (a + b) / 2 + Vector2.new(0, 1) * math.abs(bow) + Vector2.new(b.Y - a.Y, a.X - b.X).Unit * bow
	local n = math.max(3, math.ceil((b - a).Magnitude * 1.12 / STEP))
	local line = { a }
	for i = 1, n do
		local t = i / n
		table.insert(line, a:Lerp(mid, t):Lerp(mid:Lerp(b, t), t))
	end
	lay(parent, line, alive)
end
-- a soft line through all points
local function path(parent: Instance, points: { Vector2 }, alive: () -> boolean)
	local flat = {}
	for _, p in points do
		table.insert(flat, p.X)
		table.insert(flat, p.Y)
	end
	local c = Canvas.curve(flat, 5)
	local line = {}
	for i = 1, #c, 2 do
		table.insert(line, Vector2.new(c[i], c[i + 1]))
	end
	lay(parent, line, alive)
end
-- in and out of the paper: a cross
local function cross(parent: Instance, p: Vector2)
	for _, a in { 45, -45 } do
		local s = Goods.image(parent, "strand", p.X, p.Y, Vector2.new(18, 5.4))
		s.Rotation = a
		s.ZIndex = 3
		local u = Goods.image(parent, "strand", p.X + 1, p.Y + 2.4, Vector2.new(18, 5.4))
		u.ImageColor3, u.ImageTransparency = Color3.new(0, 0, 0), 0.65
		u.Rotation = a
		u.ZIndex = 1
	end
end

local function chad(parent: Instance, x: number, y: number, colour: Color3)
	local o = Instance.new("Frame")
	o.Name = "Chad"
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Size = UDim2.fromOffset(17, 17)
	o.BackgroundColor3 = colour
	o.BorderSizePixel = 0
	o.ZIndex = 9
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = o
	o.Parent = parent
	local vx, vy, t = (math.random() - 0.5) * 160, -80 - math.random() * 90, 0
	Move.run(function(dt)
		t += dt
		vy += 1500 * dt
		x += vx * dt
		y += vy * dt
		o.Position = UDim2.fromOffset(x, y)
		-- it turns over while it falls
		o.Size = UDim2.fromOffset(17, 17 * math.abs(math.cos(t * 13)) + 1)
		if t > 0.8 or not o.Parent then
			o:Destroy()
			return false
		end
		return true
	end)
end

function Ticket.hide()
	if falling then
		return
	end
	run += 1
	go = nil
	if page then
		page:Destroy()
		page = nil
	end
	if Machine.where() == "middle" then
		Machine.show(nil)
	end
end
function Ticket.isOpen(): boolean
	return page ~= nil and not falling
end
function Ticket.press()
	if go then
		go()
	end
end

function Ticket.show(parent: Instance, result: any, again: () -> ())
	falling = false
	Ticket.hide()
	run += 1
	local mine = run
	local function alive(): boolean
		return run == mine
	end
	local lost = not result.won
	local look = if lost then "_lost" elseif result.isBest then "_best" else ""
	Goods.hurry("bus")
	for _, n in { "stub", "long" } do
		Goods.hurry(n .. look)
	end
	local people: number = result.people

	local view = (workspace.CurrentCamera :: Camera).ViewportSize
	local small = view.Y < 560
	local k = if small then view.Y / (H + 40) else Move.fit()
	local mouth = if small then 26 else Machine.MOUTH

	local all = Instance.new("Frame")
	all.Name = "End"
	all.Size = UDim2.fromScale(1, 1)
	all.BackgroundTransparency = 1
	all.ZIndex = 4
	all.Parent = parent
	page = all
	-- the evening is a little darker around it, the bus stays in sight
	local dim = Goods.image(all, "dot", 0, 0)
	dim.Position = UDim2.fromScale(0.5, 0.5)
	dim.Size = UDim2.fromScale(1.5, 2)
	dim.ImageColor3 = hex(if lost then "05060F" else "120A16")
	dim.ImageTransparency = 1
	Move.to(dim, 0.5, { ImageTransparency = if lost then 0.08 else 0.22 })

	-- it hangs from the mouth and swings around it
	local hang = group(all, "Hang", 0, 0, W + EDGE * 2, H * 2, 2)
	hang.Position = UDim2.new(0.5, 0, 0, (mouth - OUT) * k)
	Move.scale(hang, k)
	local paper = group(hang, "Paper", 0, 0, W + EDGE * 2, H, 1)
	paper.AnchorPoint = Vector2.new(0, 0)
	paper.Position = UDim2.fromOffset(0, H - H)
	local sheet = Goods.image(paper, "long" .. look, (W + EDGE * 2) / 2, (Shelf.LONG.Y + EDGE) / 2)
	sheet.ZIndex = 1
	local press = Instance.new("TextButton")
	press.Name = "Again"
	press.AnchorPoint = Vector2.new(0.5, 0.5)
	press.BackgroundTransparency = 1
	press.Text = ""
	press.Position = UDim2.fromOffset(EDGE + W / 2, Shelf.LONG.Y + Shelf.STUB.Y / 2)
	press.Size = UDim2.fromOffset(W, Shelf.STUB.Y)
	press.ZIndex = 2
	press.Modal = true
	press.Parent = paper
	local stub = Goods.image(press, "stub" .. look, W / 2, Shelf.STUB.Y / 2 + EDGE)
	stub.ZIndex = 1
	local ink = if lost then hex("23284A") else Look.INK
	local coral = if lost then hex("4A5480") elseif result.isBest then hex("B8322A") else Look.CORAL

	local prints = group(paper, "Print", (W + EDGE * 2) / 2, H / 2, W + EDGE * 2, H, 3)
	local mid = EDGE + W / 2
	-- the head
	word(prints, "Name", Ticket.NAME, Look.BIG, 27, ink, mid, 47, 260, 2)
	for _, s in { -1, 1 } do
		local bar = group(prints, "Line", mid + s * 152, 45, 80, 2, 2)
		bar.BackgroundTransparency = 0.1
		bar.BackgroundColor3 = coral
		local bar2 = group(prints, "Line", mid + s * 152, 50, 80, 1, 2)
		bar2.BackgroundTransparency = 0.3
		bar2.BackgroundColor3 = coral
	end
	-- the number: two colours, the second a hair beside the first
	local number = group(prints, "Number", mid, 153, W, 200, 3)
	number.Visible = false
	local tail = " home"
	task.spawn(function()
		local a = wide(tostring(people), Look.BIG, 100) * 2.15
		local b = wide("home", Look.BIG, 88)
		if not alive() then
			return
		end
		local x = W / 2 - (a + 18 + b) / 2
		if result.isBest then
			-- room for the big stamp beside it
			local free = W - 40 - 190
			local s = math.min(1, free / (a + 18 + b))
			x = 40
			local have = number:FindFirstChildOfClass("UIScale") or Move.scale(number)
			have.Scale = s
			number.Position = UDim2.fromOffset(mid - (1 - s) * W / 2, 153 + (1 - s) * 40)
		end
		local function digits(dx: number, dy: number, colour: Color3, z: number)
			local h = group(number, "Digits", x + a / 2 + dx, 100 + dy, 200, 100, z)
			Move.scale(h, 2.15)
			word(h, "N", tostring(people), Look.BIG, 100, colour, 100, 50, 260, z)
		end
		digits(5, 5, ink, 1)
		digits(0, 0, coral, 2)
		word(number, "Home", string.sub(tail, 2), Look.BIG, 88, ink, x + a + 18, 131, 260, 2, Enum.TextXAlignment.Left)
	end)
	-- the bus from above
	local bus = group(paper, "Bus", mid, BUS.Y + PLAN.Y / 2, PLAN.X, PLAN.Y, 4)
	bus.Visible = false
	Goods.image(bus, "bus", PLAN.X / 2, PLAN.Y / 2, PLAN)
	-- the numbers along the edge, one is punched for everybody who came home
	local mark: number = math.max(result.mark or 1, people)
	local row = group(prints, "Row", mid, ROW, W, 50, 3)
	row.Visible = false
	local spots: { Vector2 } = {}
	local first = 1
	local few = mark <= 11
	local gap = if few then math.min(44, 506 / mark) else 506 / mark
	for i = first, mark do
		local x = W / 2 + (i - (first + mark) / 2) * gap
		table.insert(spots, Vector2.new(x, 25))
		local goal = i == mark and mark > people
		local r = if few then (if goal then 19 else 15.5) else math.max(2.4, gap * 0.34)
		if goal and not few then
			r = 13
		end
		local o = group(row, "Spot", x, 25, r * 2, r * 2, 1)
		o.BackgroundTransparency = if few or goal then 1 else 0.55
		o.BackgroundColor3 = ink
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = o
		if few or goal then
			local s = Instance.new("UIStroke")
			s.Thickness = if goal then 3 else 1.4
			s.Color = if goal then coral else ink
			s.Transparency = if goal then 0 else 0.35
			s.Parent = o
			word(row, "N", tostring(i), Look.CALM, if goal then 27 else 22, if goal then coral else ink, x, 25.5, 40, 2)
		end
	end
	-- what it was worth
	local foot = group(prints, "Foot", mid, FOOT, W, 60, 3)
	foot.Visible = false
	if not result.isBest and result.best > 0 then
		word(
			foot,
			"Best",
			"Best " .. tostring(result.best),
			Look.BIG,
			44,
			ink,
			if result.coins > 0 then 40 else W / 2,
			30,
			230,
			2,
			if result.coins > 0 then Enum.TextXAlignment.Left else nil
		)
	end
	if result.coins > 0 then
		local alone = result.isBest or result.best <= 0
		task.spawn(function()
			local text = "+" .. tostring(result.coins)
			local w = wide(text, Look.BIG, 44)
			if alive() then
				local x = if alone then W / 2 - (w + 54) / 2 else W - 40 - 46 - w
				word(foot, "Coins", text, Look.BIG, 44, ink, x, 30, 200, 2, Enum.TextXAlignment.Left)
				Goods.image(foot, "coin", x + w + 28, 28, Vector2.new(52, 54)).ZIndex = 2
			end
		end)
	end
	-- the paper shows through the print
	local wear = Goods.image(paper, "speck", mid, Shelf.LONG.Y / 2, Vector2.new(W - 30, Shelf.LONG.Y - 40))
	wear.ScaleType = Enum.ScaleType.Tile
	wear.TileSize = UDim2.fromOffset(200, 200)
	wear.ImageColor3 = if lost then hex("B4BACB") elseif result.isBest then hex("F9D98C") else hex("F6E8C8")
	wear.ImageTransparency = 0.15
	wear.ZIndex = 5
	local punched = group(paper, "Holes", mid, ROW, W, 50, 6)
	local stamps = group(paper, "Stamps", mid, BUS.Y + PLAN.Y / 2, PLAN.X, PLAN.Y, 6)
	local sewn = group(paper, "Thread", mid, BUS.Y + PLAN.Y / 2, PLAN.X, PLAN.Y, 7)
	-- the stub
	local text = group(press, "Text", W / 2, Shelf.STUB.Y / 2, W, Shelf.STUB.Y, 3)
	word(text, "Shade", "Again", Look.BIG, 62, Color3.new(0, 0, 0), W / 2 + 2, Shelf.STUB.Y / 2 + 7, 300, 1).TextTransparency =
		0.72
	word(text, "Word", "Again", Look.BIG, 62, Look.CREAM, W / 2, Shelf.STUB.Y / 2 + 3, 300, 2)
	local input = UserInputService.PreferredInput
	if input ~= Enum.PreferredInput.Touch then
		local tag = group(press, "Key", W - 58, Shelf.STUB.Y / 2 + 4, 56, 60, 3)
		Goods.image(tag, "key", 28, 30)
		word(
			tag,
			"Letter",
			if input == Enum.PreferredInput.Gamepad then "A" else "E",
			Look.CALM,
			25,
			hex("4A2A16"),
			28,
			33,
			40,
			2
		)
		tag.Rotation = 5
	end

	-- ------------------------------------------------------------ hanging
	local sway = Move.spring(0, 5.2, 0.09)
	local fallen: number | false = false
	local t = 0
	local calm = Move.calm()
	Move.run(function(dt)
		if not all.Parent then
			return false
		end
		t += dt
		if fallen then
			-- torn off: the stub first, then the rest slides out of the machine
			local a = t - fallen
			press.Position = UDim2.fromOffset(mid - 26 * a, Shelf.LONG.Y + Shelf.STUB.Y / 2 + 40 * a + 1700 * a * a)
			press.Rotation = -26 * a
			local b = math.max(0, a - 0.1)
			paper.Position = UDim2.fromOffset(30 * b, H + 1500 * b * b)
			paper.Rotation = 7 * b
			if a > 0.95 then
				all:Destroy()
				falling = false
				if page == all then
					page = nil
				end
				return false
			end
			return true
		end
		if not calm then
			hang.Rotation = sway:step(dt) + math.sin(t * 0.9) * 0.16
		end
		return true
	end)
	local function push(k2: number)
		if not calm then
			sway.v += k2
		end
	end

	-- ------------------------------------------------------------ printing
	local function feed(to: number, seconds: number)
		Machine.crank(0.5)
		Machine.jolt(0.55)
		Move.sound("ui_print")
		Move.to(
			paper,
			seconds,
			{ Position = UDim2.fromOffset(0, H - H + to) },
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out
		)
	end
	paper.Position = UDim2.fromOffset(0, 0)
	paper.Visible = false
	Machine.show("middle")
	if small then
		Machine.small(k, 26)
	end
	local function tear()
		if not alive() or falling then
			return
		end
		go = nil
		falling = true
		fallen = t
		run += 1
		press.Modal = false
		Move.sound("ui_tear")
		Machine.jolt(1.4)
		for i = 1, 7 do
			chad(paper, EDGE + i * W / 8 + math.random(-20, 20), Shelf.LONG.Y, sheet.ImageColor3:Lerp(Look.PAPER, 1))
		end
		Move.delay(0.3, Machine.show, nil)
		again()
	end
	Move.button(press, { act = tear, hover = 1.018, press = 0.985, lean = 0.7, sound = "ui_press" })

	task.spawn(function()
		Move.wait(0.1)
		local since = os.clock()
		while not Machine.ready() and os.clock() - since < 1 do
			task.wait()
		end
		-- never print without paper
		local need = { "long" .. look, "stub" .. look, "bus", "strand" }
		while os.clock() - since < 9 do
			local all_ = true
			for _, n in need do
				all_ = all_ and Goods.has(n)
			end
			if all_ then
				break
			end
			task.wait()
		end
		if not alive() then
			return
		end
		paper.Visible = true
		feed(238, 0.24)
		Move.wait(0.16)
		strike(number, 1.12, 0.07)
		push(3)
		Move.wait(0.22)
		if not alive() then
			return
		end
		feed(484, 0.24)
		bus.Visible = true
		Move.wait(0.26)
		if not alive() then
			return
		end
		row.Visible = true
		foot.Visible = true
		feed(H - 1, 0.32)
		Move.wait(0.22)
		go = tear
		Move.sound("ui_done")
		-- who sat where
		local riders: { any } = result.riders or {}
		local taken: { [string]: boolean } = {}
		for _, r in riders do
			if r.row then
				taken[r.row .. r.side] = true
			end
		end
		for _, r in riders do
			if not r.row then
				for i = 0, 9 do
					local rr, ss = math.floor(i / 2) + 1, if i % 2 == 0 then "L" else "R"
					if not taken[rr .. ss] then
						taken[rr .. ss] = true
						r.row, r.side = rr, ss
						break
					end
				end
			end
		end
		table.sort(riders, function(a: any, b: any)
			return (a.row or 9) * 2 + (if a.side == "L" then 0 else 1)
				> (b.row or 9) * 2 + (if b.side == "L" then 0 else 1)
		end)
		for i, r in riders do
			if not alive() then
				return
			end
			if r.row then
				local p = Shelf.seat(r.row, r.side) * BIG
				local s = group(stamps, "Home", p.X + (i * 7 % 5) - 2, p.Y + (i * 11 % 5) - 2, FACE, FACE, 1)
				s.Rotation = (i * 47 % 34) - 17
				-- a clean round spot, so that the seat does not show through
				local spot0 = group(s, "Spot", FACE / 2, FACE / 2, FACE * 0.87, FACE * 0.87, 0)
				spot0.BackgroundTransparency = 0.12
				spot0.BackgroundColor3 = if result.isBest then hex("FFF0C4") else hex("FFF7E6")
				local round0 = Instance.new("UICorner")
				round0.CornerRadius = UDim.new(1, 0)
				round0.Parent = spot0
				local face = Goods.image(s, "home_" .. r.kind, FACE / 2, FACE / 2, Vector2.new(FACE, FACE))
				face.ImageColor3 = if (r.version or 1) > 1 then hex("B9761A") else (Look.KIND[r.kind] or Look.CORAL)
				strike(s, 1.8, 0.09)
				Move.sound("ui_stamp", 0.7)
				-- and its hole at the edge
				local spot = spots[i]
				if spot then
					local size = if few then 38 else math.max(9, gap * 1.05)
					local h = Goods.image(punched, "hole", spot.X, spot.Y, Vector2.new(size, size))
					h.ZIndex = 5
					if few then
						chad(paper, EDGE + spot.X, ROW + spot.Y - 25, Look.PAPER)
					end
				end
				Machine.jolt(0.12)
				push(if i % 2 == 0 then 0.7 else -0.7)
				Move.wait(math.min(0.12, 0.8 / #riders))
			end
		end
		Move.wait(0.18)

		-- where the ones who never got on sat
		local trail: { any } = result.trail or {}
		local order: { number } = {}
		for _, s in trail do
			if not table.find(order, s.id) then
				table.insert(order, s.id)
			end
		end
		for _, id in order do
			local at = Vector2.zero
			local n = 0
			for _, s in trail do
				if s.id == id and alive() then
					local p = Shelf.seat(s.row, s.side) * BIG + Vector2.new(0, if s.side == "L" then 33 else -33)
					if n > 0 then
						thread(sewn, at, p, if n % 2 == 0 then 24 else -17, alive)
					end
					cross(sewn, p)
					Move.sound("ui_stitch", 0.8)
					at = p
					n += 1
				end
			end
			if not alive() or n == 0 then
				return
			end
			if result.lost and result.lost.id == id then
				thread(sewn, at, WHEEL, 15, alive)
				-- round and round the wheel
				local round = { WHEEL }
				for i = 1, 9 do
					table.insert(round, WHEEL + Vector2.new(math.cos(i * 1.9), math.sin(i * 1.9)) * (17 + i % 3 * 4))
				end
				path(sewn, round, alive)
			elseif (result.right or 0) > 0 then
				-- out of the door, the end hangs loose
				local d = DOOR
				path(sewn, {
					at,
					(at + d) / 2 + Vector2.new(6, 6),
					d + Vector2.new(-3, -14),
					d + Vector2.new(2, 14),
					d + Vector2.new(-9, 38),
					d + Vector2.new(9, 50),
					d + Vector2.new(17, 36),
					d + Vector2.new(5, 32),
					d + Vector2.new(6, 52),
				}, alive)
			end
		end
		if not alive() then
			return
		end
		if lost then
			-- and then it had the wheel
			local flood = Goods.image(paper, "flood", 0, 0)
			-- the wheel on the paper, and where it is in the picture of the ink
			local wheel = Vector2.new(350 - 260, 118 - 165)
			local home = Vector2.new(BUS.X + WHEEL.X, BUS.Y + WHEEL.Y) - wheel
			flood.Position = UDim2.fromOffset(home.X, home.Y)
			flood.ZIndex = 8
			flood.ImageTransparency = 0.4
			local grow = Move.scale(flood, 0.12)
			local at = Move.spring(0.12, 7, 0.8)
			at.to = 1
			Move.sound("ui_ink")
			Move.run(function(dt)
				if not flood.Parent then
					return false
				end
				local s = at:step(dt)
				grow.Scale = s
				flood.ImageTransparency = math.clamp(0.4 - s, 0, 1)
				flood.Position = UDim2.fromOffset(home.X + wheel.X * (1 - s), home.Y + wheel.Y * (1 - s))
				return not Move.rests(at)
			end)
			Move.wait(0.75)
			if not alive() then
				return
			end
			local eyes = group(paper, "Eyes", home.X + wheel.X - 4, home.Y + wheel.Y + 2, 70, 40, 9)
			for _, s in { -1, 1 } do
				local e = group(eyes, "Eye", 35 + s * 13, 20, 11, 17, 1)
				e.BackgroundTransparency = 0
				e.BackgroundColor3 = hex("FFE9A0")
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(1, 0)
				c.Parent = e
				local g = Goods.image(e, "dot", 5.5, 8.5, Vector2.new(46, 46))
				g.ImageColor3 = hex("FFC85A")
				g.ImageTransparency = 0.55
				g.ZIndex = 0
			end
			local function lids(open: number, seconds: number)
				for _, e in eyes:GetChildren() do
					Move.to(e, seconds, { Size = UDim2.fromOffset(11, 17 * open) })
				end
			end
			lids(0, 0)
			Move.wait(0.03)
			lids(1, 0.18)
			Move.sound("ui_eyes")
			while alive() do
				Move.wait(2 + math.random() * 2.4)
				lids(0.06, 0.07)
				Move.wait(0.11)
				lids(1, 0.12)
			end
		elseif result.isBest then
			-- the big stamp comes down
			local center = Vector2.new(EDGE + W - 104, 152)
			local tool = Goods.image(paper, "stamper", center.X, center.Y)
			tool.ZIndex = 12
			local a, b = center + Vector2.new(170, -200), center + Vector2.new(0, -112)
			tool.Rotation = 16
			tool.Position = UDim2.fromOffset(a.X, a.Y)
			tool.ImageTransparency = 1
			Move.to(tool, 0.12, { ImageTransparency = 0 })
			Move.to(
				tool,
				0.3,
				{ Position = UDim2.fromOffset(b.X + 10, b.Y - 70), Rotation = -8 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out
			)
			Move.wait(0.34)
			Move.to(
				tool,
				0.09,
				{ Position = UDim2.fromOffset(b.X, b.Y), Rotation = -12 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Move.wait(0.09)
			if not alive() then
				return
			end
			Move.sound("ui_best")
			Machine.jolt(1.6)
			push(-14)
			local seal = group(paper, "Seal", center.X, center.Y, 236, 236, 7)
			Move.scale(seal, 0.8)
			seal.Rotation = -12
			local mark2 = Goods.image(seal, "stamp", 118, 118)
			mark2.ImageColor3 = hex("B8322A")
			word(seal, "Word", "Best", Look.BIG, 48, hex("B8322A"), 118, 78, 180, 2)
			local n = word(seal, "N", tostring(people), Look.BIG, 100, hex("B8322A"), 118, 146, 180, 2)
			n.TextTransparency = 0.08
			Move.wait(0.1)
			Move.to(
				tool,
				0.3,
				{ Position = UDim2.fromOffset(a.X + 60, a.Y - 60), Rotation = 20, ImageTransparency = 1 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Move.delay(0.35, function()
				tool:Destroy()
			end)
		end
	end)
end

return Ticket
