--!strict
-- Almost nothing on the screen: a dot, a ring round the thing you can use, sound captions, and one line now and then.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Paint = require(script.Parent.Kit.Paint)

local Hud = {}
Hud.captions = true
Hud.goals = (nil :: any) :: Frame

local PALE = Color3.fromRGB(238, 226, 202)
local INK = Color3.fromRGB(14, 14, 22)
local SERIF = Font.new("rbxasset://fonts/families/Merriweather.json")
local ITALIC = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
Hud.pale, Hud.ink, Hud.serif, Hud.italic = PALE, INK, SERIF, ITALIC

local gui = Players.LocalPlayer:WaitForChild("PlayerGui", 20) :: PlayerGui
local function layer(name: string, order: number): ScreenGui
	local s = Instance.new("ScreenGui")
	s.Name = name
	s.IgnoreGuiInset = true
	s.ResetOnSpawn = false
	s.DisplayOrder = order
	s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	s.Parent = gui
	return s
end
local view = layer("View", 1)
local dark = layer("Dark", 5)
local words = layer("Words", 10)
local menu = layer("Menu", 20)
Hud.view, Hud.words, Hud.menu = view, words, menu

for _, t in
	{
		Enum.CoreGuiType.PlayerList,
		Enum.CoreGuiType.Health,
		Enum.CoreGuiType.Backpack,
		Enum.CoreGuiType.EmotesMenu,
		Enum.CoreGuiType.Chat,
	}
do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(t, false)
	end)
end

local function text(parent: Instance, size: number, font: Font): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = font
	l.TextSize = size
	l.TextColor3 = PALE
	l.TextWrapped = true
	l.Parent = parent
	return l
end
Hud.text = text
local function round(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r, 0)
	c.Parent = o
end

-- dark edges, as if you looked through something
local edge = Instance.new("ImageLabel")
edge.Name = "Glow"
edge.Size = UDim2.fromScale(1, 1)
edge.BackgroundTransparency = 1
edge.ImageTransparency = 0.45
edge.Parent = view
task.spawn(function()
	local img = Paint.image(128, 72, function(x, y)
		local u, v = (x / 128 - 0.5) * 2, (y / 72 - 0.5) * 2
		local d = math.sqrt(u * u * 0.9 + v * v * 0.8)
		return 0.02, 0.02, 0.06, Paint.smooth(0.62, 1.5, d)
	end)
	if img then
		edge.ImageContent = img
	end
end)

local black = Instance.new("Frame")
black.Name = "Black"
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.fromRGB(4, 4, 8)
black.BorderSizePixel = 0
black.Parent = dark
local blackTween: Tween? = nil
function Hud.fade(to: number, time: number, wait: boolean?)
	if blackTween then
		blackTween:Cancel()
	end
	black.Visible = true
	local tw =
		TweenService:Create(black, TweenInfo.new(time, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 - to })
	blackTween = tw
	tw:Play()
	if wait then
		task.wait(time)
	end
end
function Hud.cut(to: number)
	if blackTween then
		blackTween:Cancel()
	end
	black.BackgroundTransparency = 1 - to
end

local dot = Instance.new("Frame")
dot.Name = "Dot"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BackgroundColor3 = PALE
dot.BackgroundTransparency = 0.45
dot.BorderSizePixel = 0
dot.Parent = view
round(dot, 1)

local ring = Instance.new("Frame")
ring.Name = "Ring"
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Size = UDim2.fromOffset(34, 34)
ring.BackgroundColor3 = INK
ring.BackgroundTransparency = 0.45
ring.Visible = false
ring.Parent = view
round(ring, 1)
local line = Instance.new("UIStroke")
line.Color = PALE
line.Thickness = 1.5
line.Transparency = 0.15
line.Parent = ring
local letter = text(ring, 17, SERIF)
letter.Name = "KeyLetter"
letter.Size = UDim2.fromScale(1, 1)
letter.TextWrapped = false

-- what you are here to do: said clearly once, then small and pale for as long as it is true
local goals = Instance.new("Frame")
goals.Name = "Goal"
goals.AnchorPoint = Vector2.new(0.5, 0)
goals.Position = UDim2.new(0.5, 0, 0, 16)
goals.Size = UDim2.new(0.62, 0, 0, 60)
goals.BackgroundTransparency = 1
goals.Visible = false
goals.Parent = words
Hud.goals = goals
local function saying(name: string, size: number, font: Font, y: number): (TextLabel, UIStroke)
	local l = text(goals, size, font)
	l.Name = name
	l.Position = UDim2.fromOffset(0, y)
	l.Size = UDim2.new(1, 0, 0, 28)
	l.TextTransparency = 1
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(6, 6, 12)
	s.Thickness = 2.5
	s.Transparency = 1
	s.Parent = l
	return l, s
end
local goal, goalInk = saying("GoalText", 23, SERIF, 0)
local how, howInk = saying("GoalHow", 18, ITALIC, 29)
local goalCount = 0
local function show(l: TextLabel, s: UIStroke, to: number, time: number)
	TweenService:Create(l, TweenInfo.new(time), { TextTransparency = to }):Play()
	TweenService:Create(s, TweenInfo.new(time), { Transparency = math.min(1, to + 0.15) }):Play()
end
function Hud.goal(what: string, where: string)
	goalCount += 1
	local mine = goalCount
	local small = workspace.CurrentCamera.ViewportSize.Y < 520
	goal.TextSize = if small then 19 else 23
	how.TextSize = if small then 16 else 18
	goal.Text, how.Text = what, where
	show(goal, goalInk, 0, 0.5)
	show(how, howInk, 0.05, 0.5)
	task.delay(9, function()
		if goalCount == mine then
			show(goal, goalInk, 0.4, 1.5)
			show(how, howInk, 1, 1.5)
		end
	end)
end

local pads: { [string]: TextButton } = {}
local function letterFor(): string
	local t = UserInputService:GetLastInputType()
	if t.Name:find("Gamepad") then
		return "X"
	end
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "" else "E"
end
-- where: a spot in the world, or nil for nothing in reach
function Hud.target(where: Vector3?)
	if not where then
		ring.Visible = false
		if pads.Use then
			pads.Use.BackgroundTransparency = 0.75
		end
		return
	end
	local p, on = workspace.CurrentCamera:WorldToViewportPoint(where)
	ring.Visible = on
	-- never on top of the words at the bottom
	ring.Position = UDim2.fromOffset(p.X, math.min(p.Y, workspace.CurrentCamera.ViewportSize.Y * 0.8))
	letter.Text = letterFor()
	if pads.Use then
		pads.Use.BackgroundTransparency = 0.3
	end
end
function Hud.walking(on: boolean)
	dot.Visible = on
	if not on then
		ring.Visible = false
	end
	for _, b in pads do
		b.Visible = on
	end
	Hud.goals.Visible = on
end

-- thumb buttons, only where there is no keyboard
function Hud.touch(use: () -> (), run: (boolean) -> ())
	if not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled then
		return
	end
	local function pad(name: string, label: string, size: number, x: number, y: number): TextButton
		local b = Instance.new("TextButton")
		b.Name = name
		b.AnchorPoint = Vector2.new(1, 1)
		b.Position = UDim2.new(1, x, 1, y)
		b.Size = UDim2.fromOffset(size, size)
		b.BackgroundColor3 = INK
		b.BackgroundTransparency = 0.5
		b.FontFace = SERIF
		b.TextSize = 17
		b.TextColor3 = PALE
		b.Text = label
		b.AutoButtonColor = false
		b.Visible = false
		b.Parent = view
		round(b, 1)
		local s = Instance.new("UIStroke")
		s.Color = PALE
		s.Transparency = 0.5
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = b
		pads[name] = b
		return b
	end
	pad("Use", "Use", 84, -36, -40).InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			use()
		end
	end)
	local r = pad("Run", "Run", 70, -134, -30)
	r.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			run(true)
			r.BackgroundTransparency = 0.2
		end
	end)
	r.InputEnded:Connect(function()
		run(false)
		r.BackgroundTransparency = 0.5
	end)
end

-- sound captions, bottom left of the middle: small, at most two, never in the way
local list = Instance.new("Frame")
list.Name = "Captions"
list.AnchorPoint = Vector2.new(0.5, 1)
list.Position = UDim2.new(0.5, 0, 1, -34)
list.Size = UDim2.new(0.8, 0, 0, 70)
list.BackgroundTransparency = 1
list.Parent = words
local stack = Instance.new("UIListLayout")
stack.VerticalAlignment = Enum.VerticalAlignment.Bottom
stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
stack.Padding = UDim.new(0, 4)
stack.Parent = list
local lastSaid: { [string]: number } = {}
local shown: { TextLabel } = {}
function Hud.caption(what: string, every: number?)
	if not Hud.captions then
		return
	end
	local t = os.clock()
	if t - (lastSaid[what] or -99) < (every or 4) then
		return
	end
	lastSaid[what] = t
	local l = text(list, 17, SERIF)
	l.Name = "Caption"
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.TextWrapped = false
	l.Text = what
	l.BackgroundColor3 = INK
	l.BackgroundTransparency = 0.45
	round(l, 0.3)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 5)
	pad.PaddingBottom = UDim.new(0, 5)
	pad.Parent = l
	table.insert(shown, l)
	while #shown > 2 do
		(table.remove(shown, 1) :: TextLabel):Destroy()
	end
	task.delay(2.6, function()
		if l.Parent then
			TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.wait(0.5)
			local i = table.find(shown, l)
			if i then
				table.remove(shown, i)
			end
			l:Destroy()
		end
	end)
end

-- the one line
local one = text(words, 30, ITALIC)
one.Name = "Line"
one.AnchorPoint = Vector2.new(0.5, 0.5)
one.Position = UDim2.fromScale(0.5, 0.79)
one.Size = UDim2.new(0.8, 0, 0, 96)
one.TextTransparency = 1
local ink = Instance.new("UIStroke")
ink.Color = Color3.fromRGB(6, 6, 12)
ink.Thickness = 3
ink.Transparency = 1
ink.Parent = one
local count = 0
function Hud.line(what: string, seconds: number, y: number?)
	count += 1
	local me = count
	one.Text = what
	local small = workspace.CurrentCamera.ViewportSize.Y < 520
	one.TextSize = if small then 22 else 30
	-- two captions fit below it, on a phone too
	one.Position = UDim2.fromScale(0.5, y or (if small then 0.7 else 0.79))
	TweenService:Create(one, TweenInfo.new(0.6), { TextTransparency = 0 }):Play()
	TweenService:Create(ink, TweenInfo.new(0.6), { Transparency = 0.12 }):Play()
	task.delay(seconds, function()
		if count == me then
			TweenService:Create(one, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
			TweenService:Create(ink, TweenInfo.new(0.9), { Transparency = 1 }):Play()
		end
	end)
end
function Hud.quiet()
	count += 1
	one.TextTransparency = 1
	ink.Transparency = 1
end

return Hud
