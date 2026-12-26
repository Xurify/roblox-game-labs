--!strict
--[[ Board: the menu. One plain window, straight and still, with all its pages on the left (docs/look.md, "The menu").
  Board.show(sheet?, hooks?)    pages: "audio" "settings" "keys" "leave". "pause" is the page one looked at last
                                a question of its own: "lost" "save". nil: it goes away
  Board.isOpen()
hooks = { leave?, retry?, book?, exit?, go?, sound(name, 0..1)? }     Board.values are the settings, Board.changed(name, value) tells them,
Board.load(values) puts in those of the save ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Words = require(ReplicatedStorage.Shared.Words)
local Desk = require(script.Parent.Desk)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)
local Talk = require(script.Parent.Talk)

local Board = {}
export type Hooks = {
	leave: (() -> ())?,
	retry: (() -> ())?,
	exit: (() -> ())?,
	closed: (() -> ())?,
	book: (() -> ())?,
	volume: ((string, number) -> ())?,
}
Board.values =
	{ sound = 0.5, music = 0.7, voices = 0.8, look = 0.4, bubbles = 0, radio = 0, still = 0 } :: { [string]: number }
for _, group in { "engine", "weather", "hands", "signs" } do
	Board.values[group] = 1
end
Board.changed = function(_: string, _: number) end -- set by Keep: this one belongs into the save
local parent: Instance
local open: Desk.Desk? = nil
local sheet = ""
local hooks: Hooks = {}
local ends: { () -> () } = {}

function Board.build(p: Instance)
	parent = p
end
function Board.isOpen(): boolean
	return open ~= nil
end

-- 0.4 on the rail is the speed the player has set in Roblox itself
local function speed(v: number): number
	return if v < 0.4 then 0.25 + v / 0.4 * 0.75 else 1 + (v - 0.4) / 0.6 * 2.2
end
function Board.apply(name: string)
	local v = Board.values[name]
	if name == "look" then
		pcall(function()
			UserInputService.MouseDeltaSensitivity = speed(v)
		end)
	elseif name == "bubbles" then
		Talk.on("bubbles", v > 0.5)
	elseif name == "radio" then
		Talk.on("radio", v > 0.5)
	elseif name == "still" then
		-- Moments and Hands ask Move.calm: no head bob, no jolts, hardly any lean
		Move.still = v > 0.5
	else
		Players.LocalPlayer:SetAttribute("Volume_" .. name, v)
		if hooks.volume then
			hooks.volume(name, v)
		end
	end
end

function Board.load(values: { [string]: number })
	for name, v in values do
		if Board.values[name] and type(v) == "number" and Board.values[name] ~= v then
			Board.values[name] = v
			Board.apply(name)
		end
	end
end

-- The colours of the bus: its cream, its green, its yellow stripe, and the letters of the game. Only colours, no props
local hex = Color3.fromHex
local CREAM, GREEN, YELLOW, RED = hex("FBF0D8"), hex("1F6A62"), hex("F0A92F"), Look.CORAL
local DEEP, TRACK, OFF = hex("1B5A53"), hex("E3D0AA"), hex("D6C29B")
local INK, SOFT, PALE, WHITE = Look.INK, hex("6D5A55"), hex("E4F1EA"), hex("FFFAF0")
local PLAIN, STRONG = Look.CALM, Look.BIG

-- w, h: the window. side: the list of pages. row: one line, also what a finger has to hit
type Plan = { w: number, h: number, side: number, row: number, top: number, text: number, least: number, y: number }
local DESK: Plan = { w = 1000, h = 620, side = 250, row = 72, top = 122, text = 28, least = 0.62, y = 0.5 }
-- a phone: no heading, the picked page says it already, and lines a thumb can hit
local PHONE: Plan = { w = 1060, h = 492, side = 236, row = 78, top = 12, text = 34, least = 0.72, y = 0.56 }
local plan = DESK

local function plain(
	into: Instance,
	name: string,
	w: number,
	h: number,
	x: number,
	y: number,
	colour: Color3,
	round: number,
	z: number?
): Frame
	local f = Set.frame(into, name, w, h, x, y, z)
	f.BackgroundTransparency, f.BackgroundColor3 = 0, colour
	if round > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, round)
		c.Parent = f
	end
	return f
end
local function press(into: Instance, name: string, x: number, y: number, w: number, h: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.ZIndex = 20
	b.Parent = into
	return b
end
local function over(b: GuiButton, fn: (boolean) -> ())
	b.MouseEnter:Connect(function()
		fn(true)
	end)
	b.SelectionGained:Connect(function()
		fn(true)
	end)
	b.MouseLeave:Connect(function()
		fn(false)
	end)
	b.SelectionLost:Connect(function()
		fn(false)
	end)
end
-- the middle of line n
local function at(n: number): number
	return plan.top + (n - 0.5) * plan.row
end
local function inner(): number
	return plan.w - plan.side - 96
end
local function label(f: Frame, n: number, word: string, w: number)
	Set.text(f, word, plan.text, INK, 48 + w / 2, at(n), w, plan.row * 0.7, { font = PLAIN, left = true })
end

-- "Effects" is what one touches and the signs on the screen: one slider for both
local TOGETHER: { [string]: { string } } = { hands = { "hands", "signs" } }

local function slider(f: Frame, n: number, name: string, word: string)
	local y, all = at(n), TOGETHER[name] or { name }
	local names, value, wide = 220, 84, inner() - 220 - 84 - 34
	label(f, n, word, names)
	local x0 = 48 + names + 14
	local thick, big = 14, if plan == PHONE then 42 else 34
	plain(f, "Track", wide, thick, x0 + wide / 2, y, TRACK, thick / 2, 3)
	local full = plain(f, "Full", 1, thick, x0, y, YELLOW, thick / 2, 4)
	full.AnchorPoint = Vector2.new(0, 0.5)
	local knob = plain(f, "Knob", big, big, x0, y, WHITE, big, 5)
	local heart = plain(knob, "Heart", 1, 1, 0, 0, GREEN, big, 6)
	heart.Position, heart.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.68, 0.68)
	local number = Set.text(f, "", plan.text - 2, SOFT, 48 + inner() - value / 2, y, value, 40, {
		font = PLAIN,
		right = true,
		scaled = false,
	})
	local b = press(f, name, x0 + wide / 2, y, wide + 44, plan.row - 4)
	local held, touched = false, false
	local function draw()
		local v = Board.values[name]
		full.Size = UDim2.fromOffset(math.max(1, wide * v), thick)
		knob.Position = UDim2.fromOffset(x0 + wide * v, y)
		local s = big + (if held or touched then 6 else 0)
		knob.Size = UDim2.fromOffset(s, s)
		number.Text = string.format("%d%%", math.round(v * 100))
	end
	local function set(v: number)
		v = math.clamp(math.round(v * 100) / 100, 0, 1)
		if math.floor(v * 10) ~= math.floor(Board.values[name] * 10) then
			Move.sound("signs_tick", 0.4)
		end
		for _, one in all do
			Board.values[one] = v
			Board.apply(one)
		end
		draw()
	end
	local function keep()
		for _, one in all do
			Board.changed(one, Board.values[one])
		end
	end
	local function drag(x: number)
		local w = b.AbsoluteSize.X * wide / (wide + 44)
		if w > 0 then
			set((x - b.AbsolutePosition.X - b.AbsoluteSize.X / 2) / w + 0.5)
		end
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			held = true
			drag(i.Position.X)
		elseif i.KeyCode == Enum.KeyCode.DPadLeft then
			set(Board.values[name] - 0.1)
			keep()
		elseif i.KeyCode == Enum.KeyCode.DPadRight then
			set(Board.values[name] + 0.1)
			keep()
		end
	end)
	over(b, function(on)
		touched = on
		draw()
	end)
	local moved = UserInputService.InputChanged:Connect(function(i)
		local t = i.UserInputType
		if held and (t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch) then
			drag(i.Position.X)
		end
	end)
	local let = UserInputService.InputEnded:Connect(function(i)
		local t = i.UserInputType
		if held and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
			held = false
			draw()
			keep()
		end
	end)
	table.insert(ends, function()
		moved:Disconnect()
		let:Disconnect()
		if held then
			keep() -- the window went away under the finger
		end
	end)
	draw()
end

local function switch(f: Frame, n: number, name: string, word: string)
	local y, w = at(n), inner()
	label(f, n, word, w - 100)
	local W, H = 68, 38
	local case = plain(f, "Switch", W, H, 48 + w - W / 2, y, OFF, H / 2, 3)
	local knob = plain(case, "Knob", H - 10, H - 10, 0, H / 2, WHITE, H / 2, 4)
	local s = Move.spring(Board.values[name], 26, 1)
	local function draw(x: number)
		knob.Position = UDim2.fromOffset(H / 2 + (W - H) * x, H / 2)
		local k = math.clamp(x, 0, 1)
		case.BackgroundColor3, knob.BackgroundColor3 = OFF:Lerp(YELLOW, k), WHITE:Lerp(GREEN, k)
	end
	draw(s.x)
	local b = press(f, name, 48 + w / 2, y, w + 24, plan.row - 4)
	b.Activated:Connect(function()
		s.to = if Board.values[name] > 0.5 then 0 else 1
		Board.values[name] = s.to
		Move.sound("signs_tick", 0.5)
		Board.apply(name)
		Board.changed(name, s.to)
		Move.run(function(dt)
			if not case.Parent then
				return false
			end
			draw(s:step(dt))
			return not Move.rests(s)
		end)
	end)
end

local function button(
	f: Frame,
	word: string,
	x: number,
	y: number,
	w: number,
	strong: boolean,
	act: () -> ()
): TextButton
	local h = if plan == PHONE then 78 else 64
	local rest, lit = if strong then GREEN else TRACK, if strong then hex("2B8278") else OFF
	local face = plain(f, "Button", w, h, x, y, rest, 16, 3)
	Set.text(face, word, plan.text, if strong then WHITE else INK, w / 2, h / 2, w - 28, h * 0.7, { font = STRONG })
	local b = press(f, "Press", x, y, w, h)
	over(b, function(on)
		face.BackgroundColor3 = if on then lit else rest
	end)
	b.Activated:Connect(function()
		Move.sound("signs_tick", 0.5)
		act()
	end)
	return b
end
-- a question: what happens, and two answers beside each other
local function ask(f: Frame, w: number, text: string, y: number)
	Set.text(f, Words.get(text), plan.text, INK, 48 + w / 2, y + 60, w, 120, { font = PLAIN, left = true, top = true })
end
local function answers(f: Frame, w: number, y: number, a: string, yes: () -> (), b: string, no: () -> ())
	local each = math.min(260, (w - 20) / 2)
	Desk.first(button(f, Words.get(a), 48 + each / 2, y, each, true, yes))
	button(f, Words.get(b), 48 + each * 1.5 + 20, y, each, false, no)
end

local function close()
	Board.show(nil)
end
local PAGE: { [string]: (Frame) -> () } = {}
function PAGE.audio(f)
	slider(f, 1, "sound", Words.get("set_main"))
	slider(f, 2, "music", Words.get("set_music"))
	slider(f, 3, "voices", Words.get("set_voices"))
	slider(f, 4, "engine", Words.get("set_engine"))
	slider(f, 5, "weather", Words.get("set_weather"))
	slider(f, 6, "hands", Words.get("set_effects"))
end
function PAGE.settings(f)
	slider(f, 1, "look", Words.get("set_look"))
	switch(f, 2, "still", Words.get("set_still"))
	switch(f, 3, "bubbles", Words.get("set_bubbles"))
	switch(f, 4, "radio", Words.get("set_radio_cap"))
end
-- { word, keyboard, gamepad, picture of the button for a finger }. The last four are for whoever drives
local KEYS: { { string } } = {
	{ "ctl_walk", "W A S D", "LS", "" },
	{ "ctl_use", "E", "X", "do_take" },
	{ "ctl_other", "Q", "Y", "" },
	{ "ctl_point", "R", "RS", "do_paw" },
	{ "ctl_sing", "G", "Up", "do_music" },
	{ "ctl_menu", "Tab", "Select", "cog" },
	{ "ctl_steer", "A D", "LS", "do_right" },
	{ "ctl_brake", "S", "LT", "do_slow" },
	{ "hud_horn", "F", "B", "do_horn" },
	{ "ctl_leave", "E", "X", "do_off" },
}
-- two columns: on foot, and at the wheel
function PAGE.keys(f)
	local input = UserInputService.PreferredInput
	local touch = input == Enum.PreferredInput.Touch
	local pad = input == Enum.PreferredInput.Gamepad
	local half = inner() / 2
	local row = { 0, 0 }
	for i, k in KEYS do
		if touch and k[4] == "" then
			continue
		end
		local c = if i > 6 then 2 else 1
		row[c] += 1
		local x, y = 48 + (c - 1) * (half + 10), at(row[c])
		if touch then
			local icon = Set.image(f, k[4], x + 46, y, 4)
			local most = math.max(icon.Size.X.Offset, icon.Size.Y.Offset, 1)
			icon.Size = UDim2.fromOffset(icon.Size.X.Offset / most * 48, icon.Size.Y.Offset / most * 48)
		else
			local cap = plain(f, "Key", 112, 42, x + 56, y, YELLOW, 9, 4)
			Set.text(cap, if pad then k[3] else k[2], plan.text - 4, INK, 56, 21, 100, 34, { z = 5, font = STRONG })
		end
		local from = if touch then 100 else 128
		local w = half - from - 6
		Set.text(f, Words.get(k[1]), plan.text - 2, INK, x + from + w / 2, y, w, 44, { font = PLAIN, left = true })
	end
end
function PAGE.leave(f)
	ask(f, inner(), "leave_body", plan.top + 8)
	answers(f, inner(), plan.top + 190, "leave_cancel", close, "leave_confirm", function()
		local go = hooks.leave
		close()
		if go then
			go()
		end
	end)
end

-- questions that stand alone, without the list
local QUESTION: { [string]: (Frame, number, number) -> () } = {}
function QUESTION.lost(f, w, y)
	ask(f, w, "conn_body", 110)
	answers(
		f,
		w,
		y,
		"conn_retry",
		function()
			if hooks.retry then
				hooks.retry()
			end
		end,
		"conn_exit",
		function()
			if hooks.exit then
				hooks.exit()
			end
		end
	)
end
function QUESTION.save(f, w, y)
	ask(f, w, "save_body", 110)
	answers(f, w, y, "save_retry", function()
		local again = hooks.retry
		close()
		if again then
			again()
		end
	end, "save_continue", close)
end

local TITLE = {
	audio = "set_sound",
	settings = "set_game",
	keys = "ctl_title",
	leave = "leave_title",
	lost = "conn_title",
	save = "save_title",
}
local last = "audio" -- the page one looked at last
local window: Frame? = nil -- the one with the list. Its content changes, it does not move

local function heading(f: Frame, name: string, w: number)
	Set.text(f, Words.get(TITLE[name]), 48, DEEP, 48 + w / 2, 66, w, 50, { font = STRONG, left = true })
end
-- the list on the left
local function side(f: Frame, name: string)
	local x, w, row = plan.side / 2, plan.side - 28, if plan == PHONE then 78 else 62
	local n = 0
	local function item(word: string, picked: boolean, act: () -> (), y: number?)
		n += 1
		local to = y or ((if plan == PHONE then 6 else 14) + (n - 0.5) * row)
		-- the page one is on is cut out of the page itself. y: the way out, a button of its own at the foot
		local out = y ~= nil
		local back = plain(f, "Item", w, row - 6, x, to, if out and not picked then RED else CREAM, 16, 3)
		local rest = if picked or out then 0 else 1
		back.BackgroundTransparency = rest
		Set.text(
			f,
			word,
			plan.text + 4,
			if picked then DEEP elseif out then WHITE else PALE,
			x,
			to,
			w - 36,
			row * 0.7,
			{
				font = STRONG,
				left = not out,
				z = 4,
			}
		)
		local b = press(f, word, x, to, w, row - 2)
		over(b, function(on)
			if out then
				back.BackgroundColor3 = if picked then CREAM elseif on then hex("E5604D") else RED
			else
				back.BackgroundTransparency = if on and not picked then 0.82 else rest
			end
		end)
		b.Activated:Connect(function()
			if not picked then
				Move.sound("signs_tick", 0.5)
				act()
			end
		end)
		if picked then
			Desk.first(b)
		end
	end
	local function page(to: string): () -> ()
		return function()
			Board.show(to)
		end
	end
	-- on the title one closes it, in the bus one drives on
	item(Words.get(if hooks.leave then "pause_resume" else "set_close"), false, close)
	item(Words.get("set_sound"), name == "audio", page("audio"))
	item(Words.get("set_game"), name == "settings", page("settings"))
	item(Words.get("ctl_title"), name == "keys", page("keys"))
	local book = hooks.book
	if book then
		item(Words.get("act_logbook"), false, function()
			close()
			book()
		end)
	end
	if hooks.leave then
		item(Words.get("pause_leave"), name == "leave", page("leave"), plan.h - 14 - row / 2)
	end
end
local function fill(f: Frame, name: string)
	for _, o in f:GetChildren() do
		if o.Name == "List" or o.Name == "Page" then
			o:Destroy()
		end
	end
	local h, wide = plan.h, plan.w - plan.side
	side(Set.frame(f, "List", plan.side, h, plan.side / 2, h / 2, 3), name)
	local p = Set.frame(f, "Page", wide, h, plan.side + wide / 2, h / 2, 3)
	if plan ~= PHONE then
		heading(p, name, inner())
	end
	PAGE[name](p)
end

function Board.show(name: string?, o: Hooks?)
	if o then
		hooks = o
	elseif not open then
		hooks = {} :: Hooks
	end
	if name == "pause" then
		name = last
	end
	for _, e in ends do
		e()
	end
	ends = {}
	local d0, w0 = open, window
	-- another page: the window stays where it is
	if name and PAGE[name] and d0 and w0 and w0.Parent then
		sheet = name
		last = if name == "leave" then last else name
		fill(w0, name)
		return
	end
	if d0 then
		open, window = nil, nil
		d0.close()
	end
	local question = if name then QUESTION[name] else nil
	if not name or not (question or PAGE[name]) then
		if d0 and hooks.closed then
			hooks.closed()
		end
		return
	end
	sheet = name
	plan = if Set.small() then PHONE else DESK
	local w, h = plan.w, plan.h
	if question then
		w, h = 700, 350
	end
	local d: Desk.Desk = Desk.open(parent, {
		name = "Board",
		w = w,
		h = h,
		from = "near",
		level = true,
		speed = 24,
		least = plan.least,
		y = plan.y, -- on a phone below the buttons of Roblox
		back = if name == "lost" then function() end else close,
	})
	open = d
	local dim = plain(d.frame, "Dim", 9000, 9000, w / 2, h / 2, hex("2B1A14"), 0, 0)
	dim.BackgroundTransparency = 0.7
	plain(d.frame, "Shadow", w, h, w / 2, h / 2 + 8, hex("2B1A14"), 28, 1).BackgroundTransparency = 0.65
	local f = plain(d.frame, "Window", w, h, w / 2, h / 2, CREAM, 28, 2)
	if question then
		heading(f, name, w - 96)
		question(f, w - 96, h - 74)
	else
		last = if name == "leave" then last else name
		window = f
		plain(f, "Side", plan.side, h, plan.side / 2, h / 2, GREEN, 28, 1)
		plain(f, "Edge", 34, h, plan.side - 17, h / 2, GREEN, 0, 2) -- square where it meets the page
		plain(f, "Stripe", 8, h, plan.side - 1, h / 2, YELLOW, 0, 3)
		fill(f, name)
	end
end
function Board.sheet(): string
	return if open then sheet else ""
end

return Board
