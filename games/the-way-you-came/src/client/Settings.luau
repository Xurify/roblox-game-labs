--!strict
-- Two settings and a way out. A row on the title, and a small sheet while you are in the house. The house does not
-- wait while the sheet is open, and says so.
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)

local Settings = {}
Settings.captions = true
Settings.strength = 2
Settings.changed = function() end
Settings.leave = function() end

local NAMES = { "gentle", "normal", "strong" }
local labels: { [TextButton]: () -> string } = {}
local function refresh()
	for b, f in labels do
		if b.Parent then
			b.Text = f()
		else
			labels[b] = nil
		end
	end
end
Settings.refresh = refresh

local function button(parent: Instance, name: string, what: () -> string, act: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = UDim2.fromOffset(0, 56)
	b.AutomaticSize = Enum.AutomaticSize.X
	b.BackgroundColor3 = Hud.ink
	b.BackgroundTransparency = 0.45
	b.AutoButtonColor = true
	b.FontFace = Hud.serif
	b.TextSize = 17
	b.TextColor3 = Hud.pale
	b.Text = what()
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = b
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, 18)
	p.PaddingRight = UDim.new(0, 18)
	p.Parent = b
	labels[b] = what
	b.Activated:Connect(function()
		act()
		refresh()
	end)
	return b
end

local function both(parent: Instance)
	button(parent, "Captions", function()
		return "Sound captions: " .. (if Settings.captions then "on" else "off")
	end, function()
		Settings.captions = not Settings.captions
		Settings.changed()
	end)
	button(parent, "Strength", function()
		return "Fright: " .. NAMES[Settings.strength]
	end, function()
		Settings.strength = Settings.strength % 3 + 1
		Settings.changed()
	end)
end

local function list(parent: Instance, across: boolean): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.AutomaticSize = Enum.AutomaticSize.XY
	f.Parent = parent
	local l = Instance.new("UIListLayout")
	l.FillDirection = if across then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	l.HorizontalAlignment = if across then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center
	l.Padding = UDim.new(0, 12)
	l.Parent = f
	return f
end

function Settings.row(parent: Instance, _touch: boolean)
	local f = list(parent, true)
	f.Name = "Settings"
	f.AnchorPoint = Vector2.new(0, 1)
	f.Position = UDim2.new(0.07, 0, 1, -34)
	both(f)
end

local sheet: Frame? = nil
function Settings.close()
	if sheet then
		sheet:Destroy()
		sheet = nil
	end
	UserInputService.MouseIconEnabled = false
end
function Settings.open()
	if sheet then
		Settings.close()
		return
	end
	local f = Instance.new("Frame")
	f.Name = "Sheet"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Hud.ink
	f.BackgroundTransparency = 0.4
	f.Parent = Hud.menu
	sheet = f
	local l = list(f, false)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	local say = Hud.text(l, 20, Hud.italic)
	say.Text = "The house does not wait."
	say.TextWrapped = false
	say.Size = UDim2.fromOffset(300, 34)
	both(l)
	button(l, "Leave", function()
		return "Leave the house"
	end, function()
		Settings.close()
		Settings.leave()
	end)
	local back = button(l, "Back", function()
		return "Back"
	end, Settings.close)
	back.Modal = true -- frees the mouse
	UserInputService.MouseIconEnabled = true
end

local corner: TextButton? = nil
-- on: you are walking about in the house
function Settings.inside(on: boolean)
	if not on then
		Settings.close()
		UserInputService.MouseIconEnabled = true
	end
	if on and not corner then
		local b = Instance.new("TextButton")
		b.Name = "Pause"
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, -10, 0, 8)
		b.Size = UDim2.fromOffset(56, 56)
		b.BackgroundTransparency = 1
		b.FontFace = Hud.serif
		b.TextSize = 24
		b.TextColor3 = Hud.pale
		b.TextTransparency = 0.55
		b.Text = "..."
		b.Selectable = false
		b.Parent = Hud.menu
		b.Activated:Connect(Settings.open)
		corner = b
	end
	if corner then
		corner.Visible = on
	end
end
ContextActionService:BindAction("Pause", function(_, state)
	if state == Enum.UserInputState.Begin and corner and corner.Visible then
		Settings.open()
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.Tab, Enum.KeyCode.ButtonSelect)

return Settings
