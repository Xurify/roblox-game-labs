--!strict
-- The first thing anyone sees: the wood at dusk, painted flat, while the real one grows behind it.
-- Ui/Title takes this layer over once the world is dressed.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")

pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local FACE = "rbxasset://fonts/families/GrenzeGotisch.json"
local hex = Color3.fromHex
local rng = Random.new(11)

local gui = Instance.new("ScreenGui")
gui.Name = "Cover"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 60
gui.ScreenInsets = Enum.ScreenInsets.None

local function frame(parent: Instance, size: UDim2, pos: UDim2, color: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Size = size
	f.Position = pos
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function shade(on: GuiObject, colors: ColorSequence, alpha: NumberSequence?, turn: number?)
	local g = Instance.new("UIGradient")
	g.Color = colors
	if alpha then
		g.Transparency = alpha
	end
	g.Rotation = turn or 90
	g.Parent = on
end

local wood = Instance.new("CanvasGroup")
wood.Name = "Wood"
wood.BorderSizePixel = 0
wood.BackgroundColor3 = Color3.new(1, 1, 1)
wood.Size = UDim2.fromScale(1, 1)
wood.Parent = gui
shade(
	wood,
	ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("1B4B50")),
		ColorSequenceKeypoint.new(0.55, hex("3E7F7C")),
		ColorSequenceKeypoint.new(1, hex("0C1A18")),
	})
)

for i = 6, 0, -1 do
	local size = 0.36 + i * 0.13
	local m = frame(
		wood,
		UDim2.fromScale(size, size),
		UDim2.fromScale(0.58, 0.38),
		if i == 0 then hex("DDEFE3") else hex("A9DCCB"),
		2
	)
	m.AnchorPoint = Vector2.new(0.5, 0.5)
	m.SizeConstraint = Enum.SizeConstraint.RelativeYY
	m.BackgroundTransparency = if i == 0 then 0.08 else 0.86 + i * 0.015
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = m
end

for layer = 1, 3 do
	for i = 1, 9 - layer do
		local w = (0.012 + layer * 0.012) * rng:NextNumber(0.7, 1.5)
		local x = (i - rng:NextNumber(0.1, 0.9)) / (9 - layer)
		if layer == 3 and x > 0.22 and x < 0.84 then
			continue
		end
		local trunk = frame(
			wood,
			UDim2.fromScale(w, 1.3),
			UDim2.fromScale(x, 0.5),
			hex("2F6B69"):Lerp(hex("081311"), layer / 3),
			2 + layer
		)
		trunk.AnchorPoint = Vector2.new(0.5, 0.5)
		trunk.Rotation = rng:NextNumber(-4, 4)
		for _ = 1, 2 do
			local limb = frame(
				trunk,
				UDim2.fromScale(0.34, 0.3),
				UDim2.fromScale(0.5, rng:NextNumber(0.1, 0.42)),
				trunk.BackgroundColor3,
				2 + layer
			)
			limb.AnchorPoint = Vector2.new(0.5, 1)
			limb.Rotation = (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(28, 52)
		end
	end
	local fog = frame(wood, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0.52), Color3.new(1, 1, 1), 2 + layer)
	shade(
		fog,
		ColorSequence.new(hex("6FA9A0"):Lerp(hex("0A1514"), layer / 3)),
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	)
end

local sheet = Instance.new("Frame")
sheet.Name = "Sheet"
sheet.BackgroundTransparency = 1
sheet.ZIndex = 20
sheet.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = sheet

local function word(text: string, size: number, x: number, y: number, name: string): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = Font.new(FACE, Enum.FontWeight.Heavy)
	l.Text = text
	-- Roblox stops growing letters at 100, so bigger ones are scaled up from 90.
	local up = math.max(1, size / 90)
	local grow = Instance.new("UIScale")
	grow.Scale = up
	grow.Parent = l
	l.TextSize = size / up
	l.TextColor3 = hex("F1E6CF")
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Size = UDim2.fromOffset(900 / up, size / up)
	l.Position = UDim2.new(0, x, 1, y)
	l.ZIndex = 22
	l.Parent = sheet
	return l
end
word("Primal", 236, 76, -480, "Primal")
word("Hunt", 236, 150, -316, "Hunt")
local note = word("Waking the forest", 30, 92, -88, "Note")
note.FontFace = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.SemiBold)

local function fit()
	local cam = workspace.CurrentCamera
	local v = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local k = if v.Y < 520 then v.Y / 610 else math.clamp(v.Y / 860, 0.8, 1.7)
	scale.Scale = k
	sheet.Size = UDim2.fromOffset(v.X / k, v.Y / k)
end
fit()
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)

local t0 = os.clock()
local link: RBXScriptConnection
link = RunService.RenderStepped:Connect(function()
	if not gui.Parent then
		link:Disconnect()
		return
	end
	fit()
	if gui:GetAttribute("Taken") then
		link:Disconnect()
		return
	end
	note.TextTransparency = 0.25 + 0.25 * math.sin((os.clock() - t0) * 3)
end)
