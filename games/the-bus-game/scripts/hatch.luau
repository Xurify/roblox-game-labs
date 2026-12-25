--!nocheck
--[[ hatch: what a kid that misses the bus does to a crew. The same trips (4 to 10, one at a time) are played with the hatch and
without it.   lune run scripts/hatch [style] [players] [trips] [first seed]
Start several processes with other seeds: they do not need each other. ]]
local process = require("@lune/process")
local Crews = require("../src/shared/Sim/Crews")
local Config = require("../src/shared/Config")
local Plain = require("../tests/plain")
local style, players = process.args[1] or "careful", tonumber(process.args[2]) or 2
local trips, first = tonumber(process.args[3]) or 40, tonumber(process.args[4]) or 1
for _, with in { false, true } do
	local on = table.clone(Config.PART_B)
	on.hatch = with
	local done, lead, seconds, kids, curls = 0, 0, 0, 0, 0
	local n, took, since, fakes = { runs = 0, rope = 0, ["in"] = 0, left = 0 }, 0, 0, 0
	for i = first, first + trips - 1 do
		local r = Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			seed = i * 71,
			styles = table.create(players, style),
			trips = 1,
			from = 4 + i % 7,
			on = on,
			hear = function(e, run)
				if e[1] == "late" then
					n[e[2].step] += 1
					if e[2].step == "runs" then
						since = run.now
					elseif e[2].step == "in" then
						took += run.now - since
					end
				elseif e[1] == "hatch" and e[2].id then
					fakes += 1
				end
			end,
		})
		done += r.trips
		lead += r.leads[1] or 0
		seconds += r.seconds[1] or 0
		kids += r.kids
		curls += r.curls
	end
	print(
		string.format(
			"%s x%d %s: %d of %d finished, lead %.0f, %.0f s, %.1f kids, %d curled up | missed %d, in %d after %.1f s, waited %d, fakes %d",
			style,
			players,
			if with then "with   " else "without",
			done,
			trips,
			lead / math.max(done, 1),
			seconds / math.max(done, 1),
			kids / trips,
			curls,
			n.runs,
			n["in"],
			took / math.max(n["in"], 1),
			n.left,
			fakes
		)
	)
end
