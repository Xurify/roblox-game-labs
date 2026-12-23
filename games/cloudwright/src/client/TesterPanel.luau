--!strict
-- Studio-only Tester Panel: the harbour master's notebook. A small quiet tab on the left edge (or F2) opens it.
-- Every retention hook (H1-H4) can be reached here in seconds: time, goods, events, bots, stages, saving.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Art)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Look = require(script.Parent.ui.Look)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local TesterRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent

local TesterPanel = {}

type Row = { title: string, items: { { any } } }
local ROWS: { Row } = {
	{
		title = "Skip time",
		items = {
			{ "1 hour", "skipTime", { seconds = 3600 } },
			{ "2 hours", "skipTime", { seconds = 7200 } },
			{ "8 hours", "skipTime", { seconds = 28800 } },
			{ "1 day", "skipTime", { seconds = 86400 } },
			{ "7 days", "skipTime", { seconds = 604800 } },
		},
	},
	{
		title = "Give",
		items = {
			{ "1,000 gleam", "grantGleam", { amount = 1000 } },
			{ "50 of each", "grantMats", { amount = 50 } },
			{ "A chart", "grantChart", {} },
			{ "Rare next", "forceMutation", {} },
		},
	},
	{
		title = "Events",
		items = {
			{ "Storm surge", "triggerSurge", {} },
			{ "Whale pod", "spawnWhale", {} },
			{ "Leviathan", "spawnLeviathan", {} },
			{ "Pirate chase", "pirate", {} },
			{ "Great breach", "greatBreach", {} },
		},
	},
	{
		title = "My ship",
		items = {
			{ "Silver shoal", "shoal", {} },
			{ "Leviathan leap", "leap", {} },
			{ "Hull leak", "spawnBreach", {} },
			{ "Sink", "sinkShip", {} },
			{ "Circle test", "circleTest", {} },
			{ "Leave, rejoin", "rejoin", {} },
		},
	},
	{
		title = "Rivals",
		items = { { "Add a bot", "spawnBot", {} }, { "Remove a bot", "removeBot", {} } },
	},
	{
		title = "Lantern and voyage page",
		items = {
			{ "Show page", "page", {} },
			{ "Leave or take", "lantern", {} },
			{ "Rival flame", "flame", {} },
			{ "Away 3 hours", "away", 10800 },
		},
	},
	{
		title = "Jump to stage",
		items = {
			{ "Fresh", "stage", { stage = "fresh" } },
			{ "Rookie", "stage", { stage = "rookie" } },
			{ "Gale", "stage", { stage = "gale" } },
			{ "Abyss", "stage", { stage = "abyss" } },
			{ "Veteran", "stage", { stage = "veteran" } },
		},
	},
}

function TesterPanel.start()
	if not RunService:IsStudio() then
		return
	end
	local gui = Screen.layer("CloudwrightTester", 60)
	local tab = Instance.new("ImageButton")
	tab.Name = "TesterToggle"
	tab.AutoButtonColor = false
	tab.BackgroundColor3 = Art.Timber
	tab.BackgroundTransparency = 0.45
	tab.BorderSizePixel = 0
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Position = UDim2.new(0, -6, 0.5, 0)
	tab.Size = UDim2.fromOffset(26, 44)
	tab.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = tab
	local icon = Icons.make(tab, "gear", 16, Art.Cream)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.6, 0.5)
	icon.TextTransparency = 0.25

	local panel: Frame? = nil
	local open = false
	local function build(): Frame
		local width, height = 640, 96 + #ROWS * 74
		local f = Look.box(gui, width, height, UDim2.new(0, 34, 0.5, 0), Vector2.new(0, 0.5))
		f.Name = "Panel"
		Screen.autoScale(f, 0.6)
		Look.panel(f, "note", width, height).ZIndex = 1
		local head = Look.title(f, "Harbour master's notebook", 30)
		Look.at(head, 28, 16, 420, 40)
		head.ZIndex = 2
		local y = 66
		for _, row in ROWS do
			local t = Look.text(f, row.title, 18, Art.InkSoft, true)
			Look.at(t, 28, y, 200, 22)
			t.ZIndex = 2
			local w = (width - 56 - (#row.items - 1) * 8) / math.max(4, #row.items)
			for i, item in row.items do
				local b = Look.button(f, {
					name = "Test" .. tostring(item[1]),
					text = tostring(item[1]),
					w = w,
					h = 40,
					size = 18,
					kind = "brass",
					pos = UDim2.fromOffset(28 + (i - 1) * (w + 8), y + 25),
					click = function()
						TesterRemote:FireServer(item[2], item[3])
					end,
				})
				b.face.ZIndex = 2
			end
			y += 74
		end
		return f
	end
	local function toggle()
		open = not open
		Sfx.play(if open then "page" else "shut")
		local f = panel or build()
		panel = f
		f.Visible = true
		if open then
			f.Position = UDim2.new(0, -700, 0.5, 0)
			Motion.spring(f, { Position = UDim2.new(0, 34, 0.5, 0) }, 4, 0.8)
		else
			Motion.tween(
				f,
				0.16,
				{ Position = UDim2.new(0, -720, 0.5, 0) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.delay(0.17, function()
				if not open then
					f.Visible = false
				end
			end)
		end
	end
	tab.Activated:Connect(toggle)
	tab.MouseEnter:Connect(function()
		tab.BackgroundTransparency = 0.1
	end)
	tab.MouseLeave:Connect(function()
		tab.BackgroundTransparency = 0.45
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.F2 then
			toggle()
		end
	end)
end

return TesterPanel
