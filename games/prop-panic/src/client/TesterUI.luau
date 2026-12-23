--!strict
-- Tester drawer (Studio only): a quiet felt tab on the right edge, or F2. Skips time, grants things, fires every event.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Net = require(Shared:WaitForChild("Net", 10))

local Kit = script.Parent.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Felt = require(script.Parent.UI.Felt)

local TesterUI = {}
local V2, off, scl = Vector2.new, UDim2.fromOffset, UDim2.fromScale

type Item = { string | { [string]: any } }
local GROUPS: { { name: string, color: Color3, items: { { any } } } } = {
	{
		name = "Time",
		color = Felt.Butter,
		items = {
			{ "+1 hour", "skipTime", { seconds = 3600 } },
			{ "3 days away", "skipTime", { seconds = 259200 } },
			{ "+1 day", "skipTime", { seconds = 86400 } },
			{ "+7 days", "skipTime", { seconds = 604800 } },
		},
	},
	{
		name = "Give",
		color = Felt.Mint,
		items = {
			{ "500 coins", "grantCoins", { amount = 500 } },
			{ "5000 coins", "grantCoins", { amount = 5000 } },
			{ "300 XP", "grantXp", { amount = 300 } },
			{ "Rare form", "grantRareForm" },
			{ "Ready crate", "readyCrate" },
			{ "All tricks", "grantAllClasses" },
			{ "Aurora skin", "grantSkin", { id = "Aurora" } },
			{ "Golden skin", "grantSkin", { id = "Golden" } },
		},
	},
	{
		name = "Round",
		color = Felt.Coral,
		items = {
			{ "Start now", "startRound" },
			{ "Lights Out", "triggerLightsOut" },
			{ "Clock chime", "triggerRadar" },
			{ "His back turned", "boo" },
			{ "Toys win", "endRound", { winner = "props" } },
			{ "Hunter wins", "endRound", { winner = "hunter" } },
			{ "Show photo", "showPhoto" },
			{ "Caught photo", "showPhoto", { caught = true } },
			{ "Giant props", "toggleModifier", { name = "GiantProps" } },
			{ "Two hunters", "toggleModifier", { name = "TwoHunters" } },
			{ "Tiny house", "toggleModifier", { name = "TinyMap" } },
		},
	},
	{
		name = "Actors",
		color = Felt.Lavender,
		items = {
			{ "Add toy bot", "spawnBot", { role = "prop" } },
			{ "Add hunter bot", "spawnBot", { role = "hunter" } },
			{ "Remove bot", "removeBot" },
			{ "I hunt next", "setRoleNext", { role = "hunter" } },
			{ "I hide next", "setRoleNext", { role = "prop" } },
		},
	},
	{
		name = "Save",
		color = Felt.Cream,
		items = {
			{ "Rookie", "jumpStage", { stage = "rookie" } },
			{ "Level 5", "jumpStage", { stage = "level5" } },
			{ "Day 4", "jumpStage", { stage = "day4" } },
			{ "Endgame", "jumpStage", { stage = "endgame" } },
			{ "Leave and rejoin", "simulateRejoin" },
			{ "Wipe save", "wipeProfile" },
		},
	},
}

local root: Frame? = nil
local panel: Frame? = nil
local status: TextLabel? = nil
local built = false
local open = false

local function send(action: string, payload: any?)
	task.spawn(function()
		local ok, res = pcall(function()
			return Net.Tester:InvokeServer(action, payload or {})
		end)
		local text = "No answer"
		if ok and type(res) == "table" then
			text = tostring(res.message or "Done")
		end
		if status then
			status.Text = text
			Motion.pop(status, 0.4)
		end
	end)
end

local function ensureBuilt()
	local host = root
	if built or not host then
		return
	end
	built = true
	local p = Felt.patch(host, "TesterPanel", 440, 700, Felt.Plum, { radius = 26, shadow = 12 })
	p.AnchorPoint = V2(1, 0.5)
	p.Position = UDim2.new(1, 460, 0.5, 0)
	p.Visible = false
	panel = p
	Felt.text(p, "Workbench", 32, Felt.Butter, {
		font = Felt.Display,
		x = Enum.TextXAlignment.Left,
		position = off(30, 20),
		size = off(300, 38),
	})
	local shut = Felt.tab(p, "Close", 84, 36, Felt.Coral, Felt.Night, TesterUI.toggle)
	shut.button.Position = off(326, 22)
	local y = 68
	for _, g in GROUPS do
		Felt.text(p, g.name, 22, g.color, {
			font = Felt.Display,
			x = Enum.TextXAlignment.Left,
			position = off(30, y),
			size = off(200, 26),
		})
		y += 28
		local x = 26
		for _, item in g.items do
			local w = 128
			local label = item[1] :: string
			if x + w > 420 then
				x = 26
				y += 40
			end
			local t = Felt.tab(p, label, w - 6, 36, g.color, Felt.Night, function()
				send(item[2] :: string, item[3])
			end)
			t.button.Position = off(x, y)
			x += w
		end
		y += 46
	end
	status = Felt.text(p, "Studio only. Close with F2.", 20, Felt.Cream, {
		font = Felt.Hand,
		position = UDim2.new(0, 20, 1, -44),
		size = UDim2.new(1, -40, 0, 26),
	})
	Screen.onLayout(function()
		local k = math.min(Screen.scale(), (Screen.viewport().Y - 20) / 720)
		local s = Motion.scaleOf(p)
		s.Scale = k
	end)
end

function TesterUI.toggle()
	if not RunService:IsStudio() or not root then
		return
	end
	ensureBuilt()
	local p = panel
	if not p then
		return
	end
	open = not open
	Sfx.play(if open then "page" else "back")
	if open then
		p.Visible = true
		Motion.spring(p, { Position = UDim2.new(1, -52, 0.5, 0) }, 3.6, 0.8)
	else
		Motion.spring(p, { Position = UDim2.new(1, 460, 0.5, 0) }, 3.6, 1, function()
			if not open then
				p.Visible = false
			end
		end)
	end
end

function TesterUI.mount()
	if not RunService:IsStudio() then
		return
	end
	local gui = Screen.layer("Tester", 60)
	local host = Felt.box(gui, "Root", scl(1, 1))
	root = host
	local pull = Instance.new("TextButton")
	pull.Name = "TesterTab"
	pull.Text = ""
	pull.AutoButtonColor = false
	pull.BackgroundTransparency = 1
	pull.Size = off(34, 64)
	pull.AnchorPoint = V2(1, 0.5)
	pull.Position = UDim2.new(1, 8, 0.5, 0)
	pull.Parent = host
	local c = Felt.cloth(pull, 34, 64, Felt.Violet, { radius = 12, shadow = 3 })
	c.ImageTransparency = 0.25
	local i = Icons.make(pull, "hammer-code", 18, Felt.Cream)
	i.AnchorPoint = V2(0.5, 0.5)
	i.Position = UDim2.new(0.5, -4, 0.5, 0)
	i.TextTransparency = 0.2
	Motion.button(pull)
	pull.Activated:Connect(TesterUI.toggle)
end

return TesterUI
