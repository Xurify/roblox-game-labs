--!strict
-- Studio-only Tester Panel (F2 or on-screen TEST button). Completely inactive
-- outside RunService:IsStudio().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Net = require(Shared:WaitForChild("Net", 10))

local Theme = require(script.Parent.Theme)

local TesterUI = {}

local panel: Frame? = nil
local statusLbl: TextLabel? = nil

local function send(action: string, payload: any?)
	task.spawn(function()
		local ok, res = pcall(function()
			return Net.Tester:InvokeServer(action, payload)
		end)
		if statusLbl then
			if ok and type(res) == "table" then
				statusLbl.Text = tostring(res.message or (if res.ok then "OK" else "Failed"))
				statusLbl.TextColor3 = if res.ok then Theme.Green else Theme.Red
			else
				statusLbl.Text = "Tester error"
				statusLbl.TextColor3 = Theme.Red
			end
		end
	end)
end

function TesterUI.toggle()
	if panel then
		panel.Visible = not panel.Visible
	end
end

function TesterUI.mount(gui: ScreenGui)
	if not RunService:IsStudio() then
		return
	end

	local frame = Instance.new("Frame")
	frame.Name = "TesterPanel"
	frame.Size = UDim2.fromOffset(310, 460)
	frame.AnchorPoint = Vector2.new(1, 0.5)
	frame.Position = UDim2.new(1, -12, 0.5, 0)
	frame.BackgroundColor3 = Theme.Bg
	frame.BackgroundTransparency = 0.08
	frame.Visible = false
	frame.ZIndex = 30
	Theme.corner(frame, 14)
	Theme.stroke(frame, Theme.Cyan, 2, 0.3)
	Theme.pad(frame, 10)
	frame.Parent = gui
	panel = frame

	local title = Theme.label(frame, "STUDIO TESTER (F2)", 16, Theme.Cyan, Theme.TitleFont)
	title.Size = UDim2.new(0.8, 0, 0, 26)
	title.ZIndex = 31

	local close = Theme.button(frame, "X", Theme.Red, Theme.Text, UDim2.fromOffset(32, 26), 6)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.TextSize = 13
	close.ZIndex = 32
	close.Activated:Connect(function()
		frame.Visible = false
	end)

	local sc = Instance.new("ScrollingFrame")
	sc.Size = UDim2.new(1, 0, 1, -58)
	sc.Position = UDim2.fromOffset(0, 30)
	sc.BackgroundTransparency = 1
	sc.ScrollBarThickness = 4
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.fromOffset(0, 0)
	sc.ZIndex = 31
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.48, 0, 0, 34)
	grid.CellPadding = UDim2.new(0.03, 0, 0, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = sc
	sc.Parent = frame

	local buttons: { { text: string, color: Color3, action: string, payload: any? } } = {
		{ text = "+1 Hour", color = Theme.Card, action = "skipTime", payload = { seconds = 3600 } },
		{ text = "+1 Day", color = Theme.Card, action = "skipTime", payload = { seconds = 86400 } },
		{ text = "+7 Days", color = Theme.Card, action = "skipTime", payload = { seconds = 604800 } },
		{ text = "+1000 Coins", color = Theme.Accent, action = "grantCoins", payload = { amount = 1000 } },
		{ text = "+500 XP", color = Theme.Cyan, action = "grantXp", payload = { amount = 500 } },
		{ text = "Golden Teapot", color = Theme.Accent, action = "grantRareForm" },
		{ text = "+1 Ready Crate", color = Theme.Green, action = "readyCrate" },
		{ text = "All Classes", color = Theme.Purple, action = "grantAllClasses" },
		{ text = "Grant Aurora", color = Theme.Purple, action = "grantSkin", payload = { id = "Aurora" } },
		{ text = "Start Round", color = Theme.Green, action = "startRound" },
		{ text = "Lights Out!", color = Theme.Accent, action = "triggerLightsOut" },
		{ text = "Radar (60s)", color = Theme.Red, action = "triggerRadar" },
		{ text = "Props Win", color = Theme.Green, action = "endRound", payload = { winner = "props" } },
		{ text = "Hunter Win", color = Theme.Red, action = "endRound", payload = { winner = "hunter" } },
		{ text = "+Prop Bot", color = Theme.Card, action = "spawnBot", payload = { role = "prop" } },
		{ text = "+Hunter Bot", color = Theme.Card, action = "spawnBot", payload = { role = "hunter" } },
		{ text = "Remove Bot", color = Theme.Card, action = "removeBot" },
		{ text = "Next: Hunter", color = Theme.Red, action = "setRoleNext", payload = { role = "hunter" } },
		{ text = "Next: Prop", color = Theme.Cyan, action = "setRoleNext", payload = { role = "prop" } },
		{ text = "Stage: Rookie", color = Theme.Card, action = "jumpStage", payload = { stage = "rookie" } },
		{ text = "Stage: Lv 5+", color = Theme.Card, action = "jumpStage", payload = { stage = "level5" } },
		{ text = "Stage: Day 4", color = Theme.Cyan, action = "jumpStage", payload = { stage = "day4" } },
		{ text = "Stage: Day 28", color = Theme.Purple, action = "jumpStage", payload = { stage = "endgame" } },
		{ text = "Giant Props", color = Theme.Card, action = "toggleModifier", payload = { name = "GiantProps" } },
		{ text = "2 Hunters", color = Theme.Card, action = "toggleModifier", payload = { name = "TwoHunters" } },
		{ text = "Tiny Map", color = Theme.Card, action = "toggleModifier", payload = { name = "TinyMap" } },
		{ text = "Sim Rejoin", color = Theme.Green, action = "simulateRejoin" },
		{ text = "Wipe Profile", color = Theme.Red, action = "wipeProfile" },
	}

	for i, def in buttons do
		local darkText = def.color == Theme.Accent or def.color == Theme.Cyan or def.color == Theme.Green
		local b = Theme.button(sc, def.text, def.color, if darkText then Theme.DarkInk else Theme.Text, nil, 8)
		b.TextSize = 12
		b.LayoutOrder = i
		b.ZIndex = 32
		b.Activated:Connect(function()
			send(def.action, def.payload)
		end)
	end

	local st = Theme.label(frame, "Ready (Studio only)", 11, Theme.Muted, Theme.BodyFont, Enum.TextXAlignment.Center)
	st.Size = UDim2.new(1, 0, 0, 22)
	st.AnchorPoint = Vector2.new(0, 1)
	st.Position = UDim2.fromScale(0, 1)
	st.ZIndex = 31
	statusLbl = st
end

return TesterUI
