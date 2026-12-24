--!nocheck
-- How many small jobs a crew gets done in the minute inside the storm: lune run scripts/caught [runs]. For Tune.jobs
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local Tune = require("../src/shared/Sim/Tune")
local runs = tonumber(require("@lune/process").args[1]) or 24
local tune = setmetatable({
	jobs = function()
		return 999
	end,
}, { __index = Tune })
for _, style in { "careful", "careless" } do
	for people = 1, 4 do
		local list, low = {}, 0
		for i = 1, runs do
			local set, got = false, nil
			Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = table.create(people, style),
				trips = 1,
				seed = i * 71,
				from = 4,
				tune = tune,
				each = function(run)
					-- in the fourth leg, with the bus full
					if not set and run.trip.leg == 3 and run.trip.phase == "road" and run.trip.dist > 300 then
						set = true
						run.trip.lead = -5
					end
					if run.trip.phase == "caught" then
						got = run.trip.done
					end
				end,
			})
			table.insert(list, got or -1)
		end
		table.sort(list)
		local function q(k)
			return list[math.clamp(math.ceil(#list * k), 1, #list)]
		end
		print(style, people, "10% " .. q(0.1), "30% " .. q(0.3), "50% " .. q(0.5), "70% " .. q(0.7), "90% " .. q(0.9))
	end
end
