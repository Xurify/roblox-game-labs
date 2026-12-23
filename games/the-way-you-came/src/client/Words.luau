--!strict
-- Every word a night needs, from its plan. No sentences.
--   Words.who(name)            "" is the player: their own display name
--   Words.find(name)           "Find Nell"
--   Words.carry(name)          "Get Nell out"
--   Words.out(name)            "Nell is out!"
--   Words.more, Words.stop, Words.lose(18)    the porch: "One more", "Stop", "Caught: lose 18"
--   Words.count(2), Words.best(3)              the number of the night: "2 out", "Best 3"
--   Words.goals(night, name, goal): { string }    the three stars
--   Words.person(night): (name, goal)             for screens without a plan
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local Night = require(RS.Shared.Sim.Night)

local Words = {}

Words.more = "One more"
Words.stop = "Stop"
function Words.lose(n: number): string
	return "Caught: lose " .. n
end

function Words.count(n: number): string
	return n .. " out"
end
function Words.best(n: number): string
	return "Best " .. n
end

local GOALS: { [string]: string } = {
	clean = "Not caught",
	break1 = "Break a doll",
	gate2 = "Out by the 2nd gate",
	break3 = "Break 3 dolls",
	close3 = "3 close in a row",
}

function Words.who(name: string): string
	if name ~= "" then
		return name
	end
	local own = Players.LocalPlayer.DisplayName
	return if #own > 14 then own:sub(1, 13) .. "." else own
end
function Words.find(name: string): string
	return "Find " .. Words.who(name)
end
function Words.carry(name: string): string
	return "Get " .. Words.who(name) .. " out"
end
function Words.out(name: string): string
	return Words.who(name) .. " is out!"
end
function Words.goals(night: number, name: string, goal: string): { string }
	return { Words.carry(name), if night == 1 then "All buttons" else "All treasure", GOALS[goal] or "Not caught" }
end
function Words.person(night: number): (string, string)
	return Night.name(night), Night.goal(night)
end

return Words
