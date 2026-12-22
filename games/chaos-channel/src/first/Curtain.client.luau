--!strict
-- The very first frame: a test card that covers the lot until the title takes over.
-- Self-contained on purpose; nothing else has replicated yet.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local gui = Instance.new("ScreenGui")
gui.Name = "Curtain"
gui.DisplayOrder = 200
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false

local BARS = {
	{ 251, 239, 213 },
	{ 242, 177, 52 },
	{ 31, 138, 133 },
	{ 120, 178, 92 },
	{ 238, 126, 120 },
	{ 228, 71, 43 },
	{ 58, 74, 122 },
}
for i, c in BARS do
	local f = Instance.new("Frame")
	f.Name = "Bar" .. i
	f.BorderSizePixel = 0
	f.Position = UDim2.new((i - 1) / 7, -1, 0, 0)
	f.Size = UDim2.new(1 / 7, 2, 1, 0)
	f.BackgroundColor3 = Color3.fromRGB(c[1], c[2], c[3])
	f.Parent = gui
end
local band = Instance.new("Frame")
band.Name = "Band"
band.BorderSizePixel = 0
band.AnchorPoint = Vector2.new(0.5, 0.5)
band.Position = UDim2.fromScale(0.5, 0.5)
band.Size = UDim2.fromScale(1, 0.22)
band.BackgroundColor3 = Color3.fromRGB(56, 27, 19)
band.ZIndex = 3
band.Parent = gui
local t = Instance.new("TextLabel")
t.Name = "Words"
t.BackgroundTransparency = 1
t.AnchorPoint = Vector2.new(0.5, 0.5)
t.Position = UDim2.fromScale(0.5, 0.5)
t.Size = UDim2.fromScale(0.8, 0.42)
t.Text = "PLEASE STAND BY"
t.TextScaled = true
t.TextColor3 = Color3.fromRGB(251, 239, 213)
t.FontFace = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
t.ZIndex = 4
t.Parent = band
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- An impatient click counts: the card answers now and the title lifts by itself once the set is ready.
local listen: RBXScriptConnection
listen = UserInputService.InputBegan:Connect(function(input)
	local kind = input.UserInputType
	if
		kind == Enum.UserInputType.MouseButton1
		or kind == Enum.UserInputType.Touch
		or kind == Enum.UserInputType.Keyboard
		or kind == Enum.UserInputType.Gamepad1
	then
		listen:Disconnect()
		gui:SetAttribute("Pressed", true)
		t.Text = "YOU ARE ON NEXT!"
		t.Size = UDim2.fromScale(0.8, 0.56)
		TweenService:Create(
			t,
			TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(0.8, 0.42) }
		):Play()
	end
end)
gui.Destroying:Once(function()
	listen:Disconnect()
end)
