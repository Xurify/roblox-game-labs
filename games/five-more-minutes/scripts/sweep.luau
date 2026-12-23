-- Tries other numbers without touching Config: lune run scripts/sweep
local deps = {
	Config = table.clone(require("../src/shared/Config")),
	Things = require("../src/shared/Sim/Things"),
	Land = require("../src/shared/Sim/Land"),
	Rng = require("../src/shared/Sim/Rng"),
	Dream = require("../src/shared/Sim/Dream"),
}
local Bots = require("../src/shared/Sim/Bots")
local function run(name, change)
	local keep = table.clone(deps.Config)
	for k, v in change do
		deps.Config[k] = v
	end
	local line = {}
	for _, c in { { "careful", 30 }, { "careful", 90 }, { "careful", 180 }, { "runner", 30 }, { "runner", 90 }, { "statue", 90 } } do
		local home, ring, n = 0, 0, 120
		for seed = 1, n do
			local r = Bots.play(deps, { seed = seed, alarm = c[2], kind = c[1] })
			home += if r.home then 1 else 0
			ring += if r.caughtAt and r.caughtAt > c[2] - 10 then 1 else 0
		end
		table.insert(line, string.format("%s %d: %d%% (ring %d%%)", c[1], c[2], home / n * 100, ring / n * 100))
	end
	print(string.format("%-34s %s", name, table.concat(line, "  ")))
	for k in keep do
		deps.Config[k] = keep[k]
	end
end
run("now", {})
run("drift 0.85", { TuckDrift = 0.85 })
run("drift 0.85, hear 58", { TuckDrift = 0.85, Hear = 58 })
run("drift 1", { TuckDrift = 1 })
run("walk 16, small 15", { Walk = 16, Speed = { small = 15, medium = 11.5, great = 7.5, pair = 12.5 } })
run("walk 16, drift 0.85", { Walk = 16, TuckDrift = 0.85, Speed = { small = 15, medium = 11.5, great = 7.5, pair = 12.5 } })
