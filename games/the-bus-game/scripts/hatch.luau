--!nocheck
--[[ hatch: how often a kid misses the bus, and what that does to a crew. The same runs are played with the hatch and without it.
  lune run scripts/hatch [style] [runs] [first player count] [last]
Start one process for each player count: they do not need each other. ]]
local process = require("@lune/process")
local Crews = require("../src/shared/Sim/Crews")
local Config = require("../src/shared/Config")
local Plain = require("../tests/plain")
local style = process.args[1] or "careful"
local runs, first, last =
	tonumber(process.args[2]) or 12, tonumber(process.args[3]) or 1, tonumber(process.args[4]) or 4
for players = first, last do
	for _, with in { false, true } do
		local on = table.clone(Config.PART_B)
		on.hatch = with
		local trips, seconds, lead, over, kids, coins, curls = 0, 0, 0, 0, 0, 0, 0
		local n, took, since, seen, fakes = { runs = 0, rope = 0, ["in"] = 0, left = 0 }, 0, 0, 0, 0
		for seed = 1, runs do
			local styles = table.create(players, style)
			local r = Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				seed = seed * 71,
				styles = styles,
				trips = 7,
				from = 4,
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
			trips += r.trips
			over += if r.over then 1 else 0
			kids += r.kids
			coins += r.coins
			curls += r.curls
			for i, s in r.seconds do
				seconds += s
				lead += r.leads[i]
			end
			seen += r.trips
		end
		print(
			string.format(
				"%s x%d %s: %d runs, %d ended early, %.1f trips a run, %.0f s and lead %.0f a trip, %.1f kids and %.0f coins a trip, %d curled up",
				style,
				players,
				if with then "with   " else "without",
				runs,
				over,
				trips / runs,
				seconds / math.max(trips, 1),
				lead / math.max(trips, 1),
				kids / math.max(trips, 1),
				coins / math.max(trips, 1),
				curls
			)
		)
		if with then
			print(
				string.format(
					"   missed the bus %d times in %d trips (1 in %.1f): %d pulled in after %.1f s, %d waited at the next stop. Fakes opened it %d times",
					n.runs,
					trips,
					trips / math.max(n.runs, 1),
					n["in"],
					took / math.max(n["in"], 1),
					n.left,
					fakes
				)
			)
		end
	end
end
