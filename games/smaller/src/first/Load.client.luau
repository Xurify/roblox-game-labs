--!strict
-- The first thing anybody sees: a match in the dark. It lies where the real one lies (Moments.MATCH), so when that one is
-- struck this picture can go without a jump.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local rgb = Color3.fromRGB

local gui = Instance.new("ScreenGui")
gui.Name = "Cover"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
local dark = Instance.new("Frame")
dark.Name = "Dark"
dark.Size = UDim2.fromScale(1, 1)
dark.BorderSizePixel = 0
dark.BackgroundColor3 = rgb(11, 7, 6)
dark.Parent = gui
local square = Instance.new("Frame") -- as wide as the screen is high
square.Name = "Square"
square.Size = UDim2.fromScale(1, 1)
square.SizeConstraint = Enum.SizeConstraint.RelativeYY
square.AnchorPoint = Vector2.new(0.5, 0)
square.Position = UDim2.fromScale(0.5, 0)
square.BackgroundTransparency = 1
square.Parent = dark
local function bit(x: number, y: number, w: number, h: number, c: Color3, round: number)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position, f.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	f.Rotation = math.deg(0.62)
	f.BackgroundColor3, f.BorderSizePixel = c, 0
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(round, 0)
	r.Parent = f
	f.Parent = square
end
-- in parts of the height: 3.1 studs away, 64 degrees
local x, y, s = 0.5 + 1.54 / 3.874, 0.5 + 1.15 / 3.874, 1 / 3.874
bit(x - 0.581 * 0.5 * s, y + 0.814 * 0.5 * s, 0.05 * s, 0.95 * s, rgb(46, 33, 24), 0)
bit(x, y, 0.095 * s, 0.14 * s, rgb(60, 22, 18), 0.5)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
ReplicatedFirst:RemoveDefaultLoadingScreen()
