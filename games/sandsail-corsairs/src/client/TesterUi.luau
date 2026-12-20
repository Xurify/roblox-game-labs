--!strict
-- Studio-only Tester Panel UI (toggled with F2 or the TESTER button).
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Theme)

local TesterUi = {}

local panel: Frame? = nil

function TesterUi.create(parent: ScreenGui, testerRemote: RemoteEvent): () -> ()
	if not RunService:IsStudio() then
		return function() end
	end
	local frame =
		Theme.frame(parent, "TesterPanel", UDim2.fromOffset(320, 440), UDim2.new(1, -334, 0, 72), Theme.Bg, 0.04)
	frame.Visible = false
	Theme.corner(frame, 12)
	Theme.stroke(frame, Theme.Warn, 2)
	panel = frame

	Theme.label(
		frame,
		"STUDIO TESTER PANEL (F2)",
		UDim2.new(1, -50, 0, 32),
		UDim2.fromOffset(12, 8),
		15,
		Theme.Warn,
		Enum.Font.FredokaOne
	)
	local closeBtn =
		Theme.button(frame, "X", UDim2.fromOffset(32, 28), UDim2.new(1, -40, 0, 8), Theme.Bad, Theme.Text, 14)
	closeBtn.Activated:Connect(function()
		frame.Visible = false
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -50)
	scroll.Position = UDim2.fromOffset(8, 44)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 6
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.Parent = frame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local order = 0
	local function header(text: string)
		order += 1
		local h = Theme.label(scroll, text, UDim2.new(1, -8, 0, 20), UDim2.fromOffset(0, 0), 12, Theme.Muted)
		h.LayoutOrder = order
	end

	local function row(items: { { label: string, action: string, payload: any?, color: Color3? } })
		order += 1
		local r = Instance.new("Frame")
		r.Size = UDim2.new(1, -8, 0, 34)
		r.BackgroundTransparency = 1
		r.LayoutOrder = order
		r.Parent = scroll
		local n = #items
		for i, item in items do
			local b = Theme.button(
				r,
				item.label,
				UDim2.new(1 / n, -4, 1, 0),
				UDim2.new((i - 1) / n, 2, 0, 0),
				item.color or Theme.Card,
				Theme.Text,
				12
			)
			b.Activated:Connect(function()
				testerRemote:FireServer(item.action, item.payload)
			end)
		end
	end

	header("TIME SKIP (overnight refinery, merchant, hourly convoy)")
	row({
		{ label = "+1 Hour", action = "skipTime", payload = 3600 },
		{ label = "+1 Day", action = "skipTime", payload = 86400 },
		{ label = "+7 Days", action = "skipTime", payload = 7 * 86400 },
	})

	header("GRANTS & RARE ROLLS")
	row({
		{ label = "+1k Scrap", action = "grantScrap", color = Theme.Brass },
		{ label = "+20 Cores", action = "grantCores", color = Theme.Info },
		{ label = "+10 Glass", action = "grantGlass", color = Theme.Info },
	})
	row({
		{ label = "+1 Charm", action = "grantCharm" },
		{ label = "Roll Mutation", action = "rollMutation", color = Theme.Warn },
		{ label = "Max T15", action = "maxShip", color = Theme.Good },
	})

	header("WORLD EVENTS")
	row({
		{ label = "Caravan", action = "eventCaravan", color = Theme.Warn },
		{ label = "Glass Rain", action = "eventGlassRain", color = Theme.Info },
		{ label = "Sandstorm", action = "eventSandstorm", color = Theme.Bad },
	})
	row({
		{ label = "Open Beacon", action = "openBeacon", color = Theme.Good },
		{ label = "Vault Dungeon", action = "enterVault", color = Theme.Info },
	})

	header("BOTS & RAIDERS")
	row({
		{ label = "+1 Bot Crew", action = "addBot" },
		{ label = "-1 Bot Crew", action = "removeBot" },
		{ label = "Seed Market", action = "seedMarket" },
	})
	row({
		{ label = "Spawn Raider", action = "spawnRaider", color = Theme.Bad },
		{ label = "Clear Raiders", action = "clearRaiders", color = Theme.Good },
	})

	header("PROGRESSION STAGES & VOYAGE")
	row({
		{ label = "Rookie (D1)", action = "stageRookie" },
		{ label = "Mid (D3/R4)", action = "stageMid" },
		{ label = "End (D6/R7)", action = "stageEndgame" },
	})
	row({
		{ label = "Sail Shallows", action = "launchSector", payload = "shallows", color = Theme.Good },
		{ label = "Sail Deep", action = "launchSector", payload = "deep", color = Theme.Warn },
	})
	row({
		{ label = "Extract Now", action = "forceExtract", color = Theme.Good },
		{ label = "Force Wreck", action = "forceWreck", color = Theme.Bad },
		{ label = "Heal 100%", action = "healHull" },
	})

	header("RETENTION & PERSISTENCE")
	row({
		{ label = "Complete Bounty", action = "completeBounty", color = Theme.Brass },
		{ label = "Save & Rejoin", action = "rejoin", color = Theme.Info },
	})

	return function()
		if panel then
			panel.Visible = not panel.Visible
		end
	end
end

return TesterUi
