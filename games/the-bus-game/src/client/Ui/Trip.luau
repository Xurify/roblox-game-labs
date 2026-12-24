--!strict
--[[ Trip: what comes after a trip.
  Trip.build(parent)
  Trip.ticket(data, done, me)    the shift report on its clipboard. It swings in beside you and never stops you
  Trip.over(data, done)          the run is over: one button
  Trip.hide()  Trip.isOpen()     isOpen: only when the mouse belongs to it
data = "ticket" and "over" of docs/contract.md. me = { user, animal, stripe, kids?, photo? } ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Desk = require(script.Parent.Desk)
local Drawing = require(script.Parent.Drawing)
local Goods = require(script.Parent.Goods)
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

function Trip.build(p: Instance)
	parent = p
end
function Trip.isOpen(): boolean
	return open ~= nil and mine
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
	-- plain paper first: whoever loses in the first minute is there before the painted sheet is
	local plain = Set.frame(b, "Paper", 520, 596, 312, 378, 2)
	plain.BackgroundTransparency, plain.BackgroundColor3 = 0, Color3.fromHex("F8ECD0")
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 6)
	round.Parent = plain
	Goods.hurry("repsheet")
	Set.image(b, "repsheet", 316, 382, 2)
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
	Set.text(h, Words.get("ui_rep_home_stamp"), 30, GREEN, 65, 28, 100, 32, { z = 2 })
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
		w = if star then 900 else 640,
		h = 720,
		x = if small then 0.3 else 0.27,
		y = 0.5,
		from = "left",
		turn = -1.6,
		still = true,
		speed = 8,
		least = 0.44,
	})
	open = d
	local f = d.frame
	local b = board(f, 310, 356)
	Set.text(b, Words.get("ui_rep_title"), 54, Color3.fromHex("20345A"), 72 + 170, 132, 340, 60, { left = true })
	Set.text(b, Words.get("ui_trip_done", { n = data.trip }), 34, Look.CORAL, 544 - 90, 138, 180, 40, { right = true })
	rule(b, 168, 3.4, Color3.fromHex("20345A"))
	-- the photographs: one row up to eight, then two
	local rows = if #shots > 8 then 2 else 1
	local per = math.max(1, math.ceil(#shots / rows))
	local w = math.min(if rows == 2 then 60 else 114, 474 / per - 5)
	local photos: { Frame } = {}
	for i, s in shots do
		local r, c = (i - 1) // per, (i - 1) % per
		local inRow = math.min(per, #shots - r * per)
		local x = 308 + (c - (inRow - 1) / 2) * math.min(w + 7, 474 / per)
		photos[i] = polaroid(b, s, x + 2, if rows == 2 then 212 + r * 74 else 250, w)
	end
	local kids = row(b, 352, Words.get("ui_trip_home"), 276)
	local box = row(b, 396, Words.get("ui_rep_aliens"), 276)
	local coins = row(b, 440, Words.get("ui_trip_coins"), 276)
	-- the word
	local word = Set.frame(b, "Word", 212, 108, 458, 396, 6)
	word.Rotation = -9
	word.Visible = false
	Set.image(word, "stampframe", 106, 54, 1, 1.04, Look.CORAL)
	local said = Trip.word(home, of, aliens, 2)
	Set.text(word, Words.get(said), 50, Look.CORAL, 106, 54, 166, 60, { z = 2 }).TextTransparency = 0.06
	rule(b, 480, 1.6, GREY)
	-- one line by hand
	local remark: TextLabel? = nil
	local name: ImageLabel? = nil
	if data.remark and Words.has(data.remark.id) then
		Set.text(b, Words.get("ui_rep_from_" .. data.remark.by), 20, GREY, 72 + 150, 504, 300, 26, {
			font = Look.CALM,
			left = true,
		})
		local l = Set.text(b, Words.get(data.remark.id), 32, BLUE, 308, 556, 468, 74, { font = Look.HAND, line = 0.92 })
		l.Rotation = -1.4
		l.MaxVisibleGraphemes = 0
		remark = l
		local q = Set.image(b, "squiggle", 466, 622, 3)
		q.Visible = false
		name = q
	end
	-- the drawing waits behind the board
	local paper: Frame? = nil
	if star then
		local who = me.crew[star.user] or { animal = me.animal, stripe = me.stripe }
		local text = Words.get("thx_" .. star.what .. "_" .. (1 + (data.trip or 1) % 2))
		local p = Drawing.put(f, who.animal, who.stripe, star.what, text, 430, 520, 1)
		Move.scale(p, 0.92)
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
			if shots[i].home then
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
		local l, q = remark, name
		if l and q then
			local n = utf8.len(l.Text) or #l.Text
			local t = 0
			Move.sound("signs_pen", 0.5)
			Move.run(function(dt)
				t += dt
				l.MaxVisibleGraphemes = math.floor(t * 34)
				if t * 34 > n then
					l.MaxVisibleGraphemes = -1
					q.Visible = true
				end
				return l.Parent ~= nil and t * 34 <= n
			end)
			Move.wait(n / 34 + 0.35)
		end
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
				p.Position = UDim2.fromOffset(430 + 322 * x, 520 - 10 * x)
				p.Rotation = 2 + 5 * x
				return not Move.rests(k)
			end)
		end
		Move.wait(9)
		if still() then
			open = nil
			d.close("left")
			Move.sound("signs_away", 0.5)
			done()
		end
	end)
end

function Trip.over(data: any, done: (string) -> ())
	Trip.hide()
	mine = true
	run += 1
	local now = run
	local d: Desk.Desk
	local gone = false
	local function go()
		if gone or run ~= now then
			return
		end
		gone = true
		open = nil
		d.close("below")
		done("workshop")
	end
	d = Desk.open(parent, {
		name = "Over",
		w = 660,
		h = 800,
		y = 0.5,
		from = "above",
		turn = 1.2,
		speed = 8,
		least = 0.44,
		key = go,
	})
	open = d
	local b = board(d.frame, 330, 356)
	Set.text(
		b,
		Words.get(if data.why == "fired" then "ui_fired_title" else "ui_run_over"),
		60,
		Color3.fromHex("20345A"),
		308,
		136,
		470,
		66,
		{}
	)
	rule(b, 176, 3.4, Color3.fromHex("20345A"))
	-- how far: the largest thing on the sheet
	local n = Set.text(b, Words.get("ui_run_reached", { n = data.trip }), 116, Look.INK, 308, 254, 460, 130, {})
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
		308,
		352,
		430,
		76,
		{ font = Look.CALM, line = 1 }
	)
	rule(b, 408, 1.6, GREY)
	local kids = row(b, 448, Words.get("ui_trip_home"), 472, 31)
	local coins = row(b, 504, Words.get("ui_trip_coins"), 472, 31)
	kids.Text, coins.Text = "0", "0"
	local best = Set.frame(b, "Best", 300, 100, 308, 590, 6)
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
	local button = Desk.plate(d.frame, Words.get("ui_run_shop"), 330, 730, 320, 96, go, "E")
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
