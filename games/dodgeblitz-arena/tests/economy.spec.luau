local Config = require("../src/shared/Config")
local Session = require("../src/shared/Sim/Session")
local Rng = require("../src/shared/Sim/Rng")
local deps = {
	Economy = require("../src/shared/Sim/Economy"),
	Progression = require("../src/shared/Sim/Progression"),
	Profile = require("../src/shared/Sim/Profile"),
}
local E, P = deps.Economy, deps.Progression

local NOW = 1_800_000_000 - (1_800_000_000 % 86400) + 17 * 3600 -- 17:00 UTC

local function buyables()
	local list = {}
	for _, it in Config.Catalog do
		if not it.level then
			table.insert(list, it)
		end
	end
	table.sort(list, function(a, b)
		return a.price < b.price
	end)
	return list
end

-- Plays 28 days, buying the cheapest missing cosmetic whenever affordable.
local function run(minutesPerDay: number)
	local p = deps.Profile.new(NOW)
	local log = { minBalance = math.huge, income = {}, doneDay = nil :: number?, day28 = nil :: any }
	local shop = buyables()
	for day = 0, 27 do
		local now = NOW + day * 86400
		local before = p.sparks
		Session.collectBoxes(Config, deps, p, now)
		local r = Session.play(Config, deps, p, now, minutesPerDay * 60)
		log.income[day] = p.sparks - before
		for _, it in shop do
			if not p.owned[it.id] and p.sparks >= it.price then
				p.sparks -= it.price
				p.owned[it.id] = true
			end
			log.minBalance = math.min(log.minBalance, p.sparks)
		end
		local lv = P.level(Config, p.xp).level
		for _, u in P.unlocksBetween(Config, 1, lv) do
			if u.id then
				p.owned[u.id] = true
			end
		end
		local missing = 0
		for _, it in Config.Catalog do
			if not p.owned[it.id] then
				missing += 1
			end
		end
		local finalLevel = Config.Unlocks[#Config.Unlocks].level
		if missing == 0 and lv >= finalLevel and log.doneDay == nil then
			log.doneDay = day
		end
		assert(r.rounds > 0, "played")
	end
	log.day28 = p
	return log
end

return function(t, _ctx)
	local casual = run(20)
	local heavy = run(120)

	t.test("casual player (20 min/day) still has a next goal on day 28", function()
		local p = casual.day28
		local nu = P.nextUnlock(Config, p.xp)
		local missing = 0
		for _, it in Config.Catalog do
			if not p.owned[it.id] and not it.level then
				missing += 1
			end
		end
		t.ok(missing > 0, `casual still has {missing} cosmetics to earn`)
		t.ok(nu.level <= Config.Unlocks[#Config.Unlocks].level, `next unlock {nu.name}`)
		print(`    casual day 28: level {P.level(Config, p.xp).level}, {missing} items left, next {nu.name}`)
	end)

	t.test("heavy player (2 h/day) cannot finish all content before day 14", function()
		t.ok(heavy.doneDay == nil or heavy.doneDay >= 14, `finished on day {heavy.doneDay}`)
		print(`    heavy day 28: level {P.level(Config, heavy.day28.xp).level}, done day {heavy.doneDay}`)
	end)

	t.test("balances never go negative", function()
		t.ok(casual.minBalance >= 0, `casual min {casual.minBalance}`)
		t.ok(heavy.minBalance >= 0, `heavy min {heavy.minBalance}`)
	end)

	t.test("no runaway inflation: daily income stays flat across the month", function()
		for _, log in { casual, heavy } do
			local early = (log.income[2] + log.income[3] + log.income[4]) / 3
			local late = (log.income[25] + log.income[26] + log.income[27]) / 3
			t.ok(late <= early * 1.35, `income day2-4 {early} vs day25-27 {late}`)
		end
	end)

	t.test("merchant rotates every 2 h and is identical across servers", function()
		local a = E.merchantOffers(Config, E.merchantSlot(Config, NOW), Rng.new)
		local b = E.merchantOffers(Config, E.merchantSlot(Config, NOW + 60), Rng.new)
		local c = E.merchantOffers(Config, E.merchantSlot(Config, NOW + 7200), Rng.new)
		t.eq(#a, Config.Merchant.Offers)
		t.eq(a[1].id, b[1].id)
		local same = true
		for i = 1, #a do
			same = same and a[i].id == c[i].id
		end
		t.ok(not same, "next slot differs")
	end)

	t.test("hourly world events: Ball Frenzy at :00, Mutation Surge at :30", function()
		local hour = NOW - (NOW % 3600)
		t.eq(E.worldEvent(Config, hour + 10).kind, "frenzy")
		t.eq(E.worldEvent(Config, hour + 1800 + 10).kind, "surge")
		t.eq(E.worldEvent(Config, hour + 900).kind, nil)
		t.eq(E.worldEvent(Config, hour + 900).nextKind, "surge")
	end)

	t.test("mutation pity guarantees a rare roll within PityAfter spawns", function()
		local pity, got = 0, false
		for _ = 1, Config.Spawning.PityAfter + 1 do
			local m
			m, pity = E.rollMutation(Config, function()
				return 0.99
			end, pity, 1)
			got = got or m ~= nil
		end
		t.ok(got, "pity fired")
	end)

	t.test("lockbox tier odds roughly match weights", function()
		local rng = Rng.new(5)
		local counts = { common = 0, rare = 0, epic = 0 }
		for _ = 1, 4000 do
			local id = E.rollBoxTier(Config, function()
				return rng:next()
			end)
			counts[id] += 1
		end
		t.ok(math.abs(counts.common / 4000 - 0.7) < 0.04, `common {counts.common}`)
		t.ok(counts.epic > 100, `epic {counts.epic}`)
	end)

	t.test("weekly remix changes every Monday", function()
		local w = E.weekIndex(NOW)
		t.eq(E.weekIndex(E.weekEndsAt(NOW) - 1), w)
		t.eq(E.weekIndex(E.weekEndsAt(NOW)), w + 1)
	end)
end
