--!strict
-- Studio only. A sliver of a tab on the left edge that opens a card of test switches.
local RunService = game:GetService("RunService")
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)

local Tester = {}

local Groups: { { any } } = {
	{
		"RIVAL",
		{
			{ "Unmasking", { action = "unmasking" } },
			{ "8 h away", { action = "timeAway" } },
		},
	},
	{
		"CLOCK",
		{
			{ "+1 hour", { action = "skipTime", seconds = 3600 } },
			{ "+1 day", { action = "skipTime", seconds = 86400 } },
			{ "+7 days", { action = "skipTime", seconds = 604800 } },
			{ "Leave + rejoin", { action = "rejoin" } },
		},
	},
	{
		"GRANT",
		{
			{ "1,000 cred", { action = "grantCred", amount = 1000 } },
			{ "Reel", { action = "grantDrive" } },
			{ "Rare outfit", { action = "grantOutfit" } },
			{ "One rank of XP", { action = "grantXp" } },
		},
	},
	{
		"STAGE",
		{
			{ "Rank 3", { action = "jumpStage", stage = "rank3" } },
			{ "Rank 5", { action = "jumpStage", stage = "rank5" } },
			{ "Day 4", { action = "jumpStage", stage = "day4" } },
			{ "Reset profile", { action = "resetProfile" } },
		},
	},
	{
		"EVENTS",
		{
			{ "Gala night", { action = "triggerGala" } },
			{ "Blackout", { action = "triggerBlackout" } },
			{ "Toast", { action = "triggerToast" } },
			{ "Photograph", { action = "triggerPhoto" } },
			{ "Open vault", { action = "openVault" } },
		},
	},
	{
		"HEIST",
		{
			{ "Add rival", { action = "spawnBot" } },
			{ "Remove rival", { action = "removeBot" } },
			{ "Switch map", { action = "switchMap" } },
			{ "End heist", { action = "endHeist" } },
		},
	},
}

function Tester.create(send: (any) -> ()): () -> ()
	if not RunService:IsStudio() then
		return function() end
	end
	local gui = Screen.layer("Tester", 60)
	local tab = Instance.new("ImageButton")
	tab.Name = "TesterTab"
	tab.AutoButtonColor = false
	tab.AnchorPoint = Vector2.new(0, 0.5)
	tab.Position = UDim2.new(0, -8, 0.44, 0)
	tab.Size = UDim2.fromOffset(34, 58)
	tab.ImageTransparency = 0.35
	Cut.fill(tab, "testTab", 34, 58, { { poly = { 0, 4, 28, 8, 26, 48, 0, 52 }, color = P.ink, shadow = 3 } })
	tab.Parent = gui
	Cut.icon(tab, "gear", 16, P.ivory, 9, 19)
	local card: ImageLabel? = nil
	local open = false
	local function build(): ImageLabel
		local c = Cut.scrap(gui, { w = 952, h = 478, color = P.ivory, seed = 61, jag = 8, cuts = 3, res = 1 })
		c.AnchorPoint = Vector2.new(0, 0.5)
		c.Active = true
		Screen.autoScale(c, 0.8)
		Cut.head(c, "TEST BENCH", 30, P.burgundy, { x = 28, y = 14, w = 300, h = 44 })
		Cut.typed(c, "Studio only", 20, P.ink, { x = 200, y = 20, w = 300, h = 34 })
		for col, g in Groups do
			local x = 24 + (col - 1) * 152
			Cut.head(c, g[1], 25, P.teal, { x = x + 4, y = 66, w = 140, h = 34 })
			for row, e in g[2] do
				local b = Cut.button(c, {
					text = e[1],
					w = 144,
					h = 72,
					size = 25,
					color = if col % 2 == 0 then P.manila else P.paper,
					ink = P.ink,
					seed = row + col * 4,
					onClick = function()
						send(e[2])
					end,
				})
				b.gui.Position = UDim2.fromOffset(x, 100 + (row - 1) * 88)
			end
		end
		return c
	end
	local function toggle()
		open = not open
		local c: ImageLabel = card or build()
		if not card then
			c.Position = UDim2.new(0, -1200, 0.5, 0)
			card = c
		end
		if open then
			c.Visible = true
			Motion.spring(c, { Position = UDim2.new(0, 40, 0.5, 0) }, 4, 0.8)
		else
			Motion.spring(c, { Position = UDim2.new(0, -1200, 0.5, 0) }, 4, 0.8, function()
				if not open then
					c.Visible = false
				end
			end)
		end
	end
	tab.Activated:Connect(toggle)
	return toggle
end

return Tester
