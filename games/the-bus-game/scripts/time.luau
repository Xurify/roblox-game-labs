--!nocheck
-- Where the seconds of a trip go, and what the storm gains meanwhile: lune run scripts/time <players> [runs] [from]. Nobody can be caught here
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local Tune = require("../src/shared/Sim/Tune")
local args = require("@lune/process").args
local players, runs, from = tonumber(args[1]) or 1, tonumber(args[2]) or 6, tonumber(args[3]) or 1
local tune = setmetatable({ LEAD = 500, LEAD_MOST = 1e9 }, { __index = Tune })
local sum, all, trips = {}, 0, 0
for i = 1, runs do
	local before = nil
	local r = Crews.play({
		bus = Plain.BusPlan,
		sample = Plain.Sample.plan,
		styles = table.create(players, "careful"),
		trips = 5,
		seed = i * 37 + 1009 * players,
		from = from,
		new = from == 1,
		tune = tune,
		each = function(run, dt)
			local t = run.trip
			if t.phase == "workshop" then
				before = nil
				return
			end
			local key = t.phase .. (if t.driver then " driven" elseif t.speed > 5 then " rolling" else " standing")
			if t.phase == "stop" then
				local up = false
				for _, k in t.riders do
					up = up or k.up
				end
				key = "stop "
					.. (
						if up
							then "off"
							elseif #t.queue > 0 or next(t.spots) then "cards"
							elseif t.driver then "ready, driven"
							else "ready, nobody drives"
					)
			elseif t.phase == "trouble" then
				key = "trouble " .. (if t.work and t.work.done < 1 then "work" else "done")
			end
			local s = sum[key] or { 0, 0 }
			sum[key] = s
			s[1] += dt
			s[2] += if before then t.lead - before else 0
			before = t.lead
			all += dt
		end,
	})
	trips += r.trips
end
print(string.format("x%d from %d: %d trips, %.0f s each", players, from, trips, all / trips))
local keys = {}
for k in sum do
	table.insert(keys, k)
end
table.sort(keys, function(a, b)
	return sum[a][1] > sum[b][1]
end)
for _, k in keys do
	print(string.format("  %-28s %6.1f s  lead %6.1f", k, sum[k][1] / trips, sum[k][2] / trips))
end
