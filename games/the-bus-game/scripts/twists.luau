--!nocheck
-- What every twist does to simulated crews: lune run scripts/twists [runs] [first player count] [last]
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local Twists = require("../src/shared/Sim/Twists")
local args = require("@lune/process").args
local runs, from, to = tonumber(args[1]) or 10, tonumber(args[2]) or 1, tonumber(args[3]) or 2
local list = { "" }
for _, x in Twists.LIST do
	table.insert(list, x.id)
end
for players = from, to do
	for _, id in list do
		local done, coins, seconds, low, wrong, gave, kids, gaps, extra = 0, 0, 0, 0, 0, 0, 0, 0, {}
		for i = 1, runs do
			local last
			local r = Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = table.create(players, "careful"),
				trips = 1,
				seed = i * 97 + players,
				from = 21,
				each = function(run)
					if run.twist ~= id then
						run.twist = id
						run:prepare()
					end
					last = run.trip.plan.trip == 21 and run.trip or last
				end,
			})
			done += r.trips
			coins += r.coins
			seconds += r.seconds[1] or 0
			low += r.lows[1] or 0
			wrong += r.wrong
			gave += r.gave
			kids += r.kids
			gaps += r.gaps
			for _, k in { "bags", "layers", "carried", "slept", "curls", "freed" } do
				extra[k] = (extra[k] or 0) + (last.stats[k] or 0)
			end
		end
		local s = {}
		for k, v in extra do
			table.insert(s, string.format("%s %.1f", k, v / runs))
		end
		table.sort(s)
		print(
			string.format(
				"%d %-10s done %d/%d coins %.0f kids %.1f s %.0f courage %.0f wrong %.1f gave %.1f gaps %.1f | %s",
				players,
				if id == "" then "(none)" else id,
				done,
				runs,
				coins / runs,
				kids / runs,
				seconds / math.max(done, 1),
				low / runs,
				wrong / runs,
				gave / runs,
				gaps / runs,
				table.concat(s, " ")
			)
		)
	end
end
