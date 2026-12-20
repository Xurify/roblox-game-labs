--!strict
-- Studio-only Tester Panel (F2 or on-screen TEST button). Exposes every retention hook
-- so the user can verify H1-H4, time skips, events, bots, stages and rejoin in minutes.

local RunService = game:GetService("RunService")

local Net = require(script.Parent.Net)
local UI = require(script.Parent.UI)

local C = UI.C

local TesterPanel = {}

local screen: ScreenGui
local panel: Frame
local statusLabel: TextLabel
local isOpen = false

local function updateStatus()
	if not statusLabel then
		return
	end
	local s = Net.state
	local clk = Net.clock
	if not s then
		statusLabel.Text = "Waiting for server state..."
		return
	end
	local arena = s.arena and s.arena.ctx or "hub"
	local smeltTxt = if s.smelt then string.format("%s (%s)", s.smelt.ore, UI.fmtTime(s.smelt.left or 0)) else "idle"
	statusLabel.Text = string.format(
		"Lv %d · Day %d · ⚙%d · Pity %d/%d · Arena: %s · Smelt: %s · Fever:%s Meteor:%s",
		s.level or 1,
		s.day or 1,
		s.scrap or 0,
		s.pity or 0,
		s.pityMax or 20,
		tostring(arena),
		smeltTxt,
		if clk and clk.fever then "ON" else "off",
		if clk and clk.meteor then "ON" else "off"
	)
end

function TesterPanel.isOpen(): boolean
	return isOpen
end

function TesterPanel.toggle()
	if not RunService:IsStudio() or not panel then
		return
	end
	isOpen = not isOpen
	panel.Visible = isOpen
	if isOpen then
		updateStatus()
	end
end

function TesterPanel.close()
	if panel then
		isOpen = false
		panel.Visible = false
	end
end

function TesterPanel.start()
	if not RunService:IsStudio() then
		return
	end
	screen = UI.screen("TesterPanel", 30)

	-- On-screen toggle button (thumb-sized >= 56 px, clear of HUD stats and mobile thumbstick).
	local toggleBtn = UI.button(screen, "TEST\nF2", function()
		TesterPanel.toggle()
	end, C.panel2, UDim2.fromOffset(68, 56))
	toggleBtn.Position = if UI.small() then UDim2.fromOffset(268, 64) else UDim2.fromOffset(10, 224)
	toggleBtn.TextSize = 14
	UI.stroke(toggleBtn, C.gold, 2)

	local area = screen.AbsoluteSize
	if area.Y < 100 then
		area = UI.viewport() - Vector2.new(0, 36)
	end
	local w = math.min(area.X - 24, 720)
	local h = math.min(area.Y - 24, 460)

	panel = UI.frame(screen, UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 0.5), C.bg)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Visible = false
	UI.corner(panel, 12)
	UI.stroke(panel, C.gold, 3)

	local title = UI.text(panel, "STUDIO TESTER PANEL (F2)", 20, C.gold, true)
	title.Position = UDim2.fromOffset(12, 8)
	title.Size = UDim2.new(1, -80, 0, 26)
	title.TextXAlignment = Enum.TextXAlignment.Left

	statusLabel = UI.text(panel, "", 13, C.dim, false)
	statusLabel.Position = UDim2.fromOffset(12, 34)
	statusLabel.Size = UDim2.new(1, -80, 0, 32)
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.TextYAlignment = Enum.TextYAlignment.Top

	local close = UI.button(panel, "✕", function()
		TesterPanel.close()
	end, C.bad, UDim2.fromOffset(56, 56))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 8)

	local body = Instance.new("ScrollingFrame")
	body.Position = UDim2.fromOffset(10, 72)
	body.Size = UDim2.new(1, -20, 1, -80)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ScrollBarThickness = 6
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new()
	body.Parent = panel
	UI.list(body, false, 8)

	local order = 0
	local function section(heading: string, actions: { { label: string, color: Color3?, fn: () -> () } })
		order += 1
		local lbl = UI.text(body, heading, 15, C.gold, true)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.LayoutOrder = order

		order += 1
		local grid = UI.frame(body, UDim2.new(1, -8, 0, 0), nil, C.panel)
		grid.BackgroundTransparency = 1
		grid.AutomaticSize = Enum.AutomaticSize.Y
		grid.LayoutOrder = order
		local layout = Instance.new("UIGridLayout")
		local cols = if w < 520 then 2 else 4
		local cellW = math.floor((w - 44 - (cols - 1) * 6) / cols)
		layout.CellSize = UDim2.fromOffset(cellW, 56)
		layout.CellPadding = UDim2.fromOffset(6, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
		for ix, act in actions do
			local b = UI.button(grid, act.label, act.fn, act.color or C.panel2, UDim2.fromOffset(cellW, 56))
			b.TextSize = 14
			b.LayoutOrder = ix
		end
	end

	section("TIME SKIPS (clock, smelter, merchant, day)", {
		{
			label = "+1 Hour",
			color = C.info,
			fn = function()
				Net.send("t.skip", { secs = 3600 })
			end,
		},
		{
			label = "+8 Hours (Smelt)",
			color = C.info,
			fn = function()
				Net.send("t.skip", { secs = 28800 })
			end,
		},
		{
			label = "+1 Day",
			color = C.info,
			fn = function()
				Net.send("t.skip", { secs = 86400 })
			end,
		},
		{
			label = "+7 Days",
			color = C.info,
			fn = function()
				Net.send("t.skip", { secs = 604800 })
			end,
		},
	})

	section("CURRENCY & ITEMS", {
		{
			label = "+500 Scrap",
			color = C.accent,
			fn = function()
				Net.send("t.scrap", { n = 500 })
			end,
		},
		{
			label = "+5,000 Scrap",
			color = C.accent,
			fn = function()
				Net.send("t.scrap", { n = 5000 })
			end,
		},
		{
			label = "+500 XP",
			color = C.good,
			fn = function()
				Net.send("t.xp", { n = 500 })
			end,
		},
		{
			label = "Grant Ores/Mats/Skins",
			color = C.gold,
			fn = function()
				Net.send("t.items")
			end,
		},
	})

	section("WORLD EVENTS & RETENTION HOOKS", {
		{
			label = "Forge Fever (2x)",
			color = C.fever,
			fn = function()
				Net.send("t.fever")
			end,
		},
		{
			label = "Meteor Shower",
			color = C.fever,
			fn = function()
				Net.send("t.meteor")
			end,
		},
		{
			label = "Rotate Merchant",
			color = C.panel2,
			fn = function()
				Net.send("t.merchant")
			end,
		},
		{
			label = "Next Weekly Mod",
			color = C.panel2,
			fn = function()
				Net.send("t.week")
			end,
		},
		{
			label = "Finish Smelt Now",
			color = C.good,
			fn = function()
				Net.send("t.smelt")
			end,
		},
		{
			label = "Prime Pity (19/20)",
			color = C.rare,
			fn = function()
				Net.send("t.pity")
			end,
		},
		{
			label = "Bot Royalty Tick",
			color = C.gold,
			fn = function()
				Net.send("t.royalty")
			end,
		},
	})

	section("BOTS & ARENA", {
		{
			label = "Spawn +2 Bots",
			color = C.good,
			fn = function()
				Net.send("t.bots", { n = 2 })
			end,
		},
		{
			label = "Remove All Bots",
			color = C.bad,
			fn = function()
				Net.send("t.unbots")
			end,
		},
		{
			label = "Skip Current Wave",
			color = C.accent,
			fn = function()
				Net.send("t.wave")
			end,
		},
	})

	section("JUMP TO PROGRESSION STAGE", {
		{
			label = "New Player (Lv1 D1)",
			fn = function()
				Net.send("t.stage", { id = "fresh" })
			end,
		},
		{
			label = "Lv 5 (Day 2)",
			fn = function()
				Net.send("t.stage", { id = "lv5" })
			end,
		},
		{
			label = "Day 4 Layer (Lv10)",
			color = C.rare,
			fn = function()
				Net.send("t.stage", { id = "day4" })
			end,
		},
		{
			label = "Day 6 Tempest (Lv16)",
			color = C.rare,
			fn = function()
				Net.send("t.stage", { id = "day6" })
			end,
		},
		{
			label = "Veteran (Lv30 D14)",
			fn = function()
				Net.send("t.stage", { id = "veteran" })
			end,
		},
		{
			label = "Endgame (Lv40 D28)",
			fn = function()
				Net.send("t.stage", { id = "endgame" })
			end,
		},
	})

	section("PERSISTENCE / REJOIN", {
		{
			label = "Save Profile",
			color = C.good,
			fn = function()
				Net.send("t.save")
			end,
		},
		{
			label = "Reset (Unsaved)",
			color = C.bad,
			fn = function()
				Net.send("t.reset")
			end,
		},
		{
			label = "Simulate Rejoin",
			color = C.info,
			fn = function()
				Net.send("t.load")
			end,
		},
	})

	Net.on("state", updateStatus)
	Net.on("clock", updateStatus)
end

return TesterPanel
