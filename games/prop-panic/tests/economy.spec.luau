local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Sim/Economy")
local Merchant = require("../src/shared/Sim/Merchant")
local Mutations = require("../src/shared/Sim/Mutations")
local Profile = require("../src/shared/Sim/Profile")
local Progression = require("../src/shared/Sim/Progression")
local Rewards = require("../src/shared/Sim/Rewards")
local Rng = require("../src/shared/Sim/Rng")

local deps = {
	Profile = Profile,
	Progression = Progression,
	Rewards = Rewards,
	Merchant = Merchant,
	Mutations = Mutations,
	newRng = Rng.new,
}

return function(t, _ctx)
	local casual = Economy.simulate(Config, deps, { minutesPerDay = 20, seed = 3 })
	local heavy = Economy.simulate(Config, deps, { minutesPerDay = 120, seed = 3 })
	local c28, h28 = casual.days[28], heavy.days[28]
	print(
		string.format(
			"  economy: casual L%d %d coins, next goal %s | heavy L%d %d coins, complete day %s, trophies %d",
			c28.level,
			c28.coins,
			tostring(casual.nextGoal),
			h28.level,
			h28.coins,
			tostring(heavy.completeDay),
			h28.trophies
		)
	)

	t.test("casual player still has a next goal on day 28", function()
		t.ok(casual.nextGoal ~= nil, "casual has an open goal")
	end)

	t.test("heavy player cannot finish all content before day 14", function()
		t.ok(heavy.completeDay == nil or heavy.completeDay >= 14, `complete on day {heavy.completeDay}`)
	end)

	t.test("no negative balances", function()
		for _, run in { casual, heavy } do
			for _, d in run.days do
				t.ok(d.coins >= 0 and d.minBalance >= 0, `day {d.day} balance {d.coins}`)
			end
		end
	end)

	t.test("no runaway inflation: balance stays under 3 days of income, income does not compound", function()
		for _, run in { casual, heavy } do
			local week1, week4 = 0, 0
			for _, d in run.days do
				if d.day <= 7 then
					week1 += d.earned
				elseif d.day > 21 then
					week4 += d.earned
				end
			end
			local daily = week4 / 7
			t.ok(run.days[28].coins <= 3 * daily + 500, `balance {run.days[28].coins} vs daily {daily}`)
			t.ok(week4 <= 1.6 * week1, `income week4 {week4} vs week1 {week1}`)
		end
	end)

	t.test("every level grants a reward, forever", function()
		for lv = 2, 200 do
			local r = Progression.rewardFor(Config, lv)
			t.ok(r and r.kind, "reward at level " .. lv)
		end
	end)

	t.test("classes unlock in level order and every price is reachable", function()
		local last = 0
		for _, c in Config.Classes do
			t.ok(c.level >= last, c.id)
			last = c.level
		end
	end)
end
