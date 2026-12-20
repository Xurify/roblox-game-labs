--!strict
-- Studio-only Tester Panel UI (toggled with F2 or the TEST [F2] HUD button).
-- Exposes time skips, grants, world events, bot spawning, progression jumps, Prime Time,
-- Director seat override, arena toggle, and leave/rejoin save verification.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Ui)

local Tester = {}

local sendFn: (action: string, payload: any?) -> () = function(_action: string, _payload: any?) end
local panel: Frame? = nil

local function row(parent: ScrollingFrame, label: string, actions: { { text: string, color: Color3, fn: () -> () } })
	local card = Ui.frame(parent, UDim2.new(1, -10, 0, 74), nil, Ui.Palette.card, 0.08)
	Ui.corner(card, 10)
	Ui.label(card, label, UDim2.new(1, -12, 0, 18), UDim2.fromOffset(8, 4), 11, Ui.Palette.gold, Enum.Font.GothamBlack)
	local btns = Ui.frame(card, UDim2.new(1, -12, 0, 44), UDim2.fromOffset(6, 24), Ui.Palette.bg, 1)
	Ui.list(btns, Enum.FillDirection.Horizontal, 6)
	local width = math.floor((340 - (#actions - 1) * 6) / math.max(#actions, 1))
	for _, a in actions do
		local b = Ui.button(btns, a.text, UDim2.fromOffset(width, 42), nil, a.color, a.fn, 11)
		if a.color == Ui.Palette.gold or a.color == Ui.Palette.mint or a.color == Ui.Palette.cyan then
			b.TextColor3 = Color3.fromRGB(20, 14, 34)
		end
	end
end

function Tester.init(send: (action: string, payload: any?) -> ())
	if not RunService:IsStudio() then
		return
	end
	sendFn = send
	local root = Ui.gui()
	local frame = Ui.frame(root, UDim2.fromOffset(376, 460), UDim2.new(1, -388, 0, 180), Ui.Palette.panel, 0.04)
	Ui.corner(frame, 14)
	Ui.stroke(frame, Color3.fromRGB(160, 110, 255), 2, 0.2)
	frame.Visible = false
	panel = frame

	Ui.label(
		frame,
		"TESTER PANEL (STUDIO)",
		UDim2.new(1, -70, 0, 28),
		UDim2.fromOffset(12, 8),
		15,
		Ui.Palette.cyan,
		Enum.Font.FredokaOne
	)
	Ui.button(frame, "X", UDim2.fromOffset(44, 36), UDim2.new(1, -52, 0, 6), Ui.Palette.card, function()
		frame.Visible = false
	end, 14)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -48)
	scroll.Position = UDim2.fromOffset(8, 42)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = frame
	Ui.list(scroll, Enum.FillDirection.Vertical, 6)

	row(scroll, "TIME SKIP (H3 / H4)", {
		{
			text = "+1 Hour",
			color = Ui.Palette.cyan,
			fn = function()
				sendFn("testSkipTime", { seconds = 3600 })
			end,
		},
		{
			text = "+1 Day",
			color = Ui.Palette.cyan,
			fn = function()
				sendFn("testSkipTime", { seconds = 86400 })
			end,
		},
		{
			text = "+7 Days",
			color = Ui.Palette.cyan,
			fn = function()
				sendFn("testSkipTime", { seconds = 86400 * 7 })
			end,
		},
	})
	row(scroll, "GRANTS", {
		{
			text = "+500c",
			color = Ui.Palette.gold,
			fn = function()
				sendFn("testGrant", { kind = "coins" })
			end,
		},
		{
			text = "+5 Dir",
			color = Ui.Palette.gold,
			fn = function()
				sendFn("testGrant", { kind = "tokens" })
			end,
		},
		{
			text = "+Crates",
			color = Ui.Palette.mint,
			fn = function()
				sendFn("testGrant", { kind = "crates" })
			end,
		},
		{
			text = "+XP",
			color = Ui.Palette.pink,
			fn = function()
				sendFn("testGrant", { kind = "xp" })
			end,
		},
		{
			text = "Mutate!",
			color = Ui.Palette.orange,
			fn = function()
				sendFn("testGrant", { kind = "mutation" })
			end,
		},
	})
	row(scroll, "MATCH & ARENAS", {
		{
			text = "Start Now",
			color = Ui.Palette.mint,
			fn = function()
				sendFn("testMatch", { cmd = "start" })
			end,
		},
		{
			text = "Direct!",
			color = Ui.Palette.danger,
			fn = function()
				sendFn("testMatch", { cmd = "direct" })
			end,
		},
		{
			text = "Marsh",
			color = Ui.Palette.cyan,
			fn = function()
				sendFn("testMatch", { cmd = "marsh" })
			end,
		},
		{
			text = "End",
			color = Ui.Palette.card,
			fn = function()
				sendFn("testMatch", { cmd = "end" })
			end,
		},
	})
	row(scroll, "DIRECTOR EVENTS", {
		{
			text = "Supply",
			color = Ui.Palette.cyan,
			fn = function()
				sendFn("testEvent", { id = "SupplyDrop" })
			end,
		},
		{
			text = "LowGrav",
			color = Ui.Palette.pink,
			fn = function()
				sendFn("testEvent", { id = "LowGravity" })
			end,
		},
		{
			text = "Giant",
			color = Ui.Palette.gold,
			fn = function()
				sendFn("testEvent", { id = "GiantSize" })
			end,
		},
		{
			text = "Meteor",
			color = Ui.Palette.orange,
			fn = function()
				sendFn("testEvent", { id = "MeteorShower" })
			end,
		},
		{
			text = "Sudden",
			color = Ui.Palette.danger,
			fn = function()
				sendFn("testEvent", { id = "SuddenDeath" })
			end,
		},
	})
	row(scroll, "PROGRESSION STAGES", {
		{
			text = "Rookie",
			color = Ui.Palette.card,
			fn = function()
				sendFn("testStage", { stage = "rookie" })
			end,
		},
		{
			text = "Day 4",
			color = Ui.Palette.mint,
			fn = function()
				sendFn("testStage", { stage = "day4" })
			end,
		},
		{
			text = "Lvl 10",
			color = Ui.Palette.gold,
			fn = function()
				sendFn("testStage", { stage = "level10" })
			end,
		},
		{
			text = "Lvl 41+",
			color = Ui.Palette.pink,
			fn = function()
				sendFn("testStage", { stage = "endgame" })
			end,
		},
	})
	row(scroll, "BOTS, PRIME & SAVE", {
		{
			text = "+2 Bots",
			color = Ui.Palette.mint,
			fn = function()
				sendFn("testBots", { delta = 2 })
			end,
		},
		{
			text = "-2 Bots",
			color = Ui.Palette.card,
			fn = function()
				sendFn("testBots", { delta = -2 })
			end,
		},
		{
			text = "Prime 2X",
			color = Ui.Palette.pink,
			fn = function()
				sendFn("testPrime", {})
			end,
		},
		{
			text = "Rejoin",
			color = Ui.Palette.gold,
			fn = function()
				sendFn("testRejoin", {})
			end,
		},
	})

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F2 then
			Tester.toggle()
		end
	end)
end

function Tester.toggle()
	if panel then
		panel.Visible = not panel.Visible
	end
end

return Tester
