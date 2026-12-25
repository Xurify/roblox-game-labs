--!nocheck
-- hatch_plan: on which trips a kid may miss the bus, and what stands in the way on the others. lune run scripts/hatch_plan [seeds]
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Run = require("../src/shared/Sim/Run")
local Profile = require("../src/shared/Sim/Profile")
local SEEDS = tonumber(process.args[1]) or 60
for _, trip in { 4, 5, 6, 7, 8, 9, 10 } do
	local n, all, why = 0, 0, {}
	for seed = 1, SEEDS do
		local run = Run.new({ bus = Plain.BusPlan, sample = Plain.Sample.plan, seed = seed * 97, now = 0 })
		local d = Profile.new()
		d.trips, d.reached = 9, trip
		run:join(1, d)
		run:begin(trip)
		local t = run.trip
		all += 1
		if t.late then
			n += 1
			continue
		end
		local school = 0
		for i, l in t.plan.legs do
			school = if l.stop.kind == "school" then i else school
		end
		for i = school + 1, school + 2 do
			local l = t.plan.legs[i]
			local w = if not l
				then "none"
				elseif l.danger then "danger"
				elseif l.wave then "wave"
				elseif l.change or l.turn then "lever"
				elseif l.stop.kind ~= "home" and l.stop.kind ~= "rescue" then l.stop.kind
				elseif l.seconds < t.tune.HATCH.ROAD then "short"
				elseif i == t.lullLeg and not t.lullFits[2] then "lull"
				elseif i == t.bossLeg then "boss"
				elseif t.tale and t.tale.leg == i then "tale"
				elseif t.nail and t.nail.leg == i then "nail"
				else "dice"
			why[w] = (why[w] or 0) + 1
		end
	end
	local s = ""
	for k, v in why do
		s ..= k .. " " .. v .. "  "
	end
	print(trip, n .. "/" .. all, s)
end
