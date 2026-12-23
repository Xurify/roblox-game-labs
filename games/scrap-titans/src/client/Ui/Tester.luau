--!strict
-- Studio-only workbench for checking timers, events and stages. A quiet tab on the left edge, or F2.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Screen = require(script.Parent.Parent.Kit.Screen)

local Tester = {}
local info: TextLabel? = nil
local latestProfile: { [string]: any }? = nil

type Cmd = { string | number }
local GROUPS: { { title: string, items: { Cmd } } } = {
	{
		title = "TIME",
		items = {
			{ "+1 hour", "skip", 3600 },
			{ "+2 hours", "skip", 7200 },
			{ "+1 day", "skip", 86400 },
			{ "+7 days", "skip", 604800 },
		},
	},
	{
		title = "GRANT",
		items = {
			{ "+1k scrap", "grant", "scrap" },
			{ "+250 coins", "grant", "coins" },
			{ "+500 XP", "grant", "xp" },
			{ "Rare roll", "grant", "mutation" },
		},
	},
	{
		title = "EVENTS",
		items = { { "Scrapstorm", "event", "storm" }, { "Rampage", "event", "rampage" }, { "Clear", "event", "clear" } },
	},
	{
		title = "BOTS",
		items = {
			{ "+3 bots", "bots", "spawn" },
			{ "Clear bots", "bots", "clear" },
			{ "Reset dummies", "bots", "dummies" },
		},
	},
	{
		title = "JUMP TO",
		items = {
			{ "Rookie", "stage", "rookie" },
			{ "Raid R4", "stage", "mid" },
			{ "Day 4 lab", "stage", "lab" },
			{ "Endgame", "stage", "late" },
		},
	},
	{ title = "AUTOPSY", items = { { "Win fight", "autopsy", "win" }, { "Lose fight", "autopsy", "lose" } } },
	{
		title = "CLIMB",
		items = {
			{ "Start", "climb", "start" },
			{ "Beat this foe", "climb", "next" },
			{ "Lose now", "climb", "lose" },
		},
	},
	{ title = "REJOIN", items = { { "Leave 8 h", "rejoin", "overnight" }, { "Wipe save", "rejoin", "wipe" } } },
}

local function applyProfile(p: { [string]: any })
	if info then
		local w = p.world
		local off = if w then math.floor((tonumber(w.clockOffset) or 0) / 360) / 10 else 0
		info.Text = `day {p.day}  rank {p.rank}  clock +{off}h  lab {if p.labOpen then "open" else "shut"}`
	end
end

function Tester.updateProfile(p: { [string]: any })
	latestProfile = p
	applyProfile(p)
end

function Tester.init(remote: RemoteEvent)
	if not RunService:IsStudio() then
		return
	end
	local gui = Screen.layer("Tester", 70)
	local W, H = 520, 517
	local card: Frame? = nil
	local open = false
	local toggle: () -> ()

	local function ensureDrawer()
		if card then
			return
		end
		local host = Box.frame(
			gui,
			{ anchor = Vector2.new(0, 0.5), pos = UDim2.fromScale(0, 0.5), size = UDim2.fromOffset(W, H) }
		)
		Screen.autoScale(host, 0.66)
		local created = Box.frame(host, { pos = UDim2.fromOffset(-W - 20, 0) })
		card = created
		Box.panel(created, "inkcard", {})
		info = Box.text(created, {
			text = "",
			px = 18,
			color = Art.White,
			fit = true,
			pos = UDim2.fromOffset(22, 12),
			size = UDim2.new(1, -40, 0, 28),
			z = 3,
		})
		for row, group in GROUPS do
			local y = 46 + (row - 1) * 65
			Box.text(created, {
				text = group.title,
				px = 14,
				color = Art.Bone,
				pos = UDim2.fromOffset(22, y),
				size = UDim2.fromOffset(200, 18),
				z = 3,
			})
			for i, it in group.items do
				Box.button(created, {
					text = it[1] :: string,
					px = 17,
					color = "grey",
					pos = UDim2.fromOffset(20 + (i - 1) * 121, y + 18),
					size = UDim2.fromOffset(115, 40),
					z = 3,
					name = `T_{it[3]}`,
					click = function()
						remote:FireServer(it[2], it[3])
					end,
				})
			end
		end
		local shut = Box.button(created, {
			text = "X",
			px = 18,
			color = "red",
			pos = UDim2.new(1, -12, 0, 8),
			size = UDim2.fromOffset(40, 34),
			anchor = Vector2.new(1, 0),
			z = 5,
			name = "TesterClose",
			click = function()
				toggle()
			end,
		})
		shut.root.Selectable = false
		if latestProfile then
			applyProfile(latestProfile)
		end
	end

	local tab = Instance.new("TextButton")
	tab.Name = "TesterTab"
	tab.Text = "F2"
	tab.FontFace = Art.Text
	tab.TextSize = 14
	tab.TextColor3 = Art.Bone
	tab.TextTransparency = 0.35
	tab.BackgroundColor3 = Color3.fromRGB(27, 27, 32)
	tab.BackgroundTransparency = 0.6
	tab.BorderSizePixel = 0
	tab.AutoButtonColor = false
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Position = UDim2.fromScale(0, 0.5)
	tab.Size = UDim2.fromOffset(26, 44)
	tab.Parent = gui
	toggle = function()
		open = not open
		if open then
			ensureDrawer()
		end
		tab.Visible = not open
		if card then
			Motion.spring(card, { Position = UDim2.fromOffset(if open then 10 else -W - 20, 0) }, 5, 0.8)
		end
	end
	tab.Activated:Connect(toggle)
	UserInputService.InputBegan:Connect(function(io: InputObject)
		if io.KeyCode == Enum.KeyCode.F2 then
			toggle()
		end
	end)
end

return Tester
