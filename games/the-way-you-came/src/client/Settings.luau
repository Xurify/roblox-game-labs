--!strict
-- Pause and settings: four rows, and while playing three buttons beside them.
--   Settings.open("title")            the four rows and Back
--   Settings.open("pause", solo?)     the same with Start over and Leave. Calls Settings.onPause(true) when solo
--   Settings.close()                  also gives the mouse back to looking
--   Settings.isOpen(): boolean
--   Settings.set({ sound, scary, look, captions })   what the server remembered; any of them
--   Settings.values                   sound: boolean, scary: 1 to 3, look: 0.6, 1 or 1.6 (times the
--                                     normal speed, 1 = normal, as in the contract), captions: boolean
--   Settings.changed(values)  Settings.onPause(on)  Settings.onRestart()  Settings.onLeave()    set these once
--   Settings.inside(on)               you are walking in the house: Tab, P and the gamepad's select button pause
-- The sheet is built when it opens and destroyed when it closes. Its one Modal button (it frees the mouse) never
-- outlives it.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sewing = require(script.Parent.Kit.Sewing)

export type Values = { sound: boolean, scary: number, look: number, captions: boolean }

local Settings = {}
Settings.values = { sound = true, scary = 2, look = 1, captions = false } :: Values
Settings.changed = function(_v: Values) end
Settings.onPause = function(_on: boolean) end
Settings.covered = function(_on: boolean) end -- the title hides its words behind the sheet
Settings.onRestart = function() end
Settings.onLeave = function() end

local px = Sewing.px
local SPEEDS = { 0.6, 1, 1.6 }
local function step(look: number): number
	return if look < 0.8 then 1 elseif look < 1.3 then 2 else 3
end
local MID = Vector2.new(0.5, 0.5)

function Settings.set(v: any)
	if type(v) ~= "table" then
		return
	end
	local mine = Settings.values
	if type(v.sound) == "boolean" then
		mine.sound = v.sound
	end
	if type(v.captions) == "boolean" then
		mine.captions = v.captions
	end
	if type(v.scary) == "number" then
		mine.scary = math.clamp(math.round(v.scary), 1, 3)
	end
	if type(v.look) == "number" then
		mine.look = SPEEDS[step(v.look)]
	end
	Hud.captions = mine.captions
end
local function tell()
	Hud.captions = Settings.values.captions
	Settings.changed(Settings.values)
end

-- on and off: a gold button that slides along a navy strip
local function switch(parent: Instance, w: number, h: number, get: () -> boolean, set: (boolean) -> ())
	local b = Instance.new("TextButton")
	b.Name = "Switch"
	b.AutoButtonColor = false
	b.Text = ""
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.fromScale(1, 0.5)
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundTransparency = 1
	b.Parent = parent
	local tall = h * 0.7
	local strip =
		Sewing.frame(b, "Strip", UDim2.fromOffset(tall * 1.9, tall), UDim2.fromScale(1, 0.5), Vector2.new(1, 0.5))
	strip.BackgroundTransparency = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = strip
	local rim = Instance.new("UIStroke")
	rim.Color = Sewing.navyLow
	rim.Thickness = math.max(2, h * 0.04)
	rim.Parent = strip
	local knob = Sewing.button(strip, tall * 1.04)
	knob.AnchorPoint = MID
	local word = Sewing.text(b, "", math.round(h * 0.5), Sewing.cotton)
	word.TextXAlignment = Enum.TextXAlignment.Right
	word.Size = UDim2.new(1, -tall * 1.9 - h * 0.28, 1, 0)
	local function show(now: boolean)
		local on = get()
		word.Text = if on then "On" else "Off"
		word.TextTransparency = if on then 0 else 0.35
		local to = UDim2.new(if on then 1 else 0, (if on then -1 else 1) * tall * 0.5, 0.5, 0)
		local colour = if on then Color3.fromHex("6D7CC8") else Color3.fromHex("161D49")
		knob.ImageColor3 = if on then Color3.new(1, 1, 1) else Color3.fromHex("9AA0B8")
		if now then
			knob.Position = to
			strip.BackgroundColor3 = colour
		else
			Motion.spring(knob, { Position = to }, 6, 0.65)
			Motion.tween(strip, 0.15, { BackgroundColor3 = colour })
		end
	end
	show(true)
	b.Activated:Connect(function()
		Sewing.sound("press")
		set(not get())
		show(false)
		tell()
	end)
end

-- one to three: that many of a thing
local function three(parent: Instance, w: number, h: number, heads: boolean, get: () -> number, set: (number) -> ())
	local row = Sewing.frame(parent, "Three", UDim2.fromOffset(w, h), UDim2.fromScale(1, 0.5), Vector2.new(1, 0.5))
	local size = h * 0.86
	local all: { ImageLabel } = {}
	local function show(pop: boolean)
		for i, p in all do
			local on = i <= get()
			p.ImageTransparency = if on then 0 else 0.72
			p.ImageColor3 = if on then Color3.new(1, 1, 1) else Color3.fromHex("8E9AD6")
			if pop and i == get() then
				Motion.pop(p, 0.8)
			end
		end
	end
	for i = 1, 3 do
		local b = Instance.new("TextButton")
		b.Name = tostring(i)
		b.AutoButtonColor = false
		b.Text = ""
		b.BackgroundTransparency = 1
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Size = UDim2.fromOffset(w / 3, h)
		b.Position = UDim2.new(1, -(3 - i) * w / 3 + (w / 3 - size) / 2, 0.5, 0)
		b.Parent = row
		local p = if heads then Sewing.bead(b, size) else Sewing.icon(b, "look", size * (0.5 + i * 0.13))
		p.AnchorPoint = MID
		p.Position = UDim2.fromScale(0.5, 0.5)
		all[i] = p
		b.Activated:Connect(function()
			Sewing.sound("press")
			set(i)
			show(true)
			tell()
		end)
	end
	show(false)
end

local sheet: Frame? = nil
local dim: Frame? = nil
local stopped = false
local build: () -> () = function() end
local kind = "title"

function Settings.isOpen(): boolean
	return sheet ~= nil
end

function Settings.close()
	if not sheet then
		return
	end
	for _, f in { sheet, dim } do
		(f :: Frame):Destroy()
	end
	sheet, dim = nil, nil
	Settings.covered(false)
	GuiService.SelectedObject = nil
	Sewing.sound("close")
	if stopped then
		stopped = false
		Settings.onPause(false)
	end
	if kind == "pause" then
		UserInputService.MouseIconEnabled = false
	end
end

build = function()
	if sheet then
		sheet:Destroy()
	end
	if not dim then
		local d = Sewing.frame(Hud.back, "Dim", UDim2.fromScale(1, 1))
		d.BackgroundColor3 = Sewing.night
		d.BackgroundTransparency = 1
		d.Active = true
		Motion.tween(d, 0.2, { BackgroundTransparency = 0.35 })
		dim = d
	end
	local f = Sewing.frame(Hud.menu, "Sheet", UDim2.fromScale(1, 1))
	f.Active = true
	sheet = f
	local pausing = kind == "pause"
	local rowH, gap = px(56, 104), px(4, 10)
	local wide = px(400, 760)
	local pad = px(26, 52)
	local tall = rowH * 4 + gap * 3 + pad * 1.3
	local side = if pausing then px(236, 470) else 0
	local felt = Sewing.felt(f, wide, tall)
	felt.AnchorPoint = MID
	felt.Position = UDim2.new(0.5, side / 2, 0.5, if pausing then px(14, 0) else -px(34, 60))
	local rows = Sewing.frame(felt, "Rows", UDim2.new(1, -pad * 2, 1, -pad * 1.3), UDim2.fromScale(0.5, 0.5), MID)
	local v = Settings.values
	local function row(i: number, word: string): Frame
		local r = Sewing.frame(rows, word, UDim2.new(1, 0, 0, rowH), UDim2.fromOffset(0, (i - 1) * (rowH + gap)))
		local t = Sewing.text(r, word, px(26, 48), Sewing.cotton)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Size = UDim2.fromScale(0.55, 1)
		return r
	end
	local w, h = px(166, 310), px(56, 92)
	switch(row(1, "Sound"), w, h, function()
		return v.sound
	end, function(on)
		v.sound = on
	end)
	three(row(2, "Scary"), w, px(50, 88), true, function()
		return v.scary
	end, function(n)
		v.scary = n
	end)
	three(row(3, "Look speed"), w, px(50, 88), false, function()
		return step(v.look)
	end, function(n)
		v.look = SPEEDS[n]
	end)
	switch(row(4, "Captions"), w, h, function()
		return v.captions
	end, function(on)
		v.captions = on
	end)
	local back = Sewing.patch(f, "Back", px(190, 375), px(64, 126))
	back.Name = "Back"
	back.Modal = true -- frees the mouse; destroyed with the sheet
	back.Activated:Connect(Settings.close)
	if pausing then
		local x = -wide / 2 - px(12, 40)
		back.AnchorPoint = Vector2.new(1, 0)
		back.Position = UDim2.new(0.5, x + side / 2 - px(12, 20), 0.5, -tall / 2 + px(14, 0) + px(4, 8))
		local actions = { { "door", "Leave", Settings.onLeave } } :: { any }
		if Settings.solo then
			-- with friends the night belongs to everybody
			table.insert(actions, 1, { "again", "Start over", Settings.onRestart })
		end
		for i, a in actions do
			local size = px(60, 116)
			local y = -tall / 2 + px(14, 0) + px(92, 184) + (i - 1) * (size + px(12, 26))
			local line = Instance.new("ImageButton")
			line.Name = a[2]
			line.BackgroundTransparency = 1
			line.Size = UDim2.fromOffset(px(190, 375), size)
			line.AnchorPoint = Vector2.new(1, 0)
			line.Position = UDim2.new(0.5, x + side / 2 - px(12, 20), 0.5, y)
			line.Parent = f
			local c = Sewing.coat(line, a[1], size)
			c.Selectable = false
			local t = Sewing.text(line, a[2], px(26, 48), Sewing.cotton, true)
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Position = UDim2.fromOffset(size + px(12, 24), 0)
			t.Size = UDim2.new(1, -size - px(12, 24), 1, 0)
			local function act()
				Settings.close()
				a[3]()
			end
			c.Activated:Connect(act)
			line.Activated:Connect(act)
		end
	else
		back.AnchorPoint = Vector2.new(0.5, 0)
		back.Position = UDim2.new(0.5, 0, 0.5, tall / 2 - px(34, 60) + px(8, 34))
	end
	Sewing.focus(back)
end

function Settings.open(what: string?, solo: boolean?)
	if sheet then
		Settings.close()
		return
	end
	kind = what or "title"
	Settings.covered(true)
	Sewing.sound("open")
	build()
	UserInputService.MouseIconEnabled = true
	if kind == "pause" and solo ~= false then
		stopped = true
		Settings.onPause(true)
	end
end
Screen.Changed:Connect(function()
	if sheet then
		build()
	end
end)

local walking = false
Settings.solo = true -- false while friends are here: then the night goes on behind the sheet
function Settings.inside(on: boolean)
	walking = on
	if not on and kind == "pause" then
		Settings.close()
	end
end
Hud.onPause = function()
	if walking then
		Settings.open("pause", Settings.solo)
	end
end
ContextActionService:BindAction("Pause", function(_, state)
	if state == Enum.UserInputState.Begin and (walking or sheet) then
		if sheet then
			Settings.close()
		else
			Settings.open("pause", Settings.solo)
		end
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.Tab, Enum.KeyCode.P, Enum.KeyCode.ButtonSelect)

return Settings
