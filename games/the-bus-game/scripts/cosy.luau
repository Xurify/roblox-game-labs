--!nocheck
-- How often simulated crews get their quiet stretch, how long it lasts, and how often the bus hums:
--   lune run scripts/cosy [runs] [first trip] [trips]
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local args = require("@lune/process").args
local runs, from, trips = tonumber(args[1]) or 20, tonumber(args[2]) or 1, tonumber(args[3]) or 5
print(string.format("%-14s trips  quiet  long  hums a trip  long  things  what cut the quiet short", "crew"))
for _, styles in
	{
		{ "careful" },
		{ "careful", "careful" },
		{ "careful", "careful", "careful", "careful" },
		{ "careless" },
		{ "careless", "careless" },
	}
do
	local n, lulls, long, hums, humTime, things, legs = 0, 0, 0, 0, 0, 0, {}
	local why = {}
	for i = 1, runs do
		local seen = nil
		Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = styles,
			trips = trips,
			seed = i * 37 + #styles * 1009,
			from = from,
			new = from == 1,
			each = function(run)
				local trip = run.trip
				if trip ~= seen then
					seen = trip
				end
			end,
			hear = function(e, run)
				local s = run.trip.stats
				if e[1] == "bye" and e[2].gift then
					things += 1
				elseif e[1] == "lull" and e[2].step == "on" then
					legs[run.trip.leg] = (legs[run.trip.leg] or 0) + 1
					if e[2].seconds < 16 then
						why.late = (why.late or 0) + 1
					end
				elseif e[1] == "phase" and e[2].phase == "road" and e[2].leg == 1 then
					n += 1
				elseif e[1] == "lull" and e[2].step == "off" then
					lulls += 1
				end
				if e[1] == "hum" and e[2].on then
					hums += 1
				end
				if e[1] == "lull" and e[2].step == "off" then
					long += run.trip.stats.lullTime
				elseif e[1] == "hum" and not e[2].on then
					local h = run.trip.stats.humTime
					humTime += h - (run.trip.lastHum or 0)
					run.trip.lastHum = h
				end
				local _ = s
			end,
		})
	end
	local l = {}
	for leg, k in legs do
		table.insert(l, leg .. ":" .. k)
	end
	table.sort(l)
	print(
		string.format(
			"%-14s %4d  %4.0f%%  %4.1f  %5.2f        %4.1f  %5.2f   late %d | leg %s",
			#styles .. " " .. styles[1],
			n,
			lulls / n * 100,
			long / math.max(lulls, 1),
			hums / n,
			humTime / math.max(hums, 1),
			things / n,
			why.late or 0,
			table.concat(l, " ")
		)
	)
end
