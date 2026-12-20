local Config = require("../src/shared/Config")
local deps = {
	Rng = require("../src/shared/Sim/Rng"), Economy = require("../src/shared/Sim/Economy"),
	Loot = require("../src/shared/Sim/Loot"), Director = require("../src/shared/Sim/Director"),
	Merchant = require("../src/shared/Sim/Merchant"), Hangar = require("../src/shared/Sim/Hangar"), Voyage = require("../src/shared/Sim/Voyage"),
}
local Campaign = require("../src/shared/Sim/Campaign")
for _, o in { { minutesPerDay = 20, days = 28, seed = 1, skill = 0.5 }, { minutesPerDay = 120, days = 28, seed = 2, skill = 0.7 } } do
	local snaps = Campaign.run(Config, deps, o)
	for _, s in snaps do
		if s.day % 2 == 1 or s.day == 28 then
			print(string.format("%3dmin d%02d v%d/%d scrap %d cores %d gear %d lvl %d %s maxed %s next %d inc %.0f", o.minutesPerDay, s.day, s.extractions, s.voyages, s.scrap, s.cores, s.gear, s.level, s.sector, tostring(s.maxed), s.nextPrice, s.incomePerVoyage))
		end
	end
end
