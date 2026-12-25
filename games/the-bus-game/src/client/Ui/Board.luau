--!strict
--[[ Board: the clipboard of the driver for everything around the game.
  Board.show(sheet?, hooks?)    "pause" "keys" "settings" "leave" "lost" "save". nil: it goes away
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
	{ sound = 0.8, music = 0.7, voices = 0.8, look = 0.4, bubbles = 0, radio = 0, still = 0 } :: { [string]: number }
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

local NAVY, GREY = Color3.fromHex("20345A"), Color3.fromHex("6A5A52")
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

-- On a phone the upright clipboard would leave letters of 12 pixels: there it is a wide sheet with fewer, larger rows
local WIDE = { w = 1120, h = 480 }
local phone = false
local function letters(): number
	return if phone then 36 else 27
end

-- a brass knob on a rail
local function rail(f: Frame, y: number, name: string, word: string)
	Set.text(
		f,
		word,
		letters(),
		Look.INK,
		72 + 112,
		y,
		224,
		if phone then 48 else 42,
		{ font = Look.CALM, left = true }
	)
	local x0, wide = if phone then 322 else 304, 212
	Set.image(f, "rail", x0 + wide / 2, y + 4, 3)
	local knob = Set.image(f, "knob", x0, y + 2, 5)
	local size = Move.scale(knob)
	local s = Move.spring(Board.values[name], 26, 0.7)
	local lit = Move.spring(1, 24, 0.5)
	local b = Instance.new("TextButton")
	b.Name = name
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(x0 + wide / 2, y)
	b.Size = UDim2.fromOffset(wide + 60, if phone then 74 else 58)
	b.ZIndex = 8
	b.Parent = f
	Move.run(function(dt)
		if not knob.Parent then
			return false
		end
		knob.Position = UDim2.fromOffset(x0 + wide * s:step(dt), y + 2)
		knob.Rotation = (s.x - 0.5) * 260
		size.Scale = lit:step(dt)
		return true
	end)
	local function set(v: number)
		v = math.clamp(v, 0, 1)
		if math.floor(v * 10) ~= math.floor(Board.values[name] * 10) then
			Move.sound("signs_tick", 0.4)
		end
		Board.values[name] = v
		s.to = v
		Board.apply(name)
	end
	local held = false
	local function drag(x: number)
		local w = b.AbsoluteSize.X * wide / (wide + 60)
		set((x - b.AbsolutePosition.X - b.AbsoluteSize.X / 2) / w + 0.5)
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			held = true
			lit.to = 0.92
			drag(i.Position.X)
		elseif i.KeyCode == Enum.KeyCode.DPadLeft then
			set(Board.values[name] - 0.1)
			Board.changed(name, Board.values[name])
		elseif i.KeyCode == Enum.KeyCode.DPadRight then
			set(Board.values[name] + 0.1)
			Board.changed(name, Board.values[name])
		end
	end)
	b.MouseEnter:Connect(function()
		lit.to = if held then 0.92 else 1.12
	end)
	b.MouseLeave:Connect(function()
		lit.to = if held then 0.92 else 1
	end)
	table.insert(
		ends,
		(function(): () -> ()
			local a = UserInputService.InputChanged:Connect(function(i)
				local t = i.UserInputType
				if held and (t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch) then
					drag(i.Position.X)
				end
			end)
			local z = UserInputService.InputEnded:Connect(function(i)
				local t = i.UserInputType
				if held and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
					held = false
					lit.to = 1
					Board.changed(name, Board.values[name])
				end
			end)
			return function()
				a:Disconnect()
				z:Disconnect()
			end
		end)()
	)
end
-- a square to tick with a red pencil
local function tick_(f: Frame, y: number, name: string, word: string)
	local x = if phone then 60 else 98
	local box = Set.frame(f, "Box", 60, 60, x, y, 4)
	Set.image(box, "tick", 30, 30, 1)
	local mark = Set.image(box, "ticked", 32, 26, 2)
	mark.Visible = Board.values[name] > 0.5
	local wide = if phone then 418 else 380
	Set.text(
		f,
		word,
		letters(),
		Look.INK,
		x + 40 + wide / 2,
		y,
		wide,
		if phone then 48 else 42,
		{ font = Look.CALM, left = true }
	)
	Desk.touch(f, 306, y, 470, if phone then 74 else 56, function()
		Board.values[name] = 1 - math.round(Board.values[name])
		mark.Visible = Board.values[name] > 0.5
		Move.sound("signs_pen", 0.4)
		Board.apply(name)
		Board.changed(name, Board.values[name])
	end, box)
end
-- a line you can press, with a red pencil mark in front of it when you mean it
local function line(f: Frame, y: number, word: string, act: () -> ())
	local r = Set.frame(f, "Line", 460, 74, 308, y, 4)
	Set.text(r, word, 46, Look.INK, 250, 37, 380, 54, { left = true })
	local mark = Set.image(r, "ticked", 28, 30, 3)
	mark.ImageTransparency = 1
	local under = Instance.new("Frame")
	under.BackgroundColor3 = Color3.fromHex("C9B48E")
	under.BorderSizePixel = 0
	under.Position = UDim2.fromOffset(0, 74)
	under.Size = UDim2.new(1, 0, 0, 2)
	under.Parent = r
	local b = Desk.touch(f, 308, y, 470, 78, act, r, { hover = 1.03 })
	b.MouseEnter:Connect(function()
		mark.ImageTransparency = 0
	end)
	b.MouseLeave:Connect(function()
		mark.ImageTransparency = 1
	end)
	b.SelectionGained:Connect(function()
		mark.ImageTransparency = 0
	end)
	b.SelectionLost:Connect(function()
		mark.ImageTransparency = 1
	end)
	return b
end

local PAGE: { [string]: (Desk.Desk, Frame) -> () } = {}
local function close()
	Board.show(nil)
end
-- the button that ends a sheet: below it, on a phone in its upper corner
local function done(d: Desk.Desk, act: () -> ())
	Desk.first(
		if phone
			then Desk.plate(d.frame, Words.get("set_close"), 960, 66, 230, 80, act, "Q")
			else Desk.plate(d.frame, Words.get("set_close"), 330, 712, 270, 88, act, "Q")
	)
end
-- two answers side by side
local function two(d: Desk.Desk, a: string, act: () -> (), letter: string, b: string, other: () -> ())
	local y, x = if phone then 390 else 640, if phone then 230 else 0
	Desk.first(Desk.plate(d.frame, Words.get(a), 200 + x, y, 230, 88, act, letter))
	Desk.plate(d.frame, Words.get(b), 460 + x, y, 250, 88, other)
end
function PAGE.pause(_, b)
	local y, by = if phone then 160 else 230, if phone then 84 else 82
	Desk.first(line(b, y, Words.get("pause_resume"), close))
	line(b, y + by, Words.get("ctl_title"), function()
		Board.show("keys")
	end)
	line(b, y + by * 2, Words.get("pause_settings"), function()
		Board.show("settings")
	end)
	line(b, y + by * 3, Words.get("pause_leave"), function()
		Board.show("leave")
	end)
	-- the log book lies on the sheet: no word, one looks into it
	local book = hooks.book
	if book then
		local bx, at = if phone then 790 else 400, if phone then 270 else 604
		local f = Set.frame(b, "Book", 270, 174, bx, at, 5)
		f.Rotation = 7
		Set.image(f, "logbook", 135, 87, 1, 0.27)
		Desk.touch(b, bx, at, 250, 160, function()
			close()
			book()
		end, f, { hover = 1.05 })
	end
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
function PAGE.keys(d, b)
	local input = UserInputService.PreferredInput
	local touch = input == Enum.PreferredInput.Touch
	local pad = input == Enum.PreferredInput.Gamepad
	local right = if phone then Set.frame(b, "Right", 520, WIDE.h, 800, WIDE.h / 2, 3) else b
	local n = 0
	for i, k in KEYS do
		if touch and k[4] == "" then
			continue
		end
		n += 1
		local wheel = i > 6
		local f = if phone and wheel then right else b
		local y = if phone
			then 156 + (if wheel then i - 7 else n - 1) * 54
			else 200 + (n - 1) * 46 + (if wheel then 16 else 0)
		if touch then
			local icon = Set.image(f, k[4], 128, y, 4)
			local most = math.max(icon.Size.X.Offset, icon.Size.Y.Offset, 1)
			icon.Size = UDim2.fromOffset(icon.Size.X.Offset / most * 40, icon.Size.Y.Offset / most * 40)
		else
			local cap = Set.frame(f, "Key", 124, 38, 132, y, 4)
			cap.BackgroundTransparency, cap.BackgroundColor3 = 0, Color3.fromHex("F2B63A")
			Instance.new("UICorner", cap).CornerRadius = UDim.new(0, 9)
			Set.text(cap, if pad then k[3] else k[2], 25, Look.INK, 62, 19, 112, 32, { z = 5 })
		end
		Set.text(f, Words.get(k[1]), letters() + 2, Look.INK, 360, y, 290, 42, { font = Look.CALM, left = true })
	end
	done(d, function()
		Board.show("pause")
	end)
end
function PAGE.settings(d, b)
	local function audio()
		Board.show("audio")
	end
	if phone then
		local right = Set.frame(b, "Right", 520, WIDE.h, 800, WIDE.h / 2, 3)
		line(b, 186, Words.get("set_sound"), audio)
		rail(b, 300, "look", Words.get("set_look"))
		tick_(right, 186, "still", Words.get("set_still"))
		tick_(right, 272, "bubbles", Words.get("set_bubbles"))
		tick_(right, 358, "radio", Words.get("set_radio_cap"))
	else
		line(b, 232, Words.get("set_sound"), audio)
		rail(b, 332, "look", Words.get("set_look"))
		tick_(b, 410, "still", Words.get("set_still"))
		tick_(b, 482, "bubbles", Words.get("set_bubbles"))
		tick_(b, 554, "radio", Words.get("set_radio_cap"))
	end
	done(d, close)
end
function PAGE.audio(d, b)
	local right = if phone then Set.frame(b, "Right", 520, WIDE.h, 800, WIDE.h / 2, 3) else b
	for i, group in { "sound", "engine", "weather", "hands", "voices", "signs", "music" } do
		if phone then
			rail(if i > 4 then right else b, 162 + (i - 1) % 4 * 80, group, Words.get("set_" .. group))
		else
			rail(b, 214 + (i - 1) * 62, group, Words.get("set_" .. group))
		end
	end
	done(d, function()
		Board.show("settings")
	end)
end
local function say(b: Frame, id: string, y: number)
	if phone then
		Set.text(b, Words.get(id), 38, Look.INK, WIDE.w / 2, 230, 1000, 130, { font = Look.CALM, line = 1.05 })
	else
		Set.text(b, Words.get(id), 31, Look.INK, 308, y, 440, 150, { font = Look.CALM, line = 1.05 })
	end
end
function PAGE.leave(d, b)
	say(b, "leave_body", 300)
	two(d, "leave_cancel", close, "Q", "leave_confirm", function()
		local go = hooks.leave
		close()
		if go then
			go()
		end
	end)
end
function PAGE.lost(d, b)
	if not phone then
		Set.image(b, "wire", 308, 268, 3)
	end
	say(b, "conn_body", 400)
	two(
		d,
		"conn_retry",
		function()
			if hooks.retry then
				hooks.retry()
			end
		end,
		"E",
		"conn_exit",
		function()
			if hooks.exit then
				hooks.exit()
			end
		end
	)
end
function PAGE.save(d, b)
	say(b, "save_body", 300)
	two(d, "save_retry", function()
		local again = hooks.retry
		close()
		if again then
			again()
		end
	end, "E", "save_continue", close)
end

local TITLE =
	{ pause = "pause_title", settings = "set_title", leave = "leave_title", lost = "conn_title", save = "save_title" }
TITLE.audio = "set_sound"
TITLE.keys = "ctl_title"
function Board.show(name: string?, o: Hooks?)
	if o then
		hooks = o
	end
	for _, e in ends do
		e()
	end
	ends = {}
	local d0 = open
	if d0 then
		open = nil
		d0.close(if name then "above" else "below")
	end
	local draw = if name then PAGE[name] else nil
	if not name or not draw then
		if d0 and hooks.closed then
			hooks.closed()
		end
		return
	end
	sheet = name
	phone = Set.small()
	local d: Desk.Desk = Desk.open(parent, {
		name = "Board",
		w = if phone then WIDE.w else 660,
		h = if phone then WIDE.h else 790,
		from = "below",
		turn = if phone then 0 else -1.2,
		least = if phone then 0.68 else 0.46,
		y = if phone then 0.575 else 0.5, -- below the buttons of Roblox
		key = if name == "pause" then close else nil,
		back = if name == "lost" then function() end else close,
	})
	open = d
	local b
	if phone then
		b = Set.frame(d.frame, "Sheet", WIDE.w, WIDE.h, WIDE.w / 2, WIDE.h / 2, 3)
		b.BackgroundTransparency, b.BackgroundColor3 = 0, Color3.fromHex("F8ECD0")
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 22)
	else
		b = Set.frame(d.frame, "Sheet", 620, 700, 330, 356, 3)
		Set.image(b, "board", 310, 350, 1)
		Set.sheet(b)
		Set.image(b, "clip", 306, 50, 8)
	end
	local top = if phone then 66 else 134
	Set.text(b, Words.get(TITLE[name]), 50, NAVY, 308, top, 470, 58, { left = true })
	local l = Instance.new("Frame")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(308, top + 36)
	l.Size = UDim2.fromOffset(474, 3.4)
	l.BackgroundColor3 = NAVY
	l.BorderSizePixel = 0
	l.ZIndex = 3
	l.Parent = b
	draw(d, b)
	Move.sound("signs_board", 0.7)
end
function Board.sheet(): string
	return if open then sheet else ""
end
Board.grey = GREY

return Board
