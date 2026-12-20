--!strict
-- Studio-only Tester Panel (toggled with F2 or the Tester HUD button).
-- Covers every H1-H4 retention hook: time skip, grants, events, bots, stages, rejoin/wipe.
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Theme)

local TesterPanel = {}

local testerRemote: RemoteEvent? = nil
local panelFrame: Frame? = nil
local statusLabel: TextLabel? = nil
local isOpen = false

local function fire(action: string, arg: any?)
	if testerRemote then
		testerRemote:FireServer(action, arg)
	end
end

local function addGroup(
	parent: Instance,
	title: string,
	items: { { label: string, action: string, arg: any?, color: Color3? } }
)
	Theme.label({
		text = title,
		size = UDim2.new(1, 0, 0, 20),
		color = Theme.Gold,
		font = Enum.Font.GothamBlack,
		textSize = 13,
		parent = parent,
	})

	local grid = Instance.new("Frame")
	grid.Size = UDim2.fromScale(1, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.BackgroundTransparency = 1
	grid.Parent = parent

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(118, 42)
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.Parent = grid

	for _, item in items do
		Theme.button({
			text = item.label,
			size = UDim2.fromOffset(118, 42),
			bg = item.color or Theme.CardAlt,
			textSize = 11,
			parent = grid,
			onClick = function()
				fire(item.action, item.arg)
			end,
		})
	end
end

function TesterPanel.init(parentGui: ScreenGui, remote: RemoteEvent)
	if not RunService:IsStudio() then
		return
	end
	testerRemote = remote

	local f = Theme.frame({
		name = "TesterPanel",
		size = UDim2.new(0, 392, 0.82, 0),
		pos = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		bg = Color3.fromRGB(22, 18, 34),
		alpha = 0.04,
		radius = 12,
		stroke = Theme.Purple,
		parent = parentGui,
	})
	f.Visible = false
	f.ZIndex = 20
	panelFrame = f

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(400, 620)
	limit.MinSize = Vector2.new(300, 280)
	limit.Parent = f

	Theme.label({
		text = "Studio Tester Panel [F2]",
		size = UDim2.new(1, -80, 0, 26),
		pos = UDim2.fromOffset(12, 8),
		color = Theme.Purple,
		font = Enum.Font.GothamBlack,
		textSize = 16,
		parent = f,
	})

	Theme.button({
		text = "Close",
		size = UDim2.fromOffset(64, 34),
		pos = UDim2.new(1, -8, 0, 6),
		anchor = Vector2.new(1, 0),
		bg = Color3.fromRGB(110, 42, 48),
		textSize = 12,
		parent = f,
		onClick = function()
			TesterPanel.setOpen(false)
		end,
	})

	statusLabel = Theme.label({
		text = "Day 1 · Session 1 · Store: memory",
		size = UDim2.new(1, -24, 0, 28),
		pos = UDim2.fromOffset(12, 36),
		color = Theme.SubText,
		font = Enum.Font.GothamMedium,
		textSize = 11,
		wrap = true,
		parent = f,
	})

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -76)
	scroll.Position = UDim2.fromOffset(8, 68)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 6
	scroll.Parent = f

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll

	addGroup(scroll, "Time Skip (Merchant / Forge / Weather / Weekly)", {
		{ label = "+1 Hour", action = "skip_hour" },
		{ label = "+2h Merchant", action = "skip_2h" },
		{ label = "+1 Day", action = "skip_day" },
		{ label = "+7 Days", action = "skip_week" },
		{ label = "Finish Forge", action = "forge_ready", color = Color3.fromRGB(96, 60, 28) },
		{ label = "Reset Weekly", action = "weekly_reset" },
	})

	addGroup(scroll, "Grants & Rare Rolls", {
		{ label = "+1000 Shards", action = "shards", color = Color3.fromRGB(94, 78, 28) },
		{ label = "+300 Renown", action = "renown", color = Color3.fromRGB(36, 86, 56) },
		{ label = "+500 Mastery XP", action = "xp" },
		{ label = "All 6 Gauntlets", action = "all_gauntlets" },
		{ label = "Roll Mutation", action = "mutation", color = Color3.fromRGB(78, 38, 108) },
		{ label = "Grant Relic", action = "relic" },
		{ label = "Grant Mythic", action = "mythic", color = Color3.fromRGB(108, 78, 22) },
		{ label = "Test Announce", action = "announce" },
		{ label = "Heal Full", action = "heal", color = Color3.fromRGB(32, 92, 62) },
	})

	addGroup(scroll, "Progression Stage & Day 4–6 Awakening", {
		{ label = "Isle 1 Ember", action = "stage", arg = 1 },
		{ label = "Isle 2 Frostfen", action = "stage", arg = 2 },
		{ label = "Isle 3 Storm", action = "stage", arg = 3 },
		{ label = "Isle 4 Miasma", action = "stage", arg = 4 },
		{ label = "Isle 5 Gale", action = "stage", arg = 5 },
		{ label = "Isle 6 Stone", action = "stage", arg = 6 },
		{ label = "Isle 7 Sanctum", action = "stage", arg = 7 },
		{ label = "Rift Isle 1", action = "stage", arg = 8 },
		{ label = "Set Day 4 Trial", action = "day4", color = Color3.fromRGB(108, 86, 26) },
		{ label = "Unlock 3rd Slot", action = "awaken", color = Color3.fromRGB(122, 96, 28) },
	})

	addGroup(scroll, "World Events & Modes", {
		{ label = "Boss: Storm", action = "weather", arg = 1, color = Color3.fromRGB(46, 58, 118) },
		{ label = "Boss: Cinder", action = "weather", arg = 2, color = Color3.fromRGB(118, 52, 32) },
		{ label = "Boss: Rime", action = "weather", arg = 3, color = Color3.fromRGB(42, 92, 118) },
		{ label = "Boss: Blight", action = "weather", arg = 4, color = Color3.fromRGB(54, 96, 36) },
		{ label = "End Weather", action = "weather_end" },
		{ label = "Raid: Glacier", action = "raid", arg = 1 },
		{ label = "Raid: Hydra", action = "raid", arg = 2 },
		{ label = "Raid: Basalt", action = "raid", arg = 3 },
		{ label = "Run Trial", action = "trial", color = Color3.fromRGB(108, 86, 26) },
		{ label = "Ranked 1v1", action = "ranked", arg = 1 },
		{ label = "Ranked 2v2", action = "ranked", arg = 2 },
		{ label = "Ranked 3v3", action = "ranked", arg = 3 },
	})

	addGroup(scroll, "Bots, Co-Play & Persistence", {
		{ label = "+2 FFA Bots", action = "bots_add" },
		{ label = "Clear Bots", action = "bots_remove" },
		{ label = "Toggle Co-Play", action = "coplay", color = Color3.fromRGB(36, 86, 86) },
		{ label = "Save & Rejoin", action = "rejoin", color = Color3.fromRGB(42, 74, 118) },
		{ label = "Wipe Profile", action = "wipe", color = Color3.fromRGB(118, 38, 44) },
	})
end

function TesterPanel.setOpen(open: boolean)
	if not panelFrame then
		return
	end
	isOpen = open
	panelFrame.Visible = open
end

function TesterPanel.toggle()
	TesterPanel.setOpen(not isOpen)
end

function TesterPanel.setState(state: { [string]: any })
	local lbl = statusLabel
	if not lbl then
		return
	end
	local day = tonumber(state.accountDay) or 1
	local sess = tonumber(state.sessions) or 1
	local bots = tonumber(state.botCount) or 0
	local store = if state.usingDataStore then "DataStore" else "memory"
	local coplay = if state.coplay then "ON" else "off"
	lbl.Text = `Day {day} · Session {sess} · Bots: {bots} · Co-Play: {coplay} · Store: {store}`
end

return TesterPanel
