--!strict
-- Only in Studio: F2 or the small T button. Jumps to any size, prepares, gives, fills the town.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Tester = {}
Tester.open = false

function Tester.start(changed: (boolean) -> ())
	if not RunService:IsStudio() then
		return
	end
	local ask = ReplicatedStorage:WaitForChild("Ask", 10) :: RemoteEvent
	local gui = Instance.new("ScreenGui")
	gui.Name = "Tester"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size, panel.Position = UDim2.fromOffset(250, 486), UDim2.fromOffset(12, 60)
	panel.BackgroundColor3, panel.BackgroundTransparency = Color3.fromRGB(26, 22, 30), 0.1
	panel.Visible = false
	panel.Parent = gui
	local grid = Instance.new("UIGridLayout")
	grid.CellSize, grid.CellPadding = UDim2.fromOffset(118, 40), UDim2.fromOffset(6, 6)
	grid.Parent = panel
	local list: { { any } } = {
		{ "Big", "size", 49 },
		{ "Middle", "size", 20 },
		{ "Hand", "size", 8 },
		{ "Thumb", "size", 2 },
		{ "Drawers", "prep", "drawers" },
		{ "Ruler", "prep", "ruler" },
		{ "Wagon", "prep", "wagon" },
		{ "Switch", "prep", "points" },
		{ "Biscuit", "prep", "biscuit" },
		{ "Give a thing", "give" },
		{ "At the door", "door" },
		{ "Wake the cat", "cat" },
		{ "8 s left", "late" },
		{ "Town 0", "town", 0 },
		{ "Town 4", "town", 4 },
		{ "Town 12", "town", 12 },
		{ "Leave, come back", "rejoin" },
		{ "Delete save", "reset" },
		{ "New evening", "new" },
		{ "Small phone", "thumbs" },
	}
	for i, e in list do
		local b = Instance.new("TextButton")
		b.Name = e[1]
		b.LayoutOrder = i
		b.Text = e[1]
		b.TextSize = 15
		b.Font = Enum.Font.GothamMedium
		b.TextColor3 = Color3.fromRGB(240, 236, 230)
		b.BackgroundColor3 = Color3.fromRGB(66, 56, 74)
		b.Activated:Connect(function()
			if e[2] == "thumbs" then
				workspace:SetAttribute("Thumbs", not workspace:GetAttribute("Thumbs"))
				return
			end
			ask:FireServer("tester", e[2], e[3])
		end)
		b.Parent = panel
	end
	local function flip()
		Tester.open = not Tester.open
		panel.Visible = Tester.open
		changed(Tester.open)
	end
	local t = Instance.new("TextButton")
	t.Name = "T"
	t.Text = "T"
	t.TextSize = 16
	t.Font = Enum.Font.GothamBold
	t.Size, t.Position = UDim2.fromOffset(30, 30), UDim2.fromOffset(12, 20)
	t.TextColor3 = Color3.fromRGB(240, 236, 230)
	t.BackgroundColor3, t.BackgroundTransparency = Color3.fromRGB(26, 22, 30), 0.5
	t.Activated:Connect(flip)
	t.Parent = gui
	UserInputService.InputBegan:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.F2 then
			flip()
		end
	end)
end

return Tester
