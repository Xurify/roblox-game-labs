--!strict
-- Tester panel: Studio only. A quiet tab on the right edge; F2 opens the whole list.
local Theme = require(script.Parent.Theme)
local C = Theme.C

local TesterUi = {}

type Item = { string | { string } | any }
local GROUPS: { { title: string, items: { { any } } } } = {
	{
		title = "Time",
		items = { { "+1 hour", "skipTime", 3600 }, { "+1 day", "skipTime", 86400 }, { "+7 days", "skipTime", 604800 } },
	},
	{
		title = "Grants",
		items = {
			{ "+1k scrap", "grantScrap" },
			{ "+20 cores", "grantCores" },
			{ "+10 glass", "grantGlass" },
			{ "+1 charm", "grantCharm" },
			{ "Roll mutation", "rollMutation" },
			{ "Max walker", "maxShip" },
		},
	},
	{
		title = "World events",
		items = {
			{ "Caravan", "eventCaravan" },
			{ "Glass rain", "eventGlassRain" },
			{ "Sandstorm", "eventSandstorm" },
			{ "Open beacon", "openBeacon" },
			{ "Enter vault", "enterVault" },
		},
	},
	{
		title = "Bots and raiders",
		items = {
			{ "+1 bot", "addBot" },
			{ "-1 bot", "removeBot" },
			{ "Seed market", "seedMarket" },
			{ "Spawn raider", "spawnRaider" },
			{ "Clear raiders", "clearRaiders" },
		},
	},
	{
		title = "Stages and voyage",
		items = {
			{ "Rookie, day 1", "stageRookie" },
			{ "Mid, day 3", "stageMid" },
			{ "End, day 6", "stageEndgame" },
			{ "Sail Shallows", "launchSector", "shallows" },
			{ "Sail Deep", "launchSector", "deep" },
			{ "Extract now", "forceExtract" },
			{ "Force wreck", "forceWreck" },
			{ "Heal hull", "healHull" },
		},
	},
	{
		title = "Retention",
		items = {
			{ "Finish bounty", "completeBounty" },
			{ "Save and rejoin", "rejoin" },
			{ "2 days away", "timeAway" },
			{ "Sunk by captain", "sunkBy" },
			{ "Signal tower", "signalTower" },
			{ "Last 12 seconds", "lastSeconds" },
		},
	},
}

function TesterUi.create(parent: Frame, remote: RemoteEvent): () -> ()
	local tab = Instance.new("TextButton")
	tab.Name = "TestTab"
	tab.AnchorPoint = Vector2.new(1, 0.5)
	tab.Position = UDim2.fromScale(1, 0.6)
	tab.Size = UDim2.fromOffset(20, 58)
	tab.BackgroundColor3 = C.ink
	tab.BackgroundTransparency = 0.72
	tab.BorderSizePixel = 0
	tab.Text = ""
	tab.Parent = parent
	Theme.text(tab, "TEST", 13, C.cream, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(58, 20),
		Rotation = -90,
		TextTransparency = 0.35,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local list: ScrollingFrame? = nil
	local function buildPanel(): ScrollingFrame
		local panel = Instance.new("ScrollingFrame")
		panel.Name = "TesterPanel"
		panel.AnchorPoint = Vector2.new(1, 0.5)
		panel.Position = UDim2.new(1, -24, 0.5, 0)
		panel.Size = UDim2.new(0, 330, 0.86, 0)
		panel.BackgroundColor3 = C.ink
		panel.BackgroundTransparency = 0.06
		panel.BorderSizePixel = 0
		panel.ScrollBarThickness = 5
		panel.ScrollBarImageColor3 = C.dune
		panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
		panel.CanvasSize = UDim2.new()
		panel.Visible = false
		panel.ZIndex = 90
		panel.Parent = parent
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingTop = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 12)
		pad.PaddingBottom = UDim.new(0, 12)
		pad.Parent = panel
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 6)
		lay.Parent = panel
		for _, g in GROUPS do
			Theme.text(panel, g.title, 17, C.saffron, { Size = UDim2.new(1, 0, 0, 24), ZIndex = 91 })
			local grid = Theme.frame(panel, {
				Size = UDim2.new(1, 0, 0, math.ceil(#g.items / 2) * 42),
				ZIndex = 91,
			})
			for i, item in g.items do
				local b = Instance.new("TextButton")
				b.Name = item[2]
				b.Position = UDim2.new(((i - 1) % 2) * 0.5, 0, 0, math.floor((i - 1) / 2) * 42)
				b.Size = UDim2.new(0.5, -6, 0, 36)
				b.BackgroundColor3 = C.plumDeep
				b.BorderSizePixel = 0
				b.FontFace = Theme.Body
				b.TextSize = 17
				b.TextColor3 = C.cream
				b.Text = item[1]
				b.ZIndex = 92
				b.Parent = grid
				b.Activated:Connect(function()
					remote:FireServer(item[2], item[3])
					b.BackgroundColor3 = C.skyDeep
					task.delay(0.2, function()
						b.BackgroundColor3 = C.plumDeep
					end)
				end)
			end
		end
		return panel
	end
	local function toggle()
		local panel = list or buildPanel()
		list = panel
		panel.Visible = not panel.Visible
	end
	tab.Activated:Connect(toggle)
	return toggle
end

return TesterUi
