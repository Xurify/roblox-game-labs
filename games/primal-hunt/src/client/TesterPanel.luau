--!strict
-- Studio-only Tester Panel (toggled with F2 or the TEST button).
-- Every retention hook can be verified in minutes without waiting real hours/days.

local RunService = game:GetService("RunService")
local Theme = require(script.Parent:WaitForChild("Theme", 10))

local TesterPanel = {}

export type Handle = {
	panel: Frame?,
	toggle: () -> (),
	isOpen: () -> boolean,
}

function TesterPanel.create(parent: ScreenGui, send: (any) -> ()): Handle
	if not RunService:IsStudio() then
		return {
			panel = nil,
			toggle = function() end,
			isOpen = function()
				return false
			end,
		}
	end

	local panel = Instance.new("Frame")
	panel.Name = "TesterPanel"
	panel.Size = UDim2.new(0, 290, 0.76, 0)
	panel.Position = UDim2.new(1, -12, 0.5, 0)
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.BackgroundColor3 = Theme.Bg
	panel.BackgroundTransparency = 0.06
	panel.Visible = false
	panel.ZIndex = 40
	panel.Parent = parent
	Theme.corner(panel, 12)
	Theme.stroke(panel, Theme.Amber, 2, 0.15)

	Theme.label({
		Text = "STUDIO TESTER PANEL (F2)",
		Size = UDim2.new(1, -68, 0, 38),
		Pos = UDim2.fromOffset(12, 6),
		Color = Theme.Amber,
		TextSize = 14,
	}, panel)

	local closeBtn = Theme.button({
		Text = "X",
		Size = UDim2.fromOffset(48, 38),
		Pos = UDim2.new(1, -8, 0, 6),
		Anchor = Vector2.new(1, 0),
		Bg = Theme.Card,
		Stroke = Theme.Crimson,
		TextSize = 16,
	}, panel)
	closeBtn.Activated:Connect(function()
		panel.Visible = false
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -56)
	scroll.Position = UDim2.fromOffset(8, 48)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local order = 0
	local function addHeader(text: string)
		order += 1
		local lbl = Theme.label({
			Text = text,
			Size = UDim2.new(1, -6, 0, 22),
			Color = Theme.Muted,
			TextSize = 12,
		}, scroll)
		lbl.LayoutOrder = order
	end

	local function addRow(buttons: { { text: string, payload: any, color: Color3? } })
		order += 1
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, 56)
		row.BackgroundTransparency = 1
		row.LayoutOrder = order
		row.Parent = scroll

		local count = #buttons
		local gap = 6
		for i, info in buttons do
			local w = (1 / count)
			local btn = Theme.button({
				Text = info.text,
				Size = UDim2.new(w, -gap, 1, 0),
				Pos = UDim2.fromScale((i - 1) * w, 0),
				Bg = Theme.Card,
				Stroke = info.color or Theme.Border,
				Color = info.color or Theme.Text,
				TextSize = 13,
			}, row)
			btn.Activated:Connect(function()
				send(info.payload)
			end)
		end
	end

	addHeader("CLOCK / TIME SKIP")
	addRow({
		{ text = "+1 Hour", payload = { action = "tester", cmd = "skipTime", seconds = 3600 }, color = Theme.Blue },
		{ text = "+1 Day", payload = { action = "tester", cmd = "skipTime", seconds = 86400 }, color = Theme.Blue },
		{
			text = "+7 Days",
			payload = { action = "tester", cmd = "skipTime", seconds = 7 * 86400 },
			color = Theme.Blue,
		},
	})

	addHeader("GRANT CURRENCY & ITEMS")
	addRow({
		{
			text = "+1000 Bones",
			payload = { action = "tester", cmd = "grantBones", amount = 1000 },
			color = Theme.Gold,
		},
		{ text = "+Gear/Trophy", payload = { action = "tester", cmd = "grantItems" }, color = Theme.Gold },
	})
	addRow({
		{ text = "+Volcanic Trophy", payload = { action = "tester", cmd = "grantVolcanic" }, color = Theme.Amber },
	})

	addHeader("WORLD EVENTS")
	addRow({
		{
			text = "Blood Moon",
			payload = { action = "tester", cmd = "triggerEvent", event = "BloodMoon" },
			color = Theme.Crimson,
		},
		{
			text = "Stampede",
			payload = { action = "tester", cmd = "triggerEvent", event = "Stampede" },
			color = Theme.Green,
		},
	})
	addRow({
		{
			text = "Chaos Next",
			payload = { action = "tester", cmd = "triggerEvent", event = "Chaos" },
			color = Theme.Amber,
		},
		{
			text = "Clear Evts",
			payload = { action = "tester", cmd = "triggerEvent", event = "Clear" },
			color = Theme.Muted,
		},
	})

	addHeader("BOTS")
	addRow({
		{ text = "+Bot Hunter", payload = { action = "tester", cmd = "spawnBot" }, color = Theme.Green },
		{ text = "-Bot Hunter", payload = { action = "tester", cmd = "removeBot" }, color = Theme.Crimson },
	})

	addHeader("PROGRESSION JUMPS")
	addRow({
		{
			text = "Rank 4\n(Trade)",
			payload = { action = "tester", cmd = "jumpStage", target = "rank4" },
			color = Theme.Teal,
		},
		{
			text = "Day 4\n(Gloomwing)",
			payload = { action = "tester", cmd = "jumpStage", target = "day4" },
			color = Theme.Purple,
		},
	})
	addRow({
		{
			text = "Rank 10\n(Slots)",
			payload = { action = "tester", cmd = "jumpStage", target = "rank10" },
			color = Theme.Teal,
		},
		{
			text = "Max Rank\n(Apex)",
			payload = { action = "tester", cmd = "jumpStage", target = "maxRank" },
			color = Theme.Gold,
		},
	})
	addRow({
		{
			text = "Finish Benches",
			payload = { action = "tester", cmd = "jumpStage", target = "finishBenches" },
			color = Theme.Green,
		},
	})

	addHeader("ACTIVE MATCH")
	addRow({
		{
			text = "Monster S2",
			payload = { action = "tester", cmd = "jumpStage", target = "stage2" },
			color = Theme.Amber,
		},
		{
			text = "Monster S3",
			payload = { action = "tester", cmd = "jumpStage", target = "stage3" },
			color = Theme.Crimson,
		},
		{
			text = "Evo Ready",
			payload = { action = "tester", cmd = "jumpStage", target = "evolveReady" },
			color = Theme.Gold,
		},
	})

	addHeader("PERSISTENCE")
	addRow({
		{
			text = "Sim Leave + Rejoin (Save/Reset/Load)",
			payload = { action = "tester", cmd = "rejoin" },
			color = Theme.Teal,
		},
	})

	return {
		panel = panel,
		toggle = function()
			panel.Visible = not panel.Visible
		end,
		isOpen = function()
			return panel.Visible
		end,
	}
end

return TesterPanel
