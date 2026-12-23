-- How often do simulated players come home? lune run scripts/odds [dreams]
local process = require("@lune/process")
local S = "../src/shared/Sim/"
local deps = {
	Config = require("../src/shared/Config"),
	Things = require("../src/shared/Sim/Things"),
	Land = require("../src/shared/Sim/Land"),
	Rng = require("../src/shared/Sim/Rng"),
	Dream = require("../src/shared/Sim/Dream"),
}
local Bots = require("../src/shared/Sim/Bots")
local n = tonumber(process.args[1]) or 200
for _, kind in { "careful", "runner", "statue" } do
	for _, alarm in { 30, 60, 90, 120, 150, 180 } do
		local home, hides, takes, first, quiet, caught = 0, 0, 0, 0, 0, 0
		local got = {}
		for seed = 1, n do
			local r = Bots.play(deps, { seed = seed, alarm = alarm, kind = kind })
			home += if r.home then 1 else 0
			hides += r.hides
			takes += r.takes
			first += r.first or alarm
			quiet += r.quiet
			caught += r.caughtAt and 1 or 0
			if r.kind then
				got[r.kind] = (got[r.kind] or 0) + 1
			end
		end
		local list = {}
		for id, c in got do
			table.insert(list, `{id} {math.round(c / math.max(home, 1) * 100)}`)
		end
		table.sort(list)
		print(
			string.format(
				"%-8s %3d s  home %3d%%  caught %3d%%  hides %.1f  takes %.1f  first %4.1f s  quiet %4.1f s   %s",
				kind,
				alarm,
				home / n * 100,
				caught / n * 100,
				hides / n,
				takes / n,
				first / n,
				quiet / n,
				table.concat(list, ", ")
			)
		)
	end
end
