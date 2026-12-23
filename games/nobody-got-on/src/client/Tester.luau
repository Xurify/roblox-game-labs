--!strict
-- Studio only: F2 or the small T opens a list to jump about with. Not part of the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hands = require(script.Parent.Hands)
local Hud = require(script.Parent.Hud)

local Tester = {}

function Tester.open(send: (string, any?) -> ())
	if not RunService:IsStudio() then
		return
	end
	local tab = Instance.new("TextButton")
	tab.Name = "TesterTab"
	tab.Position = UDim2.fromOffset(170, 8)
	tab.Size = UDim2.fromOffset(44, 44)
	tab.BackgroundTransparency = 0.8
	tab.BackgroundColor3 = Hud.INK
	tab.TextColor3 = Hud.CREAM
	tab.TextTransparency = 0.6
	tab.FontFace = Hud.FONT
	tab.TextSize = 16
	tab.Text = "T"
	tab.Selectable = false
	tab.Parent = Hud.gui
	local panel: ScrollingFrame? = nil
	local buttons: { TextButton } = {}
	local function toggle()
		local p = panel
		if not p then
			-- built the first time it is opened
			p = Instance.new("ScrollingFrame")
			local q = p :: ScrollingFrame
			q.Name = "Tester"
			q.AnchorPoint = Vector2.new(1, 0)
			q.Position = UDim2.new(1, -12, 0, 78)
			q.Size = UDim2.new(0, 250, 1, -180)
			q.CanvasSize = UDim2.new()
			q.AutomaticCanvasSize = Enum.AutomaticSize.Y
			q.ScrollBarThickness = 5
			q.BackgroundColor3 = Hud.INK
			q.BackgroundTransparency = 0.2
			q.BorderSizePixel = 0
			q.ZIndex = 20
			q.Visible = false
			q.Parent = Hud.gui
			local list = Instance.new("UIListLayout")
			list.Padding = UDim.new(0, 4)
			list.HorizontalAlignment = Enum.HorizontalAlignment.Center
			list.Parent = q
			local entries: { { any } } = {}
			for _, m in ReplicatedStorage.Shared.Sim.Stops:GetChildren() do
				table.insert(entries, { "Stop: " .. m.Name, "stop", { id = m.Name } })
				table.insert(entries, { "Stop: " .. m.Name .. ", hard", "stop", { id = m.Name, hard = 0.8, most = 3 } })
			end
			for _, e in
				{
					{ "Leave the stop", "leave" },
					{ "Road: sea", "leg", "sea" },
					{ "Road: paper", "leg", "paper" },
					{ "Road: wires", "leg", "wires" },
					{ "Road: town", "leg", "town" },
					{ "To the fork", "fork" },
					{ "The wrong one now", "wrong" },
					{ "One row closer", "row" },
					{ "Lights blink", "blink" },
					{ "Put off the right one", "offright" },
					{ "Put off a wrong one", "offwrong" },
					{ "To the depot", "home" },
					{ "Lose the night", "lose" },
					{ "500 coins", "coins", 500 },
					{ "All regulars", "kinds" },
					{ "All bus parts", "parts" },
					{ "Night 1", "night", 1 },
					{ "Night 2", "night", 2 },
					{ "Night 6", "night", 6 },
					{ "Leave and come back", "rejoin" },
					{ "Forget everything", "forget" },
				} :: { any }
			do
				table.insert(entries, e)
			end
			for _, e in entries do
				local b = Instance.new("TextButton")
				b.Name = e[1]
				b.Size = UDim2.new(1, -12, 0, 44)
				b.BackgroundColor3 = Color3.fromRGB(56, 50, 74)
				b.TextColor3 = Hud.CREAM
				b.FontFace = Hud.FONT
				b.TextSize = 16
				b.Text = e[1]
				b.ZIndex = 21
				b.Parent = q
				table.insert(buttons, b)
				b.Activated:Connect(function()
					toggle()
					send(e[2], e[3])
				end)
			end
			panel = q
		end
		local open = not (p :: ScrollingFrame).Visible;
		(p :: ScrollingFrame).Visible = open
		UserInputService.MouseIconEnabled = open or not Hands.isFree()
		-- frees the mouse; Roblox also counts Modal buttons inside a hidden list, so it has to be taken back
		for _, b in buttons do
			b.Modal = open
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
