-- Dev tool: print bot-round stats. lune run tools/tune
local Config = require("../src/shared/Config")
local deps = {
	Config = Config,
	Catch = require("../src/shared/Sim/Catch"),
	Round = require("../src/shared/Sim/Round"),
	BotBrain = require("../src/shared/Sim/BotBrain"),
	Rng = require("../src/shared/Sim/Rng"),
}
local MatchSim = require("../src/shared/Sim/MatchSim")
local tiers = { "rookie", "regular", "pro" }
for _, tier in tiers do
	local d, k, th, c, early = 0, 0, 0, 0, 0
	for seed = 1, 20 do
		local skills = {}
		for i = 1, 6 do
			skills[i] = tier
		end
		local r = MatchSim.run(deps, { seed = seed * 7919, mode = "brawl", skills = skills })
		d += r.duration
		k += r.kos
		th += r.throws
		c += r.catches
		if r.duration < 150 then
			early += 1
		end
	end
	print(tier, "avgDur", d / 20, "kos", k / 20, "throws", th / 20, "catches", c / 20, "early", early)
end
for seed = 1, 5 do
	local r = MatchSim.run(deps, {
		seed = seed * 31,
		mode = "brawl",
		skills = { "pro", "pro", "pro", "regular", "regular", "regular" },
		warmup = true,
	})
	print("warmup", r.duration, r.winner, r.scores.A, r.scores.B)
end
