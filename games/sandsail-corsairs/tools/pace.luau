local Config = require("../src/shared/Config")
local deps = {
	Rng = require("../src/shared/Sim/Rng"), Economy = require("../src/shared/Sim/Economy"),
	Loot = require("../src/shared/Sim/Loot"), Director = require("../src/shared/Sim/Director"),
	Merchant = require("../src/shared/Sim/Merchant"), Hangar = require("../src/shared/Sim/Hangar"), Voyage = require("../src/shared/Sim/Voyage"),
	Campaign = require("../src/shared/Sim/Campaign"),
}
local Pacing = require("../src/shared/Sim/Pacing")
local ps = {}
for seed = 1, 40 do
	local s = Pacing.firstSession(Config, deps, seed, Config.Pacing.ReferenceSkill)
	table.insert(ps, s.progress)
	if seed <= 5 then
		print(string.format("seed %d: act %s rew %s gap %d xp %.0f lvl %d prog %.2f next %s win %s voy %d upg %d unlocks %s", seed, tostring(s.summary.firstAction), tostring(s.summary.firstReward), s.summary.longestGap, s.xp, s.level, s.progress, s.nextUnlock, tostring(s.firstWinAt), s.voyages, s.upgrades, table.concat(s.unlocks, ",")))
	end
end
table.sort(ps)
print("progress p10/p50/p90", ps[4], ps[20], ps[36])
