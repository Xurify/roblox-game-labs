--!strict
-- A red button sewn to the corner opens a sheet of pattern paper: three threads with a button on each. Key P, or Start.
--   local s = Settings.new(gui, key)    s.step(dt, state, isTouch)    s.open()    s.first
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Controls = require(script.Parent.Parent.Controls)
local Words = require(script.Parent.Parent.Words)
local Live = require(script.Parent.Live)
local Paper = require(script.Parent.Paper)
local Spring = require(script.Parent.Spring)
local Thread = require(script.Parent.Thread)

local Settings = { changed = function() end, isOpen = false }
local MID, px, d2 = Vector2.new(0.5, 0.5), UDim2.fromOffset, UDim2.new
local W, H, LONG = 720, 620, 380

local function group(name: string): (number) -> ()
	return function(u: number)
		local g = SoundService:FindFirstChild(name)
		if g and g:IsA("SoundGroup") then
			g.Volume = u * 2
		end
	end
end
local LIST: { { any } } = {
	{ Words.music, 0.5, group("Songs") },
	{ Words.sounds, 0.5, group("World") },
	{
		Words.mouse,
		0.5,
		function(u: number)
			Controls.sense = 0.25 * 16 ^ u
		end,
	},
}

function Settings.new(gui: ScreenGui, key: (Instance, string, number) -> (ImageLabel, TextLabel))
	local open = false
	local sew = Paper.image(
		gui,
		"buttonSmall",
		{ Name = "Settings", Size = px(84, 84), AnchorPoint = MID, Active = true, ZIndex = 20 },
		nil,
		true
	)
	local sewLive = Live.new(sew)
	local stamp, letter = key(gui, "P", 50)
	stamp.AnchorPoint = MID
	stamp.ZIndex = 20
	local stampLive = Live.new(stamp, -4)
	local sheet = Paper.image(
		gui,
		"pattern",
		{ Name = "Sheet", Size = px(W, H), AnchorPoint = MID, Active = true, ZIndex = 30, Visible = false }
	)
	local come = Spring.new(0, 2.1, 0.72)
	Paper.text(
		sheet,
		Words.settings,
		60,
		Paper.ink,
		{ Position = px(70, 58), Size = px(400, 70), TextXAlignment = Enum.TextXAlignment.Left }
	)
	local knobs: { { knob: ImageButton, live: Live.Live, u: number, y: number, set: (number) -> (), thread: Thread.Thread } } =
		{}
	local grabbed: number? = nil
	for i, l in LIST do
		local y = 190 + (i - 1) * 92
		Paper.text(
			sheet,
			l[1],
			36,
			Paper.ink,
			{ Position = px(70, y - 30), Size = px(200, 60), TextXAlignment = Enum.TextXAlignment.Left }
		)
		local knob = Paper.image(
			sheet,
			"buttonSmall",
			{ Name = "Knob" .. i, Size = px(72, 72), AnchorPoint = MID, Active = true, ZIndex = 4 },
			nil,
			true
		)
		local live = Live.new(knob)
		live:set(true, true)
		live:button(function() end)
		local thread = Thread.new(sheet, 1, Color3.fromRGB(201, 70, 52))
		knobs[i] = { knob = knob, live = live, u = l[2], y = y, set = l[3], thread = thread }
		knob.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				grabbed = i
			end
		end)
	end
	local function lay()
		for _, k in knobs do
			local x = 270 + k.u * LONG
			k.knob.Position = px(x + 2, k.y + 2)
			k.thread:lay(Vector2.new(262, k.y), Vector2.new(270 + LONG, k.y), 4)
		end
	end
	lay()
	local back = Paper.image(
		sheet,
		"tagBig",
		{ Name = "Back", Size = px(430, 160), AnchorPoint = MID, Position = px(350, 500), Active = true, ZIndex = 4 },
		{ 112, 60, 398, 108 },
		true
	)
	Paper.text(back, Words.back, 80, Paper.red, { Position = px(30, -8) })
	local backLive = Live.new(back, -1.5)
	backLive:set(true, true)
	backLive.k = 0.74

	local function flip()
		open = not open
		come.goal = if open then 1 else 0
		come.f = (if open then 2.1 else 3.4) * 2 * math.pi
		come.z = if open then 0.72 else 1
		grabbed = nil
		Live.sound(if open then "sheet" else "cloth")
		Settings.isOpen = open
		Settings.changed()
	end
	sewLive:button(flip)
	backLive:button(function()
		if open then
			flip()
		end
	end)
	local context = Instance.new("InputContext")
	context.Name = "Menu"
	context.Priority = 2100
	local action = Instance.new("InputAction")
	action.Type = Enum.InputActionType.Bool
	action.Parent = context
	for _, k in { Enum.KeyCode.P, Enum.KeyCode.ButtonSelect } do
		local b = Instance.new("InputBinding")
		b.KeyCode = k
		b.Parent = action
	end
	action.Pressed:Connect(function()
		sewLive:down()
		sewLive.press.goal = 0
		flip()
	end)
	context.Parent = ReplicatedStorage
	UserInputService.InputChanged:Connect(function(input)
		local g = grabbed
		if
			g
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			local k = knobs[g]
			local size = sheet.AbsoluteSize.X / W
			k.u = math.clamp(((input.Position.X - sheet.AbsolutePosition.X) / size - 270) / LONG, 0, 1)
			k.set(k.u)
			lay()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			grabbed = nil
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if not open then
			return
		end
		local way = if input.KeyCode == Enum.KeyCode.DPadRight
			then 1
			elseif input.KeyCode == Enum.KeyCode.DPadLeft then -1
			else 0
		for _, k in knobs do
			if way ~= 0 and GuiService.SelectedObject == k.knob then
				k.u = math.clamp(k.u + way * 0.1, 0, 1)
				k.set(k.u)
				lay()
			end
		end
	end)
	return {
		first = back :: GuiObject,
		open = function(): boolean
			return open
		end,
		step = function(dt: number, state: string, isTouch: boolean)
			local on = state == "play" or state == "title" or state == "over"
			sewLive:set(on, true)
			stampLive:set(on and not isTouch and not open, true)
			-- on the title and at the end the corner is free, in play the tape measure hangs there
			local x = if state == "play" then -300 else -84
			sew.Position = sew.Position:Lerp(d2(1, x, 0, 66), 1 - math.exp(-9 * dt))
			stamp.Position = sew.Position + px(-70, 2)
			local want = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Sel" else "P"
			if letter.Text ~= want then
				letter.Text = want
			end
			local u = come:step(dt)
			sheet.Visible = open or u > 0.01
			if sheet.Visible then
				-- it slides up from below, like a sheet pulled out of a drawer
				sheet.Position = d2(0.5, 0, 0.5 + (1 - u) * 0.95, 0)
				sheet.Rotation = -1.5 + (1 - u) * 9
				lay()
			end
		end,
	}
end

return Settings
