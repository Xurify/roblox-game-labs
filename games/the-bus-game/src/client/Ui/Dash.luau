--!strict
--[[ Dash: the numbers you have to keep an eye on, in one column. Flat, one colour each. What comes and goes: Sim/Gauge.
On the way they stand at the upper left, beside the windscreen; at Lou's at the lower right, beside the shelves.
  Dash.build(parent)
  Dash.calls(n)                          how many parents have rung
  Dash.caught(left?, need, done)         inside the storm: one large panel, nil takes it away
  Dash.step(dt, state?, kids, user, on)  on = nothing large is on the screen ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Gauge = require(ReplicatedStorage.Shared.Sim.Gauge)
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)
local Words = require(ReplicatedStorage.Shared.Words)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Dash = {}
local hex = Color3.fromHex
local NAVY, RED, CREAM, DIM = hex("2A2145"), hex("B23F34"), hex("FFF1D2"), hex("584E7A")
local W, H, TALL, GAP = 270, 68, 140, 8
local KINDS: { [string]: { icon: string, colour: Color3, word: string } } = {
	storm = { icon = "do_thunder", colour = hex("4F7FD0"), word = "hud_storm" },
	caught = { icon = "do_thunder", colour = hex("4F7FD0"), word = "hud_caught" },
	fuel = { icon = "do_drop", colour = hex("E58A1F"), word = "hud_fuel" },
	courage = { icon = "do_heart", colour = hex("D95E8B"), word = "hud_courage" },
	kids = { icon = "do_box", colour = hex("12908F"), word = "hud_kids" },
	calls = { icon = "do_phone", colour = hex("D34A38"), word = "hud_calls" },
	coins = { icon = "coin", colour = hex("F2B63A"), word = "" },
}
local ORDER = { "caught", "storm", "courage", "fuel", "kids", "calls", "coins" }

type Panel = {
	frame: Frame,
	size: UIScale,
	back: Frame,
	number: TextLabel,
	bar: Frame,
	fill: Frame,
	boxes: { Frame },
	row: Frame,
	word: TextLabel,
	wide: number,
	x: Move.Spring,
	y: Move.Spring,
	k: Move.Spring,
	pop: Move.Spring,
	high: number,
	last: number?,
	on: boolean,
	tense: boolean,
}
local panels: { [string]: Panel } = {}
local memory = Gauge.new()
local rows: { Gauge.Row } = {}
local since = 1
local rung = 0
local storm: { left: number, need: number, done: number }? = nil
local corner = "left"

local function round(o: GuiObject, by: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, by)
	c.Parent = o
end
local function flat(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: Color3,
	z: number
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = colour
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = z
	f.Parent = parent
	return f
end

-- What each key does at the wheel. A row goes as soon as you have used it
local KEYS = {
	{ id = "steer", word = "ctl_steer", keys = "A D", pad = "LS" },
	{ id = "brake", word = "ctl_brake", keys = "S", pad = "LT" },
	{ id = "horn", word = "hud_horn", keys = "F", pad = "B" },
	{ id = "leave", word = "ctl_leave", keys = "E", pad = "X" },
}
type Hint = { id: string, frame: Frame, letter: TextLabel, keys: string, pad: string, k: Move.Spring, y: Move.Spring }
local hints: { Hint } = {}
local used: { [string]: boolean } = {}
local drives = false
local K = Enum.KeyCode
local PRESS: { [Enum.KeyCode]: string } = {
	[K.A] = "steer",
	[K.D] = "steer",
	[K.S] = "brake",
	[K.ButtonL2] = "brake",
	[K.F] = "horn",
	[K.ButtonB] = "horn",
}
local ROW_W, ROW_H = 262, 54
local function keys(parent: Instance)
	for _, at in KEYS do
		local h = Set.frame(parent, "Key_" .. at.id, ROW_W, ROW_H, 0, 0, 4)
		h.AnchorPoint = Vector2.zero
		h.Visible = false
		Move.scale(h, 1)
		round(flat(h, "Back", 0, 0, ROW_W, ROW_H, NAVY, 1), 14)
		round(flat(h, "Key", 8, 8, 70, 38, hex("F2B63A"), 2), 9)
		local letter = Set.text(h, at.keys, 26, Look.INK, 43, 27, 64, 34, { z = 3 })
		Set.text(h, Words.get(at.word), 28, CREAM, 90 + 82, 27, 164, 36, { left = true, z = 3 })
		table.insert(hints, {
			id = at.id,
			frame = h,
			letter = letter,
			keys = at.keys,
			pad = at.pad,
			k = Move.spring(0, 11, 0.8),
			y = Move.spring(0, 13, 0.85),
		})
	end
	UserInputService.InputBegan:Connect(function(i)
		local id = PRESS[i.KeyCode]
		if drives and id then
			used[id] = true
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if drives and i.KeyCode == K.Thumbstick1 and math.abs(i.Position.X) > 0.5 then
			used.steer = true
		end
	end)
end
function Dash.build(parent: Instance)
	for _, id in ORDER do
		local kind = KINDS[id]
		local high = if id == "caught" then TALL else H
		local wide = if id == "coins" then 170 else W
		local f = Set.frame(parent, "Gauge_" .. id, wide, high, 0, 0, 4)
		f.AnchorPoint = Vector2.zero
		f.Visible = false
		local size = Move.scale(f, 1)
		local back = flat(f, "Back", 0, 0, wide, high, NAVY, 1)
		round(back, 14)
		local tile = flat(f, "Tile", 0, 0, H, H, kind.colour, 2)
		round(tile, 14)
		if id == "kids" then
			-- a school cap: that is what a kid looks like from far away
			Set.image(tile, "cap", H / 2, H / 2 + 1, 3, 0.86, hex("3E569A"))
			Set.image(tile, "capband", H / 2, H / 2 + 1, 4, 0.86, hex("FFF3DA"))
		else
			local icon = Set.image(tile, kind.icon, H / 2, H / 2, 3)
			local most = math.max(icon.Size.X.Offset, icon.Size.Y.Offset, 1)
			icon.Size = UDim2.fromOffset(icon.Size.X.Offset / most * 50, icon.Size.Y.Offset / most * 50)
		end
		local word = if kind.word ~= "" then Words.get(kind.word) else ""
		local said = Set.text(f, word, 25, CREAM, H + 14 + 70, 20, 140, 30, { left = true, z = 3 })
		local big = id == "caught"
		local number = Set.text(
			f,
			"",
			if big then 44 elseif id == "coins" then 38 else 29,
			CREAM,
			if big then H + 14 + 70 elseif id == "coins" then H + 48 else W - 64, -- ends where the bar ends
			if big then 56 elseif id == "coins" then H / 2 - 1 else 20,
			if id == "coins" then 86 elseif big then 140 else 96,
			if big then 46 else 40,
			{ right = id ~= "coins" and not big, left = id == "coins" or big, z = 3 }
		)
		local bar = flat(f, "Bar", H + 14, 42, W - H - 30, 14, DIM, 2)
		round(bar, 7)
		local fill = flat(bar, "Fill", 0, 0, 10, 14, CREAM, 3)
		round(fill, 7)
		bar.Visible = id == "storm" or id == "fuel" or id == "courage"
		local row = Set.frame(f, "Boxes", 1, 1, 0, 0, 3)
		row.AnchorPoint = Vector2.zero
		row.Position = UDim2.fromOffset(if big then 16 else H + 14, if big then 92 else 42)
		panels[id] = {
			frame = f,
			size = size,
			back = back,
			number = number,
			bar = bar,
			fill = fill,
			boxes = {},
			row = row,
			word = said,
			wide = wide,
			x = Move.spring(-1, 12, 0.8),
			y = Move.spring(0, 13, 0.85),
			k = Move.spring(1, 6, 1),
			pop = Move.spring(0, 18, 0.4),
			high = high,
			last = nil,
			on = false,
			tense = false,
		}
	end
	keys(parent)
end
-- On a phone the letters are at least 22 pixels high: a wider panel, larger words, the bar a little lower
local shaped = false
local function most(l: TextLabel, size: number)
	l.TextSize = size
	local c = l:FindFirstChildOfClass("UITextSizeConstraint")
	if c then
		c.MaxTextSize = size
	end
end
local function shape(small: boolean)
	if small == shaped then
		return
	end
	shaped = small
	W = if small then 318 else 270
	for id, p in panels do
		if id == "coins" then
			continue
		end
		local big = id == "caught"
		p.wide = W
		p.frame.Size, p.back.Size = UDim2.fromOffset(W, p.high), UDim2.fromOffset(W, p.high)
		p.word.Position = UDim2.fromOffset(H + (if small then 12 + 80 else 14 + 70), if small then 23 else 20)
		p.word.Size = UDim2.fromOffset(if small then 160 else 140, if small then 38 else 30)
		most(p.word, if small then 32 else 25)
		most(p.number, if big then 44 elseif small then 34 else 29)
		p.number.Position = UDim2.fromOffset(
			if big then H + 14 + 70 else W - (if small then 52 else 64),
			if big then 56 elseif small then 23 else 20
		)
		p.number.Size = UDim2.fromOffset(if big then 140 elseif small then 76 else 96, if big then 46 else 40)
		p.bar.Position = UDim2.fromOffset(H + 14, if small then 47 else 42)
		p.bar.Size = UDim2.fromOffset(W - H - 30, if small then 12 else 14)
		p.row.Position = UDim2.fromOffset(if big then 16 else H + 14, if big then 92 elseif small then 47 else 42)
		for _, b in p.boxes do
			b:Destroy()
		end
		p.boxes = {}
	end
end
function Dash.calls(n: number)
	rung = n
end
function Dash.caught(left: number?, need: number, done: number)
	if left and not storm then
		Move.sound("signs_storm", 1)
	elseif left and storm and done > storm.done then
		Move.sound("signs_lamp", 0.8)
	end
	storm = if left then { left = left, need = need, done = done } else nil
end

local function boxes(p: Panel, of: number, done: number, on: number, room: number, high: number)
	if #p.boxes ~= of then
		for _, b in p.boxes do
			b:Destroy()
		end
		p.boxes = {}
		local gap = if of > 8 then 3 else 5
		local wide = (room - gap * (of - 1)) / of
		for i = 1, of do
			local b = flat(p.row, "Box", (i - 1) * (wide + gap), 0, wide, high, DIM, 3)
			round(b, math.min(5, wide / 3))
			p.boxes[i] = b
		end
	end
	for i, b in p.boxes do
		b.BackgroundColor3 = if i <= done then CREAM elseif i <= done + on then hex("F2B63A") else DIM
	end
end
local function tell(p: Panel, row: Gauge.Row)
	local id: any = row.id
	local n = row.n
	local text = if id == "storm" or id == "caught"
		then Words.get("hud_seconds", { n = n or 0 })
		elseif row.of and id ~= "caught" then Words.get("hud_of", { n = n or 0, m = row.of })
		elseif n then tostring(n)
		else ""
	if p.number.Text ~= text then
		p.number.Text = text
		if p.on and p.last and id ~= "storm" and id ~= "caught" then
			p.pop.v += 3
			if id == "coins" then
				Move.sound("signs_coin", 0.5)
			end
		end
		p.last = n
	end
	p.k.to = row.k
	if row.of then
		boxes(
			p,
			row.of,
			row.done or 0,
			row.on or 0,
			if id == "caught" then W - 32 else W - H - 30,
			if id == "caught" then 30 else 14
		)
	end
	if row.tense ~= p.tense then
		p.tense = row.tense
		Move.to(p.back, 0.25, { BackgroundColor3 = if row.tense then RED else NAVY })
		if row.tense and p.on then
			p.pop.v += 4
			Move.sound("signs_urgent", 0.5)
		end
	end
end

-- the keys nobody finds by looking around
local drove = 0
function Dash.honked()
	used.horn = true
end
local function wheel(dt: number, on: boolean, f: number, v: Vector2)
	drives = on
	if on then
		drove += dt
	end
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	local y = v.Y - 22 * f
	for i = #hints, 1, -1 do
		local h = hints[i]
		-- how to get up is said for a moment only: nobody should do it while driving
		local gone = used[h.id] or drove > (if h.id == "leave" then 20 else 60)
		h.k.to = if on and drove > 1 and not gone then 1 else 0
		local k = h.k:step(dt)
		Set.fade(h.frame, k)
		if h.k.to > 0 then
			y -= ROW_H * f
			h.y.to = y
			y -= 7 * f
		end
		if k < 0.05 then
			h.y.x, h.y.v = h.y.to, 0
		end
		h.frame.Position = UDim2.fromOffset(22 * f - Set.slip(k, 22 * f), h.y:step(dt))
		local s = h.frame:FindFirstChildOfClass("UIScale")
		if s then
			s.Scale = f
		end
		local text = if pad then h.pad else h.keys
		if h.letter.Text ~= text then
			h.letter.Text = text
		end
	end
end

function Dash.step(dt: number, state: any, kids: () -> number, user: number, on: boolean)
	since += dt
	if since > 0.2 and state then
		since = 0
		rows = Gauge.read(memory, state, kids(), rung, user, os.clock(), Tune)
		local inside = storm
		if inside and state.phase == "caught" then
			local left = math.max(0, math.ceil(inside.left))
			table.insert(rows, 1, {
				id = "caught",
				k = 0,
				n = left,
				of = math.max(1, inside.need),
				done = inside.done,
				tense = left <= 15,
			})
		end
		-- the name of the trip hangs there for its first seconds
		if state.phase == "road" and state.leg == 1 and workspace:GetServerTimeNow() - state.since < 4.5 then
			rows = {}
		end
		local where = if state.phase == "workshop" then "right" else "left"
		if where ~= corner then
			corner = where
			for _, p in panels do
				p.x.x, p.on = -1, false
			end
		end
	end
	local now: { [string]: Gauge.Row } = {}
	for _, r in if on and state then rows else {} do
		now[r.id] = r
	end
	local v = Set.view()
	local small = Set.small()
	shape(small)
	local f = if small then math.max(Move.fitted, 0.72) else Move.fitted
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local left = corner == "left"
	-- below Roblox's own buttons; with a finger beside the cog
	local x0 = if left then (if touch then 92 else 22 * f) else 26 * f
	local y = if left then (if touch then 66 else math.max(66, 116 * f)) else v.Y - 24 * f
	wheel(dt, on and not touch and state ~= nil and state.phase == "road" and state.driver == user, f, v)
	for i = 1, #ORDER do
		local id = ORDER[if left then i else #ORDER + 1 - i]
		local p, row = panels[id], now[id]
		if row then
			tell(p, row)
		end
		if row and not p.on then
			p.on = true
			p.k.x = p.k.to
		elseif not row then
			p.on = false
		end
		p.x.to = if row then 0 else -1
		local k = p.x:step(dt)
		Set.fade(p.frame, 1 + k)
		if row then
			if left then
				p.y.to = y
				y += (p.high + GAP) * f
			else
				y -= p.high * f
				p.y.to = y
				y -= GAP * f
			end
		end
		if k < -0.95 then
			p.y.x, p.y.v = p.y.to, 0
		end
		local pop = p.pop:step(dt)
		p.size.Scale = f * (1 + (if Move.calm() then 0 else pop * 0.25))
		local wide = p.frame.Size.X.Offset * f
		local off = -Set.slip(1 + k, x0)
		p.frame.Position = UDim2.fromOffset(if left then x0 + off else v.X - x0 - wide - off, p.y:step(dt))
		p.fill.Size = UDim2.fromOffset(math.max(14, (W - H - 30) * math.clamp(p.k:step(dt), 0, 1)), 14)
	end
end
function Dash.clear()
	memory, rows, storm = Gauge.new(), {}, nil
end

return Dash
