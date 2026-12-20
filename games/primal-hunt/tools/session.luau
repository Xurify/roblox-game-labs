-- lune run tools/session [n]: first-session pacing and 28-day economy probes.
local process = require("@lune/process")
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Sim/Economy")
local Session = require("../src/shared/Sim/Session")
local Pacing = require("../src/shared/Sim/Pacing")
local MatchSim = require("../src/shared/Sim/MatchSim")
local Rng = require("../src/shared/Sim/Rng")
local deps = {
	Config = Config,
	Catalog = require("../src/shared/Sim/Catalog"),
	Economy = Economy,
	Mutation = require("../src/shared/Sim/Mutation"),
	MatchSim = MatchSim,
	Rng = Rng,
	MatchDeps = {
		Config = Config,
		Combat = require("../src/shared/Sim/Combat"),
		BotBrain = require("../src/shared/Sim/BotBrain"),
		Rng = Rng,
	},
}
local n = tonumber(process.args[1]) or 40
local progs = {}
for seed = 1, n do
	local p = Economy.newProfile(0)
	local o = Session.simulate(deps, p, { seconds = Config.Pacing.SessionMinutes * 60, t0 = 0, seed = seed })
	local s = Pacing.summarize(o.beats)
	table.insert(progs, o.endProgress)
	if seed <= 5 then
		print(
			seed,
			"matches",
			o.matches,
			"xp",
			o.xp,
			"rank",
			o.endRank,
			"prog",
			string.format("%.2f", o.endProgress),
			"gap",
			s.longestGap,
			"fa",
			s.firstAction,
			"fr",
			s.firstReward,
			"unlock1",
			o.firstUnlockAt,
			table.concat(o.unlocks, ", ")
		)
	end
end
table.sort(progs)
print(
	"median progress",
	progs[math.ceil(n / 2)],
	"p10",
	progs[math.max(1, math.floor(n * 0.1))],
	"p90",
	progs[math.floor(n * 0.9)]
)

local sample = {}
for i = 1, 60 do
	table.insert(sample, MatchSim.run(deps.MatchDeps, { seed = i * 97, trace = true }))
end
for _, plan in { { "casual", 20 }, { "heavy", 120 } } do
	local p = Economy.newProfile((20000 + 1) * 86400)
	for day = 1, 28 do
		Session.day(deps, p, day, plan[2], sample, day * 13)
		if day == 7 or day == 14 or day == 28 then
			local owned = 0
			for _ in p.Owned do
				owned += 1
			end
			local lv = Economy.level(Config, p.Xp)
			print(
				plan[1],
				"day",
				day,
				"rank",
				lv.rank,
				"stars",
				lv.stars,
				"bones",
				p.Bones,
				"owned",
				owned,
				"trophies",
				#p.Trophies
			)
		end
	end
end
