--!strict
--[[ Trip: what comes after a trip.
  Trip.build(parent)
  Trip.ticket(data, done, me)    the shift report on its clipboard. It swings in beside you, never stops you and stays until Close
  Trip.over(data, done)          the run is over: one button
  Trip.hide()  Trip.isOpen()     isOpen: only when the mouse belongs to it
data = "ticket" and "over" of docs/contract.md. me = { user, animal, stripe, kids?, photo? } ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Desk = require(script.Parent.Desk)
local Drawing = require(script.Parent.Drawing)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Portrait = require(script.Parent.Portrait)
local Set = require(script.Parent.Set)

local Trip = {}
export type Me = {
	user: string,
	animal: string,
	stripe: number,
	plan: any,
	crew: { [number]: { animal: string, stripe: number } },
}
local parent: Instance
local open: Desk.Desk? = nil
local mine = false -- the open one wants the mouse
local run = 0

local GREEN, GREY, BLUE = Color3.fromHex("2C7A5C"), Color3.fromHex("6A5A52"), Color3.fromHex("2A4BA0")

-- how high a button has to be on this screen, units: at least 58 pixels under a thumb
local LEAST = 0.44
local function thumb(w: number, h: number, usual: number): number
	return math.max(usual, 58 / Set.fit(w, h, LEAST))
end
function Trip.build(p: Instance)
	parent = p
end
function Trip.isOpen(): boolean
	return open ~= nil and mine
end
-- on a phone the report lies over the whole picture: nothing small stands behind it or looks out above it
function Trip.covers(): boolean
	return open ~= nil and Set.small()
end
function Trip.hide(way: string?)
	run += 1
	local d = open
	if d then
		open = nil
		d.close(way or "left")
	end
end

-- falls onto the paper from above and lies there a little crooked
local function land(f: GuiObject, angle: number, from: number?)
	local s = f:FindFirstChildOfClass("UIScale") or Move.scale(f, 1)
	local rest = s.Scale
	local k = Move.spring(from or 1.55, 21, 0.62)
	k.to = 1
	local r = Move.spring(angle + 16, 15, 0.5)
	r.to = angle
	f.Visible = true
	Move.run(function(dt)
		if not f.Parent then
			return false
		end
		s.Scale = rest * k:step(dt)
		f.Rotation = r:step(dt)
		return not (Move.rests(k) and Move.rests(r))
	end)
end
-- a rubber stamp comes down: large and faint, then hard on the paper
local function stamp(f: GuiObject, d: Desk.Desk, hard: number)
	local s = f:FindFirstChildOfClass("UIScale") or Move.scale(f, 1)
	local rest = s.Scale
	f.Visible = true
	s.Scale = rest * 1.9
	Move.to(s, 0.1, { Scale = rest }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Move.delay(0.1, function()
		if d.open then
			d.jolt(-hard)
			d.turn.v += hard * 0.5
			Move.sound("signs_stamp", math.min(1, hard / 12))
		end
	end)
end

-- the board with its sheet and its clip, 620 x 700
local function board(f: Frame, x: number, y: number): Frame
	local b = Set.frame(f, "Board", 620, 700, x, y, 3)
	Set.image(b, "board", 310, 350, 1)
	Set.sheet(b)
	Set.image(b, "clip", 306, 50, 8)
	return b
end
local function rule(f: Frame, y: number, thick: number, colour: Color3)
	local l = Instance.new("Frame")
	l.Name = "Rule"
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(308, y)
	l.Size = UDim2.fromOffset(474, thick)
	l.BackgroundColor3 = colour
	l.BorderSizePixel = 0
	l.ZIndex = 3
	l.Rotation = -0.3
	l.Parent = f
end
-- On a phone: one wide flat sheet, so that every letter is at least 22 pixels high. 900 x 440
local function sheet(f: Frame): Frame
	local b = Set.frame(f, "Board", 900, 440, 450, 220, 3)
	for i, colour in { Color3.fromHex("2A2145"), Color3.fromHex("FFF6E0") } do
		local s = Instance.new("Frame")
		s.Name = "Paper"
		s.BorderSizePixel = 0
		s.BackgroundColor3 = colour
		s.Position = UDim2.fromOffset((i - 1) * 6, (i - 1) * 6)
		s.Size = UDim2.new(1, (1 - i) * 12, 1, (1 - i) * 12)
		s.ZIndex = i
		s.Parent = b
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 24 - i * 3)
		c.Parent = s
	end
	return b
end
local function line(f: Frame, y: number, text: string): TextLabel
	Set.text(f, text, 32, Look.INK, 606 + 90, y, 180, 44, { font = Look.CALM, left = true })
	return Set.text(f, "", 42, Look.INK, 862 - 60, y - 1, 120, 50, { right = true })
end
-- "Kids home ........ 4 of 4"
-- The dots start at one place in every row: how wide a word is, is only known once its letters are there.
local function row(f: Frame, y: number, text: string, w: number, size: number?): TextLabel
	local tall = size or 25
	Set.text(f, text, tall, Look.INK, 72 + 150, y, 300, 40, { font = Look.CALM, left = true, scaled = false })
	local from = 6.7 * tall
	local room = w - from - 96
	local dots = Set.text(
		f,
		string.rep(".", math.max(0, math.floor(room / 3.9))),
		25,
		Color3.fromHex("A89880"),
		72 + from + 150,
		y,
		300,
		32,
		{ font = Look.CALM, left = true, scaled = false }
	)
	dots.Name = "Dots"
	return Set.text(f, "", tall + 11, Look.INK, 72 + w - 60, y - 1, 120, 46, { right = true, scaled = false })
end
local function count(l: TextLabel, to: number, say: (number) -> string, seconds: number)
	local t = 0
	Move.run(function(dt)
		if not l.Parent then
			return false
		end
		t += dt / seconds
		local k = math.min(1, t)
		local n = math.round(to * (1 - (1 - k) ^ 2))
		local text = say(n)
		if l.Text ~= text then
			l.Text = text
			Move.sound("signs_count", 0.25)
		end
		return k < 1
	end)
end

type Shot = { kid: string, home: boolean, who: Portrait.Who }
local function polaroid(f: Frame, s: Shot, x: number, y: number, w: number): Frame
	local p = Set.frame(f, "Photo", 150, 176, x, y, 4)
	Move.scale(p, w / 134)
	Set.image(p, "polaroid", 75, 88, 1)
	local who = Set.kid(p, s.kid, 72, 78, 106, { z = 2 })
	Portrait.put(p, s.who, 72, 72, 114, 114, { z = 2, painted = who, grey = not s.home })
	Set.image(p, "polaglass", 75, 88, 3)
	if not s.home then
		-- still out there somewhere: grey
		for _, i in who:GetDescendants() do
			if i:IsA("ImageLabel") then
				i.ImageColor3 = i.ImageColor3:Lerp(Color3.fromHex("5A6470"), 0.72)
			end
		end
	end
	p.Visible = false
	return p
end
local function homeStamp(p: Frame, k: number): Frame
	local h = Set.frame(p, "Stamp", 130, 54, 74, 142, 6)
	Move.scale(h, k)
	Set.image(h, "homestamp", 65, 27, 1)
	local label = Words.get("ui_rep_home_stamp")
	if label ~= "" then
		Set.text(h, label, 30, GREEN, 65, 28, 100, 32, { z = 2 })
	end
	h.Rotation = math.random(-9, 5)
	h.Visible = false
	return h
end

-- one word for the trip
function Trip.word(home: number, of: number, aliens: number, coming: number): string
	if of > 0 and home >= of and aliens >= coming then
		return "ui_word_4"
	end
	local k = home / math.max(1, of) + math.min(aliens, coming) * 0.12
	return if k >= 0.95 then "ui_word_3" elseif k >= 0.6 then "ui_word_2" else "ui_word_1"
end

function Trip.ticket(data: any, done: () -> (), me: Me)
	Trip.hide()
	mine = false
	run += 1
	local now = run
	-- the kids and the numbers
	local shots: { Shot } = {}
	for _, h in data.home or {} do
		table.insert(shots, { kid = h.kid, home = true, who = Portrait.look(me.plan, h.kid) })
	end
	for _, m in data.missed or {} do
		local kid = if type(m) == "table" then m.kid else m
		table.insert(shots, { kid = kid, home = false, who = Portrait.look(me.plan, kid) })
	end
	local home, of = #(data.home or {}), #shots
	local aliens = data.aliens or 0
	if not data.aliens then
		for _, p in data.photos or {} do
			if p.what == "box" or p.what == "boxed" or p.what == "alien" then
				aliens += 1
			end
		end
	end
	local small = Set.small()
	local star = data.star
	local d: Desk.Desk
	d = Desk.open(parent, {
		name = "Report",
		w = if star or small then 900 else 640,
		h = if small then 440 else 720,
		x = if small then 0.5 else 0.27,
		y = 0.5,
		from = "left",
		turn = if small then 0 else -1.6,
		still = true,
		speed = 8,
		least = if small then 1 else LEAST,
	})
	open = d
	local f = d.frame
	local b = if small then sheet(f) else board(f, 310, 356)
	-- low on the board, clear of the photographs, and never lower than a thumb needs
	-- how far this crew has come together, when that is another number
	if (data.crew or 0) > 0 and data.crew ~= data.best then
		Set.text(
			b,
			Words.get("ui_run_crew", { n = data.crew }),
			26,
			GREY,
			if small then 190 else 308,
			if small then 424 else 662,
			360,
			34,
			{ font = Look.CALM }
		)
	end
	local tall = if small then 58 / Set.fit(900, 440, 1) else thumb(if star then 900 else 640, 720, 72)
	local px, py = if small then 734 else 310, if small then 414 - tall / 2 else 724 - tall / 2
	local put = Desk.plate(f, Words.get("set_close"), px, py, 240, tall, function()
		if run == now and d.open then
			open = nil
			d.close("left")
			Move.sound("signs_away", 0.5)
			done()
		end
	end)
	put.Name = "Close"
	local title = Words.get("ui_rep_title")
	if small then
		Set.text(
			b,
			Words.get("ui_trip_done", { n = data.trip }),
			56,
			Color3.fromHex("20345A"),
			136 + 170,
			52,
			340,
			64,
			{
				left = true,
			}
		)
	elseif title ~= "" then
		Set.text(b, title, 54, Color3.fromHex("20345A"), 72 + 170, 132, 340, 60, { left = true })
		Set.text(b, Words.get("ui_trip_done", { n = data.trip }), 34, Look.CORAL, 544 - 90, 138, 180, 40, {
			right = true,
		})
	else
		Set.text(
			b,
			Words.get("ui_trip_done", { n = data.trip }),
			52,
			Color3.fromHex("20345A"),
			72 + 170,
			132,
			340,
			60,
			{
				left = true,
			}
		)
	end
	if not small then
		rule(b, 168, 3.4, Color3.fromHex("20345A"))
	end
	-- the photographs: one row up to eight, then two
	local rows = if #shots > 8 then 2 else 1
	local per = math.max(1, math.ceil(#shots / rows))
	local w = math.min(if rows == 2 then 60 else 114, 474 / per - 5)
	local photos: { Frame } = {}
	for i, s in shots do
		local r, c = (i - 1) // per, (i - 1) % per
		local inRow = math.min(per, #shots - r * per)
		local x = 308 + (c - (inRow - 1) / 2) * math.min(w + 7, 474 / per)
		if small then
			local wide = math.min(if rows == 2 then 66 else 108, 536 / per - 5)
			local left = 40 + wide / 2 + c * math.min(wide + 9, 536 / per)
			photos[i] = polaroid(b, s, left, if rows == 2 then 132 + r * 92 else 162, wide)
		else
			photos[i] = polaroid(b, s, x + 2, if rows == 2 then 212 + r * 74 else 250, w)
		end
	end
	local coinLabel = Words.get("ui_trip_coins")
	local kids: TextLabel, box: TextLabel, coins: TextLabel
	if small then
		kids = line(b, 112, Words.get("ui_trip_home"))
		box = line(b, 176, Words.get("ui_rep_aliens"))
		coins = line(b, 240, coinLabel)
	else
		kids = row(b, 352, Words.get("ui_trip_home"), 276)
		box = row(b, 396, Words.get("ui_rep_aliens"), 276)
		coins = row(b, 440, coinLabel, 276)
	end
	if coinLabel == "" then
		Set.image(b, "coin", if small then 626 else 88, if small then 240 else 440, 3, if small then 0.9 else 0.72)
	end
	-- the word
	local word = Set.frame(b, "Word", 212, 108, if small then 400 else 458, if small then 338 else 396, 6)
	word.Rotation = -9
	word.Visible = false
	Set.image(word, "stampframe", 106, 54, 1, 1.04, Look.CORAL)
	local said = Trip.word(home, of, aliens, 2)
	Set.text(word, Words.get(said), 50, Look.CORAL, 106, 54, 166, 60, { z = 2 }).TextTransparency = 0.06
	-- the drawing waits behind the board (no thin handwriting caption; the picture speaks for itself)
	local paper: Frame? = nil
	if star then
		local who = me.crew[star.user] or { animal = me.animal, stripe = me.stripe }
		local p = Drawing.put(
			f,
			who.animal,
			who.stripe,
			star.what,
			"",
			if small then 150 else 430,
			if small then 326 else 520,
			if small then 5 else 1
		)
		Move.scale(p, if small then 0.52 else 0.92)
		p.Visible = not small
		p.Rotation = 2
		paper = p
	end

	task.spawn(function()
		local function still(): boolean
			return run == now and d.open
		end
		Move.wait(0.55)
		local gap = math.clamp(3.4 / math.max(1, #photos), 0.26, 0.62)
		for i, p in photos do
			if not still() then
				return
			end
			land(p, ((i * 37) % 9) - 4.5)
			Move.sound("signs_photo", 0.6)
			if shots[i].home and Words.get("ui_rep_home_stamp") ~= "" then
				Move.delay(gap * 0.55, function()
					if still() then
						stamp(homeStamp(p, 1.02), d, 3)
					end
				end)
			end
			Move.wait(gap)
		end
		Move.wait(0.25)
		if not still() then
			return
		end
		count(kids, home, function(n)
			return Words.get("ui_rep_of", { n = n, m = of })
		end, 0.35)
		Move.wait(0.3)
		count(box, aliens, tostring, 0.25)
		Move.wait(0.25)
		count(coins, data.coins or 0, tostring, 0.7)
		Move.wait(0.8)
		if not still() then
			return
		end
		stamp(word, d, 13)
		Move.wait(0.6)
		local p = paper
		if p and still() then
			-- slides out from below the board and stays a little crooked
			local k = Move.spring(0, 7, 0.6)
			k.to = 1
			Move.sound("signs_drawing", 0.8)
			Move.run(function(dt)
				if not p.Parent then
					return false
				end
				local x = k:step(dt)
				if small then
					-- there is no room beside the sheet: it lies on it
					p.Visible = true
					p.Rotation = 14 - 18 * x
				else
					p.Position = UDim2.fromOffset(430 + 322 * x, 520 - 10 * x)
					p.Rotation = 2 + 5 * x
				end
				return not Move.rests(k)
			end)
		end
		-- it stays until you put it away, or until the bus drives out of the gate: nobody reads a report that leaves by itself
	end)
end

function Trip.over(data: any, done: (string) -> ())
	Trip.hide()
	mine = true
	run += 1
	local now = run
	local small = Set.small()
	local d: Desk.Desk
	local gone = false
	local born = os.clock()
	local function go()
		-- whoever still held E when it ended has not read anything yet
		if gone or run ~= now or os.clock() - born < 1.4 then
			return
		end
		gone = true
		open = nil
		d.close("below")
		done("workshop")
	end
	d = Desk.open(parent, {
		name = "Over",
		w = if small then 900 else 660,
		h = if small then 440 else 800,
		y = 0.5,
		from = "above",
		turn = if small then 0 else 1.2,
		speed = 8,
		least = if small then 1 else LEAST,
		key = go,
	})
	open = d
	local b = if small then sheet(d.frame) else board(d.frame, 330, 356)
	Set.text(
		b,
		Words.get(if data.why == "fired" then "ui_fired_title" else "ui_run_over"),
		if small then 50 else 60,
		Color3.fromHex("20345A"),
		if small then 346 else 308, -- beside the buttons of Roblox
		if small then 58 else 136,
		if small then 420 else 470,
		66,
		{ left = small }
	)
	if not small then
		rule(b, 176, 3.4, Color3.fromHex("20345A"))
	end
	-- how far: the largest thing on the sheet
	local n = Set.text(
		b,
		Words.get("ui_run_reached", { n = data.trip }),
		116,
		Look.INK,
		if small then 280 else 308,
		if small then 176 else 254,
		460,
		130,
		{ left = small }
	)
	n.Visible = false
	-- why it ended: printed, in the darkest ink there is
	Set.text(
		b,
		Words.get(
			if data.why == "storm"
				then "ui_lost_storm"
				elseif data.why == "fired" then "ui_fired_line"
				else "ui_lost_courage"
		),
		32,
		Look.INK,
		if small then 300 else 308,
		if small then 296 else 352,
		if small then 500 else 430,
		76,
		{ font = Look.CALM, line = 1, left = small }
	)
	local kids: TextLabel, coins: TextLabel
	if small then
		kids = line(b, 112, Words.get("ui_trip_home"))
		coins = line(b, 176, Words.get("ui_trip_coins"))
		if Words.get("ui_trip_coins") == "" then
			Set.image(b, "coin", 626, 176, 3, 0.9)
		end
	else
		rule(b, 408, 1.6, GREY)
		kids = row(b, 448, Words.get("ui_trip_home"), 472, 31)
		coins = row(b, 504, Words.get("ui_trip_coins"), 472, 31)
	end
	kids.Text, coins.Text = "0", "0"
	local best = Set.frame(b, "Best", 300, 100, if small then 190 else 308, if small then 370 else 590, 6)
	best.Rotation = -5
	best.Visible = false
	Set.nine(best, "stampframe", 150, 50, 300, 92, 24, 1).ImageColor3 = if data.isBest then Look.CORAL else BLUE
	Set.text(
		best,
		Words.get("ui_run_best", { n = data.best or data.trip }),
		36,
		if data.isBest then Look.CORAL else BLUE,
		150,
		50,
		250,
		44,
		{ z = 2 }
	)
	local tall = if small then 58 / Set.fit(900, 440, 1) else thumb(660, 800, 96)
	local button = Desk.plate(
		d.frame,
		Words.get("ui_run_shop"),
		if small then 714 else 330,
		if small then 414 - tall / 2 else 778 - tall / 2,
		if small then 280 else 320,
		tall,
		go,
		"E"
	)
	button.Name = "Go"
	Desk.first(button)
	task.spawn(function()
		Move.wait(0.7)
		if d.open then
			land(n, 0, 1.6)
			d.jolt(-6)
			Move.sound("signs_stamp", 0.7)
			count(kids, data.kids or 0, tostring, 0.6)
			count(coins, data.coins or 0, tostring, 0.6)
		end
		Move.wait(0.7)
		-- nobody needs a stamp that says nought
		if d.open and (data.best or 0) > 0 then
			stamp(best, d, if data.isBest then 14 else 6)
		end
	end)
end

function Trip.pay(_: Instance, _: number, _: Vector3) end
function Trip.coins(_: Instance, _: number, _: boolean) end

return Trip
