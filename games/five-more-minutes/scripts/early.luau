-- When are they caught? lune run scripts/early
local S = "../src/shared/Sim/"
local deps = {
	Config = require("../src/shared/Config"),
	Things = require("../src/shared/Sim/Things"),
	Land = require("../src/shared/Sim/Land"),
	Rng = require("../src/shared/Sim/Rng"),
	Dream = require("../src/shared/Sim/Dream"),
}
local Bots = require("../src/shared/Sim/Bots")
for _, kind in { "careful", "runner" } do
	local b = {}
	for seed = 1, 300 do
		local r = Bots.play(deps, { seed = seed, alarm = 90, kind = kind })
		if r.caughtAt then
			local i = r.caughtAt // 10
			b[i] = (b[i] or 0) + 1
		end
	end
	local line = {}
	for i = 0, 8 do
		table.insert(line, `{i * 10} s: {b[i] or 0}`)
	end
	print(kind, table.concat(line, "  "))
end
