--!strict
-- Tester: Studio only. A quiet brass tab on the edge that opens every shortcut a tester needs.
local RunService = game:GetService("RunService")
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Sheet = require(script.Parent.Sheet)
local P = Look.P

local Tester = {}
local GROUPS: { { any } } = {
	{
		"Voyage",
		{ "Next stop", "SkipPhase", "Stop" },
		{ "Hearing", "SkipPhase", "Hearing" },
		{ "Travel", "SkipPhase", "Travel" },
		{ "Tunnel", "SkipPhase", "Tunnel" },
		{ "Vote me off", "SkipPhase", "LeftBehind" },
		{ "Crew win", "SkipPhase", "EndCrew" },
		{ "Mutiny win", "SkipPhase", "EndTraitors" },
		{ "Next voyage", "SkipPhase", "NextVoyage" },
	},
	{
		"Trouble",
		{ "Break engine", "Sabotage", "Engine" },
		{ "Cut brakes", "Sabotage", "Brakes" },
		{ "Poison stew", "Sabotage", "Poison" },
		{ "Blizzard", "TriggerBlizzard" },
		{ "Aurora", "ToggleAurora" },
		{ "Junction", "StartJunction" },
	},
	{
		"Clock",
		{ "+1 hour", "SkipTime", 3600 },
		{ "+1 day", "SkipTime", 86400 },
		{ "+7 days", "SkipTime", 604800 },
		{ "Leave, rejoin", "SimRejoin" },
		{ "Reset save", "ResetProfile" },
	},
	{
		"Purse",
		{ "500 embers", "GrantEmbers", 500 },
		{ "Any item", "GrantItem" },
		{ "Rare item", "GrantMutated" },
		{ "Rookie", "JumpStage", "Rookie" },
		{ "Day 4", "JumpStage", "Day4" },
		{ "Max rank", "JumpStage", "MaxRank" },
	},
	{
		"Crew",
		{ "Add bot", "SpawnBot" },
		{ "Remove bot", "RemoveBot" },
		{ "Be mutineer", "ForceTraitor" },
		{ "Case file", "CaseFile" },
		{ "Time away", "TimeAway" },
	},
}
function Tester.init()
	if not RunService:IsStudio() then
		return
	end
	local canvas = Look.canvas("TesterTab", 30)
	local tab = Look.button(canvas, "brass", {
		Name = "TesterTab",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 16, 0.55, 0),
		Size = UDim2.fromOffset(44, 56),
	}, function()
		Bus.toggle("Tester")
	end)
	Look.icon(
		tab,
		"lab-beaker",
		20,
		P.Ink,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -6, 0.5, 0) }
	)
	Sheet.new({
		name = "Tester",
		plate = "wood",
		w = 1060,
		h = 690,
		key = "F2",
		build = function(s)
			Look.text(
				s.body,
				"Tester's workbench",
				36,
				P.Cream,
				{ FontFace = Look.Display, Position = UDim2.fromOffset(36, 24), Size = UDim2.fromOffset(600, 46) }
			)
			for i, g in GROUPS do
				local x = 34 + (i - 1) * 200
				Look.text(
					s.body,
					g[1],
					23,
					P.BrassLight,
					{ FontFace = Look.Bold, Position = UDim2.fromOffset(x + 4, 86), Size = UDim2.fromOffset(180, 30) }
				)
				for j = 2, #g do
					local c = g[j]
					Look.sign(
						s.body,
						"sign",
						c[1],
						nil,
						P.Cream,
						{ Position = UDim2.fromOffset(x, 122 + (j - 2) * 68), Size = UDim2.fromOffset(188, 58) },
						function()
							Bus.tester(c[2], c[3])
						end
					)
				end
			end
		end,
	})
end

return Tester
