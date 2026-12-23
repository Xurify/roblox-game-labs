--!nocheck
-- Fairness: lune run scripts/fair <part> <parts> [nights]. scripts/fair.py runs all parts at once and adds them up.
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local part, parts, nights = tonumber(process.args[1]) or 0, tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 300
local CASES = {
	{ "careful night 1", "careful", 1, 1, 2 },
	{ "careful 3 stops", "careful", 1, 5, 3 },
	{ "careful 5 stops", "careful", 1, 9, 5 },
	{ "careful night 1, four", "careful", 4, 1, 2 },
	{ "careful 3 stops, four", "careful", 4, 5, 3 },
	{ "careful 5 stops, four", "careful", 4, 9, 5 },
	{ "never looks, 2 stops", "blind", 1, 2, 2 },
	{ "never looks, 3 stops", "blind", 1, 4, 3 },
	{ "guesses, 3 stops", "guess", 1, 4, 3 },
}
for c, case in CASES do
	local s = { n = 0, won = 0, home = 0, earned = 0, right = 0, wrong = 0, seconds = 0, idle = 0, cares = 0, expired = 0, mood = 0, bumps = 0, met = 0, unfair = 0 }
	for i = 1, nights do
		if i % parts == part then
			local seed = if case[4] == 1 then 1 else c * 10000 + i
			local stops = {}
			for k = 1, 8 do stops[k] = { id = "S", leg = "sea" } end
			local r = Bots.night(
				{ seed = seed, night = case[4], players = case[3], stops = stops },
				{ style = case[2], players = case[3], stops = case[5], seed = i * 31 + c }
			)
			s.n += 1
			if r.won then s.won += 1 end
			if not r.fair then s.unfair += 1 end
			s.idle = math.max(s.idle, r.idle)
			for _, k in { "home", "earned", "right", "wrong", "seconds", "cares", "expired", "mood", "bumps", "met" } do s[k] += r[k] end
		end
	end
	local out = { c, case[1] }
	for _, k in { "n", "won", "home", "earned", "right", "wrong", "met", "cares", "expired", "bumps", "seconds", "mood", "unfair", "idle" } do
		table.insert(out, k .. "=" .. s[k])
	end
	print(table.concat(out, "|"))
end
