--!strict
-- Studio-only Tester Panel toggled with F2 or the top-bar button.
-- Exercises every H1-H4 retention hook in seconds.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent.UiKit)

local TesterUI = {}

local panel: Frame? = nil
local infoLabel: TextLabel? = nil

function TesterUI.toggle()
	if panel then
		panel.Visible = not panel.Visible
	end
end

function TesterUI.updateProfile(p: { [string]: any })
	if infoLabel == nil then
		return
	end
	local world = p.world :: { [string]: any }?
	local offsetHrs = if world and type(world.clockOffset) == "number"
		then math.floor((world.clockOffset :: number) / 360) / 10
		else 0
	infoLabel.Text =
		`Day {p.day}  •  Rank {p.rank}  •  Clock +{offsetHrs}h  •  Lab: {if p.labOpen then "OPEN" else "LOCKED"}`
end

function TesterUI.init(gui: ScreenGui, testerRemote: RemoteEvent)
	if not RunService:IsStudio() then
		return
	end

	local p = UiKit.frame({
		name = "TesterPanel",
		size = UDim2.new(0, 420, 0.78, 0),
		pos = UDim2.new(1, -430, 0, 68),
		color = UiKit.Colors.Bg,
		alpha = 0.05,
		stroke = UiKit.Colors.Purple,
		parent = gui,
	})
	local pMax = Instance.new("UISizeConstraint")
	pMax.MaxSize = Vector2.new(420, 480)
	pMax.Parent = p
	p.Visible = false
	p.ZIndex = 30
	panel = p

	UiKit.label({
		text = "STUDIO TESTER PANEL  [F2]",
		size = UDim2.new(1, -80, 0, 32),
		pos = UDim2.fromOffset(12, 8),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Purple,
		textSize = 15,
		parent = p,
	})
	UiKit.button({
		text = "X",
		size = UDim2.fromOffset(36, 30),
		pos = UDim2.new(1, -44, 0, 8),
		color = UiKit.Colors.Red,
		textSize = 14,
		parent = p,
		onClick = function()
			p.Visible = false
		end,
	})
	infoLabel = UiKit.label({
		text = "Day 1 • Rank 1 • Clock +0h",
		size = UDim2.new(1, -24, 0, 20),
		pos = UDim2.fromOffset(12, 38),
		alignX = Enum.TextXAlignment.Left,
		color = UiKit.Colors.Cyan,
		textSize = 12,
		parent = p,
	})

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -70)
	scroll.Position = UDim2.fromOffset(8, 64)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 5
	scroll.Parent = p
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll

	local order = 0
	local function addSection(heading: string, buttons: { { label: string, cmd: string, arg: any, color: Color3? } })
		order += 1
		local sec = UiKit.frame({
			size = UDim2.new(1, -6, 0, 70),
			color = UiKit.Colors.Panel,
			stroke = UiKit.Colors.Border,
			parent = scroll,
		})
		sec.LayoutOrder = order
		UiKit.label({
			text = heading,
			size = UDim2.new(1, -12, 0, 20),
			pos = UDim2.fromOffset(8, 4),
			alignX = Enum.TextXAlignment.Left,
			color = UiKit.Colors.Muted,
			textSize = 11,
			parent = sec,
		})
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -12, 0, 40)
		row.Position = UDim2.fromOffset(6, 24)
		row.BackgroundTransparency = 1
		row.Parent = sec
		local rl = Instance.new("UIListLayout")
		rl.FillDirection = Enum.FillDirection.Horizontal
		rl.Padding = UDim.new(0, 5)
		rl.Parent = row
		local w = math.floor((384 - (#buttons - 1) * 5) / #buttons)
		for _, b in buttons do
			UiKit.button({
				text = b.label,
				size = UDim2.fromOffset(w, 38),
				color = b.color or UiKit.Colors.Card,
				textColor = if b.color == UiKit.Colors.Amber or b.color == UiKit.Colors.Green
					then UiKit.Colors.DarkText
					else UiKit.Colors.Text,
				textSize = 12,
				radius = 7,
				parent = row,
				onClick = function()
					testerRemote:FireServer(b.cmd, b.arg)
				end,
			})
		end
	end

	addSection("SKIP TIME (Refinery, Merchant, Day-4 Lab, Overnight Royalties)", {
		{ label = "+1 Hour", cmd = "skip", arg = 3600 },
		{ label = "+2 Hours", cmd = "skip", arg = 7200 },
		{ label = "+1 Day", cmd = "skip", arg = 86400, color = UiKit.Colors.Amber },
		{ label = "+7 Days", cmd = "skip", arg = 7 * 86400, color = UiKit.Colors.Amber },
	})
	addSection("GRANT CURRENCY & RARE MUTATION ROLL", {
		{ label = "+1k Scrap", cmd = "grant", arg = "scrap" },
		{ label = "+250 Coins", cmd = "grant", arg = "coins" },
		{ label = "+500 XP", cmd = "grant", arg = "xp" },
		{ label = "Roll Mut!", cmd = "grant", arg = "mutation", color = UiKit.Colors.Purple },
	})
	addSection("WORLD EVENTS (Hourly Scrapstorm / Colossus Rampage)", {
		{ label = "Scrapstorm", cmd = "event", arg = "storm", color = UiKit.Colors.Amber },
		{ label = "Rampage", cmd = "event", arg = "rampage", color = UiKit.Colors.Red },
		{ label = "Clear Events", cmd = "event", arg = "clear" },
	})
	addSection("BOTS & TEST RANGE DUMMIES", {
		{ label = "+3 Hub Bots", cmd = "bots", arg = "spawn", color = UiKit.Colors.Green },
		{ label = "Clear Bots", cmd = "bots", arg = "clear" },
		{ label = "Reset Dummies", cmd = "bots", arg = "dummies" },
	})
	addSection("JUMP PROGRESSION STAGE", {
		{ label = "Rookie R1", cmd = "stage", arg = "rookie" },
		{ label = "Raid R4", cmd = "stage", arg = "mid" },
		{ label = "Day 4 Lab", cmd = "stage", arg = "lab", color = UiKit.Colors.Cyan },
		{ label = "Endgame R8", cmd = "stage", arg = "late", color = UiKit.Colors.Green },
	})
	addSection("SAVE / RESET / REJOIN SIMULATION", {
		{ label = "Sim Rejoin (+8h Away)", cmd = "rejoin", arg = "overnight", color = UiKit.Colors.Green },
		{ label = "Wipe & Fresh First-Join", cmd = "rejoin", arg = "wipe", color = UiKit.Colors.Red },
	})

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.F2 then
			TesterUI.toggle()
		end
	end)
end

return TesterUI
