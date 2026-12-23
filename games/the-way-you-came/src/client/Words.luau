--!strict
-- Every word a night needs, from its plan. No sentences.
--   Words.who(name)            "" is the player: their own display name
--   Words.find(name)           "Find Nell"
--   Words.carry(name)          "Get Nell out"
--   Words.out(name)            "Nell is out!"
--   Words.goals(night, name, goal): { string }    the three stars
--   Words.person(night): (name, goal)             nights 1 to 5, for screens without a plan
local Players = game:GetService("Players")

local Words = {}

local GOALS: { [string]: string } = {
	clean = "Not caught",
	crash1 = "Crash 2 dolls",
	gate2 = "Out by the 2nd gate",
	crash3 = "3 crashes",
	close3 = "3 close in a row",
}
local NIGHTS = {
	{ "Nell", "clean" },
	{ "Otis", "crash1" },
	{ "June", "gate2" },
	{ "Pip", "crash3" },
	{ "", "close3" },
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
	local n = NIGHTS[night] or NIGHTS[(night - 6) % 4 + 1]
	return n[1], if NIGHTS[night] then n[2] else "crash3"
end

return Words
