--!nocheck
-- Where courage goes and what brings it back, a player and trip, and where a crew of three or four has nothing to do:
--   lune run scripts/fear [runs]
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local runs = tonumber(require("@lune/process").args[1]) or 40
for _, c in
	{ { "careful", 1 }, { "careful", 2 }, { "careful", 4 }, { "careless", 1 }, { "careless", 2 }, { "careless", 4 } }
do
	local sum, trips, gaps, low, lows = {}, 0, {}, 0, 0
	for i = 1, runs do
		local cur
		local r = Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = table.create(c[2], c[1]),
			trips = 5,
			seed = i * 53,
			from = 1,
			new = true,
			hear = function(e, run)
				if e[1] == "phase" and e[2].phase == "road" then
					cur = run.trip
				elseif e[1] == "brave" then
					local k = "+" .. e[2].why
					sum[k] = (sum[k] or 0) + e[2].by
				elseif e[1] == "ticket" and e[3] == 1 or e[1] == "over" and e[3] == 1 then
					for k, v in cur.stats do
						if string.sub(k, 1, 5) == "lost_" then
							sum["-" .. string.sub(k, 6)] = (sum["-" .. string.sub(k, 6)] or 0) + v
						end
					end
				end
			end,
			gaps = function(run, _, seconds)
				local t = run.trip
				local l = t.plan.legs[t.leg]
				local k = t.phase
					.. " "
					.. (l and l.stop.kind or "")
					.. (if l and l.wave then " wave" else "")
					.. (if l and l.danger then " " .. l.danger.id else "")
					.. (if l and l.trouble then " " .. l.trouble.id else "")
				gaps[k] = (gaps[k] or 0) + 1
			end,
		})
		trips += #r.lows
		for _, x in r.lows do
			lows += x
			low += if x < 40 then 1 else 0
		end
	end
	local out = {}
	for k, v in sum do
		table.insert(out, string.format("%s %.0f", k, v / trips / c[2]))
	end
	table.sort(out)
	print(
		string.format(
			"%s x%d: lowest %.0f on average, below 40 in %.0f %% of trips",
			c[1],
			c[2],
			lows / trips,
			low / trips * 100
		)
	)
	print("   " .. table.concat(out, ", "))
	local g = {}
	for k, v in gaps do
		table.insert(g, { k, v / trips })
	end
	table.sort(g, function(a, b)
		return a[2] > b[2]
	end)
	local s = {}
	for i = 1, math.min(#g, 8) do
		table.insert(s, string.format("%s %.2f", g[i][1], g[i][2]))
	end
	print("   nothing to do for 8 s, a trip: " .. table.concat(s, "; "))
end
