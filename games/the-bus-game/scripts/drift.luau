--!nocheck
-- How the lead moves in each trip when nobody can be caught: lune run scripts/drift [runs] [trips]. This is what Tune balances
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local Tune = require("../src/shared/Sim/Tune")
local args = require("@lune/process").args
local tune = setmetatable({ LEAD = 500, LEAD_MOST = 1e9 }, { __index = Tune })
local runs, trips = tonumber(args[1]) or 24, tonumber(args[2]) or 10
local MIX = { { "careful", 2 }, { "careful", 2, "idle" }, { "careful", 2, "spoiler" }, { "careful", 3 } }
local CASES = if args[3] == "mix"
	then MIX
	else {
		{ "careful", 1 },
		{ "careful", 2 },
		{ "careful", 3 },
		{ "careful", 4 },
		{ "careless", 1 },
		{ "careless", 2 },
		{ "careless", 3 },
		{ "careless", 4 },
	}
for _, case in CASES do
	local line = string.format("%-8s x%d %-8s", case[1], case[2], case[3] or "")
	local styles = table.create(case[2], case[1])
	table.insert(styles, case[3])
	local by = {}
	for i = 1, runs do
		local r = Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = styles,
			trips = trips,
			seed = i * 71,
			from = 1,
			new = true,
			tune = tune,
		})
		local was = 500
		for t, lead in r.leads do
			by[t] = by[t] or {}
			table.insert(by[t], lead - was)
			was = lead
		end
	end
	for _, list in by do
		local sum, sq = 0, 0
		for _, x in list do
			sum += x
		end
		local mean = sum / #list
		for _, x in list do
			sq += (x - mean) ^ 2
		end
		line ..= string.format(" %4.0f~%-3.0f", mean, math.sqrt(sq / #list))
	end
	print(line)
end
