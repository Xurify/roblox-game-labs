--!strict
--[[ Settings: the card with sound, mouse and calm, hung up like a timetable. P, Select on a gamepad, or the small brass button.
  Settings.build(parent, { sound = fn(0..1), hold = fn(open) })
  Settings.toggle(on?)    Settings.button(on)     Settings.isOpen() ]]
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Settings = {}
Settings.values = { sound = 0.8, mouse = 0.4, calm = 0 }
Settings.changed = function(_: { [string]: number }) end
type Hooks = { sound: (number) -> (), hold: (boolean) -> () }
local hooks: Hooks
local root: Frame
local page: Frame? = nil
local small: TextButton
local open = false
local y = Move.spring(-1.2, 12, 0.62)
local turn = Move.spring(0, 6, 0.2)
local W, H = 520, 440

-- 0.4 on the rail is the speed the player has set in Roblox itself
local function speed(v: number): number
	return if v < 0.4 then 0.25 + v / 0.4 * 0.75 else 1 + (v - 0.4) / 0.6 * 2.2
end
local function apply(name: string)
	local v = (Settings.values :: any)[name] :: number
	if name == "sound" then
		hooks.sound(v * 1.25)
	elseif name == "mouse" then
		UserInputService.MouseDeltaSensitivity = speed(v)
	else
		Move.still = v > 0.5
		Players.LocalPlayer:SetAttribute("Calm", v > 0.5)
	end
end

local function row(parent: Instance, at: number, name: string, text: string, two: boolean): () -> ()
	local icon = Goods.image(parent, "sign_" .. name, 84, at, Vector2.new(66, 70))
	icon.ZIndex = 2
	local l = Instance.new("TextLabel")
	l.Name = text
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0, 0.5)
	l.Position = UDim2.fromOffset(126, at)
	l.Size = UDim2.fromOffset(110, 50)
	l.FontFace = Look.BIG
	l.TextSize = 38
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = Look.INK
	l.Text = text
	l.ZIndex = 2
	l.Parent = parent
	local x0, wide = 246, if two then 92 else 212
	local rail = Goods.image(parent, if two then "rail_short" else "rail", x0 + wide / 2, at + 4)
	rail.ZIndex = 2
	local knob = Goods.image(parent, "knob", x0, at + 2)
	knob.ZIndex = 4
	local b = Instance.new("TextButton")
	b.Name = name
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(x0 + wide / 2, at)
	b.Size = UDim2.fromOffset(wide + 60, 66)
	b.ZIndex = 6
	b.Modal = true
	b.Parent = parent
	local size = Move.scale(knob)
	local values = Settings.values :: any
	local s = Move.spring(values[name], 26, 0.7)
	local lit = Move.spring(1, 24, 0.5)
	local awake = false
	local function wake()
		if awake then
			return
		end
		awake = true
		Move.run(function(dt)
			if not knob.Parent then
				return false
			end
			knob.Position = UDim2.fromOffset(x0 + wide * s:step(dt), at + 2)
			knob.Rotation = (s.x - 0.5) * 260
			size.Scale = lit:step(dt)
			if Move.rests(s) and Move.rests(lit) then
				awake = false
				return false
			end
			return true
		end)
	end
	local function set(v: number)
		v = if two then (if v > 0.5 then 1 else 0) else math.clamp(v, 0, 1)
		if math.floor(v * 10) ~= math.floor(values[name] * 10) or (two and v ~= values[name]) then
			Move.sound("ui_tick")
		end
		values[name] = v
		s.to = v
		apply(name)
		wake()
	end
	local held = false
	local function drag(x: number)
		set((x - rail.AbsolutePosition.X - rail.AbsoluteSize.X / 2) / (wide * Move.fitted) + 0.5)
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			held = true
			lit.to = 0.92
			if two then
				set(1 - values[name])
			else
				drag(i.Position.X)
				s.x += (s.to - s.x) * 0.6
			end
			wake()
		elseif i.KeyCode == Enum.KeyCode.DPadLeft then
			set(values[name] - (if two then 1 else 0.1))
		elseif i.KeyCode == Enum.KeyCode.DPadRight then
			set(values[name] + (if two then 1 else 0.1))
		end
	end)
	local a = UserInputService.InputChanged:Connect(function(i)
		if
			held
			and not two
			and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch)
		then
			drag(i.Position.X)
		end
	end)
	local z = UserInputService.InputEnded:Connect(function(i)
		if
			held and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch)
		then
			held = false
			lit.to = 1
			wake()
			Settings.changed(values)
		end
	end)
	local function touch(on: boolean)
		if not held then
			lit.to = if on then 1.12 else 1
			wake()
		end
	end
	for _, e in { b.MouseEnter, b.SelectionGained } :: { any } do
		e:Connect(function()
			touch(true)
		end)
	end
	for _, e in { b.MouseLeave, b.SelectionLost } :: { any } do
		e:Connect(function()
			touch(false)
		end)
	end
	wake()
	return function()
		a:Disconnect()
		z:Disconnect()
	end
end

local ends: { () -> () } = {}
local function make(): Frame
	-- it hangs from two strings above the screen and turns a little around the top
	local p = Instance.new("Frame")
	p.Name = "Settings"
	p.BackgroundTransparency = 1
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Size = UDim2.fromOffset(W, H + 90)
	p.ZIndex = 15
	p.Parent = root
	Move.scale(p, 1)
	for _, x in { 90, W - 90 } do
		local s = Goods.image(p, "rope", x, -200)
		s.ScaleType = Enum.ScaleType.Tile
		s.Size = UDim2.fromOffset(9, 560)
	end
	Goods.image(p, "card", W / 2, H / 2).ZIndex = 1
	ends = {
		row(p, 96, "sound", "Sound", false),
		row(p, 176, "mouse", "Mouse", false),
		row(p, 256, "calm", "Calm", true),
	}
	local b = Instance.new("TextButton")
	b.Name = "Play"
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(W / 2, H - 62)
	b.Size = UDim2.fromOffset(300, 84)
	b.ZIndex = 5
	b.Modal = true
	b.Parent = p
	Settings.plate(b, "Play", 40)
	Move.button(b, {
		act = function()
			Settings.toggle(false)
		end,
	})
	return p
end

-- the button of this game: coral enamel in brass with a cream word
function Settings.plate(b: GuiButton, text: string, size: number)
	local plate = Goods.image(b, "plate", 0, 0)
	plate.Position = UDim2.new(0.5, 0, 0.5, 5)
	plate.Size = UDim2.new(1, 28, 1, 26)
	plate.ZIndex = 1
	local clip = Instance.new("Frame")
	clip.Name = "Glint"
	clip.BackgroundTransparency = 1
	clip.AnchorPoint = Vector2.new(0.5, 0.5)
	clip.Position = UDim2.fromScale(0.5, 0.5)
	clip.Size = UDim2.new(1, -22, 1, -14)
	clip.ZIndex = 2
	clip.Parent = b
	-- it stays inside the plate: what is turned is not cut off by Roblox
	local g = Goods.image(clip, "glint", 0, 0)
	g.Size = UDim2.new(0, size * 1.5, 1, 0)
	g.ImageTransparency = 1
	for i, o in { { size * 0.055, "5A130E", 0.25 }, { 0, "FFF3D8", 0 } } :: { any } do
		local l = Instance.new("TextLabel")
		l.Name = if i == 2 then "Word" else "Edge"
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.new(0.5, 0, 0.5, o[1] + 1)
		l.Size = UDim2.fromScale(0.8, 0.9)
		l.FontFace = Look.BIG
		l.TextSize = size
		l.TextColor3 = Color3.fromHex(o[2])
		l.TextTransparency = o[3]
		l.Text = text
		l.ZIndex = 2 + i
		l.Parent = b
	end
	-- the light goes over it when it comes, and again now and then
	task.spawn(function()
		task.wait(0.25)
		while b.Parent do
			g.Position = UDim2.fromScale(0.16, 0.5)
			Move.to(g, 0.8, { Position = UDim2.fromScale(0.84, 0.5) }, Enum.EasingStyle.Sine)
			Move.to(g, 0.35, { ImageTransparency = 0.15 })
			task.wait(0.45)
			Move.to(g, 0.35, { ImageTransparency = 1 })
			task.wait(5)
		end
	end)
end

function Settings.isOpen(): boolean
	return open
end
function Settings.toggle(to: boolean?)
	local on = if to == nil then not open else to
	if on == open then
		return
	end
	open = on
	hooks.hold(on)
	y.to = if on then 0 else -1.2
	y.speed, y.bounce = if on then 12 else 15, if on then 0.62 else 1
	Move.sound(if on then "ui_card" else "ui_away")
	if on and not page then
		page = make()
	end
	turn.v += if on then 26 else 0
	Move.run(function(dt)
		local p = page
		if not p or open ~= on then
			return false
		end
		if on and not (Goods.has("card") and Goods.has("plate") and Goods.has("knob")) then
			p.Visible = false
			return true
		end
		p.Visible = true
		local f = Move.fit()
		local s = p:FindFirstChildOfClass("UIScale") :: UIScale
		s.Scale = f
		p.Position = UDim2.new(0.5, 0, 0.5 + y:step(dt), 20 * f)
		p.Rotation = if Move.calm() then 0 else turn:step(dt) + math.sin(os.clock() * 0.8) * 0.3
		if not on and y.x < -1.1 then
			for _, e in ends do
				e()
			end
			p:Destroy()
			page = nil
			return false
		end
		return true
	end)
end

function Settings.button(on: boolean)
	small.Visible = on
end

function Settings.build(parent: Instance, h: Hooks)
	hooks = h
	root = parent :: Frame
	small = Instance.new("TextButton")
	small.Name = "Pause"
	small.BackgroundTransparency = 1
	small.Text = ""
	small.AnchorPoint = Vector2.new(0.5, 0.5)
	small.Position = UDim2.fromOffset(146, 33)
	small.Size = UDim2.fromOffset(56, 56)
	small.Selectable = false
	small.Visible = false
	small.Parent = parent
	Goods.image(small, "cog", 28, 29, Vector2.new(52, 55))
	Move.button(small, {
		act = function()
			Settings.toggle()
		end,
		hover = 1.1,
		lean = 30,
	})
	for name in Settings.values :: any do
		apply(name)
	end
end

return Settings
