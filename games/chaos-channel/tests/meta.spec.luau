-- Unit specs for the meta systems: mutations + pity, trading, schedule, rate limits, votes, profile.
local Config = require("../src/shared/Config")
local Rng = require("../src/shared/Sim/Rng")
local Mutations = require("../src/shared/Sim/Mutations")
local Trade = require("../src/shared/Sim/Trade")
local Schedule = require("../src/shared/Sim/Schedule")
local RateLimit = require("../src/shared/Sim/RateLimit")
local Votes = require("../src/shared/Sim/Votes")
local Profile = require("../src/shared/Sim/Profile")
local Progression = require("../src/shared/Sim/Progression")
local Director = require("../src/shared/Sim/Director")

return function(t, _ctx)
	t.test("mutation pity guarantees one within PityRolls rolls", function()
		local rng = Rng.new(5)
		local pity, worst, run = 0, 0, 0
		for _ = 1, 20000 do
			local m
			m, pity = Mutations.rollMutation(Config, rng, pity)
			run += 1
			if m then
				worst = math.max(worst, run)
				run = 0
			end
		end
		t.ok(worst <= Config.PityRolls, `longest dry streak {worst}`)
	end)
	t.test("rare mutations land near their advertised odds", function()
		local rng = Rng.new(9)
		local counts = {}
		local N = 200000
		for _ = 1, N do
			local m = Mutations.rollMutation(Config, rng, 0)
			if m then
				counts[m] = (counts[m] or 0) + 1
			end
		end
		local golden = (counts.Golden or 0) / N
		t.near(golden, 1 / 400, 0.001, "Golden rate")
		t.ok((counts.Volcanic or 0) > (counts.Prismatic or 0), "Volcanic commoner than Prismatic")
	end)
	t.test("outfit rolls respect rarity weights", function()
		local rng = Rng.new(3)
		local leg = 0
		for _ = 1, 50000 do
			local id = Mutations.rollOutfit(Config, rng)
			if Config.Outfits[id].rarity == "Legendary" then
				leg += 1
			end
		end
		t.near(leg / 50000, 0.015, 0.004, "Legendary share")
	end)
	t.test("trades are atomic and need fresh confirmations from both sides", function()
		local a = Profile.new(0)
		local b = Profile.new(0)
		local ia = Profile.addItem(a, "Chef", "Volcanic")
		local ib = Profile.addItem(b, "Astronaut", nil)
		local s = Trade.open("A", "B")
		t.ok(Trade.setOffer(s, "A", a, { ia.uid }), "offer A")
		t.ok(not Trade.setOffer(s, "B", b, { 999 }), "B cannot offer an item it lacks")
		t.ok(Trade.setOffer(s, "B", b, { ib.uid }), "offer B")
		local v = s.version
		t.ok(not Trade.confirm(s, "A", v), "one confirm is not enough")
		t.ok(Trade.setOffer(s, "B", b, { ib.uid }), "B re-offers")
		t.ok(not Trade.confirm(s, "B", v), "stale confirm rejected")
		t.ok(not Trade.execute(s, a, b), "confirmations cleared by the change")
		Trade.confirm(s, "A", s.version)
		t.ok(Trade.confirm(s, "B", s.version), "both confirmed")
		-- B loses the item before execution: nothing changes
		local snapshotA = #a.inventory
		local removed = Profile.removeItem(b, ib.uid)
		t.ok(not Trade.execute(s, a, b), "swap refused when an item vanished")
		t.eq(#a.inventory, snapshotA, "A unchanged")
		table.insert(b.inventory, removed)
		t.ok(Trade.execute(s, a, b), "swap runs")
		t.ok(Profile.ownsOutfit(a, "Astronaut") and Profile.ownsOutfit(b, "Chef"), "items moved")
		t.ok(not Profile.ownsOutfit(a, "Chef"), "no duplication")
	end)
	t.test("prime time is the first 10 minutes of every hour", function()
		t.ok(Schedule.isPrimeTime(7200 + 30, 10), "at :00")
		t.ok(not Schedule.isPrimeTime(7200 + 601, 10), "at :10")
		t.eq(Schedule.secondsToPrimeTime(7200 + 1800, 10), 1800, "half an hour away")
	end)
	t.test("the Prop Cart is identical across servers and rotates every 2 hours", function()
		local function stock(now)
			return Schedule.merchantStock(
				Rng,
				Schedule.merchantEpoch(now, 7200),
				Config.CratePool,
				Config.Outfits,
				Config.Merchant.PriceByRarity,
				Config.Mutations,
				4,
				Config.Merchant.MutationChance
			)
		end
		local s1, s2 = stock(100000), stock(100000 + 60)
		t.eq(#s1, 4, "4 slots")
		for i = 1, 4 do
			t.eq(s1[i].outfit, s2[i].outfit, "same epoch, same stock")
		end
		local differs = false
		for k = 1, 6 do
			local s3 = stock(100000 + 7200 * k)
			if s3[1].outfit ~= s1[1].outfit or s3[2].outfit ~= s1[2].outfit then
				differs = true
			end
		end
		t.ok(differs, "stock rotates")
	end)
	t.test("weeks start Monday and account days count from first join", function()
		-- 1970-01-05 was a Monday
		t.eq(Schedule.weekEpoch(4 * 86400, Config.Weekly.EpochOffset), 0, "Monday starts week 0")
		t.eq(Schedule.weekEpoch(4 * 86400 - 1, Config.Weekly.EpochOffset), -1, "Sunday is the previous week")
		t.eq(Schedule.accountDay(1000, 1000 + 3 * 86400 + 5), 4, "day 4")
	end)
	t.test("rate limit buckets refill over time", function()
		local b = RateLimit.new(2, 1, 0)
		t.ok(RateLimit.take(b, 0), "1")
		t.ok(RateLimit.take(b, 0), "2")
		t.ok(not RateLimit.take(b, 0.1), "empty")
		t.ok(RateLimit.take(b, 1.2), "refilled")
	end)
	t.test("audience votes pick the most popular option", function()
		local rng = Rng.new(1)
		local ballot = Votes.open(Config.Director.EventOrder, 3, 0, 12, rng)
		t.eq(#ballot.options, 3, "3 options")
		local o = ballot.options[2]
		Votes.cast(ballot, "a", o, 1)
		Votes.cast(ballot, "b", o, 2)
		Votes.cast(ballot, "c", ballot.options[1], 3)
		t.ok(not Votes.cast(ballot, "d", o, 20), "closed ballot")
		t.eq(Votes.winner(ballot, rng), o, "winner")
	end)
	t.test("profiles migrate junk safely", function()
		local p = Profile.migrate({ coins = -50, level = "x", tokens = 3 }, 10)
		t.eq(p.coins, 0, "no negative coins")
		t.eq(p.level, 1, "bad type replaced")
		t.eq(p.tokens, 3, "valid field kept")
	end)
	t.test("unlock bar always points at a next unlock, past the last level too", function()
		local lvl, u = Progression.nextUnlock(Config.Progression, Config.Unlocks, 60)
		t.eq(lvl, 61, "every level past 40 pays")
		t.eq(u.id, "Encore", "Encore crate")
	end)
	t.test("co-play bonus and prime time stack", function()
		local pay = Progression.episodePayout(Config.Rewards, {
			role = "contestant",
			placement = 1,
			kills = 0,
			survivedSeconds = 0,
			episodeSeconds = 0,
			primeTime = true,
			otherHumans = 5,
		})
		t.near(pay.mult, 2 * 1.6, 1e-6, "capped co-play x prime time")
	end)
	t.test("Director perks change the energy economy", function()
		local s = Director.new(Config.Director, { Overclock = true })
		t.near(Director.regenRate(Config.Director, s), Config.Director.RegenPerSecond * 1.25, 1e-6, "Overclock")
	end)
end
