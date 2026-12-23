--!strict
-- Studio only: a small tab on the left edge (or F2) that slides out the tester's drawer.
local RunService = game:GetService("RunService")

local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Net = require(script.Parent.Net)
local UI = require(script.Parent.UI)
local P = UI.P

local Tester = {}
local open = false
local built = false
local layer: ScreenGui? = nil
local drawer: Frame? = nil
local status: TextLabel? = nil

type Act = { t: string, a: string, p: any? }
local SECTIONS: { { name: string, acts: { Act } } } = {
	{
		name = "Skip time",
		acts = {
			{ t = "+1 h", a = "t.skip", p = { secs = 3600 } },
			{ t = "+8 h", a = "t.skip", p = { secs = 28800 } },
			{ t = "+1 day", a = "t.skip", p = { secs = 86400 } },
			{ t = "+7 days", a = "t.skip", p = { secs = 604800 } },
		},
	},
	{
		name = "Big Bell",
		acts = {
			{ t = "Good swing", a = "t.bell", p = { q = 1 } },
			{ t = "Late swing", a = "t.bell", p = { q = 0.3 } },
			{ t = "Away 8 h", a = "t.away" },
		},
	},
	{
		name = "Grant",
		acts = {
			{ t = "500 scrap", a = "t.scrap", p = { n = 500 } },
			{ t = "5000 scrap", a = "t.scrap", p = { n = 5000 } },
			{ t = "500 xp", a = "t.xp", p = { n = 500 } },
			{ t = "Ores", a = "t.items" },
		},
	},
	{
		name = "Events",
		acts = {
			{ t = "Fever", a = "t.fever" },
			{ t = "Meteors", a = "t.meteor" },
			{ t = "Merchant", a = "t.merchant" },
			{ t = "New week", a = "t.week" },
			{ t = "Smelt done", a = "t.smelt" },
			{ t = "Rare next", a = "t.pity" },
			{ t = "Royalty", a = "t.royalty" },
		},
	},
	{
		name = "Bots",
		acts = {
			{ t = "Add 2", a = "t.bots", p = { n = 2 } },
			{ t = "Remove", a = "t.unbots" },
			{ t = "Win wave", a = "t.wave" },
		},
	},
	{
		name = "Round results",
		acts = {
			{ t = "Fall in pit", a = "t.ko" },
			{ t = "Win duel", a = "t.bout", p = { win = true } },
			{ t = "Lose duel", a = "t.bout", p = { win = false } },
		},
	},
	{
		name = "Jump to stage",
		acts = {
			{ t = "Fresh", a = "t.stage", p = { id = "fresh" } },
			{ t = "Level 5", a = "t.stage", p = { id = "lv5" } },
			{ t = "Day 4", a = "t.stage", p = { id = "day4" } },
			{ t = "Day 6", a = "t.stage", p = { id = "day6" } },
			{ t = "Veteran", a = "t.stage", p = { id = "veteran" } },
			{ t = "Endgame", a = "t.stage", p = { id = "endgame" } },
		},
	},
	{
		name = "Leave and rejoin",
		acts = {
			{ t = "Save", a = "t.save" },
			{ t = "Reset", a = "t.reset" },
			{ t = "Load", a = "t.load" },
		},
	},
}

local function refresh()
	if not open then
		return
	end
	local s, c = Net.state, Net.clock
	if not (status and s) then
		return
	end
	local where = if s.arena then tostring(s.arena.ctx) else "hub"
	local smelt = if s.smelt then s.smelt.ore .. " " .. UI.fmtTime(s.smelt.left or 0) else "idle"
	status.Text = string.format(
		"Level %d, day %d, %s scrap. Rare in %d/%d.\nIn: %s. Smelter: %s. Fever: %s. Meteors: %s.",
		s.level,
		s.day,
		UI.fmt(s.scrap),
		s.pity,
		s.pityMax,
		where,
		smelt,
		if c.fever then "on" else "off",
		if c.meteor then "on" else "off"
	)
end

local WIDTH = 372
function Tester.isOpen(): boolean
	return open
end
function Tester.close()
	if open and drawer then
		open = false
		Motion.tween(
			drawer,
			0.14,
			{ Position = UDim2.new(0, -WIDTH - 20, 0.5, 0) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end
end
local function ensureBuilt()
	local parent = layer
	if built or not parent then
		return
	end
	built = true
	local d =
		UI.plate(parent, "iron", UDim2.fromOffset(WIDTH, 660), UDim2.new(0, -WIDTH - 20, 0.5, 0), Vector2.new(0, 0.5))
	d.Name = "TesterDrawer"
	d.Active = true
	Screen.autoScale(d, 0.9)
	drawer = d
	UI.label(d, "Tester", 28, P.Bone, { x = "left", size = UDim2.fromOffset(200, 34), pos = UDim2.fromOffset(24, 16) })
	UI.cold(
		d,
		"",
		UDim2.fromOffset(40, 40),
		Tester.close,
		{ icon = "circle-x", px = 20, pos = UDim2.new(1, -20, 0, 14), anchor = Vector2.new(1, 0) }
	)
	status = UI.label(d, "", 16, P.BoneDim, {
		face = "text",
		x = "left",
		y = "top",
		wrap = true,
		size = UDim2.new(1, -48, 0, 60),
		pos = UDim2.fromOffset(24, 54),
	})
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.new(1, -36, 1, -140)
	scroll.Position = UDim2.fromOffset(20, 120)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = P.IronPale
	scroll.Parent = d
	UI.list(scroll, false, 6)
	for n, sec in SECTIONS do
		local rows = math.ceil(#sec.acts / 3)
		local box = UI.group(scroll, UDim2.new(1, -8, 0, 26 + rows * 44))
		box.LayoutOrder = n
		UI.label(box, sec.name, 17, P.Molten, { face = "text", x = "left", size = UDim2.new(1, 0, 0, 22) })
		for i, act in sec.acts do
			local col, row = (i - 1) % 3, (i - 1) // 3
			UI.cold(box, act.t, UDim2.fromOffset(104, 38), function()
				Net.send(act.a, act.p)
			end, { px = 17, pos = UDim2.fromOffset(col * 108, 25 + row * 44) })
		end
	end
end

function Tester.toggle()
	if open then
		Tester.close()
		return
	end
	ensureBuilt()
	if drawer then
		open = true
		refresh()
		Motion.spring(drawer, { Position = UDim2.new(0, 14, 0.5, 0) }, 3.6, 0.8)
	end
end

function Tester.start()
	if not RunService:IsStudio() then
		return
	end
	local gui = UI.screen("Tester", 60)
	layer = gui
	local edge = UI.group(gui, UDim2.fromOffset(20, 76), UDim2.fromScale(0, 0.5), Vector2.new(0, 0.5))
	Screen.autoScale(edge)
	local tab = Instance.new("TextButton")
	tab.Name = "TesterTab"
	tab.Text = ""
	tab.AutoButtonColor = false
	tab.Size = UDim2.new(1, 6, 1, 0)
	tab.Position = UDim2.fromOffset(-6, 0)
	tab.BackgroundColor3 = P.IronDark
	tab.BackgroundTransparency = 0.45
	tab.Parent = edge
	UI.corner(tab, 6)
	UI.icon(tab, "gear", 13, P.BoneDim, UDim2.fromScale(0.62, 0.5))
	tab.Activated:Connect(Tester.toggle)
	Net.on("state", refresh)
	Net.on("clock", refresh)
end

return Tester
