--!strict
-- Studio only: F2 or the small T opens a list to jump about with. Not part of the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hands = require(script.Parent.Hands)
local Hud = require(script.Parent.Hud)
local HudEnd = require(script.Parent.HudEnd)
local Look = require(script.Parent.Ui.Look)

-- the screens alone, without playing up to them
local function ending(won: boolean, people: number, best: number)
	local riders = {}
	for i = 1, people do
		riders[i] = {
			id = i,
			kind = ({ "hare", "moth", "lantern", "matchbox", "paper", "snowman" })[(i - 1) % 6 + 1],
			version = 1,
			pay = 5,
			row = 5 - (i - 1) // 2,
			side = if i % 2 == 0 then "L" else "R",
		}
	end
	HudEnd.show({
		won = won,
		people = if won then people else 0,
		coins = if won then people * 9 else 0,
		best = best,
		isBest = won and people > best,
		mark = math.max(best, people) + 1,
		riders = if won then riders else {},
		right = 1,
		trail = {
			{ id = 99, row = 5, side = "R" },
			{ id = 99, row = 4, side = "L" },
			{ id = 99, row = 3, side = "L" },
			{ id = 99, row = 2, side = "R" },
		},
		lost = if won then nil else { id = 99 },
	}, function() end)
end
local SCREENS: { { any } } = {
	{ "Ticket: home", ending, true, 4, 6 },
	{ "Ticket: best", ending, true, 7, 6 },
	{ "Ticket: lost", ending, false, 0, 7 },
	{
		"Settings",
		function()
			Hud.settings.toggle(true)
		end,
	},
	{
		"Play button",
		function()
			Hud.opening(function() end)
		end,
	},
	{
		"Somebody pays",
		function()
			Hud.pay(12, 12, Vector3.new(4, 4, -16))
		end,
	},
}

local Tester = {}

function Tester.open(send: (string, any?) -> ())
	if not RunService:IsStudio() then
		return
	end
	local tab = Instance.new("TextButton")
	tab.Name = "TesterTab"
	tab.Position = UDim2.fromOffset(184, 11)
	tab.Size = UDim2.fromOffset(44, 44)
	tab.BackgroundTransparency = 1
	tab.TextColor3 = Hud.CREAM
	tab.TextTransparency = 0.75
	tab.FontFace = Hud.FONT
	tab.TextSize = 20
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
			q.BackgroundColor3 = Look.PAPER
			q.BackgroundTransparency = 0.04
			q.BorderSizePixel = 0
			q.ZIndex = 20
			q.Visible = false
			q.Parent = Hud.gui
			local list = Instance.new("UIListLayout")
			list.Padding = UDim.new(0, 4)
			list.HorizontalAlignment = Enum.HorizontalAlignment.Center
			list.Parent = q
			local entries: { { any } } = table.clone(SCREENS)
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
				b.BackgroundColor3 = if type(e[2]) == "function" then Look.CORAL else Look.CREAM
				b.BorderSizePixel = 0
				b.TextColor3 = if type(e[2]) == "function" then Look.CREAM else Look.INK
				b.FontFace = Hud.FONT
				b.TextSize = 16
				b.Text = e[1]
				b.ZIndex = 21
				b.Parent = q
				table.insert(buttons, b)
				b.Activated:Connect(function()
					toggle()
					if type(e[2]) == "function" then
						e[2](e[3], e[4], e[5])
					else
						send(e[2], e[3])
					end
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
