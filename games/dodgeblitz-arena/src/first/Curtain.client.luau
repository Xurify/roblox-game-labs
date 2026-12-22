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
		fit.Scale = math.min(v.X / 1280, v.Y / 760)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

-- one letter: a thick ink block behind a flat face, like cut vinyl
local function letter(char: string, x: number, y: number, size: number, turn: number, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = "Letter"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(size * 1.1, size)
	f.Rotation = turn
	if char == "O" then
		-- the O is the ball
		local d = size * 0.8
		for step = 3, 0, -1 do
			local disc = Instance.new("CanvasGroup")
			disc.AnchorPoint = Vector2.new(0.5, 0.5)
			disc.Position = UDim2.new(0.5, step * 5, 0.5, step * 6)
			disc.Size = UDim2.fromOffset(d + 16, d + 16)
			disc.BackgroundColor3 = INK
			disc.BorderSizePixel = 0
			disc.Parent = f
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = disc
			if step == 0 then
				disc.Name = "Ball"
				local face = Instance.new("CanvasGroup")
				face.AnchorPoint = Vector2.new(0.5, 0.5)
				face.Position = UDim2.fromScale(0.5, 0.5)
				face.Size = UDim2.fromOffset(d, d)
				face.BackgroundColor3 = TEAL
				face.BorderSizePixel = 0
				local cc = c:Clone()
				cc.Parent = face
				for i, w in { 0.36, 0.2 } do
					local stripe = Instance.new("Frame")
					stripe.AnchorPoint = Vector2.new(0.5, 0.5)
					stripe.Position = UDim2.fromScale(0.5, 0.5)
					stripe.Size = UDim2.fromScale(1.2, w)
					stripe.BorderSizePixel = 0
					stripe.BackgroundColor3 = if i == 1 then INK else GOLD
					stripe.Rotation = -24
					stripe.Parent = face
				end
				local shine = Instance.new("Frame")
				shine.Position = UDim2.fromScale(0.2, 0.13)
				shine.Size = UDim2.fromScale(0.26, 0.13)
				shine.Rotation = -32
				shine.BackgroundColor3 = PAPER
				shine.BorderSizePixel = 0
				cc:Clone().Parent = shine
				shine.Parent = face
				face.Parent = disc
			end
		end
	else
		for step = 4, 0, -1 do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.new(0.5, step * 4, 0.5, step * 5)
			t.Size = UDim2.fromScale(1.6, 1.4)
			t.FontFace = FACE
			t.TextSize = size
			t.Text = char
			t.TextColor3 = if step == 0 then color else INK
			local s = Instance.new("UIStroke")
			s.Color = INK
			s.Thickness = 8
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = t
			t.Parent = f
		end
	end
	f.Parent = logo
	return f
end

local letters: { { f: Frame, home: UDim2, at: number } } = {}
local function word(
	text: string,
	xs: { number },
	y: number,
	size: number,
	color: Color3,
	turns: { number },
	lift: { number }
)
	for i = 1, #text do
		local home = UDim2.fromOffset(xs[i], y + lift[i])
		local f = letter(text:sub(i, i), xs[i], y + lift[i], size, turns[i], color)
		f.ZIndex = 10 + #letters
		f.Position = home - UDim2.fromOffset(0, 900)
		table.insert(letters, { f = f, home = home, at = 0.05 + #letters * 0.055 })
	end
end
word("DODGE", { 150, 318, 490, 666, 822 }, 125, 208, PAPER, { -5, 0, 3, -2, 5 }, { 6, 4, -4, 6, -2 })
word("BLITZ", { 246, 386, 492, 616, 768 }, 318, 226, GOLD, { -3, 4, -2, 3, 6 }, { 2, -4, 5, -3, 2 })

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
