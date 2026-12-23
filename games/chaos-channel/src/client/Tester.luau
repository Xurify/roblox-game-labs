--!strict
-- Studio-only tester panel: every retention hook, one press away. F2 or the small tab at the right edge.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Ui = require(script.Parent.Ui)

local Tester = {}
local drawer: Frame? = nil
local guiRef: ScreenGui? = nil
local sendFn: ((action: string, payload: any?) -> ())? = nil
local open = false

type Row = { title: string, items: { { any } } } -- { text, intent, payload }
local ROWS: { Row } = {
	{
		title = "Skip time",
		items = {
			{ "1 hour", "testSkipTime", { seconds = 3600 } },
			{ "1 day", "testSkipTime", { seconds = 86400 } },
			{ "7 days", "testSkipTime", { seconds = 604800 } },
		},
	},
	{
		title = "Give me",
		items = {
			{ "Coins", "testGrant", { kind = "coins" } },
			{ "Tokens", "testGrant", { kind = "tokens" } },
			{ "Crates", "testGrant", { kind = "crates" } },
			{ "XP", "testGrant", { kind = "xp" } },
			{ "Mutation", "testGrant", { kind = "mutation" } },
		},
	},
	{
		title = "Show",
		items = {
			{ "Start", "testMatch", { cmd = "start" } },
			{ "Direct it", "testMatch", { cmd = "direct" } },
			{ "Marsh", "testMatch", { cmd = "marsh" } },
			{ "End", "testMatch", { cmd = "end" } },
		},
	},
	{
		title = "Between shows",
		items = {
			{ "Trailer", "testLoop", { what = "trailer" } },
			{ "Rival", "testLoop", { what = "rival" } },
			{ "Been away", "testLoop", { what = "away" } },
		},
	},
	{
		title = "Disaster",
		items = {
			{ "Supply", "testEvent", { id = "SupplyDrop" } },
			{ "Low grav", "testEvent", { id = "LowGravity" } },
			{ "Giant", "testEvent", { id = "GiantSize" } },
			{ "Meteor", "testEvent", { id = "MeteorShower" } },
			{ "Sudden", "testEvent", { id = "SuddenDeath" } },
		},
	},
	{
		title = "Jump to",
		items = {
			{ "Rookie", "testStage", { stage = "rookie" } },
			{ "Day 4", "testStage", { stage = "day4" } },
			{ "Level 10", "testStage", { stage = "level10" } },
			{ "Endgame", "testStage", { stage = "endgame" } },
		},
	},
	{
		title = "Bots, prime time, save",
		items = {
			{ "2 more", "testBots", { delta = 2 } },
			{ "2 fewer", "testBots", { delta = -2 } },
			{ "Prime 2x", "testPrime", {} },
			{ "Rejoin", "testRejoin", {} },
		},
	},
}

local function ensureDrawer(): Frame?
	if drawer then
		return drawer
	end
	local gui, send = guiRef, sendFn
	if not gui or not send then
		return nil
	end
	local f: Frame = Ui.new("Frame", gui, {
		Name = "TesterDrawer",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 520, 0.5, 0),
		Size = UDim2.fromOffset(470, 604),
		BackgroundColor3 = P.Cream,
		Corner = 18,
		Stroke = { P.ChocolateDark, 4 },
		Visible = false,
	})
	drawer = f
	local fit = Instance.new("UIScale")
	fit.Parent = f
	local function layout()
		fit.Scale = math.min(Screen.scale(), (Screen.viewport().Y - 20) / 604)
	end
	Screen.onLayout(layout)
	layout()
	Ui.stripes(f, Ui.Four, { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 12) })
	Ui.label(
		f,
		"TESTER",
		28,
		P.ChocolateDark,
		{ font = Ui.Display, pos = UDim2.fromOffset(22, 12), size = UDim2.fromOffset(300, 40), align = "left" }
	)
	Ui.button(f, {
		icon = "x-small",
		color = P.Chocolate,
		size = UDim2.fromOffset(44, 44),
		pos = UDim2.new(1, -54, 0, 8),
		sound = "clunk",
		on = Tester.toggle,
	})
	for i, row in ROWS do
		local y = 80 + (i - 1) * 86
		Ui.label(
			f,
			row.title,
			18,
			P.Chocolate,
			{ font = Ui.Strong, pos = UDim2.fromOffset(22, y), size = UDim2.fromOffset(400, 22), align = "left" }
		)
		local w = (426 - (#row.items - 1) * 6) / #row.items
		for j, it in row.items do
			Ui.button(f, {
				text = it[1] :: any,
				px = 17,
				radius = 10,
				color = if i % 2 == 1 then P.Teal else P.Tomato,
				size = UDim2.fromOffset(w, 46),
				pos = UDim2.fromOffset(22 + (j - 1) * (w + 6), y + 25),
				on = function()
					send(it[2] :: any, it[3])
				end,
			})
		end
	end
	return f
end

function Tester.init(send: (action: string, payload: any?) -> ())
	if not RunService:IsStudio() then
		return
	end
	sendFn = send
	local gui = Screen.layer("Tester", 60)
	guiRef = gui
	local tab: TextButton = Ui.new("TextButton", gui, {
		Name = "TesterTab",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 10, 0.42, 0),
		Size = UDim2.fromOffset(40, 58),
		BackgroundColor3 = P.ChocolateDark,
		BackgroundTransparency = 0.45,
		Corner = 12,
	})
	Icons.make(tab, "hammer-code", 20, P.CreamDark).Size = UDim2.new(1, -8, 1, 0)
	Motion.button(tab)
	tab.Activated:Connect(function()
		Tester.toggle()
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F2 then
			Tester.toggle()
		end
	end)
end

function Tester.toggle()
	local f = ensureDrawer()
	if not f then
		return
	end
	open = not open
	if open then
		f.Visible = true
		Motion.spring(f, { Position = UDim2.new(1, -16, 0.5, 0) }, 3.6, 0.8)
	else
		Motion.spring(f, { Position = UDim2.new(1, 520, 0.5, 0) }, 3.6, 1, function()
			if not open then
				f.Visible = false
			end
		end)
	end
end

return Tester
