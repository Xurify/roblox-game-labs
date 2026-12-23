--!strict
-- Studio-only test sheet (F2 or the small TEST tab on the left edge): every retention hook in minutes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local TesterRemote = Remotes:WaitForChild("Tester", 10) :: RemoteEvent
local Client = script.Parent
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Kit = Client:WaitForChild("Kit", 10)
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any

local TesterPanel = {}

type Act = { text: string, cmd: string, data: any? }

local ROWS: { { head: string, color: Color3, acts: { Act } } } = {
	{
		head = "TIME",
		color = Theme.teal,
		acts = {
			{ text = "+1 hour", cmd = "skip", data = { seconds = 3600 } },
			{ text = "+1 day", cmd = "skip", data = { seconds = 86400 } },
			{ text = "+7 days", cmd = "skip", data = { seconds = 7 * 86400 } },
			{ text = "Rejoin", cmd = "rejoin" },
		},
	},
	{
		head = "GIVE",
		color = Theme.gold,
		acts = {
			{ text = "500 Sparks", cmd = "grantSparks", data = { amount = 500 } },
			{ text = "500 XP", cmd = "grantXp", data = { amount = 500 } },
			{ text = "All items", cmd = "grantAllItems" },
			{ text = "Rare box", cmd = "grantBox", data = { tier = "rare" } },
			{ text = "Rare ball", cmd = "grantMutation" },
			{ text = "Win streak", cmd = "winStreak" },
		},
	},
	{
		head = "CALL THEM OUT",
		color = Theme.coral,
		acts = {
			{ text = "Got you x4", cmd = "loop", data = { got = 4 } },
			{ text = "You won 5-0", cmd = "loop", data = { gave = 5, won = true } },
			{ text = "Feud 2-2 loss", cmd = "loop", data = { got = 3, me = 2, them = 2 } },
			{ text = "Settle it", cmd = "loop", data = { gave = 3, won = true, me = 2, them = 1 } },
			{ text = "Feud 1-1 win", cmd = "loop", data = { gave = 2, won = true, me = 1, them = 1 } },
			{ text = "Rally of 5", cmd = "rally", data = { n = 4 } },
		},
	},
	{
		head = "EVENTS",
		color = Theme.violet,
		acts = {
			{ text = "Frenzy", cmd = "event", data = { kind = "frenzy" } },
			{ text = "Surge", cmd = "event", data = { kind = "surge" } },
			{ text = "Clear", cmd = "event", data = { kind = "none" } },
			{ text = "Glow ball", cmd = "spawnMutation" },
			{ text = "Add bot", cmd = "addBot", data = { skill = "regular" } },
			{ text = "Drop bot", cmd = "removeBot" },
		},
	},
	{
		head = "JUMP TO",
		color = Theme.coral,
		acts = {
			{ text = "Rookie", cmd = "stage", data = { stage = "rookie" } },
			{ text = "Day 4", cmd = "stage", data = { stage = "day4" } },
			{ text = "Day 5", cmd = "stage", data = { stage = "day5" } },
			{ text = "Level 15", cmd = "stage", data = { stage = "level15" } },
			{ text = "Prestige", cmd = "stage", data = { stage = "prestige" } },
		},
	},
	{
		head = "MATCH",
		color = Theme.teal,
		acts = {
			{ text = "Warm-up", cmd = "round", data = { mode = "3v3", arena = "yard", warmup = true } },
			{ text = "Neon Yard", cmd = "round", data = { mode = "3v3", arena = "yard" } },
			{ text = "Skyway", cmd = "round", data = { mode = "3v3", arena = "skyway" } },
			{ text = "Scramble", cmd = "round", data = { mode = "scramble", arena = "yard" } },
			{ text = "End round", cmd = "endRound" },
		},
	},
}

local guiLayer: ScreenGui? = nil
local sheet: ImageLabel? = nil
local open = false
local HIDE = UDim2.new(0, -460, 0.5, 0)

local function buildSheet(gui: ScreenGui): ImageLabel
	local s = Theme.panel(gui, Theme.poster(Theme.paper, 5), UDim2.fromOffset(430, 800), HIDE)
	s.AnchorPoint = Vector2.new(0, 0.5)
	s.Visible = false
	Screen.autoScale(s, 0.55)
	Theme.text(s, "marker", "tester's crib sheet", 28, Theme.ink, {
		Position = UDim2.fromOffset(24, 18),
		Size = UDim2.fromOffset(300, 34),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Theme.button(s, {
		name = "Close",
		icon = "x-small",
		color = Theme.ink,
		size = UDim2.fromOffset(48, 42),
		position = UDim2.fromOffset(358, 16),
		textSize = 18,
	}, TesterPanel.toggle)
	local y = 62
	for _, row in ROWS do
		Theme.text(s, "big", row.head, 18, Theme.inkSoft, {
			Position = UDim2.fromOffset(26, y),
			Size = UDim2.fromOffset(200, 24),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		y += 25
		for i, a in row.acts do
			local col = (i - 1) % 3
			Theme.button(s, {
				name = a.text,
				text = a.text,
				color = row.color,
				textColor = if row.color == Theme.gold then Theme.ink else Theme.paper,
				size = UDim2.fromOffset(124, 38),
				position = UDim2.fromOffset(24 + col * 128, y + (i - 1) // 3 * 42),
				textSize = 16,
			}, function()
				TesterRemote:FireServer(a.cmd, a.data or {})
			end)
		end
		y += math.ceil(#row.acts / 3) * 42 + 8
	end
	return s
end

function TesterPanel.toggle()
	local gui = guiLayer
	if not gui then
		return
	end
	local s: ImageLabel
	if sheet then
		s = sheet
	else
		s = buildSheet(gui)
		sheet = s
	end
	open = not open
	s.Visible = true
	Motion.spring(s, { Position = if open then UDim2.new(0, 8, 0.5, 0) else HIDE }, 5, 0.75, function()
		s.Visible = open
	end)
end

function TesterPanel.init(_: PlayerGui)
	if not RunService:IsStudio() then
		return
	end
	local gui = Screen.layer("Tester", 60)
	guiLayer = gui
	local tab = Theme.make("TextButton", {
		Name = "TestTab",
		Text = "TEST",
		FontFace = Theme.bold,
		TextSize = 13,
		TextColor3 = Theme.paper,
		TextTransparency = 0.35,
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 10, 0.62, 0),
		Rotation = -90,
		Size = UDim2.fromOffset(56, 20),
		Selectable = false,
		Parent = gui,
	})
	tab.Activated:Connect(TesterPanel.toggle)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F2 then
			TesterPanel.toggle()
		end
	end)
end

return TesterPanel
