--!strict
-- The very first picture: warm dark behind closed eyes, until Moments/Lids has painted its lids.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local gui = Instance.new("ScreenGui")
gui.Name = "Shut"
gui.DisplayOrder = 39
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
local f = Instance.new("Frame")
f.Size = UDim2.fromScale(1, 1)
f.BorderSizePixel = 0
f.BackgroundColor3 = Color3.fromRGB(84, 26, 18)
f.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
ReplicatedFirst:RemoveDefaultLoadingScreen()
