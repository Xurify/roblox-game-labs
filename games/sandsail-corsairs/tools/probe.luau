-- Quick tuning probe: lune run tools/probe
local Config = require("../src/shared/Config")
local Rng = require("../src/shared/Sim/Rng")
local Economy = require("../src/shared/Sim/Economy")
local Loot = require("../src/shared/Sim/Loot")
local Director = require("../src/shared/Sim/Director")
local Voyage = require("../src/shared/Sim/Voyage")
local deps = { Economy = Economy, Loot = Loot, Director = Director }
local function run(sector, tiersLevel, humans, skillLo, skillHi, n)
	local ext, durs, xp, scrap, sunk, crates, car = 0, {}, 0, 0, 0, 0, 0
	local wreckAt = {}
	for i = 1, n do
		local rng = Rng.new(i * 7919)
		local tiers = {}
		for _, id in Config.Modules do tiers[id] = tiersLevel end
		local r = Voyage.simulate(Config, deps, {
			sector = sector, tiers = tiers, humans = humans, bots = Voyage.crewBots(Config, humans),
			skill = rng.range(skillLo, skillHi), rng = rng, pity = { sinceMutation = 0, serial = 0 }, canBreach = false,
		})
		if r.outcome == "extracted" then ext += 1 else table.insert(wreckAt, r.duration) end
		table.insert(durs, r.duration)
		xp += r.cargo.xp; scrap += r.cargo.scrap; sunk += r.raidersSunk; crates += r.crates; car += r.caravan and 1 or 0
	end
	table.sort(durs); table.sort(wreckAt)
	print(string.format("%s t%d h%d: extract %.2f median %.0fs xp %.0f scrap %.0f sunk %.1f crates %.1f caravan %.2f wreckMed %s",
		sector, tiersLevel, humans, ext / n, durs[math.ceil(n / 2)], xp / n, scrap / n, sunk / n, crates / n, car / n, tostring(wreckAt[math.ceil(#wreckAt/2)])))
end
run("shallows", 1, 1, 0.1, 0.9, 1000)
run("shallows", 2, 1, 0.1, 0.9, 1000)
run("shallows", 3, 1, 0.15, 0.85, 300)
run("shallows", 1, 3, 0.15, 0.85, 300)
run("glassreach", 6, 1, 0.3, 0.9, 300)
run("deep", 9, 1, 0.3, 0.9, 300)
run("deep", 15, 1, 0.3, 0.9, 300)
run("shallows", 4, 1, 0.1, 0.9, 300)
run("glassreach", 8, 1, 0.3, 0.9, 300)
run("deep", 11, 1, 0.3, 0.9, 300)
run("deep", 13, 1, 0.3, 0.9, 300)
