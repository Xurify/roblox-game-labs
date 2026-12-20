--!strict
-- Studio-only Tester Panel (RunService:IsStudio()).
-- Toggled with F2 or an on-screen Tester button. Lets the user verify every
-- retention hook (H1-H4), time skips, grants, events, bots, stages, leave/rejoin,
-- and the 30-degree bank circle walkable-deck test in minutes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local TesterRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent

local TesterPanel = {}

local function fire(action: string, payload: any?)
	TesterRemote:FireServer(action, payload)
end

function TesterPanel.start()
	if not RunService:IsStudio() then
		return
	end
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui", 10)
	if not playerGui then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "CloudwrightTester"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = playerGui

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Name = "TesterToggle"
	toggleBtn.Size = UDim2.fromOffset(98, 40)
	toggleBtn.Position = UDim2.fromOffset(10, 10)
	toggleBtn.BackgroundColor3 = Color3.fromRGB(48, 62, 92)
	toggleBtn.TextColor3 = Color3.fromRGB(255, 232, 130)
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.TextSize = 13
	toggleBtn.Text = "Tester [F2]"
	toggleBtn.Parent = gui

	local toggleCorner = Instance.new("UICorner")
	toggleCorner.CornerRadius = UDim.new(0, 8)
	toggleCorner.Parent = toggleBtn

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size = UDim2.fromOffset(316, 430)
	panel.Position = UDim2.fromOffset(10, 56)
	panel.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	panel.BackgroundTransparency = 0.08
	panel.Visible = false
	panel.Parent = gui

	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 12)
	panelCorner.Parent = panel

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -12, 1, -12)
	scroll.Position = UDim2.fromOffset(6, 6)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local order = 1
	local function addHeader(text: string)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -6, 0, 20)
		lbl.LayoutOrder = order
		order += 1
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = Color3.fromRGB(165, 225, 255)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = scroll
	end

	local function addRow(buttons: { { label: string, color: Color3?, fn: () -> () } })
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, 36)
		row.LayoutOrder = order
		order += 1
		row.BackgroundTransparency = 1
		row.Parent = scroll

		local count = #buttons
		local widthScale = 1 / count
		for idx, def in buttons do
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(widthScale, -4, 1, 0)
			btn.Position = UDim2.new((idx - 1) * widthScale, 2, 0, 0)
			btn.BackgroundColor3 = def.color or Color3.fromRGB(48, 66, 98)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Font = Enum.Font.GothamBold
			btn.TextSize = 12
			btn.TextWrapped = true
			btn.Text = def.label
			btn.Parent = row
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = btn
			btn.Activated:Connect(function()
				def.fn()
			end)
		end
	end

	addHeader("Time Skip (Timers / Merchant / Weekly)")
	addRow({
		{
			label = "+1h",
			fn = function()
				fire("skipTime", { seconds = 3600 })
			end,
		},
		{
			label = "+2h Merch",
			fn = function()
				fire("skipTime", { seconds = 7200 })
			end,
		},
		{
			label = "+8h Forge",
			fn = function()
				fire("skipTime", { seconds = 28800 })
			end,
		},
	})
	addRow({
		{
			label = "+1 Day",
			fn = function()
				fire("skipTime", { seconds = 86400 })
			end,
		},
		{
			label = "+7 Days",
			fn = function()
				fire("skipTime", { seconds = 604800 })
			end,
		},
	})

	addHeader("Grants & Rare Mutations")
	addRow({
		{
			label = "+1k Gleam",
			color = Color3.fromRGB(186, 138, 38),
			fn = function()
				fire("grantGleam", { amount = 1000 })
			end,
		},
		{
			label = "+50 Mats",
			color = Color3.fromRGB(54, 148, 108),
			fn = function()
				fire("grantMats", { amount = 50 })
			end,
		},
		{
			label = "+1 Chart",
			color = Color3.fromRGB(64, 128, 198),
			fn = function()
				fire("grantChart", {})
			end,
		},
	})
	addRow({
		{
			label = "Force Next Mutation",
			color = Color3.fromRGB(168, 72, 186),
			fn = function()
				fire("forceMutation", {})
			end,
		},
		{
			label = "30° Bank Circle",
			color = Color3.fromRGB(56, 146, 178),
			fn = function()
				fire("circleTest", {})
			end,
		},
	})

	addHeader("World Events & Damage")
	addRow({
		{
			label = "Storm Surge",
			color = Color3.fromRGB(58, 118, 218),
			fn = function()
				fire("triggerSurge", {})
			end,
		},
		{
			label = "Whale Pod",
			color = Color3.fromRGB(56, 148, 188),
			fn = function()
				fire("spawnWhale", {})
			end,
		},
		{
			label = "Leviathan",
			color = Color3.fromRGB(178, 68, 92),
			fn = function()
				fire("spawnLeviathan", {})
			end,
		},
	})
	addRow({
		{
			label = "Open Breach",
			color = Color3.fromRGB(196, 98, 52),
			fn = function()
				fire("spawnBreach", {})
			end,
		},
		{
			label = "Sink Ship Test",
			color = Color3.fromRGB(186, 56, 56),
			fn = function()
				fire("sinkShip", {})
			end,
		},
	})

	addHeader("Bots")
	addRow({
		{
			label = "+1 Rival Bot",
			color = Color3.fromRGB(56, 148, 102),
			fn = function()
				fire("spawnBot", {})
			end,
		},
		{
			label = "-1 Rival Bot",
			color = Color3.fromRGB(148, 78, 72),
			fn = function()
				fire("removeBot", {})
			end,
		},
	})

	addHeader("Progression Stages")
	addRow({
		{
			label = "fresh",
			fn = function()
				fire("stage", { stage = "fresh" })
			end,
		},
		{
			label = "rookie",
			fn = function()
				fire("stage", { stage = "rookie" })
			end,
		},
		{
			label = "gale",
			fn = function()
				fire("stage", { stage = "gale" })
			end,
		},
	})
	addRow({
		{
			label = "abyss",
			fn = function()
				fire("stage", { stage = "abyss" })
			end,
		},
		{
			label = "veteran",
			fn = function()
				fire("stage", { stage = "veteran" })
			end,
		},
	})

	addHeader("Persistence")
	addRow({
		{
			label = "Simulate Leave & Rejoin (Save -> Load)",
			color = Color3.fromRGB(78, 112, 198),
			fn = function()
				fire("rejoin", {})
			end,
		},
	})

	local function toggle()
		panel.Visible = not panel.Visible
	end
	toggleBtn.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.F2 then
			toggle()
		end
	end)
end

return TesterPanel
