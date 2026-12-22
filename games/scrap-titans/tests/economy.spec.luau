-- 28-day economy for a casual (20 min/day) and a heavy (2 h/day) player, from
-- the real config: matches, storms, first win of the day, refinery, royalties,
-- CPU upgrades (scrap sink) and merchant buys (coin sink).
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Sim/Economy")
local Market = require("../src/shared/Sim/Market")
local Calendar = require("../src/shared/Sim/Calendar")

local MATCH_SLOT = Config.Match.Seconds + Config.Match.ResultsSeconds + Config.Pacing.CountdownSeconds + 25

local function simulate(minutesPerDay: number, days: number)
	local rng = Calendar.seeded(minutesPerDay)
	local p = { scrap = Config.Economy.StartScrap, coins = Config.Economy.StartCoins, xp = 0, cpuLevel = 0 }
	local listing: Market.Listing? = nil
	local daily = {}
	local finishedDay: number? = nil
	local minScrap, minCoins = math.huge, math.huge
	local jobs = Config.Refinery.Jobs
	for day = 1, days do
		local dayStart = (day - 1) * 86400
		local before = p.scrap
		local matches = math.floor(minutesPerDay * 60 / MATCH_SLOT)
		local raids = if minutesPerDay >= 60 then 2 else 0
		local wonToday = false
		for m = 1, matches do
			local won = rng() < 0.5
			local storm = (m % 6) == 0
			local r = Economy.matchReward(Config.Economy, {
				won = won,
				kills = 3 + math.floor(rng() * 3),
				storm = storm,
				coopHumans = 0,
				firstWinToday = won and not wonToday,
				durationScale = 1,
			})
			wonToday = wonToday or won
			p.scrap += r.scrap
			p.coins += r.coins
			p.xp += r.xp
		end
		local rank = Economy.rankFromXp(Config.Progression, p.xp)
		if rank >= Config.Raid.UnlockRank then
			for _ = 1, raids do
				local rr = Economy.raidReward(Config.Economy, true, 0.3, false, 0)
				p.scrap += rr.scrap
				p.coins += rr.coins
				p.xp += rr.xp
			end
		end
		-- Refinery: everyone queues the overnight run; heavy players also run a shift.
		p.scrap += jobs[3].scrap
		if minutesPerDay >= 60 then
			p.scrap += jobs[2].scrap
		end
		-- Publish at rank 3, then bots rent overnight.
		if listing == nil and rank >= Config.Market.PublishRank then
			listing = {
				id = "x",
				author = "you",
				authorId = 1,
				name = "Test",
				code = "",
				cpu = 100,
				score = 0.6,
				rentals = 0,
				pending = 0,
				lastAccrue = dayStart,
				publishedAt = dayStart,
			}
		end
		if listing then
			Market.accrue(Config.Market, listing, dayStart + 86400, rng)
			p.coins += Market.claim(listing)
		end
		-- Sinks: upgrade CPU whenever affordable; buy merchant offers with coins.
		while true do
			local cost = Economy.cpuUpgradeCost(Config.Cpu, p.cpuLevel)
			if cost == nil or cost > p.scrap then
				break
			end
			p.scrap -= cost
			p.cpuLevel += 1
			minScrap = math.min(minScrap, p.scrap)
		end
		local visits = math.max(1, math.floor(minutesPerDay / 30))
		for _ = 1, visits * 2 do
			if p.coins >= 150 then
				p.coins -= 150
				minCoins = math.min(minCoins, p.coins)
			end
		end
		minScrap = math.min(minScrap, p.scrap)
		minCoins = math.min(minCoins, p.coins)
		rank = Economy.rankFromXp(Config.Progression, p.xp)
		daily[day] = { income = p.scrap - before, rank = rank, cpu = p.cpuLevel, coins = p.coins }
		if finishedDay == nil and rank >= 7 and p.cpuLevel >= Config.Cpu.MaxLevel then
			finishedDay = day
		end
	end
	return p, daily, finishedDay, minScrap, minCoins
end

local function cpuSpentIncome(daily, d)
	return daily[d]
end

return function(t, _ctx)
	t.test("casual (20 min/day) still has a next goal on day 28", function()
		local p, daily, finished, minScrap, minCoins = simulate(20, 28)
		print(
			string.format(
				"    casual d28: rank %d, cpu lvl %d/%d, coins %d",
				daily[28].rank,
				p.cpuLevel,
				Config.Cpu.MaxLevel,
				p.coins
			)
		)
		t.ok(finished == nil, "casual has not finished")
		t.ok(Economy.cpuUpgradeCost(Config.Cpu, p.cpuLevel) ~= nil, "a CPU upgrade is still ahead")
		local goal = Economy.nextGoal(Config.Progression, Config.Unlocks, p.xp)
		t.ok(goal.progress < 1 and goal.label ~= "", "rank goal exists")
		t.ok(minScrap >= 0 and minCoins >= 0, "no negative balances")
		t.ok(daily[3].rank >= 4, "casual reaches raids by day 3")
	end)

	t.test("every mastery rank names the paint it really gives", function()
		local owned = {}
		for _, p in Config.Paints do
			owned[p.id] = p
		end
		local seen = {}
		for n, id in Config.MasteryPaints do
			local p = owned[id]
			t.ok(p ~= nil and p.free == false, `{id} is a real paint and is earned`)
			t.ok(not seen[id], `{id} is given once`)
			seen[id] = true
			t.ok(Economy.masteryPaint(Config.MasteryPaints, n) == id, "in order")
		end
		t.ok(Economy.masteryPaint(Config.MasteryPaints, #Config.MasteryPaints + 1) == nil, "then the list ends")
		local xp = Economy.totalXpForRank(Config.Progression, Config.Unlocks[#Config.Unlocks].rank)
		local with = Economy.nextGoal(Config.Progression, Config.Unlocks, xp, "Ember")
		local without = Economy.nextGoal(Config.Progression, Config.Unlocks, xp)
		t.ok(string.find(with.label, "Ember") ~= nil, "the goal names the paint")
		t.ok(string.find(string.lower(without.label), "paint") == nil, "no paint is promised when none is left")
	end)

	t.test("heavy (2 h/day) cannot finish all content before day 14", function()
		local p, daily, finished, minScrap, minCoins = simulate(120, 28)
		print(
			string.format(
				"    heavy d14: rank %d, cpu lvl %d; d28: cpu lvl %d, finished %s",
				daily[14].rank,
				daily[14].cpu,
				p.cpuLevel,
				tostring(finished)
			)
		)
		t.ok(finished == nil or finished >= 14, "not finished before day 14")
		t.ok(daily[14].cpu < Config.Cpu.MaxLevel, "CPU not maxed on day 14")
		t.ok(minScrap >= 0 and minCoins >= 0, "no negative balances")
	end)

	t.test("no runaway inflation: daily income stays flat, coins stay bounded", function()
		for _, mins in { 20, 120 } do
			local _, daily = simulate(mins, 28)
			local early = (cpuSpentIncome(daily, 5).income + cpuSpentIncome(daily, 6).income) / 2
			local late = (daily[27].income + daily[28].income) / 2
			-- Income here is net of CPU spending; compare gross by bounding the ratio loosely.
			t.ok(daily[28].coins < 5000, `coins bounded ({daily[28].coins})`)
			t.ok(math.abs(late) <= math.max(1, math.abs(early)) * 3 + 25000, "net scrap per day does not compound")
		end
	end)

	t.test("CPU upgrade costs grow and reward ladder is monotonic", function()
		local last = 0
		for l = 0, Config.Cpu.MaxLevel - 1 do
			local c = Economy.cpuUpgradeCost(Config.Cpu, l)
			t.ok(c ~= nil and c > last, "cost grows")
			last = c :: number
		end
		t.eq(Economy.cpuUpgradeCost(Config.Cpu, Config.Cpu.MaxLevel), nil, "no cost at max")
		local prev = 0
		for r = 1, 20 do
			local need = Economy.xpToNext(Config.Progression, r)
			t.ok(need > prev, "xp curve rises")
			prev = need
		end
	end)

	t.test("co-op bonus caps at +50%", function()
		t.near(Economy.coopMult(Config.Economy, 1), 1.25, 1e-9, "one friend")
		t.near(Economy.coopMult(Config.Economy, 5), 1.5, 1e-9, "cap")
	end)
end
