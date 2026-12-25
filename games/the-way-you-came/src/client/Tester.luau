--!strict
-- Studio only: F2 or the small T opens a list to jump about with. Not part of the game.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(RS:WaitForChild("Shared", 20):WaitForChild("Config", 10))
local Hands = require(script.Parent.Hands)
local Hud = require(script.Parent.Hud)
local Watch = require(script.Parent.Watch)

local Tester = {}

function Tester.open(send: (string, any?) -> ())
	if not RunService:IsStudio() then
		return
	end
	local small = workspace.CurrentCamera.ViewportSize.Y < 520
	local tab = Instance.new("TextButton")
	tab.Name = "TesterTab"
	tab.Position = UDim2.fromOffset(170, 8)
	tab.Size = UDim2.fromOffset(44, 44)
	tab.BackgroundTransparency = 0.8
	tab.BackgroundColor3 = Hud.ink
	tab.TextColor3 = Hud.pale
	tab.TextTransparency = 0.6
	tab.FontFace = Hud.serif
	tab.TextSize = 16
	tab.Text = "T"
	tab.Selectable = false
	tab.Parent = Hud.menu
	local panel = Instance.new("ScrollingFrame")
	panel.Name = "Tester"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -12, 0, 68)
	panel.Size = UDim2.new(0, 236, 1, -84)
	panel.CanvasSize = UDim2.new()
	panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
	panel.ScrollBarThickness = 4
	panel.BackgroundColor3 = Hud.ink
	panel.BackgroundTransparency = 0.25
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = Hud.menu
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 4)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = panel
	local buttons: { TextButton } = {}
	local toggle: () -> ()
	local function button(text: string, act: () -> ())
		local b = Instance.new("TextButton")
		b.Name = text
		b.LayoutOrder = #buttons
		b.Size = UDim2.new(1, -12, 0, if small then 44 else 34)
		b.BackgroundColor3 = Color3.fromRGB(52, 48, 62)
		b.TextColor3 = Hud.pale
		b.FontFace = Hud.serif
		b.TextSize = 15
		b.Text = text
		b.Parent = panel
		table.insert(buttons, b)
		b.Activated:Connect(function()
			act()
		end)
	end
	for n = 1, Config.Last do
		button("Night " .. n, function()
			toggle() -- the list keeps the mouse while it is open
			send("night", n)
		end)
	end
	for _, a in
		{
			{ "Person", "person" },
			{ "Treasure", "treasure" },
			{ "Trap", "trap" },
			{ "Open the gate", "gate" },
			{ "Next doll now", "doll" },
			{ "Catch me", "caught" },
			{ "Out, choose", "win" },
			{ "Trip 3", "trip", 3 },
			{ "Crash soon", "crash" },
			{ "Into the puzzle", "loop" },
			{ "60 buttons", "jar", 60 },
			{ "All gifts", "gifts" },
			{ "Nights 1 to 9 won", "nights", 9 },
			{ "Leave and come back", "rejoin" },
			{ "Forget everything", "forget" },
		} :: { any }
	do
		button(a[1], function()
			toggle()
			send(a[2], a[3])
		end)
	end
	function toggle()
		panel.Visible = not panel.Visible
		Watch.testing = panel.Visible
		UserInputService.MouseIconEnabled = panel.Visible or not Hands.isFree()
		-- frees the mouse; Roblox also counts Modal buttons inside a hidden list, so it has to be taken back
		for _, b in buttons do
			b.Modal = panel.Visible
		end
	end
	tab.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.F2 then
			toggle()
		end
	end)
end

return Tester
