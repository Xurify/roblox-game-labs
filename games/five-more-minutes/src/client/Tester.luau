--!strict
-- Studio only: F2 or the small T opens a list to jump about with. Not part of the game.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Kinds = require(game:GetService("ReplicatedStorage").Shared.Sim.Things)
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
	tab.Position = UDim2.fromOffset(120, 8)
	tab.Size = UDim2.fromOffset(44, 44)
	tab.BackgroundTransparency = 0.8
	tab.BackgroundColor3 = Hud.ink
	tab.TextColor3 = Hud.pale
	tab.TextTransparency = 0.6
	tab.FontFace = Hud.font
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
		b.Size = UDim2.new(1, -12, 0, if small then 44 else 34)
		b.BackgroundColor3 = Color3.fromRGB(72, 62, 92)
		b.TextColor3 = Hud.pale
		b.FontFace = Hud.font
		b.TextSize = 15
		b.Text = text
		b.Parent = panel
		table.insert(buttons, b)
		b.Activated:Connect(function()
			act()
		end)
	end
	for _, a in
		{
			{ "In the dream:", "" },
			{ "One layer deeper", "layer" },
			{ "To the alarm", "ring" },
			{ "Under a fold", "fold" },
			{ "One of them comes", "come" },
			{ "Tuck me in", "caught" },
			{ "Hold the whale", "hold", "whale" },
			{ "Hold the door", "hold", "door" },
			{ "Hold the night light", "hold", "light" },
			{ "At home:", "" },
			{ "One under the bed", "guest", true },
			{ "Nobody under the bed", "guest", false },
			{ "All things", "all" },
			{ "Best 1:30", "best", 90 },
			{ "Leave and come back", "rejoin" },
			{ "Forget everything", "forget" },
			{ "Odds (in the output)", "odds" },
		} :: { any }
	do
		button(a[1], function()
			if a[2] ~= "" then
				toggle()
				send(a[2], a[3])
			end
		end)
	end
	for _, kind in Kinds.list do
		button("Give: " .. kind.name, function()
			send("give", kind.id)
		end)
	end
	function toggle()
		panel.Visible = not panel.Visible
		Watch.testing = panel.Visible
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
