--!strict
-- Studio only: a bone tab at the edge that pulls out every lever we need to check the long game.
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Brush = require(script.Parent.Brush)
local Motion = require(Client.Kit.Motion)
local State = require(Client.State)
local View = require(Client.View.Camera)

local Tester = { showing = false }
local U, V = UDim2.new, Vector2.new
local O = UDim2.fromOffset

local ROWS: { { string | { any } } } = {
	{
		"Time",
		{ "1 h", "skipTime", { seconds = 3600 } },
		{ "1 day", "skipTime", { seconds = 86400 } },
		{ "7 days", "skipTime", { seconds = 604800 } },
	},
	{
		"Give",
		{ "Bones", "grantBones", { amount = 1000 } },
		{ "Items", "grantItems" },
		{ "Volcanic", "grantVolcanic" },
	},
	{
		"Event",
		{ "Blood Moon", "triggerEvent", { event = "BloodMoon" } },
		{ "Stampede", "triggerEvent", { event = "Stampede" } },
	},
	{ "", { "Chaos", "triggerEvent", { event = "Chaos" } }, { "Clear", "triggerEvent", { event = "Clear" } } },
	{ "Bots", { "Add", "spawnBot" }, { "Remove", "removeBot" } },
	{
		"Jump to",
		{ "Rank 4", "jumpStage", { target = "rank4" } },
		{ "Rank 10", "jumpStage", { target = "rank10" } },
		{ "Max", "jumpStage", { target = "maxRank" } },
	},
	{ "", { "Day 4", "jumpStage", { target = "day4" } }, { "Benches", "jumpStage", { target = "finishBenches" } } },
	{
		"Beast",
		{ "Stage 2", "jumpStage", { target = "stage2" } },
		{ "Stage 3", "jumpStage", { target = "stage3" } },
		{ "Evo", "jumpStage", { target = "evolveReady" } },
	},
	{
		"It got away",
		{ "Now", "beastWins" },
		{ "Killed", "beastFalls" },
		{ "Day away", "timeAway" },
	},
	{ "Save", { "Leave and rejoin", "rejoin" } },
}

function Tester.start()
	if not RunService:IsStudio() then
		return
	end
	local canvas = Brush.canvas("Tester", 50)
	local tab = Instance.new("ImageButton")
	tab.Name = "TesterTab"
	tab.BackgroundTransparency = 1
	tab.ImageTransparency = 1
	tab.Size = O(26, 56)
	tab.AnchorPoint = V(0, 0.5)
	tab.Position = UDim2.fromScale(0, 0.5)
	tab.Parent = canvas
	local mark = Brush.art(
		tab,
		"slash",
		{ size = O(24, 44), pos = UDim2.fromScale(0.35, 0.5), anchor = V(0.5, 0.5) },
		Brush.Bone,
		0.55
	)
	tab.MouseEnter:Connect(function()
		mark.ImageTransparency = 0
	end)
	tab.MouseLeave:Connect(function()
		mark.ImageTransparency = 0.55
	end)

	local sheet: Frame? = nil
	local function ensureSheet(): Frame
		if sheet then
			return sheet
		end
		local s =
			Brush.box(canvas, { size = O(500, 642), pos = U(0, -560, 0.5, 0), anchor = V(0, 0.5), z = 5 }, "Sheet")
		s.Visible = false
		Brush.art(
			s,
			"sheet",
			{ size = UDim2.fromScale(1.06, 1.06), pos = UDim2.fromScale(0.5, 0.5), anchor = V(0.5, 0.5) }
		)
		Brush.text(
			s,
			"Tester",
			{ size = O(300, 44), pos = O(40, 22), z = 2 },
			{ size = 32, face = Brush.Strong, color = Brush.Ink }
		)
		Brush.key(s, "F2", { pos = U(1, -92, 0, 28), z = 2 }, 34)
		for i, row in ROWS do
			local y = 78 + (i - 1) * 52
			Brush.text(
				s,
				row[1] :: string,
				{ size = O(80, 44), pos = O(40, y), z = 2 },
				{ size = 22, face = Brush.Strong, color = Brush.Faded }
			)
			local n = #row - 1
			local w = (350 - (n - 1) * 8) / n
			for j = 2, #row do
				local c = row[j] :: { any }
				Brush.button(
					s,
					{ size = O(w, 44), pos = O(118 + (j - 2) * (w + 8), y), z = 3 },
					{ text = c[1], kind = "bone", size = 21 },
					function()
						local body: { [string]: any } = { cmd = c[2] }
						for k, v in c[3] or {} do
							body[k] = v
						end
						State.send("tester", body)
					end
				)
			end
		end
		sheet = s
		return s
	end

	local before = false
	local function toggle()
		Tester.showing = not Tester.showing
		local s = ensureSheet()
		if Tester.showing then
			before = View.locked
			View.locked = false
			s.Visible = true
			Motion.spring(s, { Position = U(0, 14, 0.5, 0) }, 4, 0.85)
		else
			View.locked = before and State.place == "hunt"
			Motion.spring(s, { Position = U(0, -560, 0.5, 0) }, 4, 1, function()
				if not Tester.showing then
					s.Visible = false
				end
			end)
		end
	end
	tab.Activated:Connect(toggle)
	State.on("testerKey", toggle)
	State.on("menu", function(on: any)
		tab.Visible = not on
	end)
end

return Tester
