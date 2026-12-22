--!strict
-- The very first frame: a plain burgundy card and one typed line. The real title sequence replaces it.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local gui = Instance.new("ScreenGui")
gui.Name = "Curtain"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 200
gui.ResetOnSpawn = false
local back = Instance.new("Frame")
back.Size = UDim2.fromScale(1, 1)
back.BorderSizePixel = 0
back.BackgroundColor3 = Color3.fromRGB(124, 31, 46)
back.Parent = gui
local word = Instance.new("TextLabel")
word.BackgroundTransparency = 1
word.Size = UDim2.fromScale(1, 0.1)
word.Position = UDim2.fromScale(0, 0.45)
word.FontFace = Font.new("rbxasset://fonts/families/SpecialElite.json")
word.Text = "Straighten your bow tie."
word.TextSize = 30
word.TextColor3 = Color3.fromRGB(244, 232, 208)
word.Parent = gui
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
if playerGui then
	gui.Parent = playerGui
end
ReplicatedFirst:RemoveDefaultLoadingScreen()
-- The line waits for its typewriter: a fallback font would spoil the first second.
word.TextTransparency = 1
pcall(function()
	game:GetService("ContentProvider"):PreloadAsync({ word })
end)
word.TextTransparency = 0
