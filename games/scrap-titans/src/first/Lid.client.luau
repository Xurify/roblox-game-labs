--!strict
-- The box lid. Covers the window from the first frame until the yard is dressed; the title screen lifts it.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Logo = require(script.Parent:WaitForChild("Logo", 10) :: ModuleScript) :: any
local rgb = Color3.fromRGB
local INK = rgb(27, 27, 32)

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
local gui = Instance.new("ScreenGui")
gui.Name = "Lid"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 90
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function frame(parent: Instance, color: Color3, pos: UDim2, size: UDim2, z: number): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Position = pos
	f.Size = size
	f.ZIndex = z
	f.Parent = parent
	return f
end
local function text(
	parent: Instance,
	s: string,
	px: number,
	color: Color3,
	pos: UDim2,
	size: UDim2,
	face: string
): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = s
	t.TextSize = px
	t.TextColor3 = color
	t.FontFace = Font.new("rbxasset://fonts/families/" .. face .. ".json", Enum.FontWeight.Bold)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = pos
	t.Size = size
	t.ZIndex = 6
	t.Parent = parent
	return t
end

local lid = frame(gui, rgb(226, 59, 46), UDim2.new(), UDim2.fromScale(1, 1), 1)
lid.Name = "Top"
lid.ClipsDescendants = true
-- diagonal printing: red field, cream and blue stripes, deep red corner
local function stripe(x: number, w: number, color: Color3, z: number)
	local f = frame(lid, color, UDim2.fromScale(x, 0.5), UDim2.fromScale(w, 2.6), z)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Rotation = 24
end
stripe(1.02, 0.5, rgb(142, 31, 28), 1)
stripe(0.745, 0.045, rgb(241, 237, 226), 2)
stripe(0.69, 0.05, rgb(37, 87, 199), 2)
stripe(0.02, 0.1, rgb(200, 44, 36), 1)

local sheet = Instance.new("Frame")
sheet.Name = "Sheet"
sheet.BackgroundTransparency = 1
sheet.AnchorPoint = Vector2.new(0.5, 0.5)
sheet.Position = UDim2.fromScale(0.36, 0.5)
sheet.Size = UDim2.fromOffset(1600, 900)
sheet.ZIndex = 4
sheet.Parent = lid
local k = Instance.new("UIScale")
k.Parent = sheet

local mark = Logo.build(sheet)
mark.root.Position = UDim2.fromOffset(800, 330)
mark.root.ZIndex = 5

local white = rgb(241, 237, 226)
text(sheet, "FIGHTING MODEL SERIES", 30, white, UDim2.fromOffset(400, 44), UDim2.fromOffset(600, 40), "Michroma")
text(sheet, "No. 01", 30, white, UDim2.fromOffset(1090, 44), UDim2.fromOffset(300, 40), "Michroma")
-- parts come off the runner as loading goes on
local cells: { Frame } = {}
local rail = frame(sheet, white, UDim2.fromOffset(480, 662), UDim2.fromOffset(640, 8), 5)
local rs = Instance.new("UIStroke")
rs.Thickness = 3
rs.Color = INK
rs.Parent = rail
for i = 1, 12 do
	local c = frame(sheet, rgb(142, 31, 28), UDim2.fromOffset(482 + (i - 1) * 54.7, 646), UDim2.fromOffset(36, 40), 6)
	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.Color = INK
	s.Parent = c
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0, if i % 3 == 0 then 20 else 7)
	r.Parent = c
	table.insert(cells, c)
end
-- The way in is on the lid from the first frame: a press during loading is kept and opens the box the moment it can.
local key = Instance.new("TextButton")
key.Name = "OpenBox"
key.AutoButtonColor = false
key.Text = ""
key.BackgroundColor3 = rgb(122, 92, 22)
key.BorderSizePixel = 0
key.AnchorPoint = Vector2.new(0.5, 1)
key.Position = UDim2.new(0.36, 0, 1, -51)
key.Size = UDim2.fromOffset(400, 85)
key.ZIndex = 8
key.Parent = lid
local bk = Instance.new("UIScale")
bk.Parent = key
local function trim(f: Instance)
	local st = Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Thickness = 4
	st.Color = INK
	st.Parent = f
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = f
end
trim(key)
local face = frame(key, rgb(255, 205, 40), UDim2.new(), UDim2.new(1, 0, 1, -8), 9)
trim(face)
local word = text(face, "OPEN THE BOX", 34, INK, UDim2.new(), UDim2.fromScale(1, 1), "Michroma")
word.TextXAlignment = Enum.TextXAlignment.Center
word.ZIndex = 10
local function press()
	if gui:GetAttribute("Pressed") or gui:GetAttribute("Lifted") then
		return
	end
	gui:SetAttribute("Pressed", true)
	face.Position = UDim2.fromOffset(0, 7)
	face.BackgroundColor3 = rgb(232, 178, 24)
	word.Text = "OPENING..."
end
key.Activated:Connect(press)
local keys = UserInputService.InputBegan:Connect(function(io: InputObject)
	local t = io.UserInputType
	if
		t == Enum.UserInputType.Keyboard
		or t == Enum.UserInputType.MouseButton1
		or t == Enum.UserInputType.Touch
		or t == Enum.UserInputType.Gamepad1
	then
		press()
	end
end)
local function fit()
	-- The camera reports a tiny screen while the place is still loading, so ask the gui first.
	local v = gui.AbsoluteSize
	if v.X < 200 then
		v = Vector2.new(1600, 900)
	end
	k.Scale = math.max(0.3, math.min(v.X / 1600, v.Y / 900) * 1.04)
	bk.Scale = math.clamp(math.min(v.X / 1600, v.Y / 900), 0.62, 1.4)
end
fit()
local pg = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
if pg then
	gui.Parent = pg
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
ReplicatedFirst:RemoveDefaultLoadingScreen()

local start = os.clock()
while gui.Parent and not gui:GetAttribute("Lifted") do
	fit()
	local done = tonumber(gui:GetAttribute("Done")) or 0
	local shown = math.max(done, math.min(0.55, (os.clock() - start) * 0.2))
	for i, c in cells do
		local on = i <= math.floor(shown * 12 + 0.001)
		if on and not c:GetAttribute("On") then
			c:SetAttribute("On", true)
			c.BackgroundColor3 = rgb(255, 198, 26)
		end
	end
	RunService.RenderStepped:Wait()
end
keys:Disconnect()
