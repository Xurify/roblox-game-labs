--!strict
-- Runs before everything else: a painted curtain with the logo, so nobody ever sees the bare world.
-- Title.luau picks this gui up, lifts the backdrop when the scenery stands, and keeps the letters.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local CORAL = Color3.fromRGB(255, 90, 77)
local PAPER = Color3.fromRGB(255, 246, 234)
local INK = Color3.fromRGB(20, 27, 52)
local GOLD = Color3.fromRGB(255, 181, 46)
local TEAL = Color3.fromRGB(18, 200, 192)
local FACE = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)

local gui = Instance.new("ScreenGui")
gui.Name = "Curtain"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 100
gui.ResetOnSpawn = false

local back = Instance.new("Frame")
back.Name = "Backdrop"
back.AnchorPoint = Vector2.new(0.5, 0.5)
back.Position = UDim2.fromScale(0.5, 0.5)
back.Size = UDim2.fromScale(1.7, 2.2)
back.Rotation = -8
back.BackgroundColor3 = CORAL
back.BorderSizePixel = 0
back.ClipsDescendants = false
back.Parent = gui
-- poster stripes in the team colours
for i, s in
	{
		{ 0.16, 0.05, TEAL },
		{ 0.225, 0.012, PAPER },
		{ 0.75, 0.09, INK },
		{ 0.725, 0.014, GOLD },
	}
do
	local band = Instance.new("Frame")
	band.Name = "Band" .. i
	band.BorderSizePixel = 0
	band.Position = UDim2.fromScale(0, s[1] :: number)
	band.Size = UDim2.fromScale(1, s[2] :: number)
	band.BackgroundColor3 = s[3] :: Color3
	band.Parent = back
end

local logo = Instance.new("Frame")
logo.Name = "Logo"
logo.BackgroundTransparency = 1
logo.AnchorPoint = Vector2.new(0.5, 0.5)
logo.Position = UDim2.fromScale(0.5, 0.42)
logo.Size = UDim2.fromOffset(1000, 460)
logo.Rotation = -5
logo.Parent = gui
local fit = Instance.new("UIScale")
fit.Name = "Fit"
fit.Parent = logo
local function layout()
	local v = gui.AbsoluteSize
	if v.X > 10 then
		fit.Scale = math.min(v.X / 1150, v.Y / 720)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

-- One letter: a thick ink block behind a flat face, like cut vinyl. Text cannot be set larger than 100,
-- so every letter is drawn at 100 and blown up by its own scale.
local function letter(char: string, x: number, y: number, size: number, turn: number, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = "Letter"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(100, 100)
	f.Rotation = turn
	local blow = Instance.new("UIScale")
	blow.Scale = size / 100
	blow.Parent = f
	if char == "O" then
		-- the O is the ball
		local function disc(parent: Instance, d: number, at: UDim2, c: Color3): Frame
			local o = Instance.new("Frame")
			o.AnchorPoint = Vector2.new(0.5, 0.5)
			o.Position = at
			o.Size = UDim2.fromOffset(d, d)
			o.BackgroundColor3 = c
			o.BorderSizePixel = 0
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = o
			o.Parent = parent
			return o
		end
		for step = 4, 1, -1 do
			disc(f, 88, UDim2.new(0.5, step * 2, 0.5, step * 2.4), INK)
		end
		disc(f, 88, UDim2.fromScale(0.5, 0.5), INK)
		local face = disc(f, 78, UDim2.fromScale(0.5, 0.5), TEAL)
		face.Name = "Ball"
		-- a band whose corners stay inside the circle, so nothing needs clipping
		for i, w in { 0.34, 0.2 } do
			local stripe = Instance.new("Frame")
			stripe.AnchorPoint = Vector2.new(0.5, 0.5)
			stripe.Position = UDim2.fromScale(0.5, 0.5)
			stripe.Size = UDim2.fromScale(if i == 1 then 0.98 else 1.0, w)
			stripe.BorderSizePixel = 0
			stripe.BackgroundColor3 = if i == 1 then INK else GOLD
			stripe.Rotation = -24
			stripe.Parent = face
		end
		local shine = disc(face, 10, UDim2.fromScale(0.3, 0.2), PAPER)
		shine.Size = UDim2.fromOffset(20, 9)
		shine.Rotation = -32
	else
		for step = 4, 0, -1 do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.new(0.5, step * 2, 0.5, step * 2.4)
			t.Size = UDim2.fromScale(1.6, 1.4)
			t.FontFace = FACE
			t.TextSize = 100
			t.Text = char
			t.TextColor3 = if step == 0 then color else INK
			local s = Instance.new("UIStroke")
			s.Color = INK
			s.Thickness = 5
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = t
			t.Parent = f
		end
	end
	f.Parent = logo
	return f
end

-- advance widths of the face, in units of the letter size
local ADVANCE: { [string]: number } = {
	D = 0.78,
	O = 0.8,
	G = 0.78,
	E = 0.67,
	B = 0.76,
	L = 0.62,
	I = 0.36,
	T = 0.66,
	Z = 0.68,
}
local letters: { { f: Frame, home: UDim2, at: number } } = {}
-- sets a word as one tight block of the given width, letters touching
local function word(text: string, width: number, y: number, color: Color3, turns: { number }, lift: { number })
	local total = 0
	for i = 1, #text do
		total += ADVANCE[text:sub(i, i)]
	end
	local size = width / total
	local x = 500 - width / 2
	for i = 1, #text do
		local char = text:sub(i, i)
		local w = ADVANCE[char] * size
		local home = UDim2.fromOffset(x + w / 2, y + lift[i])
		x += w
		local f = letter(char, 0, 0, size * 1.03, turns[i], color)
		f.ZIndex = 10 + #letters
		f.Position = home - UDim2.fromOffset(0, 900)
		table.insert(letters, { f = f, home = home, at = 0.05 + #letters * 0.055 })
	end
end
word("DODGE", 800, 130, PAPER, { -4, 0, 2, -2, 4 }, { 5, 2, -3, 4, -2 })
word("BLITZ", 780, 318, GOLD, { -3, 3, -2, 2, 5 }, { 2, -3, 4, -2, 2 })

local player = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
gui.Parent = (player :: Player):WaitForChild("PlayerGui", 10)
layout()

local start = os.clock()
for _, l in letters do
	task.delay(l.at, function()
		TweenService
			:Create(l.f, TweenInfo.new(0.42, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = l.home })
			:Play()
	end)
end
-- while the court is being built the letters keep hopping one after another, as if a ball ran across them
local loop: RBXScriptConnection
loop = RunService.RenderStepped:Connect(function()
	if not gui.Parent or gui:GetAttribute("Leaving") then
		loop:Disconnect()
		return
	end
	local t = os.clock() - start - 1.1
	if t < 0 then
		return
	end
	local head = (t * 11) % 16
	for i, l in letters do
		local d = math.abs(head - i)
		local hop = if d < 1.3 then (1 - d / 1.3) ^ 2 * 26 else 0
		l.f.Position = l.home - UDim2.fromOffset(0, hop)
	end
end)
