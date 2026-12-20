-- 28-day economy: a casual player (20 min/day) and a heavy player (2 h/day).
local W = require("./_deps")
local Config, deps = W.Config, W.deps
local Campaign = deps.Campaign

local casual = Campaign.run(Config, deps, { minutesPerDay = 20, days = 28, seed = 11, skill = 0.5 })
local heavy = Campaign.run(Config, deps, { minutesPerDay = 120, days = 28, seed = 23, skill = 0.75 })

return function(t, _ctx)
	t.test("casual player still has a next goal on day 28", function()
		local d28 = casual[28]
		print(
			string.format(
				"    casual d28: gear %d, renown %d, %s, next upgrade %d scrap",
				d28.gear,
				d28.level,
				d28.sector,
				d28.nextPrice
			)
		)
		t.ok(not d28.maxed, "casual maxed out")
		t.ok(d28.nextPrice > 0, "casual has a priced next upgrade")
		-- reachable: the next upgrade is within ~5 voyages of income, not a wall
		t.ok(d28.nextPrice <= math.max(1, d28.incomePerVoyage) * 5 + d28.scrap, "next goal is a wall")
	end)

	t.test("heavy player cannot finish all content before day 14", function()
		for _, s in heavy do
			if s.maxed then
				print(string.format("    heavy maxes all modules on day %d", s.day))
				t.ok(s.day >= 14, "heavy maxed on day " .. s.day)
				break
			end
		end
		t.ok(not heavy[13].maxed, "heavy maxed by day 13")
	end)

	t.test("past the tier cap there is still a goal (mastery stars)", function()
		local d28 = heavy[28]
		t.ok(d28.nextPrice > 0, "heavy has a next mastery price on day 28")
	end)

	t.test("balances never go negative", function()
		for _, series in { casual, heavy } do
			for _, s in series do
				t.ok(s.minScrap >= 0, "negative scrap on day " .. s.day)
				t.ok(s.minCores >= 0, "negative cores on day " .. s.day)
			end
		end
	end)

	t.test("no runaway inflation", function()
		for name, series in { casual = casual, heavy = heavy } do
			local d7, d28 = series[7], series[28]
			local growth = d28.incomePerVoyage / math.max(1, d7.incomePerVoyage)
			print(
				string.format(
					"    %s income/voyage d7 %d -> d28 %d (x%.1f), d28 bank %d",
					name,
					d7.incomePerVoyage,
					d28.incomePerVoyage,
					growth,
					d28.scrap
				)
			)
			t.ok(growth <= 6, name .. " income grew x" .. growth)
			-- prices keep pace: the bank never exceeds 12 next-upgrades' worth
			t.ok(d28.scrap <= math.max(d28.nextPrice, 1) * 12, name .. " hoards " .. d28.scrap)
		end
	end)

	t.test("the deep ergs open on day 4-6 for a casual player", function()
		local firstDeep = nil
		for _, s in casual do
			if
				deps.Economy.sectorAccess(
					Config,
					"deep",
					{ sails = 99, legs = 99, hull = 99, cannons = 99, harpoon = 99, hold = 99 },
					10,
					s.day
				).ok
			then
				firstDeep = s.day
				break
			end
		end
		t.eq(firstDeep, Config.Sectors.deep.unlockDay, "deep unlock day")
		t.ok(Config.Sectors.deep.unlockDay >= 4 and Config.Sectors.deep.unlockDay <= 6, "unlock day in 4-6")
	end)
end
