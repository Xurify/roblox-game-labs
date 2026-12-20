local Config = require("../src/shared/Config")
local MatchSim = require("../src/shared/Sim/MatchSim")
local deps = {
	Config = Config,
	Combat = require("../src/shared/Sim/Combat"),
	BotBrain = require("../src/shared/Sim/BotBrain"),
	Rng = require("../src/shared/Sim/Rng"),
}
for seed = 1, 6 do
	local r = MatchSim.run(deps, { seed = seed * 31, trace = true, rookie = true })
	local kinds = {}
	local first = {}
	for _, e in r.events do
		kinds[e.kind] = (kinds[e.kind] or 0) + 1
		first[e.kind] = first[e.kind] or e.at
	end
	local gap, last = 0, 0
	for _, e in r.events do
		gap = math.max(gap, e.at - last)
		last = e.at
	end
	gap = math.max(gap, r.duration - last)
	local s = {}
	for k, n in kinds do
		table.insert(s, string.format("%s=%d@%d", k, n, first[k]))
	end
	print(seed, r.winner, r.duration, "gap", gap, "dmg", math.floor(r.playerDamage), table.concat(s, " "))
end
