-- Economy: 28 days for a casual (20 min/day) and a heavy (2 h/day) player, from the real Config.
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Sim/Economy")
local deps = {
	Rng = require("../src/shared/Sim/Rng"),
	Progression = require("../src/shared/Sim/Progression"),
	Mutations = require("../src/shared/Sim/Mutations"),
	Schedule = require("../src/shared/Sim/Schedule"),
	Workshop = require("../src/shared/Sim/Workshop"),
	Profile = require("../src/shared/Sim/Profile"),
}

local SEEDS = 20

local function run(minutes, others, seed)
	return Economy.simulate(deps, Config, {
		minutesPerDay = minutes,
		days = 28,
		seed = seed,
		otherHumans = others,
		startHourOffset = (seed * 3517) % 86400,
	})
end

return function(t, _ctx)
	local casual, heavy = {}, {}
	for seed = 1, SEEDS do
		table.insert(casual, run(20, 0, seed))
		table.insert(heavy, run(120, 1, seed))
	end
	local c, h = casual[1], heavy[1]
	local function line(label, r)
		local d7, d28 = r.days[7], r.days[28]
		return string.format(
			"  economy %s: day7 L%d %d outfits | day28 L%d %d/20 outfits %d/5 mutations, coins %d, earned %d spent %d, done day %s",
			label,
			d7.level,
			d7.outfits,
			d28.level,
			d28.outfits,
			d28.mutations,
			d28.coins,
			r.totalEarned,
			r.totalSpent,
			tostring(r.completedOnDay)
		)
	end
	print(line("casual", c))
	print(line("heavy ", h))

	t.test("casual player still has a next goal on day 28", function()
		for _, r in casual do
			local goals = r.days[28].goals
			t.ok(#goals > 0, "casual ran out of goals")
		end
	end)
	t.test("heavy player cannot finish all content before day 14", function()
		for _, r in heavy do
			t.ok(r.completedOnDay == nil or r.completedOnDay >= 14, `finished on day {r.completedOnDay}`)
			t.ok(#r.days[13].goals > 0, "no goals left on day 13")
		end
	end)
	t.test("balances never go negative", function()
		for _, r in casual do
			t.ok(r.minCoins >= 0, "casual negative")
		end
		for _, r in heavy do
			t.ok(r.minCoins >= 0, "heavy negative")
		end
	end)
	t.test("no runaway inflation: sinks absorb most income and income per episode stays flat", function()
		for _, r in heavy do
			t.ok(r.totalSpent >= r.totalEarned * 0.75, `spent {r.totalSpent} of {r.totalEarned}`)
			local early = r.days[4].coinsPerEpisode
			local late = r.days[28].coinsPerEpisode
			t.ok(late <= early * 1.5, `coins/episode grew {early} -> {late}`)
		end
		for _, r in casual do
			t.ok(r.days[28].coins <= 3 * r.days[28].earned + 400, "casual hoard grows unchecked")
		end
	end)
	t.test("the day 4-6 layer (Glowshroom Marsh + Director perks) unlocks on day 4-6", function()
		t.ok(c.marshDay >= 4 and c.marshDay <= 6, `marsh day {c.marshDay}`)
		t.ok(c.perkDay >= 4 and c.perkDay <= 6, `perk day {c.perkDay}`)
	end)
end
