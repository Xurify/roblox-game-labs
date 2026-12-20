--!strict
-- Studio-only Tester Panel (F2 or TEST button): tests every retention hook in minutes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local TesterRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent

local Ui = require(script.Parent.Ui)

local TesterPanel = {}

local panel: Frame? = nil

local function send(cmd: string, data: any?)
	TesterRemote:FireServer(cmd, data or {})
end

function TesterPanel.toggle()
	if panel then
		panel.Visible = not panel.Visible
	end
end

function TesterPanel.init(playerGui: PlayerGui)
	if not RunService:IsStudio() then
		return
	end
	local sg = Ui.screen(playerGui, "TesterGui", 30)
	local f = Ui.frame({
		Size = UDim2.fromOffset(320, 440),
		Position = UDim2.new(0, 12, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Ui.Palette.bg,
		BackgroundTransparency = 0.06,
		Visible = false,
		Parent = sg,
	})
	Ui.corner(f, 14)
	Ui.stroke(f, Ui.Palette.purple, 2)
	panel = f

	Ui.label({
		Size = UDim2.new(1, -56, 0, 32),
		Position = UDim2.fromOffset(12, 8),
		TextColor3 = Ui.Palette.purple,
		TextSize = 15,
		Text = "TESTER PANEL (Studio)",
		Parent = f,
	})
	local close = Ui.button({
		Size = UDim2.fromOffset(34, 30),
		Position = UDim2.new(1, -42, 0, 8),
		BackgroundColor3 = Ui.Palette.red,
		Text = "X",
		TextSize = 13,
		Parent = f,
	})
	close.Activated:Connect(TesterPanel.toggle)

	local sc = Instance.new("ScrollingFrame")
	sc.Size = UDim2.new(1, -16, 1, -50)
	sc.Position = UDim2.fromOffset(8, 42)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 5
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.new()
	sc.Parent = f

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -5, 0, 36)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.Parent = sc

	local actions: { { label: string, run: () -> (), color: Color3? } } = {
		{
			label = "+1 Hour",
			run = function()
				send("skip", { seconds = 3600 })
			end,
			color = Ui.Palette.blue,
		},
		{
			label = "+1 Day",
			run = function()
				send("skip", { seconds = 86400 })
			end,
			color = Ui.Palette.blue,
		},
		{
			label = "+7 Days",
			run = function()
				send("skip", { seconds = 7 * 86400 })
			end,
			color = Ui.Palette.blue,
		},
		{
			label = "Force Frenzy",
			run = function()
				send("event", { kind = "frenzy" })
			end,
			color = Ui.Palette.accent,
		},
		{
			label = "Force Surge",
			run = function()
				send("event", { kind = "surge" })
			end,
			color = Ui.Palette.purple,
		},
		{
			label = "Clear Event",
			run = function()
				send("event", { kind = "none" })
			end,
			color = Ui.Palette.card,
		},
		{
			label = "+500 Sparks",
			run = function()
				send("grantSparks", { amount = 500 })
			end,
			color = Ui.Palette.gold,
		},
		{
			label = "+500 XP",
			run = function()
				send("grantXp", { amount = 500 })
			end,
			color = Ui.Palette.gold,
		},
		{
			label = "All Items",
			run = function()
				send("grantAllItems")
			end,
			color = Ui.Palette.gold,
		},
		{
			label = "Grant Rare Box",
			run = function()
				send("grantBox", { tier = "rare" })
			end,
			color = Ui.Palette.blue,
		},
		{
			label = "Grant Mutation",
			run = function()
				send("grantMutation")
			end,
			color = Ui.Palette.purple,
		},
		{
			label = "Spawn Mut. Ball",
			run = function()
				send("spawnMutation")
			end,
			color = Ui.Palette.purple,
		},
		{
			label = "+1 Bot",
			run = function()
				send("addBot", { skill = "regular" })
			end,
			color = Ui.Palette.green,
		},
		{
			label = "-1 Bot",
			run = function()
				send("removeBot")
			end,
			color = Ui.Palette.red,
		},
		{
			label = "Stage: Rookie",
			run = function()
				send("stage", { stage = "rookie" })
			end,
			color = Ui.Palette.card,
		},
		{
			label = "Stage: Day 4",
			run = function()
				send("stage", { stage = "day4" })
			end,
			color = Ui.Palette.card,
		},
		{
			label = "Stage: Day 5",
			run = function()
				send("stage", { stage = "day5" })
			end,
			color = Ui.Palette.card,
		},
		{
			label = "Stage: Lv 15",
			run = function()
				send("stage", { stage = "level15" })
			end,
			color = Ui.Palette.card,
		},
		{
			label = "Stage: Prestige",
			run = function()
				send("stage", { stage = "prestige" })
			end,
			color = Ui.Palette.card,
		},
		{
			label = "+1 Win Streak",
			run = function()
				send("winStreak")
			end,
			color = Ui.Palette.gold,
		},
		{
			label = "Play Warmup",
			run = function()
				send("round", { mode = "3v3", arena = "yard", warmup = true })
			end,
			color = Ui.Palette.green,
		},
		{
			label = "Play 3v3 Yard",
			run = function()
				send("round", { mode = "3v3", arena = "yard" })
			end,
			color = Ui.Palette.green,
		},
		{
			label = "Play Skyway",
			run = function()
				send("round", { mode = "3v3", arena = "skyway" })
			end,
			color = Ui.Palette.green,
		},
		{
			label = "Play Scramble",
			run = function()
				send("round", { mode = "scramble", arena = "yard" })
			end,
			color = Ui.Palette.accent,
		},
		{
			label = "End Round",
			run = function()
				send("endRound")
			end,
			color = Ui.Palette.red,
		},
		{
			label = "Leave+Rejoin",
			run = function()
				send("rejoin")
			end,
			color = Ui.Palette.purple,
		},
	}
	for _, a in actions do
		local b = Ui.button({
			Text = a.label,
			TextSize = 12,
			BackgroundColor3 = a.color or Ui.Palette.card,
			TextColor3 = if a.color == Ui.Palette.gold then Color3.fromRGB(20, 20, 26) else Ui.Palette.text,
			Parent = sc,
		})
		b.Activated:Connect(function()
			a.run()
		end)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F2 then
			TesterPanel.toggle()
		end
	end)
end

return TesterPanel
