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
	for _, c in
		{
			{ "careful", 30 },
			{ "careful", 90 },
			{ "careful", 180 },
			{ "runner", 30 },
			{ "runner", 90 },
			{ "statue", 90 },
		}
	do
		local home, ring, n = 0, 0, 240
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
run("3 in layer 2, faster 0.5", { Tuckers = { 1, 3, 4, 4, 5, 6 }, TuckFaster = 0.5 })
run("3 in layer 2, faster 0.4", { Tuckers = { 1, 3, 4, 4, 5, 6 }, TuckFaster = 0.4 })
run("5 in layer 3, faster 0.5", { Tuckers = { 1, 2, 5, 5, 5, 6 }, TuckFaster = 0.5 })
run("speed 9.4, faster 0.45", { TuckSpeed = 9.4, TuckFaster = 0.45 })
run("speed 9.6, faster 0.35", { TuckSpeed = 9.6, TuckFaster = 0.35 })
