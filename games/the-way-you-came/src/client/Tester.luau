--!strict
-- Studio only: F2 or the small T opens a list to jump about with. Not part of the game.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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
	tab.AnchorPoint = Vector2.new(1, 0)
	tab.Position = UDim2.new(1, -72, 0, 14)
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
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = panel
	local buttons: { TextButton } = {}
	local function button(text: string, act: () -> ())
		local b = Instance.new("TextButton")
		b.Name = text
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
	for _, n in { 1, 2, 3, 5, 8, 12, 20, 30 } do
		button("Go to floor " .. n, function()
			send("floor", n)
		end)
	end
	button("Give me the key", function()
		send("key")
	end)
	button("Finish this floor", function()
		send("finish")
	end)
	button("Let it catch me", function()
		send("caught")
	end)
	local mark: { Highlight } = {}
	button("Show it through walls", function()
		if #mark > 0 then
			for _, h in mark do
				h:Destroy()
			end
			table.clear(mark)
			return
		end
		for _, b in Watch.behind do
			local h = Instance.new("Highlight")
			h.FillTransparency = 0.6
			h.Adornee = b.model
			h.Parent = Hud.menu
			table.insert(mark, h)
		end
	end)
	for _, n in { 0, 1, 7, 18, 40 } do
		button("Title with " .. n .. " windows", function()
			send("windows", n)
		end)
	end
	button("Leave and come back", function()
		send("rejoin")
	end)
	button("Forget everything", function()
		send("forget")
	end)
	local function toggle()
		panel.Visible = not panel.Visible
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
