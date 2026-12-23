--!strict
-- Studio only: the kiln's back room. A quiet tab on the right edge (or F2) slides out a drawer that can
-- trigger every timer, reward and event in the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Theme = require(script.Parent.Theme)

local TesterPanel = {}

type Act = { label: string, action: string, arg: any? }
type Group = { name: string, acts: { Act } }

local function stages(): { Act }
	local out: { Act } = {}
	for i, isl in Config.Islands do
		table.insert(out, { label = isl.name, action = "stage", arg = i })
	end
	table.insert(out, { label = "Everything", action = "stage", arg = 8 })
	table.insert(out, { label = "Day 4", action = "day4" })
	table.insert(out, { label = "Awaken", action = "awaken" })
	return out
end
local GROUPS: { Group } = {
	{
		name = "Time",
		acts = {
			{ label = "+1 hour", action = "skip_hour" },
			{ label = "+2 hours", action = "skip_2h" },
			{ label = "+1 day", action = "skip_day" },
			{ label = "+7 days", action = "skip_week" },
			{ label = "Kiln ready", action = "forge_ready" },
			{ label = "Weekly reset", action = "weekly_reset" },
		},
	},
	{
		name = "Give",
		acts = {
			{ label = "Shards", action = "shards" },
			{ label = "Renown", action = "renown" },
			{ label = "Mastery", action = "xp" },
			{ label = "All gauntlets", action = "all_gauntlets" },
			{ label = "Mutation", action = "mutation" },
			{ label = "Relic", action = "relic" },
			{ label = "Mythic relic", action = "mythic" },
			{ label = "Rare news", action = "announce" },
			{ label = "Heal", action = "heal" },
			{ label = "Fill the dish", action = "catalyst" },
		},
	},
	{
		name = "One Spark",
		acts = {
			{ label = "Open the court", action = "spark_open" },
			{ label = "Tries back", action = "spark_reset" },
			{ label = "Next court", action = "spark_next" },
		},
	},
	{ name = "Jump to", acts = stages() },
	{
		name = "Events",
		acts = {
			{ label = "Leviathan", action = "weather", arg = 1 },
			{ label = "Colossus", action = "weather", arg = 2 },
			{ label = "Rime Wyrm", action = "weather", arg = 3 },
			{ label = "Matron", action = "weather", arg = 4 },
			{ label = "End weather", action = "weather_end" },
			{ label = "Echo Trial", action = "trial" },
			{ label = "Raid 1", action = "raid", arg = 1 },
			{ label = "Raid 2", action = "raid", arg = 2 },
			{ label = "Raid 3", action = "raid", arg = 3 },
			{ label = "Duel 1v1", action = "ranked", arg = 1 },
			{ label = "Duel 2v2", action = "ranked", arg = 2 },
			{ label = "Duel 3v3", action = "ranked", arg = 3 },
		},
	},
	{
		name = "Players and saving",
		acts = {
			{ label = "Add bots", action = "bots_add" },
			{ label = "Remove bots", action = "bots_remove" },
			{ label = "Co-op bonus", action = "coplay" },
			{ label = "Leave, rejoin", action = "rejoin" },
			{ label = "Wipe save", action = "wipe" },
		},
	},
}

local W = 470
local drawer: Frame? = nil
local status: TextLabel? = nil
local remoteRef: RemoteEvent? = nil
local built = false
local open = false
local last: any = nil

local function shut(): UDim2
	return UDim2.fromScale(1, 0.5)
end

local function buildContents(d: Frame, remote: RemoteEvent)
	built = true
	local back = Theme.plate(d, "panel", UDim2.new(1, 60, 1, 0), nil, nil, 0.7)
	back.Active = true
	Theme.text(d, {
		text = "Tester",
		size = 38,
		font = Theme.Display,
		box = UDim2.fromOffset(150, 44),
		pos = UDim2.fromOffset(36, 22),
	})
	status = Theme.text(d, {
		size = 18,
		color = Theme.Soft,
		box = UDim2.fromOffset(250, 44),
		pos = UDim2.fromOffset(W - 270, 24),
		align = Enum.TextXAlignment.Right,
	})
	local list = Instance.new("ScrollingFrame")
	list.Name = "Actions"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(30, 76)
	list.Size = UDim2.new(1, -42, 1, -106)
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = Theme.Gold
	list.Parent = d
	local y = 0
	local bw = (W - 42 - 16 - 16) / 3
	for _, g in GROUPS do
		Theme.text(list, {
			text = g.name,
			size = 24,
			font = Theme.Display,
			box = UDim2.fromOffset(300, 32),
			pos = UDim2.fromOffset(4, y),
		})
		y += 36
		for i, act in g.acts do
			local col, row = (i - 1) % 3, (i - 1) // 3
			Theme.button(list, {
				label = act.label,
				name = `T_{act.action}{act.arg or ""}`,
				style = "card",
				size = UDim2.fromOffset(bw, 58),
				pos = UDim2.fromOffset(col * (bw + 8), y + row * 64),
				text = 18,
			}, function()
				remote:FireServer(act.action, act.arg)
			end)
		end
		y += math.ceil(#g.acts / 3) * 64 + 12
	end
	list.CanvasSize = UDim2.fromOffset(0, y)
	if last then
		TesterPanel.setState(last)
	end
end

function TesterPanel.init(remote: RemoteEvent)
	if not RunService:IsStudio() then
		return
	end
	remoteRef = remote
	local gui = Screen.layer("Tester", 45)
	local rail = Theme.frame(gui, UDim2.fromScale(1, 1))
	rail.Name = "Rail"
	local d = Theme.frame(rail, UDim2.fromOffset(W, 700), shut(), Vector2.new(0, 0.5))
	d.Name = "Drawer"
	drawer = d
	local k = Instance.new("UIScale")
	k.Parent = d
	Screen.onLayout(function()
		local v = Screen.viewport()
		k.Scale = math.min(1, (v.Y - 16) / 700)
	end)

	local tab = Theme.press(d, "cobalt", UDim2.fromOffset(34, 60), UDim2.new(0, -20, 0.5, 60), nil, function()
		TesterPanel.toggle()
	end)
	Theme.skin(tab, "cobalt", 0.36)
	tab.Name = "TesterTab"
	tab.ImageTransparency = 0.45
	local dot =
		Theme.image(tab, "disc", UDim2.fromOffset(9, 9), UDim2.fromOffset(12, 28), Theme.Gold, Vector2.new(0.5, 0.5))
	dot.Name = "Dot"
end

function TesterPanel.toggle()
	local d = drawer
	if not d then
		return
	end
	if not built and remoteRef then
		buildContents(d, remoteRef)
	end
	open = not open
	Sfx.play(if open then "page" else "shut")
	Motion.spring(d, { Position = if open then UDim2.new(1, -W, 0.5, 0) else shut() }, if open then 4 else 6, 0.8)
end

function TesterPanel.setState(s: any)
	last = s
	if status and type(s) == "table" then
		status.Text = `Day {s.accountDay or 1}, visit {s.sessions or 1}, {if s.usingDataStore
			then "DataStore"
			else "memory save"}`
	end
end

return TesterPanel
